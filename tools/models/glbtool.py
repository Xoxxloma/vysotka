"""Task 28: a small GLB editor (numpy, no other packages) - read accessors, add new
ones, add meshes into the original skin, add nodes under joints, rebuild the
binary compactly. The original skeleton (joint nodes, their rests, the skin's
inverse bind matrices, the animations) is never rewritten: Blender's glTF round
trip would re-orient the bones, and Godot's Mixamo retargeting reads them.
"""
import json
import struct
import sys

import numpy as np

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
CT_OF = {np.dtype(np.uint8): 5121, np.dtype(np.uint16): 5123, np.dtype(np.uint32): 5125, np.dtype(np.float32): 5126}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
TYPE_OF = {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4", 16: "MAT4"}


class Glb:
    def __init__(self, path):
        b = open(path, "rb").read()
        if b[:4] != b"glTF":
            sys.exit(f"not a GLB: {path}")
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        o = 20 + n
        bl = struct.unpack("<I", b[o:o + 4])[0]
        self.bin = bytearray(b[o + 8:o + 8 + bl])
        self.j.setdefault("accessors", [])
        self.j.setdefault("bufferViews", [])

    # ---- reading
    def acc(self, i):
        a = self.j["accessors"][i]
        bv = self.j["bufferViews"][a["bufferView"]]
        dt = np.dtype(CT[a["componentType"]])
        n = NC[a["type"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = bv.get("byteStride", 0)
        if stride and stride != dt.itemsize * n:
            raw = np.frombuffer(self.bin, np.uint8, count=stride * a["count"], offset=off).reshape(a["count"], stride)
            arr = raw[:, :dt.itemsize * n].copy().view(dt).reshape(a["count"], n)
        else:
            arr = np.frombuffer(self.bin, dt, count=a["count"] * n, offset=off).reshape(a["count"], n).copy()
        if a.get("normalized"):
            arr = arr.astype(np.float32) / np.iinfo(dt).max
        return arr

    def view_bytes(self, i):
        bv = self.j["bufferViews"][i]
        off = bv.get("byteOffset", 0)
        return bytes(self.bin[off:off + bv["byteLength"]])

    def prim_arrays(self, prim):
        out = {k: self.acc(v) for k, v in prim["attributes"].items()}
        if "indices" in prim:
            out["indices"] = self.acc(prim["indices"]).reshape(-1)
        return out

    def node_index(self, name):
        for i, nd in enumerate(self.j["nodes"]):
            if nd.get("name") == name:
                return i
        return -1

    def parents(self):
        return {c: i for i, n in enumerate(self.j["nodes"]) for c in n.get("children", [])}

    def world(self, i, par=None):
        par = par if par is not None else self.parents()
        M = local(self.j["nodes"][i])
        while i in par:
            i = par[i]
            M = local(self.j["nodes"][i]) @ M
        return M

    def joint_names(self, skin=0):
        return [self.j["nodes"][k].get("name", "") for k in self.j["skins"][skin]["joints"]]

    # ---- writing
    def add_view(self, data: bytes, target=None):
        while len(self.bin) % 4:
            self.bin.append(0)
        view = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)}
        if target:
            view["target"] = target
        self.bin += data
        self.j["bufferViews"].append(view)
        return len(self.j["bufferViews"]) - 1

    def add_accessor(self, arr, target=None, minmax=False, normalized=False):
        arr = np.ascontiguousarray(arr)
        flat = arr.reshape(len(arr), -1)
        view = self.add_view(flat.tobytes(), target)
        a = {"bufferView": view, "componentType": CT_OF[arr.dtype], "count": len(flat), "type": TYPE_OF[flat.shape[1]]}
        if normalized:
            a["normalized"] = True
        if minmax:
            a["min"] = flat.min(0).astype(float).tolist()
            a["max"] = flat.max(0).astype(float).tolist()
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def add_prim(self, arrays, material):
        """arrays: POSITION, NORMAL, TEXCOORD_0 and _1 (opt), JOINTS_0, WEIGHTS_0, indices."""
        attrs = {
            "POSITION": self.add_accessor(arrays["POSITION"].astype(np.float32), 34962, minmax=True),
            "NORMAL": self.add_accessor(arrays["NORMAL"].astype(np.float32), 34962),
        }
        for uv in ("TEXCOORD_0", "TEXCOORD_1"):
            if uv in arrays:
                attrs[uv] = self.add_accessor(arrays[uv].astype(np.float32), 34962)
        attrs["JOINTS_0"] = self.add_accessor(arrays["JOINTS_0"].astype(np.uint16), 34962)
        attrs["WEIGHTS_0"] = self.add_accessor(arrays["WEIGHTS_0"].astype(np.float32), 34962)
        idx = arrays["indices"].astype(np.uint32 if len(arrays["POSITION"]) > 65535 else np.uint16)
        prim = {"attributes": attrs, "indices": self.add_accessor(idx.reshape(-1, 1), 34963), "material": material}
        return prim

    def add_mesh_node(self, name, prims, skin=0, parent=None):
        self.j["meshes"].append({"name": name, "primitives": prims})
        node = {"name": name, "mesh": len(self.j["meshes"]) - 1, "skin": skin}
        self.j["nodes"].append(node)
        i = len(self.j["nodes"]) - 1
        if parent is None:
            parent = self.parents().get(self.mesh_node(0), None)
        if parent is None:
            self.j["scenes"][0]["nodes"].append(i)
        else:
            self.j["nodes"][parent].setdefault("children", []).append(i)
        return i

    def mesh_node(self, mesh):
        for i, nd in enumerate(self.j["nodes"]):
            if nd.get("mesh") == mesh:
                return i
        return -1

    def add_child(self, parent, name, translation, rotation):
        self.j["nodes"].append({"name": name, "translation": [float(x) for x in translation], "rotation": [float(x) for x in rotation]})
        i = len(self.j["nodes"]) - 1
        self.j["nodes"][parent].setdefault("children", []).append(i)
        return i

    def add_material(self, material):
        self.j["materials"].append(material)
        return len(self.j["materials"]) - 1

    def add_image_png(self, data: bytes, name):
        view = self.add_view(data)
        self.j.setdefault("images", []).append({"bufferView": view, "mimeType": "image/png", "name": name})
        self.j.setdefault("textures", []).append({"source": len(self.j["images"]) - 1, **({"sampler": 0} if self.j.get("samplers") else {})})
        return len(self.j["textures"]) - 1

    def save(self, path):
        """Rebuild the binary from the views still referenced (accessors, images)."""
        used = set()
        for a in self.j["accessors"]:
            used.add(a["bufferView"])
        for im in self.j.get("images", []):
            if "bufferView" in im:
                used.add(im["bufferView"])
        # accessors still referenced by meshes, skins and animations
        live_acc = set()
        for m in self.j["meshes"]:
            for p in m["primitives"]:
                live_acc.update(p["attributes"].values())
                if "indices" in p:
                    live_acc.add(p["indices"])
                for t in p.get("targets", []):
                    live_acc.update(t.values())
        for s in self.j.get("skins", []):
            if "inverseBindMatrices" in s:
                live_acc.add(s["inverseBindMatrices"])
        for an in self.j.get("animations", []):
            for sm in an["samplers"]:
                live_acc.update([sm["input"], sm["output"]])
        acc_map = {}
        accessors = []
        for i, a in enumerate(self.j["accessors"]):
            if i in live_acc:
                acc_map[i] = len(accessors)
                accessors.append(a)
        used = {a["bufferView"] for a in accessors} | {im["bufferView"] for im in self.j.get("images", []) if "bufferView" in im}
        view_map = {}
        views = []
        out = bytearray()
        for i, v in enumerate(self.j["bufferViews"]):
            if i not in used:
                continue
            data = self.view_bytes(i)
            while len(out) % 4:
                out.append(0)
            nv = dict(v)
            nv["byteOffset"] = len(out)
            out += data
            view_map[i] = len(views)
            views.append(nv)
        for a in accessors:
            a["bufferView"] = view_map[a["bufferView"]]
        for im in self.j.get("images", []):
            if "bufferView" in im:
                im["bufferView"] = view_map[im["bufferView"]]
        remap = lambda k: acc_map[k]
        for m in self.j["meshes"]:
            for p in m["primitives"]:
                p["attributes"] = {k: remap(v) for k, v in p["attributes"].items()}
                if "indices" in p:
                    p["indices"] = remap(p["indices"])
                if "targets" in p:
                    p["targets"] = [{k: remap(v) for k, v in t.items()} for t in p["targets"]]
        for s in self.j.get("skins", []):
            if "inverseBindMatrices" in s:
                s["inverseBindMatrices"] = remap(s["inverseBindMatrices"])
        for an in self.j.get("animations", []):
            for sm in an["samplers"]:
                sm["input"] = remap(sm["input"])
                sm["output"] = remap(sm["output"])
        self.j["accessors"] = accessors
        self.j["bufferViews"] = views
        while len(out) % 4:
            out.append(0)
        self.j["buffers"] = [{"byteLength": len(out)}]
        js = json.dumps(self.j, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        while len(js) % 4:
            js += b" "
        total = 12 + 8 + len(js) + 8 + len(out)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, total))
            f.write(struct.pack("<II", len(js), 0x4E4F534A))
            f.write(js)
            f.write(struct.pack("<II", len(out), 0x004E4942))
            f.write(out)


def quat_to_mat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def mat_to_quat(m):
    t = np.trace(m)
    if t > 0:
        s = np.sqrt(t + 1.0) * 2
        return np.array([(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, 0.25 * s])
    i = int(np.argmax(np.diag(m)))
    if i == 0:
        s = np.sqrt(1.0 + m[0, 0] - m[1, 1] - m[2, 2]) * 2
        return np.array([0.25 * s, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s, (m[2, 1] - m[1, 2]) / s])
    if i == 1:
        s = np.sqrt(1.0 + m[1, 1] - m[0, 0] - m[2, 2]) * 2
        return np.array([(m[0, 1] + m[1, 0]) / s, 0.25 * s, (m[1, 2] + m[2, 1]) / s, (m[0, 2] - m[2, 0]) / s])
    s = np.sqrt(1.0 + m[2, 2] - m[0, 0] - m[1, 1]) * 2
    return np.array([(m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, 0.25 * s, (m[1, 0] - m[0, 1]) / s])


def local(node):
    if "matrix" in node:
        return np.array(node["matrix"]).reshape(4, 4).T
    t = node.get("translation", [0, 0, 0])
    r = node.get("rotation", [0, 0, 0, 1])
    s = node.get("scale", [1, 1, 1])
    M = np.eye(4)
    M[:3, :3] = quat_to_mat(r) * np.array(s)[None, :]
    M[:3, 3] = t
    return M
