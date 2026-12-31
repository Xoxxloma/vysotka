# The delivery man's load, built by hand after his portrait: a low round-edged case close on his back with one parcel on
# it, webbing round each shoulder and back under the arm to the case, a strap across his chest with a thin screen and its
# white arrow on it, goggles pushed up on his forehead; a small cover and one light on each carbon knee.
# First his legs below the knee are put wholly on their bones (rig/box_to_bone.py: 0.21-0.60 m on Leg, below on Foot;
# soft, they bent as hoses) and their black drawn up to a dark grey that shows on a dark floor (rig/recolor_region.py
# --box -0.4 0.4 -0.1 0.75 -0.4 0.4 --joints LeftUpLeg,RightUpLeg,LeftLeg,LeftFoot,LeftToeBase,RightLeg,RightFoot,RightToeBase --hue 0.6
# --sat 0.04 --gain 2.4 --min-value 0 --flat 0.8 --whole); his hands closed and laid at rest (rig/close_holes.py, rig/rest_hand.py ... both). Then
#   blender -b --factory-startup -P delivery_man.py -- <legs.glb> <out dir>       and inject.py over <legs.glb>
import math
import os
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import implant_parts as ip  # noqa: E402

src, out = ip.args()
p = ip.Parts(src, {"dark": ip.DARK, "steel": (0.30, 0.305, 0.32), "case": (0.235, 0.24, 0.25), "lens": (0.33, 0.35, 0.37), "card": (0.42, 0.33, 0.245), "tape": (0.56, 0.54, 0.50), "light": ip.LIGHT})
AHEAD, UP = Vector((0, -1, 0)), Vector((0, 0, 1))
BACK, HEAD = "Spine2", "Head"

# --- the case against his back, a band under its lid, a light on each side; the parcel under its strap
SIZE = Vector((0.37, 0.19, 0.44))
MIDDLE = 1.235
back = max(p.torso.ray_cast(Vector((x, 0.6, z)), AHEAD)[0].y for x in (-0.12, 0.0, 0.12) for z in (1.10, 1.2, 1.3, 1.4))
CASE = Vector((0, back - 0.010 + SIZE.y * 0.5, MIDDLE))
p.block("case", BACK, CASE, SIZE, None, 0.030, 4)
p.block("dark", BACK, CASE + Vector((0, 0, 0.125)), (SIZE.x + 0.008, SIZE.y + 0.008, 0.022), None, 0.010, 3)
for side in (-1, 1):
    p.block("light", BACK, CASE + Vector((side * SIZE.x * 0.5, 0.0, 0.03)), (0.008, 0.016, 0.10), None, 0.0035, 2)
PARCEL = CASE + Vector((0, 0.0, SIZE.z * 0.5 + 0.056))
p.block("card", BACK, PARCEL, (0.27, 0.155, 0.115), None, 0.007, 2)
p.block("tape", BACK, PARCEL, (0.2725, 0.036, 0.1175), None, 0.007, 2)
p.block("dark", BACK, PARCEL + Vector((0.055, 0, 0)), (0.026, 0.163, 0.123), None, 0.008, 2)

# --- the webbing: out of the case's top, over the shoulder, down his chest, under the arm and back into the case
WEB, THICK = 0.044, 0.007
for side in (-1, 1):
    line = p.laid("dark", [(side * x, y, z) for x, y, z in (
        (0.120, back + 0.02, 1.36), (0.132, back - 0.01, 1.44), (0.142, 0.03, 1.56), (0.138, -0.06, 1.50), (0.130, -0.18, 1.40), (0.128, -0.18, 1.30),
        (0.140, -0.17, 1.21), (0.180, -0.10, 1.14), (0.200, 0.0, 1.10), (0.195, 0.05, 1.095))], WEB, THICK, p.torso,
        tail=[(side * 0.172, back - 0.040, 1.09), (side * 0.148, back - 0.010, 1.09), (side * 0.120, back + 0.020, 1.09), (side * 0.090, back + 0.050, 1.09)])
    at, normal, way, own = min(line, key=lambda spot: abs(spot[0].z - 1.375) + (1.0 if spot[0].y > 0 else 0.0))
    p.block("steel", own, at + normal * 0.002, (WEB + 0.012, 0.010, 0.030), ip.frame(normal, way), 0.004, 2)
    chest = p.laid("dark", [(side * x, -0.2, 1.285) for x in (0.132, 0.110, 0.088, 0.072)], 0.030, 0.006, p.torso)

# --- the screen on that strap, leaning a little up to the reader over him
at, _, _, own = chest[-1]
LEAN = math.radians(5.0)
face = Vector((0, -math.cos(LEAN), math.sin(LEAN)))
turn = ip.frame(face)
SCREEN = Vector((0, at.y, 1.290)) + face * 0.006
p.block("steel", own, SCREEN, (0.172, 0.020, 0.172), turn, 0.008, 3)
p.block("dark", own, SCREEN + face * 0.005, (0.150, 0.014, 0.150), turn, 0.005, 2)
ARROW = [(-0.017, -0.052), (0.017, -0.052), (0.017, 0.002), (0.048, 0.002), (0.0, 0.056), (-0.048, 0.002), (-0.017, 0.002)]
p.plate("light", own, SCREEN + face * 0.0122, turn, ARROW, 0.002)

# --- the goggles on his forehead: a curved frame with its lens, the elastic round his hair
AXIS = p.bone(HEAD).y - 0.012
CENTRE = Vector((sum(p.skin.ray_cast(Vector((s * 0.5, AXIS, 1.752)), Vector((-s, 0, 0)))[0].x for s in (-1, 1)) * 0.5, AXIS, 1.752))
tilt = Matrix.Rotation(math.radians(-16), 3, "X")
def way_at(angle):
    return tilt @ Vector((math.sin(angle), -math.cos(angle), 0))
def reach(angle):
    hit = p.skin.ray_cast(CENTRE + way_at(angle) * 0.4, -way_at(angle))[0]
    return (hit - CENTRE).length
FRONT = sorted(reach(math.radians(a)) for a in range(-16, 17, 4))[4]
SIDE = sorted(reach(math.radians(s * a)) for s in (-1, 1) for a in range(66, 91, 4))[7]
print("HEAD", round(FRONT, 3), round(SIDE, 3))
def round_head(angle, more):
    x, y = math.sin(angle), math.cos(angle)
    return CENTRE + tilt @ Vector((x * (SIDE + more), -y * (FRONT + more), 0))
def goggles(key, half, near, far, high, inset, notch):
    rings, count = [], 28
    for i in range(count + 1):
        share = -1.0 + 2.0 * i / count
        angle = math.radians(half) * share
        top = high * (1.0 - 0.28 * abs(share) ** 3) - inset
        low = -high * (1.0 - 0.22 * abs(share) ** 3) + inset + notch * math.exp(-(share / 0.17) ** 2)
        close = 0.0 if abs(share) < 0.999 else 0.004
        edge = 0.006
        rings.append([round_head(angle, deep) + tilt @ UP * z for deep, z in (
            (near, low + close), (far - edge - close, low + close), (far - 0.002 - close, low + 0.002 + close), (far - close, low + edge + close),
            (far - close, top - edge - close), (far - 0.002 - close, top - 0.002 - close), (far - edge - close, top - close), (near, top - close))])
    p.swept(key, HEAD, rings)
goggles("case", 66, -0.012, 0.020, 0.033, 0.0, 0.012)
goggles("lens", 57, 0.0, 0.0225, 0.033, 0.008, 0.011)
# The hair's locks evened out: pressed under it.
turns = [math.radians(a) for a in range(58, 303, 4)]
near = [min(reach(a), 0.16) for a in turns]
near = [sorted(near[max(i - 4, 0):i + 5])[-2] for i in range(len(near))]
near[0] = near[-1] = (round_head(turns[0], 0.004) - CENTRE).length
near = [d.x for d in ip.evened([Vector((d, 0, 0)) for d in near], 12)]
p.swept("dark", HEAD, [[CENTRE + way_at(a) * (d + deep) + tilt @ UP * z for deep, z in ((-0.004, -0.012), (0.002, -0.012), (0.004, -0.009), (0.004, 0.009), (0.002, 0.012), (-0.004, 0.012))] for a, d in zip(turns, near)])
for side in (-1, 1):
    angle = math.radians(63 * side)
    p.block("light", HEAD, round_head(angle, 0.0195), (0.007, 0.005, 0.026), ip.frame(tilt @ Vector((math.sin(angle), -math.cos(angle) * 0.8, 0)), tilt @ UP), 0.002, 2)

# --- his knees: a small smooth cover before each, its one light, a joint outside
for side, name in ((1, "Left"), (-1, "Right")):
    LEG = name + "Leg"
    knee, ankle = p.bone(LEG), p.bone(name + "Foot")
    x = knee.x + (ankle.x - knee.x) * 0.1
    hit, normal, _ = p.on_skin(Vector((x, -0.6, 0.520)), -AHEAD)
    turn = ip.frame(normal)
    p.block("steel", LEG, hit, (0.056, 0.024, 0.092), turn, 0.0115, 4)
    p.block("light", LEG, hit + normal * 0.0115, (0.012, 0.005, 0.054), turn, 0.0022, 2)
    hit, normal, _ = p.on_skin(Vector((side * 0.6, 0.0, 0.530)), Vector((-side, 0, 0)))
    p.disc("steel", LEG, hit, (side, 0, 0), 0.023, 0.014, 24)

p.finish("Delivery", out)
