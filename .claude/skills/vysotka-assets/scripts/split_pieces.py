"""Split a Meshy model of several loose things into named nodes (e.g. armour plates).

Meshy returns one mesh; every rivet and strap of it is a loose piece. Each connected piece goes to
a group: the big pieces (--big faces or more) to the nearest seed point by their centre, then every
smaller piece to the group whose faces lie closest to it (a rivet joins the plate it sits on). Each
group is written as its own node, its origin in the middle of its box, the node placed where the
group stood, so the file looks the same and every part has its own pivot.

    python split_pieces.py model.glb plates.glb --seed chest:0,0.18,0.15 --seed belly:0,-0.08,0.15 ...
        [--big 40] [--sheet plates_groups.png]

Seeds are in the glTF space of the input (print the pieces with --list first).
"""
import argparse
import sys

import numpy as np
import trimesh

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def pieces(mesh: trimesh.Trimesh) -> list[np.ndarray]:
    groups = trimesh.graph.connected_components(mesh.face_adjacency, nodes=np.arange(len(mesh.faces)), min_len=1)
    return [np.asarray(g) for g in groups]


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("src")
    p.add_argument("dst", nargs="?")
    p.add_argument("--seed", action="append", default=[], help="name:x,y,z")
    p.add_argument("--big", type=int, default=40)
    p.add_argument("--list", action="store_true")
    p.add_argument("--sheet")
    a = p.parse_args()

    scene = trimesh.load(a.src)
    mesh = trimesh.util.concatenate(list(scene.dump())) if isinstance(scene, trimesh.Scene) and len(scene.geometry) > 1 else (
        scene.dump()[0] if isinstance(scene, trimesh.Scene) else scene)
    parts = pieces(mesh)
    centres = [mesh.triangles_center[f].mean(axis=0) for f in parts]
    if a.list or not a.seed:
        order = sorted(range(len(parts)), key=lambda i: -len(parts[i]))
        for i in order[:20]:
            print(len(parts[i]), np.round(centres[i], 3))
        print("pieces", len(parts), "faces", len(mesh.faces))
        return

    # A name may have several seeds (a long strap far from its plate's middle): they make one group.
    names, seeds, seed_group = [], [], []
    for s in a.seed:
        name, xyz = s.split(":")
        if name not in names:
            names.append(name)
        seed_group.append(names.index(name))
        seeds.append([float(v) for v in xyz.split(",")])
    seeds = np.array(seeds)
    owner = np.full(len(parts), -1)
    for i, c in enumerate(centres):
        if len(parts[i]) >= a.big:
            owner[i] = seed_group[int(np.argmin(np.linalg.norm(seeds - c, axis=1)))]
    for g in range(len(names)):
        if not np.any(owner == g):
            sys.exit("no big piece near the seed %s: lower --big or move the seed" % names[g])
    # Small pieces: to the group whose big pieces' faces are nearest (a KD-tree per group).
    trees = {}
    for g in range(len(names)):
        faces = np.concatenate([parts[i] for i in np.where(owner == g)[0]])
        trees[g] = trimesh.points.PointCloud(mesh.triangles_center[faces]).kdtree
    for i in np.where(owner == -1)[0]:
        pts = mesh.triangles_center[parts[i]]
        dists = [trees[g].query(pts)[0].min() for g in range(len(names))]
        owner[i] = int(np.argmin(dists))

    out = trimesh.Scene()
    for g, name in enumerate(names):
        faces = np.concatenate([parts[i] for i in np.where(owner == g)[0]])
        sub = mesh.submesh([faces], append=True)
        mid = sub.bounds.mean(axis=0)
        sub.apply_translation(-mid)
        out.add_geometry(sub, node_name=name, geom_name=name, transform=trimesh.transformations.translation_matrix(mid))
        print("%-18s pieces %3d  faces %4d  size %s  at %s" % (
            name, int(np.sum(owner == g)), len(faces), np.round(sub.extents, 3), np.round(mid, 3)))
    out.export(a.dst)
    print("written", a.dst)

    if a.sheet:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        fig, ax = plt.subplots(figsize=(6, 6))
        colours = plt.cm.tab10(np.arange(len(names)))
        for g, name in enumerate(names):
            faces = np.concatenate([parts[i] for i in np.where(owner == g)[0]])
            c = mesh.triangles_center[faces]
            ax.scatter(c[:, 0], c[:, 1], s=4, color=colours[g], label=name)
        ax.set_aspect("equal")
        ax.legend(fontsize=7)
        ax.set_title("groups, front view (x, y)")
        fig.savefig(a.sheet, dpi=90)
        print("sheet", a.sheet)


if __name__ == "__main__":
    main()
