"""The teacher's papers among the things of the real world (design.md s8n.11): a notebook's spread with the plan of the
house and a leaf with the days crossed out, on squared paper, in pencil; no words on them.

    .venv/Scripts/python.exe tools/models/props/reality_papers.py

game/art/props/real_notebook/pages.png (reality_props.py lays it on the model), game/art/props/real_days/flat.png.
"""
import os
import random
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, ".tools"))
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

PROPS = os.path.join(ROOT, "game", "art", "props")
# Before PropLight's lift (x1.8): the paper reads as cream, not as a lamp.
PAPER, SQUARES, PENCIL = (128, 124, 110), (92, 101, 112), (38, 38, 42)


def squared(size, step):
    page = Image.new("RGB", size, PAPER)
    pen = ImageDraw.Draw(page)
    for x in range(0, size[0], step):
        pen.line((x, 0, x, size[1]), fill=SQUARES, width=2)
    for y in range(0, size[1], step):
        pen.line((0, y, size[0], y), fill=SQUARES, width=2)
    return page


def stroke(pen, dice, points, width=5):
    """A line by a hand: its ends a little off, drawn twice."""
    for _ in range(2):
        pen.line([(x + dice.uniform(-2.5, 2.5), y + dice.uniform(-2.5, 2.5)) for x, y in points], fill=PENCIL, width=width)


def pages():
    dice = random.Random(118)
    page = squared((760, 520), 26)
    pen = ImageDraw.Draw(page)
    # The house on the left leaf: a tower in steps, its floors, the way up it.
    for left, top, right, bottom in ((60, 330, 330, 470), (105, 200, 285, 330), (145, 100, 245, 200)):
        stroke(pen, dice, [(left, bottom), (left, top), (right, top), (right, bottom)])
    stroke(pen, dice, [(60, 470), (330, 470)])
    stroke(pen, dice, [(195, 100), (195, 40)])
    for y in (260, 400, 435):
        stroke(pen, dice, [(110 if y < 330 else 65, y), (280 if y < 330 else 325, y)], 3)
    stroke(pen, dice, [(90, 465), (150, 402), (120, 395), (200, 330), (170, 262), (225, 258), (195, 110)], 7)
    # The right leaf: lines of writing no one can read, a column of sums.
    for row in range(9):
        y = 66 + row * 39
        x = 425.0
        while x < 700 - (row % 3) * 60:
            step = dice.uniform(9, 20)
            pen.line((x, y + dice.uniform(-7, 7), x + step, y + dice.uniform(-7, 7)), fill=PENCIL, width=4)
            x += step + (14 if dice.random() < 0.2 else 0)
    pen.line((380, 0, 380, 520), fill=(80, 78, 70), width=7)
    page.save(os.path.join(PROPS, "real_notebook", "pages.png"))


def days():
    dice = random.Random(2091)
    page = squared((520, 720), 26).convert("RGBA")
    pen = ImageDraw.Draw(page)
    # Fours crossed by a fifth, row under row; the last one not full.
    for row in range(8):
        for group in range(4):
            if row == 7 and group > 1:
                continue
            x, y = 48 + group * 112, 40 + row * 82
            for tick in range(4 if row < 7 or group < 1 else 2):
                stroke(pen, dice, [(x + tick * 19, y), (x + tick * 19 + dice.uniform(-4, 4), y + 54)], 5)
            if row < 7 or group < 1:
                stroke(pen, dice, [(x - 12, y + 46), (x + 70, y + 8)], 5)
    # Torn along its left edge, out of the notebook.
    mask = Image.new("L", page.size, 255)
    cut = ImageDraw.Draw(mask)
    edge = [(0, 0)] + [(dice.randint(3, 20), y) for y in range(0, 721, 18)] + [(0, 720)]
    cut.polygon(edge, fill=0)
    cut.polygon([(520, 720), (520, 640), (440, 720)], fill=0)
    page.putalpha(mask.filter(ImageFilter.MinFilter(3)))
    page.save(os.path.join(PROPS, "real_days", "flat.png"))


for folder in ("real_notebook", "real_days"):
    os.makedirs(os.path.join(PROPS, folder), exist_ok=True)
pages()
days()
