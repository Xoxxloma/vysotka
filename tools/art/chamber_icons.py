"""Task 30 (the author's tasks/30_perks.md, «Карточки»; the lead's slice A): the
drum's chamber icons from the generated neon cards - white lines on black -
cleaned, made vector and evened out: one size, one line width. The same vector
is the icon on the drum, over the hero, on the cursor and on the augment's card;
the colour, the glow, the flicker and the turn are the engine's (by the type).

Each card as assets/perks/picks.json chooses it (the author's picks; its paths
of assets/perks - not the highest number: some second passes were kept):
  1. the white lines by a threshold, the background's noise and gradient gone
     (neverov_break's grey) - small specks dropped;
  2. their centre lines (a skeleton), traced into polylines, short spurs pruned,
     simplified; a filled blob (the atom's nucleus, the jammer's spark) a dot;
  3. all of it fitted, centred, into one box; stroked at one width;
  4. the cursed gear: its fragments no bigger than a tooth, 6-8 of them flying
     out of the gap between its halves (the task says so).
Out: game/art/ui/chambers/<module id>.svg and .png (white on transparent,
SIZE px, drawn from the same vector, supersampled) and <id>_small.png (the same
vector at SMALL_SIZE with a thicker line, for the drum's circle, over the hero
and the cursor).

  .venv/Scripts/python.exe tools/art/chamber_icons.py [--out <dir>] [--sheet <out.jpg>]
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from skimage.measure import find_contours
from skimage.morphology import skeletonize

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "game", "art", "ui", "chambers")
# The cards' names -> the modules' ids (ModuleDb), and the specials.
FROM_CARDS = {
    "swift": "lunge", "jammer": "stun", "arrester": "chain", "kerogaz": "arson",
    "casing": "casing", "korchatov": "heartburst", "kinetic": "kinetic",
    "chapaev": "chapaev", "recycler": "utilizer", "neverov_break": "neverov_break",
    "counter": "counter", "barrier": "screen", "five_year": "five_year",
    "empty": "empty", "sealed": "sealed",
    # Task 34 (rules §8яо): the author's picks of 9 Dec.
    "decoy": "decoy", "thorns": "thorns",
    # Task 34.2 (rules §8яо.2): «Четвёртое измерение», the author's pick of 9 Dec.
    "slowtime": "slowtime",
}
# The author's own three (picks.json's cards by these names).
FROM_AUTHOR = ("wave", "nozzle", "cursed")
PICKS = os.path.join(ROOT, "assets", "perks", "picks.json")
# The box every icon is fitted into (its longer side), the line's width - both
# of the canvas; the PNG's size and its supersampling.
FIT = 0.80
WIDTH = 0.03
SIZE = 256
SUPER = 4
# The same vector for the small places (the drum's circle, over the hero, the
# cursor: 20-40 px on the screen) - its line this much of the canvas.
SMALL_SIZE = 128
SMALL_WIDTH = 0.055
SMALL_SUFFIX = "_small"
# A white line: brighter than this (0-255) after the background's gradient is
# taken off; specks under SPECK pixels (of the 1024 source) dropped.
THRESHOLD = 150
SPECK = 60
# Spurs of the skeleton (a branch from an end to a junction) this many of the
# lines' half-widths long or shorter cut - a thick line's skeleton grows them
# about one half-width long; a real stroke is longer. The mask smoothed this
# much (pixels) before its skeleton.
SPUR = 2.4
SMOOTH = 1.6
# A blob: thicker than this many times the lines' median half-width.
BLOB = 2.4
# A filled round part no bigger than this share of the source: a dot.
DOT_MOST = 0.12
# Icons the skeleton draws rough (the swift's feathers - double lines close
# together; the atom's orbits crossing tight; the checkers' rims): their own
# outline instead (the lead), its stroke brought to WIDTH (outline_of).
OUTLINE = {"lunge", "heartburst", "chapaev"}
# The polylines' simplification (source pixels).
TOLERANCE = 1.6
# The cursed gear: its fragments (the parts but the two largest) - how many in
# all, their size against a tooth.
FRAGMENTS = 7
TOOTH = 0.17
RIM = 0.8
# How far they fly: from the gear's middle, of its radius.
FLY = (1.0, 1.32)
# Their fan round each of the source's bearings (degrees between neighbours).
SPREAD = 26.0


def source_of(name):
    with open(PICKS, encoding="utf-8") as f:
        picks = json.load(f)["cards"]
    return os.path.join(ROOT, "assets", "perks", picks[name])


def mask_of(path):
    """The white lines: the background's slow gradient taken off, a threshold,
    specks dropped."""
    grey = np.asarray(Image.open(path).convert("L"), dtype=np.float32)
    # The background's level: a low percentile round each place (the lines are
    # sparse; a big white part - the atom's nucleus - is no background).
    background = ndimage.percentile_filter(grey[::8, ::8], 20, size=15)
    background = np.kron(background, np.ones((8, 8), dtype=np.float32))[: grey.shape[0], : grey.shape[1]]
    lifted = grey - np.minimum(background, 120.0)
    mask = lifted > THRESHOLD
    labels, count = ndimage.label(mask)
    sizes = ndimage.sum(mask, labels, range(1, count + 1))
    for index, size in enumerate(sizes):
        if size < SPECK:
            mask[labels == index + 1] = False
    return ndimage.binary_closing(mask, iterations=1)


NEIGHBOURS = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]


def trace(skeleton):
    """The skeleton's pixels as polylines: from every end or junction along
    each branch to the next; loops with neither traced round."""
    points = set(zip(*np.nonzero(skeleton)))

    def around(p):
        return [(p[0] + dy, p[1] + dx) for dy, dx in NEIGHBOURS if (p[0] + dy, p[1] + dx) in points]

    degree = {p: len(around(p)) for p in points}
    nodes = {p for p, d in degree.items() if d != 2}
    used = set()
    lines = []
    for start in nodes:
        for nxt in around(start):
            edge = frozenset((start, nxt))
            if edge in used:
                continue
            used.add(edge)
            line = [start, nxt]
            prev, cur = start, nxt
            while cur not in nodes:
                options = [q for q in around(cur) if q != prev and frozenset((cur, q)) not in used]
                if not options:
                    break
                q = options[0]
                used.add(frozenset((cur, q)))
                line.append(q)
                prev, cur = cur, q
            lines.append(line)
    # Loops: pixels of degree 2 never reached.
    seen = {p for line in lines for p in line}
    for p in points:
        if p in seen or degree[p] != 2:
            continue
        line = [p]
        seen.add(p)
        prev, cur = None, p
        while True:
            options = [q for q in around(cur) if q != prev and q not in seen]
            if not options:
                break
            prev, cur = cur, options[0]
            seen.add(cur)
            line.append(cur)
        line.append(p)
        lines.append(line)
    return lines, degree


def length(line):
    return sum(math.dist(a, b) for a, b in zip(line, line[1:]))


def rdp(line, tolerance):
    if len(line) < 3:
        return line
    a, b = np.array(line[0], float), np.array(line[-1], float)
    ab = b - a
    norm = np.hypot(*ab)
    best, index = -1.0, 0
    for i in range(1, len(line) - 1):
        p = np.array(line[i], float)
        d = abs(ab[0] * (a[1] - p[1]) - ab[1] * (a[0] - p[0])) / norm if norm > 0 else np.hypot(*(p - a))
        if d > best:
            best, index = d, i
    if best <= tolerance:
        return [line[0], line[-1]]
    return rdp(line[: index + 1], tolerance)[:-1] + rdp(line[index:], tolerance)


def chaikin(line, rounds=2):
    closed = line[0] == line[-1]
    pts = [np.array(p, float) for p in line]
    for _ in range(rounds):
        if len(pts) < 3:
            break
        out = [pts[0]] if not closed else []
        for a, b in zip(pts, pts[1:]):
            out += [0.75 * a + 0.25 * b, 0.25 * a + 0.75 * b]
        out = out + ([pts[-1]] if not closed else [out[0]])
        pts = out
    return [tuple(p) for p in pts]


def prune(skeleton, longest):
    """Cut the skeleton's spurs: a branch from an end to a junction shorter
    than `longest` pixels goes (its junction kept); twice, as a cut can leave
    a new spur."""
    skeleton = skeleton.copy()
    for _ in range(2):
        points = set(zip(*np.nonzero(skeleton)))
        around = lambda p: [(p[0] + dy, p[1] + dx) for dy, dx in NEIGHBOURS if (p[0] + dy, p[1] + dx) in points]
        for end in [p for p in points if len(around(p)) == 1]:
            path = [end]
            prev, cur = None, end
            while True:
                nxt = [q for q in around(cur) if q != prev]
                if len(nxt) != 1 or len(around(nxt[0])) >= 3:
                    joined = len(nxt) == 1
                    break
                prev, cur = cur, nxt[0]
                path.append(cur)
                if len(path) > longest:
                    joined = False
                    break
            if joined and len(path) <= longest:
                for q in path:
                    skeleton[q] = False
                    points.discard(q)
    return skeleton


def joined(lines, degree, reach):
    """The traced branches joined through their junctions: the junctions within
    `reach` of each other one knot (its middle), and at each knot the branches
    paired by the straightest way on - so a crossing is two smooth lines, not
    four with kinks (a bridge between two crossings kept: a line's own piece)."""
    junctions = [p for p, d in degree.items() if d >= 3]
    knot_of = {}
    knots = []
    for p in junctions:
        for k, members in enumerate(knots):
            if any(math.dist(p, q) <= reach for q in members):
                members.append(p)
                knot_of[p] = k
                break
        else:
            knot_of[p] = len(knots)
            knots.append([p])
    middles = [tuple(np.mean(np.array(m, float), axis=0)) for m in knots]
    edges = []
    for line in lines:
        a, b = knot_of.get(line[0]), knot_of.get(line[-1])
        pts = [tuple(map(float, q)) for q in line]
        if a is not None:
            pts[0] = middles[a]
        if b is not None:
            pts[-1] = middles[b]
        edges.append({"pts": pts, "knots": (a, b)})
    # The ends at each knot, with their way out of it.
    at_knot = {}
    for i, edge in enumerate(edges):
        for side in (0, 1):
            k = edge["knots"][side]
            if k is None:
                continue
            pts = edge["pts"] if side == 0 else edge["pts"][::-1]
            far = pts[-1]
            for q in pts[1:]:
                if math.dist(q, pts[0]) >= reach * 1.5:
                    far = q
                    break
            way = np.array(far) - np.array(pts[0])
            norm = np.linalg.norm(way)
            at_knot.setdefault(k, []).append((i, side, way / norm if norm > 0 else way))
    partner = {}
    for k, ends in at_knot.items():
        pairs = []
        for x in range(len(ends)):
            for y in range(x + 1, len(ends)):
                if ends[x][0] == ends[y][0]:
                    continue
                pairs.append((float(np.dot(ends[x][2], ends[y][2])), x, y))
        pairs.sort()
        taken = set()
        for dot, x, y in pairs:
            if dot > -0.6 or x in taken or y in taken:
                continue
            taken.update((x, y))
            ex, ey = (ends[x][0], ends[x][1]), (ends[y][0], ends[y][1])
            partner[ex] = ey
            partner[ey] = ex
    # Walk the chains of paired edges into polylines.
    done = set()
    out = []
    for start in range(len(edges)):
        if start in done:
            continue
        # Back to a free end (or round a loop).
        i, side = start, 0
        seen = set()
        while (i, side) in partner and i not in seen:
            seen.add(i)
            j, s = partner[(i, side)]
            i, side = j, 1 - s
        chain = []
        i, entered = i, side
        while i not in done:
            done.add(i)
            pts = edges[i]["pts"] if entered == 0 else edges[i]["pts"][::-1]
            chain += pts if not chain else pts[1:]
            leave = (i, 1 - entered)
            if leave not in partner:
                break
            j, s = partner[leave]
            i, entered = j, s
        out.append(chain)
    return out


def vector_of(mask, spur=None, tolerance=None):
    """{"lines": [[(x, y)...]], "dots": [(x, y, r)]} in source pixels; the lines'
    half-width measured."""
    mask = ndimage.gaussian_filter(mask.astype(np.float32), SMOOTH) > 0.5
    dots = []
    # A filled round part (the atom's nucleus): a dot, before the skeleton.
    labels, count = ndimage.label(mask)
    for index in range(1, count + 1):
        part = labels == index
        ys, xs = np.nonzero(part)
        h, w = np.ptp(ys) + 1, np.ptp(xs) + 1
        if max(h, w) < DOT_MOST * mask.shape[0] and 0.8 < h / w < 1.25 and part.sum() / float(h * w) > 0.55:
            dots.append((float(xs.mean()), float(ys.mean()), math.sqrt(part.sum() / math.pi)))
            mask &= ~part
    distance = ndimage.distance_transform_edt(mask)
    skeleton = skeletonize(mask)
    half = float(np.median(distance[skeleton])) if skeleton.any() else 2.0
    # Blobs: the parts of a component far thicker than its lines.
    thick = distance > half * BLOB
    labels, count = ndimage.label(thick)
    for index in range(1, count + 1):
        part = labels == index
        if part.sum() < 4:
            continue
        grown = ndimage.binary_dilation(part, iterations=int(half * BLOB) + 1) & mask
        ys, xs = np.nonzero(grown)
        dots.append((float(xs.mean()), float(ys.mean()), math.sqrt(grown.sum() / math.pi)))
        skeleton &= ~ndimage.binary_dilation(grown, iterations=2)
    skeleton = prune(skeleton, int((spur or SPUR) * half + 0.5))
    lines, degree = trace(skeleton)
    kept = []
    for line in joined(lines, degree, max(2.0 * half, 6.0)):
        if length(line) < 2.0:
            continue
        xy = [(p[1], p[0]) for p in line]
        kept.append(chaikin(rdp(xy, tolerance or TOLERANCE), 3))
    return {"lines": kept, "dots": dots, "half": half}


def fitted(vector):
    """Into the canvas' unit box: the longer side FIT, centred."""
    pts = [p for line in vector["lines"] for p in line] + [(x + s * r, y + t * r) for x, y, r in vector["dots"] for s in (-1, 1) for t in (-1, 1)]
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    lo_x, hi_x, lo_y, hi_y = min(xs), max(xs), min(ys), max(ys)
    scale = FIT / max(hi_x - lo_x, hi_y - lo_y)
    cx, cy = (lo_x + hi_x) / 2.0, (lo_y + hi_y) / 2.0
    move = lambda p: (0.5 + (p[0] - cx) * scale, 0.5 + (p[1] - cy) * scale)
    return {
        "lines": [[move(p) for p in line] for line in vector["lines"]],
        "dots": [(*move((x, y)), max(r * scale, WIDTH * 0.6)) for x, y, r in vector["dots"]],
    }


def gear_fragments(vector, mask):
    """The cursed gear: its two halves kept; its fragments (the other parts)
    shrunk to a tooth and multiplied to FRAGMENTS, flying out of the gap - up
    and down from between the halves."""
    labels, count = ndimage.label(mask)
    sizes = ndimage.sum(mask, labels, range(1, count + 1))
    order = np.argsort(sizes)[::-1]
    halves = [labels == order[0] + 1, labels == order[1] + 1]
    boxes = [np.argwhere(h) for h in halves]
    # A fragment: a part out at the gear's rim or past it (its middle farther
    # than RIM of the gear's radius from its middle); an inner arc of a half is
    # the gear's own.
    both = np.vstack(boxes)
    middle = ((both[:, 0].min() + both[:, 0].max()) / 2.0, (both[:, 1].min() + both[:, 1].max()) / 2.0)
    radius = max(np.ptp(both[:, 0]), np.ptp(both[:, 1])) / 2.0

    def inside(part):
        ys, xs = np.nonzero(part)
        return math.hypot(ys.mean() - middle[0], xs.mean() - middle[1]) < RIM * radius
    pieces = [labels == i + 1 for i in order[2:] if sizes[i] >= SPECK and not inside(labels == i + 1)]
    gear_span = max(np.ptp(b[:, 1]) for b in boxes)
    # The gap: between the halves' facing edges, at their middle height.
    left, right = sorted(boxes, key=lambda b: b[:, 1].mean())
    gap = ((left[:, 1].max() + right[:, 1].min()) / 2.0, (left[:, 0].mean() + right[:, 0].mean()) / 2.0)
    keep = lambda line: not any(piece[int(round(y)), int(round(x))] for piece in pieces for x, y in line[:: max(1, len(line) // 4)] if 0 <= int(round(y)) < mask.shape[0] and 0 <= int(round(x)) < mask.shape[1])
    lines = [line for line in vector["lines"] if keep(line)]
    shapes = []
    for piece in pieces:
        sub = vector_of(piece)
        ys, xs = np.nonzero(piece)
        centre = (xs.mean(), ys.mean())
        shapes.append([[(x - centre[0], y - centre[1]) for x, y in line] for line in sub["lines"]])
    if not shapes:
        return vector
    tooth = TOOTH * gear_span
    # Each shape at a tooth's size.
    normal = []
    for shape in shapes:
        pts = [p for line in shape for p in line]
        span = max(max(p[0] for p in pts) - min(p[0] for p in pts), max(p[1] for p in pts) - min(p[1] for p in pts), 1.0)
        k = tooth / span
        normal.append([[(x * k, y * k) for x, y in line] for line in shape])
    # The ways they fly: the source's own fragments' bearings from the gear's
    # middle (out of the gap, up one side and down the other), each fan spread.
    bearings = []
    for piece in pieces:
        ys, xs = np.nonzero(piece)
        bearings.append(math.atan2(ys.mean() - middle[0], xs.mean() - middle[1]))
    rng = np.random.default_rng(30)
    out = list(lines)
    for i in range(FRAGMENTS):
        base = bearings[i % len(bearings)]
        round_index = i // len(bearings)
        angle = base + math.radians((round_index - 1) * SPREAD + rng.uniform(-5.0, 5.0))
        reach = radius * (FLY[0] + (FLY[1] - FLY[0]) * rng.uniform(0.0, 1.0))
        at = (middle[1] + math.cos(angle) * reach, middle[0] + math.sin(angle) * reach)
        shape = normal[i % len(normal)]
        turn = rng.uniform(0.0, math.tau)
        size = rng.uniform(0.7, 1.0)
        c, s = math.cos(turn) * size, math.sin(turn) * size
        out += [[(at[0] + x * c - y * s, at[1] + x * s + y * c) for x, y in line] for line in shape]
    return {"lines": out, "dots": vector["dots"], "half": vector["half"]}


def outline_of(mask, width):
    """The source's own outline (OUTLINE icons): the lines' raster fitted into
    the box, its stroke grown or thinned to `width` (of the canvas), traced
    into closed contours - a filled shape, holes by the even-odd rule."""
    mask = ndimage.gaussian_filter(mask.astype(np.float32), SMOOTH) > 0.5
    distance = ndimage.distance_transform_edt(mask)
    skeleton = skeletonize(mask)
    own = 2.0 * float(np.median(distance[skeleton]))
    ys, xs = np.nonzero(mask)
    span = max(np.ptp(xs), np.ptp(ys)) + own
    k = FIT / span
    want = width / k
    if want > own:
        grow = int(round((want - own) / 2.0))
        mask = ndimage.binary_dilation(mask, structure=_disk(grow)) if grow > 0 else mask
    elif want < own:
        shrink = int(round(min((own - want) / 2.0, own * 0.2)))
        mask = ndimage.binary_erosion(mask, structure=_disk(shrink)) if shrink > 0 else mask
    ys, xs = np.nonzero(mask)
    cx, cy = (xs.min() + xs.max()) / 2.0, (ys.min() + ys.max()) / 2.0
    k = FIT / (max(np.ptp(xs), np.ptp(ys)) + 1.0)
    padded = np.pad(mask, 2)
    fills = []
    for contour in find_contours(padded.astype(np.float32), 0.5):
        pts = [(c - 2.0, r - 2.0) for r, c in contour]
        pts = rdp(pts, 0.7)
        if len(pts) < 3:
            continue
        fills.append([(0.5 + (x - cx) * k, 0.5 + (y - cy) * k) for x, y in pts])
    return {"lines": [], "dots": [], "fills": fills}


def _disk(r):
    y, x = np.ogrid[-r : r + 1, -r : r + 1]
    return x * x + y * y <= r * r


def svg_of(icon):
    w = WIDTH * SIZE
    parts = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % (SIZE, SIZE, SIZE, SIZE),
             '<g fill="none" stroke="#ffffff" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round">' % w]
    for line in icon["lines"]:
        d = " ".join("%.2f,%.2f" % (x * SIZE, y * SIZE) for x, y in line)
        parts.append('<polyline points="%s"/>' % d)
    parts.append("</g>")
    if icon.get("fills"):
        d = " ".join("M " + " L ".join("%.2f,%.2f" % (x * SIZE, y * SIZE) for x, y in poly) + " Z" for poly in icon["fills"])
        parts.append('<path d="%s" fill="#ffffff" fill-rule="evenodd"/>' % d)
    for x, y, r in icon["dots"]:
        parts.append('<circle cx="%.2f" cy="%.2f" r="%.2f" fill="#ffffff"/>' % (x * SIZE, y * SIZE, r * SIZE))
    parts.append("</svg>")
    return "\n".join(parts) + "\n"


def png_of(icon, size=SIZE, width=WIDTH):
    big = size * SUPER
    image = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(image)
    w = width * big
    for line in icon["lines"]:
        pts = [(x * big, y * big) for x, y in line]
        draw.line(pts, fill=255, width=max(1, int(round(w))))
        for x, y in pts:
            draw.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    for x, y, r in icon["dots"]:
        draw.ellipse((x * big - r * big, y * big - r * big, x * big + r * big, y * big + r * big), fill=255)
    if icon.get("fills"):
        odd = np.zeros((big, big), dtype=bool)
        for poly in icon["fills"]:
            one = Image.new("1", (big, big), 0)
            ImageDraw.Draw(one).polygon([(x * big, y * big) for x, y in poly], fill=1)
            odd ^= np.asarray(one, dtype=bool)
        image = Image.fromarray(np.maximum(np.asarray(image), odd.astype(np.uint8) * 255))
    alpha = image.resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def main():
    global OUT
    if "--out" in sys.argv:
        OUT = os.path.abspath(sys.argv[sys.argv.index("--out") + 1])
    os.makedirs(OUT, exist_ok=True)
    jobs = dict(FROM_CARDS)
    jobs.update({name: name for name in FROM_AUTHOR})
    made = {}
    for source_name, module in sorted(jobs.items(), key=lambda kv: kv[1]):
        path = source_of(source_name)
        mask = mask_of(path)
        if module in OUTLINE:
            icon = outline_of(mask, WIDTH)
            small = outline_of(mask, SMALL_WIDTH)
            vector = {"half": 0.0}
        else:
            vector = vector_of(mask)
            if module == "cursed":
                vector = gear_fragments(vector, mask)
            icon = fitted(vector)
            small = icon
        with open(os.path.join(OUT, module + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(svg_of(icon))
        png_of(icon).save(os.path.join(OUT, module + ".png"))
        png_of(small, SMALL_SIZE, SMALL_WIDTH).save(os.path.join(OUT, module + SMALL_SUFFIX + ".png"))
        made[module] = (os.path.relpath(path, ROOT), len(icon["lines"]) + len(icon.get("fills", [])), len(icon["dots"]), vector["half"])
        print("ICON %-14s from %-60s lines %3d dots %d half-width %.1f" % (module, made[module][0], made[module][1], made[module][2], made[module][3]))
    if "--sheet" in sys.argv:
        out = sys.argv[sys.argv.index("--sheet") + 1]
        names = sorted(made)
        cols = 6
        rows = (len(names) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * 270, rows * 290), (14, 16, 20))
        d = ImageDraw.Draw(sheet)
        for i, name in enumerate(names):
            x, y = (i % cols) * 270, (i // cols) * 290
            icon = Image.open(os.path.join(OUT, name + ".png"))
            sheet.paste(icon, (x + 7, y + 27), icon)
            d.text((x + 8, y + 6), name, fill=(220, 220, 220))
            d.rectangle((x + 7, y + 27, x + 7 + SIZE, y + 27 + SIZE), outline=(60, 60, 70))
        sheet.save(out, quality=92)


if __name__ == "__main__":
    main()
