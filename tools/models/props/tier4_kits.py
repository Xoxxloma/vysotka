"""Tier 4 «Дворец» props (task 105.2): a kit for each recoloured copy
(game/art/props/palace_<name>, tools/models/props/tier4_recolor.py) -
game/rooms/kits/palace_<name>.tscn, one KitItem of the prop.

Its size: the model's own proportions (KitItem fits a model into its box keeping
them), brought to the one measure of docs/levels/tier4.md §3 that reads the thing
(its height, or its width for a long one; the wave 2 props not in §3 by their
likes). The kit's block (the obstacle a room makes of it) is the footprint of the
things that stand on the floor; a thing on a wall or over the floor has none.
`break` is RoomLayout's break class by §3's «Лом.» column (small: it flies apart;
cover: it breaks as a cover; bearing: it stands).

    python tier4_kits.py        (prints each kit's size against §3's)
"""
import json
import os
import struct

import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
SRC = os.path.join(ROOT, "assets", "props", "tier4")
KITS = os.path.join(ROOT, "game", "rooms", "kits")

# folder: (measure "w"|"h", metres, break, floor (a block), at a wall, up (y of its foot), §3's W x D x H or "")
TABLE = {
    "01_chandelier": ("w", 2.5, "", False, False, 0.0, "2.5 x 2.5 x 1.2"),
    "02_panel_switch": ("h", 2.4, "bearing", True, True, 0.0, "1.2 x 0.4 x 2.4"),
    "03_cooling_grille": ("w", 1.4, "", False, True, 0.0, "1.0 x 0.3 x 1.4"),
    "04_fireworks_crate": ("w", 0.8, "small", True, False, 0.0, "0.8 x 0.6 x 0.6"),
    "05_portrait_screen": ("h", 1.6, "", False, True, 0.9, "1.2 x 0.1 x 1.6"),
    "06_bust_pedestal": ("h", 1.2, "cover", True, False, 0.0, "0.6 x 0.6 x 1.2"),
    "07_banquette": ("w", 1.6, "small", True, True, 0.0, "1.6 x 0.5 x 0.5"),
    "08_waiter_drone": ("w", 0.6, "small", False, False, 0.9, "0.6 x 0.6 x 0.4"),
    "09_palm_tub": ("h", 2.0, "cover", True, False, 0.0, "0.8 x 0.8 x 2.0"),
    "10_palace_door": ("h", 2.8, "", False, True, 0.0, "2.0 x - x 2.8"),
    "12_footlights": ("w", 2.0, "bearing", True, False, 0.0, "2.0 x 0.5 x 0.4"),
    "13_box_parapet": ("h", 1.1, "bearing", True, False, 0.0, "3.0 x 0.6 x 1.1"),
    "14_fly_batten": ("w", 10.0, "", False, False, 0.0, "10 x 0.4 x 2.5"),
    "15_scenery_flat": ("h", 3.0, "cover", True, False, 0.0, "4.0 x 0.8 x 3.0"),
    "16_costume_rail": ("w", 1.8, "cover", True, False, 0.0, "1.8 x 0.6 x 1.8"),
    "17_makeup_station": ("h", 1.8, "cover", True, True, 0.0, "1.2 x 0.6 x 1.8"),
    "18_rigging_winch": ("w", 2.0, "bearing", True, True, 0.0, "2.0 x 1.0 x 2.4"),
    "19_ballet_barre": ("w", 3.0, "", False, True, 0.55, "3.0 x 0.3 x 1.0"),
    "22_prompter_box": ("h", 1.3, "bearing", True, False, 0.0, "1.2 x 1.0 x 0.8"),
    "23_flight_case": ("w", 1.0, "small", True, False, 0.0, "1.0 x 0.6 x 0.7"),
    "25_presidium_table": ("w", 3.0, "bearing", True, False, 0.0, "3.0 x 2.0 x 0.78"),
    "27_seat_row": ("w", 1.8, "", False, False, 0.0, "1.8 x 0.6 x 1.0"),
    "28_balustrade": ("w", 2.0, "bearing", True, False, 0.0, "2.0 x 0.4 x 1.0"),
    "29_banquet_table": ("w", 3.0, "bearing", True, False, 0.0, "3.0 x 2.0 x 0.78"),
    "30_banquet_chair": ("h", 1.1, "small", True, False, 0.0, "0.5 x 0.5 x 1.1"),
    "31_cloches": ("w", 0.9, "small", True, False, 0.0, "0.8 x 0.5 x 0.4"),
    "32_buffet_automat": ("w", 4.0, "bearing", True, True, 0.0, "4.0 x 0.9 x 2.0"),
    "33_dumbwaiter_hatch": ("w", 1.2, "", False, True, 0.4, "1.2 x 0.3 x 1.2"),
    "34_display_case": ("w", 2.0, "cover", True, False, 0.0, "2.0 x 1.0 x 1.1"),
    "36_hydro_column": ("h", 2.4, "cover", True, False, 0.0, "0.8 x 0.8 x 2.4"),
    "39_holo_fireplace": ("w", 2.0, "bearing", True, True, 0.0, "2.0 x 0.6 x 1.6"),
    "41_stage_lift": ("w", 3.0, "", False, False, 0.0, "3.0 x 2.0 x 0.4"),
    "42_switch_cabinets": ("h", 2.4, "bearing", True, True, 0.0, "2.0 x 0.6 x 2.8"),
    "43_holo_projector": ("h", 2.0, "cover", True, False, 0.0, "1.0 x 0.8 x 2.0"),
    "44_counterweights": ("h", 2.4, "bearing", True, False, 0.0, "1.0 x 0.6 x 2.4"),
    "47_projection_console": ("w", 1.6, "cover", True, False, 0.0, ""),
    "50_sofa": ("w", 2.0, "cover", True, True, 0.0, ""),
    "52_sm_console": ("w", 1.4, "cover", True, False, 0.0, "1.4 x 0.7 x 1.2"),
    "54_music_stands": ("w", 1.6, "small", True, False, 0.0, ""),
    "55_console_table": ("h", 1.4, "small", True, True, 0.0, ""),
    "56_armchair": ("h", 1.1, "small", True, False, 0.0, ""),
    "57_floor_urn": ("h", 1.3, "small", True, False, 0.0, ""),
    "58_service_door": ("h", 2.4, "", False, True, 0.0, ""),
    "59_sconce": ("h", 0.6, "", False, True, 1.6, ""),
    "60_centerpiece": ("h", 0.8, "small", True, False, 0.0, ""),
}
# The hydroponic column's glass (its model has none, assets/props/tier4/notes.md):
# a clear cylinder between its caps, this share of its width and height.
GLASS = {"36_hydro_column": (0.44, 0.08, 0.92)}


def bounds(path):
    raw = open(path, "rb").read()
    length = struct.unpack("<I", raw[12:16])[0]
    js = json.loads(raw[20:20 + length])
    lo, hi = np.full(3, np.inf), np.full(3, -np.inf)
    for mesh in js["meshes"]:
        for primitive in mesh["primitives"]:
            accessor = js["accessors"][primitive["attributes"]["POSITION"]]
            lo = np.minimum(lo, accessor["min"])
            hi = np.maximum(hi, accessor["max"])
    return hi - lo


def node_name(game):
    return "".join(part.capitalize() for part in game.split("_"))


def kit(folder, row):
    measure, metres, brk, floor, wall, up, doc = row
    name = folder.split("_", 1)[1]
    game = name if name.startswith("palace_") else "palace_" + name
    box = bounds(os.path.join(SRC, folder, "model.glb"))
    k = metres / (box[0] if measure == "w" else box[1])
    size = box * k
    block = (size[0], size[2]) if floor else (0.0, 0.0)
    z = size[2] * 0.5 if wall else 0.0
    lines = [
        "[gd_scene load_steps=%d format=3]" % (5 if folder in GLASS else 3),
        "",
        '[ext_resource type="Script" path="res://rooms/kits/kit.gd" id="1_kit"]',
        '[ext_resource type="Script" path="res://rooms/kits/kit_item.gd" id="2_item"]',
        "",
    ]
    if folder in GLASS:
        share, low, high = GLASS[folder]
        lines += [
            '[sub_resource type="StandardMaterial3D" id="glass_mat"]',
            "transparency = 1",
            "cull_mode = 2",
            "albedo_color = Color(0.82, 0.86, 0.86, 0.22)",
            "roughness = 0.08",
            "metallic_specular = 0.8",
            "",
            '[sub_resource type="CylinderMesh" id="glass_mesh"]',
            'material = SubResource("glass_mat")',
            "top_radius = %.3f" % (size[0] * share),
            "bottom_radius = %.3f" % (size[0] * share),
            "height = %.3f" % (size[1] * (high - low)),
            "radial_segments = 24",
            "rings = 1",
            "cap_top = false",
            "cap_bottom = false",
            "",
        ]
    lines += [
        '[node name="%s" type="Node3D"]' % node_name(game),
        'script = ExtResource("1_kit")',
        "block = Vector2(%.2f, %.2f)" % block,
        'break_class = &"%s"' % (brk or "bearing"),
    ]
    if wall:
        lines.append("at_wall = true")
    lines += [
        "",
        '[node name="Thing" type="Node3D" parent="."]',
        'script = ExtResource("2_item")',
        "position = Vector3(0, %.2f, %.2f)" % (up, z),
        'prop = "%s"' % game,
        "size = Vector3(%.2f, %.2f, %.2f)" % tuple(size),
    ]
    if brk in ("small", "cover"):
        lines.append('break_class = &"%s"' % brk)
    if folder in GLASS:
        share, low, high = GLASS[folder]
        lines += [
            "",
            '[node name="Glass" type="MeshInstance3D" parent="."]',
            "position = Vector3(0, %.3f, %.3f)" % (up + size[1] * (low + high) * 0.5, z),
            'mesh = SubResource("glass_mesh")',
            "cast_shadow = 0",
        ]
    path = os.path.join(KITS, game + ".tscn")
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    print("%-26s %5.2f x %5.2f x %5.2f  (§3 %s)%s" % (game, size[0], size[2], size[1], doc or "-", "  block" if floor else ""))
    return game


def main():
    games = [kit(folder, row) for folder, row in TABLE.items()]
    print(", ".join('"%s": NONE' % g for g in games))


main()
