"""Task 118: a resident's implants as a few meshes, a paint each, every piece held by its own bones: boxes, rods, hoses,
discs, rounded blocks, webbing laid on the skin. The mesh's name says how the game paints it (game/art/implants.gd: «...Light»,
«...Screen»). Blender space: Z up, the figure faces -Y, its left +X."""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

BONE = "mixamorig:"
DARK = (0.095, 0.097, 0.105)
STEEL = (0.5, 0.51, 0.53)
LIGHT = (0.96, 0.96, 0.96)
# Edges sharper than this stay edges, the rest are shaded round (degrees).
ROUND_UNDER = 50.0
# A body's part that moves away from what is worn on the torso.
ARMS = ("Arm", "ForeArm", "Hand")


def frame(front, up=Vector((0.0, 0.0, 1.0))):
    """Axes of a box: x across, y out of its face, z up; `front` its face's way."""
    front = front.normalized()
    up = (up - front * up.dot(front)).normalized()
    return Matrix((front.cross(up), front, up)).transposed()


class Parts:
    def __init__(self, src, paints):
        self.arm, self.body = blib.load(src)
        self.paints = paints
        self.meshes = {key: bmesh.new() for key in paints}
        # Every box's edges rounded by this (m); 0: sharp.
        self.round_by = 0.0
        # Whose each vertex is, in the order they are made.
        self.owners = {key: [] for key in paints}
        self.names = {g.index: g.name for g in self.body.vertex_groups}
        bm = bmesh.new()
        bm.from_mesh(self.body.data)
        bm.transform(self.body.matrix_world)
        self.skin = BVHTree.FromBMesh(bm)
        arms = {g.index for g in self.body.vertex_groups if any(part in g.name.replace(BONE, "") for part in ARMS)}
        loose = {v.index for v in self.body.data.vertices if sum(g.weight for g in v.groups if g.group in arms) > 0.6}
        self.torso = BVHTree.FromPolygons([v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces if not any(v.index in loose for v in f.verts)])
        self.tree = KDTree(len(bm.verts))
        for v in bm.verts:
            self.tree.insert(v.co, v.index)
        self.tree.balance()
        bm.free()

    def bone(self, name):
        return blib.bone_world(self.arm, BONE + name)[0]

    def on_skin(self, start, way):
        """Where a ray meets the body: the point, its normal, the weights of the skin there."""
        hit, normal, _, _ = self.skin.ray_cast(start, way)
        if hit is None:
            sys.exit(f"MISS from {tuple(start)} along {tuple(way)}")
        return hit, normal if normal.dot(way) < 0 else -normal, self.held_at(hit)

    def held_at(self, at):
        _, index, _ = self.tree.find(at)
        own = {self.names[g.group]: g.weight for g in self.body.data.vertices[index].groups if g.weight > 0.01}
        whole = sum(own.values())
        return {bone: w / whole for bone, w in own.items()}

    def _own(self, key, held, count):
        held = {BONE + held: 1.0} if isinstance(held, str) else held
        self.owners[key] += [held] * count

    def box(self, key, held, centre, size, turn=None):
        """`size`: across, deep, high in `turn`'s axes (frame())."""
        if self.round_by > 0.0:
            self.block(key, held, centre, size, turn, min(self.round_by, min(size) * 0.4), 2)
            return
        blib.box(self.meshes[key], Vector(centre), size, turn)
        self._own(key, held, 8)

    def block(self, key, held, centre, size, turn=None, round_by=0.01, steps=3):
        """A box with round edges."""
        made = bmesh.new()
        blib.box(made, Vector((0, 0, 0)), size)
        bmesh.ops.recalc_face_normals(made, faces=made.faces)
        bmesh.ops.bevel(made, geom=list(made.edges), offset=round_by, segments=steps, profile=0.5, affect="EDGES")
        mesh, own = self.meshes[key], {}
        for v in made.verts:
            own[v] = mesh.verts.new(Vector(centre) + ((turn or Matrix.Identity(3)) @ v.co))
        for f in made.faces:
            mesh.faces.new([own[v] for v in f.verts])
        self._own(key, held, len(made.verts))
        made.free()

    def laid(self, key, guide, width, thick, skin=None, steps=8, held=None, tail=()):
        """Webbing pulled tight along `guide` (points near the skin): over the hollows, on the skin elsewhere, its edges
        with it; `tail`: points past its end, off the skin (into what it is sewn to). Returns its line: [point on its face, normal, way, weights] each."""
        skin = skin or self.skin
        lift, line = 0.004, curve([Vector(p) for p in guide], steps)
        near = [skin.find_nearest(p) for p in line]
        path, normals = [hit + n * lift for hit, n, _, _ in near], evened([n for _, n, _, _ in near], 12)
        def out_of(q, n):
            hit, own, _, _ = skin.find_nearest(q)
            deep = lift - (q - hit).dot(own)
            return q + n * deep if 0.0 < deep < 0.04 else q
        for _ in range(60):
            path = evened(path, 1)
            for i in range(1, len(path) - 1):
                sag = ((path[i - 1] + path[i + 1]) * 0.5 - path[i]).dot(normals[i])
                path[i] = out_of(path[i] + normals[i] * max(sag, 0.0), normals[i])
        # Off the skin nothing holds it out: the tail keeps its last normal.
        free = len(path)
        path += [Vector(q) for q in tail]
        normals += [normals[-1]] * len(tail)
        path[free - 2:] = evened(path[free - 2:], 1)
        ways = [(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized() for i in range(len(path))]
        normals = [(n - w * n.dot(w)).normalized() for n, w in zip(normals, ways)]
        shares = (-0.5, -0.25, 0.0, 0.25, 0.5)
        rows = [evened([out_of(p + w.cross(n) * width * share, n) if i < free else p + w.cross(n) * width * share for i, (p, n, w) in enumerate(zip(path, normals, ways))], 3) for share in shares]
        owns = self._shared([self.held_at(p) for p in path], 4) if held is None else [held] * len(path)
        mesh, before = self.meshes[key], None
        for i, n in enumerate(normals):
            foot = [rows[0][i] - n * 0.006, rows[-1][i] - n * 0.006]
            face = [rows[k][i] + n * thick * (0.55 if k in (0, 4) else 1.0) for k in range(5)]
            ring = [mesh.verts.new(q) for q in [foot[0], *face, foot[1]]]
            self._own(key, owns[i], len(ring))
            if before:
                for k in range(len(ring)):
                    m = (k + 1) % len(ring)
                    mesh.faces.new((before[k], before[m], ring[m], ring[k]))
            else:
                mesh.faces.new(ring)
            before = ring
        mesh.faces.new(list(reversed(before)))
        return [(rows[2][i] + normals[i] * thick, normals[i], ways[i], owns[i]) for i in range(len(path))]

    @staticmethod
    def _shared(owns, reach):
        """Weights evened along a line, that no piece of it stretches against the next."""
        out = []
        for i in range(len(owns)):
            sum_of = {}
            for own in owns[max(i - reach, 0):i + reach + 1]:
                for bone, w in own.items():
                    sum_of[bone] = sum_of.get(bone, 0.0) + w
            whole = sum(sum_of.values())
            out.append({bone: w / whole for bone, w in sum_of.items()})
        return out

    def swept(self, key, held, rings):
        """A closed body through `rings` of the same count of points each."""
        mesh, before = self.meshes[key], None
        for points in rings:
            ring = [mesh.verts.new(q) for q in points]
            self._own(key, held, len(ring))
            if before:
                for k in range(len(ring)):
                    m = (k + 1) % len(ring)
                    mesh.faces.new((before[k], before[m], ring[m], ring[k]))
            else:
                mesh.faces.new(ring)
            before = ring
        mesh.faces.new(list(reversed(before)))

    def rod(self, key, held, start, end, radius, radius_end=None, sides=10):
        blib.cylinder(self.meshes[key], Vector(start), Vector(end), radius, radius_end, sides)
        self._own(key, held, sides * 2)

    def disc(self, key, held, centre, way, radius, thick, sides=14):
        way = Vector(way).normalized() * thick * 0.5
        self.rod(key, held, Vector(centre) - way, Vector(centre) + way, radius, None, sides)

    def lathe(self, key, held, origin, way, profile, sides=28):
        """A turned body along `way` from `origin`: `profile` - (how far along, the radius) from its back to its front."""
        way, origin = Vector(way).normalized(), Vector(origin)
        turn, mesh, before = frame(way), self.meshes[key], None
        for far, radius in profile:
            ring = [mesh.verts.new(origin + way * far + (turn.col[0] * math.cos(a) + turn.col[2] * math.sin(a)) * radius) for a in (2 * math.pi * k / sides for k in range(sides))]
            self._own(key, held, sides)
            if before:
                for k in range(sides):
                    mesh.faces.new((before[k], before[(k + 1) % sides], ring[(k + 1) % sides], ring[k]))
            else:
                mesh.faces.new(list(reversed(ring)))
            before = ring
        mesh.faces.new(before)

    def beam(self, key, held, start, end, out, width, thick):
        """A bar from `start` to `end`, `thick` along `out`."""
        start, end = Vector(start), Vector(end)
        along = (end - start).normalized()
        self.box(key, held, (start + end) * 0.5, (width, thick, (end - start).length), frame(Vector(out) - along * Vector(out).dot(along), along))

    def hose(self, key, held, points, radius, sides=6, smooth=5):
        """A hose through `points` (a smooth line); `held`: a bone, or a function of the point's share of the way (0..1)."""
        line = curve([Vector(p) for p in points], smooth)
        blib.tube_along(self.meshes[key], line, radius, sides)
        for i in range(len(line)):
            own = held(i / (len(line) - 1)) if callable(held) else held
            self._own(key, own, sides)

    def strap(self, key, spots, width, thick, across, held=None):
        """A flat strap through `spots` ([point, normal, weights], on_skin()'s), `across` its width's way."""
        mesh, before = self.meshes[key], None
        for point, normal, own in spots:
            side = (Vector(across) - normal * Vector(across).dot(normal)).normalized() * width * 0.5
            ring = [mesh.verts.new(point + q) for q in (-side - normal * thick, side - normal * thick, side + normal * thick, -side + normal * thick)]
            self._own(key, held or own, 4)
            if before:
                for k in range(4):
                    mesh.faces.new((before[k], before[(k + 1) % 4], ring[(k + 1) % 4], ring[k]))
            else:
                mesh.faces.new(ring)
            before = ring
        mesh.faces.new(list(reversed(before)))

    def plate(self, key, held, centre, turn, outline, thick):
        """A flat shape: its `outline` ([across to the viewer's right, up], going round), `thick` out of `turn`'s face."""
        mesh, centre = self.meshes[key], Vector(centre)
        near, far = [[mesh.verts.new(centre - turn.col[0] * x + turn.col[2] * z + turn.col[1] * y) for x, z in outline] for y in (thick, 0.0)]
        mesh.faces.new(near)
        mesh.faces.new(list(reversed(far)))
        for k in range(len(outline)):
            n = (k + 1) % len(outline)
            mesh.faces.new((near[k], far[k], far[n], near[n]))
        self._own(key, held, len(outline) * 2)

    def finish(self, prefix, out, more=(), spec=None):
        """The meshes named prefix + Key into out/props.glb, out/spec.json for inject.py; `more`: objects made aside."""
        os.makedirs(out, exist_ok=True)
        made = []
        for key, colour in self.paints.items():
            ob = blib.new_object(prefix + key[0].upper() + key[1:], self.meshes[key], [blib.material("t118_" + key, colour, 0.0, 0.65)])
            blib.finish(ob)
            ob.data.shade_smooth()
            ob.data.set_sharp_from_angle(angle=math.radians(ROUND_UNDER))
            self.hold(ob, self.owners[key])
            made.append(ob)
        made += list(more)
        blib.export(os.path.join(out, "props.glb"), made)
        json.dump({"meshes": [ob.name for ob in made], **(spec or {})}, open(os.path.join(out, "spec.json"), "w"), indent=1)
        print("DONE", {ob.name: sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in made})

    def hold(self, ob, owners):
        ob.parent = self.arm
        ob.modifiers.new("Armature", "ARMATURE").object = self.arm
        for v, held in zip(ob.data.vertices, owners):
            for bone, value in held.items():
                (ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)).add([v.index], value, "REPLACE")

    def picture(self, name, held, centre, width, height, turn, path):
        """A flat screen of its own picture, its face along `turn`'s y, read from before it."""
        mesh = bpy.data.meshes.new(name)
        across, up = turn.col[0] * width * 0.5, turn.col[2] * height * 0.5
        # `across` is the viewer's left as he looks at the face.
        mesh.from_pydata([centre + across - up, centre - across - up, centre - across + up, centre + across + up], [], [(0, 1, 2, 3)])
        layer = mesh.uv_layers.new(name="UVMap")
        for loop, uv in zip(layer.data, ((0, 0), (1, 0), (1, 1), (0, 1))):
            loop.uv = uv
        paint = blib.material("t118_" + name, (1.0, 1.0, 1.0), 0.0, 1.0)
        node = paint.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(path)
        paint.node_tree.links.new(node.outputs["Color"], paint.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
        mesh.materials.append(paint)
        ob = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(ob)
        self.hold(ob, [{BONE + held: 1.0}] * 4)
        return ob


def evened(row, times):
    """A row of vectors, each drawn to its neighbours, its ends kept."""
    for _ in range(times):
        row = [row[0]] + [row[i] * 0.5 + (row[i - 1] + row[i + 1]) * 0.25 for i in range(1, len(row) - 1)] + [row[-1]]
    return row


def curve(points, steps):
    out = []
    for i in range(len(points) - 1):
        p0, p1, p2, p3 = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
        for s in range(steps):
            t = s / steps
            out.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    return out + [points[-1]]


def args():
    return sys.argv[sys.argv.index("--") + 1:][:2]
