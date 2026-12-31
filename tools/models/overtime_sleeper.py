# The overtime sleeper's exoskeleton, built by hand: a column of blocks down his back, a white arm of two bars and three
# round joints outside each of his arms (each bar its bone's, so it folds with his elbow), the harness, the cuffs; at his
# left temple the thin module that answers for him: its speaker and its row of call lights, a mesh each (SleeperCall<n>Light:
# the game winks them). First his white shirt is toned down so his face leads: rig/recolor_region.py <fixed.glb> <shirt.glb>
# <plot.png> --box -0.5 0.5 0.9 1.52 -0.3 0.3 --joints <hips to neck, both arms> --hue 0.6 --sat 0.03 --gain 0.74
# --min-value 0.6 --max-sat 0.13; his hands closed (rig/close_holes.py) and their fingers a little together (rig/rest_hand.py ... both
# --knuckle-deg 8 --middle-deg 22 --together 0.3 --thumb-deg 10). Then
#   blender -b --factory-startup -P overtime_sleeper.py -- <shirt.glb> <out dir>       and inject.py over <shirt.glb>
import math
import os
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import implant_parts as ip  # noqa: E402

src, out = ip.args()
CALLS = 4
p = ip.Parts(src, {"dark": ip.DARK, "steel": (0.36, 0.37, 0.39), "white": (0.66, 0.665, 0.67), **{f"call{k}Light": ip.LIGHT for k in range(CALLS)}})
AHEAD, UP = Vector((0, -1, 0)), Vector((0, 0, 1))
p.round_by = 0.008

# --- the column down his back, on the bone of its height
for k in range(7):
    z = 1.035 + k * 0.066
    bone = "Hips" if k == 0 else "Spine" if k < 3 else "Spine1" if k < 5 else "Spine2"
    hit, _, _ = p.on_skin(Vector((0.0, 1.0, z)), AHEAD)
    p.box("white" if k % 2 else "steel", bone, (0, hit.y + 0.022, z), (0.085 if k % 2 else 0.068, 0.05, 0.05))
    p.box("dark", bone, (0, hit.y + 0.014, z + 0.033), (0.04, 0.035, 0.03))
p.box("dark", "Hips", (0, 0.118, 1.035), (0.24, 0.03, 0.05))

for side, name in ((1, "Left"), (-1, "Right")):
    shoulder, elbow, wrist = p.bone(name + "Arm"), p.bone(name + "ForeArm"), p.bone(name + "Hand")
    # Outside the arm: across it, away from him.
    def outside(start, end, by):
        along = (end - start).normalized()
        return (Vector((side, 0.25, 0.0)) - along * Vector((side, 0.25, 0.0)).dot(along)).normalized() * by
    upper, lower = outside(shoulder, elbow, 0.082), outside(elbow, wrist, 0.066)
    along_upper, along_lower = (elbow - shoulder).normalized(), (wrist - elbow).normalized()
    # From the column over the shoulder blade to the shoulder's joint.
    hub = shoulder + upper + Vector((0, 0.01, 0.025))
    root = Vector((side * 0.045, 0.185, 1.425))
    blade = Vector((side * 0.155, 0.165, 1.465))
    p.beam("steel", "Spine2", root, blade, Vector((0, 1, 0.3)), 0.045, 0.028)
    p.beam("white", name + "Shoulder", blade, hub, UP, 0.05, 0.026)
    p.disc("dark", name + "Shoulder", blade, Vector((0, 1, 1)), 0.032, 0.045)
    p.disc("steel", name + "Arm", hub, upper, 0.046, 0.05)
    p.disc("dark", name + "Arm", hub + upper.normalized() * 0.026, upper, 0.033, 0.012)
    # The upper bar, its band round the sleeve; the elbow; the fore bar to the cuff.
    low = elbow + upper * 0.9
    p.beam("white", name + "Arm", hub + along_upper * 0.03, low - along_upper * 0.03, upper, 0.046, 0.026)
    p.beam("dark", name + "Arm", hub - upper * 0.22, low - upper * 0.22, upper, 0.03, 0.02)
    middle = shoulder.lerp(elbow, 0.58)
    p.rod("dark", name + "Arm", middle - along_upper * 0.02, middle + along_upper * 0.02, 0.071, None, 14)
    p.box("steel", name + "Arm", middle + upper * 0.95, (0.055, 0.045, 0.06), ip.frame(upper, along_upper))
    p.disc("steel", name + "ForeArm", low, upper, 0.044, 0.052)
    p.disc("dark", name + "ForeArm", low + upper.normalized() * 0.027, upper, 0.031, 0.012)
    end = wrist + lower * 0.75
    p.beam("white", name + "ForeArm", low + along_lower * 0.03, end, lower, 0.044, 0.026)
    p.rod("dark", name + "ForeArm", wrist - along_lower * 0.035, wrist + along_lower * 0.008, 0.043, 0.041, 14)
    p.box("steel", name + "ForeArm", wrist + lower * 0.72 - along_lower * 0.015, (0.05, 0.03, 0.05), ip.frame(lower, along_lower))
    # The harness: from the column over the shoulder, down the shirt and under the arm back to the column.
    p.laid("dark", [(side * x, y, z) for x, y, z in (
        (0.015, 0.20, 1.27), (0.055, 0.18, 1.34), (0.100, 0.12, 1.43), (0.115, 0.05, 1.50), (0.116, -0.05, 1.46), (0.118, -0.16, 1.36), (0.122, -0.17, 1.28),
        (0.136, -0.15, 1.20), (0.168, -0.08, 1.14), (0.185, 0.0, 1.11), (0.165, 0.09, 1.10), (0.110, 0.15, 1.10), (0.055, 0.17, 1.10), (0.015, 0.18, 1.10))], 0.032, 0.006, p.torso)

# --- the module on his left temple: a thin shell close on his hair from the temple back, over his ear; a small speaker at
# its front, a row of call lights, a hose from its back end into the column
HEAD = "Head"
AXIS = Vector((0.0, 0.01, 0.0))
# His head round AXIS: how far its skin and hair reach, a row a height, a step an angle (from his left, back is +); evened
# out, and no further than his skull under the locks (CROWN: a height, its reach), so the shell lies close on it.
CROWN = ((1.60, 0.083), (1.68, 0.082), (1.70, 0.079), (1.72, 0.073), (1.74, 0.064), (1.80, 0.040))
TURNS_FROM, TURN_STEP, HIGH_FROM, HIGH_STEP = -50.0, 5.0, 1.63, 0.01


def spoke(turn):
    return Vector((math.cos(math.radians(turn)), math.sin(math.radians(turn)), 0.0))


def reach_at(turn, high):
    hit, _, _, _ = p.skin.ray_cast(AXIS + Vector((0, 0, high)) + spoke(turn) * 0.3, -spoke(turn))
    return 0.0 if hit is None else (hit - AXIS - Vector((0, 0, high))).length


def around(rows, by):
    return [[by([rows[m][n] for m in range(max(k - 1, 0), min(k + 2, len(rows))) for n in range(max(i - 1, 0), min(i + 2, len(rows[0])))]) for i in range(len(rows[0]))] for k in range(len(rows))]


def crown(high):
    (low, wide), (top, narrow) = next(pair for pair in zip(CROWN, CROWN[1:]) if high <= pair[1][0])
    return wide + (narrow - wide) * (high - low) / (top - low)


skull = [[min(reach_at(TURNS_FROM + TURN_STEP * i, HIGH_FROM + HIGH_STEP * k), crown(HIGH_FROM + HIGH_STEP * k)) for i in range(25)] for k in range(14)]
for _ in range(8):
    skull = around(skull, lambda near: sum(near) / len(near))


def over(turn, high, lift):
    """The point `lift` over his hair there."""
    i, k = (turn - TURNS_FROM) / TURN_STEP, (high - HIGH_FROM) / HIGH_STEP
    m, n = int(k), int(i)
    a, b = k - m, i - n
    far = (skull[m][n] * (1 - b) + skull[m][n + 1] * b) * (1 - a) + (skull[m + 1][n] * (1 - b) + skull[m + 1][n + 1] * b) * a
    return AXIS + Vector((0, 0, high)) + spoke(turn) * (far + lift)


def shell(key, turn, high, half_turn, half_high, lift, steps=48):
    """A round-cornered plate bent over his hair: its face `lift` over it, its rim rounded down into the hair."""
    outline = []
    for k in range(steps):
        a = 2 * math.pi * k / steps
        outline.append([math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)), math.copysign(abs(math.sin(a)) ** 0.5, math.sin(a))])
    rings = [(1.0, -0.022), (1.0, lift * 0.35), (0.975, lift * 0.75), (0.92, lift), (0.6, lift), (0.3, lift), (0.02, lift)]
    p.swept(key, HEAD, [[over(turn + x * half_turn * f, high + z * half_high * f, up) for x, z in outline] for f, up in rings])


shell("steel", 12.0, 1.692, 33.0, 0.038, 0.011)
shell("dark", 20.0, 1.683, 17.0, 0.0110, 0.0135, 32)
for k in range(CALLS):
    turn = 9.0 + k * 7.6
    p.block(f"call{k}Light", HEAD, over(turn, 1.683, 0.0135), (0.0080, 0.004, 0.0130), ip.frame(spoke(turn)), 0.002, 2)
speaker = over(-8.0, 1.673, 0.012)
p.disc("dark", HEAD, speaker, spoke(-8.0), 0.018, 0.008, 24)
p.disc("steel", HEAD, speaker + spoke(-8.0) * 0.004, spoke(-8.0), 0.012, 0.003, 24)
socket = over(42.0, 1.683, 0.008)
p.block("dark", HEAD, socket, (0.024, 0.012, 0.028), ip.frame(spoke(42.0)), 0.005, 2)
# The hoses behind his neck to the column.
steps = lambda share: {ip.BONE + HEAD: max(1.0 - share * 1.6, 0.0), ip.BONE + "Spine2": min(share * 1.6, 1.0)}
for k, radius in enumerate((0.009, 0.006, 0.006)):
    shift = Vector((0.0, 0.0, -0.008 * (k - 1)))
    p.hose("steel" if k == 0 else "dark", steps, [socket + shift, Vector((0.075, 0.115, 1.635)) + shift, Vector((0.060, 0.160, 1.53)) + shift, Vector((0.02, 0.18, 1.43))], radius, 8)

p.finish("Sleeper", out)
