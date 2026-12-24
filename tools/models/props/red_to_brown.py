"""A prop of the world wears no red (art bible §2, rules §10.8: red is the enemies' and danger's alone; task 112,
Q-53 - the honour board and the red corner's stand). Meshy paints a wood's dark grain and a frame's shadow in a
hue under 0.04: QA's colours (test_qa_colors.signal_of: hue under 0.04 or over 0.96, saturation from 0.35, value
from 0.12 - on the picture x its albedo colour, PropLight's LIFT 1.8, which keeps hue and saturation and lifts the
value) read them as red. Every such pixel (QA's window widened by MARGIN, its value floor taken back by LIFT) is
turned to the wood's brown (hue BROWN), its saturation and value kept - to the eye the same dark wood. The picture
is encoded and read again; a pixel the encoding still carries into the window is greyed (saturation GREY_S) and it
is encoded anew. Only the pictures Godot took out of model.glb beside it (model_0.jpg, ...): what the game draws.
The glb's own picture stays - Godot keeps the copy, and some copies are painted beyond it (the honour board's
portraits, task 59).
    python red_to_brown.py [--check] <prop folder> ...
--check: only measure (the share of each picture's pixels in QA's red window).
"""
import io
import os
import sys

import numpy as np
from PIL import Image

# QA's window (test_qa_colors.signal_of) and the specks it lets through (SPECKS_SHARE).
RED_LOW, RED_HIGH, QA_S, QA_V = 0.04, 0.96, 0.35, 0.12
QA_SHARE = 0.0005
# PropLight.LIFT: QA reads the picture x the lifted albedo colour.
LIFT = 1.8
MARGIN = 0.015
BROWN = 0.065
GREY_S = 0.2
QUALITY = 95
IMAGE_EXT = (".jpg", ".jpeg", ".png")


def _hsv(rgb):
    top = rgb.max(axis=-1)
    low = rgb.min(axis=-1)
    span = top - low
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    safe = np.where(span > 1e-6, span, 1.0)
    h = np.where(top == r, ((g - b) / safe) % 6.0, np.where(top == g, (b - r) / safe + 2.0, (r - g) / safe + 4.0)) / 6.0
    h = np.where(span > 1e-6, h, 0.0)
    s = np.where(top > 1e-6, span / np.where(top > 1e-6, top, 1.0), 0.0)
    return h, s, top


def _from_hsv(h, s, v):
    i = np.floor(h * 6.0) % 6
    f = h * 6.0 - np.floor(h * 6.0)
    p = v * (1.0 - s)
    q = v * (1.0 - f * s)
    t = v * (1.0 - (1.0 - f) * s)
    r = np.select([i == 0, i == 1, i == 2, i == 3, i == 4, i == 5], [v, q, p, p, t, v])
    g = np.select([i == 0, i == 1, i == 2, i == 3, i == 4, i == 5], [t, v, v, q, p, p])
    b = np.select([i == 0, i == 1, i == 2, i == 3, i == 4, i == 5], [p, p, t, v, v, q])
    return np.stack([r, g, b], axis=-1)


def _red(rgb, margin=0.0):
    h, s, v = _hsv(rgb)
    return ((h < RED_LOW + margin) | (h > RED_HIGH - margin)) & (s >= QA_S - margin * 5.0) & (v * LIFT >= QA_V - margin)


def _rgb(image):
    return np.asarray(image.convert("RGB"), dtype=np.float64) / 255.0


def qa_share(image):
    return float(_red(_rgb(image)).mean())


def recolour(image, grey=False):
    """`image` with its red pixels turned brown (`grey`: greyed); the share of pixels turned."""
    rgb = _rgb(image)
    hit = _red(rgb, MARGIN)
    if not hit.any():
        return image, 0.0
    h, s, v = _hsv(rgb)
    if grey:
        s = np.where(hit, np.minimum(s, GREY_S), s)
    h = np.where(hit, BROWN, h)
    out = np.where(hit[..., None], _from_hsv(h, s, v), rgb)
    return Image.fromarray((out * 255.0).round().clip(0, 255).astype(np.uint8), "RGB"), float(hit.mean())


def encode(image, mime):
    buffer = io.BytesIO()
    if mime == "image/png":
        image.save(buffer, format="PNG")
    else:
        image.save(buffer, format="JPEG", quality=QUALITY, subsampling=0)
    return buffer.getvalue()


def settled(image, mime):
    """Recoloured and encoded till the encoding leaves no red in QA's window beyond a fifth of its specks."""
    out, turned = recolour(image)
    data = encode(out, mime)
    for _ in range(4):
        again = Image.open(io.BytesIO(data))
        if qa_share(again) < QA_SHARE * 0.2:
            break
        out, more = recolour(again, grey=True)
        turned += more
        data = encode(out, mime)
    return data, turned


def picture(path, check):
    before = qa_share(Image.open(path))
    if check or before < QA_SHARE * 0.2:
        print("  %s: QA's red %.3f %%" % (os.path.basename(path), before * 100))
        return
    data, turned = settled(Image.open(path), "image/png" if path.lower().endswith(".png") else "image/jpeg")
    open(path, "wb").write(data)
    after = qa_share(Image.open(path))
    print("  %s: turned %.3f %%; QA's red %.3f %% -> %.3f %%" % (os.path.basename(path), turned * 100, before * 100, after * 100))


def main():
    args = sys.argv[1:]
    check = "--check" in args
    for folder in [a for a in args if a != "--check"]:
        print(folder)
        for name in sorted(os.listdir(folder)):
            path = os.path.join(folder, name)
            if name.lower().endswith(IMAGE_EXT):
                picture(path, check)


if __name__ == "__main__":
    main()
