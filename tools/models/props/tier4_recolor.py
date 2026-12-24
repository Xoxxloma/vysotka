"""Tier 4 «Дворец» props (task 105.2, docs/levels/tier4.md §1.0 «Цвет и свет», §3):
the game's copies of assets/props/tier4/<No_name>/model.glb, recoloured by the
tier's rules, written to game/art/props/palace_<name>/model.glb (assets/ untouched).

Every pixel of the copy's base colour picture, in HSV (v the brightest channel):
- the red band (hue under 0.045 or over 0.94, saturation over 0.25) is no wood's or
  cloth's colour here (red is the enemies' and danger's alone):
  - a velvet prop's (VELVET) goes burgundy in the tier's second window - wine-brown, as
    in the author's sketch: hue BURGUNDY_H, saturation BURGUNDY_S, value up to 0.18 (PropLight lifts it x1.8: drawn
    up to about 0.32 - lighter it read pink on the frames); its
    shadows (value under 0.08) brown (hue 0.06, saturation up to 0.25). The first window
    (hue 0.94-0.955, saturation 0.40-0.55) does not survive a JPEG: dark pixels' hue
    wanders over 0.958 and into the red; under saturation 0.3 no hue reads as one;
  - a bright one (a lamp, a button: value over 0.6, saturation over 0.6) the machines'
    dull amber (hue AMBER_H, value x0.8);
  - the fireworks crate's tubes (04, saturation over 0.55) grey cardboard;
  - the rest dark wood (hue WOOD_H, saturation up to WOOD_S);
- the gilt (hue 0.095-0.17, saturation over 0.3) muted to old gold: hue 0.10-0.13,
  saturation up to GILT_S, value up to GILT_V - far under the three's ochre (hue
  0.10-0.145, saturation and value from 0.6, test_qa_colors' signal_of), which this
  tier never touches; the portrait's frame (05) a little darker still;
- teal (hue 0.40-0.58, saturation over 0.25) and the screens' blue (hue 0.58-0.72,
  value over 0.6, saturation over 0.15) a cold neutral white (saturation 0.03): the
  tier's screens and lights are cold white without blue;
- violet (hue 0.66-0.92, saturation over 0.3) grey (saturation 0.1): there is no violet;
- the flight case (23), its light grey a dark wood (the asset's notes);
- the lifts' brass (LIFTS: tier 4's own and tier 3's, game/art/props/office_lift_*) is
  muted further, drawn up to about 0.5: it never argues with the elites' and the
  three's gold; its wood an even dark brown (near the red band the greying left it
  blotched), its stone, glass and mirrors darker, or PropLight draws them white; the
  Palace's portal stands in the shade of its wall: its dark stone lighter (LIFT_DARK), the panels behind the rays as dark;
- the service door (SERVICE) takes the lifts' brass and wood; its leaf is a middle grey, seen
  on the dark wall from the game's camera, the casing round it dark.
The encoded picture is read again; any pixel a test still reads as a signal (red, teal,
violet by test_qa_colors and test_palette, the three's gold) is greyed and it is
encoded anew, till none is left beyond specks.
    python tier4_recolor.py [--check] [names...]   (no names: every prop)
--check: only measure the copies already made.
"""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
SRC = os.path.join(ROOT, "assets", "props", "tier4")
DST = os.path.join(ROOT, "game", "art", "props")
PREFIX = "palace_"
# The lifts of tiers 3 and 4: the source's folder under assets/props -> the game's copy.
LIFTS = {
    "tier3/lift_cabin_office": "office_lift_cabin", "tier3/lift_portal_office": "office_lift_portal",
    "tier4/61_lift_cabin": "palace_lift_cabin", "tier4/62_lift_portal": "palace_lift_portal",
}
# A lift's brass: any warm light metal of its picture (hue, saturation and value from), to this.
BRASS_HUE = (0.04, 0.17)
BRASS_SEEN = (0.18, 0.34)
BRASS_H = 0.105
BRASS_S = (0.3, 0.4)
BRASS_V = (0.42, 0.3)
LIFT_WOOD_S = (0.25, 0.42)
# How much of it stays: a cabin rides in its own light, the doors stand on a dark wall with none.
LIFT_PALE = {"cabin": 0.58, "portal": 0.95}
LIFT_BRASS = {"tier3/lift_portal_office": 1.35, "tier4/62_lift_portal": 1.8}
# So many times lighter the dark stone and the wood round the doors of a portal that stands in the shade.
LIFT_DARK = {"tier4/62_lift_portal": (2.2, 1.35)}
# A door's leaves are the faces in this box of the model (|x|, y up to): in the picture they and
# what is round them have one colour.
SERVICE = "58_service_door"
LEAF_BOX = {SERVICE: (0.18, 0.365), "tier4/62_lift_portal": (0.185, 0.225)}
SERVICE_LEAF_V = 1.45
SERVICE_CASING_V = 0.4
VELVET = {"07_banquette", "13_box_parapet", "27_seat_row", "50_sofa"}
BURGUNDY_H = 0.975
BURGUNDY_S = (0.2, 0.26)
WOOD_H = 0.065
WOOD_S = 0.45
AMBER_H = 0.075
GILT_S = 0.42
# A gilt this saturated after the encoding is pulled back under GILT_S again (the
# test reads up to 0.53 - the JPEG and the GPU's compression wobble in between).
GILT_CHECK = 0.46
GILT_SEEN = 0.15
GILT_V = 0.55
# The props' colours as drawn (PropLight.LIFT) - only value moves with it.
LIFT = 1.8
SPECKS = 0.0005
QUALITY = 92
# The copy's picture this many pixels a side (a prop is 60-100 px a metre from the
# game's camera), always a JPEG.
SIDE = 1024
MIME = "image/jpeg"
# A velvet's burgundy sits just under the tests' saturation (0.3): a JPEG's noise
# would carry it over - its picture lossless.
MIME_VELVET = "image/png"


def to_hsv(rgb):
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    span = mx - mn
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    safe = np.where(span > 1e-6, span, 1.0)
    h = np.where(mx == r, ((g - b) / safe) % 6.0, np.where(mx == g, (b - r) / safe + 2.0, (r - g) / safe + 4.0)) / 6.0
    h = np.where(span > 1e-6, h, 0.0)
    s = np.where(mx > 1e-6, span / np.where(mx > 1e-6, mx, 1.0), 0.0)
    return h, s, mx


def to_rgb(h, s, v):
    h6 = (h % 1.0) * 6.0
    i = np.floor(h6).astype(np.int32) % 6
    f = h6 - np.floor(h6)
    p = v * (1 - s)
    q = v * (1 - s * f)
    t = v * (1 - s * (1 - f))
    r = np.choose(i, [v, q, p, p, t, v])
    g = np.choose(i, [t, v, v, q, p, p])
    b = np.choose(i, [p, p, t, v, v, q])
    return np.stack([r, g, b], -1)


def signals(rgb):
    """The pixels the tests read as a signal (test_qa_colors' signal_of on the lifted
    colour; test_palette's red, teal, violet)."""
    h, s, v = to_hsv(rgb)
    lv = v * LIFT
    on = (s >= 0.35) & (lv >= 0.12)
    red = on & ((h < 0.04) | (h > 0.96))
    teal = on & (h >= 0.42) & (h <= 0.56)
    violet = on & (h >= 0.68) & (h <= 0.9)
    gold = (h >= 0.1) & (h <= 0.145) & (s >= 0.6) & (lv >= 0.6)
    seen = lv >= 0.12
    p_red = seen & (s > 0.3) & ((h < 15.0 / 360.0) | (h > 345.0 / 360.0))
    p_teal = seen & (s > 0.3) & (h > 160.0 / 360.0) & (h < 200.0 / 360.0)
    p_violet = seen & (s > 0.3) & (h > 250.0 / 360.0) & (h < 310.0 / 360.0)
    return {"red": red | p_red, "teal": teal | p_teal, "violet": violet | p_violet, "gold": gold}


def leaf_of(js, chunks, side, box):
    """The pixels of a door's leaves in its picture of `side` pixels: the faces in `box` (LEAF_BOX)."""
    part = js["meshes"][0]["primitives"][0]
    at, uv = read(js, chunks, part["attributes"]["POSITION"]), read(js, chunks, part["attributes"]["TEXCOORD_0"])
    inside = (np.abs(at[:, 0]) < box[0]) & (at[:, 1] < box[1])
    image = Image.new("L", (side, side))
    pen = ImageDraw.Draw(image)
    for face in read(js, chunks, part["indices"]).reshape(-1, 3):
        if inside[face].all():
            pen.polygon([tuple(p) for p in (uv[face] * side).tolist()], fill=1, outline=1)
    return grown(np.asarray(image, dtype=bool))


def recolour(rgb, name, leaf=None):
    h, s, v = to_hsv(rgb)
    h2, s2, v2 = h.copy(), s.copy(), v.copy()
    if name == "23_flight_case":
        grey = s < 0.18
        h2 = np.where(grey, WOOD_H, h2)
        s2 = np.where(grey, 0.42, s2)
        v2 = np.where(grey, 0.07 + 0.28 * v, v2)
        h, s, v = h2.copy(), s2.copy(), v2.copy()
    if name in LIFTS or name == SERVICE:
        brass = (h >= BRASS_HUE[0]) & (h <= BRASS_HUE[1]) & (s > BRASS_SEEN[0]) & (v > BRASS_SEEN[1])
        h2 = np.where(brass, BRASS_H, h2)
        s2 = np.where(brass, np.clip(s, *BRASS_S), s2)
        v2 = np.where(brass, np.minimum(v * BRASS_V[0], BRASS_V[1]) * LIFT_BRASS.get(name, 1.0), v2)
        wood = ~brass & ((h < 0.1) | (h > 0.94)) & (s > 0.3)
        h2 = np.where(wood, WOOD_H + 0.01, h2)
        s2 = np.where(wood, np.clip(s * 0.6, *LIFT_WOOD_S), s2)
        if name == SERVICE:
            grey = ~brass & ~wood & (v > 0.2)
            v2 = np.where(grey, v * np.where(leaf, SERVICE_LEAF_V, SERVICE_CASING_V), v2)
        else:
            v2 = np.where(~brass & ~wood & (v > 0.25), v * LIFT_PALE["cabin" if "cabin" in name else "portal"], v2)
            if name in LIFT_DARK:
                stone, timber = LIFT_DARK[name]
                v2 = np.where(~brass & ~leaf & (v <= 0.25), v * np.where(wood, timber, stone), v2)
        h, s, v = h2.copy(), s2.copy(), v2.copy()
    red = ((h < 0.045) | (h > 0.94)) & (s > 0.25)
    if name in VELVET:
        shadow = red & (v < 0.08)
        cloth = red & ~shadow
        h2 = np.where(cloth, BURGUNDY_H, np.where(shadow, 0.06, h2))
        s2 = np.where(cloth, np.clip(s * 0.45, BURGUNDY_S[0], BURGUNDY_S[1]), np.where(shadow, np.minimum(s, 0.25), s2))
        v2 = np.where(cloth, np.minimum(v * 0.6, 0.18), v2)
    else:
        lit = red & (v > 0.6) & (s > 0.6)
        tube = red & (s > 0.55) & ~lit if name == "04_fireworks_crate" else np.zeros_like(red)
        wood = red & ~lit & ~tube
        h2 = np.where(lit, AMBER_H, np.where(wood, WOOD_H, h2))
        s2 = np.where(tube, 0.06, np.where(wood, np.minimum(s, WOOD_S), s2))
        v2 = np.where(lit, v * 0.8, np.where(tube, v * 0.75, v2))
    gilt = (h >= 0.095) & (h <= 0.17) & (s > 0.3)
    darker = 0.85 if name == "05_portrait_screen" else 1.0
    h2 = np.where(gilt, 0.10 + (h - 0.095) / 0.075 * 0.03, h2)
    s2 = np.where(gilt, np.minimum(s, GILT_S), s2)
    v2 = np.where(gilt, np.minimum(v * darker, GILT_V), v2)
    cold = (((h >= 0.40) & (h <= 0.58) & (s > 0.25)) | ((h > 0.58) & (h <= 0.72) & (v > 0.6) & (s > 0.15)))
    s2 = np.where(cold, 0.03, s2)
    violet = (h >= 0.66) & (h <= 0.92) & (s > 0.3) & ~cold
    s2 = np.where(violet, 0.1, s2)
    return to_rgb(h2, s2, v2)


def hits(rgb):
    out = np.zeros(rgb.shape[:2], dtype=bool)
    for found in signals(rgb).values():
        out |= found
    return out


def grown(mask, by=2):
    """`mask` grown `by` pixels each way (a JPEG's 8x8 blocks carry a fix's colour round)."""
    out = mask.copy()
    for dy in range(-by, by + 1):
        for dx in range(-by, by + 1):
            out |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return out


def encode(rgb, mime):
    image = Image.fromarray((np.clip(rgb, 0, 1) * 255.0).round().astype(np.uint8), "RGB")
    buffer = io.BytesIO()
    if mime == "image/png":
        image.save(buffer, format="PNG")
    else:
        image.save(buffer, format="JPEG", quality=QUALITY, subsampling=0)
    return buffer.getvalue()


def decode(data, side=0):
    image = Image.open(io.BytesIO(data)).convert("RGB")
    if side and max(image.size) > side:
        image = image.resize((side, side), Image.LANCZOS)
    return np.asarray(image, dtype=np.float32) / 255.0


def shares(rgb):
    return {k: float(m.mean()) for k, m in signals(rgb).items()}


def gilt_over(rgb):
    """Gilt too saturated - of the pixels light enough to read as gilt (value from
    GILT_SEEN; a near-black's saturation is the JPEG's noise, no colour)."""
    h, s, v = to_hsv(rgb)
    return (h >= 0.095) & (h <= 0.16) & (s > GILT_CHECK) & (v >= GILT_SEEN)


def settled(data, mime, name, leaf=None):
    """Recoloured, then encoded till the encoded picture holds no signal beyond specks
    and no gilt over GILT_CHECK: each round the pixels still read as one (and a ring
    round them) are greyed in the working picture - never in the decoded one, so the
    JPEG's loss is not stacked."""
    rgb = recolour(decode(data, SIDE), name, leaf)
    out = encode(rgb, mime)
    for _ in range(16):
        again = decode(out)
        found = hits(again)
        over = gilt_over(again)
        if found.mean() < SPECKS * 0.2 and over.mean() < SPECKS * 0.2:
            break
        h, s, v = to_hsv(rgb)
        s = np.where(grown(found), np.minimum(s, 0.12), s)
        s = np.where(grown(over, 1), np.minimum(s, GILT_S - 0.04), s)
        rgb = to_rgb(h, s, v)
        out = encode(rgb, mime)
    return out


def read_glb(path):
    raw = open(path, "rb").read()
    length = struct.unpack("<I", raw[12:16])[0]
    js = json.loads(raw[20:20 + length])
    at = 20 + length
    bin_length = struct.unpack("<I", raw[at:at + 4])[0]
    blob = raw[at + 8:at + 8 + bin_length]
    chunks = [blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in js["bufferViews"]]
    return js, chunks


def write_glb(path, js, chunks):
    packed = bytearray()
    for view, chunk in zip(js["bufferViews"], chunks):
        while len(packed) % 4:
            packed.append(0)
        view["byteOffset"] = len(packed)
        view["byteLength"] = len(chunk)
        packed.extend(chunk)
    while len(packed) % 4:
        packed.append(0)
    js["buffers"][0]["byteLength"] = len(packed)
    text = json.dumps(js, separators=(",", ":")).encode("utf-8")
    while len(text) % 4:
        text += b" "
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(packed))
    out += struct.pack("<II", len(text), 0x4E4F534A) + text
    out += struct.pack("<II", len(packed), 0x004E4942) + bytes(packed)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "wb").write(out)


def read(js, chunks, index):
    """An accessor's rows."""
    kinds = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    info = js["accessors"][index]
    got = np.frombuffer(chunks[info["bufferView"]], kinds[info["componentType"]], info["count"] * wide[info["type"]], info.get("byteOffset", 0))
    return got.reshape(info["count"], -1)


def flat(js, chunks):
    """The one mesh's faces each with its own normal: Meshy's shared ones lie across a panel's
    edge and drew black wedges on the lifts' floors and walls."""
    part = js["meshes"][0]["primitives"][0]
    order = read(js, chunks, part["indices"]).ravel()
    at = read(js, chunks, part["attributes"]["POSITION"])[order]
    uv = read(js, chunks, part["attributes"]["TEXCOORD_0"])[order]
    face = np.cross(at[1::3] - at[0::3], at[2::3] - at[0::3])
    face = face / np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-9)
    images = [chunks[info["bufferView"]] for info in js.get("images", [])]
    js["bufferViews"], js["accessors"] = [], []
    chunks.clear()
    part.pop("indices")
    part["attributes"] = {}
    for key, kind, rows in (("POSITION", "VEC3", at), ("NORMAL", "VEC3", np.repeat(face, 3, 0)), ("TEXCOORD_0", "VEC2", uv)):
        part["attributes"][key] = len(js["accessors"])
        info = {"bufferView": len(chunks), "componentType": 5126, "count": len(rows), "type": kind}
        if key == "POSITION":
            info["min"], info["max"] = rows.min(0).tolist(), rows.max(0).tolist()
        js["accessors"].append(info)
        js["bufferViews"].append({"buffer": 0, "target": 34962})
        chunks.append(rows.astype(np.float32).tobytes())
    for info, data in zip(js.get("images", []), images):
        info["bufferView"] = len(chunks)
        js["bufferViews"].append({"buffer": 0})
        chunks.append(data)


def game_name(folder):
    if folder in LIFTS:
        return LIFTS[folder]
    name = folder.split("_", 1)[1]
    return name if name.startswith(PREFIX) else PREFIX + name


def copy(folder, check):
    target = os.path.join(DST, game_name(folder), "model.glb")
    js, chunks = read_glb(target if check else os.path.join(SRC, "..", folder, "model.glb") if folder in LIFTS else os.path.join(SRC, folder, "model.glb"))
    for info in js.get("images", []):
        view = info["bufferView"]
        mime = info.get("mimeType", "image/jpeg")
        before = shares(decode(chunks[view]))
        if not check:
            mime = MIME_VELVET if folder in VELVET else MIME
            chunks[view] = settled(chunks[view], mime, folder, leaf_of(js, chunks, SIDE, LEAF_BOX[folder]) if folder in LEAF_BOX else None)
            info["mimeType"] = mime
        after = shares(decode(chunks[view]))
        print("%-24s %s" % (folder, "  ".join("%s %.3f%%->%.3f%%" % (k, before[k] * 100, after[k] * 100) for k in after)))
    if not check:
        if folder in LIFTS:
            flat(js, chunks)
        write_glb(target, js, chunks)


def main():
    args = sys.argv[1:]
    check = "--check" in args
    names = [a for a in args if a != "--check"]
    folders = sorted(f for f in os.listdir(SRC) if f[:2].isdigit() and "tier4/" + f not in LIFTS and os.path.isfile(os.path.join(SRC, f, "model.glb")))
    folders += sorted(LIFTS)
    for folder in folders:
        if names and folder not in names and game_name(folder) not in names:
            continue
        copy(folder, check)


main()
