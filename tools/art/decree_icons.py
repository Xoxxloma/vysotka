"""Task 31.10 (rules §8ям.2): the decrees' signs - vector line pictograms, one
line width, white on clear (the game tints them the Housekeeper's amber,
NeonLook.AMBER). Each icon is a list of strokes in a 100 x 100 box:

    ("line", [(x, y), ...])     a polyline, round caps and joins
    ("circle", (x, y), r)       a ring
    ("dot", (x, y), r)          a filled round part

Writes game/art/ui/decrees/<id>.svg (the source), <id>.png (128 px, the door's
sign) and <id>_small.png (48 px, a thicker line: the wave counter, the scouting).

    python tools/art/decree_icons.py [--out folder] [--sheet out.png]
"""
import math
import os
import sys

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "art", "ui", "decrees")
WIDTH = 7.0
WIDTH_SMALL = 9.5
SIZE = 128
SIZE_SMALL = 48
SUPER = 8


def _wave(y, amp=6.0, x0=10.0, x1=90.0, waves=2.0, steps=32):
    return [(x0 + (x1 - x0) * i / steps, y + amp * math.sin(2.0 * math.pi * waves * i / steps)) for i in range(steps + 1)]


def _arc(cx, cy, r, a0, a1, steps=24):
    """Points of a circle's arc from angle a0 to a1 (degrees, y down)."""
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / steps)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / steps))) for i in range(steps + 1)]


def _arrow(tip, way):
    """An arrow from 20 out to its tip, pointing along `way` (a unit axis)."""
    tx, ty = tip
    wx, wy = way
    tail = (tx - wx * 20.0, ty - wy * 20.0)
    left = (tx - wx * 9.0 - wy * 9.0, ty - wy * 9.0 + wx * 9.0)
    right = (tx - wx * 9.0 + wy * 9.0, ty - wy * 9.0 - wx * 9.0)
    return [("line", [tail, tip]), ("line", [left, tip, right])]


ICONS = {
    # Капремонт: the floor's tiles, one fallen through - a crack across, its tile dropping.
    "capital": [
        ("line", [(12, 12), (88, 12), (88, 52)]),
        ("line", [(12, 12), (12, 88), (52, 88)]),
        ("line", [(50, 12), (50, 50), (12, 50)]),
        ("line", [(50, 50), (62, 58), (56, 68), (70, 78)]),
        ("line", [(66, 60), (90, 66), (84, 92), (60, 86), (66, 60)]),
    ],
    # Уплотнение: the room squeezed - four arrows into a small square.
    "crowding": [
        ("line", [(34, 34), (66, 34), (66, 66), (34, 66), (34, 34)]),
    ] + _arrow((50, 26), (0, 1)) + _arrow((50, 74), (0, -1)) + _arrow((26, 50), (1, 0)) + _arrow((74, 50), (-1, 0)),
    # Затопление: water over the floor, a dry crate standing out of it.
    "flood": [
        ("line", [(36, 18), (64, 18), (64, 48), (36, 48), (36, 18)]),
        ("line", [(36, 33), (64, 33)]),
        ("line", _wave(62)),
        ("line", _wave(82)),
    ],
    # Русская рулетка: the drum's cylinder, one chamber loaded.
    "roulette": [
        ("circle", (50, 50), 42),
    ] + [("circle", (50 + 24 * math.sin(math.pi * k / 3), 50 - 24 * math.cos(math.pi * k / 3)), 8) for k in range(1, 6)] + [
        ("dot", (50, 26), 11.5),
    ],
    # Бег трусцой: a runner, the lines of his run behind him.
    "jog": [
        ("circle", (62, 16), 8),
        ("line", [(57, 28), (48, 56)]),
        ("line", [(36, 36), (55, 33), (66, 44), (76, 38)]),
        ("line", [(48, 56), (64, 68), (60, 88)]),
        ("line", [(48, 56), (36, 72), (20, 70)]),
        ("line", [(8, 40), (24, 40)]),
        ("line", [(12, 54), (30, 54)]),
    ],
    # Тяжёлое решение (§8ям.12а): a kettlebell - its handle flaring out of the
    # shoulders, flat on top (a narrow arch read as a padlock), a flat foot.
    "heavy": [
        ("circle", (50, 62), 28),
        ("line", [(35, 44), (29, 22)] + _arc(38, 21, 9, 175, 270) + [(38, 12), (62, 12)] + _arc(62, 21, 9, 270, 365) + [(71, 22), (65, 44)]),
        ("line", [(38, 91), (62, 91)]),
    ],
    # Task 71 (§8яэ): tier 3's. Приём по записи: a clock - its time running out.
    "appointment": [
        ("circle", (50, 52), 38),
        ("line", [(50, 52), (50, 28)]),
        ("line", [(50, 52), (68, 62)]),
        ("line", [(40, 8), (60, 8)]),
    ],
    # Внеплановая проверка: a magnifier over a sheet.
    "audit": [
        ("line", [(14, 10), (56, 10), (56, 30)]),
        ("line", [(14, 10), (14, 88), (40, 88)]),
        ("line", [(24, 30), (40, 30)]),
        ("circle", (60, 56), 20),
        ("line", [(74, 70), (90, 88)]),
    ],
    # Тишина в зале: a speaker, its sound struck through.
    "silence": [
        ("line", [(12, 38), (28, 38), (50, 18), (50, 82), (28, 62), (12, 62), (12, 38)]),
        ("line", _arc(52, 50, 22, -45, 45)),
        ("line", _arc(52, 50, 36, -45, 45)),
        ("line", [(10, 90), (90, 10)]),
    ],
    # Сверхурочные: the clock's hand gone round again - a ring with an arrow on it.
    "overtime": [
        ("line", _arc(50, 54, 36, -80, 230)),
        ("line", [(50 + 36 * math.cos(math.radians(230)) - 13, 54 + 36 * math.sin(math.radians(230)) + 3),
                  (50 + 36 * math.cos(math.radians(230)), 54 + 36 * math.sin(math.radians(230))),
                  (50 + 36 * math.cos(math.radians(230)) + 2, 54 + 36 * math.sin(math.radians(230)) + 14)]),
        ("line", [(50, 54), (50, 34)]),
        ("line", [(50, 54), (64, 54)]),
    ],
    # Аврал: twice the figures, running - two chevrons doubled.
    "rush": [
        ("line", [(14, 22), (40, 50), (14, 78)]),
        ("line", [(38, 22), (64, 50), (38, 78)]),
        ("line", [(62, 22), (88, 50), (62, 78)]),
    ],
    # Ответственное лицо: one figure pointed out - an arrow down at his head.
    "duty": _arrow((50, 26), (0, 1)) + [
        ("circle", (50, 48), 13),
        ("line", _arc(50, 94, 31, 180, 360) + [(19, 94)]),
    ],
}


def svg_of(strokes, width=WIDTH):
    parts = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100">',
             '<g fill="none" stroke="#ffffff" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round">' % width]
    for stroke in strokes:
        if stroke[0] == "line":
            parts.append('<polyline points="%s"/>' % " ".join("%.1f,%.1f" % p for p in stroke[1]))
        elif stroke[0] == "circle":
            (x, y), r = stroke[1], stroke[2]
            parts.append('<circle cx="%.1f" cy="%.1f" r="%.1f"/>' % (x, y, r))
        elif stroke[0] == "dot":
            (x, y), r = stroke[1], stroke[2]
            parts.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#ffffff" stroke="none"/>' % (x, y, r))
    parts.append("</g></svg>")
    return "\n".join(parts) + "\n"


def png_of(strokes, size=SIZE, width=WIDTH):
    big = size * SUPER
    k = big / 100.0
    w = width * k
    image = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(image)

    def cap(x, y):
        draw.ellipse([x * k - w / 2, y * k - w / 2, x * k + w / 2, y * k + w / 2], fill=255)

    for stroke in strokes:
        if stroke[0] == "line":
            points = [(x * k, y * k) for x, y in stroke[1]]
            draw.line(points, fill=255, width=int(round(w)), joint="curve")
            for x, y in stroke[1]:
                cap(x, y)
        elif stroke[0] == "circle":
            (x, y), r = stroke[1], stroke[2]
            draw.ellipse([(x - r) * k - w / 2, (y - r) * k - w / 2, (x + r) * k + w / 2, (y + r) * k + w / 2], fill=255)
            inner = r * k - w / 2
            if inner > 0:
                draw.ellipse([x * k - inner, y * k - inner, x * k + inner, y * k + inner], fill=0)
        elif stroke[0] == "dot":
            (x, y), r = stroke[1], stroke[2]
            draw.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=255)
    alpha = image.resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def main():
    out = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else OUT
    os.makedirs(out, exist_ok=True)
    sheet_path = sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else ""
    for name, strokes in ICONS.items():
        with open(os.path.join(out, name + ".svg"), "w", encoding="utf-8", newline="\n") as handle:
            handle.write(svg_of(strokes))
        png_of(strokes).save(os.path.join(out, name + ".png"))
        png_of(strokes, SIZE_SMALL, WIDTH_SMALL).save(os.path.join(out, name + "_small.png"))
    if sheet_path:
        # On the game's dark panel, amber, both sizes (the small one at 1x and 2x).
        cell = SIZE + 24
        sheet = Image.new("RGB", (cell * len(ICONS), cell + SIZE_SMALL * 2 + 36), (22, 24, 30))
        amber = (255, 158, 64)
        for i, (name, strokes) in enumerate(ICONS.items()):
            for img, at in ((png_of(strokes), (i * cell + 12, 12)),
                            (png_of(strokes, SIZE_SMALL, WIDTH_SMALL), (i * cell + 12, cell + 8)),
                            (png_of(strokes, SIZE_SMALL, WIDTH_SMALL).resize((SIZE_SMALL * 2, SIZE_SMALL * 2), Image.NEAREST), (i * cell + 12 + SIZE_SMALL + 8, cell + 8))):
                tint = Image.new("RGB", img.size, amber)
                sheet.paste(tint, at, img.split()[3])
        sheet.save(sheet_path, quality=92)
    print("ok", len(ICONS))


if __name__ == "__main__":
    main()
