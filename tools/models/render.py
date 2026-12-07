# Task 28: a sheet of a model - front, side, back, the game's angle (from above,
# 55 degrees), a close look at `focus`, and a walk frame; EEVEE, one sun, a grey
# world. JPG frames into <out dir>, glued by the caller.
#   blender -b --factory-startup -P render.py -- <glb> <out dir> <focus bone or -> [walk frame]
import math
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, out, focus = args[0], args[1], args[2]
walk = float(args[3]) if len(args) > 3 else 9.0
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for o in list(bpy.context.scene.objects):
    if o.type == "MESH" and o.parent is None and o.name.startswith("Icosphere"):
        bpy.data.objects.remove(o, do_unlink=True)
arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
# Debug: HIGHLIGHT=<mesh name> paints that mesh bright green; MULTI=1 paints each
# "Isl*" object its own colour (the legend printed).
if os.environ.get("MULTI"):
    palette = [(1, 0.1, 0.1), (0.1, 1, 0.1), (0.1, 0.3, 1), (1, 1, 0.1), (1, 0.1, 1), (0.1, 1, 1), (1, 0.5, 0.1), (0.6, 0.2, 1)]
    k = 0
    for o in sorted(bpy.context.scene.objects, key=lambda o: o.name):
        if o.type == "MESH" and o.name.startswith("Isl"):
            m = bpy.data.materials.new(o.name)
            m.use_nodes = True
            m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*palette[k % len(palette)], 1)
            for slot in o.material_slots:
                slot.material = m
            if not o.material_slots:
                o.data.materials.append(m)
            print("LEGEND", o.name, palette[k % len(palette)])
            k += 1
if os.environ.get("HIGHLIGHT"):
    green = bpy.data.materials.new("hl")
    green.use_nodes = True
    green.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.1, 1.0, 0.2, 1)
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o.name.startswith(os.environ["HIGHLIGHT"]):
            for slot in o.material_slots:
                slot.material = green
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 560
scene.render.resolution_y = 760
scene.render.image_settings.file_format = "JPEG"
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.36, 0.4, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.08 if os.environ.get("DARKWORLD") else 0.8
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 0.4 if os.environ.get("DARKWORLD") else 3.0
sun.rotation_euler = (math.radians(50), 0, math.radians(-30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
meshes = [o for o in scene.objects if o.type == "MESH"]
lo = Vector((min((o.matrix_world @ Vector(b)).x for o in meshes for b in o.bound_box), min((o.matrix_world @ Vector(b)).y for o in meshes for b in o.bound_box), 0))
hi = Vector((max((o.matrix_world @ Vector(b)).x for o in meshes for b in o.bound_box), max((o.matrix_world @ Vector(b)).y for o in meshes for b in o.bound_box), max((o.matrix_world @ Vector(b)).z for o in meshes for b in o.bound_box)))
centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, hi.z / 2))
size = max(hi.z, hi.x - lo.x) * 1.15


ONLY = os.environ.get("ONLY", "").split(",") if os.environ.get("ONLY") else None


def shot(name, direction, target, extent, ortho=True):
    if ONLY and not any(name.startswith(o) for o in ONLY):
        return
    cam.data.type = "ORTHO" if ortho else "PERSP"
    cam.data.ortho_scale = extent
    cam.location = target + direction.normalized() * 10
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(out, name)
    bpy.ops.render.render(write_still=True)


arm.data.pose_position = "REST"
bpy.context.view_layer.update()
shot("1_front", Vector((0, -1, 0)), centre, size)
shot("2_side", Vector((-1, 0, 0)), centre, size)
shot("3_back", Vector((0, 1, 0)), centre, size)
shot("4_game", Vector((0.3, -math.cos(math.radians(55)), math.sin(math.radians(55)))), centre, size)
if focus != "-":
    b = arm.data.bones[focus]
    at = arm.matrix_world @ b.head_local
    shot("5_close", Vector((-0.6, -1, 0.35)), at + Vector((0, -0.12, -0.05)), 0.7)
    shot("6_close_b", Vector((0.7, -0.6, 0.6)), at + Vector((0, -0.12, -0.05)), 0.7)
    side = -1 if at.x < 0 else 1
    shot("6c_close_back", Vector((side * 0.8, 0.9, 0.3)), at + Vector((0, 0.05, 0.05)), 0.8)
arm.data.pose_position = "POSE"
scene.frame_set(int(walk))
bpy.context.view_layer.update()
shot("7_walk", Vector((-0.8, -1, 0.3)), centre, size)
print("RENDERED", out)
