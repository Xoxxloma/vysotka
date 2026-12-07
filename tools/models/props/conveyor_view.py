# The two conveyor parts written by conveyor.py, put together as the kit puts them
# (the end OVERLAP back over the straight one's belt end, both at x 0 there):
# front, top, the game's angle and the joint close; JPG frames.
#   blender -b --factory-startup -P conveyor_view.py -- <straight.glb> <end.glb> <out dir>
import math
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src_line, src_end, out = args[0], args[1], args[2]
OVERLAP = 0.03
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src_line)
bpy.ops.import_scene.gltf(filepath=src_end)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
meshes[-1].location.x -= OVERLAP
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 900
scene.render.resolution_y = 500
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


def shot(name, direction, target, extent):
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = extent
    cam.location = target + direction.normalized() * 20
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(out, name)
    bpy.ops.render.render(write_still=True)


bpy.context.view_layer.update()
corners = [o.matrix_world @ Vector(b) for o in meshes for b in o.bound_box]
lo = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
hi = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
centre = (lo + hi) / 2
print("ASSEMBLED lo (%.3f %.3f %.3f) hi (%.3f %.3f %.3f)" % (*lo, *hi))
shot("1_front", Vector((0, -1, 0)), centre, (hi.x - lo.x) * 1.05)
shot("2_top", Vector((0, 0, 1)), centre, (hi.x - lo.x) * 1.05)
shot("3_game", Vector((0.0, -math.cos(math.radians(55)), math.sin(math.radians(55)))), centre, (hi.x - lo.x) * 1.05)
joint = Vector((0.0, 0.0, 0.6))
shot("4_joint", Vector((0.4, -1, 0.5)), joint, 1.2)
shot("5_joint_top", Vector((0.0, -0.3, 1)), joint, 1.2)
print("RENDERED", out)
