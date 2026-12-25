# Task 28, section 4 (the author's choice, §8як.14): a part of a model's base
# colour texture repainted - the triangles whose vertices all lie in a box (mesh
# units) and are held by the given joints are drawn by their UVs into a mask;
# its texels take the hue and saturation asked, their brightness kept (times a
# gain), so the paint's shading and its dark hoses stay. The new image is
# appended to the GLB (the old one left unused); nothing else changes.
#   .venv/Scripts/python.exe tools/models/rig/recolor_region.py <in> <out> <preview.png>
#       --box x0 x1 y0 y1 z0 z1 --joints Spine2,Spine1 --hue 0.165 --sat 0.85 --gain 1.1
# --stain instead of --hue and --sat: only the texels colder than the region's own colour (Meshy's grey stains on a
# brown skirt) take that colour, its median.
import argparse
import io
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb

ap = argparse.ArgumentParser()
ap.add_argument('src')
ap.add_argument('out')
ap.add_argument('preview')
ap.add_argument('--box', type=float, nargs=6, required=True)
ap.add_argument('--joints', required=True)
ap.add_argument('--hue', type=float)
ap.add_argument('--sat', type=float)
ap.add_argument('--stain', type=float, help="how much less red than blue a stain is against the region's median, 0..1")
ap.add_argument('--gain', type=float, default=1.0)
ap.add_argument('--min-value', type=float, default=0.12, help='darker texels (hoses, seams) stay as they are')
ap.add_argument('--max-sat', type=float, default=1.0, help='more colourful texels (skin by a white collar) stay as they are')
ap.add_argument('--flat', type=float, default=0.0, help='the shades drawn to their median by this share (0..1): no specks after a big gain')
ap.add_argument('--whole', action='store_true', help='only the pieces of the mesh that lie in the box whole (a leg, not the hem over it)')
args = ap.parse_args()
if args.stain is None and (args.hue is None or args.sat is None):
    ap.error('--hue and --sat, or --stain')


def whole_pieces(v, tri, inside):
    """The vertices whose joined piece of the mesh (its seams closed) has none outside."""
    _, spot = np.unique(v.round(5), axis=0, return_inverse=True)
    spot = spot.ravel()
    edges = np.concatenate([spot[tri[:, [0, 1]]], spot[tri[:, [1, 2]]]])
    size = spot.max() + 1
    _, piece = connected_components(coo_matrix((np.ones(len(edges)), (edges[:, 0], edges[:, 1])), shape=(size, size)), directed=False)
    return ~np.isin(piece[spot], piece[spot][~inside])


glb = Glb(args.src)
js = glb.js
names = [js['nodes'][j]['name'].replace('mixamorig:', '') for j in js['skins'][0]['joints']]
wanted = {names.index(n) for n in args.joints.split(',')}
x0, x1, y0, y1, z0, z1 = args.box
mat = js['materials'][0]
tex_index = mat['pbrMetallicRoughness']['baseColorTexture']['index']
image_index = js['textures'][tex_index]['source']
image_info = js['images'][image_index]
view = js['bufferViews'][image_info['bufferView']]
start = view.get('byteOffset', 0)
raw = bytes(glb.bin[start:start + view['byteLength']])
image = Image.open(io.BytesIO(raw)).convert('RGB')
w, h = image.size
mask = Image.new('L', (w, h), 0)
draw = ImageDraw.Draw(mask)
count = 0
material_index = js['materials'].index(mat)
for mesh in js['meshes']:
    for prim in mesh['primitives']:
        # Only the primitives painted by this texture (a prop's own material has
        # UVs of its own).
        if prim.get('material', 0) != material_index:
            continue
        a = prim['attributes']
        v = glb.read(a['POSITION'])
        uv = glb.read(a['TEXCOORD_0'])
        jt = glb.read(a['JOINTS_0']).astype(int)
        wt = glb.read(a['WEIGHTS_0'])
        own = jt[np.arange(len(jt)), np.argmax(wt, axis=1)]
        inside = ((v[:, 0] >= x0) & (v[:, 0] <= x1) & (v[:, 1] >= y0) & (v[:, 1] <= y1) & (v[:, 2] >= z0) & (v[:, 2] <= z1)
                  & np.isin(own, list(wanted)))
        tri = glb.read(prim['indices']).astype(int).reshape(-1, 3)
        if args.whole:
            inside &= whole_pieces(v, tri, inside)
        for t in tri[inside[tri].all(axis=1)]:
            draw.polygon([(uv[k, 0] * w, uv[k, 1] * h) for k in t], fill=255)
            count += 1
mask = mask.filter(ImageFilter.MaxFilter(5))
print(f'{count} triangles painted, mask {np.count_nonzero(np.asarray(mask))} texels of {w * h}')
m = np.asarray(mask) > 0
if args.stain is not None:
    rgb = np.asarray(image, dtype=np.float32) / 255.0
    warmth = rgb[..., 0] - rgb[..., 2]
    own = np.median(rgb[m & (warmth > np.percentile(warmth[m], 60))], axis=0)
    stain = m & (warmth < own[0] - own[2] - args.stain)
    soft = np.asarray(Image.fromarray((stain * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(2)), dtype=np.float32)[..., None] / 255.0 * m[..., None]
    out_image = Image.fromarray(((rgb * (1.0 - soft) + own * soft) * 255.0).round().astype(np.uint8))
    print('own colour', own.round(3), 'stains', int(stain.sum()), 'texels')
else:
    hsv = np.asarray(image.convert('HSV'), dtype=np.float32) / 255.0
    value = hsv[..., 2]
    paint = m & (value >= args.min_value) & (hsv[..., 1] <= args.max_sat)
    if args.flat > 0.0:
        value = np.where(paint, value + (np.median(value[paint]) - value) * args.flat, value)
    hsv[..., 0] = np.where(paint, args.hue, hsv[..., 0])
    hsv[..., 1] = np.where(paint, args.sat, hsv[..., 1])
    hsv[..., 2] = np.where(paint, np.clip(value * args.gain, 0.0, 1.0), value)
    out_image = Image.fromarray((hsv * 255.0).round().astype(np.uint8), 'HSV').convert('RGB')
buffer = io.BytesIO()
mime = image_info.get('mimeType', 'image/jpeg')
out_image.save(buffer, format='PNG' if mime == 'image/png' else 'JPEG', quality=93)
data = buffer.getvalue()
while len(glb.bin) % 4:
    glb.bin.append(0)
offset = len(glb.bin)
glb.bin.extend(data)
js['bufferViews'].append({'buffer': 0, 'byteOffset': offset, 'byteLength': len(data)})
image_info['bufferView'] = len(js['bufferViews']) - 1
glb.save(args.out)
print('saved', args.out, f'({len(data)} bytes of image)')
side = Image.new('RGB', (w * 2, h))
side.paste(image, (0, 0))
side.paste(out_image, (w, 0))
side.resize((min(w * 2, 2048), min(h, 1024))).save(args.preview)
