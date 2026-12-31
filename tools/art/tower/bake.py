"""The renders of facade.py and tiers.py made into the pictures of game/art/tower/ and their list, layers.json.

One light over all of them: the painter's grey shadows, the windows amber (never on the way to red), the hero's teal in
the stairwell's windows only. Numbers in pixels are for the picture's own scale (REFERENCE), so a finer render keeps
the look.

    .venv/Scripts/python.exe tools/art/tower/bake.py
"""

import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import places  # noqa: E402 - beside this file

RENDERS = os.path.join(places.WORK, "render")
KEYART = os.path.join(places.ROOT, "game", "art", "ui", "main_menu", "keyart.png")
PROLOGUE_TOWER = os.path.join(places.ROOT, "assets", "ui", "comics", "intro_d", "panel_10", "pick.png")
# Pixels a metre the tiers' look was set at.
REFERENCE = 52
COLOURS = {
    "amber": np.array([1, 0.60, 0.22]),
    "cold": np.array([0.80, 0.88, 1.0]),
    "warm": np.array([1, 0.66, 0.34]),
    "teal": np.array([0.32, 0.78, 0.76]),
}
# The approved windows of the shut wall, by the facade render's pixels: how each burns when its tier's lights are on.
# Written down once: found anew in every render's mask, they changed places with its noise.
WINDOWS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "windows.json")
WINDOWS_SCALE = 0.75
sizes = {}


def load(name):
    return np.asarray(Image.open(os.path.join(RENDERS, name + ".png")).convert("RGBA")).astype(np.float32) / 255


def save(a, name, scale=1.0, opaque=False):
    """Both sides a multiple of 4: the video card's compression takes blocks of 4 x 4."""
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    if opaque:
        im = im.convert("RGB")
    size = tuple(max(4, round(side * scale / 4) * 4) for side in im.size)
    if size != im.size:
        im = im.resize(size, Image.LANCZOS)
    path = os.path.join(places.GAME, name + ".png")
    im.save(path, optimize=True)
    sizes[name] = im.size
    print(name, im.size, os.path.getsize(path) // 1000, "KB", flush=True)


def smooth_noise(rng, shape, sigma):
    n = nd.gaussian_filter(rng.random(shape), sigma)
    return (n - n.min()) / (n.max() - n.min())


def grade(a, exp=1.0, bloom=0.55, con=1.10, k=1.0):
    """Exposure, a bloom of what burns, contrast, cold shadows; k: the picture's scale to the look's."""
    c = a[..., :3] * exp
    l = c.mean(axis=2, keepdims=True)
    hot = np.clip(c - 0.62, 0, 1) * 1.6
    b = sum(nd.gaussian_filter(hot, (s * k, s * k, 0)) for s in (3, 9, 24)) / 3 * bloom * 2.2
    c = c + b * (1 - c * 0.6)
    # the hue kept where it burns
    peak = c.max(axis=2, keepdims=True)
    c = np.where(peak > 0.8, c * (0.8 + 0.2 * np.tanh((peak - 0.8) / 0.45)) / np.maximum(peak, 1e-4), c)
    c = np.clip((c - 0.5) * con + 0.5 - 0.012, 0, 1)
    w = np.clip(1 - l * 3, 0, 1)
    c = c * (1 - w * 0.12) + w * 0.12 * np.array([0.05, 0.066, 0.098])
    a = a.copy()
    a[..., :3] = np.clip(c, 0, 1)
    return a


def ink(a, amount=0.5, k=1.0):
    """A dark line on the shadow side of every edge."""
    l = a[..., :3].mean(axis=2)
    e = np.clip((nd.gaussian_filter(l, 1.6 * k) - l) * 6, 0, 1) * amount
    a = a.copy()
    a[..., :3] *= 1 - e[..., None]
    return a


def tone(c, lift=1.0):
    """The painter's shadows: nearly grey with a drop of blue, never navy; the lights keep their colour."""
    l = c.mean(axis=2, keepdims=True)
    warm = np.clip((c[..., :1] - c[..., 2:3]) * 6, 0, 1)
    cold = l * np.array([0.90, 1.0, 1.13])
    k = 0.72 * (1 - warm)
    return (c * (1 - k) + cold * k) * lift


def amber(c):
    """Burning windows: amber, never on the way to red."""
    v = c.max(axis=2, keepdims=True)
    w = np.clip((c[..., :1] - c[..., 2:3] - 0.10) * 4, 0, 1)
    return c * (1 - w) + v * 0.82 * COLOURS["amber"] * w


def painted_tower():
    """The prologue's painted tower, its lit windows taken out and its foot in fog: light and dark only."""
    a = np.asarray(Image.open(PROLOGUE_TOWER).convert("RGB")).astype(np.float32) / 255
    m = (a[..., 0] > 0.30) & (a[..., 0] - a[..., 2] > 0.10)
    m[:, :235] = 0
    m[:, 905:] = 0
    m = nd.gaussian_filter(nd.binary_dilation(m, iterations=5).astype(np.float32), 2.2)[..., None]
    base = a.mean(axis=2)[..., None] * np.array([0.92, 0.98, 1.08])
    night = a * (1 - m) + np.minimum(base, 0.16) * m
    high, wide = a.shape[:2]
    rng = np.random.default_rng(3)
    rng.random((140, wide))
    fog = np.exp(-(((np.arange(high) - 1535) / 62.0) ** 2))[:, None] * 0.93
    fog = np.clip(fog * (0.80 + 0.4 * smooth_noise(rng, (high + 290, wide), (16, 60))[:high]), 0, 0.97)[..., None]
    return (night * (1 - fog) + np.array([0.115, 0.135, 0.165]) * fog).mean(axis=2)


def tower_skin(high, wide, ppm):
    """(the painting's relief laid over the wall, metres across, the house's half width by row)."""
    zz = 58 - (np.arange(high) + 0.5) / high * (58 + places.SLAB)
    xx = (np.arange(wide) + 0.5) / ppm - 20
    # by height: the house's half width, the painted tower's in its pixels, the row of the painting
    zs = [0, 7, 7.01, 15.4, 15.41, 22.8, 22.81, 31.4, 31.41, 38, 42.6, 46, 58]
    half = np.interp(zz, zs, [17, 17, 13.5, 13.5, 12, 12, 10, 10, 5, 4.6, 3.4, 2, 0.6])
    painted = np.interp(zz, zs, [330, 322, 262, 250, 215, 205, 160, 150, 110, 80, 60, 38, 8])
    row = np.interp(zz, zs, [1500, 1290, 1290, 1040, 1040, 800, 800, 560, 560, 430, 330, 280, 30])
    across = 576 + xx[None, :] / half[:, None] * painted[:, None]
    at = [np.repeat(row[:, None], wide, 1), np.clip(across, 240, 910)]
    s = nd.map_coordinates(painted_tower(), at, order=1)
    relief = np.clip(s / np.maximum(nd.gaussian_filter(s, (70, 70)), 0.02), 0.35, 2.0)
    return 0.42 + 0.58 * relief, xx, half


def tall_pane(shape, noise):
    """A shop's window: the lamps behind it, light at the top."""
    gx = np.arange(shape[1])[None, :] / shape[1] - 0.5
    gz = np.arange(shape[0])[:, None] / shape[0]
    lamp = 1.25 * np.exp(-((gx / 0.30) ** 2 + ((gz - 0.24) / 0.17) ** 2))
    sill = 0.35 * np.exp(-((gx / 0.4) ** 2 + ((gz - 0.95) / 0.2) ** 2))
    return 0.30 + 0.35 * noise + lamp + sill


def window_lights(mask, ppm, rng):
    """The lights of the windows by windows.json: tier -> picture; "always" - the few of a shut wall that never go out,
    "teal" - the stairwell's."""
    m = np.clip((mask - 0.15) / 0.7, 0, 1)
    noise = smooth_noise(rng, m.shape, (ppm * 0.5, ppm * 0.35))
    out = {t: np.zeros((*m.shape, 3), np.float32) for t in (*places.TIERS, "always", "teal")}
    with open(WINDOWS, encoding="utf-8") as file:
        windows = json.load(file)
    for window in windows:
        at = slice(*window["rows"]), slice(*window["columns"])
        t = window["tier"]
        pane = m[at]
        fall = np.linspace(1.12, 0.72, pane.shape[0])[:, None]
        light = COLOURS[window["colour"]] * window["strength"]
        if window["colour"] == "teal":
            out["teal"][at] += (pane * fall)[..., None] * light
            continue
        pattern = pane * (tall_pane(pane.shape, noise[at]) if t == "2" else fall * (0.55 + 0.6 * noise[at]))
        out[t][at] += pattern[..., None] * light
        if window["always"]:
            down = np.linspace(1.2, 0.4, pane.shape[0])[:, None, None] * 0.36 if t == "4" else 0.42
            out["always"][at] += pattern[..., None] * COLOURS["amber"] * down
    return out


def bloom(a, k=1.0):
    wide = sum(nd.gaussian_filter(a, (s, s, 0)) * part for s, part in ((5, 0.35), (16, 0.38), (44, 0.45)))
    return a * 0.92 + k * wide


def as_light(a):
    """Light to add: its colour at full, its strength in the alpha."""
    strength = a.max(axis=2, keepdims=True)
    alpha = np.clip(strength, 0, 1)
    return np.concatenate([np.clip(a / np.maximum(strength, 1e-3), 0, 1), np.where(alpha < 0.006, 0, alpha)], 2)


def house():
    f = grade(ink(load("facade")), 1.25, 0.55, 1.25)
    high, wide = f.shape[:2]
    ppm = wide / 40
    f[..., :3] = amber(tone(f[..., :3]))
    skin, xx, half = tower_skin(high, wide, ppm)
    cold = 1 - np.clip((f[..., 0] - f[..., 2]) * 5, 0, 1)
    f[..., :3] *= (1 - cold * 0.8 + cold * 0.8 * skin)[..., None]
    # rain on the stone, the far edge in the dark, the city's glow round the edge
    rng = np.random.default_rng(5)
    rain = nd.gaussian_filter(rng.random((high, wide)), (46, 1.1))
    f[..., :3] *= np.clip(1 + (rain - rain.mean()) / rain.std() * 0.09, 0.7, 1.3)[..., None]
    side = np.clip(1.10 - 0.34 * np.clip(xx[None, :] / half[:, None], -1, 1), 0.6, 1.4)
    f[..., :3] *= (1 - (1 - side) * cold)[..., None]
    alpha = f[..., 3]
    rim = np.clip(alpha * (1 - nd.gaussian_filter(alpha, 5)) * 2, 0, 1)[..., None]
    f[..., :3] += rim * np.array([0.055, 0.066, 0.082])

    lights = window_lights(load("windows")[..., 0], ppm, rng)

    def row(z):
        return (58 - z) / (58 + places.SLAB) * high

    for t, (z0, z1) in places.WINDOWS.items():
        strip = lights[t][int(row(z1)) : round(row(z0))]
        save(as_light(bloom(strip)), "windows_" + t, WINDOWS_SCALE)
    stairs = lights["teal"][int(row(places.STAIRS_LIT[3])) :, : wide // 2]
    save(as_light(bloom(stairs, 1.3)), "stairs", WINDOWS_SCALE)
    f[..., :3] = np.clip(f[..., :3] + np.minimum(bloom(lights["always"]), 1) * f[..., 3:4], 0, 1)
    save(f, "facade")

    roof = grade(ink(load("roof")), 1.25, 0.7, 1.2)
    roof_high, roof_wide = roof.shape[:2]
    left = int(wide * 0.2)
    over = 0.5 + 0.5 * skin[:roof_high, left : left + roof_wide]
    roof[..., :3] = amber(tone(roof[..., :3])) * over[..., None]
    save(roof, "roof_on")


def ground():
    d = grade(load("ground"), 1.0, 0.4)
    d[..., :3] = tone(d[..., :3], 0.95)
    save(d, "ground", opaque=True)


def tiers():
    """A tier lit; and left behind: its things still seen, cold and quiet - the basement warmer, it never goes out."""
    exposure = {"b": 1.30, "1": 1.52, "2": 1.36, "3": 1.18, "4": 1.48}
    for t, (_floor, _ceiling, half) in places.TIERS.items():
        lit = load("tier_%s_on" % t)
        k = lit.shape[1] / (2 * half) / REFERENCE
        on = grade(ink(lit, k=k), exposure[t], 0.5, k=k)
        on[..., :3] = tone(on[..., :3])
        save(on, "tier_%s_on" % t, opaque=True)
        off = grade(ink(load("tier_%s_off" % t), k=k), 2.7, 0.35, k=k)
        grey = on[..., :3].mean(axis=2, keepdims=True)
        cold = (on[..., :3] * 0.25 + grey * 0.75) * np.array([0.90, 1.0, 1.14])
        if t == "b":
            cold = on[..., :3] * 0.7 + cold * 0.3
        kept = np.minimum(cold, 0.6) * (0.46 if t == "b" else 0.36)
        off[..., :3] = kept + np.minimum(off[..., :3], 0.3) * 0.18 + 0.010
        save(off, "tier_%s_off" % t, opaque=True)


def city():
    """The menu's own city. Our house stands in its gap; the near roof at its left is the right side turned over."""
    key = Image.open(KEYART).convert("RGB").resize((1920, 1080), Image.LANCZOS)
    k = np.asarray(key).astype(np.float32) / 255
    m = np.concatenate([k[:, 450:1150][:, ::-1], k[:, 450:]], 1)
    m = nd.gaussian_filter(tone(m) ** 0.94, (0.7, 0.7, 0))
    foot = np.clip((np.arange(1080)[:, None, None] - 800) / 170, 0, 1)
    foot = foot * foot * (3 - 2 * foot) * 0.97
    clouds = 0.45 + 0.8 * smooth_noise(np.random.default_rng(2), m.shape[:2], (16, 60))[..., None]
    m = m * (1 - foot) + np.array([0.085, 0.098, 0.118]) * clouds * foot
    cut = (m.shape[1] - places.CITY_SIZE[0]) // 2
    save(m[:, cut : cut + places.CITY_SIZE[0]], "city")


def stops(at, *colours):
    """A gradient's colours at `at` (0..1); a stop: (where, (0..255, ...))."""
    channels = range(len(colours[0][1]))
    return np.stack([np.interp(at, [w for w, _c in colours], [c[i] / 255 for _w, c in colours]) for i in channels], -1)


def air():
    """What has no place of its own on the house: the wet street from its foot down, one bank of mist, the grain."""
    down = (np.arange(256) + 0.5) / 256
    street = stops(down, (0, (27, 33, 41)), (0.18, (13, 16, 21)), (1, (6, 8, 11)))
    save(np.repeat(street[:, None], 4, 1) + 0.5 / 255, "street")
    y, x = (np.mgrid[0:256, 0:256] - 127.5) / 128
    mist = stops(np.hypot(x, y), (0, (58, 68, 83, 255)), (0.55, (54, 64, 79, 255 * 0.42)), (1, (54, 64, 79, 0)))
    save(mist + 0.5 / 255 * (mist > 0), "mist")
    grain = nd.gaussian_filter(np.random.default_rng(9).standard_normal((512, 512)), 0.55, mode="wrap")
    save(0.5 + grain * 0.20, "grain")


if __name__ == "__main__":
    os.makedirs(places.GAME, exist_ok=True)
    for part in (house, ground, tiers, city, air):
        part()
    places.write(sizes)
