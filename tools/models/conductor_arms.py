"""The conductor put together: conductor.py's rigid parts hung under Spine2 and the hands as plain
nodes the game turns, his eyes and ear lamps lit by an emission map.
  python tools/models/conductor_arms.py <coat.glb> <stage dir> <out fixed.glb>
Nodes: ArmsMount; for <Pair> Upper, Lower and <S> L, R: Arm<Pair><S> > Elbow<Pair><S> > Wrist<Pair><S>
> Baton<Pair><S> > Tip<Pair><S>; BatonMiddle<S> rides his own hand. In each +Y runs along the limb,
+Z is his front at rest.
"""
import io
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glbtool import Glb, mat_to_quat  # noqa: E402

EYE_RED = (1.0, 0.04, 0.02)
EMISSION_SIZE = 2048
# His ear lamps (model metres, mirrored by x) and their radius.
EAR = (1.86, 0.168)
EAR_RADIUS = 0.013


def to_gltf(v):
    return np.array([v[0], v[2], -v[1]], dtype=np.float64)


def frame(along, front=(0.0, 0.0, 1.0)):
    y = np.asarray(along, float)
    y /= np.linalg.norm(y)
    z = np.asarray(front, float)
    z = z - y * z.dot(y)
    z /= np.linalg.norm(z)
    return np.stack([np.cross(y, z), y, z], axis=1)


def matrix(basis, at):
    m = np.eye(4)
    m[:3, :3] = basis
    m[:3, 3] = at
    return m


class Builder:
    def __init__(self, g, parts):
        self.g = g
        self.p = Glb(parts)
        self.meshes = {}
        self.materials = {}

    def material(self, index):
        m = self.p.j["materials"][index]
        name = m["name"]
        if name not in self.materials:
            pbr = m.get("pbrMetallicRoughness", {})
            self.materials[name] = self.g.add_material({"name": name, "pbrMetallicRoughness": {
                "baseColorFactor": pbr.get("baseColorFactor", [1, 1, 1, 1]), "metallicFactor": 0.0,
                "roughnessFactor": pbr.get("roughnessFactor", 0.8)}})
        return self.materials[name]

    def mesh(self, name):
        """A rigid part's mesh, once a file; a hand wears his skin's own material (0)."""
        if name in self.meshes:
            return self.meshes[name]
        node = next(n for n in self.p.j["nodes"] if n.get("name") == name and "mesh" in n)
        prims = []
        for prim in self.p.j["meshes"][node["mesh"]]["primitives"]:
            a = self.p.prim_arrays(prim)
            hand = name.startswith("Hand")
            keys = ["POSITION", "NORMAL"] + (["TEXCOORD_0"] if hand else [])
            attrs = {k: self.g.add_accessor(a[k].astype(np.float32), 34962, minmax=k == "POSITION") for k in keys}
            index = self.g.add_accessor(a["indices"].astype(np.uint16).reshape(-1, 1), 34963)
            prims.append({"attributes": attrs, "indices": index, "material": 0 if hand else self.material(prim["material"])})
        self.g.j["meshes"].append({"name": name, "primitives": prims})
        self.meshes[name] = len(self.g.j["meshes"]) - 1
        return self.meshes[name]

    def node(self, name, parent, world, mesh=None):
        inside = np.linalg.inv(self.g.world(parent)) @ world
        scale = np.linalg.norm(inside[:3, :3], axis=0)
        index = self.g.add_child(parent, name, inside[:3, 3], mat_to_quat(inside[:3, :3] / scale))
        if np.abs(scale - 1.0).max() > 1e-4:
            self.g.j["nodes"][index]["scale"] = [float(s) for s in scale]
        if mesh is not None:
            self.g.j["nodes"][index]["mesh"] = self.mesh(mesh)
        return index


def light_the_eyes(g):
    """The emission map: the painted red of the eyes made pure, a dot at each ear lamp."""
    image = g.j["images"][g.j["textures"][0]["source"]]
    base = Image.open(io.BytesIO(g.view_bytes(image["bufferView"]))).convert("RGB")
    base = base.resize((EMISSION_SIZE, EMISSION_SIZE), Image.LANCZOS)
    rgb = np.asarray(base, np.float32) / 255.0
    prim = g.j["meshes"][0]["primitives"][0]
    a = g.prim_arrays(prim)
    P, uv = a["POSITION"], a["TEXCOORD_0"] * EMISSION_SIZE
    face = Image.new("L", base.size, 0)
    draw = ImageDraw.Draw(face)
    ears = np.zeros((EMISSION_SIZE, EMISSION_SIZE), bool)
    for t in a["indices"].reshape(-1, 3).astype(int):
        if P[t, 1].min() < 1.80:
            continue
        if P[t, 2].max() > 0.22 and P[t, 1].max() < 1.92:
            draw.polygon([tuple(uv[i]) for i in t], fill=255)
        if np.abs(P[t, 0]).min() > 0.06:
            lo, hi = np.floor(uv[t].min(0)).astype(int), np.ceil(uv[t].max(0)).astype(int)
            m = np.array([uv[t[1]] - uv[t[0]], uv[t[2]] - uv[t[0]]]).T
            if abs(np.linalg.det(m)) < 1e-6:
                continue
            back = np.linalg.inv(m)
            for y in range(max(lo[1], 0), min(hi[1] + 1, EMISSION_SIZE)):
                for x in range(max(lo[0], 0), min(hi[0] + 1, EMISSION_SIZE)):
                    b, c = back @ (np.array([x + 0.5, y + 0.5]) - uv[t[0]])
                    if b < -0.02 or c < -0.02 or b + c > 1.02:
                        continue
                    at = P[t[0]] * (1 - b - c) + P[t[1]] * b + P[t[2]] * c
                    if np.hypot(at[1] - EAR[0], at[2] - EAR[1]) < EAR_RADIUS:
                        ears[y, x] = True
    r, gr, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    eyes = (np.asarray(face) > 0) & (r > 0.28) & (r > gr * 1.55) & (r > b * 1.55)
    # Grown a little: from the game's camera an eye is a pixel or two.
    glow = np.asarray(Image.fromarray((np.clip(r * 1.9, 0, 1) * eyes * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)), np.float32) / 255.0
    glow = glow * (np.asarray(face) > 0)
    glow[ears] = 0.8
    out = (glow[..., None] * np.array(EYE_RED) * 255).astype(np.uint8)
    buffer = io.BytesIO()
    Image.fromarray(out).save(buffer, "PNG", optimize=True)
    texture = g.add_image_png(buffer.getvalue(), "Emission")
    g.j["materials"][0]["emissiveTexture"] = {"index": texture}
    g.j["materials"][0]["emissiveFactor"] = [1.0, 1.0, 1.0]
    print("EMISSION eyes px", int(eyes.sum()), "ears px", int(ears.sum()))


def main(source, stage, out):
    g = Glb(source)
    spec = json.load(open(os.path.join(stage, "spec.json")))
    build = Builder(g, os.path.join(stage, "parts.glb"))
    spine = g.node_index("mixamorig:Spine2")
    mount = build.node("ArmsMount", spine, np.eye(4), "Mount")
    own = {}
    for side, sign in (("Left", 1), ("Right", -1)):
        hand = spec["hands"][side]
        own[side] = (np.array(hand["grip"]), np.array(hand["way"]))

    def baton(name, parent, world, side):
        grip, way = (to_gltf(v) for v in own[side])
        at = world @ matrix(frame(way), grip)
        held = build.node("Baton" + name, parent, at, "Baton")
        build.node("Tip" + name, held, at @ matrix(np.eye(3), (0.0, spec["baton"] - spec["tip"], 0.0)), "Tip")

    for pair, (x, y, z) in spec["sockets"].items():
        for side, sign in (("Left", 1), ("Right", -1)):
            name = pair + side[0]
            at = to_gltf((sign * x, y, z))
            parent, world = mount, None
            for joint, mesh, degrees, step in (("Arm", "UpperArm", spec["rests"][pair][0], 0.0),
                                               ("Elbow", "ForeArm", spec["rests"][pair][1], spec["upper"]),
                                               ("Wrist", "Hand" + side[0], spec["rests"][pair][1], spec["fore"])):
                if world is not None:
                    at = at + world[:3, 1] * step
                a = np.radians(degrees)
                world = matrix(frame((sign * np.sin(a), np.cos(a), 0.0)), at)
                parent = build.node(joint + name, parent, world, mesh)
            baton(name, parent, world, side)
    for side in ("Left", "Right"):
        rows = np.array(spec["hands"][side]["frame"])
        columns = np.stack([to_gltf(rows[:3, 0]), to_gltf(rows[:3, 2]), -to_gltf(rows[:3, 1])], axis=1)
        world = matrix(columns, to_gltf(rows[:3, 3]))
        baton("Middle" + side[0], g.node_index(f"mixamorig:{side}Hand"), world, side)
    light_the_eyes(g)
    g.save(out)
    count = {m["name"]: sum(len(g.acc(p["indices"])) // 3 for p in m["primitives"]) for m in g.j["meshes"]}
    arms = count["Mount"] + 4 * (count["UpperArm"] + count["ForeArm"]) + 2 * (count["HandL"] + count["HandR"])
    print("WROTE", out, count, "arms and block", arms, "batons", 6 * (count["Baton"] + count["Tip"]))


if __name__ == "__main__":
    main(*sys.argv[1:4])
