"""What the Blender scenes of the house share: the section camera, materials, boxes, beams, the game's props, lights.

Blender runs facade.py and tiers.py on it (see build.py); nothing here is for the game itself.
"""

import ctypes
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import places  # noqa: E402 - beside this file

PROPS = os.path.join(places.ROOT, "game", "art", "props")
RENDERS = os.path.join(places.WORK, "render")
IDLE = 0x00000040


def yield_to_the_player():
    """Below every program of the desk: a render takes minutes and all the cores it may."""
    if os.name != "nt":
        return
    kernel = ctypes.windll.kernel32
    kernel.GetCurrentProcess.restype = ctypes.c_void_p
    kernel.SetPriorityClass(ctypes.c_void_p(kernel.GetCurrentProcess()), IDLE)


def reset(threads=7, spp=48):
    yield_to_the_player()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.render.threads_mode = "FIXED"
    s.render.threads = threads
    s.cycles.samples = spp
    s.cycles.use_denoising = True
    s.cycles.denoiser = "OPENIMAGEDENOISE"
    s.cycles.max_bounces = 4
    s.cycles.diffuse_bounces = 2
    s.cycles.glossy_bounces = 2
    s.cycles.sample_clamp_indirect = 3
    s.view_settings.view_transform = "Standard"
    s.render.film_transparent = True
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.30, 0.36, 0.48, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.10
    return s


def pixels(length):
    """A side of a picture: a multiple of 4, as the video card's blocks ask."""
    side = round(length)
    return side if side % 4 == 0 else round(length / 4) * 4


def camera(place, ppm):
    """The section's camera on a place (x0, x1, z0, z1): the plane y = 0 fills the picture to its edges."""
    x0, x1, z0, z1 = place
    s = bpy.context.scene
    width = x1 - x0
    h = (z1 - z0) * places.UP
    c = bpy.data.cameras.new("c")
    c.type = "ORTHO"
    c.clip_end = 400
    s.render.resolution_x = pixels(width * ppm)
    s.render.resolution_y = pixels(h * ppm)
    if round(h * ppm) != s.render.resolution_y:
        # the side rounded to 4: the pixel a hair off the square, the picture's edges still the place's
        ratio = h / s.render.resolution_y / (width / s.render.resolution_x)
        s.render.pixel_aspect_y = max(1.0, ratio)
        s.render.pixel_aspect_x = max(1.0, 1.0 / ratio)
    s.render.resolution_percentage = 100
    c.sensor_fit = "HORIZONTAL"
    c.ortho_scale = width
    o = bpy.data.objects.new("c", c)
    s.collection.objects.link(o)
    s.camera = o
    o.rotation_euler = (math.pi / 2 - places.TILT, 0, 0)
    mid = Vector(((x0 + x1) / 2, 0, (z0 + z1) / 2))
    o.location = mid + Vector((0, -math.cos(places.TILT), math.sin(places.TILT))) * 100


_m = {}


def mat(name, col, rough=0.7, metal=0, emit=None, es=1.0, alpha=1.0, bump=0, noise=0):
    if name in _m:
        try:
            _m[name].name
            return _m[name]
        except ReferenceError:
            pass
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = es
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
    if noise:
        n = nt.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = noise
        n.inputs["Detail"].default_value = 8
        n.inputs["Roughness"].default_value = 0.65
        g = nt.nodes.new("ShaderNodeNewGeometry")
        nt.links.new(g.outputs["Position"], n.inputs["Vector"])
        r = nt.nodes.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = 0.35
        r.color_ramp.elements[1].position = 0.68
        r.color_ramp.elements[0].color = (*[c * 0.45 for c in col], 1)
        r.color_ramp.elements[1].color = (*[min(1, c * 1.35) for c in col], 1)
        nt.links.new(n.outputs["Fac"], r.inputs["Fac"])
        nt.links.new(r.outputs["Color"], b.inputs["Base Color"])
        if bump:
            bp = nt.nodes.new("ShaderNodeBump")
            bp.inputs["Strength"].default_value = bump
            bp.inputs["Distance"].default_value = 0.08
            nt.links.new(n.outputs["Fac"], bp.inputs["Height"])
            nt.links.new(bp.outputs["Normal"], b.inputs["Normal"])
    _m[name] = m
    return m


def box(x0, x1, y0, y1, z0, z1, m):
    v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = bpy.data.meshes.new("b")
    me.from_pydata(v, [], f)
    me.materials.append(m)
    me.validate()
    o = bpy.data.objects.new("b", me)
    bpy.context.scene.collection.objects.link(o)
    return o


def beam(p, q, r, m, sides=6):
    p = Vector(p)
    q = Vector(q)
    d = q - p
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=sides, radius=r, depth=d.length, location=(p + q) / 2, rotation=d.to_track_quat("Z", "Y").to_euler()
    )
    o = bpy.context.object
    o.data.materials.append(m)
    return o


def wire(pts, r, m):
    c = bpy.data.curves.new("w", "CURVE")
    c.dimensions = "3D"
    c.bevel_depth = r
    c.bevel_resolution = 1
    s = c.splines.new("POLY")
    s.points.add(len(pts) - 1)
    for p, q in zip(s.points, pts):
        p.co = (*q, 1)
    o = bpy.data.objects.new("w", c)
    c.materials.append(m)
    bpy.context.scene.collection.objects.link(o)
    return o


def sag(a, b, d, r, m, n=14):
    a = Vector(a)
    b = Vector(b)
    return wire([tuple(a.lerp(b, i / n) - Vector((0, 0, d * 4 * (i / n) * (1 - i / n)))) for i in range(n + 1)], r, m)


_c = {}
PROP_COLOUR = 0.45


def _grey(o, sat, val):
    for sl in o.material_slots:
        m = sl.material
        if not m or m.get("greyed"):
            continue
        m["greyed"] = 1
        if not m.use_nodes:
            continue
        nt = m.node_tree
        b = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if not b:
            continue
        inp = b.inputs["Base Color"]
        h = nt.nodes.new("ShaderNodeHueSaturation")
        h.inputs["Saturation"].default_value = sat
        h.inputs["Value"].default_value = val
        if inp.links:
            nt.links.new(inp.links[0].from_socket, h.inputs["Color"])
        else:
            h.inputs["Color"].default_value = inp.default_value
        nt.links.new(h.outputs["Color"], inp)
        for l in list(b.inputs["Metallic"].links):
            nt.links.remove(l)
        b.inputs["Metallic"].default_value = 0.15
        for l in list(b.inputs["Roughness"].links):
            nt.links.remove(l)
        b.inputs["Roughness"].default_value = 0.6


def prop(name, x, y, z, h=None, w=None, rot=0, val=1.0):
    """A prop of the game, greyed: its front to the camera (-y) at rot 0, it stands on z; h or w in metres."""
    key = name
    ok = False
    if key in _c:
        try:
            _c[key][0].name
            ok = True
        except ReferenceError:
            pass
    if not ok:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(PROPS, name, "model.glb"))
        new = [o for o in bpy.data.objects if o not in before]
        bpy.context.view_layer.update()
        ms = []
        for o in new:
            if o.type == "MESH":
                me = o.data
                me.transform(o.matrix_world)
                ms.append(me)
                _grey(o, PROP_COLOUR, val)
        for o in new:
            bpy.data.objects.remove(o)
        _c[key] = ms
    ms = _c[key]
    M = Matrix.Rotation(math.radians(rot), 4, "Z")
    pts = [M @ v.co for me in ms for v in me.vertices]
    lo = Vector((min(p[i] for p in pts) for i in range(3)))
    hi = Vector((max(p[i] for p in pts) for i in range(3)))
    s = (h / (hi.z - lo.z)) if h else w / (hi.x - lo.x)
    T = (
        Matrix.Translation(Vector((x, y, z)))
        @ Matrix.Scale(s, 4)
        @ Matrix.Translation(Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
        @ M
    )
    for me in ms:
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        o.matrix_world = T


LIGHTS = []


def light(kind, loc, e, col=(1, 1, 1), size=0.3, rot=(0, 0, 0), angle=60, blend=0.5, on=True):
    l = bpy.data.lights.new("l", kind)
    l.energy = e
    l.color = col
    if kind == "AREA":
        l.size = size
    elif kind == "SPOT":
        l.spot_size = math.radians(angle)
        l.spot_blend = blend
        l.shadow_soft_size = size
    else:
        l.shadow_soft_size = size
    o = bpy.data.objects.new("l", l)
    o.location = loc
    o.rotation_euler = rot
    bpy.context.scene.collection.objects.link(o)
    if on:
        LIGHTS.append(o)
    return o


EMITS = []


def emat(name, col, es):
    m = mat(name, tuple(c * 0.3 for c in col), 0.5, 0, col, es)
    if (m, es) not in EMITS:
        EMITS.append((m, es))
    return m


def render(name):
    s = bpy.context.scene
    s.render.filepath = os.path.join(RENDERS, name + ".png")
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    bpy.ops.render.render(write_still=True)


def on_off(name, off_emit=0.22):
    """The tier twice: its lights on, then only what glows by itself."""
    render(name + "_on")
    for l in LIGHTS:
        l.hide_render = True
    for m, es in EMITS:
        m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = es * (
            off_emit if m.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value[2] < 0.5 else 0.006
        )
    render(name + "_off")
