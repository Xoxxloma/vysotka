"""The palace's double door (assets/props/tier4/10_palace_door) cut into its casing and its two leaves, each its own
node: a leaf's node stands at its hinge, so the game turns it there (game/art/door_look.gd, dress_double). Geometry,
UVs and the picture stay as they were; the parts are whole islands of the mesh, no triangle is cut.

    .venv/Scripts/python.exe tools/models/props/palace_door_leaves.py [in.glb out.glb]
"""
import json
import struct
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

GAME = "game/art/props/palace_door/model.glb"
# The leaves' field in the model's units: between the casing's jambs, under its head.
LEAF_IN = 0.226
LEAF_TOP = 0.35
# A leaf's hinge: its outer edge, the back of it (it swings away from the room, to -Z).
HINGE_X = 0.218
HINGE_Z = -0.033

DTYPES = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}


def read(path):
    raw = open(path, "rb").read()
    size = struct.unpack_from("<I", raw, 12)[0]
    head = json.loads(raw[20:20 + size])
    return head, raw[28 + size:]


def values(head, data, index):
    accessor = head["accessors"][index]
    view = head["bufferViews"][accessor["bufferView"]]
    width = WIDTHS[accessor["type"]]
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    flat = np.frombuffer(data, DTYPES[accessor["componentType"]], accessor["count"] * width, start)
    return flat.reshape(-1, width) if width > 1 else flat


def islands(points, faces):
    """The island each triangle is of (vertices apart by their UVs alone are one)."""
    _, same = np.unique(np.round(points, 5), axis=0, return_inverse=True)
    welded = same.reshape(-1)[faces]
    edges = np.vstack([welded[:, [0, 1]], welded[:, [1, 2]]])
    count = welded.max() + 1
    _, label = connected_components(coo_matrix((np.ones(len(edges)), edges.T), shape=(count, count)), directed=False)
    return label[welded[:, 0]]


def main(source, target):
    head, data = read(source)
    if len(head["nodes"]) > 1:
        sys.exit("already cut: %s" % source)
    primitive = head["meshes"][0]["primitives"][0]
    names = primitive["attributes"]
    points, normals, uvs = (values(head, data, names[key]) for key in ("POSITION", "NORMAL", "TEXCOORD_0"))
    faces = values(head, data, primitive["indices"]).reshape(-1, 3)
    of = islands(points, faces)
    part = np.zeros(len(faces), int)
    for island in np.unique(of):
        corners = points[faces[of == island].reshape(-1)]
        low, high = corners.min(0), corners.max(0)
        if low[0] > -LEAF_IN and high[0] < LEAF_IN and high[1] < LEAF_TOP:
            part[of == island] = 1 if (low[0] + high[0]) * 0.5 < 0.001 else 2

    image = head["bufferViews"][head["images"][0]["bufferView"]]
    start = image.get("byteOffset", 0)
    chunks, views, accessors, meshes, nodes = [], [], [], [], []

    def lay(raw, target_kind=None):
        offset = sum(len(chunk) for chunk in chunks)
        view = {"buffer": 0, "byteOffset": offset, "byteLength": len(raw)}
        if target_kind:
            view["target"] = target_kind
        views.append(view)
        chunks.append(raw + b"\0" * (-len(raw) % 4))
        return len(views) - 1

    def add(array, kind, component, target_kind, bounds=False):
        accessor = {"bufferView": lay(array.tobytes(), target_kind), "componentType": component, "count": len(array), "type": kind}
        if bounds:
            accessor["min"], accessor["max"] = array.min(0).tolist(), array.max(0).tolist()
        accessors.append(accessor)
        return len(accessors) - 1

    for index, (name, hinge) in enumerate((("Casing", None), ("LeafLeft", -HINGE_X), ("LeafRight", HINGE_X))):
        mine = faces[part == index]
        used, local = np.unique(mine.reshape(-1), return_inverse=True)
        origin = np.array([hinge or 0.0, 0.0, HINGE_Z if hinge else 0.0], np.float32)
        meshes.append({"name": name, "primitives": [{"mode": 4, "material": 0, "indices": add(local.astype(np.uint32), "SCALAR", 5125, 34963), "attributes": {
            "POSITION": add((points[used] - origin).astype(np.float32), "VEC3", 5126, 34962, True),
            "NORMAL": add(normals[used], "VEC3", 5126, 34962), "TEXCOORD_0": add(uvs[used], "VEC2", 5126, 34962)}}]})
        nodes.append({"name": name, "mesh": index, "translation": origin.tolist()})
        print(name, len(mine), "triangles", points[used].min(0).round(3), points[used].max(0).round(3))

    picture = dict(head["images"][0], bufferView=lay(data[start:start + image["byteLength"]]))
    body = b"".join(chunks)
    out = {"asset": {"version": "2.0", "generator": "tools/models/props/palace_door_leaves.py"}, "scene": 0,
           "scenes": [{"nodes": [0, 1, 2]}], "nodes": nodes, "meshes": meshes, "accessors": accessors, "bufferViews": views,
           "buffers": [{"byteLength": len(body)}], "images": [picture], "textures": head["textures"], "materials": head["materials"]}
    if "samplers" in head:
        out["samplers"] = head["samplers"]
    text = json.dumps(out, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(target, "wb") as file:
        file.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(body)))
        file.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(body), 0x004E4942) + body)


if __name__ == "__main__":
    main(*(sys.argv[1:3] if len(sys.argv) > 2 else (GAME, GAME)))
