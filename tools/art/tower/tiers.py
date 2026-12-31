"""The house cut open: one tier's rooms, with its lights on and off.

blender -b --factory-startup -P tools/art/tower/tiers.py -- b|1|2|3|4 <pixels a metre> <samples>
"""

import math
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import places  # noqa: E402 - beside this file
from scene import LIGHTS, beam, box, camera, emat, light, mat, on_off, prop, reset, sag, wire  # noqa: E402

a = sys.argv[sys.argv.index("--") + 1 :]
which = a[0]
PPM = float(a[1])
SPP = int(a[2])
SH = places.SHAFT
S = places.SLAB
D = 5.0
W = 0.45
AMB = (1, 0.50, 0.13)
EAM = (1, 0.36, 0.05)
COLD = (0.82, 0.89, 1.0)
WARM = (1, 0.60, 0.30)


def shell(z0, z1, hw, wall, floor, flights=4):
    cut = mat("cut", (0.30, 0.33, 0.39), 0.9)
    sm = mat("slab", (0.12, 0.13, 0.155), 0.9, noise=0.8, bump=0.4)
    w = mat("wall_" + which, wall, 0.85, noise=0.55, bump=0.5)
    f = mat("floor_" + which, floor, 0.35, noise=0.7)
    box(-hw, hw, D, D + 0.3, z0, z1, w)
    box(-hw, hw, 0, D, z0 - S, z0 - 0.02, sm)
    box(-hw + W, hw - W, 0, D, z0 - 0.02, z0, f)
    box(-hw, hw, 0.02, D, z1, z1 + S, sm)
    for s in (-1, 1):
        box(s * hw - (W if s > 0 else 0), s * hw + (0 if s > 0 else W), 0, D, z0, z1, sm)
        box(s * hw - (W if s > 0 else 0), s * hw + (0 if s > 0 else W), -0.03, 0, z0 - S, z1, cut)
    # the cut faces: the section's lines
    box(-hw, SH[0], -0.04, 0, z0 - S, z0, cut)
    box(SH[1], hw, -0.04, 0, z0 - S, z0, cut)
    # the shaft
    sw = mat("shaftw", (0.13, 0.145, 0.17), 0.9, noise=0.6, bump=0.4)
    st = mat("stair", (0.27, 0.30, 0.35), 0.7)
    box(SH[0] - 0.3, SH[0], 0, D, z0 - S, z1, sw)
    box(SH[1], SH[1] + 0.3, 1.7, D, z0 - S, z1, sw)
    box(SH[1], SH[1] + 0.3, 0, D, z0 + 2.9, z1, sw)
    box(SH[0] - 0.3, SH[0], -0.05, 0, z0 - S, z1, cut)
    box(SH[1], SH[1] + 0.3, -0.05, 0, z0 + 2.9, z1, cut)
    box(SH[0], SH[1], 2.6, 2.8, z0 - S, z1, sw)
    H = z1 + S - z0
    n = flights
    r = H / n
    for i in range(n):
        za = z0 + i * r
        zb = za + r
        ra = (SH[1] - 0.55, SH[0] + 0.55)
        xa, xb = ra if i % 2 == 0 else ra[::-1]
        k = 9
        for j in range(k):
            x0 = xa + (xb - xa) * j / k
            x1 = xa + (xb - xa) * (j + 1) / k
            z = za + (zb - za) * (j + 1) / k
            box(min(x0, x1), max(x0, x1), 0.1, 2.3, z - 0.16, z, st)
        beam((xa, 0.12, za - 0.1), (xb, 0.12, zb - 0.1), 0.07, st)
        beam((xa, 0.12, za + 1.0), (xb, 0.12, zb + 1.0), 0.03, st)
        e = SH[0] if xb < xa else SH[1]
        box(min(xb, e), max(xb, e), 0.1, 2.5, zb - 0.14, zb, st)
    for i in range(1, n, 2):
        z = z0 + i * r + 1.5
        m = emat("shl", COLD, 3)
        box(SH[0] + 0.06, SH[0] + 0.14, 1.0, 1.6, z, z + 0.35, m)
        light("POINT", (SH[0] + 0.5, 1.0, z), 16, COLD, 0.15)


def pool(x, y, z, e, ang=70, col=COLD, sz=0.12):
    return light("SPOT", (x, y, z), e, col, sz, (0, 0, 0), ang, 0.55)


def cone(x, y, za, zb, r, c=COLD):
    m = bpy.data.materials.get("cone")
    if not m:
        m = bpy.data.materials.new("cone")
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        o = nt.nodes.new("ShaderNodeOutputMaterial")
        mx = nt.nodes.new("ShaderNodeMixShader")
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        em = nt.nodes.new("ShaderNodeEmission")
        em.inputs[0].default_value = (*COLD, 1)
        em.inputs[1].default_value = 0.55
        tc = nt.nodes.new("ShaderNodeTexCoord")
        sp = nt.nodes.new("ShaderNodeSeparateXYZ")
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs[1].default_value = -0.5
        mr.inputs[2].default_value = 0.5
        mr.inputs[3].default_value = 0.0
        mr.inputs[4].default_value = 0.10
        lw = nt.nodes.new("ShaderNodeLayerWeight")
        lw.inputs[0].default_value = 0.5
        iv = nt.nodes.new("ShaderNodeMath")
        iv.operation = "SUBTRACT"
        iv.inputs[0].default_value = 1
        ml = nt.nodes.new("ShaderNodeMath")
        ml.operation = "MULTIPLY"
        nt.links.new(tc.outputs["Generated"], sp.inputs[0])
        mr.inputs[1].default_value = 0
        mr.inputs[2].default_value = 1
        nt.links.new(sp.outputs[2], mr.inputs[0])
        nt.links.new(lw.outputs[1], iv.inputs[1])
        nt.links.new(iv.outputs[0], ml.inputs[0])
        nt.links.new(mr.outputs[0], ml.inputs[1])
        nt.links.new(ml.outputs[0], mx.inputs[0])
        nt.links.new(tr.outputs[0], mx.inputs[1])
        nt.links.new(em.outputs[0], mx.inputs[2])
        nt.links.new(mx.outputs[0], o.inputs[0])
    bpy.ops.mesh.primitive_cone_add(
        vertices=40, radius1=r, radius2=0.2, depth=za - zb, end_fill_type="NOTHING", location=(x, y, (za + zb) / 2)
    )
    c_ = bpy.context.object
    c_.data.materials.append(m)
    c_.visible_shadow = False
    bpy.ops.object.shade_smooth()
    LIGHTS.append(c_)


def tube(x, y, z, l, e, col=COLD, tilt=0):
    m = emat("tube%.1f" % e, col, 14)
    o = box(-l / 2, l / 2, -0.05, 0.05, -0.05, 0.05, m)
    o.location = (x, y, z)
    o.rotation_euler = (0, tilt, 0)
    light("AREA", (x, y, z - 0.12), e, col, l * 0.7)


def screen(x, y, z, w, h, col=AMB, es=1.2, e=8, txt=True):
    ec = EAM if col == AMB else col
    m = emat("scr%s%.1f" % (ec, es), ec, es)
    fr = mat("frame", (0.05, 0.055, 0.065), 0.6)
    box(x - w / 2 - 0.08, x + w / 2 + 0.08, y, y + 0.12, z - 0.08, z + h + 0.08, fr)
    if txt:
        n = max(2, int(h / 0.14))
        random.seed(int(x * 31 + z * 7))
        for i in range(n):
            l = w * random.uniform(0.35, 0.95)
            zz = z + h * (i + 0.5) / n
            box(x - w / 2 + 0.03, x - w / 2 + 0.03 + l, y - 0.03, y, zz - h / n * 0.28, zz + h / n * 0.28, m)
    else:
        box(x - w / 2, x + w / 2, y - 0.03, y, z, z + h, m)
    if e:
        light("POINT", (x, y - 0.5, z + h / 2), e, col, 0.25)


z0, z1, hw = places.TIERS[which]
reset(spp=SPP)
random.seed(5)
wire_m = mat("wire", (0.03, 0.032, 0.04), 0.6)
steel = mat("steel", (0.22, 0.245, 0.29), 0.5, 0.5)
dark = mat("dark", (0.05, 0.055, 0.07), 0.8)
if which == "b":
    shell(z0, z1, hw, (0.17, 0.19, 0.22), (0.16, 0.175, 0.20))
    # pipes under the vault, cables
    for y, z, r in ((4.4, -1.1, 0.22), (4.2, -1.6, 0.14), (4.5, -2.0, 0.10)):
        beam((-16.5, y, z), (16.5, y, z), r, steel, 10)
    for i in range(9):
        sag((-15 + i * 3.6, 3.8, -1.0), (-11.6 + i * 3.6, 3.8, -1.0), 0.35, 0.05, wire_m)
    for x in (3.2,):
        box(x, x + 0.7, 3.4, 5, z0, z1, mat("col", (0.2, 0.22, 0.26), 0.9, noise=0.8, bump=0.4))
    # the three's own: the van with its light, the seat, the drip; the desk; the bench
    prop("van_clinic", 7.6, 2.6, z0, h=2.7)
    light("POINT", (8.6, 1.05, z0 + 2.0), 60, WARM, 0.1)
    prop("car_seat_bench", 11.9, 1.5, z0, h=1.25, rot=-20)
    prop("drip_stand", 13.2, 1.4, z0, h=2.2)
    prop("teacher_desk", -0.6, 2.0, z0, h=1.55)
    prop("chalkboard", -3.6, 3.4, z0, h=2.2)
    light("POINT", (-0.9, 1.0, z0 + 2.1), 170, WARM, 0.12)
    light("POINT", (12.3, 1.2, z0 + 3.2), 420, WARM, 0.15)
    light("AREA", (3, -6, z0 + 5), 210, WARM, 14, (math.radians(62), 0, 0))
    light("POINT", (5.2, 1.6, z0 + 3.4), 190, WARM, 0.15)
    box(5.1, 5.3, 1.55, 1.75, z0 + 3.75, z0 + 3.95, emat("bulb", (1, 0.62, 0.26), 2.2))
    beam((5.2, 1.65, z0 + 3.9), (5.2, 1.65, z1), 0.025, wire_m)
    light("POINT", (1.9, 1.3, z0 + 1.9), 70, WARM, 0.1)
    light("POINT", (-4.4, 2.6, z0 + 2.6), 60, WARM, 0.15)
    light("POINT", (15.2, 1.4, z0 + 3.0), 70, WARM, 0.15)
    box(12.2, 12.4, 1.25, 1.45, z0 + 3.45, z0 + 3.65, emat("bulb", (1, 0.62, 0.26), 2.2))
    beam((12.3, 1.35, z0 + 3.6), (12.3, 1.35, z1), 0.025, wire_m)
    prop("tire_stack", 15.2, 2.2, z0, h=1.6)
    prop("aug_workbench", 1.9, 2.3, z0, h=1.9)
    prop("server_cabinet", 4.9, 4.1, z0, h=2.6)
    prop("med_monitor", 10.4, 2.0, z0, h=1.5)
    prop("autoinjector_rack", 14.3, 4.4, z0 + 1.6, h=1.3)
    prop("teacher_cabinet", -5.0, 4.2, z0, h=2.4)
    prop("mattress", 5.0, 1.4, z0, h=0.35)
    prop("engine_generator", -13.6, 2.3, z0, h=2.1)
    prop("battery_bank", -15.6, 3.0, z0, h=1.6)
    prop("cable_trunk", -11.2, 4.0, z0 + 0.2, h=2.4)
    screen(-11.2, 3.3, z0 + 2.9, 0.7, 0.45, e=50)
    light("POINT", (-13.2, 0.7, z0 + 2.6), 150, AMB, 0.2)
    sag((-12.5, 1.6, z0 + 0.6), (-10, 1.2, z0 + 0.1), 0.2, 0.06, wire_m)
    sag((-5.6, 1, z0 + 0.05), (1.5, 1.0, z0 + 0.3), 0.0, 0.05, wire_m)
if which == "1":
    shell(z0, z1, hw, (0.19, 0.205, 0.225), (0.13, 0.14, 0.155))
    mid = 3.35
    cut = mat("cut", (0.30, 0.33, 0.39), 0.9)
    sm = mat("slab", (0.12, 0.13, 0.155), 0.9, noise=0.8, bump=0.4)
    br = mat("brick", (0.27, 0.285, 0.31), 0.95, noise=2.5, bump=0.6)

    def floor2(x0, x1):
        box(x0, x1, 0, D, mid, mid + 0.3, sm)
        box(x0, x1, -0.04, 0, mid, mid + 0.3, cut)

    floor2(-hw + W, SH[0] - 0.3)
    floor2(SH[1] + 0.3, 1.7)
    floor2(4.7, hw - W)  # a hole in the floor between
    for x, z, n in ((1.7, mid + 0.1, 5), (4.7, mid + 0.1, 5)):  # its torn rods
        for i in range(n):
            d = 1 if x < 3 else -1
            wire(
                [
                    (x, 0.3 + i * 0.8, z),
                    (x + d * 0.5, 0.3 + i * 0.8, z - 0.08 - i * 0.02),
                    (x + d * 0.8, 0.3 + i * 0.8, z - 0.35),
                ],
                0.025,
                steel,
            )
    # walls between the flats, each its own place
    for x, a_, b_ in (
        (-13.2, 0, mid),
        (-1.7, 0, mid),
        (8.6, 0, mid),
        (12.9, 0, mid),
        (-14.2, mid + 0.3, 7),
        (-2.9, mid + 0.3, 7),
        (6.6, mid + 0.3, 7),
        (10.4, mid + 0.3, 7),
        (13.7, mid + 0.3, 7),
    ):
        box(x, x + 0.22, 0, D, a_, b_, br)
        box(x, x + 0.22, -0.04, 0, a_, b_, cut)
    # doors, posters, pipes on the back walls
    for x, z in ((-11.6, 0), (0.3, 0), (10.8, 0), (-4.6, mid + 0.3), (8.6, mid + 0.3)):
        prop("door_communal_worn", x, 4.9, z, h=2.2)
    for x, z in ((14.9, 0), (-1.3, mid + 0.3)):
        prop("door_bricked", x, 4.9, z, h=2.2)
    beam((-16.4, 4.6, 2.9), (16.4, 4.6, 2.9), 0.09, steel)
    beam((-16.4, 4.6, 6.5), (16.4, 4.6, 6.5), 0.07, steel)
    beam((12.2, 4.5, 0), (12.2, 4.5, 7), 0.13, steel)
    # below: the kitchen, the junk hall, a workshop, a cot
    prop("stove_gas", -5.2, 3.4, 0, h=1.25)
    prop("fridge_old", -4.0, 3.5, 0, h=1.95, val=0.8)
    prop("sink_cabinet", -2.7, 3.6, 0, h=1.5)
    prop("table_communal", -3.7, 1.4, 0, h=1.0)
    prop("rubble_pile", 3.1, 2.0, 0, h=1.35)
    prop("cardboard_stack", 6.0, 2.6, 0, h=1.5)
    prop("robot_wreck", 7.6, 2.6, 0, h=1.7, rot=25)
    prop("tire_stack", -15.6, 3.4, 0, h=1.3)
    prop("electrical_panel", -12.6, 4.5, 1.0, h=1.2)
    prop("aug_workbench", 10.6, 2.2, 0, h=1.7)
    prop("aug_vending", 9.3, 3.6, 0, h=2.1)
    prop("pram", 15.0, 1.6, 0, h=1.1)
    prop("trash_bags", 13.9, 2.6, 0, h=1.0)
    # above
    u = mid + 0.3
    prop("bed", -15.6, 2.6, u, h=1.4)
    prop("wardrobe", -12.9, 3.8, u, h=2.1)
    prop("bicycle", -11.2, 2.2, u, h=1.2)
    prop("holo_tv", -4.9, 2.6, u, h=1.35)
    prop("chair", -3.7, 1.8, u, h=1.05, rot=-60)
    prop("bottles", -4.2, 1.2, u, h=0.3)
    prop("cot", -0.8, 1.8, u, h=0.65)
    prop("wardrobe", 0.9, 3.6, u, h=2.0)
    prop("rubble_pile", 5.6, 3.2, u, h=0.7)
    prop("cable_trunk", 7.6, 4.1, u, h=2.3)
    prop("moonshine_still", 9.4, 2.4, u, h=1.4)
    prop("radiator", 11.9, 4.2, u, h=0.9)
    prop("table_communal", 12.0, 1.8, u, h=1.0)
    prop("house_ai_terminal", 15.2, 4.4, u + 0.9, h=1.2)
    prop("trash_bags", 15.0, 2.6, u, h=0.6)
    for p, q, d in (
        ((-14, 3.0, 2.7), (-10, 3.0, 2.8), 0.25),
        ((-1.4, 2.5, 3.0), (3, 2.5, 3.1), 0.35),
        ((4.8, 2, 6.5), (10.2, 2, 6.4), 0.4),
        ((9, 3, 2.9), (12.7, 3, 2.8), 0.3),
        ((-2.6, 3, 6.5), (1.6, 3, 6.4), 0.3),
    ):
        sag(p, q, d, 0.035, wire_m)
    prop("pneumo_mail", -6.2, 4.6, 1.2, h=1.1)
    prop("mailboxes", 1.2, 4.6, 1.0, h=1.0)
    prop("chair_broken", -5.6, 1.2, 0, h=0.9)
    prop("bottles", -2.2, 1.2, 0, h=0.4)
    prop("bucket", 4.4, 1.4, 0, h=0.45)
    prop("cans", 5.4, 1.2, 0, h=0.35)
    prop("wall_monitor", 13.0, 4.5, u + 1.5, h=0.8)
    prop("toys_pile", -14.4, 1.4, u, h=0.45)
    prop("server_cabinet", 8.0, 2.2, u, h=1.9)
    prop("chair", 11.0, 1.4, u, h=1.0, rot=60)
    prop("basin", 2.0, 1.6, u, h=0.3)
    prop("vent_fan", 6.0, 4.6, u + 1.7, h=0.9)
    prop("drone_wreck", -13.6, 1.5, 0, h=0.55)
    # washing on a line over the hole
    sag((1.8, 1.6, 6.2), (6.5, 1.6, 6.3), 0.18, 0.02, wire_m)
    cl = mat("cloth", (0.33, 0.35, 0.39), 0.95)
    for i, (x, w, h) in enumerate(
        ((2.4, 0.6, 0.9), (3.2, 0.45, 1.2), (3.9, 0.7, 0.8), (4.8, 0.5, 1.0), (5.5, 0.6, 0.7))
    ):
        box(x, x + w, 1.58, 1.62, 6.02 - h, 6.05, cl)
    # its light: cheap tubes, each its own strength, one hangs by a wire
    tube(-3.4, 2.4, 3.0, 1.6, 95)
    tube(10.8, 2.3, 3.0, 1.4, 70)
    tube(-12.2, 2.4, 3.0, 1.2, 28)
    tube(3.3, 2.6, 6.2, 1.7, 60, tilt=0.32)
    tube(-15.8, 2.4, 6.6, 1.0, 22)
    tube(12.0, 2.3, 6.6, 1.5, 85)
    tube(-0.2, 2.5, 6.6, 1.2, 40)
    tube(-15.0, 2.3, 3.0, 1.2, 46)
    tube(15.0, 2.3, 3.0, 1.2, 40)
    tube(-12.0, 2.3, 6.6, 1.2, 44)
    tube(8.4, 2.3, 6.6, 1.1, 30)
    prop("bed", -15.9, 2.8, 0, h=1.35)
    prop("radiator", 14.6, 4.3, 0.1, h=0.9)
    light("AREA", (-12, -6, 5), 55, COLD, 9, (math.radians(62), 0, 0))
    screen(-4.9, 2.1, u + 0.45, 0.85, 0.62, e=34)
    screen(9.3, 3.0, 1.15, 0.5, 0.35, e=22)
    screen(15.2, 4.0, u + 1.35, 0.4, 0.3, e=16)
    screen(6.0, 4.7, 1.7, 0.9, 0.55, e=22)
    screen(-12.6, 4.1, 1.5, 0.4, 0.3, e=12)
    light("POINT", (0.9, 2.6, u + 1.2), 30, AMB, 0.1)
    light("AREA", (2, -6, 6), 150, COLD, 12, (math.radians(60), 0, 0))
    light("POINT", (3.2, 1.2, 2.4), 40, COLD, 0.2)
    light("POINT", (8.6, 1.4, u + 2.4), 26, AMB, 0.2)
    light("POINT", (-12.4, 1.4, u + 2.2), 18, COLD, 0.2)
if which == "2":
    shell(z0, z1, hw, (0.185, 0.205, 0.225), (0.20, 0.215, 0.235))
    # the trusses under the roof, the crane's bridge
    for y in (1.0, 4.2):
        beam((-5.9, y, z1 - 0.35), (hw - W, y, z1 - 0.35), 0.09, steel)
        beam((-5.9, y, z1 - 1.25), (hw - W, y, z1 - 1.25), 0.09, steel)
        n = 14
        x0, x1 = -5.9, hw - W
        for i in range(n):
            xa = x0 + (x1 - x0) * i / n
            xb = x0 + (x1 - x0) * (i + 1) / n
            beam((xa, y, z1 - 1.25 if i % 2 else z1 - 0.35), (xb, y, z1 - 0.35 if i % 2 else z1 - 1.25), 0.055, steel)
    crane = mat("crane", (0.30, 0.255, 0.13), 0.6, noise=1.2)
    box(-5.8, hw - W, 2.3, 2.8, z1 - 1.95, z1 - 1.45, crane)
    box(5.2, 7.4, 1.8, 3.3, z1 - 2.25, z1 - 1.4, crane)
    beam((6.3, 2.5, z1 - 2.2), (6.3, 2.5, z0 + 4.2), 0.04, wire_m)
    prop("crane_bridge", 6.3, 2.5, z0 + 2.55, h=2.0)
    # columns with plaster capitals, tall barred windows
    cm = mat("col2", (0.30, 0.325, 0.36), 0.8, noise=0.7, bump=0.3)
    for x in (-1.6, 3.5, 8.2, 12.3):
        beam((x, 4.4, z0), (x, 4.4, z1 - 1.3), 0.38, cm, 14)
        box(x - 0.6, x + 0.6, 3.8, 5, z1 - 1.7, z1 - 1.3, cm)
        box(x - 0.55, x + 0.55, 3.85, 5, z0, z0 + 0.5, cm)
    win = mat("win2", (0.02, 0.03, 0.045), 0.3, 0, (0.30, 0.38, 0.52), 0.30)
    for x in (-4, 0.9, 5.85, 10.2):
        box(x - 1.2, x + 1.2, 4.93, 5, z0 + 2.6, z0 + 5.9, win)
        for i in range(5):
            beam((x - 1.2 + i * 0.6, 4.9, z0 + 2.6), (x - 1.2 + i * 0.6, 4.9, z0 + 5.9), 0.035, dark)
        for i in range(5):
            beam((x - 1.2, 4.9, z0 + 2.6 + i * 0.82), (x + 1.2, 4.9, z0 + 2.6 + i * 0.82), 0.035, dark)
    # the line: lathes, arms over them, the belt in front, the press at its end
    for x in (
        -3.9,
        1.0,
    ):
        prop("cnc_lathe", x, 3.0, z0, h=1.75)
    for x in (-1.7, 3.2):
        prop("robot_arm", x, 2.9, z0, h=2.6)
    for x in (-3.3, -0.1, 3.1, 6.3):
        prop("assembly_line", x, 1.0, z0, w=3.2)
    for x in (-4, -2.6, 0.6, 2.2, 5.4, 7):
        prop("conveyor_part_housing", x, 1.0, z0 + 0.86, h=0.5)
    prop("hydraulic_press", 9.2, 2.2, z0, h=4.6)
    prop("cupola", 11.8, 2.6, z0, h=3.4)
    prop("parts_pallet", 10.6, 1.0, z0, h=0.8)
    prop("plan_board", 3.5, 4.1, z0 + 3.35, h=2.0, val=0.6)
    screen(3.5, 3.55, z0 + 3.75, 2.3, 1.1, e=120, es=0.95)
    prop("lockers", -11.5, 3.4, z0, h=2.1)
    prop("turnstiles", -11.0, 1.4, z0, h=1.2)
    prop("loudspeaker", -10.7, 4.6, z0 + 4.2, h=1.0)
    ym = mat("yl", (0.42, 0.36, 0.12), 0.7)
    box(-5.8, 12.9, 0.25, 0.37, z0, z0 + 0.012, ym)
    box(-5.8, 12.9, 2.05, 2.15, z0, z0 + 0.012, ym)
    # hard cold cones in a row, a molten glow
    for x in (-3.6, 0.9, 5.4, 9.2):
        prop("shop_lamp", x, 1.9, z1 - 3.05, h=1.1)
        pool(x, 1.9, z1 - 3.12, 5200, 66)
        cone(x, 1.9, z1 - 3.1, z0, 1.9)
        box(x - 0.22, x + 0.22, 1.7, 2.1, z1 - 3.12, z1 - 3.07, emat("lamp2", COLD, 22))
    pool(-11.5, 2.0, z1 - 2.2, 2000, 50)
    cone(-11.5, 2.0, z1 - 2.2, z0, 1.35)
    prop("shop_lamp", -11.5, 2.0, z1 - 2.15, h=1.0)
    light("POINT", (11.8, 1.4, z0 + 3.7), 170, (1, 0.42, 0.09), 0.25)
    box(11.35, 12.25, 2.2, 3.0, z0 + 3.3, z0 + 3.36, emat("melt", (1, 0.33, 0.04), 1.6))
    for x in (-4.6, 0.35):
        screen(x, 2.4, z0 + 1.25, 0.42, 0.3, e=16)
    light("AREA", (4, -6, z0 + 6), 420, COLD, 12, (math.radians(60), 0, 0))
if which == "3":
    shell(z0, z1, hw, (0.235, 0.255, 0.285), (0.17, 0.185, 0.21))
    mid = z0 + 3.25
    cut = mat("cut", (0.30, 0.33, 0.39), 0.9)
    sm = mat("slab", (0.12, 0.13, 0.155), 0.9, noise=0.8, bump=0.4)
    pw = mat("pw", (0.30, 0.325, 0.365), 0.7)
    box(SH[1] + 0.3, hw - W, 0, D, mid, mid + 0.3, sm)
    box(SH[1] + 0.3, hw - W, -0.04, 0, mid, mid + 0.3, cut)
    box(-hw + W, SH[0] - 0.3, 0, D, mid, mid + 0.3, sm)
    box(-hw + W, SH[0] - 0.3, -0.04, 0, mid, mid + 0.3, cut)
    # the upper floor: cells all alike
    n = 6
    x0 = SH[1] + 0.3
    x1 = hw - W
    cw = (x1 - x0) / n
    u = mid + 0.3
    W3 = (0.86, 0.92, 1.0)
    for i in range(n):
        x = x0 + cw * (i + 0.5)
        if i:
            box(x - cw / 2 - 0.06, x - cw / 2 + 0.06, 0, D, u, z1, pw)
            box(x - cw / 2 - 0.06, x - cw / 2 + 0.06, -0.04, 0, u, z1, cut)
        prop("clerk_desk", x - 0.25, 2.2, u, h=1.45)
        prop("clerk_chair", x + 0.75, 2.0, u, h=1.25, rot=-70)
        prop("avatar_window", x + 0.55, 4.7, u, h=2.3)
        screen(x - 0.45, 2.35, u + 1.02, 0.75, 0.5, W3, 2.2, e=20)
        m = emat("pan3", W3, 7)
        box(x - 0.8, x + 0.8, 1.6, 2.6, z1 - 0.06, z1 - 0.02, m)
        light("AREA", (x, 2.0, z1 - 0.12), 62, W3, 1.4)
    light("AREA", (-1, -6, z0 + 5), 300, W3, 14, (math.radians(62), 0, 0))
    # below: the machine hall - banks of memory, the sorter, the screens' wall
    for x in (-4.9, -3.4, -1.9):
        prop("memory_bank", x, 3.6, z0, h=2.6)
    prop("surveillance_wall", 0.9, 4.0, z0, h=2.75)
    for i in range(4):
        for j in range(3):
            if (i * 3 + j) % 5 != 2:
                box(
                    0.9 - 1.55 + i * 0.79 + 0.06,
                    0.9 - 1.55 + i * 0.79 + 0.68,
                    3.42,
                    3.46,
                    z0 + 0.72 + j * 0.62,
                    z0 + 0.72 + j * 0.62 + 0.44,
                    emat("sv%d" % ((i + j) % 2), W3, 1.3 + 0.9 * ((i + j) % 2)),
                )
    prop("capsule_sorter", 3.7, 2.6, z0, h=2.2)
    prop("capsule_rack", 5.5, 3.8, z0, h=2.5)
    prop("capsule_rack", 7.4, 3.8, z0, h=2.5)
    prop("chip_vault", 9.5, 3.2, z0, h=2.3)
    prop("ticket_kiosk", 11.0, 2.2, z0, h=1.9)
    prop("scan_bench", -1.0, 1.4, z0, h=1.0)
    prop("memory_bank", -10.7, 3.6, z0, h=2.5)
    prop("memory_bank", -10.7, 3.9, u, h=2.6)
    for x in (-3.4, 1.4, 6.4, 10.2):
        m = emat("pan3b", W3, 7)
        box(x - 1.0, x + 1.0, 1.6, 2.4, mid - 0.06, mid - 0.02, m)
        light("AREA", (x, 2.0, mid - 0.12), 58, W3, 1.6)
    light("AREA", (-10.7, 1.8, mid - 0.12), 30, W3, 1)
    light("AREA", (-10.7, 1.8, z1 - 0.12), 30, W3, 1)
    # the capsule post: glass tubes through every cell
    gl = mat("glass", (0.62, 0.68, 0.76), 0.15, 0.1)
    for y, z in ((4.5, z1 - 1.05), (4.5, z1 - 1.4), (4.4, mid - 0.95)):
        beam((SH[1] + 0.4, y, z), (hw - W, y, z), 0.11, gl, 10)
    for i in range(n):
        beam((x0 + cw * (i + 0.5) + 1.05, 4.5, z1 - 1.05), (x0 + cw * (i + 0.5) + 1.05, 4.5, u + 0.3), 0.09, gl, 10)
    beam((3.7, 3.6, z0 + 2), (3.7, 4.4, mid - 0.95), 0.11, gl, 10)
    cap = emat("cap", EAM, 1.4)
    for x, z in ((-1.9, z1 - 1.05), (3.9, z1 - 1.4), (7.0, z1 - 1.05), (2.9, mid - 0.95), (8.6, mid - 0.95)):
        box(x - 0.22, x + 0.22, 4.36, 4.40, z - 0.08, z + 0.08, cap)
    light("POINT", (-4.9, 2.6, z0 + 1.3), 14, AMB, 0.2)
if which == "4":
    shell(z0, z1, hw, (0.10, 0.095, 0.11), (0.10, 0.095, 0.10))
    vel = mat("velvet", (0.050, 0.0065, 0.013), 0.95)
    gilt = mat("gilt", (0.20, 0.185, 0.155), 0.5, 0.5, noise=1.8)
    mar = mat("marble", (0.16, 0.17, 0.195), 0.25, noise=1.4)
    W4 = (0.90, 0.94, 1.0)
    x0, x1 = SH[1] + 0.3, hw - W
    # the stage at the right: portal, curtain in folds, footlights, the screen of the gala
    sx0, sx1 = 1.2, 9.0
    box(sx0 - 0.2, x1, 1.0, D, z0, z0 + 0.7, dark)
    box(sx0 - 0.2, x1, 0.95, 1.0, z0 + 0.58, z0 + 0.7, gilt)
    k = 30
    for i in range(k):
        x = sx0 + (x1 - sx0) * i / k
        gap = 3.6 < x < 6.9
        if gap:
            continue
        beam(
            (x + 0.13, 3.6 + 0.16 * math.sin(i * 1.9), z0 + 0.7),
            (x + 0.13, 3.6 + 0.16 * math.sin(i * 1.9), z1 - 1.0),
            0.19,
            vel,
            8,
        )
    for i in range(16):
        x = sx0 + (x1 - sx0) * (i + 0.5) / 16
        beam((x, 3.1, z1 - 1.75 + 0.28 * abs(math.sin(i * math.pi / 4))), (x, 3.1, z1 - 0.6), 0.27, vel, 8)
    box(sx0 - 0.1, x1, 2.9, 3.0, z1 - 0.75, z1 - 0.45, gilt)
    for x in (sx0 - 0.35, x1 - 0.45):
        beam((x + 0.2, 2.8, z0 + 0.7), (x + 0.2, 2.8, z1 - 0.7), 0.3, mar, 14)
        box(x - 0.25, x + 0.65, 2.4, 3.2, z1 - 0.95, z1 - 0.6, gilt)
    prop("palace_scenery_flat", 5.25, 4.5, z0 + 0.7, h=5.2, val=0.9)
    for x in (2.4, 5.2, 8.0):
        prop("palace_footlights", x, 1.25, z0 + 0.7, w=2.4)
    # the hall: boxes one over another with their audience of light, columns, the parquet
    for z in (z0 + 2.5, z0 + 4.9):
        for x in (-4.2, -1.4):
            prop("palace_box_parapet", x, 3.2, z, w=2.5)
            box(x - 1.3, x + 1.3, 3.0, D, z - 0.16, z, mar)
            [
                beam(
                    (x - 1.15 + q * 0.23, 4.7 + 0.12 * (q % 2), z),
                    (x - 1.15 + q * 0.23, 4.7 + 0.12 * (q % 2), z + 2.2),
                    0.13,
                    vel,
                    8,
                )
                for q in range(11)
            ]
            prop("palace_sconce", x + 1.38, 3.1, z + 0.5, h=0.7)
            light("POINT", (x + 1.38, 2.6, z + 1.1), 9, W4, 0.1)
    for x in (-5.65, -2.8, 0.1):
        beam((x, 2.9, z0), (x, 2.9, z1 - 0.6), 0.24, mar, 14)
        box(x - 0.4, x + 0.4, 2.5, 3.3, z1 - 0.85, z1 - 0.5, gilt)
        box(x - 0.36, x + 0.36, 2.55, 3.3, z0, z0 + 0.4, gilt)
    for x in (
        -4.4,
        -2.0,
    ):
        prop("palace_seat_row", x, 1.5, z0, h=1.25)
    for z in (z0 + 2.5, z0 + 4.9):
        for x in (-4.2, -1.4):
            light("POINT", (x, 3.4, z + 1.7), 12, W4, 0.25)
    # the chandeliers: cold light swells here
    for x, sz, dz in ((-3.0, 2.1, 2.7), (5.2, 1.7, 2.55)):
        prop("palace_chandelier", x, 1.7, z1 - dz, h=sz, val=1.3)
        beam((x, 1.7, z1 - dz + sz), (x, 1.7, z1), 0.03, wire_m)
        light("POINT", (x, 1.2, z1 - dz + 0.9), 330 if x < 0 else 190, W4, 0.5)
        for i in range(14):
            q = i / 14 * 2 * math.pi
            r = sz * 0.36
            bpy.ops.mesh.primitive_uv_sphere_add(
                segments=8,
                ring_count=6,
                radius=0.055,
                location=(x + r * math.cos(q), 1.7 + r * math.sin(q), z1 - dz + sz * 0.42),
            )
            bpy.context.object.data.materials.append(emat("cry", W4, 30))
    light("AREA", (5.2, 2.4, z0 + 0.95), 70, W4, 4.0, (math.pi, 0, 0))
    light("SPOT", (5.2, 1.2, z1 - 1.2), 900, W4, 0.1, (math.radians(18), 0, 0), 32, 0.3)
    light("AREA", (-1, -6, z0 + 5), 330, W4, 10, (math.radians(62), 0, 0))
    light("POINT", (-3.2, 0.9, z0 + 2.1), 75, W4, 0.3)
    light("POINT", (-7.9, 0.6, z0 + 4.0), 60, W4, 0.3)
    prop("palace_waiter_drone", -0.6, 1.0, z0 + 1.7, h=0.45)
    light("POINT", (-0.6, 0.5, z0 + 1.6), 6, AMB, 0.1)
    prop("palace_holo_projector", 0.55, 1.2, z0, h=1.6)
    for x in (9.2,):
        screen(x, 0.5, z0 + 0.15, 0.4, 0.3, e=8)
camera(places.tier_place(which), PPM)
on_off("tier_" + which)
