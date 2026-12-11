"""Task 47.8 (the author: «отлично, оставляем; добавить бы ей немного динамики
типа мерцающих плакатов»; design.md «Запуск, меню, пауза» p. 2): the main menu's
key art made ready for its life in Godot (ui/menu_backdrop.gd).

1. The author's art (assets/ui/main_menu/keyart_skyline_noeye_1.png, 1376x768)
   brought to SIZE: up to the height by Lanczos, the sides cut evenly (no stretch).
2. The signal colours out (art bible §2: teal the hero's alone, red the enemies',
   violet the glitch's, gold the three's): the clouds' and the puddle's teal into
   the world's grey-blue (hue to GREY_BLUE, saturation down to SAT_COLD), the few
   reddish embers to the holograms' amber, the globe's yellow highlights under the
   gold band, the violet greyed. Each band kept MARGIN away from the colours test's.
3. The masks the shader reads (keyart_masks.png): R how much of a pixel is neon
   light (the holograms, the windows, the lamps: amber, lit); G the hologram it
   belongs to (1..N, each its own flicker); B a light that goes out and on (a
   window or a lamp above the river: 1..255, its own rhythm).
4. The searchlights' beams (keyart_beams.png): R a beam's own light (the art less
   its sky, a median of BEAM_BG px, inside its cone), G the beam (1..3) - the
   shader turns each about its foot.

  .venv/Scripts/python.exe tools/art/menu_keyart.py [--out <dir>]
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets", "ui", "main_menu", "keyart_skyline_noeye_1.png")
OUT = os.path.join(ROOT, "game", "art", "ui", "main_menu")
SIZE = (1920, 1080)
GREY_BLUE = 0.6
SAT_COLD = 0.26
AMBER_HUE = 0.07
GOLD_TOP = 0.092
MARGIN = 0.05
# The amber of the neon: hue, its least saturation and value; a hologram is a
# light of HOLOGRAM px at least, a window or a lamp less; a light under RIVER_Y
# is the river's reflection (it stays lit).
NEON_HUE = (0.035, 0.14)
NEON_SAT = 0.35
NEON_VALUE = 0.28
HOLOGRAM = 500
RIVER_Y = 900
GROW = 6
REFLECT = 45
# The beams: foot (px), the far end it points to, the cone's half-width at the
# far end (px) and its length past the far end.
BEAMS = [
    ((398, 720), (330, 600), 26, 60),
    ((918, 642), (1090, 448), 30, 120),
    ((1745, 606), (1895, 376), 30, 80),
]
BEAM_BG = 31
BEAM_GAIN = 3.0


def hsv(rgb):
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6.0
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    return h, s, mx


def rgb_of(h, s, v):
    i = np.floor(h * 6.0) % 6
    f = h * 6.0 - np.floor(h * 6.0)
    p = v * (1 - s)
    q = v * (1 - f * s)
    t = v * (1 - (1 - f) * s)
    out = np.zeros(h.shape + (3,), dtype=np.float32)
    for k, (a, b, c) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        m = i == k
        out[m] = np.stack([a[m], b[m], c[m]], -1)
    return out


def bands(rgb):
    """Pixels in each signal band as the colours test reads them."""
    h, s, v = hsv(rgb)
    lit = (s >= 0.35) & (v >= 0.12)
    return {
        "red": int((lit & ((h < 0.04) | (h > 0.96))).sum()),
        "teal": int((lit & (h >= 0.42) & (h <= 0.56)).sum()),
        "violet": int((lit & (h >= 0.68) & (h <= 0.9)).sum()),
        "gold": int(((h >= 0.1) & (h <= 0.145) & (s >= 0.6) & (v >= 0.6)).sum()),
    }


def sized():
    image = Image.open(SRC).convert("RGB")
    width = round(image.width * SIZE[1] / image.height)
    image = image.resize((width, SIZE[1]), Image.LANCZOS)
    left = (width - SIZE[0]) // 2
    return image.crop((left, 0, left + SIZE[0], SIZE[1]))


def recoloured(rgb):
    h, s, v = hsv(rgb)
    # Teal (and its edges) to the grey-blue: the nearer the teal, the more.
    near = np.clip(1.0 - np.abs(h - 0.49) / (0.07 + MARGIN * 2), 0.0, 1.0) * (s > 0.18)
    h = h + (GREY_BLUE - h) * near
    s = np.where(near > 0, np.minimum(s, s + (SAT_COLD - s) * near), s)
    # Red to amber.
    red = ((h < 0.04 + MARGIN) | (h > 0.96 - MARGIN)) & (s > 0.3 - MARGIN)
    h = np.where(red, AMBER_HUE, h)
    # The gold's band: under it.
    gold = (h > GOLD_TOP) & (h < 0.145 + MARGIN) & (s > 0.6 - MARGIN) & (v > 0.6 - MARGIN)
    h = np.where(gold, GOLD_TOP, h)
    # Violet greyed.
    violet = (h > 0.68 - MARGIN) & (h < 0.9 + MARGIN)
    s = np.where(violet, np.minimum(s, 0.3 - MARGIN), s)
    return rgb_of(h, s, v)


def neon_masks(rgb):
    h, s, v = hsv(rgb)
    amber = (h > NEON_HUE[0]) & (h < NEON_HUE[1]) & (s > NEON_SAT) & (v > NEON_VALUE)
    light = np.clip((v - NEON_VALUE) / 0.45, 0.0, 1.0) * np.clip((s - NEON_SAT) / 0.3, 0.0, 1.0) * amber
    light = ndimage.gaussian_filter(light.astype(np.float32), 1.2)
    grown = ndimage.binary_dilation(amber, iterations=GROW)
    labels, count = ndimage.label(grown)
    areas = ndimage.sum(amber, labels, index=np.arange(1, count + 1))
    centres = ndimage.center_of_mass(amber, labels, index=np.arange(1, count + 1))
    group = np.zeros(labels.shape, np.uint8)
    blink = np.zeros(labels.shape, np.uint8)
    rng = np.random.default_rng(478)
    holograms = 0
    lights = []
    for index in range(count):
        part = labels == index + 1
        if centres[index][0] >= RIVER_Y:
            continue
        if areas[index] >= HOLOGRAM:
            holograms += 1
            group[part] = holograms
        elif areas[index] >= 3:
            lights.append((centres[index][1], int(rng.integers(1, 256))))
            blink[part] = lights[-1][1]
    # A reflection under RIVER_Y follows the light over it (REFLECT px across): a
    # roof lamp and its puddle; the rest of the river's lights stay lit.
    for index in range(count):
        if centres[index][0] < RIVER_Y:
            continue
        over = [light for light in lights if abs(light[0] - centres[index][1]) < REFLECT]
        if over:
            blink[labels == index + 1] = over[0][1]
    return light, group, blink, holograms


def beams(rgb):
    lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    ground = ndimage.median_filter(lum, size=BEAM_BG)
    over = np.clip(lum - ground - 0.008, 0.0, 1.0)
    ys, xs = np.mgrid[0:SIZE[1], 0:SIZE[0]].astype(np.float32)
    light = np.zeros(lum.shape, np.float32)
    ids = np.zeros(lum.shape, np.uint8)
    for index, (foot, far, half, past) in enumerate(BEAMS):
        axis = np.array(far, np.float32) - np.array(foot, np.float32)
        length = float(np.linalg.norm(axis)) + past
        axis /= np.linalg.norm(axis)
        dx, dy = xs - foot[0], ys - foot[1]
        along = dx * axis[0] + dy * axis[1]
        across = np.abs(-dx * axis[1] + dy * axis[0])
        width = 4.0 + half * np.clip(along / (length - past), 0.0, 1.5)
        cone = np.clip(1.0 - across / width, 0.0, 1.0) * np.clip(along / 12.0, 0.0, 1.0) * np.clip((length - along) / 40.0, 0.0, 1.0)
        mine = cone > 0
        light = np.where(mine, np.maximum(light, over * np.minimum(cone * 2.0, 1.0)), light)
        ids[mine & (ids == 0)] = index + 1
    return np.clip(light * BEAM_GAIN, 0.0, 1.0), ids


def main(argv):
    out = OUT
    if "--out" in argv:
        out = argv[argv.index("--out") + 1]
    os.makedirs(out, exist_ok=True)
    base = np.asarray(sized(), np.float32) / 255.0
    print("before", bands(base))
    art = recoloured(base)
    print("after ", bands(art))
    light, group, blink, holograms = neon_masks(art)
    beam, beam_ids = beams(art)
    Image.fromarray(np.clip(art * 255.0 + 0.5, 0, 255).astype(np.uint8), "RGB").save(os.path.join(out, "keyart.png"), optimize=True)
    masks = np.dstack([np.clip(light * 255.0 + 0.5, 0, 255).astype(np.uint8), group, blink])
    Image.fromarray(masks, "RGB").save(os.path.join(out, "keyart_masks.png"), optimize=True)
    lights = np.dstack([np.clip(beam * 255.0 + 0.5, 0, 255).astype(np.uint8), beam_ids, np.zeros_like(beam_ids)])
    Image.fromarray(lights, "RGB").save(os.path.join(out, "keyart_beams.png"), optimize=True)
    print("holograms %d, blinking lights %d" % (holograms, len(np.unique(blink)) - 1))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
