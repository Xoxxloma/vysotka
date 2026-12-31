"""The conductor's four machine arms, the block on his back and the batons (Blender 4.2 LTS):
    blender -b --factory-startup -P tools/models/conductor.py -- <coat.glb> <stage dir>
Rigid parts, each built in its joint's own frame: +Z along the limb (glTF +Y), -Y his front
(glTF +Z). conductor_arms.py hangs them on Spine2 by spec.json. The pale hands are copies of his own.
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blib  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:]
SOURCE, OUT = os.path.abspath(args[0]), os.path.abspath(args[1])
os.makedirs(OUT, exist_ok=True)

# Metres: the limbs, the sockets on the back (x, height), their rests (degrees off straight up,
# leaning out to the side) - low enough that the file is no taller than he is.
UPPER_LEN = 0.36
FORE_LEN = 0.31
SOCKETS = {"Upper": (0.085, 1.60), "Lower": (0.075, 1.455)}
RESTS = {"Upper": (82.0, 78.0), "Lower": (140.0, 158.0)}
SOCKET_BACK = 0.075
HAND_TRIS = 420
# The baton's upper third is the part that burns.
BATON_LEN = 0.60
TIP_LEN = 0.20
Z = Vector((0, 0, 1))

STEEL, BRASS, SHAFT, GRIP, GLOW = 0, 1, 2, 3, 4
arm, body = blib.load(SOURCE)
MATS = [
    blib.material("Steel", (0.052, 0.053, 0.062), 0.0, 0.55),
    blib.material("Brass", (0.30, 0.25, 0.14), 0.0, 0.7),
    blib.material("Shaft", (0.42, 0.42, 0.43)),
    blib.material("Grip", (0.02, 0.02, 0.022)),
    blib.material("Tip", (0.85, 0.03, 0.02)),
]
parts = []


def part(name, bm):
    ob = blib.new_object(name, bm, MATS)
    blib.finish(ob)
    parts.append(ob)
    return ob


def ring(bm, z, r, h, mat=BRASS, seg=14):
    """A collar round the limb with a bevelled edge."""
    blib.cylinder(bm, Z * (z - h / 2), Z * (z + h / 2), r, segments=seg, mat=mat)


def tube(bm, rows, mat=STEEL, seg=10):
    """A turned profile along the limb: rows of (z, radius)."""
    for (z0, r0), (z1, r1) in zip(rows, rows[1:]):
        blib.cylinder(bm, Z * z0, Z * z1, r0, r1, seg, mat, cap=False)
    first, last = rows[0], rows[-1]
    for z, r, d in ((first[0], first[1], -0.004), (last[0], last[1], 0.004)):
        blib.cylinder(bm, Z * z, Z * (z + d), r, r * 0.8, seg, mat)


def ball(bm, at, r, mat, u=10, v=7):
    got = bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=r, matrix=Matrix.Translation(at))
    for f in {f for vert in got["verts"] for f in vert.link_faces}:
        f.material_index = mat


def disc(bm, at, r, width, mat, seg=12):
    """A hinge: its axle across the limb (Y: front to back)."""
    half = Vector((0, width / 2, 0))
    blib.cylinder(bm, at - half, at + half, r, segments=seg, mat=mat)


# --- the upper arm: a ball in its socket, a piston sleeve, the elbow's fork ---
bm = bmesh.new()
ball(bm, Vector((0, 0, 0)), 0.046, STEEL)
ring(bm, 0.045, 0.043, 0.022)
tube(bm, [(0.05, 0.032), (0.08, 0.04), (0.2, 0.038), (0.215, 0.03), (0.3, 0.028)])
ring(bm, 0.205, 0.042, 0.016)
for side in (-1, 1):
    blib.box(bm, Vector((0, side * 0.034, UPPER_LEN - 0.035)), (0.046, 0.012, 0.085), mat=STEEL)
part("UpperArm", bm)

# --- the forearm: the elbow's disc, a plated sleeve widening to the brass cuff ---
bm = bmesh.new()
disc(bm, Vector((0, 0, 0)), 0.04, 0.056, STEEL)
disc(bm, Vector((0, 0, 0)), 0.027, 0.088, BRASS, 10)
ring(bm, 0.05, 0.034, 0.018)
tube(bm, [(0.02, 0.026), (0.06, 0.031), (0.10, 0.043), (0.24, 0.04), (0.262, 0.046)])
for k in range(3):
    a = 2 * math.pi * k / 3
    blib.box(bm, Vector((math.cos(a) * 0.041, math.sin(a) * 0.041, 0.165)), (0.012, 0.03, 0.12),
             Matrix.Rotation(a, 3, "Z"), STEEL)
blib.cylinder(bm, Z * 0.262, Z * 0.292, 0.056, 0.06, 14, BRASS)
blib.cylinder(bm, Z * 0.285, Z * (FORE_LEN + 0.01), 0.034, 0.032, 10, GRIP)
part("ForeArm", bm)

# --- the block on his back: a tall six-sided plate, its brass frame, four sockets ---
back = {}
for h in (1.36, 1.455, 1.53, 1.60):
    back[h] = max((v.co.y for v in body.data.vertices if abs(v.co.z - h) < 0.05 and abs(v.co.x) < 0.09), default=0.0)
deep = max(back.values())
bm = bmesh.new()


def plate(outline, front, rear, mat):
    """A prism between two depths (Blender y), its rear face a little smaller."""
    mid = Vector((0, sum(z for _, z in outline) / len(outline)))
    a = [bm.verts.new(Vector((x, front, z))) for x, z in outline]
    b = [bm.verts.new(Vector((x * 0.86, rear, mid.y + (z - mid.y) * 0.9))) for x, z in outline]
    for k in range(len(a)):
        n = (k + 1) % len(a)
        bm.faces.new((a[k], a[n], b[n], b[k])).material_index = mat
    bm.faces.new(a[::-1]).material_index = mat
    bm.faces.new(b).material_index = mat


HEX = [(-0.05, 1.67), (0.05, 1.67), (0.088, 1.60), (0.062, 1.42), (0.028, 1.33), (-0.028, 1.33), (-0.062, 1.42), (-0.088, 1.60)]
plate(HEX, deep - 0.05, deep + 0.045, STEEL)
plate([(x * 0.74, 1.51 + (z - 1.51) * 0.8) for x, z in HEX], deep + 0.03, deep + 0.062, BRASS)
plate([(x * 0.5, 1.51 + (z - 1.51) * 0.62) for x, z in HEX], deep + 0.05, deep + 0.075, STEEL)
for x, z in SOCKETS.values():
    for side in (-1, 1):
        at = Vector((side * x, deep + SOCKET_BACK - 0.02, z))
        root = Vector((side * x * 0.35, deep + 0.02, z - 0.01))
        blib.cylinder(bm, root, at, 0.04, 0.036, 10, STEEL)
        way = (at - root).normalized()
        blib.cylinder(bm, at - way * 0.03, at - way * 0.008, 0.047, segments=12, mat=BRASS)
part("Mount", bm)

# --- the batons: a dark grip, a pale shaft, the light at its end apart ---
bm = bmesh.new()
tube(bm, [(-0.055, 0.009), (-0.045, 0.014), (0.01, 0.013), (0.05, 0.010)], GRIP, 8)
blib.cylinder(bm, Z * 0.045, Z * (BATON_LEN - TIP_LEN), 0.0095, 0.0075, 8, SHAFT)
part("Baton", bm)
bm = bmesh.new()
tube(bm, [(0.0, 0.0075), (TIP_LEN * 0.2, 0.0073), (TIP_LEN * 0.4, 0.007), (TIP_LEN * 0.6, 0.0066), (TIP_LEN * 0.96, 0.0045)], GLOW, 8)
part("Tip", bm)

# --- the hands: his own, copied, lighter, in the wrist's frame ---
hands = {}
for side in ("Left", "Right"):
    head, _, _ = blib.bone_world(arm, f"mixamorig:{side}Hand")
    end, _, _ = blib.bone_world(arm, f"mixamorig:{side}HandMiddle4")
    sign = 1 if side == "Left" else -1
    ob = body.copy()
    ob.data = body.data.copy()
    bpy.context.scene.collection.objects.link(ob)
    groups = {ob.vertex_groups[n].index for n in (f"mixamorig:{side}Hand", f"mixamorig:{side}HandMiddle4") if n in ob.vertex_groups}
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    layer = bm.verts.layers.deform.active
    out = [v for v in bm.verts if sum(w for g, w in v[layer].items() if g in groups) < 0.5]
    bmesh.ops.delete(bm, geom=out, context="VERTS")
    # The sleeve's rags at the wrist: only the largest piece stays.
    seen, pieces = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        piece, heap = [], [v]
        seen.add(v)
        while heap:
            u = heap.pop()
            piece.append(u)
            for e in u.link_edges:
                o = e.other_vert(u)
                if o not in seen:
                    seen.add(o)
                    heap.append(o)
        pieces.append(piece)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    # The wrist's frame: +Z along the hand, +X out from him, -Y his front.
    along = (end - head).normalized()
    front = Vector((0, -1, 0))
    front = (front - along * front.dot(along)).normalized()
    x = (-front).cross(along).normalized()
    frame = Matrix((x, -front, along)).transposed().to_4x4()
    frame.translation = head
    inside = frame.inverted() @ ob.matrix_world
    bm.transform(inside)
    bm.to_mesh(ob.data)
    bm.free()
    ob.vertex_groups.clear()
    ob.parent = None
    ob.modifiers.clear()
    ob.matrix_world = Matrix.Identity(4)
    ob.name = ob.data.name = f"Hand{side[0]}"
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    mod = ob.modifiers.new("less", "DECIMATE")
    mod.ratio = HAND_TRIS / tris
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier="less")
    ob.select_set(False)
    parts.append(ob)
    # The baton between the thumb and the first finger, on along the hand and a little ahead.
    grip = frame.inverted() @ Vector((sign * 0.499, -0.186, 1.075))
    way = (frame.to_3x3().inverted() @ Vector((sign * 0.12, -0.32, -1.0))).normalized()
    hands[side] = {"grip": list(grip), "way": list(way), "frame": [list(r) for r in frame]}

for ob in parts:
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("PART", ob.name, tris)

bpy.ops.object.select_all(action="DESELECT")
for ob in parts:
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "parts.glb"), export_format="GLB", use_selection=True,
                          export_animations=False, export_skins=False, export_yup=True, export_apply=False,
                          export_materials="EXPORT", export_image_format="NONE")
spec = {"upper": UPPER_LEN, "fore": FORE_LEN, "baton": BATON_LEN, "tip": TIP_LEN, "rests": RESTS, "hands": hands,
        "sockets": {k: [x, deep + SOCKET_BACK, z] for k, (x, z) in SOCKETS.items()}}
with open(os.path.join(OUT, "spec.json"), "w") as f:
    json.dump(spec, f, indent=1)
print("DONE", {k: round(v, 3) for k, v in back.items()})
