"""A prop's GLB tipped over: every mesh node of it turned about an axis (the
binary chunk untouched - no Blender, no re-export). Tier-2 props, batch B
(docs/levels/tier2.md §6, No. 29): the sewing machine No. 28 on its side (the author: its table and machine tipped sideways, legs out),
game/art/props/sewing_fallen/model.glb.

    python tools/models/props/tip_over.py assets/props/tier2/sewing_row/model.glb \
        game/art/props/sewing_fallen/model.glb --axis z --degrees 90
"""
import argparse
import json
import math
import struct


def tip(source: str, target: str, axis: str, degrees: float) -> int:
    data = open(source, "rb").read()
    magic, version, _ = struct.unpack("<III", data[:12])
    json_length, json_type = struct.unpack("<II", data[12:20])
    gltf = json.loads(data[20:20 + json_length])
    rest = data[20 + json_length:]
    half = math.radians(degrees) / 2.0
    turn = [0.0, 0.0, 0.0, math.cos(half)]
    turn["xyz".index(axis)] = math.sin(half)
    turned = 0
    for node in gltf["nodes"]:
        if "mesh" in node:
            if "matrix" in node:
                # A node of a matrix (Meshy's: identity) takes no rotation - the
                # matrix wins (glTF): the turn multiplied into it (column-major).
                x, y, z, w = turn
                r = [1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 0.0,
                     2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 0.0,
                     2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y), 0.0,
                     0.0, 0.0, 0.0, 1.0]
                m = node["matrix"]
                node["matrix"] = [sum(r[k * 4 + row] * m[col * 4 + k] for k in range(4)) for col in range(4) for row in range(4)]
            elif "rotation" in node:
                # q = turn * node's (the turn after its own).
                x1, y1, z1, w1 = turn
                x2, y2, z2, w2 = node["rotation"]
                node["rotation"] = [w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2, w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
                                    w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2, w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2]
            else:
                node["rotation"] = turn
            turned += 1
    chunk = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    chunk += b" " * ((4 - len(chunk) % 4) % 4)
    out = struct.pack("<III", magic, version, 20 + len(chunk) + len(rest)) + struct.pack("<II", len(chunk), json_type) + chunk + rest
    open(target, "wb").write(out)
    return turned


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source")
    parser.add_argument("target")
    parser.add_argument("--axis", choices=["x", "y", "z"], default="x")
    parser.add_argument("--degrees", type=float, default=-90.0)
    arguments = parser.parse_args()
    print("turned", tip(arguments.source, arguments.target, arguments.axis, arguments.degrees))
