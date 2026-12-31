"""The things of the real world in the house (design.md s8n.11): parts of the doctor's van and what the three left by it.

    .tools/blender/blender.exe -b --factory-startup -P tools/models/props/reality_props.py -- [names...]

game/art/props/van_half (its model and its picture as the shelter shows it, never changed) -> game/art/props/<name>/
model.glb. The door is cut out of the van's own flat picture (its side), so its paint, rust and white cross are the
van's; the rest is built here of plain shapes. For every model: its face to -Y (glTF +Z), its
foot on the floor, its size in metres.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
PROPS = os.path.join(ROOT, "game", "art", "props")
VAN = os.path.join(PROPS, "van_half")
# The flat pictures of the van: this many pixels a side, the van's length about 0.95 of it.
SIDE = 2000
# A pixel of them in metres (the van of the scenes of the yard, a little smaller).
PIXEL = 0.0021
# Plain colours (sRGB, before PropLight's lift).
IRON, RUBBER, BAKELITE = (0.17, 0.175, 0.18), (0.075, 0.075, 0.08), (0.13, 0.1, 0.075)
STEEL, CLOTH, SEAM, STRIPE = (0.36, 0.37, 0.37), (0.225, 0.2, 0.135), (0.13, 0.115, 0.08), (0.5, 0.5, 0.47)
PAPER, COVER = (0.5, 0.49, 0.45), (0.16, 0.2, 0.24)
# The front door on the picture of the van's side: its edge, its window (left out: the wall is seen through).
DOOR = [(508, 878), (514, 1076), (560, 1100), (592, 1144), (647, 1284), (868, 1283), (873, 895), (868, 647), (650, 637)]
WINDOW = [(570, 850), (580, 860), (830, 863), (838, 852), (838, 678), (826, 666), (690, 660), (676, 666)]
# The face's own: the door's paint and band, the mouth of its grille, a dead lamp and a dying one.
PAINT, BLUE, DARK, DEAD, WARM = (0.5, 0.51, 0.5), (0.26, 0.31, 0.38), (0.05, 0.05, 0.055), (0.34, 0.36, 0.37), (0.55, 0.4, 0.2)


def blank():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def flat_picture(way, box):
    """The van seen flat along `way` in its own picture, `box` (left, top, right, bottom) of it as a new image."""
    blank()
    bpy.ops.import_scene.gltf(filepath=os.path.join(VAN, "model.glb"))
    paint = bpy.data.images.load(os.path.join(VAN, "model_0.jpg"))
    for material in bpy.data.materials:
        if material.node_tree is None:
            continue
        nodes, links = material.node_tree.nodes, material.node_tree.links
        nodes.clear()
        picture, glow, out = (nodes.new(kind) for kind in ("ShaderNodeTexImage", "ShaderNodeEmission", "ShaderNodeOutputMaterial"))
        picture.image = paint
        links.new(picture.outputs[0], glow.inputs[0])
        links.new(glow.outputs[0], out.inputs[0])
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = SIDE
    camera = bpy.data.objects.new("flat", bpy.data.cameras.new("flat"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", 1.0
    camera.location = Vector(way) * 3.0
    camera.rotation_euler = (-Vector(way)).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(camera)
    scene.camera = camera
    path = os.path.join(bpy.app.tempdir, "flat.png")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    shot = bpy.data.images.load(path)
    pixels = np.empty(SIDE * SIDE * 4, np.float32)
    shot.pixels.foreach_get(pixels)
    left, top, right, bottom = box
    return pixels.reshape(SIDE, SIDE, 4)[SIDE - bottom:SIDE - top, left:right].copy()


def image_of(name, pixels):
    image = bpy.data.images.new(name, pixels.shape[1], pixels.shape[0], alpha=False)
    pixels[..., 3] = 1.0
    image.pixels.foreach_set(pixels.ravel())
    image.file_format = "JPEG"
    image.pack()
    return image


def linear(colour):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in colour) + (1.0,)


def material_of(name, colour=STEEL, image=None):
    material = bpy.data.materials.get(name)
    if material is not None:
        return material
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.85
    if image is not None:
        picture = material.node_tree.nodes.new("ShaderNodeTexImage")
        picture.image = image
        material.node_tree.links.new(picture.outputs[0], shader.inputs["Base Color"])
    else:
        shader.inputs["Base Color"].default_value = linear(colour)
    return material


class Shape:
    """A model put together face by face, each of a material by its name."""

    def __init__(self):
        self.points, self.faces, self.kinds, self.uvs = [], [], [], []

    def face(self, points, material, uvs=None):
        first = len(self.points)
        self.points.extend(points)
        self.faces.append(list(range(first, first + len(points))))
        self.kinds.append(material)
        self.uvs.append(uvs or [(0.0, 0.0)] * len(points))

    def slab(self, edge, hole, near, far, front, rest, uv=None):
        """The outline `edge` (x, z; anticlockwise from the front) less `hole`, from y `near` to `far`: its face `front`."""
        rings = [edge] + ([hole] if hole else [])
        flat = [p for ring in rings for p in ring]
        for a, b, c in tessellate_polygon([[Vector((x, z, 0.0)) for x, z in ring] for ring in rings]):
            corner = [flat[a], flat[b], flat[c]]
            area = (corner[1][0] - corner[0][0]) * (corner[2][1] - corner[0][1]) - (corner[2][0] - corner[0][0]) * (corner[1][1] - corner[0][1])
            if area < 0.0:
                corner.reverse()
            self.face([(x, near, z) for x, z in corner], front, [uv(x, z) for x, z in corner] if uv else None)
            self.face([(x, far, z) for x, z in reversed(corner)], rest)
        for ring, inside in [(edge, False), (hole or [], True)]:
            area = sum(ring[i][0] * ring[(i + 1) % len(ring)][1] - ring[(i + 1) % len(ring)][0] * ring[i][1] for i in range(len(ring)))
            line = ring if (area > 0.0) != inside else list(reversed(ring))
            for i, (x, z) in enumerate(line):
                u, w = line[(i + 1) % len(line)]
                self.face([(x, near, z), (x, far, z), (u, far, w), (u, near, w)], rest)

    def tube(self, path, radius, sides, material, closed=False):
        """A round bar along `path`, `radius` thick."""
        rings = []
        count = len(path)
        for i, at in enumerate(path):
            before = path[i - 1] if i or closed else at
            after = path[(i + 1) % count] if i + 1 < count or closed else at
            way = (Vector(after) - Vector(before)).normalized()
            side = way.cross(Vector((0.0, 1.0, 0.0)))
            side = side.normalized() if side.length > 0.1 else Vector((1.0, 0.0, 0.0))
            up = side.cross(way)
            rings.append([Vector(at) + (side * math.cos(t) + up * math.sin(t)) * radius for t in (math.tau * k / sides for k in range(sides))])
        for i in range(count if closed else count - 1):
            a, b = rings[i], rings[(i + 1) % count]
            for k in range(sides):
                n = (k + 1) % sides
                self.face([a[k], a[n], b[n], b[k]], material)
        if not closed:
            self.face(list(reversed(rings[0])), material)
            self.face(rings[-1], material)

    def turned(self, outline, sides, material):
        """`outline` (radius, y) turned about the y axis."""
        for i in range(len(outline) - 1):
            (r, y), (s, v) = outline[i], outline[i + 1]
            for k in range(sides):
                a, b = math.tau * k / sides, math.tau * (k + 1) / sides
                ring = [(r * math.cos(a), y, r * math.sin(a)), (r * math.cos(b), y, r * math.sin(b)),
                        (s * math.cos(b), v, s * math.sin(b)), (s * math.cos(a), v, s * math.sin(a))]
                self.face([p for j, p in enumerate(ring) if j == 0 or p != ring[j - 1]], material)

    def save(self, name, smooth=False):
        low = min(p[2] for p in self.points)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(p[0], p[1], p[2] - low) for p in self.points], [], self.faces)
        order = sorted(set(self.kinds), key=self.kinds.index)
        for kind in order:
            mesh.materials.append(bpy.data.materials[kind])
        layer = mesh.uv_layers.new(name="UVMap")
        for polygon, kind, uvs in zip(mesh.polygons, self.kinds, self.uvs):
            polygon.material_index = order.index(kind)
            for loop, uv in zip(polygon.loop_indices, uvs):
                layer.data[loop].uv = uv
        for other in list(bpy.data.objects):
            bpy.data.objects.remove(other)
        part = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(part)
        bpy.context.view_layer.objects.active = part
        part.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=1e-5)
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        if smooth:
            bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
        folder = os.path.join(PROPS, name)
        os.makedirs(folder, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(folder, "model.glb"), export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=88)
        size = part.dimensions
        print("MADE %s %d tris %.2f x %.2f x %.2f" % (name, sum(len(p.vertices) - 2 for p in mesh.polygons), size.x, size.z, size.y))


def cut_from(way, box, name):
    """The picture's `box` as a material of `name`; what turns its pixels into metres (x, z) and those into its UVs."""
    pixels = flat_picture(way, box)
    blank()
    material_of(name, image=image_of(name, pixels))
    left, top, right, bottom = box
    middle = (left + right) * 0.5
    place = lambda points: [((x - middle) * PIXEL, (bottom - y) * PIXEL) for x, y in points]
    uv = lambda x, z: ((x / PIXEL + middle - left) / (right - left), z / PIXEL / (bottom - top))
    return place, uv


def van_door():
    place, uv = cut_from((0, -1, 0), (500, 630, 880, 1290), "door")
    material_of("iron", IRON)
    shape = Shape()
    shape.slab(place(DOOR), place(WINDOW), -0.035, 0.035, "door", "iron", uv)
    # Its hinges stand out of its front edge; its handle, of its face.
    for y in (930, 1050):
        ((x, z),) = place([(511, y)])
        shape.slab([(x - 0.035, z - 0.03), (x + 0.01, z - 0.03), (x + 0.01, z + 0.03), (x - 0.035, z + 0.03)], None, 0.0, 0.03, "iron", "iron")
    (x, z), (u, w) = place([(796, 940), (862, 926)])
    shape.slab([(x, z), (u, z), (u, w), (x, w)], None, -0.06, -0.035, "iron", "iron")
    shape.save("real_van_door")


def van_front():
    """The van's face as the game's camera reads it: round lamps, a grille, a bumper, the door's paint and cross. Built,
    not cut: from above its picture is one dark panel."""
    blank()
    for name, colour in (("paint", PAINT), ("blue", BLUE), ("iron", IRON), ("bumper", STEEL), ("dark", DARK), ("dead", DEAD), ("warm", WARM)):
        material_of(name, colour)
    lamp = bpy.data.materials["warm"].node_tree.nodes["Principled BSDF"]
    lamp.inputs["Emission Color"].default_value = linear(WARM)
    lamp.inputs["Emission Strength"].default_value = 0.7
    shape = Shape()
    box = lambda left, low, right, high: [(left, low), (right, low), (right, high), (left, high)]
    shape.slab([(-0.8, 0.2), (0.8, 0.2), (0.82, 0.75), (0.74, 0.98), (0.6, 1.05), (-0.6, 1.05), (-0.74, 0.98), (-0.82, 0.75)], None, -0.05, 0.06, "paint", "iron")
    shape.slab(box(-0.795, 0.83, 0.795, 0.95), None, -0.058, -0.04, "blue", "blue")
    for left, low, right, high in ((-0.05, 0.79, 0.05, 0.99), (-0.1, 0.84, 0.1, 0.94)):
        shape.slab(box(left, low, right, high), None, -0.066, -0.05, "paint", "paint")
    # The grille: a dark mouth with light bars.
    shape.slab(box(-0.33, 0.34, 0.33, 0.7), None, -0.07, -0.04, "dark", "iron")
    for bar in range(5):
        x = -0.24 + bar * 0.12
        shape.slab(box(x - 0.022, 0.37, x + 0.022, 0.67), None, -0.09, -0.06, "paint", "bumper")
    # The lamps in their rims, the right one still a little warm.
    for x, lens in ((-0.56, "dead"), (0.56, "warm")):
        ring = lambda radius: [(x + radius * math.cos(math.tau * k / 20), 0.54 + radius * math.sin(math.tau * k / 20)) for k in range(20)]
        shape.slab(ring(0.19), None, -0.09, -0.04, "dark", "iron")
        shape.slab(ring(0.145), None, -0.11, -0.08, lens, "bumper")
    # The bumper before it, its two horns.
    shape.slab([(-0.88, 0.04), (0.88, 0.04), (0.9, 0.12), (0.88, 0.22), (-0.88, 0.22), (-0.9, 0.12)], None, -0.2, 0.04, "bumper", "bumper")
    for x in (-0.36, 0.36):
        shape.slab(box(x - 0.045, 0.0, x + 0.045, 0.31), None, -0.25, -0.16, "iron", "iron")
    shape.save("real_van_front")


def steering_wheel():
    blank()
    material_of("bakelite", BAKELITE)
    material_of("steel", STEEL)
    material_of("iron", IRON)
    shape = Shape()
    ring = [(0.21 * math.cos(math.tau * k / 24), 0.0, 0.21 * math.sin(math.tau * k / 24)) for k in range(24)]
    shape.tube(ring, 0.02, 8, "bakelite", closed=True)
    for turn in (90.0, 210.0, 330.0):
        a = math.radians(turn)
        shape.tube([(0.2 * math.cos(a), 0.0, 0.2 * math.sin(a)), (0.05 * math.cos(a), 0.035, 0.05 * math.sin(a))], 0.013, 6, "steel")
    shape.turned([(0.0, 0.0), (0.04, 0.0), (0.055, 0.02), (0.055, 0.06), (0.0, 0.06)], 16, "bakelite")
    # What is left of its column.
    shape.turned([(0.022, 0.06), (0.022, 0.13), (0.0, 0.13)], 10, "iron")
    shape.save("real_steering_wheel", smooth=True)


def tyre():
    blank()
    material_of("rubber", RUBBER)
    material_of("steel", STEEL)
    material_of("iron", IRON)
    shape = Shape()
    shape.turned([(0.21, -0.07), (0.23, -0.095), (0.3, -0.1), (0.335, -0.075), (0.345, 0.0), (0.335, 0.075), (0.3, 0.1), (0.23, 0.095), (0.21, 0.07)], 28, "rubber")
    # Its tread: a groove every other step.
    for k in range(28):
        a = math.tau * (k + 0.5) / 28
        out, along = Vector((math.cos(a), 0.0, math.sin(a))), Vector((-math.sin(a), 0.0, math.cos(a))) * 0.016
        at = [out * 0.352 + along * s + Vector((0.0, y, 0.0)) for s, y in ((-1, -0.06), (1, -0.06), (1, 0.06), (-1, 0.06))]
        shape.face(at, "iron")
        for i in range(4):
            shape.face([at[i], at[(i + 1) % 4], at[(i + 1) % 4] - out * 0.03, at[i] - out * 0.03], "iron")
    shape.turned([(0.21, -0.07), (0.19, -0.075), (0.18, -0.03), (0.11, -0.02), (0.085, -0.045), (0.0, -0.045)], 28, "steel")
    shape.turned([(0.21, 0.07), (0.18, 0.05), (0.0, 0.03)], 28, "iron")
    for k in range(5):
        a = math.tau * k / 5
        c, s = 0.14 * math.cos(a), 0.14 * math.sin(a)
        shape.slab([(c + 0.018 * math.cos(math.tau * j / 6), s + 0.018 * math.sin(math.tau * j / 6)) for j in range(6)], None, -0.04, -0.02, "iron", "iron")
    shape.save("real_tyre", smooth=True)


def jacket():
    blank()
    for name, colour in (("cloth", CLOTH), ("seam", SEAM), ("stripe", STRIPE), ("iron", IRON)):
        material_of(name, colour)
    shape = Shape()

    def quad(points, near, far, material):
        shape.slab(points, None, near, far, material, material)

    # The back of it to the wall, its two flaps ajar, the lining dark between them; it hangs by the loop.
    quad([(-0.21, 0.0), (0.21, 0.0), (0.2, 0.42), (0.23, 0.6), (0.08, 0.68), (-0.08, 0.68), (-0.23, 0.6), (-0.2, 0.42)], 0.0, 0.05, "seam")
    flaps = [[(-0.225, -0.01), (-0.035, -0.02), (-0.03, 0.5), (-0.085, 0.69), (-0.235, 0.61), (-0.205, 0.42)]]
    flaps.append([(-x, z + 0.004) for x, z in reversed(flaps[0])])
    for flap in flaps:
        quad(flap, -0.05, 0.0, "cloth")
    arms = [[(-0.235, 0.61), (-0.355, 0.12), (-0.335, 0.05), (-0.235, 0.045), (-0.21, 0.1), (-0.195, 0.42)]]
    arms.append([(0.235, 0.61), (0.195, 0.42), (0.225, 0.06), (0.25, 0.0), (0.35, 0.01), (0.365, 0.08)])
    for arm in arms:
        quad(arm, -0.03, 0.055, "cloth")
    # The collar up at its back and turned down in front.
    quad([(-0.1, 0.66), (0.1, 0.66), (0.085, 0.74), (-0.085, 0.74)], 0.0, 0.05, "cloth")
    quad([(-0.105, 0.72), (-0.15, 0.62), (-0.06, 0.56), (-0.045, 0.7)], -0.07, -0.02, "cloth")
    quad([(0.105, 0.72), (0.045, 0.7), (0.06, 0.56), (0.15, 0.62)], -0.07, -0.02, "cloth")
    # The bright bands: two round the body, two on each arm.
    for z in (0.12, 0.34):
        quad([(-0.222, z), (-0.034, z), (-0.034, z + 0.055), (-0.218, z + 0.055)], -0.056, -0.04, "stripe")
        quad([(0.034, z), (0.222, z), (0.218, z + 0.055), (0.034, z + 0.055)], -0.056, -0.04, "stripe")
    for a, b in (((-0.356, 0.155), (-0.206, 0.17)), ((-0.322, 0.3), (-0.2, 0.31)), ((0.224, 0.14), (0.358, 0.125)), ((0.206, 0.3), (0.324, 0.29))):
        quad([a, b, (b[0], b[1] + 0.05), (a[0] + (0.01 if a[0] < 0.0 else 0.0), a[1] + 0.05)], -0.037, 0.06, "stripe")
    # The pockets' flaps.
    for x in (-0.185, 0.065):
        quad([(x, 0.225), (x + 0.12, 0.225), (x + 0.12, 0.275), (x, 0.275)], -0.06, -0.045, "seam")
    shape.save("real_jacket")


def notebook():
    blank()
    path = os.path.join(PROPS, "real_notebook", "pages.png")
    picture = bpy.data.images.load(path)
    material_of("pages", image=picture)
    material_of("paper", PAPER)
    material_of("cover", COVER)
    material_of("pencil", (0.42, 0.33, 0.13))
    shape = Shape()
    # Lying open: x along the spread, its lower edge to -Y; the leaves rise a little to the fold.
    line = [(-0.19, 0.012), (-0.1, 0.022), (-0.03, 0.028), (0.0, 0.016), (0.03, 0.028), (0.1, 0.022), (0.19, 0.012)]
    for (x, z), (u, w) in zip(line, line[1:]):
        shape.face([(x, -0.13, z), (u, -0.13, w), (u, 0.13, w), (x, 0.13, z)], "pages",
                   [((x + 0.19) / 0.38, 0.0), ((u + 0.19) / 0.38, 0.0), ((u + 0.19) / 0.38, 1.0), ((x + 0.19) / 0.38, 1.0)])
        shape.face([(x, -0.13, 0.006), (u, -0.13, 0.006), (u, -0.13, w), (x, -0.13, z)], "paper")
        shape.face([(u, 0.13, 0.006), (x, 0.13, 0.006), (x, 0.13, z), (u, 0.13, w)], "paper")
    for x in (-0.19, 0.19):
        shape.face([(x, -0.13, 0.006), (x, 0.13, 0.006), (x, 0.13, 0.012), (x, -0.13, 0.012)], "paper")
    shape.slab([(-0.2, 0.0), (0.2, 0.0), (0.2, 0.006), (-0.2, 0.006)], None, -0.14, 0.14, "cover", "cover")
    shape.tube([(0.05, -0.08, 0.034), (0.15, 0.03, 0.026)], 0.006, 6, "pencil")
    shape.save("real_notebook")


MADE = {
    "real_van_door": van_door, "real_van_front": van_front, "real_steering_wheel": steering_wheel,
    "real_tyre": tyre, "real_jacket": jacket, "real_notebook": notebook,
}
for wanted in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or list(MADE):
    MADE[wanted]()
