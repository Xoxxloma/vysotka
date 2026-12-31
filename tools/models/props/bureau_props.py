"""Tier 3 «Учреждение» cyberpunk furniture (task 117): the game's copies of ten Meshy models, put right by hand.

    .tools/blender/blender.exe -b --factory-startup -P tools/models/props/bureau_props.py -- [names...]

assets/props/tier3/<name>/model.glb (never changed) -> game/art/props/<name>/model.glb, with model_0_glow.jpg, the
map of its light parts (KitItem.glow_map). For every model: its holes filled, its own normals to its faces, its
picture's colours by the tier's rules (no red, teal, gold), its face to -Y (glTF +Z), its foot on the floor, its size
in metres. What one model alone needs is its own function (FIX).
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
SRC = os.path.join(ROOT, "assets", "props", "tier3")
DST = os.path.join(ROOT, "game", "art", "props")
SIDE = 1024
# A mesh's vertices closer than this (its source is about 1 across) are one.
WELD = 1e-5
# Faces that meet at less than this are one round surface.
ROUND = math.radians(32)
# A hole wider than this is the model's own opening (a tunnel, a drawer).
WIDE = 0.3
# A swatch's side in the picture, pixels.
PATCH = 16
# New parts' colours (sRGB, before PropLight's lift): steel, dark steel, rubber, the tier's white, wood.
STEEL, IRON, RUBBER, WHITE, WOOD = (0.36, 0.37, 0.37), (0.2, 0.205, 0.21), (0.09, 0.09, 0.095), (0.93, 0.94, 0.94), (0.24, 0.16, 0.115)
# The steel this much of its picture's value: PropLight lifts it (x1.8), a light one read white from above.
STEEL_V = 0.66
# NeonLook.AMBER.
AMBER = (1.0, 0.62, 0.25)


class Model:
    """A source as a bmesh in its own size, with its picture as an array (rows from the bottom, as UVs go)."""

    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name, "model.glb"))
        part = next(o for o in bpy.context.scene.objects if o.type == "MESH")
        self.name = name
        self.bm = bmesh.new()
        self.bm.from_mesh(part.data)
        self.bm.transform(part.matrix_world)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=WELD)
        bmesh.ops.dissolve_degenerate(self.bm, edges=self.bm.edges, dist=WELD)
        self.uv = self.bm.loops.layers.uv.active
        self.swatches = 0
        image = next(i for i in bpy.data.images if i.size[0])
        side = SIDE - PATCH
        image.scale(side, side)
        pixels = np.empty(side * side * 4, np.float32)
        image.pixels.foreach_get(pixels)
        self.picture = np.full((SIDE, SIDE, 3), 0.3, np.float32)
        self.picture[:side, :side] = pixels.reshape(side, side, 4)[..., :3]
        for face in self.bm.faces:
            for loop in face.loops:
                loop[self.uv].uv *= side / SIDE

    def islands(self):
        """Its faces by connected piece, the largest first."""
        self.bm.faces.ensure_lookup_table()
        self.bm.faces.index_update()
        seen, found = set(), []
        for start in self.bm.faces:
            if start.index in seen:
                continue
            seen.add(start.index)
            piece, line = [], [start]
            while line:
                face = line.pop()
                piece.append(face)
                for edge in face.edges:
                    for other in edge.link_faces:
                        if other.index not in seen:
                            seen.add(other.index)
                            line.append(other)
            found.append(piece)
        return sorted(found, key=len, reverse=True)

    def colour(self, face):
        """The picture's mean colour over `face`."""
        at = [loop[self.uv].uv for loop in face.loops]
        mid = sum(at, Vector((0, 0))) / len(at)
        spots = [mid] + [mid.lerp(p, 0.6) for p in at]
        return np.mean([self.picture[int(p.y % 1 * (SIDE - 1)), int(p.x % 1 * (SIDE - 1))] for p in spots], axis=0)

    def paint(self, faces, spot):
        """`faces` in the one colour of the picture's `spot`."""
        for face in faces:
            for loop in face.loops:
                loop[self.uv].uv = spot

    def swatch(self, colour):
        """The spot of a patch of `colour` (sRGB) in the strip kept over the picture."""
        row, column = SIDE // PATCH - 1, self.swatches
        self.swatches += 1
        self.picture[row * PATCH:(row + 1) * PATCH, column * PATCH:(column + 1) * PATCH] = colour
        return Vector(((column + 0.5) * PATCH / SIDE, (row + 0.5) * PATCH / SIDE))

    def drop(self, gone):
        """The faces `gone(middle)` or in the list `gone` taken away."""
        faces = [f for f in self.bm.faces if gone(f.calc_center_median())] if callable(gone) else gone
        bmesh.ops.delete(self.bm, geom=faces, context="FACES")

    def wear(self, faces, spot, slot):
        self.paint(faces, spot)
        for face in faces:
            face.material_index = slot

    def lighten(self, faces, times, most):
        """The picture under `faces` this many times lighter, up to `most`."""
        mask = np.zeros((SIDE, SIDE), bool)
        for face in faces:
            spots = np.array([loop[self.uv].uv for loop in face.loops]) * (SIDE - 1)
            for k in range(1, len(spots) - 1):
                cover(mask, spots[[0, k, k + 1]])
        self.picture[mask] = np.minimum(self.picture[mask] * times, most)

    def box(self, low, high, spot, turn=None, slot=0):
        """A box between two corners, turned by the matrix `turn`."""
        low, high = Vector(low), Vector(high)
        frame = (turn or Matrix()) @ Matrix.Translation((low + high) / 2) @ Matrix.Diagonal((*(high - low), 1.0))
        made = bmesh.ops.create_cube(self.bm, size=1.0, matrix=frame)["verts"]
        self.wear(list({f for v in made for f in v.link_faces}), spot, slot)

    def tube(self, points, radii, spot, sides=8, slot=0, caps=True):
        """A tube through `points`, as thick at each as `radii` (one number: all along)."""
        points = [Vector(p) for p in points]
        radii = [radii] * len(points) if isinstance(radii, (int, float)) else radii
        rings, side = [], None
        for k, at in enumerate(points):
            along = (points[min(k + 1, len(points) - 1)] - points[max(k - 1, 0)]).normalized()
            side = along.orthogonal() if side is None else side - along * side.dot(along)
            side.normalize()
            up = along.cross(side)
            rings.append([self.bm.verts.new(at + (side * math.cos(a) + up * math.sin(a)) * radii[k])
                for a in (math.tau * n / sides for n in range(sides))])
        made = [self.bm.faces.new((one[n], one[(n + 1) % sides], two[(n + 1) % sides], two[n]))
            for one, two in zip(rings, rings[1:]) for n in range(sides)]
        if caps:
            made += [self.bm.faces.new(rings[0][::-1]), self.bm.faces.new(rings[-1])]
        self.wear(made, spot, slot)

    def fill(self):
        """Every small hole closed, in the colour beside it; a wide one is an opening."""
        rims = [e for e in self.bm.edges if len(e.link_faces) == 1 and e.link_faces[0].material_index == 0]
        rims = [e for rim in joined(rims) if spread(rim) < WIDE for e in rim]
        if not rims:
            return 0
        made = bmesh.ops.holes_fill(self.bm, edges=rims, sides=0)["faces"]
        made = bmesh.ops.triangulate(self.bm, faces=made)["faces"]
        fresh = set(made)
        line = [f for f in made]
        for _ in range(len(line) * 3):
            if not line:
                break
            face = line.pop(0)
            beside = next(((e, o) for e in face.edges for o in e.link_faces if o is not face and o not in fresh), None)
            if beside is None:
                line.append(face)
                continue
            edge, other = beside
            mine = next(l for l in edge.link_loops if l.face is face)
            theirs = next(l for l in edge.link_loops if l.face is other)
            if mine.vert is theirs.vert:
                face.normal_flip()
            face.material_index = other.material_index
            self.paint([face], sum((l[self.uv].uv for l in other.loops), Vector((0, 0))) / len(other.loops))
            fresh.discard(face)
        return len(made)


def joined(edges):
    """Edges by connected chain."""
    left, chains = set(edges), []
    while left:
        line, chain = [left.pop()], []
        while line:
            edge = line.pop()
            chain.append(edge)
            for vert in edge.verts:
                for other in vert.link_edges:
                    if other in left:
                        left.discard(other)
                        line.append(other)
        chains.append(chain)
    return chains


def spread(edges):
    corners = np.array([v.co for e in edges for v in e.verts])
    return float(np.linalg.norm(corners.max(0) - corners.min(0)))


def hsv(rgb):
    top, low = rgb.max(-1), rgb.min(-1)
    span = top - low
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    safe = np.where(span > 1e-6, span, 1.0)
    h = np.where(top == r, ((g - b) / safe) % 6.0, np.where(top == g, (b - r) / safe + 2.0, (r - g) / safe + 4.0)) / 6.0
    return np.where(span > 1e-6, h, 0.0), np.where(top > 1e-6, span / np.maximum(top, 1e-6), 0.0), top


def rgb_of(h, s, v):
    i = np.floor(h * 6.0) % 6
    f = h * 6.0 - np.floor(h * 6.0)
    p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    pick = [i == k for k in range(6)]
    return np.stack([np.select(pick, [v, q, p, p, t, v]), np.select(pick, [t, v, v, q, p, p]), np.select(pick, [p, p, t, v, v, q])], -1)


def settle(picture):
    """The tier's colours: the wood brown and never red, the steel without a tint, no teal, violet or gold."""
    h, s, v = hsv(picture)
    wood = ((h < 0.09) | (h > 0.92)) & (s > 0.15)
    # A dark pixel's hue wanders in a JPEG: the less light, the less colour.
    h = np.where(wood, 0.07, h)
    s = np.where(wood, np.minimum(s, np.clip(v * 2.5, 0.1, 0.42)), s)
    cold = (h > 0.4) & (h < 0.92) & ~wood
    s = np.where(cold, np.minimum(s, 0.08), s)
    warm = (h >= 0.09) & (h < 0.19)
    s = np.where(warm, np.minimum(s, 0.32), s)
    steel = np.clip((0.68 - v) / 0.1, 0.0, 1.0) * (s < 0.2) * (v > 0.16)
    v = v * (1.0 - (1.0 - STEEL_V) * steel)
    return rgb_of(h, s, v)


def save(picture, path, quality):
    """`picture` (rows from the bottom) as a JPEG."""
    side = picture.shape[0]
    image = bpy.data.images.new("0", side, side, alpha=False)
    image.pixels.foreach_set(np.concatenate([picture, np.ones((side, side, 1))], -1).astype(np.float32).ravel())
    image.filepath_raw = path
    image.file_format = "JPEG"
    bpy.context.scene.render.image_settings.quality = quality
    image.save(quality=quality)
    return image


def paint_material(image):
    material = bpy.data.materials.new("Paint")
    material.use_nodes = True
    tree = material.node_tree
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.8
    picture = tree.nodes.new("ShaderNodeTexImage")
    picture.image = image
    tree.links.new(picture.outputs[0], shader.inputs["Base Color"])
    return material


def plain_material(name, colour, alpha=1.0, glow=0.0, rough=0.8):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*colour, 1.0)
    shader.inputs["Alpha"].default_value = alpha
    shader.inputs["Roughness"].default_value = rough
    if glow > 0.0:
        shader.inputs["Emission Color"].default_value = (*colour, 1.0)
        shader.inputs["Emission Strength"].default_value = glow
    if alpha < 1.0:
        material.surface_render_method = "BLENDED"
    return material


def glow_map(model, lit):
    """The light parts' map: the picture's white where a face `lit(middle, colour)` wears it."""
    mask = np.zeros((SIDE, SIDE), bool)
    for face in model.bm.faces:
        if face.material_index or not lit(face.calc_center_median(), model.colour(face)):
            continue
        spots = np.array([loop[model.uv].uv for loop in face.loops]) * (SIDE - 1)
        for k in range(1, len(spots) - 1):
            cover(mask, spots[[0, k, k + 1]])
    white = np.clip((model.picture.min(-1) - 0.62) / 0.2, 0.0, 1.0)
    return np.repeat((white * mask)[..., None], 3, -1)


def cover(mask, corners):
    low = np.maximum(np.floor(corners.min(0)).astype(int) - 1, 0)
    high = np.minimum(np.ceil(corners.max(0)).astype(int) + 2, SIDE)
    xs, ys = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]))
    a, b, c = corners
    area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    if abs(area) < 1e-9:
        # A face in one colour (a swatch): all of its pixels round the spot.
        mask[low[1]:high[1], low[0]:high[0]] |= np.ptp(corners) < 1e-6
        return
    side = np.sign(area)
    inside = np.ones(xs.shape, bool)
    for p, q in ((a, b), (b, c), (c, a)):
        reach = math.hypot(*(q - p)) * 0.8
        inside &= ((q[0] - p[0]) * (ys - p[1]) - (q[1] - p[1]) * (xs - p[0])) * side >= -reach
    mask[ys[inside], xs[inside]] = True


def white(_at, colour):
    return colour.min() > 0.7


def export(model, yaw, axis, metres, materials, lit):
    folder = os.path.join(DST, model.name)
    os.makedirs(folder, exist_ok=True)
    glow = glow_map(model, lit)
    bm = model.bm
    bm.transform(Matrix.Rotation(math.radians(yaw), 4, "Z"))
    corners = [[pick(v.co[i] for v in bm.verts) for i in range(3)] for pick in (min, max)]
    low, high = Vector(corners[0]), Vector(corners[1])
    scale = metres / ((high.x - low.x) if axis == "w" else (high.z - low.z))
    bm.transform(Matrix.Scale(scale, 4) @ Matrix.Translation((-(low.x + high.x) / 2, -(low.y + high.y) / 2, -low.z)))
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    mesh = bpy.data.meshes.new(model.name)
    bm.to_mesh(mesh)
    # The old normals lie across the panels' edges: the mesh is made anew, without them.
    for stale in list(bpy.context.scene.objects):
        bpy.data.objects.remove(stale, do_unlink=True)
    part = bpy.data.objects.new(model.name, mesh)
    bpy.context.scene.collection.objects.link(part)
    scratch = os.path.join(folder, "0.jpg")
    mesh.materials.append(paint_material(save(settle(model.picture), scratch, 92)))
    for material in materials:
        mesh.materials.append(material)
    bpy.context.view_layer.objects.active = part
    part.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=ROUND)
    weigh = part.modifiers.new("Weigh", "WEIGHTED_NORMAL")
    weigh.keep_sharp = True
    weigh.weight = 100
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, "model.glb"), export_format="GLB", use_selection=True, export_apply=True,
        export_image_format="AUTO", export_animations=False, export_yup=True)
    os.remove(scratch)
    if glow.max() > 0.0:
        save(glow, os.path.join(folder, "model_0_glow.jpg"), 90)
    size = (high - low) * scale
    print("PROP %-20s %5d triangles, %.2f x %.2f x %.2f m (w, d, h), light %.2f%%" % (model.name, len(mesh.polygons), size.x, size.y, size.z, glow.mean() * 100))


# name: (its face turned to -Y by so many degrees, the measure "w"|"h", metres)
TABLE = {
    "scan_bench": (0, "w", 3.2),
    "chip_vault": (90, "h", 1.5),
    "holo_table": (0, "w", 3.2),
    "plug_chair": (0, "h", 1.5),
    "sedative_dispenser": (90, "h", 2.1),
    "tree_capsule": (0, "h", 2.4),
    "chip_copier": (0, "h", 2.0),
    "chip_catalogue": (0, "w", 2.8),
    "auto_typist": (0, "w", 1.8),
    "ration_counter": (180, "w", 4.0),
}


def linear(colour):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in colour)


def glass(shade, alpha):
    return plain_material("Glass", linear(shade), alpha, rough=0.1)


def chip_vault(model):
    """Even cells with a chip in each for the melted ones; the door made anew, open past its hinge."""
    steel, iron, white_spot, chip, wood = (model.swatch(c) for c in (STEEL, IRON, WHITE, RUBBER, WOOD))
    # The round mouth looks along -X: its middle and radius, the hinge at its +Y side.
    mouth, radius, plate = Vector((-0.095, -0.036, -0.006)), 0.18, -0.085
    model.drop([f for i in model.islands() for f in i if in_door(i)])
    model.drop(lambda at: -0.128 < at.x < 0.0 and math.hypot(at.y - mouth.y, at.z - mouth.z) < radius - 0.012)
    model.tube([(plate + 0.02, mouth.y, mouth.z), (plate, mouth.y, mouth.z)], radius, white_spot, 28)
    step = 0.058
    for row in range(-3, 4):
        for column in range(-3, 4):
            y, z = mouth.y + (column + (row % 2) * 0.5) * step, mouth.z + row * step * 0.87
            if math.hypot(y - mouth.y, z - mouth.z) > radius - step * 0.3:
                continue
            for k in range(6):
                turn = Matrix.Translation((plate, y, z)) @ Matrix.Rotation(math.radians(60 * k), 4, "X")
                model.box((-0.012, -step * 0.29, step * 0.44), (0.0, step * 0.29, step * 0.49), steel, turn)
            model.tube([(plate, y, z), (plate - 0.014, y, z), (plate - 0.018, y, z)], [step * 0.27, step * 0.27, step * 0.2], chip, 6)
    door = Matrix.Translation((-0.125, 0.185, mouth.z)) @ Matrix.Rotation(math.radians(-48), 4, "Z")
    disc = lambda depth_from, depth_to, r, spot, sides=28: model.tube([door @ Vector((depth_from, 0.215, 0)), door @ Vector((depth_to, 0.215, 0))], r, spot, sides)
    disc(-0.03, 0.03, 0.205, steel)
    disc(-0.042, -0.03, 0.165, iron)
    disc(0.03, 0.045, 0.175, iron)
    disc(0.045, 0.052, 0.12, steel)
    for z in (-0.12, 0.12):
        model.box((-0.03, -0.02, z - 0.022), (0.03, 0.08, z + 0.022), iron, door)
    for k in range(6):
        spoke = door @ Matrix.Translation((-0.042, 0.215, 0)) @ Matrix.Rotation(math.radians(60 * k), 4, "X")
        model.box((-0.014, -0.008, 0.0), (0.0, 0.008, 0.095), steel, spoke)
        model.box((-0.022, -0.05, 0.085), (-0.006, 0.05, 0.1), steel, spoke)
    # Its bare wall gets the panels of the other side.
    for x0, x1 in ((-0.03, 0.09), (0.12, 0.24), (0.27, 0.35)):
        model.box((x0, 0.178, -0.27), (x1, 0.186, 0.13), wood if x0 == 0.12 else iron)
    vault_arm(model, white_spot, chip)
    return []


def vault_arm(model, white_spot, chip):
    """The arm on the lid read from above: paler than the lid, swung off the camera's line, a lit chip in its grip."""
    arm = [f for i in model.islands() if min(v.co.z for f in i for v in f.verts) > 0.23 for f in i]
    model.lighten(arm, 1.6, 0.65)
    middle = Vector((0.155, -0.025, 0.0))
    swing = Matrix.Translation(middle) @ Matrix.Rotation(math.radians(32), 4, "Z") @ Matrix.Translation(-middle)
    bmesh.ops.transform(model.bm, matrix=swing, verts=list({v for f in arm for v in f.verts}))
    grip = swing @ Matrix.Translation((-0.142, -0.022, 0.222)) @ Matrix.Rotation(math.radians(35), 4, "Y")
    model.box((-0.007, -0.042, -0.03), (0.007, 0.042, 0.03), white_spot, grip)
    model.box((-0.011, -0.031, -0.02), (0.011, 0.031, 0.02), chip, grip)


def in_door(island):
    middles = [f.calc_center_median() for f in island]
    return min(m.x for m in middles) < -0.17 and max(m.z for m in middles) < 0.23 and len(island) != 1317


def sedative_dispenser(model):
    """Four vials of dark clear glass, amber in them."""
    iron = model.swatch(IRON)
    for x, y in ((0.0265, -0.0635), (0.1605, -0.062), (0.165, 0.07), (0.037, 0.0705)):
        model.drop(lambda at: 0.243 < at.z < 0.385 and math.hypot(at.x - x, at.y - y) < 0.0535)
        model.tube([(x, y, 0.236), (x, y, 0.246)], 0.05, iron, 14)
        model.tube([(x, y, 0.382), (x, y, 0.396)], 0.05, iron, 14)
        model.tube([(x, y, 0.246), (x, y, 0.382)], 0.047, iron, 14, 1, False)
        model.tube([(x, y, 0.247), (x, y, 0.335)], 0.041, iron, 14, 2)
        model.tube([(x, y, 0.335), (x, y, 0.384)], 0.006, iron, 6)
    return [glass((0.3, 0.31, 0.32), 0.32), plain_material("Amber", linear(AMBER), glow=0.7)]


def holo_table(model):
    """The top's torn frame made of whole plates: two ends, two rails with their wood, a socket under each cable."""
    steel, iron, wood = (model.swatch(c) for c in (STEEL, IRON, WOOD))
    model.drop(model.islands()[0])
    for side in (-1, 1):
        for y0, y1 in ((-0.128, -0.001), (0.001, 0.128)):
            model.box((min(0.383 * side, 0.486 * side), y0, 0.05), (max(0.383 * side, 0.486 * side), y1, 0.086), steel)
        for k in range(3):
            model.box((-0.381 + k * 0.254 + 0.001, min(0.061 * side, 0.128 * side), 0.05), (-0.381 + (k + 1) * 0.254 - 0.001, max(0.061 * side, 0.128 * side), 0.08), steel)
        model.box((-0.37, min(0.128 * side, 0.131 * side), 0.055), (0.37, max(0.128 * side, 0.131 * side), 0.075), wood)
        for x in (-0.448, 0.448):
            for y in (-0.105, 0.105):
                model.tube([(x, y, 0.086), (x, y, 0.089)], 0.007, iron, 8)
        for at in (-0.321, -0.1945, -0.0645, 0.0605, 0.193, 0.3205):
            model.box((at - 0.021, min(0.07 * side, 0.125 * side), 0.08), (at + 0.021, max(0.07 * side, 0.125 * side), 0.084), iron)
    return []


def ration_counter(model):
    """Its crushed side (it goes to the wall) a whole panel."""
    steel, iron, wood = (model.swatch(c) for c in (STEEL, IRON, WOOD))
    model.drop(lambda at: abs(at.x) < 0.4 and at.y < -0.035 and at.z < -0.03)
    model.box((-0.415, -0.062, -0.262), (0.415, -0.03, -0.035), steel)
    for k in range(4):
        x = -0.31 + k * 0.205
        model.box((x - 0.08, -0.066, -0.235), (x + 0.08, -0.062, -0.13), wood)
        model.box((x - 0.08, -0.066, -0.115), (x + 0.08, -0.062, -0.06), iron)
    return []


def tree_capsule(model):
    """Clear glass for the painted one; the tree in it whole: Meshy's roots and stem, a crown and cables by hand."""
    bark, twig, rubber = model.swatch((0.27, 0.205, 0.15)), model.swatch((0.33, 0.255, 0.19)), model.swatch(RUBBER)
    greens = [model.swatch(c) for c in ((0.2, 0.29, 0.15), (0.27, 0.37, 0.19), (0.34, 0.44, 0.25))]
    foot = Vector((-0.007, 0.07, 0.0))
    away = lambda at: math.hypot(at.x - foot.x, at.y - foot.y)
    islands = model.islands()
    torn = [f for f in islands[22]]
    for island in islands:
        middles = [f.calc_center_median() for f in island]
        if island is islands[22] or max(away(m) for m in middles) > 0.15 or min(m.z for m in middles) < -0.245 or max(m.z for m in middles) > 0.32:
            continue
        if min(m.z for m in middles) > 0.19 and max(m.y for m in middles) < -0.045:
            # The left manipulator's hand with its cable, inside the glass.
            continue
        if max(m.z for m in middles) > 0.02:
            torn += island
        else:
            model.paint(island, bark)
    model.drop(torn)
    dice = np.random.default_rng(117)
    crown = foot + Vector((0.0, 0.0, 0.125))
    model.tube([foot + Vector(p) for p in ((0, 0, -0.14), (0.006, 0.004, -0.06), (-0.004, 0.0, 0.03), (0.003, 0.0, 0.12))], [0.017, 0.012, 0.0095, 0.006], bark, 7)
    tips = []
    for k in range(9):
        turn, rise = math.tau * (k * 0.382), -0.35 + 0.17 * k
        out = Vector((math.cos(turn) * math.cos(rise), math.sin(turn) * math.cos(rise), math.sin(rise)))
        start = foot + Vector((0, 0, 0.02 + 0.011 * k))
        tip = crown + Vector((out.x * 0.095, out.y * 0.095, out.z * 0.1))
        model.tube([start, start.lerp(tip, 0.5) + Vector((0, 0, 0.012)), tip], [0.0055, 0.004, 0.002], twig, 5)
        tips += [tip, start.lerp(tip, 0.65)]
    for tip in tips:
        for _ in range(17):
            out = Vector(dice.normal(size=3)).normalized()
            at = tip + out * dice.uniform(0.004, 0.034)
            grow = (out + (at - crown).normalized() * 0.8 + Vector((0, 0, 0.25))).normalized()
            if away(at + grow * 0.045) < 0.15:
                leaf(model, at, grow, dice.uniform(0.034, 0.05), greens[int(dice.integers(3))], dice.uniform(0, math.tau))
    for k in range(9):
        turn = math.tau * (k + 0.3) / 9
        out = Vector((math.cos(turn), math.sin(turn), 0.0))
        lean = Vector((-out.y, out.x, 0.0)) * (0.03 if k % 2 else -0.03)
        model.tube([foot + out * 0.15 + Vector((0, 0, -0.236)), foot + out * 0.115 + lean + Vector((0, 0, -0.19 + 0.02 * (k % 3))),
            foot + out * 0.06 + lean + Vector((0, 0, -0.14)), foot + out * 0.016 + Vector((0, 0, -0.07 + 0.012 * (k % 4)))], 0.0052, rubber, 6)
    model.tube([foot + Vector((0, 0, -0.24)), foot + Vector((0, 0, 0.345))], 0.163, bark, 32, 1, False)
    return [glass((0.8, 0.82, 0.82), 0.14)]


def leaf(model, at, grow, length, spot, roll):
    """A simple leaf: two halves folded along its rib."""
    side = Matrix.Rotation(roll, 3, grow) @ grow.orthogonal().normalized()
    up = grow.cross(side)
    verts = [model.bm.verts.new(p) for p in (at, at + grow * length * 0.45 + side * length * 0.3 + up * length * 0.1, at + grow * length, at + grow * length * 0.45 - side * length * 0.3 + up * length * 0.1)]
    model.wear([model.bm.faces.new((verts[0], verts[1], verts[2])), model.bm.faces.new((verts[0], verts[2], verts[3]))], spot, 0)


FIX = {"chip_vault": chip_vault, "sedative_dispenser": sedative_dispenser, "holo_table": holo_table, "ration_counter": ration_counter, "tree_capsule": tree_capsule}
# The light parts where white alone does not tell them: paper, jars and needles are white too.
LIT = {
    "chip_vault": lambda at, colour: white(at, colour) and at.x < -0.06 and at.z < 0.25 and not (colour.min() < 0.9 and at.z > 0.2),
    "sedative_dispenser": lambda at, colour: False,
    "tree_capsule": lambda at, colour: white(at, colour) and at.z > 0.38,
    "auto_typist": lambda at, colour: white(at, colour) and at.x > 0.2,
    "ration_counter": lambda at, colour: white(at, colour) and at.y > 0.0 and at.z < -0.03,
}


def main():
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in names or TABLE:
        model = Model(name)
        materials = FIX[name](model) if name in FIX else []
        filled = model.fill()
        print("FILL %s %d faces" % (name, filled))
        export(model, *TABLE[name], materials, LIT.get(name, white))


main()
