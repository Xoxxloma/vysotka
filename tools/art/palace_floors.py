"""Task 105.12 (docs/levels/tier4.md §1.0 «Мрамор и пол»): the palace's two floors for
PlaceLook's whole patches (one picture every PlaceLook.PATCH_TILE = 2.4 m):

- palace_marble_tile.png - dark graphite marble: 3 x 3 slabs of 0.8 m, two close tones
  in a check, dull soft veins, a thin dark joint (a light line would read as a false
  psychosis zone, tier4.md §1.0);
- palace_parquet_tile.png - a basket-weave parquet («шашка») of dark wood, whole (no
  boards missing, as tier 1's): 0.3 m squares of four strips, the strips across in
  every other square; a dark brown (hue 0.075, far from the red band: test_qa_colors'
  red is hue < 0.04).

Seamless (noise on a torus). Run: .venv\\Scripts\\python.exe -I tools/art/palace_floors.py
"""
import colorsys
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
FLOOR = ROOT / "game" / "art" / "textures" / "floor"
SIZE = 1024
SLABS = 3
# Graphite: two slab tones (linear-ish sRGB 0..1), the veins, the joint.
TONE_A = np.array([0.30, 0.30, 0.31])
TONE_B = np.array([0.255, 0.255, 0.265])
VEIN = np.array([0.40, 0.40, 0.41])
JOINT = np.array([0.13, 0.13, 0.135])
JOINT_PX = 3
# The parquet's dark wood: its hue, saturation, brightness; its squares a picture, strips a square.
WOOD_HUE = 0.075
WOOD_SAT = 0.38
WOOD_LUM = 0.22
SQUARES = 8
STRIPS = 4


def torus_noise(rng: np.random.Generator, size: int, octaves: int, base: int) -> np.ndarray:
    """Smooth periodic noise in [-1, 1]: a sum of random sines of whole periods."""
    y, x = np.mgrid[0:size, 0:size] / size
    out = np.zeros((size, size))
    amp = 1.0
    total = 0.0
    for o in range(octaves):
        freq = base * (2 ** o)
        for _ in range(6):
            kx, ky = rng.integers(-freq, freq + 1, size=2)
            if kx == 0 and ky == 0:
                continue
            phase = rng.uniform(0, 2 * np.pi)
            out += amp * np.sin(2 * np.pi * (kx * x + ky * y) + phase)
            total += amp
        amp *= 0.5
    return out / max(total, 1e-6) * 2.0


def marble() -> Image.Image:
    rng = np.random.default_rng(10512)
    slab = SIZE / SLABS
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    ix, iy = (x * SLABS) // SIZE, (y * SLABS) // SIZE
    check = ((ix + iy) % 2).astype(float)[..., None]
    base = TONE_A * (1 - check) + TONE_B * check
    # Veins: the turbulence-sine of marble - thin wavy bands across the slab, a phase
    # of each slab its own (slabs cut from different blocks); seamless on the torus.
    turb = np.abs(torus_noise(rng, SIZE, 5, 1)) + 0.5 * np.abs(torus_noise(rng, SIZE, 4, 2))
    phase = rng.uniform(0, 2 * np.pi, size=(SLABS, SLABS))[iy, ix]
    band = np.sin(2 * np.pi * 2 * (x + y) / SIZE + 7.0 * turb + phase)
    vein = (1.0 - np.abs(band)) ** 14
    fine = (1.0 - np.abs(np.sin(2 * np.pi * 5 * (x - y) / SIZE + 11.0 * turb + phase * 2.0))) ** 30
    cloud = torus_noise(rng, SIZE, 5, 2) * 0.025
    img = base + (VEIN - base) * (vein[..., None] * 0.55 + fine[..., None] * 0.25) + cloud[..., None]
    # The joints between slabs (wrap at the picture's edge: the slab edges are at 0).
    fx, fy = np.mod(x + 0.5, slab), np.mod(y + 0.5, slab)
    half = JOINT_PX * 0.5
    joint = (fx < half) | (fx > slab - half) | (fy < half) | (fy > slab - half)
    img[joint] = JOINT
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGB")


def parquet() -> Image.Image:
    """A basket-weave («шашка») parquet of dark wood: squares of SQUARE px, each of
    STRIPS strips, the strips across in every other square; each strip its own tone and
    grain along it; a thin dark joint."""
    rng = np.random.default_rng(10513)
    square = SIZE // SQUARES
    strip = square // STRIPS
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    sx, sy = x // square, y // square
    across = ((sx + sy) % 2).astype(bool)
    # Position across the strips and along them, by the square's way.
    cross = np.where(across, y % square, x % square)
    along = np.where(across, x, y)
    idx = (sx * SQUARES + sy) * STRIPS + cross // strip
    tone = rng.uniform(-0.035, 0.035, size=SQUARES * SQUARES * STRIPS)[idx]
    seed = rng.uniform(0, 2 * np.pi, size=SQUARES * SQUARES * STRIPS)[idx]
    grain = 0.03 * np.sin(2 * np.pi * along / SIZE * 9 + seed + 3.0 * np.sin(cross * 0.35 + seed)) + 0.015 * np.sin(cross * 1.7 + seed * 3)
    lum = WOOD_LUM + tone + grain
    joint = (cross % strip == 0) | (np.where(across, x, y) % square == 0)
    lum = np.where(joint, WOOD_LUM * 0.45, lum)
    r, g, b = colorsys.hsv_to_rgb(WOOD_HUE, WOOD_SAT, 1.0)
    tint = np.array([r, g, b])
    tint_lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
    img = lum[..., None] * tint / tint_lum
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGB")


def main() -> None:
    marble().save(FLOOR / "palace_marble_tile.png")
    parquet().save(FLOOR / "palace_parquet_tile.png")
    for name in ("palace_marble_tile.png", "palace_parquet_tile.png"):
        a = np.asarray(Image.open(FLOOR / name)).astype(float) / 255.0
        h = np.array([colorsys.rgb_to_hsv(*p)[0] for p in a[::16, ::16].reshape(-1, 3)])
        s = np.array([colorsys.rgb_to_hsv(*p)[1] for p in a[::16, ::16].reshape(-1, 3)])
        print(name, "mean", a.mean(axis=(0, 1)).round(3), "hue", np.percentile(h, [5, 50, 95]).round(3), "sat", np.percentile(s, [50, 95]).round(3))


if __name__ == "__main__":
    main()
