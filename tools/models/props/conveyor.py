# Tier 2 props, batch A, Nos. 4 and 5 (the author: «конвейер собирается из двух
# частей: ширину ленты и высоту рамы подогнать в Blender, чтобы стыковались без
# щели»): the straight section (assembly_line) and the end section with its drive
# (conveyor_end) brought to one scale in metres - their belts BELT_H over the floor
# and BELT_W wide (the kit's stand-in's: its body 1.4 m deep, no unseen wall
# beside a narrow belt), the end's to the straight's, both squeezed
# along their length by one factor so the two fill the kit's LENGTH; the straight
# one's little point past its belt's end (a Meshy blob at the joint) cut. Each
# written in metres, its foot on the floor; the kit's placing printed (Godot:
# x along, z = -Blender y; KitItem centres a model by its bounds).
#   blender -b --factory-startup -P conveyor.py -- <straight.glb> <end.glb> <out straight.glb> <out end.glb>
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
src_line, src_end, dst_line, dst_end = args[0], args[1], args[2], args[3]
BELT_H = 0.72
BELT_W = 0.85
LENGTH = 4.6
# The end overlaps the straight one's belt by this (no gap at any angle).
OVERLAP = 0.03
STEP = 0.005


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    # Bake its transform into the mesh: one frame, the file's metres.
    obj.data.transform(obj.matrix_world)
    obj.matrix_world = Matrix.Identity(4)
    return obj


def belt(obj):
    """The broadest up-facing plateau high on the model: (z, y lo, y hi, x lo, x hi)."""
    mesh = obj.data
    bins = {}
    for poly in mesh.polygons:
        if poly.normal.z < 0.9:
            continue
        corners = [mesh.vertices[i].co for i in poly.vertices]
        key = round(sum(c.z for c in corners) / len(corners) / STEP)
        b = bins.setdefault(key, [0.0, 1e9, -1e9, 1e9, -1e9])
        b[0] += poly.area
        b[1] = min(b[1], min(c.y for c in corners))
        b[2] = max(b[2], max(c.y for c in corners))
        b[3] = min(b[3], min(c.x for c in corners))
        b[4] = max(b[4], max(c.x for c in corners))
    key, b = max(bins.items(), key=lambda kv: kv[1][0])
    return key * STEP, b[1], b[2], b[3], b[4]


def bounds(obj):
    vs = [v.co for v in obj.data.vertices]
    return Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))), Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))


def cut_beyond(obj, x_from):
    """Removes every loose part lying wholly past `x_from`."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    seen = set()
    gone = []
    for start in bm.verts:
        if start in seen:
            continue
        part = [start]
        seen.add(start)
        stack = [start]
        while stack:
            v = stack.pop()
            for e in v.link_edges:
                w = e.other_vert(v)
                if w not in seen:
                    seen.add(w)
                    part.append(w)
                    stack.append(w)
        if min(v.co.x for v in part) > x_from:
            gone.extend(part)
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    return len(gone)


def save(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)


# The straight one: its scale by its belt's height over its foot.
line = load(src_line)
lo, hi = bounds(line)
z, y0, y1, x0, x1 = belt(line)
gone = cut_beyond(line, x1 - 0.002)
print("LINE belt z %.3f over foot %.3f, y %.3f..%.3f, x %.3f..%.3f; cut past its end %d vertices" % (z, z - lo.z, y0, y1, x0, x1, gone))
s_line = BELT_H / (z - lo.z)
s_line_y = BELT_W / (y1 - y0)
line_belt_width = BELT_W
line_belt_mid = (y0 + y1) * 0.5
line_belt_len = (x1 - x0) * s_line
line_info = (lo, hi, z, y0, y1, x0, x1)
# The end one: its height and width to the straight one's belt.
end = load(src_end)
lo2, hi2 = bounds(end)
z2, ey0, ey1, ex0, ex1 = belt(end)
s_end_z = BELT_H / (z2 - lo2.z)
s_end_y = line_belt_width / (ey1 - ey0)
print("END belt z %.3f over foot %.3f, y %.3f..%.3f, x %.3f..%.3f" % (z2, z2 - lo2.z, ey0, ey1, ex0, ex1))
# Along: one factor k for both, the straight's belt end to the end's far side LENGTH.
line_len = (line_info[6] - lo.x) * s_line
end_len = (hi2.x - ex0) * s_end_z
k = (LENGTH + OVERLAP) / (line_len + end_len)
print("SCALES line %.3f (x %.3f, y %.3f), end z %.3f y %.3f x %.3f; along x%.2f" % (s_line, s_line * k, s_line_y, s_end_z, s_end_y, s_end_z * k, k))
# Write the end: its belt's start at x 0, its belt's middle at y 0, its foot at z 0.
end.data.transform(Matrix.Translation(Vector((-ex0, -(ey0 + ey1) * 0.5, -lo2.z))))
end.data.transform(Matrix.Diagonal(Vector((s_end_z * k, s_end_y, s_end_z, 1.0))))
elo, ehi = bounds(end)
save(dst_end)
# The straight: its belt's end at x 0, its belt's middle at y 0, its foot at z 0.
line = load(src_line)
cut_beyond(line, line_info[6] - 0.002)
line.data.transform(Matrix.Translation(Vector((-line_info[6], -line_belt_mid, -lo.z))))
line.data.transform(Matrix.Diagonal(Vector((s_line * k, s_line_y, s_line, 1.0))))
llo, lhi = bounds(line)
save(dst_line)
# The kit (Godot: x, height y, z = -Blender y): the straight from -LENGTH/2, the end
# OVERLAP back over it; each item at its bounds' middle, its size its bounds; the
# two together centred across (the end's drive juts to one side).
start = -LENGTH * 0.5 - llo.x
across = -(min(-lhi.y, -ehi.y) + max(-llo.y, -elo.y)) * 0.5
print("ACROSS %.3f to %.3f, shifted %.3f" % (min(-lhi.y, -ehi.y) + across, max(-llo.y, -elo.y) + across, across))
for name, b_lo, b_hi, shift in (("assembly_line", llo, lhi, start), ("conveyor_end", elo, ehi, start - OVERLAP)):
    size = b_hi - b_lo
    mid = (b_lo + b_hi) * 0.5
    print("KIT %s position (%.3f, 0, %.3f) size (%.3f, %.3f, %.3f)" % (name, mid.x + shift, -mid.y + across, size.x, size.z, size.y))
print("BELT width %.3f, height %.3f" % (line_belt_width, BELT_H))
print("DONE")
