# Tier 2 props, batch B/C: the hanging ones' points for Godot's chains (as the
# ladle's, ladle.py) - the models as Meshy made them, their geometry untouched.
#   crane_bridge (No. 7, the crane's hook with its crate): Chain - its pulley
#     block's shackle's top, the middle: Godot's chain from there up to the
#     bridge's trolley.
#   chain_hoist (No. 24, the chain hoist on its beam): its hook (the loose parts
#     wholly under its body) apart as Hook, its origin at its top (Godot lowers it
#     as one); ChainTop - its body's underside over the hook: Godot's chain from
#     there down to the Hook's origin.
# Blender's z up (glTF y), its front -y (glTF +z).
#   blender -b --factory-startup -P hoist.py -- <crane_bridge|chain_hoist> <model.glb> <out.glb>
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
kind, src, dst = args[0], args[1], args[2]
# The chain hoist's body's underside (its hook's parts wholly under it).
HOOK_BELOW = -0.12
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
obj.data.transform(obj.matrix_world)
obj.matrix_world = Matrix.Identity(4)
pts = [v.co.copy() for v in obj.data.vertices]
hi_z = max(p.z for p in pts)


def point(name, at, parent=None):
    empty = bpy.data.objects.new(name, None)
    empty.location = at
    bpy.context.scene.collection.objects.link(empty)
    if parent is not None:
        empty.parent = parent
        empty.matrix_parent_inverse = parent.matrix_world.inverted()
    print("POINT %s (%.3f %.3f %.3f)" % (name, at.x, at.y, at.z))
    return empty


if kind == "crane_bridge":
    top = [p for p in pts if p.z > hi_z - 0.03]
    at = Vector((sum(p.x for p in top) / len(top), sum(p.y for p in top) / len(top), hi_z))
    point("Chain", at)
else:
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    seen = set()
    hook = set()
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
        if max(v.co.z for v in part) < HOOK_BELOW:
            hook.update(v.index for v in part)
    bm.free()
    hook_pts = [pts[i] for i in hook]
    top = max(p.z for p in hook_pts)
    crown = [p for p in hook_pts if p.z > top - 0.02]
    hook_top = Vector((sum(p.x for p in crown) / len(crown), sum(p.y for p in crown) / len(crown), top))
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    for poly in obj.data.polygons:
        poly.select = all(i in hook for i in poly.vertices)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    part = next(o for o in bpy.context.scene.objects if o.type == "MESH" and o is not obj)
    part.name = "Hook"
    obj.name = "Hoist"
    # Its origin at its top: lowered as one in Godot.
    part.data.transform(Matrix.Translation(-hook_top))
    part.location = hook_top
    point("ChainTop", Vector((hook_top.x, hook_top.y, HOOK_BELOW + 0.005)))
    print("HOOK %d vertices, its top (%.3f %.3f %.3f)" % (len(hook), hook_top.x, hook_top.y, hook_top.z))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_apply=True)
print("DONE", dst)
