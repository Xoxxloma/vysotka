"""Task 50, part 2: the icons of the package's new chambers, drawn by hand in the
vector of tools/art/chamber_icons.py (its svg_of / png_of / fitted: one box, one
line width, <id>.svg, <id>.png, <id>_small.png) - «Гиперболоид» (rail),
«Гарпун» (harpoon), «Белый шум» (white_noise), «Инжектор» (vent), «Обратная
связь» (whisper); and the overclock's toothed ring as a white picture for the mark
over the hero (game/art/ui/overclock_edge.png: overclock_look.gd's draw_edge at
EDGE_PICTURE_INNER of the side).

  .venv/Scripts/python.exe -I tools/art/new_icons.py [--out <dir>] [--sheet <out.jpg>]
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
OUT = os.path.join(ROOT, "game", "art", "ui", "chambers")
EDGE_OUT = os.path.join(ROOT, "game", "art", "ui", "overclock_edge.png")


def arc(cx, cy, r, a0, a1, steps=40, ry=None):
    ry = r if ry is None else ry
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / steps)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / steps))) for i in range(steps + 1)]


def curve(points, steps=12):
    """A smooth line through `points` (Catmull-Rom)."""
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


def rail():
    """«Гиперболоид»: Garin's hyperboloid - an hourglass of two curved walls - and
    its thin ray straight out of the waist, a flash where it strikes."""
    lines = [
        arc(24, 22, 15, 0, 360, 48, 5),
        arc(24, 78, 15, 0, 180, 24, 5),
        curve([(9, 22), (16, 38), (18, 50), (16, 62), (9, 78)]),
        curve([(39, 22), (32, 38), (30, 50), (32, 62), (39, 78)]),
        [(40, 50), (84, 50)],
        [(88, 50), (96, 50)],
        [(86, 42), (88, 36)],
        [(86, 58), (88, 64)],
        [(58, 44), (61, 40)],
        [(70, 56), (73, 60)],
    ]
    return {"lines": lines, "dots": []}


def harpoon():
    """«Гарпун»: a barbed head flying up and right on its shaft, a ring at its foot,
    the cable trailing behind in a wave."""
    def at(u, v):
        # Along the shaft (u, its foot 0, the tip 70) and across it (v).
        c, s = math.cos(math.radians(-45)), math.sin(math.radians(-45))
        return (30 + u * c - v * s, 70 + u * s + v * c)
    lines = [
        [at(5, 0), at(58, 0)],
        [at(54, -9), at(72, 0), at(54, 9)],
        [at(54, -9), at(58, 0), at(54, 9)],
        [at(44, 0), at(38, -7)],
        [at(44, 0), at(38, 7)],
        arc(*at(0, 0), 5, 0, 360, 24),
        curve([at(-5, 0), (22, 76), (20, 84), (12, 86), (9, 93), (2, 96)], 10),
    ]
    return {"lines": lines, "dots": []}


def white_noise():
    """«Белый шум»: a screen full of static - jagged noise lines and specks in a
    rounded frame on two short legs."""
    import random
    rng = random.Random(1911)
    r = 6
    x0, y0, x1, y1 = 10, 18, 90, 72
    frame = arc(x1 - r, y0 + r, r, -90, 0, 8) + arc(x1 - r, y1 - r, r, 0, 90, 8) + arc(x0 + r, y1 - r, r, 90, 180, 8) + arc(x0 + r, y0 + r, r, 180, 270, 8)
    frame.append(frame[0])
    lines = [frame, [(36, 72), (30, 84)], [(64, 72), (70, 84)]]
    for y in (32, 45, 58):
        pts = []
        x = 18.0
        while x <= 82.0:
            pts.append((x, y + rng.uniform(-5.0, 5.0)))
            x += rng.uniform(4.0, 7.0)
        pts.append((82.0, y))
        lines.append(pts)
    dots = [(rng.uniform(20, 80), rng.uniform(26, 64), 1.5) for _ in range(7)]
    return {"lines": lines, "dots": dots}


def vent():
    """«Инжектор»: an injector aslant - its barrel with marks, the needle out of it,
    the plunger and its grip behind."""
    def at(u, v):
        # Along the injector (u, from its back to its tip) and across it (v).
        c, s = math.cos(math.radians(-45)), math.sin(math.radians(-45))
        return (50 + u * c - v * s, 50 + u * s + v * c)
    barrel = [at(-22, -8), at(22, -8), at(22, 8), at(-22, 8), at(-22, -8)]
    lines = [
        barrel,
        [at(22, -4), at(30, -4), at(30, 4), at(22, 4)],
        [at(30, 0), at(48, 0)],
        [at(-22, 0), at(-38, 0)],
        [at(-38, -9), at(-38, 9)],
        [at(-22, -14), at(-22, 14)],
        [at(-10, -8), at(-10, -2)],
        [at(0, -8), at(0, -2)],
        [at(10, -8), at(10, -2)],
    ]
    return {"lines": lines, "dots": []}


def whisper():
    """«Обратная связь»: a loop of two arrows chasing each other round a pulse."""
    lines = []
    for a0, a1 in ((200, 330), (20, 150)):
        lines.append(arc(50, 50, 36, a0, a1, 30))
        end = math.radians(a1)
        tip = (50 + 36 * math.cos(end), 50 + 36 * math.sin(end))
        # The arrowhead along the circle's way at its end.
        way = end + math.pi / 2
        for side in (-1, 1):
            back = (tip[0] - 9 * math.cos(way) + side * 6 * math.cos(end), tip[1] - 9 * math.sin(way) + side * 6 * math.sin(end))
            lines.append([back, tip])
    lines.append([(30, 52), (40, 52), (45, 40), (52, 64), (58, 46), (62, 52), (70, 52)])
    return {"lines": lines, "dots": []}


def edge_picture(path, size=256, inner=0.72, teeth=10, rim=2.0, line=1.5, out_in=1.0, out_out=4.0):
    """overclock_look.gd's draw_edge drawn big: a rim on the chamber's edge and a
    toothed ring out of it - white on transparent."""
    big = size * 4
    image = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(image)
    c = big / 2
    r = inner * big / 2
    s = r / 15.0
    w = rim * s
    ring = arc(c, c, r - w / 2, 0, 360, 180)
    draw.line(ring, fill=255, width=int(round(w)))
    pts = []
    for i in range(teeth * 2):
        rr = r + (out_out if i % 2 == 0 else out_in) * s
        a = -math.pi / 2 + math.pi * i / teeth
        pts.append((c + rr * math.cos(a), c + rr * math.sin(a)))
    pts.append(pts[0])
    lw = line * s
    draw.line(pts, fill=255, width=int(round(lw)), joint="curve")
    for x, y in pts:
        draw.ellipse((x - lw / 2, y - lw / 2, x + lw / 2, y + lw / 2), fill=255)
    alpha = image.resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.putalpha(alpha)
    out.save(path)


def main():
    out_dir = OUT
    if "--out" in sys.argv:
        out_dir = os.path.abspath(sys.argv[sys.argv.index("--out") + 1])
    os.makedirs(out_dir, exist_ok=True)
    made = []
    for module, make in (("rail", rail), ("harpoon", harpoon), ("white_noise", white_noise), ("vent", vent), ("whisper", whisper)):
        vector = make()
        icon = CI.fitted(vector)
        with open(os.path.join(out_dir, module + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(CI.svg_of(icon))
        CI.png_of(icon).save(os.path.join(out_dir, module + ".png"))
        CI.png_of(icon, CI.SMALL_SIZE, CI.SMALL_WIDTH).save(os.path.join(out_dir, module + CI.SMALL_SUFFIX + ".png"))
        made.append(module)
        print("ICON", module, len(icon["lines"]), "lines", len(icon["dots"]), "dots")
    edge = EDGE_OUT if out_dir == OUT else os.path.join(out_dir, "overclock_edge.png")
    edge_picture(edge)
    print("EDGE", edge)
    if "--sheet" in sys.argv:
        sheet_path = sys.argv[sys.argv.index("--sheet") + 1]
        names = sorted(n[:-4] for n in os.listdir(OUT) if n.endswith(".png") and not n.endswith("_small.png"))
        names = [n for n in names if n not in made] + made
        cols = 7
        rows = (len(names) + cols - 1) // cols + 1
        sheet = Image.new("RGB", (cols * 150, rows * 170), (14, 16, 20))
        d = ImageDraw.Draw(sheet)
        for i, name in enumerate(names):
            x, y = (i % cols) * 150, (i // cols) * 170
            src = os.path.join(out_dir if name in made else OUT, name + ".png")
            im = Image.open(src).resize((128, 128), Image.LANCZOS)
            sheet.paste(im, (x + 11, y + 30), im)
            d.text((x + 10, y + 8), name + (" (new)" if name in made else ""), fill=(220, 220, 220) if name not in made else (255, 210, 120))
        # The small ones of the new, at their size, as on the dial.
        y = (rows - 1) * 170
        for i, name in enumerate(made):
            im = Image.open(os.path.join(out_dir, name + CI.SMALL_SUFFIX + ".png")).resize((32, 32), Image.LANCZOS)
            sheet.paste(im, (10 + i * 60, y + 30), im)
        edge_im = Image.open(edge).resize((96, 96), Image.LANCZOS)
        sheet.paste(edge_im, (cols * 150 - 120, y + 20), edge_im)
        sheet.save(sheet_path, quality=92)
        print("SHEET", sheet_path)


if __name__ == "__main__":
    main()
