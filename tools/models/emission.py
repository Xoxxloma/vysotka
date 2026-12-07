"""Task 28, §3: emission as a map of its own - the red of eyes, visors and lamps
(saturated and bright, not rust) on every enemy's body material; the brigadier's
board amber on its own material, within the board's UV only. The emissive map is
the base colour where the mask is, black elsewhere (a pixel grown round it, no
seam); emissiveFactor 1 (the game's brightness knob scales it). The meat proxy is
no enemy: no red, no emission.
  python emission.py <t28 dir> <assets/characters> <model> [<model> ...]
Writes <t28>/<model>/fixed_t28.glb (from its stage's fixed_geom.glb, the original, or
EMISSION_SRC - another's file, as the fused rigged by dev2),
emission.png, board_emission.png, emission_preview.jpg; prints each mask's share.
"""
import io
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from glbtool import Glb  # noqa: E402

RED = dict(hue=0.035, sat=0.6, val=0.45)
# The board's display: dim amber dots on dark (value ~0.2-0.4), lit up BOARD_GAIN.
AMBER = dict(lo=0.05, hi=0.16, sat=0.35, val=0.18)
BOARD_GAIN = 2.5
AMBER_RGB = (1.0, 0.62, 0.16)
NO_EMISSION = {"meat_proxy"}


def hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rm = m & (mx == r)
    gm = m & (mx == g) & ~rm
    bm = m & ~rm & ~gm
    h[rm] = ((g - b)[rm] / d[rm]) % 6
    h[gm] = (b - r)[gm] / d[gm] + 2
    h[bm] = (r - g)[bm] / d[bm] + 4
    h = h / 6.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return h, s, mx


def grow(mask):
    img = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
    return np.array(img) > 127


def uv_mask(size, uvs, tris):
    img = Image.new("L", size, 0)
    draw = ImageDraw.Draw(img)
    w, h = size
    for t in tris:
        pts = [(uvs[i][0] * w, uvs[i][1] * h) for i in t]
        draw.polygon(pts, fill=255)
    return grow(np.array(img) > 127)


def png(arr):
    buf = io.BytesIO()
    Image.fromarray(arr).save(buf, "PNG", optimize=True)
    return buf.getvalue()


def main(t28, assets, models):
    rows = []
    for model in models:
        geom = os.path.join(t28, model, "fixed_geom.glb")
        stage = os.path.join(t28, model, "fixed_t28.glb")
        src = geom if os.path.exists(geom) else os.path.join(assets, model, "fixed.glb")
        # Another's file to light (the fused rigged by dev2: EMISSION_SRC=<glb>).
        if os.environ.get("EMISSION_SRC"):
            src = os.environ["EMISSION_SRC"]
        os.makedirs(os.path.join(t28, model), exist_ok=True)
        os.makedirs(os.path.join(t28, model), exist_ok=True)
        g = Glb(src)
        body_mat = g.j["materials"][0]
        tex = body_mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
        image = g.j["images"][g.j["textures"][tex]["source"]]
        base = Image.open(io.BytesIO(g.view_bytes(image["bufferView"]))).convert("RGB")
        rgb = np.asarray(base, dtype=np.float32) / 255.0
        h, s, v = hsv(rgb)
        report = [model]
        preview = (rgb * 0.35 * 255).astype(np.uint8)
        if model not in NO_EMISSION:
            red = ((h < RED["hue"]) | (h > 1 - RED["hue"])) & (s > RED["sat"]) & (v > RED["val"])
            red = grow(red)
            emission = (rgb * red[..., None] * 255).astype(np.uint8)
            Image.fromarray(emission).save(os.path.join(t28, model, "emission.png"))
            t = g.add_image_png(png(emission), "Emission")
            body_mat["emissiveTexture"] = {"index": t}
            body_mat["emissiveFactor"] = [1.0, 1.0, 1.0]
            preview[red] = (np.array([255, 40, 40])).astype(np.uint8)
            report.append(f"red {red.mean() * 100:.2f}%")
        board = next((k for k, m in enumerate(g.j["materials"]) if m.get("name") == "board"), None)
        if board is not None:
            node = next(n for n in g.j["nodes"] if n.get("name") == "Board")
            prim = g.j["meshes"][node["mesh"]]["primitives"][0]
            arrays = g.prim_arrays(prim)
            inside = uv_mask(base.size, arrays["TEXCOORD_0"], arrays["indices"].reshape(-1, 3))
            amber = inside & (h > AMBER["lo"]) & (h < AMBER["hi"]) & (s > AMBER["sat"]) & (v > AMBER["val"])
            amber = grow(amber) & inside
            # Pure amber, as bright as the dot is (no washing out to white).
            glow = (np.clip(v * BOARD_GAIN, 0, 1)[..., None] * np.array(AMBER_RGB) * amber[..., None] * 255).astype(np.uint8)
            Image.fromarray(glow).save(os.path.join(t28, model, "board_emission.png"))
            t = g.add_image_png(png(glow), "BoardEmission")
            g.j["materials"][board]["emissiveTexture"] = {"index": t}
            g.j["materials"][board]["emissiveFactor"] = [1.0, 1.0, 1.0]
            preview[amber] = np.array([255, 180, 30], dtype=np.uint8)
            report.append(f"board uv {inside.mean() * 100:.2f}% amber {amber.mean() * 100:.2f}% of the atlas")
        g.save(stage)
        Image.fromarray(preview).resize((512, 512)).save(os.path.join(t28, model, "emission_preview.jpg"), quality=88)
        print("EMISSION", " | ".join(report), "->", stage)
        rows.append(model)
    return rows


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3:])
