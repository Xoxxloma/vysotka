"""Task 47.4 (rules §8б.19, the author: «мне нравится трафарет на полу»): the
doors' signs as paint stencils on the floor before a doorway - thick strokes cut
by a stencil's bridges, the paint worn at random (the same each run). White on
clear: the game tints them its worn ochre paint (DoorStencil.PAINT).

    stairs    a flight going up and an arrow over it (tier 1's stairs)
    vent      a duct's grate (the ventilation, both tiers)
    flats     a flat's door, its handle, peephole and number plate
    workshop  a gear (tier 2's workshop, the stairs' way there)
    store     a crate (tier 2's store, the flats' way there)
    next      an arrow on into the doorway
    rest      a bed and its pillow
    fight     a fist
    boss      three heads
    cross     a cross over a sign: the way shut for maintenance (§8ц.7)
    nut       a hex nut: an easter room's door (task 83, §8яяа.1 - the Zone's nuts)

Writes game/art/ui/door_stencils/<sign>.png (256 px); --only <sign> that one alone.

    python tools/art/door_stencils.py [--out folder] [--sheet out.png] [--only sign]
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "art", "ui", "door_stencils")
SIZE = 256
BIG = 1024
W = 74
BRIDGE = 9


def stairs(d):
    pts = [(170, 860), (330, 860), (330, 700), (490, 700), (490, 540), (650, 540), (650, 380), (850, 380)]
    d.line(pts, fill=255, width=W, joint="curve")
    d.line([(250, 470), (560, 180)], fill=255, width=W)
    d.polygon([(620, 120), (470, 150), (590, 270)], fill=255)
    return [((330, 780), 0), ((490, 620), 0), ((650, 460), 0), ((400, 330), 1)]


def vent(d):
    d.rectangle([180, 180, 844, 844], outline=255, width=W)
    for y in (330, 450, 570, 690):
        d.line([(250, y), (774, y)], fill=255, width=46)
    return [((512, 180), 1), ((512, 844), 1), ((180, 512), 0), ((844, 512), 0)]


def flats(d):
    d.rectangle([300, 140, 724, 900], outline=255, width=W)
    d.ellipse([600, 500, 660, 560], fill=255)
    d.rectangle([450, 230, 574, 300], fill=255)
    d.ellipse([490, 360, 534, 404], fill=255)
    return [((512, 140), 1), ((512, 900), 1), ((300, 700), 0), ((724, 300), 0)]


def workshop(d):
    cx, cy, r = 512, 512, 230
    for k in range(8):
        a = math.radians(k * 45)
        x, y = cx + math.cos(a) * (r + 60), cy + math.sin(a) * (r + 60)
        d.line([(cx + math.cos(a) * r, cy + math.sin(a) * r), (x, y)], fill=255, width=110)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=255, width=W + 20)
    d.ellipse([cx - 90, cy - 90, cx + 90, cy + 90], outline=255, width=W - 10)
    return [((cx - r - 10, cy), 0), ((cx + r + 10, cy), 0)]


def store(d):
    d.rectangle([200, 260, 824, 820], outline=255, width=W)
    d.line([(200, 260), (824, 820)], fill=255, width=W - 14)
    d.line([(824, 260), (200, 820)], fill=255, width=W - 14)
    d.line([(160, 260), (864, 260)], fill=255, width=W)
    return [((512, 820), 1), ((200, 540), 0), ((824, 540), 0)]


def next_sign(d):
    d.line([(512, 880), (512, 360)], fill=255, width=W + 30)
    d.polygon([(512, 130), (250, 430), (774, 430)], fill=255)
    return [((512, 620), 0)]


def rest(d):
    d.rectangle([220, 300, 804, 820], outline=255, width=W)
    d.rectangle([300, 360, 724, 470], fill=255)
    d.line([(220, 560), (804, 560)], fill=255, width=W - 20)
    return [((512, 300), 1), ((512, 820), 1), ((220, 690), 0), ((804, 690), 0)]


def fight(d):
    for k in range(4):
        x = 300 + k * 110
        d.rounded_rectangle([x, 260, x + 96, 470], radius=40, fill=255)
    d.rounded_rectangle([290, 450, 760, 760], radius=60, fill=255)
    d.line([(300, 560), (210, 430)], fill=255, width=96)
    d.rectangle([340, 760, 720, 880], fill=255)
    return [((512, 760), 1), ((300, 605), 0)]


def boss(d):
    for cx in (270, 512, 754):
        d.ellipse([cx - 95, 260, cx + 95, 450], outline=255, width=W - 14)
        d.arc([cx - 150, 490, cx + 150, 860], 180, 360, fill=255, width=W - 14)
    return [((175, 355), 0), ((417, 355), 0), ((659, 355), 0)]


def cross(d):
    d.line([(170, 170), (854, 854)], fill=255, width=W + 20)
    d.line([(854, 170), (170, 854)], fill=255, width=W + 20)
    return []


def nut(d):
    cx, cy = 512, 512
    outer = [(cx + math.cos(math.radians(30 + k * 60)) * 330, cy + math.sin(math.radians(30 + k * 60)) * 330) for k in range(6)]
    d.polygon(outer, fill=255)
    d.ellipse([cx - 150, cy - 150, cx + 150, cy + 150], fill=0)
    return [((cx, cy - 240), 1), ((cx, cy + 240), 1)]


SIGNS = {
    "stairs": stairs, "vent": vent, "flats": flats, "workshop": workshop, "store": store,
    "next": next_sign, "rest": rest, "fight": fight, "boss": boss, "cross": cross, "nut": nut,
}


def worn(image, seed):
    rng = random.Random(seed)
    wear = Image.new("L", image.size, 255)
    d = ImageDraw.Draw(wear)
    for _ in range(320):
        x, y = rng.randrange(BIG), rng.randrange(BIG)
        r = rng.choice((2, 3, 4, 6))
        d.ellipse([x - r, y - r, x + r, y + r], fill=0)
    wear = wear.filter(ImageFilter.GaussianBlur(2))
    return Image.composite(image, Image.new("L", image.size, 0), wear.point(lambda v: 255 if v > 120 else 0))


def make(name, seed):
    image = Image.new("L", (BIG, BIG), 0)
    d = ImageDraw.Draw(image)
    for (x, y), vertical in SIGNS[name](d):
        if vertical:
            d.rectangle([x - BRIDGE, y - 60, x + BRIDGE, y + 60], fill=0)
        else:
            d.rectangle([x - 60, y - BRIDGE, x + 60, y + BRIDGE], fill=0)
    alpha = worn(image, seed).resize((SIZE, SIZE), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def main():
    out = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else OUT
    os.makedirs(out, exist_ok=True)
    made = []
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    for seed, name in enumerate(SIGNS):
        if only and name != only:
            continue
        image = make(name, 47 + seed)
        image.save(os.path.join(out, name + ".png"))
        made.append(image)
        print("wrote", name)
    if "--sheet" in sys.argv:
        sheet = Image.new("RGB", (SIZE * len(made), SIZE), (60, 60, 66))
        for index, image in enumerate(made):
            sheet.paste(image, (SIZE * index, 0), image)
        sheet.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
