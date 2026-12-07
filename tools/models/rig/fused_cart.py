# Task 28, section 2: the fused - a torso grown into a cart, no legs (Meshy's
# auto-rig put leg bones inside the cart: the cart bent in his blows, +483 %).
#  - Cart: a new root joint beside the hips (the old joints untouched): the
#    cart and its rear tank, everything the leg bones held, the hips below the
#    cart's rim. The game moves the whole visual along the rail.
#  - Claw: a new joint, a child of the left forearm (the manipulator hangs from
#    the left elbow's red joint): the claw and its lower segment in front of the
#    cart, rigid - the blow is the left arm's swing, the claw goes with it.
#  - The torso, the head and both bare arms keep Meshy's weights.
# Only new joints (appended, their inverse binds appended) and JOINTS_0 /
# WEIGHTS_0 change; every old node, rest, bind, the mesh and the clip stay.
#   .venv/Scripts/python.exe tools/models/rig/fused_cart.py <in fixed.glb> <out glb> <plot.png> [rim y]
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb
from mesh_islands import islands

src, out, plot = sys.argv[1], sys.argv[2], sys.argv[3]
RIM = float(sys.argv[4]) if len(sys.argv) > 4 else 0.98
# The claw's box (mesh units): in front of the cart, the left half.
CLAW_X = (-0.08, 0.62)
CLAW_Y = (0.28, 0.96)
CLAW_Z = 0.28
# The rear tank: behind the back.
TANK_Z = -0.25
TANK_TOP = 1.72

glb = Glb(src)
js = glb.js
skin = js['skins'][0]
names = [js['nodes'][j]['name'].replace('mixamorig:', '') for j in skin['joints']]
ibm = glb.read(skin['inverseBindMatrices']).reshape(-1, 4, 4)
place = {n: np.linalg.inv(ibm[k].T)[:3, 3] for k, n in enumerate(names)}
mesh_world = glb.world(glb.mesh_node())
LEGS = ('LeftUpLeg', 'LeftLeg', 'LeftFoot', 'LeftToe', 'RightUpLeg', 'RightLeg', 'RightFoot', 'RightToe')
HEAD = ('Head', 'Neck', 'headfront', 'HeadTop')
RIGHT_LEGS = ('RightLeg', 'RightFoot', 'RightToe')

parts = islands(glb)
groups = []
for a, v, jt, wt, labels in parts:
    own = np.array([names[o] for o in jt[np.arange(len(jt)), np.argmax(wt, axis=1)]])
    leg = np.array([o.startswith(LEGS) for o in own])
    head = np.array([o.startswith(HEAD) for o in own])
    # The claw: its island(s) wholly in the box, and the box's vertices not on the right legs (the front wheel).
    in_box = (v[:, 0] > CLAW_X[0]) & (v[:, 0] < CLAW_X[1]) & (v[:, 1] > CLAW_Y[0]) & (v[:, 1] < CLAW_Y[1]) & (v[:, 2] > CLAW_Z)
    # Whole islands only (the body's own vertices in the box stay its: cutting
    # through one surface tears it).
    ids, counts = np.unique(labels, return_counts=True)
    body = ids[np.argmax(counts)]
    claw = np.zeros(len(v), bool)
    for i in np.unique(labels[in_box]):
        m = labels == i
        if i != body and in_box[m].mean() > 0.6:
            claw |= m
    arm = np.array([any(k in o for k in ('Shoulder', 'Arm', 'Hand')) for o in own])
    hips_low = (own == 'Hips') & (v[:, 1] < RIM)
    # The tank: behind the back - its own islands whole, the body's surface there
    # unless an arm holds it (the shoulders' backs).
    behind = (v[:, 2] < TANK_Z) & (v[:, 1] < TANK_TOP) & ~head
    tank = behind & (labels == body) & ~arm
    for i in ids:
        m = labels == i
        if i != body and behind[m].mean() > 0.5:
            tank |= m
    cart = ((leg & (v[:, 1] < RIM)) | hips_low | tank) & ~claw
    # Over the rim the legs held his waist: the hips', so the torso turns in its socket.
    waist = leg & (v[:, 1] >= RIM) & ~tank & ~claw
    groups.append((a, v, own, cart, claw, waist))
    print(f'cart {cart.sum()} verts, claw {claw.sum()} verts, waist to the hips {waist.sum()}, kept {(~cart & ~claw & ~waist).sum()}')
    for label, m in (('cart', cart), ('claw', claw)):
        from collections import Counter
        print(f'  {label} was held by:', Counter(own[m]).most_common(8))

# The claw's pivot: the top of its piece nearest the left forearm's joint.
claw_v = np.concatenate([g[1][g[4]] for g in groups])
fore = place['LeftForeArm']
top = claw_v[claw_v[:, 1] > np.percentile(claw_v[:, 1], 92)]
pivot = top[np.argmin(np.linalg.norm(top - fore, axis=1))]
print('claw pivot', pivot.round(3), 'left forearm joint', fore.round(3))

# The joints: Cart at the floor under the hips, Claw at its pivot; both in the model's axes.
cart_world = mesh_world.copy()
cart_world[:3, 3] = (mesh_world @ np.array([place['Hips'][0], 0.0, place['Hips'][2], 1.0]))[:3]
armature = glb.parents()[skin['joints'][names.index('Hips')]]
cart_joint = glb.add_joint('Cart', armature, cart_world)
claw_world = mesh_world.copy()
claw_world[:3, 3] = (mesh_world @ np.append(pivot, 1.0))[:3]
claw_joint = glb.add_joint('Claw', glb.node_named('mixamorig:LeftForeArm'), claw_world)
print('joints: Cart', cart_joint, 'Claw', claw_joint)
hips_joint = names.index('Hips')
for a, v, own, cart, claw, waist in groups:
    for m, joint in ((cart, cart_joint), (claw, claw_joint), (waist, hips_joint)):
        rows = np.nonzero(m)[0]
        glb.write_rows(a['JOINTS_0'], rows, [[joint, 0, 0, 0]] * len(rows))
        glb.write_rows(a['WEIGHTS_0'], rows, [[1.0, 0.0, 0.0, 0.0]] * len(rows))
# The glue: triangles Meshy laid between the cart and an arm or the claw where
# they touched - cut (an arm's swing would stretch them over metres).
joints_of = {}
for mesh in js['meshes']:
    for prim in mesh['primitives']:
        a = prim['attributes']
        jt = glb.read(a['JOINTS_0']).astype(int)
        wt = glb.read(a['WEIGHTS_0'])
        own = jt[np.arange(len(jt)), np.argmax(wt, axis=1)]
        joint_names = names + ['Cart', 'Claw']
        on_cart = own == cart_joint
        on_limb = np.array([j == claw_joint or any(k in joint_names[j] for k in ('Shoulder', 'Arm', 'Hand')) for j in own])
        tri = glb.read(prim['indices']).astype(int).reshape(-1, 3)
        glue = on_cart[tri].any(axis=1) & on_limb[tri].any(axis=1)
        keep = tri[~glue].reshape(-1)
        acc = js['accessors'][prim['indices']]
        prim['indices'] = glb.append_accessor(keep, acc['componentType'], 'SCALAR')
        print(f'glue cut: {glue.sum()} of {len(tri)} triangles')
glb.save(out)
print('saved', out)

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
fig, axes = plt.subplots(1, 3, figsize=(24, 9))
for ax, (i, j, title) in zip(axes, ((0, 1, 'front'), (2, 1, 'side (front +z)'), (0, 2, 'above (front +z)'))):
    for a, v, own, cart, claw, waist in groups:
        rest = ~cart & ~claw & ~waist
        ax.scatter(v[waist, i], v[waist, j], s=1.5, c='tab:green')
        ax.scatter(v[rest, i], v[rest, j], s=1.5, c='0.6')
        ax.scatter(v[cart, i], v[cart, j], s=1.5, c='tab:blue')
        ax.scatter(v[claw, i], v[claw, j], s=3, c='tab:orange')
    ax.plot(pivot[i], pivot[j], 'r*', ms=14)
    ax.set_aspect('equal')
    ax.grid(alpha=0.3)
    ax.set_title(title + ': blue Cart, orange Claw, green waist -> Hips, grey kept')
fig.tight_layout()
fig.savefig(plot, dpi=60)
