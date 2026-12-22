"""Summarises the run logs of a playtest into tables per question of the brief.

    python tools/summarize_runs.py <folder with run_*.json> [--out summary.md]

Reads every JSON file the game wrote (docs/features/drum-brawl/design.md, section 12)
and prints Markdown: one table per question of the brief, rows by session
(no drum / roulette / revolver / revolver with peek) and by player label.
Standard library only. Runs ended by a session switch ("session") are counted
like any other run: the time was played.
"""

from __future__ import annotations

import argparse
import json
import statistics
import sys
from collections import defaultdict
from pathlib import Path

SESSION_ORDER = ["без барабана", "петля", "рулетка", "наган", "наган + подсм."]
# Who hit the hero and with what: the keys of damage_taken_by in a room (D-038, E).
ATTACK_NAMES = {
    "creep_lunge": "крип, выпад",
    "brute_circle": "громила, круг",
    "brute_piston": "громила, поршень",
    "brute_charge": "громила, рывок",
    "thrower_bottle": "метатель, бутылка",
    "puddle": "лужа огня",
    "shooter_rivet": "стрелок, заклёпки",
    "shooter_bottle": "стрелок, бутылка",
    "shooter_fire": "лужа огня",
    "pipe_jet": "струя трубы",
    "barrel_blast": "взрыв бочки",
    "panel_shock": "щиток",
    "fall": "падение",
    "other": "прочее",
}


def session_of(header: dict) -> str:
    if not header.get("drum_enabled", True):
        return "без барабана"
    if "drum_mode" not in header:
        return "петля"  # task 111: the loop is the only drum, the log names no mode
    if header.get("drum_mode") == "revolver":
        return "наган + подсм." if header.get("peek") else "наган"
    return "рулетка"


def load(folder: Path) -> list[dict]:
    runs = []
    for path in sorted(folder.glob("*.json")):
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as error:
            print(f"skipped {path.name}: {error}", file=sys.stderr)
            continue
        if not isinstance(data, dict) or "header" not in data or "rooms" not in data:
            print(f"skipped {path.name}: not a run log", file=sys.stderr)
            continue
        data["_file"] = path.name
        runs.append(data)
    return runs


def pct(part: float, whole: float) -> str:
    return "—" if whole <= 0 else f"{100.0 * part / whole:.0f} %"


def num(value: float, digits: int = 1) -> str:
    return f"{value:.{digits}f}"


def median(values: list[float]) -> str:
    return "—" if not values else num(statistics.median(values))


def table(title: str, columns: list[str], rows: list[list[str]], note: str = "") -> str:
    out = [f"## {title}", ""]
    if note:
        out += [note, ""]
    out.append("| " + " | ".join(columns) + " |")
    out.append("| " + " | ".join("---" for _ in columns) + " |")
    for row in rows or [["нет забегов"] + ["—"] * (len(columns) - 1)]:
        out.append("| " + " | ".join(row) + " |")
    out.append("")
    return "\n".join(out)


def attack_name(attack: str) -> str:
    return ATTACK_NAMES.get(attack, attack)


def who_hits(groups: dict[tuple[str, str], list[dict]], keys: list[tuple[str, str]]) -> str:
    """Who hits the hero, by level: of the damage the hero took, what share each attack gave."""
    attacks = list(ATTACK_NAMES)
    for group in groups.values():
        for run in group:
            for room in run["rooms"]:
                for attack in room.get("damage_taken_by", {}):
                    if attack not in attacks:
                        attacks.append(attack)
    rows = []
    unsorted_any = False
    for key in keys:
        levels: dict[int, dict] = defaultdict(
            lambda: {"damage": 0.0, "hits": 0, "fight": 0.0, "by": defaultdict(float), "hits_by": defaultdict(int)}
        )
        for run in groups[key]:
            for room in run["rooms"]:
                level = levels[room.get("level", 0)]
                level["damage"] += room.get("damage_taken", 0.0)
                level["hits"] += room.get("hits_taken", 0)
                if room.get("kind") == "fight":
                    level["fight"] += room.get("duration_sec", 0.0)
                for attack, value in room.get("damage_taken_by", {}).items():
                    level["by"][attack] += value
                for attack, value in room.get("hits_taken_by", {}).items():
                    level["hits_by"][attack] += value
        for number in sorted(levels):
            level = levels[number]
            damage = level["damage"]
            cells = []
            for attack in attacks:
                part = level["by"][attack]
                hits = level["hits_by"][attack]
                cells.append("—" if part <= 0 and hits == 0 else f"{pct(part, damage)} · {num(part, 0)} · {hits} уд.")
            # Logs written before the split (D-038, E) have the sum only.
            unsorted = max(damage - sum(level["by"].values()), 0.0)
            unsorted_any = unsorted_any or unsorted >= 0.5
            rows.append([
                key[0], key[1], str(number), f"{num(damage, 0)} ({level['hits']} уд.)",
                "—" if level["fight"] <= 0 else num(damage / (level["fight"] / 60.0), 0),
                *cells,
                "—" if unsorted < 0.5 else num(unsorted, 0),
            ])
    return table(
        "Кто бьёт героя, по уровням",
        ["Сессия", "Игрок", "Уровень", "Урон героя", "Урона за минуту боя", *(attack_name(a) for a in attacks),
         "Без разбивки"],
        rows,
        "В клетке — доля урона героя на уровне · урон · ударов. Удар током при сбое сюда не входит (это урон себе). "
        + ("«Без разбивки» — урон из логов, записанных до разбивки по атакам." if unsorted_any else
           "«Без разбивки» пуста: все логи с разбивкой по атакам."),
    )


# Stage A of task 2 (D-039): does the player switch between his verbs?
KILL_METHOD_NAMES = {
    "punch": "удар", "dash_strike": "удар из рывка", "throw": "бросок во врага", "throw_env": "бросок в окружение",
    "shaft": "шахта", "wall": "стена", "shield": "поглощено щитом", "friendly_brute": "свои: громила", "friendly_shooter": "свои: стрелок",
    "friendly_other": "свои: прочие", "drum": "барабан", "other": "прочее",
}
VERB_NAMES = {"grab": "захват", "throw": "бросок", "throw_env": "бросок в окружение", "shield": "заклёпка в щит",
              "dash_strike": "удар из рывка"}
FATE_NAMES = {"throw": "брошен", "throw_env": "в окружение", "timeout": "выпал по таймауту", "broken": "вырвался",
              "died": "умер в руках"}


def stage_a_rooms(group: list[dict]) -> list[dict]:
    """The rooms that carry the numbers of stage A (logs older than D-039 do not)."""
    return [room for run in group for room in run["rooms"] if "kills_by_method" in room]


def fight_minutes(rooms: list[dict]) -> float:
    return sum(room.get("duration_sec", 0.0) for room in rooms if room.get("kind") == "fight") / 60.0


def stage_a(groups: dict[tuple[str, str], list[dict]], keys: list[tuple[str, str]]) -> list[str]:
    parts = []
    note_old = "Логи старше D-039 этих чисел не несут и в таблицу не входят."

    # Kills by method.
    rows = []
    for key in keys:
        totals: dict[str, int] = defaultdict(int)
        for room in stage_a_rooms(groups[key]):
            for method, count in room["kills_by_method"].items():
                totals[method] += count
        total = sum(totals.values())
        if total == 0:
            continue
        rows.append([key[0], key[1], str(total), *(pct(totals[m], total) for m in KILL_METHOD_NAMES),
                     pct(total - totals["punch"], total)])
    parts.append(table(
        "Этап A: чем убивают", ["Сессия", "Игрок", "Убийств", *KILL_METHOD_NAMES.values(), "Не ударом"], rows,
        "Шахта и стена считаются раньше остальных, кто бы ни толкнул; «свои» — убил другой враг. " + note_old,
    ))

    # First use of each verb.
    rows = []
    for key in keys:
        runs = [run for run in groups[key] if "first_use_sec" in run.get("result", {})]
        if not runs:
            continue
        cells = []
        for verb in VERB_NAMES:
            times = [run["result"]["first_use_sec"].get(verb, -1.0) for run in runs]
            used = [t for t in times if t >= 0.0]
            cells.append(f"{median(used)} с · {len(used)} из {len(runs)}" if used else f"— · 0 из {len(runs)}")
        rows.append([key[0], key[1], str(len(runs)), *cells])
    parts.append(table(
        "Этап A: первое применение глаголов", ["Сессия", "Игрок", "Забегов", *VERB_NAMES.values()], rows,
        "Медиана секунд от начала забега до первого раза · в скольких забегах было вообще.",
    ))

    # Punch-only stretches and switches.
    rows = []
    for key in keys:
        rooms = stage_a_rooms(groups[key])
        if not rooms:
            continue
        stretches = [room["punch_only_longest_sec"] for room in rooms]
        switches = sum(room["switches"] for room in rooms)
        minutes = fight_minutes(rooms)
        actions: dict[str, int] = defaultdict(int)
        for room in rooms:
            for action, count in room["actions"].items():
                actions[action] += count
        total = sum(actions.values())
        rows.append([key[0], key[1], num(max(stretches)), median(stretches),
                     "—" if minutes <= 0 else num(switches / minutes), pct(total - actions["punch"], total)])
    parts.append(table(
        "Этап A: только удар и переключения",
        ["Сессия", "Игрок", "Самая длинная серия «только удар», с", "Медиана по комнатам, с", "Переключений в минуту боя",
         "Не-ударных действий"],
        rows,
        "Серия — от первого до последнего удара без других действий между ними; переключение — смена вида действия "
        "(удар, рывок, удар из рывка, захват, бросок, барабан).",
    ))

    # What became of the grabbed.
    rows = []
    for key in keys:
        rooms = stage_a_rooms(groups[key])
        fates: dict[str, int] = defaultdict(int)
        for room in rooms:
            for fate, count in room["grab_fates"].items():
                fates[fate] += count
        grabs = sum(fates.values())
        if grabs == 0:
            continue
        throws = fates["throw"]
        victims = sum(room.get("throw_hits", 0) for room in rooms)
        rows.append([key[0], key[1], str(grabs), *(str(fates[f]) for f in FATE_NAMES),
                     "—" if throws == 0 else num(victims / throws), str(sum(room["shield_rivets"] for room in rooms))])
    parts.append(table(
        "Этап A: судьба схваченного",
        ["Сессия", "Игрок", "Захватов", *FATE_NAMES.values(), "Сбито одним броском", "Заклёпок в щит"], rows,
    ))

    # The objects of the room (rules 2.16-2.19).
    rows = []
    for key in keys:
        rooms = [room for room in stage_a_rooms(groups[key]) if "env_took" in room]
        took: dict[str, int] = defaultdict(int)
        for room in rooms:
            for kind, count in room["env_took"].items():
                took[kind] += count
        thrown = sum(room["grab_fates"].get("throw_env", 0) for room in rooms)
        if sum(took.values()) == 0 and thrown == 0:
            continue
        rows.append([key[0], key[1], str(took["panel"]), str(took["pipe"]), str(took["hatch"]), str(took["barrel"]), str(thrown)])
    parts.append(table(
        "Этап A: окружение", ["Сессия", "Игрок", "Щиток", "Труба", "Люк", "Бочка", "Из них брошены героем"], rows,
        "Сколько врагов забрал каждый объект комнаты — брошенных и отброшенных.",
    ))

    # How the hero's damage bunches up.
    rows = []
    for key in keys:
        rooms = stage_a_rooms(groups[key])
        buckets: dict[str, int] = defaultdict(int)
        for room in rooms:
            for bucket, count in room["hits_together"].items():
                buckets[bucket] += count
        hits = sum(buckets.values())
        if hits == 0:
            continue
        rows.append([key[0], key[1], str(hits), pct(buckets["1"], hits), pct(buckets["2"], hits), pct(buckets["3+"], hits),
                     str(max(room["hits_together_max"] for room in rooms))])
    parts.append(table(
        "Этап A: одновременность урона героя",
        ["Сессия", "Игрок", "Попаданий", "Одно", "Два за 0.3 с", "Три и больше за 0.3 с", "Больше всего за 0.3 с"], rows,
        "Для каждого попадания — сколько их пришло за 0.3 с до него, его самого включая.",
    ))

    # The roles.
    rows = []
    for key in keys:
        rooms = stage_a_rooms(groups[key])
        if not rooms:
            continue
        healers = {k: sum(room["healers"].get(k, 0) for room in rooms) for k in ("seen", "lived_sec", "healed", "held_sec")}
        # §8як.18: the aura's hits; a log before it has its beams broken.
        healers["hits"] = sum(room["healers"].get("hits_in_aura", room["healers"].get("beams_broken", 0)) for room in rooms)
        brutes = {k: sum(room["brutes"][k] for room in rooms) for k in ("seen", "hits_in_windup", "hits_in_jam")}
        shooters = {k: sum(room["shooters"][k] for room in rooms)
                    for k in ("seen", "bursts", "rivets_hero", "rivets_own", "rivets_shield")}
        creeps = {k: sum(room.get("creeps", {}).get(k, 0) for room in rooms) for k in ("poised", "hits_while_poised")}
        rows.append([
            key[0], key[1],
            f"{healers['seen']} · жил {'—' if healers['seen'] == 0 else num(healers['lived_sec'] / healers['seen'])} с · "
            f"вылечил {num(healers['healed'], 0)} · аура держала {num(healers['held_sec'], 0)} враго-с · ударов по хилеру при ауре {healers['hits']}",
            f"{brutes['seen']} · ударов в замах {brutes['hits_in_windup']} · в заклинивание {brutes['hits_in_jam']}",
            f"{shooters['seen']} · очередей {shooters['bursts']} · заклёпок в героя {shooters['rivets_hero']} / "
            f"в своих {shooters['rivets_own']} / в щит {shooters['rivets_shield']}",
            f"озлоблялся {creeps['poised']} · ударов в озлобленного {creeps['hits_while_poised']}",
        ])
    parts.append(table("Этап A: роли", ["Сессия", "Игрок", "Хилер", "Громила", "Стрелок", "Крип"], rows,
                       "Хилер: сколько было · сколько в среднем прожил · сколько вылечил · сколько его лучей сорвал герой. "
                       "Крип озлоблен — удар не срывает его атаку (§2.4)."))

    # The flow.
    rows = []
    for key in keys:
        rooms = [room for room in stage_a_rooms(groups[key]) if room.get("kind") == "fight"]
        if not rooms:
            continue
        medians = [room["flow"]["alive_median"] for room in rooms]
        waiting = [room["flow"].get("waiting_median", 0.0) for room in rooms]
        idle = sum(room["flow"]["idle_sec"] for room in rooms)
        minutes = fight_minutes(rooms)
        rows.append([key[0], key[1], median(medians), str(max(room["flow"]["alive_max"] for room in rooms)),
                     median(waiting), str(max(room["flow"].get("waiting_max", 0) for room in rooms)),
                     num(idle, 0), "—" if minutes <= 0 else num(idle / minutes)])
    parts.append(table(
        "Этап A: поток",
        ["Сессия", "Игрок", "Врагов на ногах, медиана", "Больше всего", "Ждут жетона, медиана", "Ждут, больше всего",
         "Простоя, с", "Простоя в минуту боя, с"], rows,
        "Простой — ни одного врага в 6 м и ни одного действия героя за последнюю секунду. Ждут жетона — кружат без "
        "права атаки (§7.3).",
    ))

    # Deaths and restarts.
    rows = []
    for key in keys:
        for run in groups[key]:
            result = run.get("result", {})
            if result.get("outcome") != "death":
                continue
            death = next((e for e in run.get("events", []) if e.get("type") == "death"), {})
            if "enemies_within_3m" not in death:
                continue
            restart = (f"через {num(result['restart_after_sec'])} с" if result.get("restarted") else "нет")
            rows.append([key[0], key[1], f"{death.get('level')}·{death.get('room')}",
                         f"{death.get('killer') or '?'} ({attack_name(death.get('attack') or 'other')})",
                         str(death["enemies_within_3m"]), num(death["hp_lost_3s"], 0), restart])
    parts.append(table(
        "Этап A: смерти и перезапуск",
        ["Сессия", "Игрок", "Комната", "Убийца", "Врагов в 3 м", "Потеряно за 3 с", "Перезапуск"], rows,
    ))
    return parts


HAZARD_NAMES = {"panel": "щиток", "pipe": "труба", "barrel": "бочка", "hatch": "люк", "shaft": "шахта", "edge": "край"}
BRUTE_BLOW_NAMES = {"circle": "круг", "piston": "поршень", "charge": "рывок"}
TEMPLATE_NAMES = {"pillar_hall": "зал с колоннами", "kitchen": "кухня", "corridor": "коридор", "gallery": "галерея"}
# Kills by the fists: what the playtest asks is whether a room can still be won by them alone.
FIST_METHODS = ("punch", "dash_strike")


def task3_rooms(group: list[dict]) -> list[dict]:
    """The rooms that carry the numbers of the playtest of task 3."""
    return [room for run in group for room in run["rooms"] if "throws_into" in room]


def task3(groups: dict[tuple[str, str], list[dict]], keys: list[tuple[str, str]], runs: list[dict]) -> list[str]:
    parts = []
    note_old = "Логи старше метрик задания 3 этих чисел не несут."

    # Throws into the hazards, and the first of each kind.
    rows = []
    first_rows = []
    for key in keys:
        rooms = task3_rooms(groups[key])
        took: dict[str, int] = defaultdict(int)
        for room in rooms:
            for kind, count in room["throws_into"].items():
                took[kind] += count
        if rooms:
            rows.append([key[0], key[1], *(str(took[k]) for k in HAZARD_NAMES), str(sum(took.values()))])
        runs_with = [run for run in groups[key] if "first_throw_into_sec" in run.get("result", {})]
        if runs_with:
            cells = []
            for kind in HAZARD_NAMES:
                firsts = [(run["result"]["first_throw_into_sec"].get(kind, -1.0),
                           run["result"].get("first_throw_into_room", {}).get(kind, "")) for run in runs_with]
                used = [(t, where) for t, where in firsts if t >= 0.0]
                if used:
                    earliest = min(used)
                    cells.append(f"{median([t for t, _ in used])} с · {len(used)} из {len(runs_with)} · впервые {earliest[1]}")
                else:
                    cells.append(f"— · 0 из {len(runs_with)}")
            first_rows.append([key[0], key[1], *cells])
    parts.append(table(
        "Задание 3: броски в опасности", ["Сессия", "Игрок", *HAZARD_NAMES.values(), "Всего"], rows,
        "Враг, брошенный героем, которого опасность забрала не позже 1.5 с после броска. " + note_old,
    ))
    parts.append(table(
        "Задание 3: первый бросок в каждую опасность", ["Сессия", "Игрок", *HAZARD_NAMES.values()], first_rows,
        "Медиана секунд от начала забега · в скольких забегах было · комната самого раннего. Подсказок в игре нет.",
    ))

    # Cover from the shooters.
    rows = []
    for key in keys:
        rooms = task3_rooms(groups[key])
        aimed = sum(room["shooters"].get("aimed_sec", 0.0) for room in rooms)
        if aimed <= 0.0:
            continue
        covered = sum(room["shooters"].get("covered_sec", 0.0) for room in rooms)
        bursts = sum(room["shooters"].get("bursts", 0) for room in rooms)
        into = sum(room["shooters"].get("bursts_into_cover", 0) for room in rooms)
        rows.append([key[0], key[1], num(aimed, 0), pct(covered, aimed), str(bursts), pct(into, bursts)])
    parts.append(table(
        "Задание 3: укрытия от стрелков",
        ["Сессия", "Игрок", "Прицел на героя, с", "Из них за укрытием", "Очередей", "В укрытие"], rows,
        "Прицел и очередь каждого стрелка по герою, сложенные; «за укрытием» — между стрелком и героем препятствие.",
    ))

    # The brute against its own.
    rows = []
    for key in keys:
        rooms = [room for room in task3_rooms(groups[key]) if room["brutes"].get("seen", 0) > 0]
        if not rooms:
            continue
        hits: dict[str, int] = defaultdict(int)
        kills: dict[str, int] = defaultdict(int)
        counts: dict[str, int] = defaultdict(int)
        for room in rooms:
            brutes = room["brutes"]
            for blow in BRUTE_BLOW_NAMES:
                hits[blow] += brutes.get("friendly_hits", {}).get(blow, 0)
                kills[blow] += brutes.get("friendly_kills", {}).get(blow, 0)
            for field in ("seen", "charges", "charge_crashes", "crashes_into_obstacle", "crashes_lured"):
                counts[field] += brutes.get(field, 0)
        rows.append([key[0], key[1], str(counts["seen"]),
                     *(f"{hits[b]} / {kills[b]}" for b in BRUTE_BLOW_NAMES),
                     str(counts["charges"]), str(counts["charge_crashes"]), str(counts["crashes_into_obstacle"]),
                     str(counts["crashes_lured"])])
    parts.append(table(
        "Задание 3: громила против своих",
        ["Сессия", "Игрок", "Громил", *(f"{n}: сбил / убил своих" for n in BRUTE_BLOW_NAMES.values()),
         "Рывков", "В стену или колонну", "Из них в колонну", "Герой развёл"], rows,
        "«Развёл» — рывок кончился у колонны, у которой герой стоял в начале замаха (в 2 м).",
    ))

    # Deaths by source.
    rows = []
    for key in keys:
        by: dict[str, int] = defaultdict(int)
        for run in groups[key]:
            for event in run.get("events", []):
                if event.get("type") == "death":
                    by[attack_name(event.get("attack") or "other")] += 1
        if by:
            rows.append([key[0], key[1], ", ".join(f"{name} {count}" for name, count in sorted(by.items(), key=lambda i: -i[1]))])
    parts.append(table("Задание 3: от чего умирают", ["Сессия", "Игрок", "Смерти по источнику"], rows))

    # By the template of the room.
    by_template: dict[str, list[dict]] = defaultdict(list)
    deaths: dict[str, int] = defaultdict(int)
    for run in runs:
        rooms = {(room.get("level"), room.get("room")): room for room in run["rooms"]}
        for room in run["rooms"]:
            if room.get("kind") == "fight" and room.get("template"):
                by_template[room["template"]].append(room)
        for event in run.get("events", []):
            if event.get("type") == "death":
                room = rooms.get((event.get("level"), event.get("room")))
                if room and room.get("template"):
                    deaths[room["template"]] += 1
    rows = []
    for template in sorted(by_template, key=lambda t: (list(TEMPLATE_NAMES).index(t) if t in TEMPLATE_NAMES else 99, t)):
        rooms = by_template[template]
        kills: dict[str, int] = defaultdict(int)
        for room in rooms:
            for method, count in room.get("kills_by_method", {}).items():
                kills[method] += count
        total = sum(kills.values())
        fists = sum(kills[m] for m in FIST_METHODS)
        rows.append([TEMPLATE_NAMES.get(template, template), str(len(rooms)),
                     median([room.get("duration_sec", 0.0) for room in rooms]),
                     num(sum(room.get("damage_taken", 0.0) for room in rooms) / len(rooms), 0),
                     str(deaths[template]), pct(total - fists, total) if total else "—"])
    parts.append(table(
        "Задание 3: по шаблонам комнат",
        ["Шаблон", "Комнат", "Время, медиана, с", "Урон герою, в среднем", "Смертей", "Убийств не кулаками"], rows,
        "Все сессии и игроки вместе. «Не кулаками» — всё, кроме удара и удара из рывка.",
    ))
    return parts


def group_keys(runs: list[dict]) -> list[tuple[str, str]]:
    keys = {(session_of(r["header"]), r["header"].get("player_label") or "—") for r in runs}
    return sorted(keys, key=lambda k: (SESSION_ORDER.index(k[0]) if k[0] in SESSION_ORDER else 99, k[1]))


def summarise(runs: list[dict]) -> str:
    groups: dict[tuple[str, str], list[dict]] = defaultdict(list)
    for run in runs:
        groups[(session_of(run["header"]), run["header"].get("player_label") or "—")].append(run)
    keys = group_keys(runs)
    parts = [f"# Сводка плейтеста, забегов: {len(runs)}", ""]

    # Overview.
    rows = []
    for key in keys:
        group = groups[key]
        fight = sum(sum(room.get("duration_sec", 0.0) for room in r["rooms"] if room.get("kind") == "fight") for r in group)
        outcomes = defaultdict(int)
        for r in group:
            outcomes[r.get("result", {}).get("outcome", "?")] += 1
        furthest = max(
            (r.get("result", {}).get("level", 0), r.get("result", {}).get("room", 0)) for r in group
        )
        waves = [w for r in group for room in r["rooms"] for w in room.get("waves", [])]
        timeouts = sum(1 for w in waves if w.get("reason") == "timeout")
        rows.append([
            key[0], key[1], str(len(group)), num(fight / 60.0),
            ", ".join(f"{k} {v}" for k, v in sorted(outcomes.items())),
            f"{furthest[0]}·{furthest[1]}",
            "—" if not waves else f"{timeouts} из {len(waves)}",
        ])
    parts.append(table(
        "Обзор",
        ["Сессия", "Игрок", "Забегов", "Боя, мин", "Итоги", "Дальше всего", "Волн пришло по таймауту"],
        rows,
        "Итог «session» — забег прервала смена сессии ведущим, «restart» — перезапуск, «quit» — выход из игры. "
        "Волна по таймауту приходит, пока предыдущая ещё жива: если их много, игроку тяжело.",
    ))

    # Question 1 and 2: who kills.
    rows = []
    for key in keys:
        kills = defaultdict(int)
        shaft = rage = 0
        grabs = throws = 0
        presses = defaultdict(int)
        fight = 0.0
        for r in groups[key]:
            for room in r["rooms"]:
                for source, count in room.get("kills", {}).items():
                    kills[source] += count
                shaft += sum(room.get("shaft_kills", {}).values())
                rage += room.get("kills_under_rage", 0)
                grabs += room.get("grabs", 0)
                throws += room.get("throws", 0)
                for action, count in room.get("presses", {}).items():
                    presses[action] += count
                if room.get("kind") == "fight":
                    fight += room.get("duration_sec", 0.0)
        total = sum(kills.values())
        attack_presses = presses["punch"] + presses["grab"]
        rows.append([
            key[0], key[1], str(total), pct(kills["punch"], total), pct(kills["throw"], total),
            pct(kills["drum"], total), pct(shaft, total), pct(rage, total),
            "—" if fight <= 0 else num(grabs / (fight / 60.0)),
            "—" if fight <= 0 else num(throws / (fight / 60.0)),
            pct(presses["grab"], attack_presses),
        ])
    parts.append(table(
        "Вопросы 1 и 2: кто убивает",
        ["Сессия", "Игрок", "Убийств", "Удар", "Бросок", "Барабан", "Из них в шахте", "Ударом под «Яростью»",
         "Захватов в мин", "Бросков в мин", "Доля ПКМ в нажатиях атаки"],
        rows,
        "Тревога по вопросу 1: удар близок к 100 %, доля ПКМ около нуля — спамят одну кнопку. Шахта засчитывается тому, "
        "кто туда отправил; убийство засчитывается последнему удару, поэтому вклад барабана в колонке «Барабан» занижен "
        "(добивания после разряда и удары под «Яростью» идут в «Удар»).",
    ))

    # Question 2: the drum.
    rows = []
    for key in keys:
        if key[0] == "без барабана":
            continue
        shots = misfires = glitches = clicks = spins = 0
        reasons = defaultdict(int)
        wasted = drum_kills = 0
        unused = 0.0
        delays: list[float] = []
        fight = 0.0
        for r in groups[key]:
            for room in r["rooms"]:
                record = room.get("shots", 0)
                if isinstance(record, list):  # format 2: one entry per shot
                    shots += len(record)
                    for shot in record:
                        if shot.get("misfire_reason"):
                            reasons[shot["misfire_reason"]] += 1
                        wasted += bool(shot.get("wasted"))
                        drum_kills += shot.get("kills", 0)
                else:
                    shots += record
                misfires += room.get("misfires", 0)
                glitches += room.get("glitches", 0)
                clicks += room.get("clicks", 0)
                spins += room.get("spins", 0)
                delays += room.get("fire_delays_sec", [])
                unused += room.get("drum_ready_unused_sec", 0.0)
                if room.get("kind") == "fight":
                    fight += room.get("duration_sec", 0.0)
        reason_text = " / ".join(
            f"{name} {reasons[code]}" for code, name in (("empty", "пусто"), ("black_empty", "чёрная"), ("tax", "налог"))
        ) if reasons else "—"
        rows.append([
            key[0], key[1],
            "—" if fight <= 0 else num(shots / (fight / 60.0)),
            pct(misfires, shots), reason_text, pct(wasted, shots), str(drum_kills), str(glitches), median(delays),
            "—" if not delays else num(sorted(delays)[int(0.75 * (len(delays) - 1))]),
            pct(unused, fight),
            str(clicks), str(spins),
        ])
    parts.append(table(
        "Вопрос 2: барабан",
        ["Сессия", "Игрок", "Выстрелов в мин боя", "Осечек", "Причины осечек", "Впустую", "Убил выстрелами", "Сбоев",
         "Готов → F, медиана, с", "75-й процентиль, с", "Готов, но не нажат, доля боя", "Щелчков Q", "Прокруток R"],
        rows,
        "Тревога: выстрелов мало, задержка от готовности до нажатия растёт к концу блока, готовый барабан долго стоит "
        "без нажатия — игрок забывает про F. «Впустую» — лечение на полном здоровье или модуль без цели. "
        "«Убил выстрелами» считает и тех, кого выстрел отправил в шахту или добил «Поджогом».",
    ))

    # Revolver: dodged glitches.
    rows = []
    for key in keys:
        if not key[0].startswith("наган"):
            continue
        fired = dodged_click = dodged_spin = 0
        clicks_empty = clicks_module = 0
        for r in groups[key]:
            for room in r["rooms"]:
                fired += room.get("glitches", 0)
                for item in room.get("clicks_under_hammer", []):
                    content = item.get("content")
                    if content == "glitch":
                        dodged_click += 1
                    elif content in ("empty", "black"):
                        clicks_empty += 1
                    elif content == "module":
                        clicks_module += 1
                for item in room.get("spins_under_hammer", []):
                    if item.get("content") == "glitch":
                        dodged_spin += 1
        seen = fired + dodged_click + dodged_spin
        rows.append([
            key[0], key[1], str(seen), pct(dodged_click, seen), pct(dodged_spin, seen), pct(fired, seen),
            str(clicks_empty), str(clicks_module),
        ])
    parts.append(table(
        "Режим «Наган»: обход сбоев",
        ["Сессия", "Игрок", "Сбоев под курком", "Обошли щелчком", "Ушли прокруткой", "Выстрелили", "Щелчок по пустой", "Щелчок по модулю"],
        rows,
        "Бриф: если с подсматриванием обходят почти все сбои, психоз перестаёт пугать — подсматривание ограничить.",
    ))

    # Question 3: psychosis and rest.
    rows = []
    for key in keys:
        if key[0] == "без барабана":
            continue
        weighted = time = 0.0
        peaks: list[float] = []
        rooms_40 = rooms_70 = rooms = 0
        rest_low = choices_low = rest_high = choices_high = 0
        at_choice: list[tuple[float, float, str]] = []
        for r in groups[key]:
            for room in r["rooms"]:
                if room.get("kind") != "fight":
                    continue
                duration = room.get("duration_sec", 0.0)
                weighted += room.get("psychosis_avg", 0.0) * duration
                time += duration
                peak = room.get("psychosis_peak", 0.0)
                peaks.append(peak)
                rooms += 1
                rooms_40 += peak >= 40
                rooms_70 += peak >= 70
            for event in r.get("events", []):
                if event.get("type") == "door":
                    high = event.get("psychosis", 0.0) >= 40
                    took_rest = event.get("choice") == "rest"
                    if high:
                        choices_high += 1
                        rest_high += took_rest
                    else:
                        choices_low += 1
                        rest_low += took_rest
                    at_choice.append((event.get("psychosis", 0.0), event.get("hp", 0.0), event.get("choice", "")))
        names = {"rest": "отдых", "fight": "бой"}
        choice_text = "; ".join(f"{names.get(c, c)} при психозе {p:.0f}, здоровье {h:.0f}" for p, h, c in at_choice[:6])
        rows.append([
            key[0], key[1], "—" if time <= 0 else num(weighted / time), "—" if not peaks else num(max(peaks), 0),
            pct(rooms_40, rooms), pct(rooms_70, rooms),
            f"{rest_low} из {choices_low}", f"{rest_high} из {choices_high}", choice_text or "—",
        ])
    parts.append(table(
        "Вопрос 3: психоз и отдых",
        ["Сессия", "Игрок", "Средний психоз", "Пик", "Комнат с пиком ≥ 40", "≥ 70",
         "Отдых при психозе < 40", "Отдых при психозе ≥ 40", "Выбор двери"],
        rows,
        "Тревога: психоз не доходит до 40 или отдых берут всегда. Отдых сейчас бесплатный: выбор при психозе ниже 40 — это скорее нежелание драться, о вопросе 3 говорит выбор от 40.",
    ))

    # Question 4: modules.
    rows = []
    for key in keys:
        if key[0] == "без барабана":
            continue
        dropped = 0
        actions = defaultdict(int)
        install_at: list[int] = []
        ahead_at_install: list[int] = []
        screen: list[float] = []
        hesitated = 0
        for r in groups[key]:
            for event in r.get("events", []):
                if event.get("type") == "module_dropped":
                    dropped += 1
                elif event.get("type") == "module":
                    action = event.get("action", "?")
                    actions[action] += 1
                    if action == "install":
                        install_at.append(event.get("number_on_level", 0))
                        if "elites_ahead" in event:
                            ahead_at_install.append(event["elites_ahead"])
                    if event.get("offers", 0) > 1:
                        hesitated += 1
                    if event.get("screen_sec", 0.0) > 0.0:
                        screen.append(event["screen_sec"])
        by_number = defaultdict(int)
        for number in install_at:
            by_number[number] += 1
        rows.append([
            key[0], key[1], str(dropped), str(actions["install"]),
            ", ".join(f"{n}-й: {c}" for n, c in sorted(by_number.items())) or "—",
            ", ".join(str(n) for n in ahead_at_install) or "—",
            str(actions["scrap"]), str(actions["leave"]), str(actions["limit"]), str(hesitated), median(screen),
        ])
    parts.append(table(
        "Вопрос 4: модули",
        ["Сессия", "Игрок", "Упало", "Установлено", "Каким по счёту на уровне", "Элит впереди при установке", "В лом",
         "Оставили лежать", "Ушли по лимиту", "Открывали экран повторно", "Экран открыт, медиана, с"],
        rows,
        "Тревога: всегда ставят 1-й упавший или никогда не ставят. Признаки раздумья — экран открыт дольше нескольких "
        "секунд или открыт повторно; установка при «элит впереди: 0» — не ожидание, а последний шанс.",
    ))

    parts.append(who_hits(groups, keys))
    parts += stage_a(groups, keys)
    parts += task3(groups, keys, runs)

    # Deaths.
    deaths: dict[str, int] = defaultdict(int)
    for run in runs:
        for event in run.get("events", []):
            if event.get("type") == "death":
                attack = f" ({attack_name(event['attack'])})" if event.get("attack") else ""
                deaths[f"{event.get('level')}·{event.get('room')} — {event.get('killer') or '?'}{attack}"] += 1
    rows = [[place, str(count)] for place, count in sorted(deaths.items(), key=lambda item: -item[1])]
    parts.append(table("Где и от чего погибли", ["Комната — убийца", "Смертей"], rows or [["—", "0"]]))
    return "\n".join(parts)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("folder", type=Path, help="folder with the run_*.json files")
    parser.add_argument("--out", type=Path, help="write the Markdown here instead of stdout")
    args = parser.parse_args()
    if not args.folder.is_dir():
        print(f"not a folder: {args.folder}", file=sys.stderr)
        return 2
    runs = load(args.folder)
    if not runs:
        print("no run logs found", file=sys.stderr)
        return 1
    text = summarise(runs)
    if args.out:
        args.out.write_text(text, encoding="utf-8")
    else:
        sys.stdout.reconfigure(encoding="utf-8")
        print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
