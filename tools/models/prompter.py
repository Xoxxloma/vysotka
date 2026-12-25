# The prompter's rig, built by hand: a curved glass before his eyes with the lines running on it (PromptGlass, painted by
# the game), its band and its two blocks at his temples, three microphones on booms off his mask, a folder of plays under
# his left arm, the inked first finger of his right hand out of its fist. His hands are closed first: rig/fist.py <fixed.glb> <hand.glb> Right
# <plot.png> --mcp 0.095 --pip 0.135 --mcp-deg 95 --pip-deg 110. Then
#   blender -b --factory-startup -P prompter.py -- <hand.glb> <out dir>       and inject.py over <hand.glb>
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402
import implant_parts as ip  # noqa: E402

src, out = ip.args()
p = ip.Parts(src, {"dark": ip.DARK, "steel": ip.STEEL, "light": ip.LIGHT, "paper": (0.80, 0.79, 0.76)})
HEAD, SIDE = "Head", "Spine1"
AHEAD, UP = Vector((0, -1, 0)), Vector((0, 0, 1))

# --- the glass: an arc round his face, leaning out at its top so that the game's camera sees its lines and his eyes under
MIDDLE, WIDE, LOW, HIGH = Vector((0, -0.005, 0)), math.radians(68), 1.462, 1.592
NEAR, FAR = 0.165, 0.205
STEPS = 18
def arc(angle, high):
    radius = NEAR + (FAR - NEAR) * high
    return MIDDLE + Vector((math.sin(angle) * radius, -math.cos(angle) * radius, LOW + (HIGH - LOW) * high))
mesh = bpy.data.meshes.new("PromptGlass")
points = [arc(-WIDE + 2 * WIDE * k / STEPS, high) for high in (0, 1) for k in range(STEPS + 1)]
mesh.from_pydata(points, [], [(k, k + 1, k + STEPS + 2, k + STEPS + 1) for k in range(STEPS)])
layer = mesh.uv_layers.new(name="UVMap")
for loop, data in zip(mesh.loops, layer.data):
    data.uv = ((loop.vertex_index % (STEPS + 1)) / STEPS, loop.vertex_index // (STEPS + 1))
mesh.materials.append(blib.material("t118_glass", (0.7, 0.72, 0.75), 0.0, 0.4))
glass = bpy.data.objects.new("PromptGlass", mesh)
bpy.context.scene.collection.objects.link(glass)
p.hold(glass, [{ip.BONE + HEAD: 1.0}] * len(points))
# Its lower and upper lips, thin and light: the glass's outline on a dark wall.
for high in (0, 1):
    p.hose("steel", HEAD, [arc(-WIDE + 2 * WIDE * k / 8, high) for k in range(9)], 0.0055, 10, 4)
for side in (-1, 1):
    p.hose("steel", HEAD, [arc(side * WIDE, 0), arc(side * WIDE, 1)], 0.0055, 10, 2)
    end = arc(side * WIDE, 0.5)
    block = Vector((side * 0.122, -0.012, 1.522))
    p.box("dark", HEAD, block, (0.040, 0.085, 0.066))
    p.box("steel", HEAD, (end + block) * 0.5, (0.016, abs(end.y - block.y) + 0.03, 0.034))
    p.box("light", HEAD, block + Vector((side * 0.021, -0.01, 0)), (0.006, 0.016, 0.046))
# The band round the back of his head, over his hair.
p.strap("dark", [p.on_skin(Vector((math.sin(a) * 0.5, math.cos(a) * 0.5, 1.522)), Vector((-math.sin(a), -math.cos(a), 0))) for a in [math.radians(-95 + 190 * k / 24) for k in range(25)]],
        0.036, 0.009, (0, 0, 1), {ip.BONE + HEAD: 1.0})

# --- the microphones: out of a socket on the mask's cheek, forward to his right, their heads lit
for k, (rise, reach, aside) in enumerate(((0.030, 0.150, 0.105), (0.000, 0.165, 0.080), (-0.030, 0.145, 0.045))):
    socket, normal, _ = p.on_skin(Vector((-0.045 + k * 0.012, -0.6, 1.408 + rise * 0.6)), Vector((0, 1, 0)))
    p.box("steel", HEAD, socket + normal * 0.004, (0.022, 0.018, 0.018), ip.frame(normal))
    tip = Vector((-aside - 0.03, -0.125 - reach * 0.62, 1.402 + rise * 1.1 - 0.012))
    bend = Vector((-aside * 0.9, -0.155, 1.402 + rise * 1.2 + 0.010))
    p.hose("dark", HEAD, [socket, bend, tip], 0.0065, 10, 8)
    nose = (tip - bend).normalized()
    p.rod("dark", HEAD, tip - nose * 0.012, tip + nose * 0.040, 0.0145, None, 20)
    p.disc("light", HEAD, tip + nose * 0.043, nose, 0.0135, 0.010, 20)

# --- the folder: its boards and its pages, along his left side, over the vest
turn = ip.frame(Vector((1.0, -0.42, 0.10)))
at = Vector((0.212, -0.085, 0.985))
for face in (-1, 1):
    p.box("dark", SIDE, at + turn.col[1] * face * 0.031, (0.265, 0.008, 0.350), turn)
p.box("dark", SIDE, at - turn.col[0] * 0.128, (0.012, 0.066, 0.350), turn)
p.box("paper", SIDE, at + turn.col[0] * 0.004, (0.240, 0.052, 0.326), turn)
for k in range(3):
    p.box("steel", SIDE, at + turn.col[1] * (0.012 * (k - 1)) + turn.col[2] * 0.1635, (0.232, 0.004, 0.002), turn)

p.finish("Prompt", out, [glass])
