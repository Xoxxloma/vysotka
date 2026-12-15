"""Task 28: Blender helpers - import a Meshy fixed.glb in its rest pose, build props
from simple geometry (flat materials: issue grey, dark, yellow-black stripes),
bind meshes rigidly or by a gradient to bones, export the edited meshes (skinned
to the same armature) for glbtool to put into the untouched original.
Blender space: Z up, the figure faces -Y; glTF (x, y, z) = Blender (x, z, -y).
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

GREY = (0.42, 0.44, 0.47)
DARK = (0.12, 0.12, 0.13)
STEEL = (0.62, 0.64, 0.66)
# Pure yellow, hue 0.165 (the shock worker's pack, the Brigade's stripes): the
# ochre band 0.10-0.145 is the allies' own (QA colours).
YELLOW = (0.9, 0.892, 0.05)
BLACK = (0.05, 0.05, 0.05)
PAPER = (0.76, 0.76, 0.75)
RUBBER = (0.08, 0.08, 0.09)
# Dull brass, low saturation: not the allies' ochre.
BRASS = (0.5, 0.46, 0.37)


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    body = next(o for o in bpy.context.scene.objects if o.type == "MESH" and o.parent == arm)
    # The importer's bone display shape: not ours.
    for o in list(bpy.context.scene.objects):
        if o.type == "MESH" and o.parent is None and o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o, do_unlink=True)
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()
    return arm, body


def bone_world(arm, name):
    """The bone's rest head, tail and matrix (Blender world)."""
    b = arm.data.bones[name]
    return arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local, arm.matrix_world @ b.matrix_local


def material(name, colour, metallic=0.0, roughness=0.7):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*colour, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m


def new_object(name, bm, mats):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def cylinder(bm, start, end, r0, r1=None, segments=12, mat=0, cap=True):
    """A tube from `start` to `end` (Blender world), radius r0 -> r1."""
    r1 = r0 if r1 is None else r1
    axis = (end - start)
    length = axis.length
    q = Vector((0, 0, 1)).rotation_difference(axis.normalized())
    ring0, ring1 = [], []
    for k in range(segments):
        a = 2 * math.pi * k / segments
        d = q @ Vector((math.cos(a), math.sin(a), 0))
        ring0.append(bm.verts.new(start + d * r0))
        ring1.append(bm.verts.new(end + d * r1))
    faces = []
    for k in range(segments):
        f = bm.faces.new((ring0[k], ring0[(k + 1) % segments], ring1[(k + 1) % segments], ring1[k]))
        f.material_index = mat
        faces.append(f)
    if cap:
        f = bm.faces.new(list(reversed(ring0)))
        f.material_index = mat
        f = bm.faces.new(ring1)
        f.material_index = mat
    return ring0, ring1


def box(bm, centre, size, rot=None, mat=0):
    """A box (Blender world) of `size`, turned by the 3x3 `rot`."""
    rot = rot or Matrix.Identity(3)
    hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
    corners = [Vector((sx * hx, sy * hy, sz * hz)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    vs = [bm.verts.new(centre + rot @ c) for c in corners]
    quads = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    for q in quads:
        f = bm.faces.new([vs[i] for i in q])
        f.material_index = mat
    return vs


def tube_along(bm, points, radius, segments=10, mat=0):
    """A hose through `points` (Blender world), parallel-transported rings."""
    rings = []
    prev_n = None
    for i, p in enumerate(points):
        t = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        if prev_n is None:
            n = t.orthogonal().normalized()
        else:
            n = (prev_n - t * prev_n.dot(t)).normalized()
        prev_n = n
        b = t.cross(n)
        ring = [bm.verts.new(p + (n * math.cos(2 * math.pi * k / segments) + b * math.sin(2 * math.pi * k / segments)) * radius) for k in range(segments)]
        rings.append(ring)
    for a, c in zip(rings, rings[1:]):
        for k in range(segments):
            f = bm.faces.new((a[k], a[(k + 1) % segments], c[(k + 1) % segments], c[k]))
            f.material_index = mat
    for ring, rev in ((rings[0], True), (rings[-1], False)):
        f = bm.faces.new(list(reversed(ring)) if rev else ring)
        f.material_index = mat
    return rings


def finish(ob):
    """Normals out, flat-ish shading kept as built."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


def bind(ob, arm, weights):
    """Skins `ob` to `arm`: `weights` a bone name (rigid) or a function
    vertex world position -> {bone: weight}."""
    ob.parent = arm
    ob.matrix_parent_inverse = arm.matrix_world.inverted()
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    for v in ob.data.vertices:
        w = {weights: 1.0} if isinstance(weights, str) else weights(ob.matrix_world @ v.co)
        for bone, value in w.items():
            if value <= 0:
                continue
            group = ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)
            group.add([v.index], value, "REPLACE")


def export(path, objects):
    """The objects (skinned to the armature) and the armature, no animation."""
    bpy.ops.object.select_all(action="DESELECT")
    arm = None
    for ob in objects:
        ob.select_set(True)
        if ob.parent is not None and ob.parent.type == "ARMATURE":
            arm = ob.parent
    if arm:
        arm.select_set(True)
        arm.data.pose_position = "REST"
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animations=False,
                              export_skins=True, export_tangents=False, export_yup=True, export_apply=False,
                              export_morph=False, export_materials="EXPORT", export_image_format="AUTO")
