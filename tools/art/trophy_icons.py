"""Task 55 (rules §8яф.6): the icons of the six bosses' trophies, drawn by hand in
the vector of tools/art/chamber_icons.py (its fitted / svg_of / png_of, as
tools/art/new_icons.py draws the chambers' new ones): white lines on transparent,
the colour the engine's (the trophies' cold white). For each trophy <id>.svg,
<id>.png, <id>_small.png and <id>_slot.png - the same vector with the thickest
line, for a slot of the HUD's drum (15 px at 1600 x 900).

  .venv/Scripts/python.exe -I tools/art/trophy_icons.py [--out <dir>] [--sheet <out.jpg>]
"""
import importlib.util
import math
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
spec = importlib.util.spec_from_file_location("chamber_icons", os.path.join(os.path.dirname(os.path.abspath(__file__)), "chamber_icons.py"))
CI = importlib.util.module_from_spec(spec)
spec.loader.exec_module(CI)
OUT = os.path.join(ROOT, "game", "art", "ui", "trophies")
# The slot's picture: its side and its line (of the side).
SLOT_SIZE = 64
SLOT_WIDTH = 0.1
SLOT_SUFFIX = "_slot"


def arc(cx, cy, r, a0, a1, steps=40, ry=None):
    ry = r if ry is None else ry
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / steps)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / steps))) for i in range(steps + 1)]


def stadium(cx, cy, half, r):
    """A chain's link lying flat: two half circles `half` either side of its middle."""
    line = arc(cx + half, cy, r, -90, 90, 16) + arc(cx - half, cy, r, 90, 270, 16)
    line.append(line[0])
    return line


def turned(lines, degrees):
    """`lines` turned about the box's middle."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [[(50 + (x - 50) * c - (y - 50) * s, 50 + (x - 50) * s + (y - 50) * c) for x, y in line] for line in lines]


def curve(points, steps=10):
    """A smooth line through `points` (Catmull-Rom, as new_icons.py's)."""
    out = []
    pts = [points[0]] + points + [points[-1]]
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for k in range(steps):
            t = k / steps
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2 + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in range(2)))
    out.append(points[-1])
    return out


def thermo_loop():
    """«Термоконтур» (the cook's): a drop of boiling water, the heat rising either
    side of its tip."""
    drop = [(50, 8)] + arc(50, 62, 28, -42, 222, 40) + [(50, 8)]
    lines = [
        drop,
        [(16, 30), (22, 22), (16, 14), (22, 6)],
        [(84, 30), (78, 22), (84, 14), (78, 6)],
    ]
    return {"lines": lines, "dots": []}


def ram_drive():
    """«Таран-привод» (the cleaner's): a wide sweep - its arc, the arm from its
    pivot, the arrow of the way it goes."""
    sweep = arc(50, 12, 68, 12, 168, 40)
    end = math.radians(52)
    head = (50 + 68 * math.cos(end), 12 + 68 * math.sin(end))
    tip = sweep[-1]
    lines = [
        sweep,
        [(50, 12), head],
        [(tip[0] + 2, tip[1] + 20), tip, (tip[0] + 19, tip[1] + 6)],
    ]
    return {"lines": lines, "dots": [(50, 12, 6)]}


def watch_code():
    """«Код вахты» (the watchwoman's): her key aslant - its ring, its shaft, two teeth."""
    lines = [
        arc(22, 50, 20, 0, 360, 40),
        [(42, 50), (96, 50)],
        [(76, 50), (76, 70)],
        [(92, 50), (92, 66)],
    ]
    return {"lines": turned(lines, -45), "dots": []}


def coupling():
    """«Сцепка» (the Brigade's chain): two links through one another."""
    return {"lines": turned([stadium(33, 50, 10, 17), stadium(67, 50, 10, 17)], -45), "dots": []}


def counter_plan():
    """«Встречный план» (the Brigade's board): three columns, the third over the
    plan's dashed line."""
    lines = [[(8, 84), (92, 84)]]
    for x, top in ((16, 60), (40, 46), (64, 14)):
        lines.append([(x, 84), (x, top), (x + 16, top), (x + 16, 84)])
    for x in (8, 32, 86):
        lines.append([(x, 34), (x + 6 if x == 86 else x + 12, 34)])
    return {"lines": lines, "dots": []}


def smoke_break():
    """«Перекур» (the shift's break): a cigarette, a curl of smoke over its end."""
    lines = [
        [(8, 62), (70, 62), (70, 78), (8, 78), (8, 62)],
        [(26, 62), (26, 78)],
        curve([(80, 56), (74, 44), (86, 32), (78, 20), (86, 8)]),
    ]
    return {"lines": lines, "dots": []}


ICONS = (("thermo_loop", thermo_loop), ("ram_drive", ram_drive), ("watch_code", watch_code),
         ("coupling", coupling), ("counter_plan", counter_plan), ("smoke_break", smoke_break))


def main():
    out_dir = OUT
    if "--out" in sys.argv:
        out_dir = os.path.abspath(sys.argv[sys.argv.index("--out") + 1])
    os.makedirs(out_dir, exist_ok=True)
    for trophy, make in ICONS:
        icon = CI.fitted(make())
        with open(os.path.join(out_dir, trophy + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(CI.svg_of(icon))
        CI.png_of(icon).save(os.path.join(out_dir, trophy + ".png"))
        CI.png_of(icon, CI.SMALL_SIZE, CI.SMALL_WIDTH).save(os.path.join(out_dir, trophy + CI.SMALL_SUFFIX + ".png"))
        CI.png_of(icon, SLOT_SIZE, SLOT_WIDTH).save(os.path.join(out_dir, trophy + SLOT_SUFFIX + ".png"))
        print("ICON", trophy, len(icon["lines"]), "lines", len(icon["dots"]), "dots")
    if "--sheet" in sys.argv:
        sheet_path = sys.argv[sys.argv.index("--sheet") + 1]
        white = (209, 230, 255)
        sheet = Image.new("RGB", (len(ICONS) * 150, 270), (14, 16, 20))
        d = ImageDraw.Draw(sheet)
        for i, (trophy, _make) in enumerate(ICONS):
            x = i * 150
            d.text((x + 10, 8), trophy, fill=(220, 220, 220))
            for suffix, side, y in (("", 128, 30), (CI.SMALL_SUFFIX, 32, 172), (SLOT_SUFFIX, 12, 222), (SLOT_SUFFIX, 24, 216)):
                im = Image.open(os.path.join(out_dir, trophy + suffix + ".png")).resize((side, side), Image.LANCZOS)
                tint = Image.new("RGBA", im.size, white + (0,))
                tint.putalpha(im.getchannel("A"))
                sheet.paste(tint, (x + (11 if side != 24 else 60), y), tint)
        sheet.save(sheet_path, quality=92)
        print("SHEET", sheet_path)


if __name__ == "__main__":
    main()
