"""Task 30 (the author's tasks/30_perks.md, «Плакаты»; the lead's slice B): the
run's upgrades' posters for the game's choice cards - each poster as
assets/perks/picks.json chooses it (the author's picks), brought to one form:
SIZE (2:3), its art over a plain band of BAND of its height at the bottom in
the poster's own cream (its band's median colour) - the engine sets the name
and the slogan there (the poster carries no text). The art over the poster's
own band is fitted to the box over the band by cover: scaled to fill it, the
excess cut evenly (a few per cent at most). Out: game/art/ui/posters/<upgrade
id>.jpg (JPEG, quality QUALITY: the build's size).

Task 53 (docs/tasks/53_posters.md): 43 more, of two shapes - 896x1200 (its sides
cut, 4-9 %) and 768x1376 (narrower than the box: its top and bottom cut, about a
fifth; the author: keep the pictures as they are). Where the even cut would go
through the hero's head or the card's main thing the window is moved for that
card (SHIFT); nothing is stretched.

  .venv/Scripts/python.exe tools/art/upgrade_posters.py [--out <dir>] [--sheet <out.jpg>]
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PICKS = os.path.join(ROOT, "assets", "perks", "picks.json")
OUT = os.path.join(ROOT, "game", "art", "ui", "posters")
# The picks' names -> the upgrades' ids (Upgrades).
IDS = {"servo_joint": "servo", "pavlov_reflex": "reflex", "korablev_thrust": "thrust"}
SIZE = (512, 768)
BAND = 0.16
QUALITY = 86
# A row of the band: its luminance this even and this light (0-255).
BAND_SPREAD = 9.0
BAND_LIGHT = 175.0
# Rows of art in a row that end the band going up (a speck in the band is no art).
BAND_BREAK = 4
# Task 53: the cut's window moved for an upgrade - (x, y), each a share of the
# spare from -1 (the window at the art's left / top edge) through 0 (the even cut)
# to 1 (at its right / bottom edge).
SHIFT = {
    # 768x1376, the top and the bottom cut:
    "on_demand": (0.0, -0.8),  # his hair whole
    "overheat": (0.0, -0.7),  # the lamp over him whole, the cable's loop too
    "dash_ram": (0.0, 0.95),  # his feet and the robot's on the ground, the robot's head whole
    "konspekt": (0.0, 1.0),  # the desk and the notebook
    "armored": (0.0, 0.15),  # the chrome feet on the rubble, his hair whole
    # 896x1200, the sides cut:
    "dezhurny": (-0.8, 0.0),  # the fist on the expander's left handle
    "buckshot": (-0.5, 0.0),  # the sowing hand's fingers, the chrome hand too
    "cover": (1.0, 0.0),  # the bolts off the shield
    "resonance": (1.0, 0.0),  # the cracking bulb (its right edge the picture's own)
    "double_count": (1.0, 0.0),  # the cabinet's right wall
}


def band_top(image):
    """The first row of the poster's plain band at the bottom (its height when
    there is none)."""
    grey = np.asarray(image.convert("L"), dtype=np.float32)
    h = grey.shape[0]
    top = h
    breaks = 0
    for y in range(h - 1, h // 2, -1):
        row = grey[y, grey.shape[1] // 20 : -grey.shape[1] // 20]
        plain = row.std() < BAND_SPREAD and row.mean() > BAND_LIGHT
        if plain:
            top = y
            breaks = 0
        else:
            breaks += 1
            if breaks >= BAND_BREAK:
                break
    return top


def poster_of(path, shift=(0.0, 0.0)):
    image = Image.open(path).convert("RGB")
    top = band_top(image)
    pixels = np.asarray(image)
    band = pixels[top:] if image.height - top >= 4 else pixels[-max(4, image.height // 50):]
    cream = tuple(int(v) for v in np.median(band.reshape(-1, 3), axis=0))
    art = image.crop((0, 0, image.width, top))
    box = (SIZE[0], int(round(SIZE[1] * (1.0 - BAND))))
    k = max(box[0] / art.width, box[1] / art.height)
    scaled = art.resize((int(round(art.width * k)), int(round(art.height * k))), Image.LANCZOS)
    left = int((scaled.width - box[0]) * (1.0 + shift[0]) / 2.0)
    upper = int((scaled.height - box[1]) * (1.0 + shift[1]) / 2.0)
    fitted = scaled.crop((left, upper, left + box[0], upper + box[1]))
    out = Image.new("RGB", SIZE, cream)
    out.paste(fitted, (0, 0))
    cut = 1.0 - (box[0] * box[1]) / float(scaled.width * scaled.height)
    return out, {"band": (image.height - top) / image.height, "cream": cream, "cut": cut}


def main():
    global OUT
    if "--out" in sys.argv:
        OUT = os.path.abspath(sys.argv[sys.argv.index("--out") + 1])
    os.makedirs(OUT, exist_ok=True)
    with open(PICKS, encoding="utf-8") as f:
        picks = json.load(f)["posters"]
    made = []
    for name, rel in picks.items():
        upgrade = IDS.get(name, name)
        poster, info = poster_of(os.path.join(ROOT, "assets", "perks", rel), SHIFT.get(upgrade, (0.0, 0.0)))
        poster.save(os.path.join(OUT, upgrade + ".jpg"), quality=QUALITY, optimize=True)
        made.append(upgrade)
        print("POSTER %-12s from %-58s its band %.0f %%, cut %.1f %%, cream %s%s" % (upgrade, rel, 100 * info["band"], 100 * info["cut"], info["cream"], ", moved %s" % (SHIFT[upgrade],) if upgrade in SHIFT else ""))
    if "--sheet" in sys.argv:
        out = sys.argv[sys.argv.index("--sheet") + 1]
        w, h = 192, 288
        cols = 8
        rows = (len(made) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * (w + 6), rows * (h + 20)), (30, 30, 34))
        d = ImageDraw.Draw(sheet)
        for i, upgrade in enumerate(made):
            x, y = (i % cols) * (w + 6), (i // cols) * (h + 20)
            sheet.paste(Image.open(os.path.join(OUT, upgrade + ".jpg")).resize((w, h)), (x, y + 18))
            d.text((x + 3, y + 3), upgrade, fill=(230, 230, 230))
        sheet.save(out, quality=88)


if __name__ == "__main__":
    main()
