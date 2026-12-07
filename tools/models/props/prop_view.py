# Tier 2 props (task 28, batch A): a prop's views - front, side, top, the game's
# angle (from above, 55 degrees) - and, with SPLIT=1, its loose parts each a
# colour of its own and listed (index, triangles, bounds in metres of the file).
# EEVEE, a sun, a grey world; one JPG sheet.
#   blender -b --factory-startup -P prop_view.py -- <glb> <out.jpg>
# Env: SPLIT=1 colours and lists the parts; FOCUS=x,y,z,extent a close look too;
# SHOW=i,j,... only those parts (after SPLIT).
import math
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
work = os.path.splitext(out)[0] + "_frames"
os.makedirs(work, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if os.environ.get("SPLIT"):
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    whole = bpy.context.view_layer.objects.active
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    parts = []
    for o in meshes:
        pts = [o.matrix_world @ v.co for v in o.data.vertices]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        parts.append((o, lo, hi, sum(len(p.vertices) - 2 for p in o.data.polygons)))
    parts.sort(key=lambda p: -p[3])
    show = [int(s) for s in os.environ["SHOW"].split(",")] if os.environ.get("SHOW") else None
    palette = [(1, 0.15, 0.15), (0.15, 1, 0.15), (0.2, 0.4, 1), (1, 1, 0.15), (1, 0.2, 1), (0.15, 1, 1), (1, 0.55, 0.1), (0.6, 0.3, 1)]
    for i, (o, lo, hi, tris) in enumerate(parts):
        o.name = "Part%03d" % i
        if show is not None and i not in show:
            o.hide_render = True
            continue
        m = bpy.data.materials.new(o.name)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*palette[i % len(palette)], 1)
        o.data.materials.clear()
        o.data.materials.append(m)
        print("PART %d tris %d lo (%.3f %.3f %.3f) hi (%.3f %.3f %.3f) colour %s" % (i, tris, lo.x, lo.y, lo.z, hi.x, hi.y, hi.z, palette[i % len(palette)]))
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 520
scene.render.resolution_y = 520
scene.render.image_settings.file_format = "JPEG"
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.36, 0.4, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3.0
sun.rotation_euler = (math.radians(50), 0, math.radians(-30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
visible = [o for o in scene.objects if o.type == "MESH" and not o.hide_render]
corners = [o.matrix_world @ Vector(b) for o in visible for b in o.bound_box]
lo = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
hi = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
centre = (lo + hi) / 2
size = max(hi - lo) * 1.15
print("BOUNDS lo (%.3f %.3f %.3f) hi (%.3f %.3f %.3f)" % (lo.x, lo.y, lo.z, hi.x, hi.y, hi.z))


def shot(name, direction, target, extent):
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = extent
    cam.location = target + direction.normalized() * 20
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(work, name)
    bpy.ops.render.render(write_still=True)


# glTF +Z front comes in as Blender -Y: the front from -Y.
shot("1_front", Vector((0, -1, 0)), centre, size)
shot("2_side", Vector((1, 0, 0)), centre, size)
shot("3_top", Vector((0, 0, 1)), centre, size)
shot("4_game", Vector((0.0, -math.cos(math.radians(55)), math.sin(math.radians(55)))), centre, size)
if os.environ.get("FOCUS"):
    f = [float(v) for v in os.environ["FOCUS"].split(",")]
    shot("5_close", Vector((0.5, -1, 0.4)), Vector(f[:3]), f[3])
print("RENDERED", work)
