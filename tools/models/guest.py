# The guest's rig, built by hand: the chandelier's lights he sees mirrored on his blank helmet, a pod at each ear, thick
# cables from them to the chair behind his shoulders, the white rim of light round the headrest. The chair is his room's
# own (nb_dive_pair).
#   blender -b --factory-startup -P guest.py -- <fixed.glb> <out dir>       and inject.py over <fixed.glb>
import math
import os
import sys

from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import implant_parts as ip  # noqa: E402

src, out = ip.args()
p = ip.Parts(src, {"dark": (0.055, 0.056, 0.060), "steel": (0.42, 0.425, 0.435), "light": ip.LIGHT})
HEAD, BACK = "Head", "Spine2"
MIDDLE = Vector((0.0, 0.012, 1.675))

# --- the chandelier: threads of small lights hung side by side from his crown, long in the middle, short at the sides: a
# drop. The lights grow smaller down each thread; between any two there is as much dark as light.
THREADS, TOP, STEP = 7, 66.0, 11.5
for k in range(THREADS):
    aside = (k - (THREADS - 1) / 2) / ((THREADS - 1) / 2)
    count = round(8 - 5.0 * abs(aside) ** 1.3)
    for row in range(count):
        up = math.radians(TOP - row * STEP - 6.0 * abs(aside))
        share = row / 7.0
        # The threads draw together on the way down.
        turn = math.radians(aside * (48.0 - 26.0 * share))
        way = Vector((math.sin(turn) * math.cos(up), -math.cos(turn) * math.cos(up), math.sin(up)))
        hit, normal, _ = p.on_skin(MIDDLE + way * 0.5, -way)
        size = 0.0085 - 0.0035 * share
        p.disc("light", HEAD, hit + normal * 0.002, normal, size, 0.004, 10)

# --- the pods and the cables
for side in (-1, 1):
    hit, _, _ = p.on_skin(Vector((side * 0.6, 0.02, 1.665)), Vector((-side, 0, 0)))
    p.disc("steel", HEAD, hit + Vector((side * 0.012, 0, 0)), (1, 0, 0), 0.048, 0.034, 32)
    p.disc("dark", HEAD, hit + Vector((side * 0.030, 0, 0)), (1, 0, 0), 0.036, 0.012, 28)
    p.disc("light", HEAD, hit + Vector((side * 0.037, 0, 0)), (1, 0, 0), 0.012, 0.004, 20)
    for k in range(4):
        start = hit + Vector((side * 0.018, 0.02 + k * 0.012, -0.030 + k * 0.012))
        wide = 0.165 + k * 0.024
        way = [start, start + Vector((side * 0.05, 0.02, -0.02)), Vector((side * wide, 0.07, 1.545 - k * 0.035)), Vector((side * (wide + 0.01), 0.12, 1.42 - k * 0.05)), Vector((side * (0.125 + k * 0.012), 0.25, 1.36 - k * 0.055))]
        p.hose("dark", lambda share: {ip.BONE + HEAD: max(1.0 - share * 2.0, 0.0), ip.BONE + BACK: min(share * 2.0, 1.0)}, way, 0.0165, 12, 8)
        p.rod("steel", BACK, way[-1] - Vector((0, 0.03, 0)), way[-1] + Vector((0, 0.03, 0)), 0.023, None, 16)

# --- the rim of light behind his head, whole: a ring on a dark bed
ring = []
for k in range(33):
    angle = 2 * math.pi * k / 32
    ring.append(Vector((math.sin(angle) * 0.225, 0.205, 1.690 + math.cos(angle) * 0.215)))
p.hose("dark", BACK, [q + Vector((0, 0.020, 0)) for q in ring], 0.028, 12, 2)
p.hose("light", BACK, ring, 0.0145, 12, 2)

p.finish("Guest", out)
