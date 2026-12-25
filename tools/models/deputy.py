# The deputy - what the engine draws as his failing signal cut out as meshes of its own (HoloArm: his sound right arm in
# its sleeve mirrored to the left, Meshy's plated left one taken off the body; HoloShoulder, HoloFace: a thin shell over
# the jacket's torn edge and over his left half's face and hair), and his temple's plug with its ribbon cable (PlugDark,
# PlugSteel, PlugLights: the head's, the cable's far end his back's). A hologram's UV2: how far inside its torn edge (m),
# the number of its band (+0.5): the mesh is cut into bands, the shader moves each as one piece.
# His right hand closed and laid at rest first: rig/close_holes.py ... --joints RightHand, rig/rest_hand.py ... Right. Then
#   blender -b --factory-startup -P deputy.py -- <hand.glb> <out dir>       and inject.py over <hand.glb>
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)
arm, body = blib.load(src)
HEAD, NECK, BACK = "mixamorig:Head", "mixamorig:Neck", "mixamorig:Spine2"
world = body.matrix_world
names = {g.index: g.name for g in body.vertex_groups}
# The face's halves meet here; the shoulder's hologram begins this far to his left (m).
SPLIT_X = 0.008
SHOULDER_X = 0.115
SHELL = 0.0035
BAND = 0.042  # a band of the arm along it, of the shoulder down it (m)
FACE_BAND = 0.03
TEETH = 0.05  # the longest tooth of a torn edge: the shell reaches this far past it


def weights_of(v):
    return {names[g.group]: g.weight for g in v.groups if g.weight > 0.001}


# --- the arm's islands (Meshy made it of plates): every loose piece to the left of the jacket but the cloth's rag
bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
seam = {}
for v in bm.verts:
    seam.setdefault(tuple(round(c, 5) for c in v.co), []).append(v)
seen, arm_verts = set(), set()
for start in bm.verts:
    if start in seen:
        continue
    stack, island = [start], []
    seen.add(start)
    while stack:
        v = stack.pop()
        island.append(v)
        for w in [e.other_vert(v) for e in v.link_edges] + seam[tuple(round(c, 5) for c in v.co)]:
            if w not in seen:
                seen.add(w)
                stack.append(w)
    low = min((world @ v.co).x for v in island)
    if low > 0.125 and min((world @ v.co).z for v in island) > 0.7:
        arm_verts.update(island)
print("ARM", len(arm_verts), "of", len(bm.verts))
own = {v.index for v in arm_verts}


def spot(side, bone):
    return arm.matrix_world @ arm.data.bones["mixamorig:" + side + bone].head_local


def bands(mesh, start, way, step, inside):
    """`mesh` (world space, its object at the origin) cut across `way` every `step` from `start`; UV2 of its faces: inside(point), the band."""
    cut = bmesh.new()
    cut.from_mesh(mesh)
    reach = [(v.co - start).dot(way) for v in cut.verts]
    for k in range(math.ceil(min(reach) / step), math.floor(max(reach) / step) + 1):
        bmesh.ops.bisect_plane(cut, geom=cut.verts[:] + cut.edges[:] + cut.faces[:], plane_co=start + way * step * k, plane_no=way, dist=1e-6)
    layer = cut.loops.layers.uv.new("Edge")
    for f in cut.faces:
        row = math.floor((f.calc_center_median() - start).dot(way) / step)
        for loop in f.loops:
            loop[layer].uv = (inside(loop.vert.co), 1.0 - (row + 0.5))  # glTF turns v over: the engine reads row + 0.5
    cut.to_mesh(mesh)
    cut.free()


def bind_like_body(name, mesh, paint, swap=False):
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    # The mesh's copy brings the body's groups with it.
    if swap:
        told = [g.name.replace("Right", "~").replace("Left", "Right").replace("~", "Left") for g in ob.vertex_groups]
        for g in ob.vertex_groups:
            g.name = "swapped%d" % g.index
        for g, name_now in zip(ob.vertex_groups, told):
            g.name = name_now
    ob.parent = arm
    ob.matrix_world = Matrix.Identity(4)
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    mesh.materials.clear()
    mesh.materials.append(paint)
    print("PART", name, len(mesh.polygons))
    return ob


# --- his sound arm mirrored: its joints laid on the left one's (Meshy's skeleton is a centimetre or two off the mirror)
RIGHT = {"mixamorig:Right" + b: spot("Left", b) - Vector((-1, 1, 1)) * spot("Right", b) for b in ("Arm", "ForeArm", "Hand")}
RIGHT["mixamorig:RightShoulder"] = RIGHT["mixamorig:RightArm"]
copy = bmesh.new()
copy.from_mesh(body.data)
copy.verts.ensure_lookup_table()
sleeve = set()
for v in body.data.vertices:
    w = weights_of(v)
    if sum(x for bone, x in w.items() if bone.startswith("mixamorig:Right") and ("Arm" in bone or "Hand" in bone)) > 0.45 and (world @ v.co).x < -0.15:
        sleeve.add(v.index)
bmesh.ops.delete(copy, geom=[f for f in copy.faces if not all(v.index in sleeve for v in f.verts)], context="FACES")
bmesh.ops.delete(copy, geom=[v for v in copy.verts if not v.link_faces], context="VERTS")
for v in copy.verts:
    w = {bone: x for bone, x in weights_of(body.data.vertices[v.index]).items()}
    at = world @ v.co
    at.x = -at.x
    moved = Vector()
    for bone, x in w.items():
        near = "mixamorig:RightHand" if "RightHand" in bone else bone
        moved += RIGHT.get(near, RIGHT["mixamorig:RightArm"]) * x
    v.co = at + moved / max(sum(w.values()), 1e-6)
bmesh.ops.reverse_faces(copy, faces=copy.faces)
skin = body.data.copy()
copy.to_mesh(skin)
copy.free()
top, wrist = spot("Left", "Arm"), spot("Left", "Hand")
along = (wrist - top).normalized()
holo = blib.material("holo", (0.9, 0.9, 0.9))
top_end = min((v.co - top).dot(along) for v in skin.vertices)
bands(skin, top, along, BAND, lambda at: (at - top).dot(along) - top_end)
holo_arm = bind_like_body("HoloArm", skin, holo, True)


# --- the shells over the body
def shell(name, from_x, paint, step, inside, wanted):
    copy = bmesh.new()
    copy.from_mesh(body.data)
    copy.verts.ensure_lookup_table()
    bmesh.ops.delete(copy, geom=[f for f in copy.faces if any(v.index in own for v in f.verts) or max((world @ v.co).x for v in f.verts) < from_x - TEETH or not all(wanted(world @ v.co, weights_of(body.data.vertices[v.index])) for v in f.verts)], context="FACES")
    bmesh.ops.delete(copy, geom=[v for v in copy.verts if not v.link_faces], context="VERTS")
    # One way out for the seam's copies of a vertex, or the shell opens along the seams.
    ways = {}
    for v in copy.verts:
        key = tuple(round(c, 5) for c in v.co)
        ways[key] = ways.get(key, Vector()) + sum((f.normal * f.calc_area() for f in v.link_faces), Vector())
    for v in copy.verts:
        v.co = v.co + ways[tuple(round(c, 5) for c in v.co)].normalized() * SHELL
        v.co = world @ v.co
    me = body.data.copy()
    copy.to_mesh(me)
    copy.free()
    bands(me, Vector((0.0, 0.0, 1.0)), Vector((0.0, 0.0, 1.0)), step, inside)
    return bind_like_body(name, me, paint)


face = shell("HoloFace", SPLIT_X, body.data.materials[0], FACE_BAND, lambda at: min(at.x - SPLIT_X, (at.z - 1.515) * 1.5),
             lambda at, w: at.z > 1.5 and w.get(HEAD, 0.0) + w.get(NECK, 0.0) > 0.3)
shoulder = shell("HoloShoulder", SHOULDER_X, holo, BAND, lambda at: at.x - SHOULDER_X,
                 lambda at, w: 1.24 < at.z < 1.52 and w.get(HEAD, 0.0) < 0.1 and not (at.y < -0.075 and at.z < 1.39))  # not his badge

# --- the body without the arm's plates
bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm, geom=list(arm_verts), context="VERTS")
bm.to_mesh(body.data)
bm.free()

# --- the plug at his left temple, its ribbon over the shoulder into his back
dark = blib.material("t118_dark", (0.09, 0.09, 0.1), 0.0, 0.7)
steel = blib.material("t118_steel", (0.5, 0.51, 0.53), 0.0, 0.6)
light = blib.material("t118_light", (0.96, 0.96, 0.96), 0.0, 0.6)
TEMPLE = Vector((0.092, -0.012, 1.705))
out_way = Vector((0.93, 0.05, 0.36)).normalized()
ahead = Vector((0.0, -1.0, 0.0))
ahead = (ahead - out_way * ahead.dot(out_way)).normalized()
up = ahead.cross(out_way) * -1.0
turn = Matrix((out_way, -ahead, up)).transposed()
parts = {"dark": bmesh.new(), "steel": bmesh.new(), "light": bmesh.new()}
blib.box(parts["dark"], TEMPLE + out_way * 0.018, (0.06, 0.066, 0.085), turn)
blib.box(parts["steel"], TEMPLE + out_way * 0.052, (0.02, 0.078, 0.06), turn)
for k in (-1, 0, 1):
    blib.box(parts["light"], TEMPLE + out_way * 0.018 + ahead * 0.034 + up * 0.026 * k, (0.034, 0.008, 0.015), turn)
    blib.box(parts["light"], TEMPLE + out_way * (0.018 + 0.017 * k) + up * 0.043, (0.011, 0.036, 0.008), turn)

path = [TEMPLE + out_way * 0.05, TEMPLE + out_way * 0.13 + Vector((0, 0.01, 0.005)), Vector((0.285, 0.05, 1.70)), Vector((0.31, 0.105, 1.58)),
        Vector((0.27, 0.165, 1.44)), Vector((0.17, 0.19, 1.33)), Vector((0.06, 0.165, 1.28))]
smooth = []
for i in range(len(path) - 1):
    p0, p1, p2, p3 = path[max(i - 1, 0)], path[i], path[i + 1], path[min(i + 2, len(path) - 1)]
    for s in range(5):
        t = s / 5
        smooth.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
smooth.append(path[-1])
CORES, WIDTH, THICK = 6, 0.078, 0.012
frames, across = [], ahead
for i, p in enumerate(smooth):
    along = (smooth[min(i + 1, len(smooth) - 1)] - smooth[max(i - 1, 0)]).normalized()
    across = (across - along * across.dot(along)).normalized()  # carried along the path: the ribbon bends, it has no twist
    frames.append((p, across, along.cross(across)))
for core in range(CORES):
    before = None
    mesh = parts["steel" if core % 2 == 0 else "dark"]
    for p, across, flat in frames:
        a = across * WIDTH * (core / CORES - 0.5)
        b = across * WIDTH * ((core + 1) / CORES - 0.5)
        h = flat * THICK * (0.5 if core % 2 == 0 else 0.36)
        ring = [mesh.verts.new(p + q) for q in (a - h, b - h, b + h, a + h)]
        if before:
            for k in range(4):
                mesh.faces.new((before[k], before[(k + 1) % 4], ring[(k + 1) % 4], ring[k]))
        before = ring
start = TEMPLE + out_way * 0.1


def cable_weights(at):
    share = min(max((start - at).z / 0.36, 0.0), 1.0)
    share = share * share * (3.0 - 2.0 * share)
    return {HEAD: 1.0 - share, BACK: share}


made = []
for key, mat in (("dark", dark), ("steel", steel), ("light", light)):
    ob = blib.new_object("Plug" + key.capitalize(), parts[key], [mat])
    blib.finish(ob)
    blib.bind(ob, arm, cable_weights)
    made.append(ob)
blib.export(os.path.join(out, "props.glb"), [body, holo_arm, shoulder, face] + made)
spec = {"body": body.name, "meshes": ["HoloArm", "HoloShoulder", "HoloFace"] + [ob.name for ob in made],
        "body_material_overrides": {"HoloFace": "holo_face"}}
json.dump(spec, open(os.path.join(out, "spec.json"), "w"), indent=1)
print("DONE", {ob.name: sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in [body, holo_arm, shoulder, face] + made})
