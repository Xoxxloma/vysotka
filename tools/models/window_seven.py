# Window No. 7's frame, built by hand: a case on her back, its two posts and the big screen they hold over her head, her
# young face on it (WindowScreen, its picture assets/characters/window_seven/screen.png, cut out of her concept), the
# cables from the back of her neck, the straps, the sensors on her old face. First her skirt's grey stains are painted
# over: rig/recolor_region.py <fixed.glb> <skirt.glb> <plot.png> --box -0.3 0.3 0.2 0.84 -0.2 0.2
# --joints Hips,LeftUpLeg,RightUpLeg,LeftLeg,RightLeg --stain 0.02, her white blouse toned down so her face leads:
# --box -0.5 0.5 0.8 1.42 -0.2 0.2 --joints <hips to neck, both arms> --hue 0.09 --sat 0.05 --gain 0.76 --min-value 0.72
# --max-sat 0.13; her hands closed and laid at rest (rig/close_holes.py, rig/rest_hand.py ... both). Then
#   blender -b --factory-startup -P window_seven.py -- <skirt.glb> <out dir>       and inject.py over <skirt.glb>
import math
import os
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import implant_parts as ip  # noqa: E402

src, out = ip.args()
PICTURE = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "characters", "window_seven", "screen.png")
BACK, HEAD = "Spine2", "Head"
p = ip.Parts(src, {"dark": ip.DARK, "steel": (0.42, 0.43, 0.45), "light": ip.LIGHT})
p.round_by = 0.009
AHEAD, UP = Vector((0, -1, 0)), Vector((0, 0, 1))

# --- the case on her back, over the shawl: a stack of modules, a row of small lights on its sides
p.box("dark", BACK, (0, 0.175, 1.16), (0.30, 0.11, 0.40))
p.box("steel", BACK, (0, 0.185, 1.375), (0.26, 0.09, 0.05))
for side in (-1, 1):
    p.box("steel", BACK, (side * 0.165, 0.175, 1.24), (0.045, 0.09, 0.20))
    p.box("dark", BACK, (side * 0.168, 0.18, 1.05), (0.05, 0.10, 0.13))
    p.box("light", BACK, (side * 0.190, 0.165, 1.27), (0.006, 0.016, 0.075))
    # Its strap: from the case over the shoulder, down her blouse to a clip on her belt.
    line = p.laid("dark", [(side * x, y, z) for x, y, z in (
        (0.100, 0.16, 1.28), (0.100, 0.11, 1.35), (0.102, 0.03, 1.42), (0.100, -0.06, 1.38), (0.092, -0.17, 1.28), (0.088, -0.18, 1.20), (0.082, -0.17, 1.12), (0.080, -0.16, 1.058))], 0.036, 0.007)
    at, normal, way, own = line[-1]
    p.box("steel", own, at, (0.046, 0.014, 0.036), ip.frame(normal))
    at, normal, way, own = min(line, key=lambda spot: abs(spot[0].z - 1.25) + (1.0 if spot[0].y > 0 else 0.0))
    p.box("steel", own, at + normal * 0.002, (0.050, 0.012, 0.030), ip.frame(normal, way))

# --- the posts, joint over joint, and the screen leaning back so that she is seen under it from above
LEAN = math.radians(26.0)
face = Vector((0.0, -math.cos(LEAN), math.sin(LEAN)))
turn = ip.frame(face)
rise = turn.col[2]
WIDE, HIGH, DEEP = 0.70, 0.51, 0.05
middle = Vector((0.0, 0.09, 1.975))
for side in (-1, 1):
    foot, knee, top = Vector((side * 0.115, 0.205, 1.36)), Vector((side * 0.13, 0.225, 1.66)), middle + Vector((side * 0.13, 0, 0)) - face * 0.05 - rise * 0.10
    p.beam("steel", BACK, foot, knee, UP.cross(AHEAD), 0.030, 0.036)
    p.beam("steel", BACK, knee, top, UP.cross(AHEAD), 0.026, 0.030)
    for at in (foot, knee, top):
        p.box("dark", BACK, at, (0.05, 0.055, 0.06))
p.box("dark", BACK, middle - face * 0.045, (0.34, 0.03, 0.16), turn)
RIM = 0.024
p.box("dark", BACK, middle - face * 0.012, (WIDE, DEEP * 0.6, HIGH), turn)
for side in (-1, 1):
    p.box("dark", BACK, middle + turn.col[0] * side * (WIDE - RIM) * 0.5 + face * 0.012, (RIM, 0.03, HIGH), turn)
    p.box("dark", BACK, middle + rise * side * (HIGH - RIM) * 0.5 + face * 0.012, (WIDE - RIM * 2, 0.03, RIM), turn)
screen = p.picture("WindowScreen", BACK, middle + face * 0.0085, WIDE - RIM * 2, HIGH - RIM * 2, turn, PICTURE)

# --- the cables: from the back of her head out past her cheek and up to the frame, the most of them by her right side
for k, (reach, low, thick) in enumerate(((0.29, 1.49, 0.011), (0.255, 1.54, 0.009), (0.22, 1.46, 0.011), (0.19, 1.52, 0.009), (0.16, 1.56, 0.008))):
    start = Vector((-0.045, 0.085 - k * 0.004, 1.46 + k * 0.012))
    end = middle + Vector((-WIDE * 0.5 + 0.03 + k * 0.03, 0, 0)) - face * 0.03 - rise * (HIGH * 0.36)
    way = [start, start + Vector((-0.05, 0.05, -0.05)), Vector((-reach, 0.13, low)), Vector((-reach - 0.02, 0.14, low + 0.17)), end]
    p.hose("dark", lambda share: {ip.BONE + HEAD: max(1.0 - share * 2.2, 0.0), ip.BONE + BACK: min(share * 2.2, 1.0)}, way, thick)
for k, (reach, low) in enumerate(((0.23, 1.53), (0.19, 1.50))):
    start = Vector((0.045, 0.085, 1.46 + k * 0.014))
    end = middle + Vector((WIDE * 0.5 - 0.04 - k * 0.03, 0, 0)) - face * 0.03 - rise * (HIGH * 0.36)
    p.hose("dark", lambda share: {ip.BONE + HEAD: max(1.0 - share * 2.2, 0.0), ip.BONE + BACK: min(share * 2.2, 1.0)}, [start, start + Vector((0.05, 0.05, -0.05)), Vector((reach, 0.13, low)), Vector((reach + 0.02, 0.14, low + 0.17)), end], 0.007)

# --- the sensors that carry her face to the screen: round her eyes, down the cheeks, along the jaw
for x, z in ((0.058, 1.560), (0.050, 1.475)):
    for side in (-1, 1):
        hit, normal, _ = p.on_skin(Vector((side * x, -0.6, z)), Vector((0, 1, 0)))
        p.disc("light", HEAD, hit + normal * 0.002, normal, 0.0105, 0.008, 8)

p.finish("Window", out, [screen])
