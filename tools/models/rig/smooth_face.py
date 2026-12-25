"""Task 118: a face Meshy crumpled (the fifth from the left's) made even: its skin's points drawn to their neighbours'
middle, loose flakes thrown out, the normals made anew; the smears of paint on the cheeks, the chin and the nose take
the skin's own colour. The eyes, the brows and the lips keep their paint and move little.
  python smooth_face.py <in.glb> <out.glb> --half W --chin Y --eyes Y --brows Y --mouth Y [--rounds N]
Y: metres up the figure standing (the mesh's own y): the chin's edge, the lower lids, over the brows, the lips' line."""
import argparse
import io
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from close_holes import loops  # noqa: E402
from glbtool import Glb  # noqa: E402

# A loose piece of fewer faces than this in the face's box is a flake.
FLAKE = 60
# The lips: half their width, half their height (metres).
LIPS = (0.029, 0.010)
# A hole of at most this many edges is closed.
LOOP = 12


def patches(weld, faces, inside):
    """Faces over the surface's holes of at most LOOP edges whose points are all `inside`."""
    spot = {int(joint): int(point) for joint, point in zip(weld[faces].ravel(), faces.ravel())}
    grown = []
    for loop in loops(weld[faces].tolist()):
        corners = [spot[joint] for joint in loop]
        if len(corners) <= LOOP and inside[corners].all():
            grown += [(corners[0], corners[k], corners[k + 1]) for k in range(1, len(corners) - 1)]
    return np.array(grown, int).reshape(-1, 3)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    for name in ("half", "chin", "eyes", "brows", "mouth"):
        ap.add_argument("--" + name, type=float, required=True)
    ap.add_argument("--rounds", type=int, default=14)
    args = ap.parse_args()
    g = Glb(args.src)
    prim = g.j["meshes"][0]["primitives"][0]
    a = g.prim_arrays(prim)
    at, faces = a["POSITION"].astype(float), a["indices"].reshape(-1, 3).astype(int)
    info = g.j["images"][0]
    image = np.asarray(Image.open(io.BytesIO(g.view_bytes(info["bufferView"]))).convert("RGB")).astype(np.float32) / 255.0
    high, wide = image.shape[:2]
    uv = a["TEXCOORD_0"]
    pixel = np.clip((uv * (wide, high)).astype(int), 0, (wide - 1, high - 1))
    grey = image.mean(2)[pixel[:, 1], pixel[:, 0]]
    front = at[(abs(at[:, 0]) < args.half) & (at[:, 1] > args.chin) & (at[:, 1] < args.brows), 2].max() - 0.085
    box = (abs(at[:, 0]) < args.half) & (at[:, 1] > args.chin) & (at[:, 1] < args.brows + 0.03) & (at[:, 2] > front)
    lips = (at[:, 0] / LIPS[0]) ** 2 + ((at[:, 1] - args.mouth) / LIPS[1]) ** 2 < 1.0
    eyes = (at[:, 1] > args.eyes) & (at[:, 1] < args.brows) & (abs(at[:, 0]) > 0.012)
    skin = box & ((grey > 0.42) | lips | eyes)

    _, weld = np.unique(np.round(at, 5), axis=0, return_inverse=True)
    weld = weld.ravel()
    size = weld.max() + 1
    edges = weld[np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])]
    _, piece = connected_components(coo_matrix((np.ones(len(edges)), (edges[:, 0], edges[:, 1])), shape=(size, size)), directed=False)
    counts = np.bincount(piece[weld[faces[:, 0]]], minlength=piece.max() + 1)
    flake = box[faces].all(1) & (counts[piece[weld[faces[:, 0]]]] < FLAKE)
    faces = faces[~flake]
    closed = patches(weld, faces, box)
    faces = np.concatenate([faces, closed])

    spots = np.zeros((size, 3))
    spots[weld] = at
    ease = np.zeros(size)
    ease[weld[skin]] = 1.0
    for some, share in ((eyes, 0.30), (lips, 0.45)):
        ease[weld[skin & some]] = share
    link = coo_matrix((np.ones(len(edges) * 2), (np.r_[edges[:, 0], edges[:, 1]], np.r_[edges[:, 1], edges[:, 0]])), shape=(size, size)).tocsr()
    link.data[:] = 1.0
    middle = diags(1.0 / np.maximum(np.asarray(link.sum(1)).ravel(), 1.0)) @ link
    # There and a little less back: the wrinkles go, the nose stays.
    for _ in range(args.rounds):
        for pull in (0.62, -0.46):
            spots += (middle @ spots - spots) * (ease * pull)[:, None]
    at = np.where(skin[:, None], spots[weld], at)

    joined = weld[faces]
    flat = np.cross(spots[joined[:, 1]] - spots[joined[:, 0]], spots[joined[:, 2]] - spots[joined[:, 0]])
    normals = np.zeros((size, 3))
    for k in range(3):
        np.add.at(normals, joined[:, k], flat)
    for _ in range(4):
        normals += middle @ normals * (ease > 0.0)[:, None]
    normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-12)
    a["NORMAL"] = np.where(skin[:, None], normals[weld], a["NORMAL"])
    a["POSITION"], a["indices"] = at, faces.reshape(-1)

    # The paint: where the figure's height says cheek, nose or chin, a texel off the skin's colour takes it.
    place = Image.new("L", (wide, high), 0)
    draw = ImageDraw.Draw(place)
    bare = skin & ~lips & ((at[:, 1] < args.eyes) | (abs(at[:, 0]) < 0.010))
    painted = faces[: len(faces) - len(closed)]
    for face in painted[bare[painted].all(1)]:
        draw.polygon([(u * wide, v * high) for u, v in uv[face]], fill=255, outline=255)
    inside = np.asarray(place) > 0
    own = np.median(image[inside], axis=0)
    off = inside & (np.abs(image - own).max(2) > 0.045)
    soft = np.asarray(Image.fromarray((off * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.5))).astype(np.float32)[..., None] / 255.0
    soft *= inside[..., None]
    buffer = io.BytesIO()
    kind = "PNG" if info.get("mimeType") == "image/png" else "JPEG"
    Image.fromarray(((image * (1.0 - soft) + own * soft) * 255.0).round().astype(np.uint8)).save(buffer, format=kind, quality=93)
    info["bufferView"] = g.add_view(buffer.getvalue())
    g.j["meshes"][0]["primitives"][0] = g.add_prim(a, prim["material"])
    g.save(args.out)
    print("FACE", int(skin.sum()), "points eased,", int(flake.sum()), "faces of flakes out,", len(closed), "faces over holes,", int(off.sum()), "texels painted", own.round(3))


if __name__ == "__main__":
    main()
