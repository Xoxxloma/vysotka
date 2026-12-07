# The press written by press.py as the game puts it: the plate 2 x 2 m (a flat
# striped box), the frame, the head at `head_y` and the ram stretched from the
# head's top to the Crown point; front, the game's angle (55 degrees from the
# south). JPG frames.
#   blender -b --factory-startup -P press_view.py -- <press.glb> <out dir> <tag> <head_y>
import math
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, out, tag, head_y = args[0], args[1], args[2], float(args[3])
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
objs = {o.name: o for o in bpy.context.scene.objects}
head = objs["Head"]
ram = objs["Ram"]
crown = objs["Crown"].location.z
head_top = max((head.matrix_world @ v.co).z for v in head.data.vertices)
head.location.z += head_y
ram.location.z = head_y + head_top
ram.scale.z = max(crown - (head_y + head_top), 0.01)
bpy.ops.mesh.primitive_plane_add(size=2.0, location=(0, 0, 0.01))
plate = bpy.context.active_object
m = bpy.data.materials.new("plate")
m.use_nodes = True
m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.6, 0.5, 0.1, 1)
plate.data.materials.append(m)
bpy.ops.mesh.primitive_plane_add(size=12.0, location=(0, 0, 0))
floor = bpy.context.active_object
fm = bpy.data.materials.new("floor")
fm.use_nodes = True
fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.25, 0.25, 0.27, 1)
floor.data.materials.append(fm)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 600
scene.render.resolution_y = 600
scene.render.image_settings.file_format = "JPEG"
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.36, 0.4, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3.0
sun.rotation_euler = (math.radians(40), 0, math.radians(-30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam


def shot(name, direction, target, extent):
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = extent
    cam.location = target + direction.normalized() * 30
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(out, "%s_%s" % (tag, name))
    bpy.ops.render.render(write_still=True)


# glTF +z front comes in as Blender -y: the game's camera from -y, 55 degrees down.
shot("1_front", Vector((0, -1, 0)), Vector((0, 0, 2.6)), 6.5)
shot("2_game", Vector((0, -math.cos(math.radians(55)), math.sin(math.radians(55)))), Vector((0, 0, 1.5)), 7.0)
print("RENDERED")
