"""Task 55 (rules §8яф.6): the icons of the bosses' trophies (task 58: the fourth
ones too, «Рассинхрон» and «Горячий цех», §8яф.18; task 101: the Kadrovik's four,
§8яф.22; task 115: the Conductor's four, §8яф.24), drawn by hand in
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
    """«Таран-привод» (the cleaner's): her mop aslant - its handle, its wide head,
    the stroke of its sweep on the floor."""
    lines = [
        [(86, 8), (44, 56)],
        [(26, 52), (62, 72), (50, 92), (8, 70), (26, 52)],
        [(62, 96), (90, 86), (96, 66)],
    ]
    return {"lines": lines, "dots": []}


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
    """«Встречный план» (the Brigade's board): three columns rising, the third over
    the plan's dashed line."""
    lines = [[(8, 88), (92, 88)], [(24, 88), (24, 62)], [(50, 88), (50, 44)], [(76, 88), (76, 10)]]
    for x in (10, 38):
        lines.append([(x, 28), (x + 14, 28)])
    return {"lines": lines, "dots": []}


def smoke_break():
    """«Перекур» (the shift's break): a cigarette, a curl of smoke over its end."""
    lines = [
        [(8, 62), (70, 62), (70, 78), (8, 78), (8, 62)],
        [(26, 62), (26, 78)],
        curve([(80, 56), (74, 44), (86, 32), (78, 20), (86, 8)]),
    ]
    return {"lines": lines, "dots": []}


def rush_work():
    """«Штурмовщина» (the Brigade's end-of-the-month rush): a sledgehammer coming down, three bursts round its blow -
    one for each of the crowd."""
    lines = turned([[(50, 40), (50, 96)], [(26, 14), (74, 14), (74, 40), (26, 40), (26, 14)]], -35)
    lines += [[(4, 60), (4, 84)], [(14, 66), (22, 86)], [(90, 42), (96, 62)]]
    return {"lines": lines, "dots": []}


def desync():
    """«Рассинхрон» (the Trio's: her faces switched, the click of the change): a face
    cut across - its lower half thrown aside out of step with the upper, a torn line
    each side of the cut."""
    upper = arc(42, 52, 30, 180, 360, 30) + [(72, 52), (12, 52)]
    lower = arc(58, 58, 30, 0, 180, 30) + [(28, 58), (88, 58)]
    lines = [
        upper,
        lower,
        [(4, 40), (18, 40)],
        [(82, 70), (96, 70)],
    ]
    return {"lines": lines, "dots": [(32, 38, 4.0), (52, 38, 4.0)]}


def hot_shop():
    """«Горячий цех» (the Brigade's hot billets): a billet thrown - a bar aslant, the
    lines of its flight behind it, the heat over it."""
    bar = [(30, 54), (82, 30), (94, 48), (42, 72), (30, 54)]
    lines = [
        bar,
        [(4, 50), (24, 50)],
        [(10, 64), (30, 64)],
        [(2, 78), (24, 78)],
        curve([(52, 36), (48, 24), (56, 14), (52, 4)]),
        curve([(68, 28), (64, 18), (72, 8)]),
    ]
    return {"lines": lines, "dots": []}


def flourish():
    """«Росчерк» (the Kadrovik's «Подпишите здесь»): a signature's scrawl, its long
    flourish swept back under it like a dash."""
    lines = [
        curve([(6, 60), (16, 28), (26, 18), (30, 34), (20, 56), (32, 50), (42, 32), (46, 52), (56, 38), (62, 54), (74, 36), (90, 22)]),
        curve([(8, 78), (40, 86), (72, 80), (94, 62)]),
    ]
    return {"lines": lines, "dots": []}


def rubber_stamp():
    """«Штемпель» (his paw of the stamp): a stamp - its knob, its neck, its block,
    the line of its print under it."""
    lines = [
        arc(50, 16, 11, 0, 360, 32),
        [(44, 27), (44, 44), (56, 44), (56, 27)],
        [(20, 44), (80, 44), (80, 66), (20, 66), (20, 44)],
        [(10, 86), (90, 86)],
    ]
    return {"lines": lines, "dots": []}


def penalty():
    """«Взыскание» (his section «Взыскания»): a tally - two strokes and the third one
    struck across them."""
    lines = [
        [(30, 14), (30, 86)],
        [(50, 14), (50, 86)],
        [(70, 14), (70, 86)],
        [(12, 70), (88, 30)],
    ]
    return {"lines": lines, "dots": []}


def personal_file():
    """«Личное дело» (his reading of the file): a folder, two sheets flying out of it."""
    folder = [(8, 46), (8, 90), (78, 90), (78, 46), (44, 46), (38, 38), (8, 38), (8, 46)]
    sheet_a = [(30, 40), (46, 8), (72, 20), (56, 52)]
    sheet_b = [(62, 44), (88, 28), (98, 50), (78, 64)]
    return {"lines": [sheet_a, sheet_b, folder], "dots": []}


def extra_arms():
    """«Лишние руки» (the Conductor's four machine arms): a back, two bent arms rising from behind it, fists on them."""
    half = [curve([(38, 62), (20, 56), (10, 40), (22, 20)]), arc(26, 14, 9, 0, 360, 24)]
    other = [[(100 - x, y) for x, y in line] for line in half]
    body = [arc(50, 42, 10, 0, 360, 28), curve([(22, 92), (28, 70), (50, 62), (72, 70), (78, 92)])]
    return {"lines": body + half + other, "dots": []}


def kettledrums():
    """«Литавры» (his timpani): the kettle, its skin, two beaters over it."""
    lines = [
        arc(50, 42, 36, 0, 360, 48, 11),
        arc(50, 42, 36, 0, 180, 40, 42),
        [(30, 94), (70, 94)],
        [(20, 6), (42, 30)],
        [(80, 6), (58, 30)],
    ]
    return {"lines": lines, "dots": []}


def mark():
    """«Метка» (his lit baton pointing one out): a figure in a ring on the floor, the ring run down by a part."""
    lines = [
        arc(50, 20, 11, 0, 360, 28),
        curve([(34, 66), (36, 44), (50, 37), (64, 44), (66, 66)]),
        arc(50, 70, 42, -40, 220, 44, 20),
    ]
    return {"lines": lines, "dots": []}


def six_batons():
    """«Шесть палочек» (his six batons): a fan of six over a shoulder's line."""
    lines = [arc(50, 96, 22, 200, 340, 20)]
    for i in range(6):
        a = math.radians(-168 + i * 31.2)
        lines.append([(50 + math.cos(a) * r, 92 + math.sin(a) * r) for r in (34, 84)])
    return {"lines": lines, "dots": []}


ICONS = (("thermo_loop", thermo_loop), ("ram_drive", ram_drive), ("watch_code", watch_code),
         ("coupling", coupling), ("counter_plan", counter_plan), ("smoke_break", smoke_break),
         ("rush_work", rush_work),
         ("desync", desync), ("hot_shop", hot_shop),
         ("flourish", flourish), ("rubber_stamp", rubber_stamp), ("penalty", penalty), ("personal_file", personal_file),
         ("extra_arms", extra_arms), ("kettledrums", kettledrums), ("mark", mark), ("six_batons", six_batons))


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
