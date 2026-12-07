"""Tier 2 props (task 28, the lead after QA's colours on the press): Meshy paints
its yellow-black stripes and yellow parts in the allies' ochre (hue 0.10-0.145,
art bible: ochre is the allies' alone). Every saturated pixel of a prop's
textures in that window (hue FROM..TO, saturation and value >= FLOOR) is turned
to pure yellow (hue YELLOW), its saturation and value kept - as the inspector's
stamp was: paint, stripes, bodies. What glows (the lead: «отсвет раскалённого
металла — янтарный, не красный») - the bright ones (value >= GLOW_V) of a prop
that glows (GLOW_PROPS: the ladle's melt, the cupola's tapping spout) - to the
tech's amber (hue AMBER) instead; brightness alone tells no glow from paint (the
gates' and the conveyor's stripes are as bright). Both the textures inside model.glb (its BIN packed anew, no stale
bytes) and those Godot took out of it beside it (model_0.jpg, model_Image_0.jpg,
...: what the game draws). Checked again after the JPEG's encoding.
    python ochre_to_yellow.py [--check] <prop folder or model.glb> ...
--check: only measure (the share of each texture's pixels in QA's window:
hue 0.10-0.145, s and v >= 0.6).
"""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

FROM, TO, FLOOR = 0.10, 0.145, 0.5
YELLOW = 0.165
AMBER = 0.085
GLOW_V = 0.9
GLOW_PROPS = {"ladle_hoist", "cupola"}
# QA's window (test_qa_colors: «gold picture signal» over 0.05 % of pixels).
QA_FLOOR = 0.6
QA_SHARE = 0.0005
QUALITY = 95
IMAGE_EXT = (".jpg", ".jpeg", ".png")


def _hsv(image):
    return np.asarray(image.convert("RGB").convert("HSV"), dtype=np.float32) / 255.0


def qa_share(image):
    hsv = _hsv(image)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    hit = (h >= FROM) & (h <= TO) & (s >= QA_FLOOR) & (v >= QA_FLOOR)
    return float(hit.mean())


def recolour(image, glow=False):
    """`image` with its ochre turned yellow (a glowing prop's bright ones amber);
    the share of pixels turned."""
    hsv = _hsv(image)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    hit = (h >= FROM) & (h <= TO) & (s >= FLOOR) & (v >= FLOOR)
    if not hit.any():
        return image, 0.0
    to = np.where(glow & (v >= GLOW_V), AMBER, YELLOW) if glow else YELLOW
    hsv[..., 0] = np.where(hit, to, h)
    out = Image.fromarray((hsv * 255.0).round().clip(0, 255).astype(np.uint8), "HSV").convert("RGB")
    return out, float(hit.mean())


def encode(image, mime):
    buffer = io.BytesIO()
    if mime == "image/png":
        image.save(buffer, format="PNG")
    else:
        # No chroma subsampling: yellow and amber side by side blur into ochre.
        image.save(buffer, format="JPEG", quality=QUALITY, subsampling=0)
    return buffer.getvalue()


def settled(image, mime, glow=False):
    """Recoloured and encoded till the encoding leaves no ochre in QA's window."""
    out, turned = recolour(image, glow)
    data = encode(out, mime)
    for _ in range(3):
        again = Image.open(io.BytesIO(data))
        if qa_share(again) < QA_SHARE * 0.2:
            break
        out, more = recolour(again, glow)
        turned += more
        data = encode(out, mime)
    return data, turned


def glb(path, check, glow=False):
    raw = open(path, "rb").read()
    length = struct.unpack("<I", raw[12:16])[0]
    js = json.loads(raw[20:20 + length])
    at = 20 + length
    bin_length = struct.unpack("<I", raw[at:at + 4])[0]
    blob = raw[at + 8:at + 8 + bin_length]
    views = js["bufferViews"]
    chunks = [blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in views]
    changed = False
    for index, info in enumerate(js.get("images", [])):
        if "bufferView" not in info:
            continue
        view = info["bufferView"]
        image = Image.open(io.BytesIO(chunks[view]))
        before = qa_share(image)
        if check:
            print("  %s image %d: QA's ochre %.3f %%" % (os.path.basename(path), index, before * 100))
            continue
        data, turned = settled(image, info.get("mimeType", "image/jpeg"), glow)
        if turned > 0.0:
            chunks[view] = data
            changed = True
        after = qa_share(Image.open(io.BytesIO(chunks[view])))
        print("  %s image %d: turned %.3f %% of pixels; QA's ochre %.3f %% -> %.3f %%" % (os.path.basename(path), index, turned * 100, before * 100, after * 100))
    if not changed:
        return
    packed = bytearray()
    for view, chunk in zip(views, chunks):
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
    open(path, "wb").write(out)


def picture(path, check, glow=False):
    image = Image.open(path)
    before = qa_share(image)
    if check:
        print("  %s: QA's ochre %.3f %%" % (os.path.basename(path), before * 100))
        return
    data, turned = settled(image, "image/png" if path.lower().endswith(".png") else "image/jpeg", glow)
    if turned > 0.0:
        open(path, "wb").write(data)
    after = qa_share(Image.open(path))
    print("  %s: turned %.3f %%; QA's ochre %.3f %% -> %.3f %%" % (os.path.basename(path), turned * 100, before * 100, after * 100))


def main():
    args = sys.argv[1:]
    check = "--check" in args
    for target in [a for a in args if a != "--check"]:
        folder = target if os.path.isdir(target) else os.path.dirname(target)
        glow = os.path.basename(os.path.normpath(folder)) in GLOW_PROPS
        print(folder, "(glows: its bright ones amber)" if glow else "")
        for name in sorted(os.listdir(folder)):
            path = os.path.join(folder, name)
            if name.endswith(".glb"):
                glb(path, check, glow)
            elif name.lower().endswith(IMAGE_EXT):
                picture(path, check, glow)


main()
