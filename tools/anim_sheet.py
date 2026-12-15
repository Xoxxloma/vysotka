# The animation sheet's pages (the author's plan 26, A1): from what
# tools/anim_sheet.gd wrote - report.json, a picture per clip (4 sides x 8
# frames), the walks' frames - the pages to look at, the marks' list, the GIFs.
#
#   python tools/anim_sheet.py <out dir> [--keep]
#
# The intermediate pictures (<out>/<who>/: each clip's, the walks' frames) are
# deleted once the pages and GIFs are made, unless --keep.
#
# Out, in <out>/sheet/:
#   marks.md               every mark: who, clip, what, frame, number, severity
#   <who>_<n>.jpg          the clips, the marked ones first; the marked frames framed
#   gif/<who>_<walk>.gif   the walks and runs in real tempo (30 fps of 60)
#   finds.jpg              the author's five finds, each its own frame
import json
import os
import sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1]
KEEP = "--keep" in sys.argv[2:]
SHEET = os.path.join(OUT, "sheet")
os.makedirs(os.path.join(SHEET, "gif"), exist_ok=True)
REPORT = {}
for name in ["report.json", "report_shelter.json"]:
    path = os.path.join(OUT, name)
    if os.path.exists(path):
        REPORT.update(json.load(open(path, encoding="utf-8")))
# The cast's own order (the main role of a model before the roles borrowing it).
CAST = ["hero", "creep", "brute", "shooter", "jumper", "kamikaze", "support", "boss", "brigade_worker", "loader", "fixer",
        "welder", "inspector", "fused", "shock", "teacher", "engineer", "doctor"]
REPORT = dict(sorted(REPORT.items(), key=lambda kv: CAST.index(kv[0]) if kv[0] in CAST else len(CAST)))

FONT = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 16)
SMALL = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 13)
BOLD = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 19)
BIG = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 26)
BG = (16, 18, 22)
INK = (230, 232, 236)
SOFT = (160, 167, 177)
# The marks' colours on a tool's page: never the game's danger red.
SEVERITY = {"блокер": (255, 196, 64), "важно": (240, 220, 140), "смотреть": (150, 200, 255), "мелочь": (170, 170, 170)}
ORDER = ["блокер", "важно", "смотреть", "мелочь"]
ANGLES = ["спереди", "сзади", "сбоку", "игровая камера"]
PER_CYCLE = 8
SCALE = 0.5
CLIPS_PER_PAGE = 5


def safe(name):
    bad = '<>:"/\\|?*'
    return "".join("_" if c in bad else c for c in name)


def severity_rank(marks):
    ranks = [ORDER.index(m["severity"]) for m in marks if m["severity"] in ORDER]
    return min(ranks) if ranks else len(ORDER)


EDGE_MARK = 1.0
# Rules §8и.2 (c3d2959): in a blend (0.3 s) a wrist may dip under the desk's top by
# less than 2 cm (QA's trio15, test_ally_figure BLEND_DEPTH); the sheet marks past that.
BLEND_DESK_M = 0.02


def skin_places(info):
    """The skin's stretched places of a character: bone -> clips over +100 %."""
    places = {}
    for clip, n in info.get("clips", {}).items():
        bones = n.get("edge_bones") or {n.get("edge_bone", "?"): n.get("edge_stretch", 0.0)}
        for bone, share in bones.items():
            if share > EDGE_MARK:
                places.setdefault(bone, []).append((share, clip, n.get("edge_stretch_frame", -1)))
    return places


def skin_marks(who, info):
    """One mark per character and place: the same place stretches in every clip
    (the linear skin's elbows and shoulders at +30 % everywhere; the mark from +100 %)."""
    out = []
    total = len(info.get("clips", {}))
    for bone, hits in sorted(skin_places(info).items(), key=lambda kv: -max(h[0] for h in kv[1])):
        worst = max(hits)
        severity = "важно" if len(hits) * 2 >= total else "смотреть"
        out.append((ORDER.index(severity), who, f"кожа ({len(hits)} из {total} клипов)",
                    f"кожа у {bone} растянута до +{worst[0] * 100:.0f} % (хуже всего: {worst[1]})", f"кадр {worst[2]}",
                    f"{worst[0]:.3g}", severity))
    return out


# Roles on one model share its clips (the brute's: the Brigade's worker, the
# loader; the shooter's: the fixer, the welder; ...): each clip shown and marked
# once, under the first role that has it, the others named with it. Their walks
# differ (their speeds): those stay each role's.
OWNER = {}
ALSO = {}
for who, info in REPORT.items():
    model = info.get("model", who)
    for clip in info.get("clips", {}):
        key = (model, clip)
        if key not in OWNER:
            OWNER[key] = who
        elif OWNER[key] != who and who not in ALSO.setdefault(OWNER[key], []):
            ALSO[OWNER[key]].append(who)


def shown(who, info, clip):
    return OWNER.get((info.get("model", who), clip)) == who


def role_label(who):
    return who + (f" (те же клипы: {', '.join(ALSO[who])})" if who in ALSO else "")


def owns_any(who, info):
    return any(shown(who, info, c) for c in info.get("clips", {}))


# --- the marks' list ---------------------------------------------------------------
rows = []
for who, info in REPORT.items():
    if "error" in info:
        rows.append((len(ORDER), who, "—", info["error"], "", "", "ошибка"))
        continue
    for clip, numbers in info.get("clips", {}).items():
        if not shown(who, info, clip):
            continue
        for mark in numbers.get("marks", []):
            frame = mark["frame"]
            shot = ""
            if frame >= 0 and numbers.get("shots"):
                nearest = min(range(len(numbers["shots"])), key=lambda k: abs(numbers["shots"][k] - frame))
                shot = f"кадр {frame} (на листе №{nearest + 1})"
            rows.append((ORDER.index(mark["severity"]) if mark["severity"] in ORDER else len(ORDER), role_label(who), clip, mark["what"],
                         shot, f"{mark['value']:.3g}", mark["severity"]))
    if owns_any(who, info):
        for row in skin_marks(role_label(who), info):
            rows.append(row)
    for pair, blend in info.get("transitions", {}).items():
        if blend["forearm_depth_m"] >= BLEND_DESK_M:
            depth = blend["forearm_depth_m"]
            deep = f"на {depth * 100:.0f} см (правило §8и.2: меньше {BLEND_DESK_M * 100:.0f})"
            rows.append((0 if depth > 0.03 else 1, who, f"переход {pair}", f"предплечье сквозь стол {deep}",
                         "смешивание 0.3 с", f"{depth:.3g}", "блокер" if depth > 0.03 else "важно"))
        if blend["jump_m"] > 0.10:
            rows.append((1, who, f"переход {pair}", f"кисть прыгает {blend['jump_m'] * 100:.0f} см за кадр", "смешивание 0.3 с",
                         f"{blend['jump_m']:.3g}", "важно"))
    for label, walk in info.get("walks", {}).items():
        if walk.get("jump_m", 0.0) > 0.10:
            rows.append((1, role_label(who), f"ход {label}", f"переход стойка → ход: {walk['jump_part']} прыгает {walk['jump_m'] * 100:.0f} см за кадр",
                         f"кадр {walk['jump_frame']}", f"{walk['jump_m']:.3g}", "важно"))
        scale = walk["speed_scale"]
        if scale < 0.67 or scale > 1.5:
            rows.append((2, who, f"ход {label}", f"speed_scale {scale:.2f} — смотреть глазами", "", f"{scale:.2f}", "смотреть"))
rows.sort(key=lambda r: (r[0], r[1], r[2]))
with open(os.path.join(SHEET, "marks.md"), "w", encoding="utf-8") as f:
    f.write("# Пометки листа анимаций\n\n")
    f.write("Числа на 60 к/с, по критериям критика. Ракурс у пометки любой из четырёх: числа не зависят от камеры; кадр — номер на 60 к/с и ближайший столбец листа.\n\n")
    f.write("| Тяжесть | Персонаж | Клип | Что | Кадр | Число |\n|---|---|---|---|---|---|\n")
    for r in rows:
        f.write(f"| {r[6]} | {r[1]} | {r[2]} | {r[3]} | {r[4]} | {r[5]} |\n")
print("marks:", len(rows))


# --- the pages ----------------------------------------------------------------------
def clip_block(who, clip, numbers):
    path = os.path.join(OUT, who, safe(clip) + ".jpg")
    if not os.path.exists(path):
        return None
    full = Image.open(path).convert("RGB")
    grid = full.resize((int(full.width * SCALE), int(full.height * SCALE)), Image.LANCZOS)
    tile_w = grid.width // PER_CYCLE
    tile_h = grid.height // len(ANGLES)
    left = 110
    marks = numbers.get("marks", [])
    lines = [f"{who} · {clip} · {numbers['length']:.2f} с{' · петля' if numbers['loop'] else ''}"]
    for m in marks:
        lines.append(f"[{m['severity']}] {m['what']}")
    if numbers.get("edge_stretch", 0.0) > 0.0:
        places = ", ".join(f"{b} +{v * 100:.0f} %" for b, v in numbers.get("edge_bones", {}).items())
        lines.append(f"кожа (ребро против своей обычной длины): {places or numbers.get('edge_bone', '?')}; рёбер больше +30 %: {numbers.get('edge_share', 0.0) * 100:.1f} %")
    if "own_speed" in numbers:
        extra = f"свой шаг {numbers['own_speed']:.2f} м/с, игра {numbers['natural']:.2f}"
        if "tempo" in numbers:
            extra += f", темп {numbers['tempo']:.2f}"
        if "speed_scale" in numbers:
            extra += f", speed_scale {numbers['speed_scale']:.2f}"
        extra += f", скольжение {numbers['slide_m'] * 100:.1f} см, подошва {numbers['sole_low_m'] * 100:.1f}…{numbers['sole_high_m'] * 100:.1f} см"
        lines.append(extra)
    head = 26 + 20 * (len(lines) - 1) + 24
    block = Image.new("RGB", (left + grid.width, head + grid.height), BG)
    draw = ImageDraw.Draw(block)
    draw.text((8, 4), lines[0], font=BOLD, fill=INK)
    for k, line in enumerate(lines[1:]):
        colour = SOFT
        for name, c in SEVERITY.items():
            if line.startswith(f"[{name}]"):
                colour = c
        draw.text((8, 28 + 20 * k), line, font=FONT, fill=colour)
    for k in range(PER_CYCLE):
        frame = numbers["shots"][k] if k < len(numbers.get("shots", [])) else 0
        draw.text((left + k * tile_w + 4, head - 20), f"№{k + 1} · {frame}", font=SMALL, fill=SOFT)
    for row, name in enumerate(ANGLES):
        draw.text((6, head + row * tile_h + tile_h // 2 - 8), name, font=SMALL, fill=SOFT)
    block.paste(grid, (left, head))
    # The marked frames framed (their nearest column), every side.
    for m in marks:
        if m["frame"] < 0 or not numbers.get("shots"):
            continue
        k = min(range(len(numbers["shots"])), key=lambda c: abs(numbers["shots"][c] - m["frame"]))
        colour = SEVERITY.get(m["severity"], SOFT)
        draw.rectangle((left + k * tile_w, head, left + (k + 1) * tile_w - 1, head + grid.height - 1), outline=colour, width=3)
    crops = crop_row(full, numbers)
    if crops is None:
        return block
    out = Image.new("RGB", (max(block.width, crops.width + left), block.height + crops.height + 8), BG)
    out.paste(block, (0, 0))
    out.paste(crops, (left, block.height + 8))
    return out


CROP = 50
CROP_ZOOM = 4
FULL_TILE = (240, 300)


def crop_row(full, numbers):
    """The critic: every hand and skin mark cut out x4 at its place (the bone's
    place on the screen at the nearest shot), from the front and the game's
    camera. None with nothing to cut."""
    places = numbers.get("shot_px") or []
    shots = numbers.get("shots") or []
    if not places or not shots:
        return None
    wanted = []
    for m in numbers.get("marks", []):
        if m.get("bone") and m["frame"] >= 0:
            wanted.append((m["bone"], m["frame"], m["what"]))
    for bone, share in numbers.get("edge_bones", {}).items():
        if share > EDGE_MARK and numbers.get("edge_stretch_frame", -1) >= 0:
            wanted.append((bone, numbers["edge_stretch_frame"], f"кожа у {bone} +{share * 100:.0f} %"))
    if not wanted:
        return None
    tiles = []
    for bone, frame, what in wanted[:6]:
        k = min(range(len(shots)), key=lambda c: abs(shots[c] - frame))
        if k >= len(places):
            continue
        for row in (0, 3):
            if row >= len(places[k]) or bone not in places[k][row]:
                continue
            x, y = places[k][row][bone]
            x0 = k * FULL_TILE[0] + int(x) - CROP // 2
            y0 = row * FULL_TILE[1] + int(y) - CROP // 2
            piece = full.crop((x0, y0, x0 + CROP, y0 + CROP)).resize((CROP * CROP_ZOOM, CROP * CROP_ZOOM), Image.LANCZOS)
            tiles.append((piece, f"{what} · №{k + 1} · {ANGLES[row]}"))
    if not tiles:
        return None
    size = CROP * CROP_ZOOM
    row_img = Image.new("RGB", (len(tiles) * (size + 8), size + 22), BG)
    d = ImageDraw.Draw(row_img)
    for i, (piece, label) in enumerate(tiles):
        row_img.paste(piece, (i * (size + 8), 20))
        d.text((i * (size + 8), 2), label[:38], font=SMALL, fill=SOFT)
    return row_img


pages = []
for who, info in REPORT.items():
    clips = {c: n for c, n in info.get("clips", {}).items() if shown(who, info, c)}
    order = sorted(clips.items(), key=lambda kv: (severity_rank(kv[1].get("marks", [])), kv[0]))
    blocks = [b for b in (clip_block(who, c, n) for c, n in order) if b is not None]
    for p in range(0, len(blocks), CLIPS_PER_PAGE):
        part = blocks[p:p + CLIPS_PER_PAGE]
        width = max(b.width for b in part)
        page = Image.new("RGB", (width + 20, sum(b.height + 14 for b in part) + 50 + (22 * len(skin_marks(who, info)) if p == 0 else 0)), BG)
        draw = ImageDraw.Draw(page)
        draw.text((10, 10), f"{role_label(who)} — лист {p // CLIPS_PER_PAGE + 1}", font=BIG, fill=INK)
        y = 50
        if p == 0:
            for row in skin_marks(who, info):
                draw.text((10, y), f"[{row[6]}] {row[3]} — в {row[2].split('(')[1].rstrip(')')}", font=FONT, fill=SEVERITY.get(row[6], SOFT))
                y += 22
        for b in part:
            page.paste(b, (10, y))
            y += b.height + 14
        name = f"{who}_{p // CLIPS_PER_PAGE + 1:02d}.jpg"
        page.save(os.path.join(SHEET, name), quality=88)
        pages.append(name)
print("pages:", len(pages))


# --- the GIFs in real tempo ----------------------------------------------------------------
def gif_tempo(count):
    """Each frame's ms for `count` frames at 30 fps as a GIF keeps them (hundredths)."""
    return [40 if i % 3 == 2 else 30 for i in range(count)]


gifs = []
for who, info in REPORT.items():
    for label in info.get("walks", {}):
        folder = os.path.join(OUT, who, f"walk_{label}")
        if not os.path.isdir(folder):
            continue
        names = sorted(n for n in os.listdir(folder) if n.endswith(".jpg"))
        if not names:
            continue
        frames = []
        for n in names:
            im = Image.open(os.path.join(folder, n)).convert("RGB")
            frames.append(im.convert("P", palette=Image.ADAPTIVE, colors=128))
        out = os.path.join(SHEET, "gif", f"{who}_{label}.gif")
        # Every 2nd frame of 60 fps: 1/30 s each - the real tempo. A GIF keeps
        # hundredths (33 ms plays as 30: 11 % fast, the critic): 30, 30, 40 ms by turns.
        frames[0].save(out, save_all=True, append_images=frames[1:], duration=gif_tempo(len(frames)), loop=0, optimize=False)
        gifs.append(out)
print("gifs:", len(gifs))


# --- the author's five finds ------------------------------------------------------------------
def worst(who, key):
    clips = REPORT.get(who, {}).get("clips", {})
    if not clips:
        return None, None
    clip = max(clips, key=lambda c: clips[c].get(key, 0.0))
    return clip, clips[clip]


def walk_strip(who, label, count=6):
    folder = os.path.join(OUT, who, f"walk_{label}")
    if not os.path.isdir(folder):
        return None
    names = sorted(n for n in os.listdir(folder) if n.endswith(".jpg"))
    if not names:
        return None
    pick = [names[int(i * (len(names) - 1) / (count - 1))] for i in range(count)]
    ims = [Image.open(os.path.join(folder, n)).convert("RGB") for n in pick]
    ims = [im.resize((im.width // 2, im.height // 2), Image.LANCZOS) for im in ims]
    strip = Image.new("RGB", (sum(i.width for i in ims), ims[0].height), BG)
    x = 0
    for im in ims:
        strip.paste(im, (x, 0))
        x += im.width
    return strip


finds = []
strip = walk_strip("hero", "back_60")
finds.append(("1. Ноги героя при ходьбе спиной (60 % скорости, кадры через 0.13 с)", strip))
ARM_BONES = ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]
brute_clips = REPORT.get("brute", {}).get("clips", {})
if brute_clips:
    # The author's bandages are on the arms: the clip whose arm skin stretches most.
    arm = lambda n: max([n.get("edge_bones", {}).get(b, 0.0) for b in ARM_BONES] + [0.0])
    clip = max(brute_clips, key=lambda c: arm(brute_clips[c]))
    numbers = brute_clips[clip]
    finds.append((f"2. Бинты громилы (руки): {clip}, кожа руки +{arm(numbers) * 100:.0f} %; у стоп до +{numbers.get('edge_stretch', 0) * 100:.0f} %",
                  clip_block("brute", clip, numbers)))
else:
    finds.append(("2. Бинты громилы: нет данных", None))
HAND_BONES = ["RightHand", "LeftHand", "RightForeArm", "LeftForeArm"]


def hand_skin(n):
    return max([n.get("edge_bones", {}).get(b, 0.0) for b in HAND_BONES] + [0.0])


for who, title in [("doctor", "3а. Кисти врача"), ("engineer", "3б. Кисти инженера")]:
    clips = REPORT.get(who, {}).get("clips", {})
    if not clips:
        finds.append((f"{title}: нет данных", None))
        continue
    # The hands' skin first (a hand stretched shows at once), else the wrist's bend.
    clip = max(clips, key=lambda c: (hand_skin(clips[c]), clips[c].get("wrist_bend_deg", 0.0)))
    n = clips[clip]
    what = f"кожа кисти или предплечья +{hand_skin(n) * 100:.0f} %" if hand_skin(n) > EDGE_MARK else f"изгиб запястья {n.get('wrist_bend_deg', 0):.0f}°"
    finds.append((f"{title}: {clip}, {what}", clip_block(who, clip, n)))
clip, numbers = worst("teacher", "forearm_depth_m")
blends = REPORT.get("teacher", {}).get("transitions", {})
worst_blend = max(blends.items(), key=lambda kv: kv[1]["forearm_depth_m"]) if blends else None
title = "4. Руки учёного (учителя) и стол"
if clip:
    title += f": в клипах глубже всего {clip} — {(numbers or {}).get('forearm_depth_m', 0) * 100:.0f} см"
if worst_blend:
    title += f"; в переходах {worst_blend[0]} — {worst_blend[1]['forearm_depth_m'] * 100:.0f} см"
finds.append((title, clip_block("teacher", clip, numbers) if clip else None))
finds.append(("5. Бег героя в убежище (спокойный ход)", walk_strip("hero", "calm")))
width = max([im.width for _, im in finds if im is not None] + [1200])
height = 60 + sum(40 + (im.height if im is not None else 0) + 16 for _, im in finds)
sheet = Image.new("RGB", (width + 20, height), BG)
draw = ImageDraw.Draw(sheet)
draw.text((10, 12), "Пять находок автора — кадры «после»", font=BIG, fill=INK)
y = 60
for title, im in finds:
    draw.text((10, y), title, font=BOLD, fill=INK)
    y += 34
    if im is not None:
        sheet.paste(im, (10, y))
        y += im.height
    y += 16
sheet.save(os.path.join(SHEET, "finds.jpg"), quality=90)
print("finds: done")


# --- the intermediate pictures go (the pages and the GIFs hold them) ------------------------
if not KEEP:
    import shutil
    for who in REPORT:
        folder = os.path.join(OUT, who)
        if os.path.isdir(folder):
            shutil.rmtree(folder, ignore_errors=True)
    print("intermediate pictures deleted")
