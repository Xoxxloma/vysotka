"""Task 118: a figure's ragged hands (Meshy's fingers torn, blotted) for the whole ones of another figure. The owner's
hands are cut off at the wrist, the lender's - closed first by fist.py or rest_hand.py - set in the same frame, sized
to his, a new skin led from the arm's section to the hand's, all painted by one clean texel of his skin; the dark blots
up his forearms take the colour of the skin by them, and that colour is led to the hand's.
  python lend_hands.py <in.glb> <out.glb> --right <lender.glb> --left <lender.glb> [--size S] [--cut Y] [--bridge M]
      --palms <his right> <his left> <the lender's right> <the lender's left>, each x,z out of the palm in the hand
      bone's frame (fist.py prints it for an open hand)"""
import argparse
import io
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from glbtool import Glb  # noqa: E402

# Along the hand from the wrist (metres): the owner's arm ends here, the lender's hand begins this much further; between
# them a new skin goes from the one's section to the other's, AROUND points round, ROWS rows.
CUT, BRIDGE = -0.004, 0.036
AROUND, ROWS = 28, 9
# The forearm's paint goes over to the hand's one colour through this much before the cut (metres).
TONE = 0.06
# How far up the forearm blots are cleaned (metres); darker than this share of the skin's own brightness is a blot.
SLEEVE, BLOT = 0.17, 0.78
KEYS = ("POSITION", "NORMAL", "TEXCOORD_0", "JOINTS_0", "WEIGHTS_0")


class Hand:
    """A figure's hand in its own frame: out of the palm, across the fingers, along from the wrist."""

    def __init__(self, glb, side, palm):
        prim = glb.j["meshes"][0]["primitives"][0]
        self.arrays = glb.prim_arrays(prim)
        names = [n.split(":")[-1] for n in glb.joint_names()]
        self.bone, self.arm = names.index(side + "Hand"), names.index(side + "ForeArm")
        bind = glb.acc(glb.j["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4)[self.bone].T
        spots = self.arrays["POSITION"]
        at = (np.c_[spots, np.ones(len(spots))] @ bind.T)[:, :3]
        joints, weights = self.arrays["JOINTS_0"].astype(int), self.arrays["WEIGHTS_0"]
        self.pull = np.where(joints == self.bone, weights, 0.0).sum(1)
        self.held = self.pull > 0.5
        self.near = np.where(np.isin(joints, (self.bone, self.arm)), weights, 0.0).sum(1) > 0.5
        normal = np.array([palm[0], 0.0, palm[1]]) / np.hypot(*palm)
        frame = np.stack([normal, np.cross(normal, (0.0, 1.0, 0.0)), (0.0, 1.0, 0.0)])
        self.own = at @ frame.T
        back = np.linalg.inv(bind)
        self.turn, self.root = back[:3, :3] @ frame.T, back[:3, 3]
        info = glb.j["images"][0]
        self.image = np.asarray(Image.open(io.BytesIO(glb.view_bytes(info["bufferView"]))).convert("RGB")).astype(np.float32) / 255.0
        high, wide = self.image.shape[:2]
        pixel = np.clip((self.arrays["TEXCOORD_0"] * (wide, high)).astype(int), 0, (wide - 1, high - 1))
        self.colour = self.image[pixel[:, 1], pixel[:, 0]]
        self.faces = self.arrays["indices"].reshape(-1, 3).astype(int)

    def gloved(self):
        back = self.colour[self.held & (self.own[:, 2] > 0.05)]
        return np.median(back[:, 0] - back[:, 2]) < 0.05

    def skin(self):
        """The skin's own colour, by the bare wrist; a glove's, by its back."""
        if self.gloved():
            return np.median(self.colour[self.held & (self.own[:, 2] > 0.05)], axis=0)
        rows = self.colour[self.near & (self.own[:, 2] > -0.05) & (self.own[:, 2] < 0.05)]
        warm = rows[rows[:, 0] - rows[:, 2] > 0.05]
        grey = warm.mean(1)
        return np.median(warm[grey > np.median(grey) * BLOT], axis=0)

    def pull_at(self, cut):
        """How much of the skin at `cut` the hand's bone holds, 0..1 (the rest is the forearm's)."""
        return np.median(self.pull[self.near & (abs(self.own[:, 2] - cut) < 0.008)])


class Section:
    """A limb's section across at `at` along it: its middle, how far its skin is from it by the angle."""

    def __init__(self, spots, faces, at):
        cut = []
        for k in range(3):
            a, b = spots[faces[:, k]], spots[faces[:, (k + 1) % 3]]
            down, up = a[:, 2] - at, b[:, 2] - at
            share = np.divide(down, down - up, out=np.zeros(len(down)), where=down != up)
            cut.append(np.where((down * up < 0.0)[:, None], a[:, :2] + (b - a)[:, :2] * share[:, None], np.nan))
        ends = np.stack(cut, 1)
        ends = ends[np.isfinite(ends[..., 0]).sum(1) == 2]
        ends = ends[np.isfinite(ends[..., 0])].reshape(-1, 2, 2)
        edge = ends.reshape(-1, 2)
        self.at, self.middle = at, (edge.min(0) + edge.max(0)) * 0.5
        a, b = ends[:, 0] - self.middle, ends[:, 1] - self.middle
        self.angles = np.arange(-180, 180, 5) * np.pi / 180.0
        far = np.full(len(self.angles), np.nan)
        for k, angle in enumerate(self.angles):
            way = np.array([np.cos(angle), np.sin(angle)])
            off_a, off_b = a[:, 0] * way[1] - a[:, 1] * way[0], b[:, 0] * way[1] - b[:, 1] * way[0]
            share = np.divide(off_a, off_a - off_b, out=np.zeros(len(off_a)), where=off_a != off_b)
            reach = ((a + (b - a) * share[:, None]) @ way)[off_a * off_b <= 0.0]
            if len(reach) and reach.max() > 0.0:
                far[k] = reach.max()
        known = np.isfinite(far)
        far = np.interp(self.angles, self.angles[known], far[known], period=2.0 * np.pi)
        # A nick in the skin is no part of the arm's shape.
        self.far = np.convolve(np.r_[far[-3:], far, far[:3]], np.ones(7) / 7.0, "valid")

    def point(self, angles):
        far = np.interp(angles, self.angles, self.far, period=2.0 * np.pi)
        return self.middle + np.stack([np.cos(angles), np.sin(angles)], 1) * far[:, None]

    def snap(self, spots):
        """`spots` on the section's edge, each the way it stood from the middle."""
        off = spots[:, :2] - self.middle
        return np.c_[self.point(np.arctan2(off[:, 1], off[:, 0])), np.full(len(spots), self.at)]


def bridge(low, high):
    """The skin from the section `low` to `high`: its points, normals, faces, each point's share of the way."""
    angles = np.arange(AROUND) * 2.0 * np.pi / AROUND
    first, last = low.point(angles), high.point(angles)
    spots, share, faces = [], [], []
    # A ring more at each end, tucked in under the arm and under the hand: no pinholes where the edges meet.
    for row in range(-1, ROWS + 2):
        part = min(max(row / ROWS, 0.0), 1.0)
        ease = part * part * (3.0 - 2.0 * part)
        ring = first * (1.0 - ease) + last * ease
        if row in (-1, ROWS + 1):
            ring = low.middle + (ring - low.middle) * 0.96
        spots.append(np.c_[ring, np.full(AROUND, low.at + (high.at - low.at) * part + (row - part * ROWS) * 0.006)])
        share += [ease] * AROUND
    for row in range(ROWS + 2):
        for k in range(AROUND):
            a, b = row * AROUND + k, row * AROUND + (k + 1) % AROUND
            faces += [(a, b, a + AROUND), (b, b + AROUND, a + AROUND)]
    out = np.c_[np.cos(angles), np.sin(angles), np.zeros(AROUND)]
    return np.concatenate(spots), np.tile(out, (ROWS + 3, 1)), np.array(faces), np.array(share)


def lent_hand(lender, spots, begin, high, middle):
    """The lender's hand past `begin`, its edge on the section `high`, moved to `middle`: points, normals, faces."""
    past = lender.held & (spots[:, 2] > begin)
    faces = lender.faces[past[lender.faces].any(1) & lender.near[lender.faces].all(1)]
    used, index = np.unique(faces, return_inverse=True)
    spots, normals = spots[used], lender.arrays["NORMAL"][used] @ lender.turn
    under = spots[:, 2] < begin
    spots[under] = high.snap(spots[under])
    spots[:, :2] += middle - high.middle
    # Its light goes over to the bridge's at the edge: no line in the toon's bands.
    out = np.c_[spots[:, :2] - middle, np.zeros(len(spots))]
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    near = np.clip(1.0 - (spots[:, 2:] - begin) / 0.015, 0.0, 1.0)
    return spots, normals * (1.0 - near) + out * near, index.reshape(-1, 3)


def lend(owner, lender, size, cut, width):
    """The lender's hand and the skin that leads to it as the owner's points: the grown arrays, the faces, the arm's end."""
    own = lender.own * size
    high = Section(own, lender.faces[lender.near[lender.faces].all(1)], cut + width)
    low = Section(owner.own, owner.faces[owner.near[owner.faces].all(1)], cut)
    spots, normals, faces = lent_hand(lender, own, cut + width, high, low.middle)
    high.middle = low.middle
    skin_spots, skin_normals, skin_faces, share = bridge(low, high)
    a, b, c = skin_spots[skin_faces[AROUND * 4]]
    # The faces look out in the mesh's own space.
    if np.cross(b - a, c - a) @ skin_normals[skin_faces[AROUND * 4, 0]] * np.linalg.det(owner.turn) < 0.0:
        skin_faces = skin_faces[:, ::-1]
    pull = owner.pull_at(cut)
    by_hand = np.r_[np.ones(len(spots)), pull + (1.0 - pull) * share]
    normals = np.concatenate([normals, skin_normals])
    normals /= np.linalg.norm(normals, axis=1, keepdims=True)
    palm = np.flatnonzero(owner.near & (owner.own[:, 2] > -0.05) & (owner.own[:, 2] < 0.09))
    texel = owner.arrays["TEXCOORD_0"][palm[np.argmin(np.linalg.norm(owner.colour[palm] - owner.skin(), axis=1))]]
    count = len(by_hand)
    rows = {
        "POSITION": np.concatenate([spots, skin_spots]) @ owner.turn.T + owner.root,
        "NORMAL": normals @ owner.turn.T,
        "TEXCOORD_0": np.tile(texel, (count, 1)),
        "JOINTS_0": np.tile([owner.bone, owner.arm, 0, 0], (count, 1)),
        "WEIGHTS_0": np.c_[by_hand, 1.0 - by_hand, np.zeros((count, 2))],
    }
    return rows, np.concatenate([faces, skin_faces + len(spots)]), low


def cleaned(image, hands, cut):
    """The picture with the blots of `hands`' skin and forearms painted over, their tone led to the skin's by `cut`."""
    high, wide = image.shape[:2]
    mask, near_cut = Image.new("L", (wide, high), 0), Image.new("L", (wide, high), 0)
    draw, fade = ImageDraw.Draw(mask), ImageDraw.Draw(near_cut)
    for hand in hands:
        for face in hand.faces[(hand.near & (hand.own[:, 2] > -SLEEVE))[hand.faces].all(1)]:
            corners = [(u * wide, v * high) for u, v in hand.arrays["TEXCOORD_0"][face]]
            draw.polygon(corners, fill=255, outline=255)
            share = int(np.clip(1.0 + (hand.own[face, 2].mean() - cut) / TONE, 0.0, 1.0) * 255)
            fade.polygon(corners, fill=share, outline=share)
    skin = hands[0].skin()
    dark = image.mean(2) < skin.mean() * BLOT
    # A blot's soft edge goes with it.
    blot = np.asarray(Image.fromarray((dark * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))) > 0
    inside = np.asarray(mask) > 0
    warm = image[..., 0] - image[..., 2] > 0.05
    near = distance_transform_edt(~(inside & warm & ~blot), return_distances=False, return_indices=True)
    out = image.copy()
    paint = inside & blot
    out[paint] = image[near[0][paint], near[1][paint]]
    share = np.asarray(near_cut.filter(ImageFilter.GaussianBlur(3))).astype(np.float32)[..., None] / 255.0
    share = share * ((inside & warm) | paint)[..., None]
    print("blots painted over:", int(paint.sum()), "texels")
    return out * (1.0 - share) + skin * share


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--right", required=True)
    ap.add_argument("--left", required=True)
    ap.add_argument("--palms", required=True, nargs=4, type=lambda way: [float(x) for x in way.split(",")])
    ap.add_argument("--size", type=float, default=1.0)
    ap.add_argument("--cut", type=float, default=CUT, help="where his own arm ends, along the hand from the wrist (metres)")
    ap.add_argument("--bridge", type=float, default=BRIDGE, help="the new skin's length to the lent hand (metres)")
    args = ap.parse_args()
    glb = Glb(args.src)
    prim = glb.j["meshes"][0]["primitives"][0]
    hands = [Hand(glb, side, palm) for side, palm in zip(("Right", "Left"), args.palms)]
    lenders = [Hand(Glb(path), side, palm) for side, path, palm in zip(("Right", "Left"), (args.right, args.left), args.palms[2:])]
    lent = [lend(hand, lender, args.size, args.cut, args.bridge) for hand, lender in zip(hands, lenders)]
    base, faces = hands[0].arrays, hands[0].faces
    for hand, (_, _, end) in zip(hands, lent):
        past = hand.near & (hand.own[:, 2] > args.cut)
        faces = faces[~past[faces].all(1)]
        # The arm's light goes over to the new skin's before the cut: no line across the wrist.
        out = np.c_[hand.own[:, :2] - end.middle, np.zeros(len(hand.own))]
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
        share = np.where(hand.near, np.clip(1.0 + (hand.own[:, 2] - args.cut) / 0.03, 0.0, 1.0), 0.0)[:, None]
        light = base["NORMAL"] * (1.0 - share) + (out @ hand.turn.T) * share
        base["NORMAL"] = light / np.maximum(np.linalg.norm(light, axis=1, keepdims=True), 1e-9)
        # The last ring of his own arm on one section, held as the skin that goes on from it.
        base["POSITION"][past] = end.snap(hand.own[past]) @ hand.turn.T + hand.root
        base["JOINTS_0"][past] = [hand.bone, hand.arm, 0, 0]
        base["WEIGHTS_0"][past] = [hand.pull_at(args.cut), 1.0 - hand.pull_at(args.cut), 0.0, 0.0]
    grown = {key: [base[key]] for key in KEYS}
    index, count = [faces], len(base["POSITION"])
    for rows, own, _ in lent:
        for key in KEYS:
            grown[key].append(rows[key])
        index.append(own + count)
        count += len(rows["POSITION"])
        print("a hand lent:", len(own), "faces")
    arrays = {key: np.concatenate(rows) for key, rows in grown.items()}
    arrays["indices"] = np.concatenate(index).reshape(-1)
    glb.j["meshes"][0]["primitives"][0] = glb.add_prim(arrays, prim["material"])
    info = glb.j["images"][0]
    buffer = io.BytesIO()
    kind = "PNG" if info.get("mimeType") == "image/png" else "JPEG"
    picture = hands[0].image if hands[0].gloved() else cleaned(hands[0].image, hands, args.cut)
    Image.fromarray((picture * 255.0).round().astype(np.uint8)).save(buffer, format=kind, quality=93)
    info["bufferView"] = glb.add_view(buffer.getvalue())
    glb.save(args.out)


if __name__ == "__main__":
    main()
