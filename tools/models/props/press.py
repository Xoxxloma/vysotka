# Tier 2 props, batch A, No. 6: the hydraulic press on its hazard (MachinePress:
# a plate 2 x 2 m of the floor; its head HEAD_REST 3 m over it falls to 0.12 and
# rises). The model cut into three, in metres, the plate's middle at the origin:
#   Frame - its posts on two sides of the plate (x; the lead: no axis stretched
#           over ~1.15 - only the posts, plain prisms, lengthened so the head
#           rests under the crown at HEAD_REST) and the crown with its cylinders;
#           the bed under them cut (the plate and its band are the game's);
#   Head  - the die and its bolts, scaled HEAD_GROW (one factor: the die about
#           the plate's size), its foot at y 0 (the game moves it);
#   Ram   - the cylinder from the die up into the crown, its foot at y 0, 1 m
#           long (the game stretches it from the head to the crown);
# and points: Crown (the crown's underside, where the ram enters), Beacon (a
# corner of the crown's top, the warning beacon's place). The model's own
# frame: z up, its front -y (Blender); out as glTF (y up, front +z).
#   blender -b --factory-startup -P press.py -- <model.glb> <out.glb> [scale]
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, dst = args[0], args[1]
# The model's file units: its bed's top, the crown's underside.
BED_TOP = -0.33
CROWN_LOW = 0.10
# The die and its bolts; the ram (inside the posts' box, by height).
DIE_BOX = (Vector((-0.16, -0.16, -0.14)), Vector((0.16, 0.16, -0.04)))
RAM_BOX = (Vector((-0.11, -0.11, -0.07)), Vector((0.11, 0.12, 0.137)))
# The ram rises from the die's top (its flange under the crown, from 0.104, is the frame's).
RAM_FROM_BELOW = 0.0
SCALE = float(args[2]) if len(args) > 2 else 3.8
HEAD_REST = 3.0
HEAD_GROW = 1.75
# The crown's underside over the floor: the die resting under it with this room.
CROWN_ROOM = 0.15

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
obj.data.transform(obj.matrix_world)
obj.matrix_world = Matrix.Identity(4)
mesh = obj.data
pts = [v.co.copy() for v in mesh.vertices]
centre = Vector(((min(p.x for p in pts) + max(p.x for p in pts)) * 0.5, (min(p.y for p in pts) + max(p.y for p in pts)) * 0.5, 0.0))


def inside(lo, hi, box):
    return all(box[0][i] <= lo[i] and hi[i] <= box[1][i] for i in range(3))


# Loose parts sorted into bed, head, ram, frame.
bm = bmesh.new()
bm.from_mesh(mesh)
bm.verts.ensure_lookup_table()
seen = set()
kind_of = {}
for start in bm.verts:
    if start.index in seen:
        continue
    part = [start]
    seen.add(start.index)
    stack = [start]
    while stack:
        v = stack.pop()
        for e in v.link_edges:
            w = e.other_vert(v)
            if w.index not in seen:
                seen.add(w.index)
                part.append(w)
                stack.append(w)
    lo = Vector((min(v.co.x for v in part), min(v.co.y for v in part), min(v.co.z for v in part)))
    hi = Vector((max(v.co.x for v in part), max(v.co.y for v in part), max(v.co.z for v in part)))
    if hi.z <= BED_TOP + 0.01:
        kind = "bed"
    elif inside(lo, hi, DIE_BOX):
        kind = "head"
    elif inside(lo, hi, RAM_BOX) and lo.z < RAM_FROM_BELOW:
        kind = "ram"
    else:
        kind = "frame"
    for v in part:
        kind_of[v.index] = kind
bm.free()
count = {}
for k in kind_of.values():
    count[k] = count.get(k, 0) + 1
print("VERTICES by kind", count)
die_top = max(pts[i].z for i, k in kind_of.items() if k == "head")
die_low = min(pts[i].z for i, k in kind_of.items() if k == "head")
head_thick = (die_top - die_low) * SCALE * HEAD_GROW
crown_at = HEAD_REST + head_thick + CROWN_ROOM
print("HEAD thick %.3f m, the crown's underside at %.3f m" % (head_thick, crown_at))


def piece(name, keep):
    """A copy of the mesh with only `keep`'s kind's faces."""
    copy = obj.copy()
    copy.data = obj.data.copy()
    copy.name = name
    copy.data.name = name
    bpy.context.scene.collection.objects.link(copy)
    pbm = bmesh.new()
    pbm.from_mesh(copy.data)
    pbm.verts.ensure_lookup_table()
    gone = [v for v in pbm.verts if kind_of.get(v.index) != keep]
    bmesh.ops.delete(pbm, geom=gone, context="VERTS")
    pbm.to_mesh(copy.data)
    pbm.free()
    return copy


frame = piece("Frame", "frame")
head = piece("Head", "head")
ram = piece("Ram", "ram")
bpy.data.objects.remove(obj, do_unlink=True)
# The frame: centred, scaled; its posts' band (bed top to crown's underside)
# lengthened so the crown's underside is at crown_at; the crown moved up whole.
band_low = BED_TOP * SCALE
band_high = CROWN_LOW * SCALE
for v in frame.data.vertices:
    p = (v.co - centre) * SCALE
    if p.z <= band_high:
        z = (p.z - band_low) / (band_high - band_low) * crown_at
    else:
        z = crown_at + (p.z - band_high)
    v.co = Vector((p.x, p.y, max(z, 0.0)))
# The head: scaled by HEAD_GROW about its middle, its foot at 0.
hpts = [v.co for v in head.data.vertices]
hmid = Vector(((min(p.x for p in hpts) + max(p.x for p in hpts)) * 0.5, (min(p.y for p in hpts) + max(p.y for p in hpts)) * 0.5, die_low))
for v in head.data.vertices:
    v.co = (v.co - hmid) * SCALE * HEAD_GROW
# The ram: its foot at 0, 1 m long, its middle over the head's.
rpts = [v.co for v in ram.data.vertices]
r_low = min(p.z for p in rpts)
r_high = max(p.z for p in rpts)
for v in ram.data.vertices:
    p = v.co - Vector((hmid.x, hmid.y, r_low))
    v.co = Vector((p.x * SCALE, p.y * SCALE, p.z / (r_high - r_low)))
for o in (frame, head, ram):
    o.data.update()
fpts = [v.co for v in frame.data.vertices]
crown_top = max(p.z for p in fpts)
x_hi = max(p.x for p in fpts)
y_lo = min(p.y for p in fpts)
print("FRAME x %.3f..%.3f y %.3f..%.3f top %.3f" % (min(p.x for p in fpts), x_hi, y_lo, max(p.y for p in fpts), crown_top))
hp = [v.co for v in head.data.vertices]
print("HEAD x %.3f..%.3f y %.3f..%.3f z %.3f..%.3f" % (min(p.x for p in hp), max(p.x for p in hp), min(p.y for p in hp), max(p.y for p in hp), min(p.z for p in hp), max(p.z for p in hp)))
rp = [v.co for v in ram.data.vertices]
print("RAM radius %.3f" % (max(max(abs(p.x), abs(p.y)) for p in rp)))
# The points: where the ram enters the crown; the beacon on a front corner of the crown's top.
top_pts = [p for p in fpts if p.z > crown_top - 0.6]
for name, at in (("Crown", Vector((0.0, 0.0, crown_at))), ("Beacon", Vector((max(p.x for p in top_pts) - 0.15, min(p.y for p in top_pts) + 0.15, crown_at + 0.35)))):
    empty = bpy.data.objects.new(name, None)
    empty.location = at
    bpy.context.scene.collection.objects.link(empty)
    print("POINT %s (%.3f %.3f %.3f)" % (name, at.x, at.y, at.z))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_apply=True)
print("DONE", dst)
