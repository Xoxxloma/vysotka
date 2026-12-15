# Task 28: a body's islands (connected pieces) - size, box, middle - and the head's
# neighbourhood (the nape's connector).  blender -b --factory-startup -P islands.py -- <glb>
import os
import sys

import bmesh

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

src = sys.argv[sys.argv.index("--") + 1]
arm, body = blib.load(src)
bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
mw = body.matrix_world
seen = set()
islands = []
for v in bm.verts:
    if v.index in seen:
        continue
    island, todo = [], [v]
    seen.add(v.index)
    while todo:
        x = todo.pop()
        island.append(x.index)
        for e in x.link_edges:
            o = e.other_vert(x)
            if o.index not in seen:
                seen.add(o.index)
                todo.append(o)
    islands.append(island)
islands.sort(key=len, reverse=True)
for k, isl in enumerate(islands[:12]):
    ps = [mw @ bm.verts[i].co for i in isl]
    lo = [min(p[a] for p in ps) for a in range(3)]
    hi = [max(p[a] for p in ps) for a in range(3)]
    print(f"ISLAND {k} n={len(isl)} box ({lo[0]:+.2f},{lo[1]:+.2f},{lo[2]:+.2f})..({hi[0]:+.2f},{hi[1]:+.2f},{hi[2]:+.2f})")
print("ISLANDS", len(islands))
head, top, _ = blib.bone_world(arm, "mixamorig:Head")
print("HEAD", [round(x, 3) for x in head], [round(x, 3) for x in top])
