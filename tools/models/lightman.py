# The lightman's things, built by hand after his portrait (assets/characters/lightman/portrait/portrait_1.png): a lens
# seated in his right eye's socket with a small clamp over and under it, a thin ribbon from it over his temple and down
# behind his ear into his collar, headphones round his neck. His arms are his own; the spotlight is his room's
# (nb_spotlight).
#   blender -b --factory-startup -P lightman.py -- <fixed.glb> <out dir>       and inject.py over <fixed.glb>
import math
import os
import sys

from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import implant_parts as ip  # noqa: E402

src, out = ip.args()
p = ip.Parts(src, {"dark": ip.DARK, "steel": (0.30, 0.305, 0.315), "glass": (0.17, 0.18, 0.20), "light": ip.LIGHT})
AHEAD, UP = Vector((0, -1, 0)), Vector((0, 0, 1))
HEAD, CHEST = "Head", "Spine2"

# --- the lens: a flange in the socket, a neck, the barrel with its two ribbed rings, a deep glass
eye, _, _ = p.on_skin(Vector((-0.036, -0.6, 1.655)), Vector((0, 1, 0)))
way = Vector((-0.10, -1.0, 0.10)).normalized()
p.lathe("dark", HEAD, eye, way, ((-0.030, 0.026), (0.004, 0.028), (0.010, 0.027), (0.014, 0.022), (0.026, 0.022), (0.030, 0.027), (0.046, 0.028), (0.050, 0.030),
                                 (0.080, 0.031), (0.084, 0.034), (0.098, 0.034), (0.100, 0.032), (0.100, 0.027), (0.090, 0.024)))
p.lathe("steel", HEAD, eye, way, ((0.030, 0.0285), (0.031, 0.0295), (0.037, 0.0295), (0.038, 0.0285)))
p.lathe("steel", HEAD, eye, way, ((0.086, 0.0345), (0.087, 0.0352), (0.091, 0.0352), (0.092, 0.0345)))
p.lathe("glass", HEAD, eye, way, ((0.086, 0.0255), (0.090, 0.0245), (0.093, 0.017), (0.0945, 0.008), (0.095, 0.002)))
turn = ip.frame(way)
# The light in the glass, off its middle.
p.lathe("light", HEAD, eye + turn.col[0] * -0.009 + turn.col[2] * 0.010, way, ((0.090, 0.0055), (0.0955, 0.0050), (0.0965, 0.003)), 14)
for high in (1, -1):
    at = eye + way * 0.018 + turn.col[2] * high * 0.030
    p.box("dark", HEAD, at, (0.030, 0.026, 0.020), turn)
    for side in (-1, 1):
        p.lathe("light", HEAD, at + turn.col[0] * side * 0.0075 + way * 0.012, way, ((0.0, 0.0034), (0.0025, 0.0030)), 10)

# --- the ribbon: from under the lens's flange over the cheekbone, under the ear, down the neck into the collar
spots = []
for start, to in (((-0.30, -0.42, 1.652), (-0.050, -0.055, 1.652)), ((-0.40, -0.24, 1.628), (-0.055, -0.030, 1.628)), ((-0.42, -0.12, 1.596), (-0.055, -0.012, 1.592)),
                  ((-0.42, -0.03, 1.565), (-0.050, 0.008, 1.562)), ((-0.42, 0.04, 1.545), (-0.045, 0.028, 1.542)), ((-0.42, 0.07, 1.525), (-0.040, 0.038, 1.523)),
                  ((-0.42, 0.09, 1.505), (-0.040, 0.045, 1.503))):
    spots.append(p.on_skin(Vector(start), (Vector(to) - Vector(start)).normalized()))
line = [q[0] + q[1] * 0.001 for q in spots]
line = [eye + way * 0.004 - turn.col[0] * 0.016] + line + [line[-1] + Vector((0.004, 0.006, -0.045))]
def nape(share):
    low = min(max((share - 0.62) * 4.0, 0.0), 1.0)
    return {ip.BONE + HEAD: 1.0 - low, ip.BONE + "Neck": low}
for shift in (-0.0035, 0.0035):
    p.hose("dark", nape, [q + UP * shift for q in line], 0.0042, 8, 5)

# --- the headphones: the band round his nape down into both cups, the cups on his collarbones
for side in (-1, 1):
    cup = Vector((side * 0.092, -0.068, 1.425))
    face = Vector((side * 0.72, -0.66, 0.20)).normalized()
    p.lathe("dark", CHEST, cup, face, ((-0.024, 0.026), (-0.023, 0.036), (-0.014, 0.042), (-0.004, 0.042), (0.000, 0.037), (0.002, 0.037), (0.004, 0.041), (0.016, 0.040), (0.022, 0.034), (0.024, 0.026)), 28)
    p.lathe("steel", CHEST, cup, face, ((0.022, 0.029), (0.0255, 0.028), (0.0265, 0.024)), 28)
    # The yoke from the band's end over the cup's back.
    p.hose("steel", CHEST, [cup + face * 0.012 + UP * 0.030, cup + face * 0.006 + Vector((side * 0.008, 0.012, 0.052)), Vector((side * 0.104, -0.020, 1.486))], 0.0062, 8, 6)
p.hose("dark", CHEST, [Vector((-0.103, -0.028, 1.478)), Vector((-0.108, 0.012, 1.490)), Vector((-0.093, 0.066, 1.499)), Vector((-0.052, 0.106, 1.503)), Vector((0, 0.119, 1.504)),
                       Vector((0.052, 0.106, 1.503)), Vector((0.093, 0.066, 1.499)), Vector((0.108, 0.012, 1.490)), Vector((0.103, -0.028, 1.478))], 0.0095, 10, 6)

p.finish("Lightman", out)
