"""The house between the tiers (docs/tasks/139_tower_between_tiers.md): its measures in metres and the place of every
picture of game/art/tower/. The one list of them: tools/art/tower/bake.py draws by it and writes it out as
game/art/tower/layers.json, which the game reads.

A place is (x0, x1, z0, z1) on the plane of the house's front: x to the right from its middle, z up from the pavement.
The pictures are drawn by a camera tilted down by TILT, so a metre up takes cos(TILT) of a metre across.
"""

import json
import math
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
GAME = os.path.join(ROOT, "game", "art", "tower")
WORK = os.path.join(ROOT, ".logs", "tower_art")

TILT = math.radians(9)
UP = math.cos(TILT)
SLAB = 0.55
SHAFT = (-9.5, -6.3)
# tier: (floor, ceiling, half width)
TIERS = {
    "b": (-6.5, -SLAB, 17),
    "1": (0, 7, 17),
    "2": (7 + SLAB, 15.4, 13.5),
    "3": (15.4 + SLAB, 22.8, 12),
    "4": (22.8 + SLAB, 31.4, 10),
}
ROOF = {"floor": 31.95, "top": 46.0, "half_width": 10}
FACADE = (-20, 20, -SLAB, 58)
ROOF_LIT = (-12, 12, 31.4, 58)
GROUND = (-60, 60, -14, 0.02)
STAIRS_LIT = (-20, 0, -SLAB, 34)
WINDOWS = {"b": (-SLAB, 3.2), "1": (-SLAB, 9.5), "2": (5, 18), "3": (13, 25.4), "4": (20.4, 34)}

# The city stands this far behind the front; there a pixel of its picture is CITY_PIXEL metres.
CITY_BEHIND = 260
CITY_PIXEL = 0.395
CITY_SIZE = (2168, 1080)
# The house's middle in the city's picture, pixels, and the horizon, a share of its height from the top.
CITY_HOUSE_X = 889
CITY_HORIZON = 0.66


def tier_place(tier):
    floor, ceiling, half = TIERS[tier]
    return (-half, half, floor - SLAB, ceiling + SLAB)


def city_place():
    """z from the horizon: the city's horizon follows the camera (see layers.json's "horizon")."""
    width, height = CITY_SIZE
    left = -CITY_HOUSE_X * CITY_PIXEL
    top = height * CITY_HORIZON * CITY_PIXEL
    return (left, left + width * CITY_PIXEL, top - height * CITY_PIXEL, top)


def layers():
    """Every picture from the back to the front: (name, place or None for the screen's own, metres behind, blend)."""
    out = [("city", city_place(), CITY_BEHIND, "mix"), ("ground", GROUND, 0, "mix"), ("facade", FACADE, 0, "mix")]
    out.append(("roof_on", ROOF_LIT, 0, "mix"))
    out += [("windows_" + t, (-20, 20, *WINDOWS[t]), 0, "add") for t in TIERS]
    out.append(("stairs", STAIRS_LIT, 0, "add"))
    for t in TIERS:
        out += [("tier_%s_%s" % (t, state), tier_place(t), 0, "mix") for state in ("off", "on")]
    out += [("street", None, 0, "mix"), ("mist", None, 0, "mix"), ("grain", None, 0, "overlay")]
    return out


def write(sizes):
    """layers.json; sizes: name -> (width, height) of the picture as it is baked."""
    house = {
        "up": round(UP, 6),
        "slab": SLAB,
        "shaft": SHAFT,
        "tiers": [{"id": t, "floor": f, "ceiling": c, "half_width": h} for t, (f, c, h) in TIERS.items()],
        "roof": ROOF,
    }
    rows = []
    for order, (name, place, behind, blend) in enumerate(layers()):
        row = {"name": name, "file": "res://art/tower/%s.png" % name, "size": sizes[name], "order": order}
        row.update({"blend": blend, "behind": behind})
        if place is not None:
            row.update({k: round(v, 4) for k, v in zip(("x0", "x1", "z0", "z1"), place)})
        rows.append(row)
    text = ",\n".join("\t\t" + json.dumps(row) for row in rows)
    with open(os.path.join(GAME, "layers.json"), "w", encoding="utf-8", newline="\n") as file:
        file.write('{\n\t"house": %s,\n\t"layers": [\n%s\n\t]\n}\n' % (json.dumps(house), text))
