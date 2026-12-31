"""Task 28: put a Blender stage's meshes into the untouched original GLB.
  python inject.py <original fixed.glb> <stage dir with props.glb, spec.json> <out glb>
spec.json:
  meshes: names of mesh nodes in props.glb to add, skinned to the original skin
          (joints remapped by bone name), their materials copied (flat, or with a PNG picture);
  body:   optional, the name of the edited body mesh in props.glb - it replaces
          the original Mesh_0's primitive (material 0 kept);
  body_material_overrides: optional {mesh name: "body+emissive"} - a mesh of
          the body's own texture (the brigadier's board), its own material;
  points: [{name, bone, position, forward, up}] in Blender world - empty nodes
          under the bone's joint node (Godot: BoneAttachment3D), +Z along forward.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glbtool import Glb, mat_to_quat  # noqa: E402


def to_gltf(v):
    return np.array([v[0], v[2], -v[1]], dtype=np.float64)


def main(original, stage, out):
    spec = json.load(open(os.path.join(stage, "spec.json")))
    g = Glb(original)
    p = Glb(os.path.join(stage, "props.glb"))
    names = g.joint_names()
    index_of = {n: i for i, n in enumerate(names)}
    p_names = p.joint_names() if p.j.get("skins") else []
    material_cache = {}

    def material_of(pm):
        if pm is None:
            return 0
        m = p.j["materials"][pm]
        if m["name"] in material_cache:
            return material_cache[m["name"]]
        pbr = m.get("pbrMetallicRoughness", {})
        copy = {"name": m["name"], "pbrMetallicRoughness": {
            "baseColorFactor": pbr.get("baseColorFactor", [1, 1, 1, 1]),
            "metallicFactor": pbr.get("metallicFactor", 0.0),
            "roughnessFactor": pbr.get("roughnessFactor", 0.8)}}
        # A screen's own picture.
        if "baseColorTexture" in pbr:
            image = p.j["images"][p.j["textures"][pbr["baseColorTexture"]["index"]]["source"]]
            copy["pbrMetallicRoughness"]["baseColorTexture"] = {"index": g.add_image_png(p.view_bytes(image["bufferView"]), m["name"])}
        material_cache[m["name"]] = g.add_material(copy)
        return material_cache[m["name"]]

    def arrays_of(prim):
        a = p.prim_arrays(prim)
        J = a["JOINTS_0"].astype(np.int64)
        remap = np.array([index_of[n] for n in p_names])
        a["JOINTS_0"] = remap[J]
        return a

    def mesh_named(name):
        for nd in p.j["nodes"]:
            if nd.get("name") == name and "mesh" in nd:
                return p.j["meshes"][nd["mesh"]]
        sys.exit(f"no mesh node {name} in props.glb")

    if spec.get("body"):
        mesh = mesh_named(spec["body"])
        prims = [g.add_prim(arrays_of(pr), 0) for pr in mesh["primitives"]]
        g.j["meshes"][0]["primitives"] = prims
    overrides = spec.get("body_material_overrides", {})
    copies = {}

    def body_copy(name):
        # The body's own material (its texture) under a name of its own.
        if name not in copies:
            m = json.loads(json.dumps(g.j["materials"][0]))
            m["name"] = name
            copies[name] = g.add_material(m)
        return copies[name]

    for name in spec.get("meshes", []):
        mesh = mesh_named(name)
        prims = []
        for pr in mesh["primitives"]:
            source = p.j["materials"][pr["material"]]["name"] if "material" in pr else ""
            # The body's own material (its texture) under its own name; any other
            # (a flat one: the board's panel) copied as it is.
            mat = body_copy(overrides[name]) if name in overrides and source == g.j["materials"][0].get("name") else material_of(pr.get("material"))
            prims.append(g.add_prim(arrays_of(pr), mat))
        g.add_mesh_node(name, prims)
    for point in spec.get("points", []):
        joint = g.node_index(point["bone"])
        Mj = g.world(joint)
        z = to_gltf(point["forward"]); z /= np.linalg.norm(z)
        y = to_gltf(point["up"])
        if abs(y.dot(z)) / np.linalg.norm(y) > 0.9:
            # up near the forward line: another up, the one most across it
            axes = np.eye(3)
            y = axes[int(np.argmin(np.abs(axes @ z)))]
        y = y - z * y.dot(z); y /= np.linalg.norm(y)
        x = np.cross(y, z)
        M = np.eye(4); M[:3, 0] = x; M[:3, 1] = y; M[:3, 2] = z; M[:3, 3] = to_gltf(point["position"])
        L = np.linalg.inv(Mj) @ M
        rot = L[:3, :3] / np.linalg.norm(L[:3, :3], axis=0)
        g.add_child(joint, point["name"], L[:3, 3], mat_to_quat(rot))
    g.save(out)
    tris = sum(len(g.acc(pr["indices"])) // 3 for m in g.j["meshes"] for pr in m["primitives"])
    print("WROTE", out, "meshes", [m.get("name") for m in g.j["meshes"]], "tris", tris)
    return g


if __name__ == "__main__":
    main(*sys.argv[1:4])
