# The fifth from the left's things, built by hand: a white plate at her ear with a lit slit, a chain of white lights from
# it over her right shoulder and down her back, a lit slit in each prosthetic shin, a full dark skirt from under the cardigan. Her
# face is made even first (rig/smooth_face.py), her hands closed (rig/fist.py, rig/rest_hand.py), her own short skirt drawn in: fifth_skirt.py <fixed.glb> <body.glb>. Then
#   blender -b --factory-startup -P fifth_left.py -- <body.glb> <out dir>       and inject.py over <body.glb>
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402
import implant_parts as ip  # noqa: E402

src, out = ip.args()
p = ip.Parts(src, {"dark": ip.DARK, "white": (0.82, 0.83, 0.84), "light": ip.LIGHT})
HEAD = "Head"

# --- the plate at her right ear
ear, normal, _ = p.on_skin(Vector((-0.6, 0.015, 1.545)), Vector((1, 0, 0)))
turn = ip.frame(Vector((-1.0, -0.25, 0.15)))
p.box("white", HEAD, ear + turn.col[1] * 0.006, (0.052, 0.020, 0.074), turn)
p.box("white", HEAD, ear + turn.col[1] * 0.006 - turn.col[2] * 0.045, (0.030, 0.018, 0.030), turn)
p.box("light", HEAD, ear + turn.col[1] * 0.018, (0.012, 0.005, 0.050), turn)

# --- the chain: from under the plate over her shoulder (the game looks from above), then down her spine; each link a dark bed and its light, on the cloth
links = []
path = ((-0.058, 0.020), (-0.066, 0.052), (-0.064, 0.082))
for k, (x, y) in enumerate(path):
    after = path[min(k + 1, 2)]
    before = path[max(k - 1, 0)]
    links.append((p.on_skin(Vector((x, y, 1.47)), Vector((0, 0, -1))), Vector((before[0] - after[0], before[1] - after[1], 0.02))))
spine = [(-0.052, 1.345), (-0.034, 1.300), (-0.016, 1.255)] + [(0.0, 1.210 - k * 0.046) for k in range(7)]
for k, (x, z) in enumerate(spine):
    after = spine[min(k + 1, len(spine) - 1)]
    before = spine[max(k - 1, 0)]
    links.append((p.on_skin(Vector((x, 0.6, z)), Vector((0, -1, 0))), Vector((before[0] - after[0], 0.0, before[1] - after[1]))))
for (hit, normal, held), along in links:
    turn = ip.frame(normal, along)
    p.box("dark", held, hit + normal * 0.002, (0.034, 0.012, 0.043), turn)
    p.box("light", held, hit + normal * 0.009, (0.018, 0.006, 0.031), turn)

# --- a slit of light down each shin, outside
for side, leg in ((1, "LeftLeg"), (-1, "RightLeg")):
    for z in (0.36, 0.30, 0.24):
        hit, normal, _ = p.on_skin(Vector((side * 0.075, -0.6, z)), Vector((0, 1, 0)))
        p.box("light", leg, hit + normal * 0.003, (0.011, 0.006, 0.058), ip.frame(normal))

# --- the skirt: two full layers, their hems in soft waves. It is modelled as it lies when she sits - over her lap, down
# past the seat's sides, short at the chair's back - in the figure's space (+x her right, +y up, -z ahead, metres) and
# carried back to where her hips stand in the bind
# Her hips' bone on the chair (the clip sitting_breathing, bone_lean.gd's row) and its inverse bind: rows of 3 by 4.
SEATED = Matrix(((-0.998978, 0.037932, 0.024561, 0.008706), (0.041228, 0.98757, 0.151677, 0.562222), (-0.018502, 0.152535, -0.988125, -0.018459), (0, 0, 0, 1)))
BIND = Matrix(((0.99997, -0.005554, 0.005409, 0.012847), (0.005409, 0.999639, 0.026334, -0.96544), (-0.005554, -0.026304, 0.999639, 0.03658), (0, 0, 0, 1)))
TO_BIND = (SEATED @ BIND).inverted()
AROUND, DOWN, WAVES = 132, 14, 11
WAIST, AHEAD, ASIDE, BEHIND = 0.105, 0.365, 0.43, 0.15


def smooth(share):
    share = min(max(share, 0.0), 1.0)
    return share * share * (3.0 - 2.0 * share)


def skirt_at(angle, share, layer):
    """A point of the skirt: `angle` round her from straight ahead, `share` 0 at the waist .. 1 at the hem."""
    ahead, aside = math.cos(angle), math.sin(angle)
    far = ASIDE + (AHEAD - ASIDE) * smooth(ahead) if ahead > 0.0 else ASIDE + (BEHIND - ASIDE) * smooth(-ahead * 1.35)
    wave = math.cos(angle * WAVES + layer * 1.9) * share * share
    pleat = math.cos(angle * WAVES * 3.0) * share
    reach = WAIST + (far * (1.0 + 0.05 * layer) - WAIST) * share + 0.010 * wave
    x, z = 0.012 + aside * reach, -0.018 - ahead * reach
    # Over the seat beside and behind her, then down past its edge.
    side = 0.615 - 0.055 * smooth((reach - 0.10) / 0.09) - 0.120 * smooth((reach - 0.29) / 0.18)
    lap = 0.572 + 0.255 * max(-z - 0.04, 0.0) + 0.050 * smooth(1.0 - share * 3.0)
    on_lap = smooth(1.0 - (abs(x - 0.015) - 0.100) / 0.130) * smooth((-z + 0.02) / 0.10)
    return Vector((x, side + (lap - side) * on_lap + (0.006 + 0.012 * (1.0 - on_lap)) * wave + 0.004 * pleat - 0.016 * layer * share, z))


bm, owners = bmesh.new(), []
for layer in (0, 1):
    # Each layer twice: its face, and its inside seen from under the hem.
    for inside in (False, True):
        rows = []
        for r in range(DOWN + 1):
            row = []
            for k in range(AROUND):
                spot = TO_BIND @ skirt_at(2.0 * math.pi * k / AROUND, r / DOWN, layer)
                row.append(bm.verts.new((spot.x, -spot.z, spot.y)))
                owners.append({ip.BONE + "Hips": 1.0})
            rows.append(row)
        for low, high in zip(rows, rows[1:]):
            for k in range(AROUND):
                face = (low[k], low[(k + 1) % AROUND], high[(k + 1) % AROUND], high[k])
                bm.faces.new(face[::-1] if inside else face)
skirt = blib.new_object("FifthSkirt", bm, [blib.material("t118_skirt", (0.085, 0.090, 0.112), 0.0, 0.9)])
p.hold(skirt, owners)

p.finish("Fifth", out, [skirt])
