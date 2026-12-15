"""The funnel of runs (task 44.4, step 3): one HTML page from the run logs.

Run:  .venv/Scripts/python.exe -I tools/run_funnel.py [--logs GLOB ...] [--out PATH] [--all]

Reads (only reads) every run log - by default build/*/logs/*.json - and writes one page,
by default .logs/funnel/run_funnel.html:
  1. where runs end: the tier and the room, how, who killed;
  2. the funnel by room: how many runs entered each room and with what health;
  3. the cards: how often each was offered and taken, and how runs with it went;
  4. the styles (rules §8яс.7), where the logs have them;
  5. every run in a list.
A run written twice (the lead's copy and the build's) counts once: (started_at, seed).
The neighbours' tour (event/tour on, or a build folder *-tour) is not a run of fights: left
out unless --all. Cards are named as the catalog names them - the titles read from the
game's code (the same tables the cards show); the id is in the hint.
Older logs lack some fields; what a log lacks is left out of its row, never guessed.
"""
import argparse
import datetime
import glob
import html
import json
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
FIGHT_SKIP = ("rest", "event", "rest_boss", "stairway")
BAR = "#519ced"          # the reference sequential blue, step 350 (dataviz palette), passes on the surface
SURFACE = "#16181c"


def is_tour(data, path):
    """The neighbours' tour (rules 8ш, task 35e): its tuning has event/tour on, or its build folder is *-tour."""
    for t in data.get("header", {}).get("tuning_changed", []) or []:
        if isinstance(t, dict) and t.get("key") == "event/tour" and t.get("value"):
            return True
    parts = os.path.normpath(path).split(os.sep)
    return any(part.endswith("-tour") for part in parts)


def titles():
    """Card id -> its title as the cards (and the catalog) show it, read from the code:
    rows {"id": &"x", "title": "..."} (modules, trophies, the styles' cards) and the TITLES /
    PERKS tables keyed by consts (upgrades, the teacher's perks)."""
    out = {}
    row = re.compile(r'"id"\s*:\s*&"(\w+)"\s*,\s*"title"\s*:\s*"([^"]+)"')
    const = re.compile(r'^const (\w+) := &"(\w+)"', re.M)
    entry = re.compile(r'^\s*(\w+)\s*:\s*\[?"([^"]+)"', re.M)
    for path in glob.glob(os.path.join(ROOT, "game", "**", "*.gd"), recursive=True):
        if os.sep + "tests" + os.sep in path:
            continue
        try:
            text = open(path, encoding="utf-8").read()
        except OSError:
            continue
        for key, title in row.findall(text):
            out.setdefault(key, title)
        names = dict(const.findall(text))
        for table in ("TITLES", "PERKS"):
            at = text.find("const " + table)
            if at < 0 or not names:
                continue
            body = text[at:text.find("\n}", at)]
            for name, title in entry.findall(body):
                if name in names:
                    out.setdefault(names[name], title)
    return out


def card_name(card, names):
    title = names.get(card)
    if not title:
        return html.escape(card)
    return f'<span title="{html.escape(card)}">«{html.escape(title)}»</span>'


def load(patterns, include_tours=False):
    runs, seen, files, tours = [], set(), 0, 0
    for pattern in patterns:
        for path in sorted(glob.glob(os.path.join(ROOT, pattern))):
            files += 1
            try:
                data = json.load(open(path, encoding="utf-8"))
            except (OSError, ValueError):
                continue
            head = data.get("header", {})
            key = (head.get("started_at"), head.get("seed"))
            if key in seen:
                continue
            seen.add(key)
            if not include_tours and is_tour(data, path):
                tours += 1
                continue
            data["_file"] = os.path.relpath(path, ROOT).replace("\\", "/")
            runs.append(data)
    runs.sort(key=lambda d: str(d.get("header", {}).get("started_at", "")))
    return runs, files, tours


def rooms(run):
    return [r for r in run.get("rooms", []) if isinstance(r, dict)]


def tier_of(room):
    return room.get("tier", room.get("level", 0))


def room_no(room):
    return room.get("tier_room", room.get("room", 0))


def end_of(run):
    rs = rooms(run)
    res = run.get("result", {})
    if rs:
        last = rs[-1]
        return tier_of(last), room_no(last), last.get("tier_type", last.get("kind", "?"))
    return res.get("tier", res.get("level", 0)), res.get("room", 0), "?"


def reached_trio(run):
    return any(r.get("tier_type") == "boss" and tier_of(r) == 1 for r in rooms(run))


def beat_trio(run):
    res = run.get("result", {})
    if any(tier_of(r) == 2 for r in rooms(run)):
        return True
    return res.get("outcome") == "victory" and res.get("tier", res.get("level", 0)) == 1


def beat_brigade(run):
    boss2 = run.get("tier", {}).get("boss2", {})
    return bool(isinstance(boss2, dict) and boss2.get("won"))


def choices(run):
    return [c for c in run.get("tier", {}).get("choices", []) if isinstance(c, dict)]


def bar(value, top, note):
    width = 0.0 if top <= 0 else max(0.0, min(100.0, 100.0 * value / top))
    return f'<span class="bar" title="{html.escape(note)}"><span style="width:{width:.1f}%"></span></span>'


def pct(a, b):
    return f"{100.0 * a / b:.0f} %" if b else "—"


def table(head, rows):
    out = ["<table><tr>" + "".join(f"<th>{h}</th>" for h in head) + "</tr>"]
    for row in rows:
        out.append("<tr>" + "".join(f"<td>{c}</td>" for c in row) + "</tr>")
    return "\n".join(out) + "</table>"


def section_ends(runs):
    outcomes = {}
    for run in runs:
        o = run.get("result", {}).get("outcome", "?")
        outcomes[o] = outcomes.get(o, 0) + 1
    ends = {}
    for run in runs:
        t, r, kind = end_of(run)
        k = (t, r)
        e = ends.setdefault(k, {"n": 0, "kinds": {}, "killers": {}, "outcomes": {}})
        e["n"] += 1
        outcome = run.get("result", {}).get("outcome", "?")
        e["outcomes"][outcome] = e["outcomes"].get(outcome, 0) + 1
        e["kinds"][kind] = e["kinds"].get(kind, 0) + 1
        killer = run.get("result", {}).get("killer")
        if killer:
            e["killers"][killer] = e["killers"].get(killer, 0) + 1
    top = max((e["n"] for e in ends.values()), default=1)
    rows = []
    for (t, r), e in sorted(ends.items()):
        kinds = ", ".join(f"{k} {v}" for k, v in sorted(e["kinds"].items(), key=lambda x: -x[1]))
        killers = ", ".join(f"{k} {v}" for k, v in sorted(e["killers"].items(), key=lambda x: -x[1])[:3])
        ended = ", ".join(f"{k} {v}" for k, v in sorted(e["outcomes"].items(), key=lambda x: -x[1]))
        note = "ярус %s, комната %s: забегов %d" % (t, r, e["n"])
        rows.append([f"ярус {t}", f"комната {r}", "%d %s" % (e["n"], bar(e["n"], top, note)),
                     pct(e["n"], len(runs)), ended, kinds, killers or "—"])
    summary = ", ".join(f"{k} — {v}" for k, v in sorted(outcomes.items(), key=lambda x: -x[1]))
    return ("<h2>1. Где кончаются забеги</h2>"
            f'<p class="note">Итоги: {html.escape(summary)}. Место конца — последняя комната записи.</p>'
            + table(["Ярус", "Комната", "Забегов", "Доля", "Итог", "Тип комнаты", "Кто убил"], rows))


def section_funnel(runs):
    cells = {}
    for run in runs:
        for room in rooms(run):
            k = (tier_of(room), room_no(room))
            c = cells.setdefault(k, {"runs": 0, "hp": [], "share": [], "types": {}})
            c["runs"] += 1
            kind = room.get("tier_type", room.get("kind", "?"))
            c["types"][kind] = c["types"].get(kind, 0) + 1
            hp, top = room.get("hp_enter"), room.get("hp_max")
            if isinstance(hp, (int, float)) and hp >= 0:
                c["hp"].append(hp)
                if isinstance(top, (int, float)) and top > 0:
                    c["share"].append(hp / top)
    most = max((c["runs"] for c in cells.values()), default=1)
    rows = []
    for (t, r), c in sorted(cells.items()):
        types = ", ".join(f"{k} {v}" for k, v in sorted(c["types"].items(), key=lambda x: -x[1])[:3])
        if c["hp"]:
            mean = sum(c["hp"]) / len(c["hp"])
            share = sum(c["share"]) / len(c["share"]) if c["share"] else 0.0
            hp_cell = f"{mean:.0f} · мин {min(c['hp']):.0f} {bar(share, 1.0, f'в среднем {100 * share:.0f} % наибольшего здоровья')} {100 * share:.0f} %"
        else:
            hp_cell = "—"
        note = "вошли %d забегов" % c["runs"]
        rows.append([f"ярус {t}", f"комната {r}", types, "%d %s" % (c["runs"], bar(c["runs"], most, note)), hp_cell])
    return ("<h2>2. Воронка по комнатам и здоровье на входе</h2>"
            '<p class="note">Сколько забегов вошли в комнату и с каким здоровьем: среднее, наименьшее и доля от наибольшего. В старых записях здоровья на входе нет — там «—».</p>'
            + table(["Ярус", "Комната", "Тип", "Вошли", "Здоровье на входе"], rows))


def section_cards(runs, names):
    stats = {}
    for run in runs:
        taken_here = set()
        for c in choices(run):
            kind = c.get("kind", "?")
            for card in c.get("offered", []) or []:
                s = stats.setdefault((kind, card), {"offered": 0, "taken": 0, "runs": set(), "style": ""})
                s["offered"] += 1
            card = c.get("taken")
            if card and card != "scrap":
                s = stats.setdefault((kind, card), {"offered": 0, "taken": 0, "runs": set(), "style": ""})
                s["taken"] += 1
                s["style"] = c.get("style", s["style"]) or s["style"]
                taken_here.add((kind, card))
        for key in taken_here:
            stats[key]["runs"].add(id(run))
    by_id = {id(r): r for r in runs}

    def rates(ids):
        group = [by_id[i] for i in ids]
        n = len(group)
        return n, pct(sum(reached_trio(r) for r in group), n), pct(sum(beat_trio(r) for r in group), n), pct(sum(beat_brigade(r) for r in group), n)

    rows = []
    for (kind, card), s in sorted(stats.items(), key=lambda x: (x[0][0], -x[1]["taken"], x[0][1])):
        n, trio, won, brigade = rates(s["runs"])
        rate = s["taken"] / s["offered"] if s["offered"] else 0.0
        rows.append([kind, card_name(card, names), html.escape(s["style"] or "—"), s["offered"],
                     f"{s['taken']} {bar(rate, 1.0, f'взята в {100 * rate:.0f} % показов')} {100 * rate:.0f} %", n, trio, won, brigade])
    n, trio, won, brigade = rates({id(r) for r in runs})
    rows.append(["все забеги", "", "", "", "", n, trio, won, brigade])
    return ("<h2>3. Карты: взятие и исход забега</h2>"
            '<p class="note">Карта — названием, как на карточке; id — в подсказке. Показов — сколько раз карта была в выборе; доля взятия — от показов. Исход — у забегов, где карта взята: дошли до Трёхликой, победили её, победили Бригаду. Малые числа — не вывод.</p>'
            + table(["Род", "Карта", "Стиль", "Показов", "Взята", "Забегов с ней", "До Трёхликой", "Победа над Трёхликой", "Победа над Бригадой"], rows))


def section_styles(runs):
    with_styles = [r for r in runs if isinstance(r.get("result", {}).get("styles"), dict) and r["result"]["styles"]]
    if not with_styles:
        return '<h2>4. Стили</h2><p class="note">В записях нет стилей (§8яс.7): они пишутся с шага 1 стилей (85a95b56).</p>'
    rows = []
    groups = {}
    for run in with_styles:
        st = run["result"]["styles"]
        lead = st.get("leading_at_first_boss") or st.get("leading_at_end") or "—"
        groups.setdefault(lead, []).append(run)
    for lead, group in sorted(groups.items()):
        n = len(group)
        rows.append([html.escape(lead), n, pct(sum(reached_trio(r) for r in group), n), pct(sum(beat_trio(r) for r in group), n),
                     pct(sum(beat_brigade(r) for r in group), n)])
    return ("<h2>4. Стили</h2>"
            '<p class="note">Ведущий стиль к первому боссу (если до него не дошли — к концу) и исход забегов.</p>'
            + table(["Ведущий стиль", "Забегов", "До Трёхликой", "Победа над Трёхликой", "Победа над Бригадой"], rows))


def section_list(runs):
    rows = []
    for run in runs:
        head, res = run.get("header", {}), run.get("result", {})
        t, r, kind = end_of(run)
        meta = next((e.get("steps") for e in run.get("events", []) if e.get("type") == "meta_exit"), None)
        scrap = run.get("tier", {}).get("scrap_run", res.get("scrap"))
        rows.append([html.escape(str(head.get("started_at", "?"))), html.escape(run["_file"]), head.get("seed", "—"),
                     html.escape(str(res.get("outcome", "?"))), f"ярус {t}, комната {r} ({html.escape(str(kind))})",
                     html.escape(str(res.get("killer") or "—")), "—" if scrap is None else scrap,
                     html.escape(json.dumps(meta, ensure_ascii=False)) if meta else "—"])
    return "<h2>5. Все забеги</h2>" + table(["Начало", "Файл", "Сид", "Итог", "Где кончился", "Кто убил", "Лом", "Мета на выходе"], rows)


def page(runs, files, patterns, tours, include_tours):
    starts = [str(r.get("header", {}).get("started_at", "")) for r in runs if r.get("header", {}).get("started_at")]
    span = f"{min(starts)} — {max(starts)}" if starts else "—"
    when = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    style = f"""body {{ background:{SURFACE}; color:#e4e4e4; font:14px/1.45 "Segoe UI", Arial, sans-serif; margin:24px 32px; }}
h1 {{ font-size:22px; margin:0 0 4px; }} h2 {{ font-size:17px; margin:28px 0 8px; }}
table {{ border-collapse:collapse; margin-bottom:8px; }}
th, td {{ border:1px solid #33373e; padding:4px 8px; vertical-align:middle; text-align:left; }}
th {{ background:#1f2227; font-weight:600; }}
.note {{ color:#9aa0a8; font-size:13px; max-width:1100px; }}
.bar {{ display:inline-block; width:140px; height:10px; background:#24272d; vertical-align:middle; margin:0 6px; }}
.bar > span {{ display:block; height:10px; background:{BAR}; border-radius:0 4px 4px 0; }}
.bar:hover > span {{ outline:2px solid #e4e4e4; }}"""
    return f"""<!DOCTYPE html>
<html lang="ru"><head><meta charset="utf-8"><title>Воронка забегов</title><style>{style}</style></head>
<body>
<h1>Воронка забегов</h1>
<p class="note">Забегов: {len(runs)} (файлов {files}, повторы по началу и сиду убраны; {"обходы соседей включены (--all)" if include_tours else f"обходов соседей без боёв не считано: {tours}, включить — --all"}) · {html.escape(span)} · источник: {html.escape(", ".join(patterns))} · собрано {when} (задание 44.4, шаг 3; <code>tools/run_funnel.py</code>). Наведите на полосу — подпись. Каждая таблица — данные целиком.</p>
{section_ends(runs)}
{section_funnel(runs)}
{section_cards(runs, titles())}
{section_styles(runs)}
{section_list(runs)}
</body></html>
"""


def main(argv):
    parser = argparse.ArgumentParser(description="The funnel of runs: one HTML page from the run logs.")
    parser.add_argument("--logs", action="append", help="glob of run logs from the project root (default build/*/logs/*.json)")
    parser.add_argument("--out", default=".logs/funnel/run_funnel.html", help="the page, from the project root")
    parser.add_argument("--all", action="store_true", help="the neighbours' tours in too")
    args = parser.parse_args(argv)
    patterns = args.logs or ["build/*/logs/*.json"]
    runs, files, tours = load(patterns, args.all)
    out = os.path.join(ROOT, args.out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write(page(runs, files, patterns, tours, args.all))
    print(f"{len(runs)} runs from {files} files ({tours} tours left out) -> {os.path.relpath(out, ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
