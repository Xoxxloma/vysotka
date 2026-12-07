# Tier 2 props, batch C, No. 49: the scanning gate of the checkpoint, cut so its
# posts stand GAP apart (the lead: across the whole cargo gate, its posts flush
# with the turnstiles' rows - R-55, flush or 2.5 m; no axis of the posts
# stretched - only the bar between them, a plain prism with its dim panel):
#   Left  - the left post with its cap (as the gate faces +z in glTF: its -x side);
#   Right - the right post with its cap;
#   Bar   - the bar between the caps (its screen), stretched along x to span them.
# In metres, HEIGHT tall; each post's footprint middle at its own origin, its foot
# at y 0; the bar's middle at the origin, its foot at its height over the floor
# (BarLow printed), its length GAP + the posts' inner faces' slack. The model's
# frame in Blender: z up, its front -y; out as glTF (y up, front +z).
#   blender -b --factory-startup -P scan_gate.py -- <model.glb> <out dir> [inspect | <gap m>]
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, out_dir = args[0], args[1]
inspect = len(args) > 2 and args[2] == "inspect"
HEIGHT = 2.3
# The way between the posts' inner faces: the cargo gate's 4.7 m less two posts.
GAP = float(args[2]) if len(args) > 2 and not inspect else 4.252

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
obj.data.transform(obj.matrix_world)
obj.matrix_world = Matrix.Identity(4)
mesh = obj.data
pts = [v.co.copy() for v in mesh.vertices]
lo_all = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi_all = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
print("BOX %s .. %s" % (tuple(round(c, 3) for c in lo_all), tuple(round(c, 3) for c in hi_all)))

# Loose parts and their boxes.
bm = bmesh.new()
bm.from_mesh(mesh)
bm.verts.ensure_lookup_table()
seen = set()
parts = []
for start in bm.verts:
    if start.index in seen:
        continue
    part = [start.index]
    seen.add(start.index)
    stack = [start]
    while stack:
        v = stack.pop()
        for e in v.link_edges:
            w = e.other_vert(v)
            if w.index not in seen:
                seen.add(w.index)
                part.append(w.index)
                stack.append(w)
    cs = [pts[i] for i in part]
    lo = Vector((min(p.x for p in cs), min(p.y for p in cs), min(p.z for p in cs)))
    hi = Vector((max(p.x for p in cs), max(p.y for p in cs), max(p.z for p in cs)))
    parts.append((part, lo, hi))
bm.free()
parts.sort(key=lambda p: (p[1].z, p[1].x))
for index, (part, lo, hi) in enumerate(parts):
    print("PART %2d verts %4d x %.3f..%.3f y %.3f..%.3f z %.3f..%.3f" % (index, len(part), lo.x, hi.x, lo.y, hi.y, lo.z, hi.z))
if inspect:
    print("DONE inspect")
    sys.exit(0)

# The parts: wholly on one side - a post's (its cap too); across the middle - the bar.
kind_of = {}
for part, lo, hi in parts:
    kind = "left" if hi.x <= 0.0 else ("right" if lo.x >= 0.0 else "bar")
    for i in part:
        kind_of[i] = kind
count = {}
for k in kind_of.values():
    count[k] = count.get(k, 0) + 1
print("VERTICES by kind", count)
scale = HEIGHT / (hi_all.z - lo_all.z)
# The posts' inner faces (the narrowest way between them), in metres.
inner = min(abs(pts[i].x) for i, k in kind_of.items() if k != "bar") * scale
shift = (GAP * 0.5 - inner)
print("SCALE %.4f, inner half-way %.3f m, each post moved out %.3f m" % (scale, inner, shift))
middle = Vector(((lo_all.x + hi_all.x) * 0.5, (lo_all.y + hi_all.y) * 0.5, lo_all.z))


def placed(co, kind):
    p = (co - middle) * scale
    if kind == "left":
        p.x -= shift
    elif kind == "right":
        p.x += shift
    else:
        # The bar: its halves moved out with the posts, its middle faces stretched.
        p.x += shift if p.x > 0.0 else (-shift if p.x < 0.0 else 0.0)
    return p


def piece(name, keep):
    """A copy of the mesh with only `keep`'s kinds' faces, placed (metres)."""
    copy = obj.copy()
    copy.data = obj.data.copy()
    copy.name = name
    copy.data.name = name
    bpy.context.scene.collection.objects.link(copy)
    pbm = bmesh.new()
    pbm.from_mesh(copy.data)
    pbm.verts.ensure_lookup_table()
    gone = [v for v in pbm.verts if kind_of.get(v.index) not in keep]
    for v in pbm.verts:
        if kind_of.get(v.index) in keep:
            v.co = placed(v.co, kind_of[v.index])
    bmesh.ops.delete(pbm, geom=gone, context="VERTS")
    pbm.to_mesh(copy.data)
    pbm.free()
    copy.data.update()
    return copy


def box_of(o):
    cs = [v.co for v in o.data.vertices]
    return (Vector((min(p.x for p in cs), min(p.y for p in cs), min(p.z for p in cs))),
            Vector((max(p.x for p in cs), max(p.y for p in cs), max(p.z for p in cs))))


gate = piece("ScanGate", ("left", "bar"))
post = piece("ScanGatePost", ("right",))
left_only = piece("LeftOnly", ("left",))
bpy.data.objects.remove(obj, do_unlink=True)
# Each post's footprint middle (x, y) at its own origin.
left_lo, left_hi = box_of(left_only)
left_mid = Vector(((left_lo.x + left_hi.x) * 0.5, (left_lo.y + left_hi.y) * 0.5, 0.0))
bpy.data.objects.remove(left_only, do_unlink=True)
right_lo, right_hi = box_of(post)
right_mid = Vector(((right_lo.x + right_hi.x) * 0.5, (right_lo.y + right_hi.y) * 0.5, 0.0))
for o, mid in ((gate, left_mid), (post, right_mid)):
    for v in o.data.vertices:
        v.co -= mid
    o.data.update()
g_lo, g_hi = box_of(gate)
p_lo, p_hi = box_of(post)
print("POST footprint %.3f x %.3f m (x, depth), %.3f m tall" % (left_hi.x - left_lo.x, left_hi.y - left_lo.y, left_hi.z - left_lo.z))
print("POSTS apart (middles) %.3f m, the way between their inner faces %.3f m" % (right_mid.x - left_mid.x, right_lo.x - left_hi.x))
print("GATE piece box x %.3f..%.3f depth %.3f..%.3f z %.3f..%.3f (its box middle x %.3f off the post's)" % (g_lo.x, g_hi.x, g_lo.y, g_hi.y, g_lo.z, g_hi.z, (g_lo.x + g_hi.x) * 0.5))
print("RIGHT post box x %.3f..%.3f depth %.3f..%.3f z %.3f..%.3f" % (p_lo.x, p_hi.x, p_lo.y, p_hi.y, p_lo.z, p_hi.z))
bar_low = min(v.co.z for v in gate.data.vertices if v.co.x > (left_hi.x - left_mid.x) + 0.01)
print("BAR its underside over the floor %.3f m" % bar_low)
for o, name in ((gate, "scan_gate"), (post, "scan_gate_post")):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    path = "%s/%s.glb" % (out_dir, name)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True)
    print("WROTE", path)
print("DONE")
