# Tier 2 props (task 28, the lead after batch A): the conveyor hazard's look (the
# floor's belt that carries the hero, Conveyor) of the same two sections - their
# legs cut (every loose part wholly under the frame), the frame sunk so the belt's
# top is FLOOR_TOP over the floor (bodies stand on the floor: the belt is drawn,
# not climbed); the belt's top faces a mesh of their own (Belt: Godot runs ribs
# over it at the hazard's speed), the rest Frame. From conveyor.py's fitted pair
# (metres, belts 0.85 wide, the straight one's belt end at x 0, the end's belt
# start at x 0).
#   blender -b --factory-startup -P conveyor_floor.py -- <fitted straight.glb> <fitted end.glb> <out straight.glb> <out end.glb>
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
BELT_H = 0.72
FLOOR_TOP = 0.06
# Under the belt's top, the frame kept this deep (its side rails); parts wholly
# under it - the legs, the cross bars - cut.
FRAME_DEEP = 0.22
# The belt's top: up-facing faces this near its height, inside its rails.
BELT_BAND = 0.02
BELT_HALF = 0.4


def convert(src, dst):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    obj.data.transform(obj.matrix_world)
    obj.matrix_world = Matrix.Identity(4)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    seen = set()
    gone = []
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
        if max(v.co.z for v in part) < BELT_H - FRAME_DEEP:
            gone.extend(part)
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    # What hangs lower still (a leg grown into the frame) flattened at the cut.
    for v in bm.verts:
        v.co.z = max(v.co.z, BELT_H - FRAME_DEEP) - (BELT_H - FLOOR_TOP)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    # The belt's top faces apart.
    belt_faces = set()
    for poly in obj.data.polygons:
        c = poly.center
        if poly.normal.z > 0.95 and abs(c.z - FLOOR_TOP) < BELT_BAND and abs(c.y) < BELT_HALF:
            belt_faces.add(poly.index)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    for poly in obj.data.polygons:
        poly.select = poly.index in belt_faces
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in parts:
        o.name = "Belt" if o is not obj else "Frame"
    pts = [v.co for v in obj.data.vertices]
    print("%s: cut %d vertices; frame z %.3f..%.3f; belt faces %d" % (dst.split("/")[-2] if "/" in dst else dst, len(gone), min(p.z for p in pts), max(p.z for p in pts), len(belt_faces)))
    bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_apply=True)


convert(args[0], args[2])
convert(args[1], args[3])
print("DONE")
