# Tier 2 props, No. 19, task 30.8 (the author: «роборуки в центре тоже что-то
# делают»): the pouring robot cut into its moving parts - the model's geometry
# untouched, its loose parts sorted by where they are, each part's origin at
# its joint, each the child of the one it rides on (Godot's FoundryMotion turns
# them; the base is still and alone takes the overlays and the ports):
#   Base     - the pedestal (under the turntable's top);
#   Turret   - the turntable, the shoulder's housing, its cable: turns about the
#              upright through the turntable's middle;
#   LowerArm - from the shoulder up to the elbow: tilts about the shoulder's axle;
#   UpperArm - the elbow's hub, the arm, the wrist and the cup's bail: tilts
#              about the elbow's axle;
#   Cup      - the cup on its bail: tips about the bail's top under the wrist's
#              bracket (pours).
# The joints read off the model (its side view, its round hubs' middles) in its
# file's glTF units: y up, its front +z (the cup's spout), x across.
# Blender's z up, its front -y: glTF (x, y, z) is Blender (x, -z, y).
#   blender -b --factory-startup -P pour_robot.py -- <model.glb> <out.glb>
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, dst = args[0], args[1]
# glTF units: the turntable's top; the shoulder's, the elbow's axles (y, z);
# the turntable's upright (x, z); where the cup's bail ends (its bar over it).
TURNTABLE_TOP = -0.205
SHOULDER = (-0.094, -0.123)
ELBOW = (0.355, -0.343)
TURN_AXIS = (0.0, -0.155)
ARM_FROM = -0.06
CUP_FRONT = 0.25
CUP_TOP = 0.235
BAIL_FROM = 0.215
# The cup's trunnions: small parts by its rim, at this height (glTF y) - only
# counted; the cup's bail's top within CROWN of its highest point.
TRUNNION_Y = (0.17, 0.23)
TRUNNION_MOST = 0.045
CROWN = 0.012


def gl(co):
    return Vector((co.x, co.z, -co.y))


def bl(x, y, z):
    return Vector((x, -z, y))


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
# Each mesh in world space, no parent (the importer's root node goes).
for o in meshes:
    world = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = Matrix.Identity(4)
    o.data.transform(world)
if len(meshes) > 1:
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
obj = meshes[0]
for o in list(bpy.context.scene.objects):
    if o is not obj:
        bpy.data.objects.remove(o)


def sort_parts(mesh):
    """Each vertex's part by where its loose part is; the cup's trunnions' middles."""
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    seen = set()
    kinds = {}
    found = []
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
        pts = [gl(v.co) for v in part]
        mean = sum(pts, Vector()) / len(pts)
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        if mean.y < TURNTABLE_TOP:
            kind = "Base"
        elif mean.z > CUP_FRONT and mean.y < CUP_TOP:
            kind = "UpperArm" if mean.y > BAIL_FROM else "Cup"
            size = hi - lo
            if kind == "Cup" and TRUNNION_Y[0] < mean.y < TRUNNION_Y[1] and max(size.x, size.y, size.z) < TRUNNION_MOST:
                found.append((lo + hi) * 0.5)
        elif mean.y >= CUP_TOP:
            kind = "UpperArm"
        elif mean.y >= ARM_FROM:
            kind = "LowerArm"
        else:
            kind = "Turret"
        for v in part:
            kinds[v.index] = kind
    bm.free()
    return kinds, found


kind_of, trunnions = sort_parts(obj.data)
cup_pts = [gl(obj.data.vertices[i].co) for i, k in kind_of.items() if k == "Cup"]
# The cup hangs on its bail from the wrist's bracket: it tips about the bail's
# top (where the bracket holds it), so nothing parts from the arm.
cup_top = max(p.y for p in cup_pts)
crown = [p for p in cup_pts if p.y > cup_top - CROWN]
hang = sum(crown, Vector()) / len(crown)
cup_x = (min(p.x for p in cup_pts) + max(p.x for p in cup_pts)) * 0.5
print("CUP HANG y %.3f z %.3f (%d points; trunnions %d)" % (cup_top, hang.z, len(crown), len(trunnions)))

joints = {
    "Turret": bl(TURN_AXIS[0], TURNTABLE_TOP, TURN_AXIS[1]),
    "LowerArm": bl(0.0, SHOULDER[0], SHOULDER[1]),
    "UpperArm": bl(0.0, ELBOW[0], ELBOW[1]),
    "Cup": bl(cup_x, cup_top, hang.z),
}
parents = {"Turret": "Base", "LowerArm": "Turret", "UpperArm": "LowerArm", "Cup": "UpperArm"}
obj.name = "Base"
obj.data.name = "Base"
objects = {"Base": obj}
for name in ["Cup", "UpperArm", "LowerArm", "Turret"]:
    kind_of, _ = sort_parts(obj.data)
    before = set(o.name for o in bpy.context.scene.objects)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    for poly in obj.data.polygons:
        poly.select = all(kind_of.get(i) == name for i in poly.vertices)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    part = next(o for o in bpy.context.scene.objects if o.name not in before)
    part.name = name
    part.data.name = name
    objects[name] = part
    print("PART %s %d vertices" % (name, len(part.data.vertices)))
print("PART Base %d vertices" % len(obj.data.vertices))

# Each part's origin at its joint, then each the child of the part it rides on.
for name, at in joints.items():
    part = objects[name]
    part.data.transform(Matrix.Translation(-at))
    part.location = at
    print("JOINT %s glTF (%.3f %.3f %.3f)" % (name, at.x, at.z, -at.y))
bpy.context.view_layer.update()
for name, parent in parents.items():
    child = objects[name]
    world = child.matrix_world.copy()
    child.parent = objects[parent]
    child.matrix_parent_inverse = Matrix.Identity(4)
    child.matrix_world = world
bpy.context.view_layer.update()
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_apply=True)
print("DONE", dst)
