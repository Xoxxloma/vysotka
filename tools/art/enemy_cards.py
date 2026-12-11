"""The card index's pictures (the lead, 11 Dec, by the author's word: «в картотеке
страшные 3д модели врагов а я предлагал туда впихнуть концепт-арты»): each card
met shows the concept its model was generated from - the workers cut from the
author's roster sheet and the square concepts cut to 3:4 by CROPS, a neighbour's
bit painted over by ERASE. Each concept is brought down
to HEIGHT at most (never up: the author's own cut-outs are small), its
proportions kept, its edges faded to clear over FEATHER of its shorter side (the
card's plate and its rim show round it; the elite's rim is red). The phantom
(the creep's copy psychosis makes) is the creep's concept in the glitch's violet
(the signal colours: violet only for the glitch and psychosis). A card with no
concept here (the house's core) keeps its model's render (EnemyPortraits).
Out: game/art/enemy_cards/<role>.png.

  .venv/Scripts/python.exe tools/art/enemy_cards.py [--out <dir>] [--sheet <out.png>]
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CHARACTERS = os.path.join(ROOT, "assets", "characters")
OUT = os.path.join(ROOT, "game", "art", "enemy_cards")
# Card role -> its concept under assets/characters (the author's choices: the
# healer's rework, the jumper's b, the kamikaze's c; the Brigade by its foreman).
SOURCES = {
    "hero": "hero/concept.png",
    "creep": "creep_blades/concept.png",
    "shooter": "shooter/concept.png",
    "support": "healer/concept_rework_a_1.png",
    "brute": "brute/concept.png",
    "jumper": "jumper/concept_b_1.png",
    "kamikaze": "kamikaze/concept_c_1.png",
    "fixer": "fixer/concept.png",
    "fused": "fused/concept.png",
    "shock": "shock/concept.png",
    "loader": "loader/concept.png",
    "welder": "welder/concept.png",
    "inspector": "inspector/concept.png",
    "elite": "brute/concept_armor_1.png",
    "phantom": "creep_blades/concept.png",
    "boss": "boss_triple/concept.png",
    "brigade": "brigadier/concept.png",
}
VIOLET = {"phantom"}
# The author (11 Dec, the card sheet: «вырезаны враги из общего кадра слегка
# плохо… сузь»): the workers cut again from his roster sheet (the crops of
# 36efba2e took bits of their neighbours), and the square concepts cut to 3:4 by
# the figure (no dark bands over and under it on the 3:4 plate). Role -> its
# source under assets/characters and the box (left, top, right, bottom, px).
ROSTER = "_roster_workers/roster_workers_v1.png"
CROPS = {
    "fixer": (ROSTER, (1028, 70, 1203, 735)),
    "fused": (ROSTER, (1205, 150, 1536, 520)),
    "loader": (ROSTER, (160, 190, 560, 730)),
    "hero": (SOURCES["hero"], (135, 0, 945, 1080)),
    "brute": (SOURCES["brute"], (173, 0, 1073, 1200)),
    "elite": (SOURCES["elite"], (151, 0, 919, 1024)),
}
# A neighbour no box leaves out, painted over with the sheet's ground (its
# box's own edge's median, ERASE_SOFT px soft): the end of the fused's rail by
# the fixer's dish, the shock's claw over the loader's fork.
ERASE = {
    "fixer": [(1186, 185, 1203, 300)],
    "loader": [(160, 190, 230, 535), (160, 530, 188, 585), (188, 556, 214, 572)],
}
ERASE_SOFT = 10.0
HEIGHT = 640
FEATHER = 0.08
# The glitch's violet by the picture's lightness (0-1): the creep's grey ground
# (0.19) kept as dark as the card's plate, the figure's lights through
# Palette.GLITCH_DEEP and Palette.GLITCH to Palette.GLITCH_PALE.
VIOLET_STOPS = [
    (0.0, (0.01, 0.01, 0.02)),
    (0.19, (0.09, 0.07, 0.14)),
    (0.32, (0.22, 0.08, 0.38)),
    (0.55, (0.66, 0.36, 1.0)),
    (1.0, (0.78, 0.62, 1.0)),
]


def violet(image):
    """`image` in the glitch's violet: its lightness through VIOLET_STOPS."""
    rgb = np.asarray(image.convert("RGB"), dtype=np.float32) / 255.0
    light = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    out = np.zeros(rgb.shape, dtype=np.float32)
    marks = [stop[0] for stop in VIOLET_STOPS]
    for channel in range(3):
        out[..., channel] = np.interp(light, marks, [stop[1][channel] for stop in VIOLET_STOPS])
    return Image.fromarray(np.clip(out * 255.0 + 0.5, 0, 255).astype(np.uint8), "RGB")


def feathered(image):
    """`image` with its alpha faded to clear at its edges (smoothstep over
    FEATHER of its shorter side)."""
    w, h = image.size
    margin = max(FEATHER * min(w, h), 1.0)

    def ramp(n):
        d = np.minimum(np.arange(n) + 0.5, n - np.arange(n) - 0.5) / margin
        d = np.clip(d, 0.0, 1.0)
        return d * d * (3.0 - 2.0 * d)

    alpha = np.outer(ramp(h), ramp(w))
    rgba = np.dstack([np.asarray(image.convert("RGB")), np.clip(alpha * 255.0 + 0.5, 0, 255).astype(np.uint8)])
    return Image.fromarray(rgba, "RGBA")


def erased(image, box, boxes):
    """`image` (cut at `box` of its source) with each of `boxes` (the source's
    px) painted over with the ground round it, soft at its edges."""
    rgb = np.asarray(image, dtype=np.float32)
    h, w = rgb.shape[:2]
    ys = np.arange(h)[:, None] + 0.5
    xs = np.arange(w)[None, :] + 0.5
    for left, top, right, bottom in boxes:
        l, t, r, b = left - box[0], top - box[1], right - box[0], bottom - box[1]
        ring = np.concatenate([
            rgb[max(int(t) - 4, 0):max(int(t), 1), int(l):int(r)].reshape(-1, 3),
            rgb[min(int(b), h - 1):min(int(b) + 4, h), int(l):int(r)].reshape(-1, 3),
            rgb[int(t):int(b), max(int(l) - 4, 0):max(int(l), 1)].reshape(-1, 3),
            rgb[int(t):int(b), min(int(r), w - 1):min(int(r) + 4, w)].reshape(-1, 3),
        ])
        ground = np.median(ring, axis=0)
        # Distance outside the box (0 inside): full paint inside, none past ERASE_SOFT.
        dx = np.maximum(np.maximum(l - xs, xs - r), 0.0)
        dy = np.maximum(np.maximum(t - ys, ys - b), 0.0)
        out = np.sqrt(dx * dx + dy * dy)
        weight = np.clip(1.0 - out / ERASE_SOFT, 0.0, 1.0)[..., None]
        rgb = rgb * (1.0 - weight) + ground * weight
    return Image.fromarray(np.clip(rgb + 0.5, 0, 255).astype(np.uint8), "RGB")


def card(role):
    """The card picture of `role` (RGBA)."""
    if role in CROPS:
        source, box = CROPS[role]
        image = Image.open(os.path.join(CHARACTERS, source)).convert("RGB").crop(box)
        if role in ERASE:
            image = erased(image, box, ERASE[role])
    else:
        image = Image.open(os.path.join(CHARACTERS, SOURCES[role])).convert("RGB")
    if image.height > HEIGHT:
        width = round(image.width * HEIGHT / image.height)
        image = image.resize((width, HEIGHT), Image.LANCZOS)
    if role in VIOLET:
        image = violet(image)
    return feathered(image)


def sheet(pictures, path):
    """All of them in a row on the card plate's colour, for a look."""
    h = HEIGHT // 2
    scaled = [p.resize((round(p.width * h / p.height), h), Image.LANCZOS) for p in pictures]
    out = Image.new("RGBA", (sum(p.width for p in scaled) + 8 * (len(scaled) + 1), h + 16), (28, 31, 38, 255))
    x = 8
    for p in scaled:
        out.alpha_composite(p, (x, 8))
        x += p.width + 8
    out.convert("RGB").save(path)


def main(argv):
    out = OUT
    sheet_path = ""
    args = list(argv)
    while args:
        flag = args.pop(0)
        if flag == "--out":
            out = args.pop(0)
        elif flag == "--sheet":
            sheet_path = args.pop(0)
        else:
            print("unknown argument: %s" % flag)
            return 2
    os.makedirs(out, exist_ok=True)
    pictures = []
    for role in SOURCES:
        picture = card(role)
        picture.save(os.path.join(out, "%s.png" % role), optimize=True)
        pictures.append(picture)
        print("%s %dx%d" % (role, picture.width, picture.height))
    if sheet_path:
        sheet(pictures, sheet_path)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
