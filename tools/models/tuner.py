# The tuner's rig, built by hand: a fan of steel plates for each ear (FanLeft..., FanRight...: the game turns them,
# art/turning_parts.gd) on hubs with small lights, a long tuning fork in his right fist, a round
# white scale on his collar, a roll of felt under his left arm. His right hand is closed first: rig/fist.py <fixed.glb>
# <hand.glb> Right <plot.png> --mcp 0.105 --pip 0.15. Then
#   blender -b --factory-startup -P tuner.py -- <hand.glb> <out dir>       and inject.py over <hand.glb>
import math
import os
import sys

from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import implant_parts as ip  # noqa: E402

src, out = ip.args()
BLADE, BLADE_DARK = (0.60, 0.61, 0.63), (0.27, 0.275, 0.285)
p = ip.Parts(src, {"dark": ip.DARK, "steel": ip.STEEL, "light": ip.LIGHT, "felt": (0.27, 0.27, 0.275), "fold": (0.12, 0.12, 0.125),
                   "left": BLADE, "leftdark": BLADE_DARK, "right": BLADE, "rightdark": BLADE_DARK})
# His closed hand's hole from the wrist: along the hand, out of the palm; the fork: half between its tines, their length.
GRIP, TINES, LONG = (0.086, 0.040), 0.030, 0.270
SLANT = math.radians(20.0)
HEAD, NECK, SIDE, HAND = "Head", "Neck", "Spine1", "RightHand"
AHEAD, UP = Vector((0, -1, 0)), Vector((0, 0, 1))

# --- the ears: a hub on each, fifteen plates round it from beside his jaw over it and back, every second one dark
PLATES, SPREAD, INNER, LENGTH = 15, math.radians(206), 0.040, 0.190
for side, name in ((1, "left"), (-1, "right")):
    ear = Vector((side * 0.112, 0.030, 1.668))
    out_way = Vector((side * 0.62, -0.72, 0.30)).normalized()
    turn = ip.frame(out_way)
    p.disc("dark", HEAD, ear - Vector((side * 0.012, 0, 0)), (1, 0, 0), 0.040, 0.05, 28)
    p.disc("dark", HEAD, ear + out_way * 0.012, out_way, 0.050, 0.026, 32)
    p.disc("steel", HEAD, ear + out_way * 0.026, out_way, 0.038, 0.006, 32)
    for k in range(3):
        angle = math.radians(120 * k + 90)
        p.box("light", HEAD, ear + out_way * 0.031 + (turn.col[0] * math.cos(angle) + turn.col[2] * math.sin(angle)) * 0.024, (0.013, 0.006, 0.013), turn)
    # Away from his face and off his shoulders: the gap of the fan looks in and down.
    middle = math.atan2(0.72, math.copysign(1.0, turn.col[0].x * side))
    for k in range(PLATES):
        angle = middle + SPREAD * (k / (PLATES - 1) - 0.5)
        way = turn.col[0] * math.cos(angle) + turn.col[2] * math.sin(angle)
        # Each pitched against the next, as a pleat.
        pitch = 0.5 if k % 2 else -0.5
        across = way.cross(out_way)
        face = (out_way * math.cos(pitch) + across * math.sin(pitch)).normalized()
        key = name + ("dark" if k % 2 else "")
        long = LENGTH * (1.0 - 0.10 * abs(k / (PLATES - 1) - 0.5))
        far = INNER + long
        # A plate: narrow at the hub, wide and round at its end.
        half = [(0.007, INNER), (0.010, INNER + long * 0.3), (0.0195, INNER + long * 0.72), (0.0205, far - 0.018), (0.016, far - 0.006), (0.008, far)]
        p.plate(key, HEAD, ear, ip.frame(face, way), half + [(-x, z) for x, z in reversed(half)], 0.004)

# --- the scale on his collar: white, its needle and its marks dark
hit, normal, _ = p.on_skin(Vector((0, -0.6, 1.520)), Vector((0, 1, 0)))
face = Vector((0, -1.0, 0.30)).normalized()
turn = ip.frame(face)
hub = hit + face * 0.014
p.disc("dark", NECK, hub, face, 0.052, 0.032, 36)
p.disc("light", NECK, hub + face * 0.017, face, 0.043, 0.006, 36)
p.disc("dark", NECK, hub + face * 0.021, face, 0.017, 0.006, 24)
for k in range(9):
    angle = math.radians(-20 + 220 * k / 8)
    way = turn.col[0] * math.cos(angle) + turn.col[2] * math.sin(angle)
    p.box("dark", NECK, hub + face * 0.021 + way * 0.035, (0.0045, 0.003, 0.011), ip.frame(face, way))
way = (turn.col[2] + turn.col[0] * 0.5).normalized()
p.box("dark", NECK, hub + face * 0.021 + way * 0.024, (0.006, 0.003, 0.030), ip.frame(face, way))
for side in (-1, 1):
    spot, out_face, _ = p.on_skin(Vector((side * 0.060, -0.6, 1.525)), Vector((0, 1, 0)))
    p.box("light", NECK, spot + out_face * 0.003, (0.020, 0.006, 0.010), ip.frame(out_face))

# --- the fork in his fist: its stem through the hole, its two tines up past his thumb
wrist, tip = p.bone("RightHand"), p.bone("RightHandMiddle4")
along = (tip - wrist).normalized()
up = Vector((0, -1, 0))
up = (up - along * up.dot(along)).normalized()
palm = along.cross(up)
palm = palm if palm.x > 0.0 else -palm
grip = wrist + along * GRIP[0] + palm * GRIP[1]
# Aslant in the fist: his hand slopes up, the fork stands straight.
up = (up * math.cos(SLANT) + along * math.sin(SLANT)).normalized()
p.rod("steel", HAND, grip - up * 0.075, grip + up * 0.085, 0.0075, None, 16)
p.rod("dark", HAND, grip - up * 0.092, grip - up * 0.074, 0.0115, None, 18)
yoke = grip + up * (0.085 + TINES)
bow = [yoke - palm * TINES + up * LONG]
bow += [yoke - (palm * math.cos(math.pi * k / 10) + up * math.sin(math.pi * k / 10)) * TINES for k in range(11)]
bow.append(yoke + palm * TINES + up * LONG)
p.hose("steel", HAND, bow, 0.0085, 14, 1)
for k in (-1, 1):
    end = yoke + palm * TINES * k + up * LONG
    p.rod("light", HAND, end - up * 0.004, end + up * 0.010, 0.0092, None, 16)

# --- the roll of felt, its spiral on its ends
at = Vector((0.268, 0.010, 1.060))
axis = Vector((-0.10, -0.55, -1.0)).normalized()
HALF, THICK = 0.255, 0.088
p.rod("felt", SIDE, at - axis * HALF, at + axis * HALF, THICK, None, 20)
for end in (-1, 1):
    for k, radius in enumerate((0.080, 0.066, 0.052, 0.038, 0.024, 0.010)):
        p.disc("fold" if k % 2 == 0 else "felt", SIDE, at + axis * end * (HALF + 0.002 + k * 0.0012), axis, radius, 0.003, 18)
for k in (-0.55, 0.55):
    p.rod("fold", SIDE, at + axis * HALF * k - axis * 0.010, at + axis * HALF * k + axis * 0.010, THICK + 0.004, None, 20)

p.finish("Fan", out)
