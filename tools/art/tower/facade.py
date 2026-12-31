"""The house from the street, and the ground under it: the wall, its lit windows' mask, the lit roof, the earth.

blender -b --factory-startup -P tools/art/tower/facade.py -- <pixels a metre> <samples> facade|windows|roof|ground
"""

import math
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import places  # noqa: E402 - beside this file
from scene import beam, box, camera, emat, light, mat, prop, render, reset, sag  # noqa: E402

a = sys.argv[sys.argv.index("--") + 1 :]
PPM = float(a[0])
SPP = int(a[1])
parts = a[2]
s = reset(spp=SPP)
random.seed(11)
S = places.SLAB
AMB = (1, 0.50, 0.13)
EAM = (1, 0.34, 0.045)
COLD = (0.82, 0.89, 1.0)
st = mat("fst", (0.098, 0.105, 0.118), 0.8, noise=0.6, bump=0.8)
pil = mat("fpil", (0.138, 0.147, 0.163), 0.72, noise=0.9, bump=0.6)
cor = mat("fcor", (0.18, 0.191, 0.208), 0.7, noise=1.1, bump=0.5)
dk = mat("fdk", (0.014, 0.017, 0.024), 0.7)
steel = mat("fsteel", (0.10, 0.11, 0.135), 0.5, 0.5)
wire_m = mat("fw", (0.02, 0.022, 0.03), 0.6)
lit = emat("flit", EAM, 0.85)
dim = emat("fdim", EAM, 0.16)
neon = emat("fneon", EAM, 1.5)


def uneven(m, es):
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = 1.3
    n.inputs["Detail"].default_value = 3
    g = nt.nodes.new("ShaderNodeNewGeometry")
    r = nt.nodes.new("ShaderNodeMapRange")
    r.inputs[1].default_value = 0.35
    r.inputs[2].default_value = 0.68
    r.inputs[3].default_value = es * 0.18
    r.inputs[4].default_value = es
    nt.links.new(g.outputs["Position"], n.inputs["Vector"])
    nt.links.new(n.outputs["Fac"], r.inputs[0])
    nt.links.new(r.outputs[0], b.inputs["Emission Strength"])


WIN = parts == "windows"
slit = dk
if WIN:
    lit = emat("w1", (1, 1, 1), 1.0)
    slit = lit
    dim = neon = dk
else:
    uneven(lit, 0.62)
    uneven(dim, 0.10)


def antenna(x, z, h, n=2):
    beam((x, 0.7, z), (x, 0.7, z + h), 0.06, steel)
    for i in range(n):
        s = (-1) ** i
        zz = z + h * (0.42 + 0.2 * i)
        left = x + 0.13 if s > 0 else x - 0.35
        box(left, left + 0.22, 0.45, 0.75, zz, zz + h * 0.34, steel)
    beam((x + 0.3, 0.7, z), (x + 0.3, 0.7, z + h * 0.6), 0.03, steel)
    beam((x - 0.25, 0.7, z + h * 0.38), (x + 0.3, 0.7, z + h * 0.38), 0.03, steel)


TI = [(-S, 7, 17, "1"), (7, 15.4, 13.5, "2"), (15.4, 22.8, 12, "3"), (22.8, 31.4, 10, "4")]


def window(x, z, w, h, p, bars=2, board=False, arch=False):
    r = random.random()
    m = lit if r < p else dim if r < p * 2 else dk
    box(x - w / 2 - 0.10, x + w / 2 + 0.10, -0.10, 0.02, z - 0.10, z + h + 0.10, cor)
    box(x - w / 2, x + w / 2, -0.13, -0.04, z, z + h, m)
    if arch:
        for q, rr, yy, mm in ((0, w / 2 + 0.10, -0.10, cor), (1, w / 2, -0.127, m)):
            bpy.ops.mesh.primitive_cylinder_add(
                vertices=28, radius=rr, depth=0.08, location=(x, yy + 0.04, z + h), rotation=(math.pi / 2, 0, 0)
            )
            bpy.context.object.data.materials.append(mm)
    for i in range(1, bars):
        xx = x - w / 2 + w * i / bars
        box(xx - 0.03, xx + 0.03, -0.16, -0.12, z, z + h + (w / 2 * 0.8 if arch else 0), steel)
    box(x - w / 2, x + w / 2, -0.16, -0.12, z + h * 0.62, z + h * 0.62 + 0.05, steel)
    if board:
        for j in range(3):
            o = box(-w * 0.62, w * 0.62, -0.03, 0.03, -0.09, 0.09, pil)
            o.location = (x, -0.2, z + h * (0.25 + 0.27 * j))
            o.rotation_euler = (0, random.uniform(-0.2, 0.2), 0)


def turret(x, z, h, w):
    box(x - w / 2, x + w / 2, 0.2, 0.2 + w, z, z + h * 0.55, pil)
    box(x - w / 2 - 0.1, x + w / 2 + 0.1, 0.1, 0.3 + w, z + h * 0.55, z + h * 0.6, cor)
    box(x - w * 0.32, x + w * 0.32, 0.3, 0.3 + w * 0.7, z + h * 0.6, z + h * 0.78, pil)
    bpy.ops.mesh.primitive_cone_add(
        vertices=8, radius1=w * 0.34, radius2=0, depth=h * 0.3, location=(x, 0.6, z + h * 0.92)
    )
    bpy.context.object.data.materials.append(cor)


def mast(x, z, h, dish=True):
    beam((x, 0.8, z), (x, 0.8, z + h), 0.05, steel)
    for q in (0.55, 0.75, 0.9):
        beam((x - 0.35 * (1.2 - q), 0.8, z + h * q), (x + 0.35 * (1.2 - q), 0.8, z + h * q), 0.03, steel)
    box(x - 0.16, x + 0.16, 0.6, 0.9, z + h * 0.3, z + h * 0.62, steel)
    if dish:
        bpy.ops.mesh.primitive_uv_sphere_add(
            segments=16, ring_count=8, radius=0.42, location=(x + 0.42, 0.7, z + h * 0.42)
        )
        o = bpy.context.object
        o.scale = (1, 0.35, 1)
        o.data.materials.append(pil)


if parts in ("facade", "roof", "windows"):
    for z0, z1, hw, n in TI:
        box(-hw, hw, 0, 3, z0, z1, st)
        # the cornice and the plinth
        box(-hw - 0.35, hw + 0.35, -0.55, 3, z1 - 0.45, z1, cor)
        box(-hw - 0.2, hw + 0.2, -0.35, 3, z1 - 0.72, z1 - 0.45, pil)
        box(-hw - 0.15, hw + 0.15, -0.25, 3, z0, z0 + S + (0.68 if n == "1" else 0.25), pil)
        k = int(hw * 2 / 0.55)
        for i in range(k):
            x = -hw + (i + 0.5) * 2 * hw / k
            box(x - 0.11, x + 0.11, -0.42, 0, z1 - 0.72, z1 - 0.5, cor)
        bay = {"1": 2.43, "2": 3.0, "3": 1.56, "4": 2.5}[n]
        m = round(2 * hw / bay)
        bw = 2 * hw / m
        for i in range(m + 1):
            x = -hw + i * bw
            w = {"1": 0.26, "2": 0.42, "3": 0.2, "4": 0.4}[n]
            x = max(-hw + w / 2, min(hw - w / 2, x))
            box(x - w / 2, x + w / 2, -0.3 if n != "1" else -0.2, 0, z0 + S + 0.25, z1 - 0.72, pil)
        PW = 1 if WIN else -1
        st0 = random.getstate()
        random.seed("g" + n)
        # ribs, plates and seams of the wall: small things that keep it from reading as a toy
        for i in range(m):
            x = -hw + (i + 0.5) * bw
            e = {"1": 0.82, "2": 1.2, "3": 0.0, "4": 0.98}[n]
            if e:
                for sx in (-1, 1):
                    box(x + sx * e - 0.05, x + sx * e + 0.05, -0.13, 0, z0 + S + 0.7, z1 - 0.72, cor)
            if n in "24":
                for j in range(4):
                    box(x - e, x + e, -0.05, 0, z0 + S + 0.9 + j * 2.0, z0 + S + 0.96 + j * 2.0, pil)
        for i in range({"1": 70, "2": 46, "3": 46, "4": 34}[n]):
            w = random.uniform(0.25, 1.0)
            h = random.uniform(0.2, 0.9)
            x = random.uniform(-hw + 0.4, hw - 0.4 - w)
            z = random.uniform(z0 + 0.9, z1 - 1.7)
            box(x, x + w, -0.035 - random.random() * 0.04, 0, z, z + h, random.choice((pil, st, steel)))
        for i in range(int(hw * 1.6)):
            x = random.uniform(-hw + 0.3, hw - 0.3)
            z = z1 - 0.72 - random.uniform(0.6, 2.6)
            beam((x, -0.2, z1 - 0.7), (x, -0.2, z), 0.035, steel, 5)
        if n == "1":
            for i in range(m):
                x = -hw + (i + 0.5) * bw
                box(x - 0.72, x + 0.72, -0.31, -0.2, 0.06, 0.60, cor)
                box(x - 0.6, x + 0.6, -0.335, -0.3, 0.13, 0.53, slit)
                for j in range(1, 4):
                    box(x - 0.6 + j * 0.3 - 0.02, x - 0.6 + j * 0.3 + 0.02, -0.36, -0.33, 0.13, 0.53, steel)
        random.setstate(st0)
        for i in range(m):
            x = -hw + (i + 0.5) * bw
            b = z0 + S + 0.35
            if n == "1":
                for j in range(2):
                    if random.random() < 0.9:
                        window(
                            x + random.uniform(-0.06, 0.06),
                            b + 0.55 + j * 2.85,
                            1.05,
                            1.55,
                            PW,
                            2,
                            random.random() < 0.28,
                        )
            if n == "2":
                window(x, b + 0.55, 1.9, 5.0, PW, 4)
            if n == "3":
                for j in range(4):
                    window(x, b + 0.2 + j * 1.5, 0.8, 1.0, PW, 2)
            if n == "4":
                window(x, b + 0.6, 1.35, 4.3, PW, 2, arch=True)
        # the middle bay stands out, a crest over it
        c = hw * 0.34
        for sx in (-1, 1):
            x = sx * c
            box(x - 0.34, x + 0.34, -0.75, 0, z0, z1 + 0.9, pil)
            box(x - 0.5, x + 0.5, -0.95, 0.2, z1 + 0.9, z1 + 1.15, cor)
            box(x - 0.2, x + 0.2, -0.7, 0.1, z1 + 1.15, z1 + 1.9, pil)
        box(-c, c, -0.8, 0.1, z1 - 0.45, z1 + 0.5, cor)
        box(-c * 0.5, c * 0.5, -0.85, 0.1, z1 + 0.5, z1 + 0.95, pil)
        if n != "1":
            bpy.ops.mesh.primitive_torus_add(
                major_radius=0.62, minor_radius=0.12, location=(0, -0.95, z1 + 0.45), rotation=(math.pi / 2, 0, 0)
            )
            bpy.context.object.data.materials.append(cor)
            bpy.ops.mesh.primitive_cylinder_add(
                vertices=6, radius=0.4, depth=0.2, location=(0, -0.95, z1 + 0.45), rotation=(math.pi / 2, 0, 0)
            )
            bpy.context.object.data.materials.append(pil)
        # what the machine's time hung on it: boxes, dishes, bundles of cable
        random.seed(n)
        for i in range({"1": 13, "2": 9, "3": 12, "4": 5}[n]):
            x = random.uniform(-hw + 1, hw - 1)
            z = random.uniform(z0 + 1.2, z1 - 1.6)
            w = random.uniform(0.35, 0.7)
            box(x - w / 2, x + w / 2, -0.55, -0.15, z, z + w * 0.75, steel)
            beam((x, -0.4, z), (x + random.uniform(-0.2, 0.2), -0.4, z - random.uniform(0.6, 2.2)), 0.03, wire_m, 5)
            if i % 4 == 0:
                box(x - w * 0.3, x - w * 0.1, -0.57, -0.55, z + w * 0.3, z + w * 0.4, neon)
        for i in range({"1": 7, "2": 6, "3": 5, "4": 4}[n]):
            x = random.uniform(-hw + 1, hw - 4)
            zz = random.uniform(z0 + 2.5, z1 - 0.9)
            for j in range(3):
                sag(
                    (x, -0.5, zz - j * 0.07),
                    (x + random.uniform(2.5, 5), -0.5, zz + random.uniform(-0.8, 0.8) - j * 0.07),
                    random.uniform(0.3, 0.8),
                    0.028,
                    wire_m,
                )
        for i in range({"1": 2, "2": 2, "3": 2, "4": 1}[n]):
            x = random.choice((-1, 1)) * random.uniform(hw * 0.45, hw - 1.2)
            z = random.uniform(z0 + 2, z1 - 2)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, radius=0.55, location=(x, -0.7, z))
            o = bpy.context.object
            o.scale = (1, 0.4, 1)
            o.data.materials.append(cor)
        # pipes and cables over the old stone
        for x in ((-hw + 1.9, hw - 3.4) if n in "12" else (hw - 1.2,)):
            beam((x, -0.45, z0 + S), (x, -0.45, z1 - 0.7), 0.10, steel, 8)
            beam((x + 0.28, -0.42, z0 + S), (x + 0.28, -0.42, z1 - 2.2), 0.06, steel, 6)
    # the door of the ground floor
    box(-2.1, 2.1, -0.8, 0, -0.2, 4.0, pil)
    box(-1.35, 1.35, -0.95, -0.7, -0.05, 3.1, dk)
    box(-2.4, 2.4, -1.0, 0, 4.0, 4.4, cor)
    for j in range(3):
        box(-2.6 - j * 0.35, 2.6 + j * 0.35, -1.2 - j * 0.4, 0, -0.05 - j * 0.18 - 0.18, -0.05 - j * 0.18, cor)
    box(-0.25, 0.25, -1.0, -0.94, 3.4, 3.7, neon)
    # neon lines down the pilasters, as in the prologue's tower
    for x, z, h in ((-10.6, 9.2, 3.6), (7.1, 17.0, 3.2), (3.75, 25.0, 3.4), (12.2, 1.6, 2.4)):
        box(x - 0.05, x + 0.05, -0.36, -0.3, z, z + h, neon)
    # turrets, masts, cables on the steps
    for hw, z, h in ((17, 7, 5.6), (15.2, 7, 3.4), (13.5, 15.4, 4.2), (12, 22.8, 4.6)):
        for sx in (-1, 1):
            turret(sx * (hw - 0.75), z, h, 1.35 if hw in (17, 12) else 1.0)
    for x, z, h in ((-14.3, 7, 6.0), (14.4, 7, 4.6), (-12.5, 15.4, 3.0)):
        mast(x, z, h)
    for x, z, h, q in (
        (-15.6, 7, 3.6, 2),
        (15.3, 7, 5.2, 3),
        (13.9, 7, 3.0, 2),
        (-13.0, 15.4, 4.4, 3),
        (12.9, 15.4, 3.4, 2),
        (12.45, 15.4, 5.4, 2),
        (-11.3, 22.8, 3.2, 2),
        (-10.6, 22.8, 5.0, 3),
        (11.0, 22.8, 4.2, 3),
        (5.0, 38.2, 3.2, 2),
        (-4.9, 38.2, 2.4, 2),
        (3.8, 42.6, 2.4, 2),
        (-3.7, 42.6, 1.8, 2),
        (9.2, 31.95, 3.0, 2),
    ):
        antenna(x, z, h, q)
    sag((-16.2, 0.5, 11.6), (-12.9, 0.5, 17.6), 0.9, 0.05, wire_m)
    sag((16.2, 0.5, 11.6), (12.9, 0.5, 17.6), 0.9, 0.05, wire_m)
    sag((-16.2, 0.5, 11.3), (-12.9, 0.5, 17.3), 1.2, 0.04, wire_m)
    sag((11.4, 0.7, 26.0), (9.6, 0.7, 31.6), 0.5, 0.04, wire_m)
    sag((-11.4, 0.7, 26.0), (-9.6, 0.7, 31.6), 0.5, 0.04, wire_m)
    # the roof: the parapet, the way out, the masts, the crown and the spire
    R = 31.95
    box(-10, 10, 0, 6, 31.4, R, st)
    for sx in (-1, 1):
        box(sx * 9.6 - 0.4, sx * 9.6 + 0.4, -0.1, 0.5, R, R + 1.0, pil)
    box(-9.75, -6.1, 0.6, 4, R, R + 3.0, st)
    box(-9.95, -5.9, 0.4, 4, R + 3.0, R + 3.25, cor)
    box(-7.6, -6.35, 0.52, 0.62, R, R + 2.35, dk)
    for x0_, x1_ in ((-5.4, -2.2), (4.4, 9.2)):
        for i in range(int((x1_ - x0_) / 0.55)):
            beam((x0_ + i * 0.55, 0.1, R), (x0_ + i * 0.55, 0.1, R + 0.8), 0.05, steel)
        beam((x0_, 0.1, R + 0.8), (x1_, 0.1, R + 0.8), 0.05, steel)
    for hw, z0, z1 in ((4.6, R, 38.2), (3.4, 38.2, 42.6), (2.0, 42.6, 45.4)):
        box(-hw, hw, 1.2, 5, z0, z1, st)
        box(-hw - 0.3, hw + 0.3, 0.9, 5, z1 - 0.4, z1, cor)
        k = max(4, int(hw * 1.7))
        for i in range(k + 1):
            x = -hw + i * 2 * hw / k
            x = max(-hw + 0.16, min(hw - 0.16, x))
            box(x - 0.16, x + 0.16, 0.95, 1.2, z0, z1 - 0.4, pil)
        for i in range(k):
            x = -hw + (i + 0.5) * 2 * hw / k
            box(
                x - 0.27,
                x + 0.27,
                1.12,
                1.2,
                z0 + (2.6 if hw == 4.6 else 0.7),
                z1 - 0.9,
                dim if random.random() < 0.25 else dk,
            )
    for sx in (-1, 1):
        turret(sx * 4.2, 38.2, 3.6, 0.9)
        turret(sx * 3.0, 42.6, 2.6, 0.65)
        turret(sx * 1.75, 45.4, 1.5, 0.4)
    box(-1.2, 1.2, 1.6, 4, 45.4, 46.6, pil)
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.95, radius2=0.05, depth=10.4, location=(0, 2.6, 51.6))
    bpy.context.object.data.materials.append(cor)
    box(-0.04, 0.04, 2.5, 2.7, 56.6, 57.6, steel)
    mast(6.4, R, 5.0, True)
    mast(8.8, R, 3.8, True)
    mast(-5.3, R, 4.4, False)
    prop("radio_dish", 7.6, 1.0, R, h=1.6)
    # the core at the spire's foot
    prop("house_ai_terminal", 0, 0.9, R + 0.1, h=1.9)
    prop("server_cabinet", -1.5, 0.9, R, h=2.1)
    prop("server_cabinet", 1.5, 0.9, R, h=2.1)
    s.world.node_tree.nodes["Background"].inputs[1].default_value = 0.045
    light(
        "SUN", (0, 0, 0), 1.15, (0.66, 0.76, 0.92), 0.12, (math.radians(52), math.radians(-58), 0), on=False
    )  # grazing, from the left: the relief reads
    light("AREA", (34, -26, 30), 1500, (0.60, 0.72, 0.92), 14, (math.radians(62), 0, math.radians(52)), on=False)
    for z, w in ((38.6, 3.0), (42.9, 1.8), (46.8, 0.9)):
        for sx in (-1, 1):
            light("AREA", (sx * w * 0.7, -0.2, z), 16, (1, 0.62, 0.28), 0.8, (math.radians(160), 0, 0), on=False)
if parts == "facade":
    camera(places.FACADE, PPM)
    render("facade")
if WIN:
    for l in bpy.data.objects:
        if l.type == "LIGHT":
            l.hide_render = True
    s.world.node_tree.nodes["Background"].inputs[1].default_value = 0
    camera(places.FACADE, PPM)
    render("windows")
if parts == "roof":
    for x, h in ((6.4, 5.0), (8.8, 3.8), (-5.3, 4.4)):
        box(x - 0.09, x + 0.09, 0.55, 0.75, R + h, R + h + 0.18, neon)
        light("POINT", (x, 0.2, R + h + 0.1), 26, AMB, 0.1)
    light("POINT", (0, -0.2, R + 1.5), 120, AMB, 0.3)
    light("AREA", (0, -1.5, R + 0.3), 160, (0.80, 0.88, 1), 7, (math.radians(150), 0, 0))
    light("POINT", (-6.0, 0.0, R + 2.2), 45, COLD, 0.1)
    box(-6.35, -6.1, 0.35, 0.5, R + 2.45, R + 2.65, emat("fl", COLD, 14))
    light("SPOT", (-3.2, -1.5, R + 1), 3800, COLD, 0.2, (math.radians(172), 0, 0), 34, 0.6)
    light("SPOT", (3.2, -1.5, R + 1), 3800, COLD, 0.2, (math.radians(172), 0, 0), 34, 0.6)
    camera(places.ROOF_LIT, PPM)
    render("roof")
if parts == "ground":
    d = mat("dirt", (0.085, 0.088, 0.098), 0.95, noise=0.45, bump=1.0)
    fnd = mat("fnd", (0.17, 0.185, 0.215), 0.9, noise=0.7, bump=0.5)
    box(-60, 60, 0.5, 6, -16, -0.35, d)
    box(-60, 60, -0.2, 6, -0.35, 0, mat("pave", (0.13, 0.14, 0.165), 0.6, noise=0.5, bump=0.3))
    random.seed(4)
    for i in range(260):
        x = random.uniform(-58, 58)
        z = random.uniform(-15.5, -1)
        r = random.uniform(0.12, 0.5)
        bpy.ops.mesh.primitive_ico_sphere_add(
            subdivisions=1, radius=r, location=(x, 0.5, z), rotation=(random.random() * 3, random.random() * 3, 0)
        )
        bpy.context.object.scale = (1.3, 0.5, 0.8)
        bpy.context.object.data.materials.append(fnd if i % 3 else d)
    for x in range(-16, 17, 4):
        box(x - 0.35, x + 0.35, 0.1, 1, -13.5, -7.05, fnd)
        box(x - 0.6, x + 0.6, 0.05, 1, -13.9, -13.5, fnd)
    box(-17.6, -17, 0.0, 1, -7.6, -0.35, fnd)
    box(17, 17.6, 0.0, 1, -7.6, -0.35, fnd)
    box(-17.6, 17.6, 0.0, 1, -7.6, -7.05, fnd)
    for z, r, x0, x1 in (
        (-2.6, 0.32, -60, -17.6),
        (-3.5, 0.16, -60, -17.6),
        (-3.0, 0.28, 17.6, 60),
        (-10.4, 0.5, -60, 60),
    ):
        beam((x0, 0.2, z), (x1, 0.2, z), r, steel, 14)
    for x in (-52, -41, -30, -22, 24, 33, 45, 55):
        beam((x, 0.2, -2.6 if x < 0 else -3.0), (x + 0.5, 0.2, -2.6 if x < 0 else -3.0), 0.44, pil, 14)
    # a cable tunnel to the next house
    for sx in (-1, 1):
        xx = (17.6, 60) if sx > 0 else (-60, -17.6)
        box(xx[0], xx[1], 0.35, 0.6, -6.7, -4.9, dk)
        box(xx[0], xx[1], 0.1, 0.6, -6.95, -6.7, fnd)
        box(xx[0], xx[1], 0.1, 0.6, -4.9, -4.65, fnd)
        for i in range(3):
            beam((xx[0], 0.3, -5.2 - i * 0.22), (xx[1], 0.3, -5.2 - i * 0.22), 0.07, steel, 8)
        for x in range(int(xx[0]), int(xx[1]), 7):
            box(x, x + 0.25, 0.2, 0.34, -5.05, -4.98, neon)
            light("POINT", (x, -0.2, -5.4), 9, AMB, 0.2)
    light("AREA", (0, -20, 14), 6500, (0.62, 0.72, 0.92), 40, (math.radians(55), 0, 0), on=False)
    # drawn over 104 m, laid over the 120 m of places.GROUND: the earth of the approved mock-up
    camera((-52, 52, *places.GROUND[2:]), PPM)
    render("ground")
