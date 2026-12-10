"""Time and deaths in the rooms of each decree against the ordinary fighting rooms of the same tier
(design.md rules 8yam.5, task 31.18).

    python tools/decree_report.py [folder or playtest_*.json ...] [--recursive] [--out report.md] [--json report.json]
    python tools/decree_report.py --self-test

Reads the playtest records the game writes (game/run/playtest_export.gd: user://playtests/playtest_*.json;
on Windows %APPDATA%\\Godot\\app_userdata\\Высотка\\playtests - the default when nothing is given;
--recursive also reads every playtests folder under the folders given). A room of a record carries
its tier (level), its kind (tier_type), its time (time_sec), cleared (finished) or the hero's death
(died_here), the hero's damage, and since task 31 its decree: `decree`, the decree's id or empty.

The rooms compared (rules 8yam.1): the ordinary fighting rooms - fight, skirmish, horde. Each decree's
rooms against those of the same tier with no decree:
  - rooms: how many were entered; cleared - how many were won (the time is theirs only);
  - time: median and mean of the cleared ones, and the median of each one's time against the
    median of the plain rooms of its own tier and kind (a decree in a horde against hordes) -
    «×1.30» is 30 % longer;
  - deaths: the rooms the hero died in, and per 10 rooms entered;
  - the hero's damage: mean a room.
A room the run left without either (a quit, a session switch) is not counted. The decree's own
counters (rules 8yam.6-11, «запись») are summed by name when the record has them: the room's
`decree_stats` (a dictionary of numbers) or its top-level `decree_*` numbers.
Markdown on stdout (or --out); --json writes the same numbers for a page. Standard library only.
"""

from __future__ import annotations

import argparse
import json
import os
import statistics
import sys
from collections import defaultdict
from pathlib import Path

# Rules 8yam.6-11, 12a, in the order of decree/force 1-6 (8ya-p.1: «Очередь» gone).
DECREES = [
    ("capital", "Капремонт"),
    ("crowding", "Уплотнение"),
    ("flood", "Затопление"),
    ("roulette", "Русская рулетка"),
    ("jog", "Бег трусцой"),
    ("heavy", "Тяжёлое решение"),
]
DECREE_NAMES = dict(DECREES)
# Rules 8yam.1: «обычные боевые» - бой, стычка, наплыв.
ORDINARY = ("skirmish", "fight", "horde")
KIND_NAMES = {"skirmish": "стычка", "fight": "бой", "horde": "наплыв"}
PLAIN = ""
STATS_KEY = "decree_stats"


def default_folder() -> Path:
    appdata = os.environ.get("APPDATA", "")
    return Path(appdata) / "Godot" / "app_userdata" / "Высотка" / "playtests"


def files_of(paths: list[Path], recursive: bool) -> list[Path]:
    found: list[Path] = []
    for path in paths:
        if path.is_file():
            found.append(path)
        elif path.is_dir():
            found += sorted(path.rglob("playtest_*.json") if recursive else path.glob("playtest_*.json"))
        else:
            print(f"no such file or folder: {path}", file=sys.stderr)
    unique: list[Path] = []
    seen: set[Path] = set()
    for path in found:
        key = path.resolve()
        if key not in seen:
            seen.add(key)
            unique.append(path)
    return unique


def load(paths: list[Path]) -> list[dict]:
    records = []
    for path in paths:
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as error:
            print(f"skipped {path}: {error}", file=sys.stderr)
            continue
        if not isinstance(data, dict) or not isinstance(data.get("rooms"), list):
            print(f"skipped {path}: not a playtest record", file=sys.stderr)
            continue
        data["_file"] = str(path)
        records.append(data)
    return records


def decree_of(room: dict) -> str:
    value = room.get("decree")
    return value if isinstance(value, str) else PLAIN


def number(value: object) -> float | None:
    if isinstance(value, bool):
        return float(value)
    if isinstance(value, (int, float)):
        return float(value)
    return None


def counters_of(room: dict) -> dict[str, float]:
    """The decree's own counters of a room: its decree_stats and its top-level decree_* numbers."""
    found: dict[str, float] = {}
    stats = room.get(STATS_KEY)
    if isinstance(stats, dict):
        for key, value in stats.items():
            amount = number(value)
            if amount is not None:
                found[str(key)] = amount
    for key, value in room.items():
        if key.startswith("decree_") and key != STATS_KEY:
            amount = number(value)
            if amount is not None:
                found[key[len("decree_"):]] = amount
    return found


class Group:
    """The rooms of one tier and one decree (or none)."""

    def __init__(self) -> None:
        self.entered = 0
        self.deaths = 0
        self.times: list[float] = []
        self.ratios: list[float] = []
        self.damage: list[float] = []
        self.kinds: dict[str, int] = defaultdict(int)
        self.counters: dict[str, float] = defaultdict(float)

    def as_dict(self) -> dict:
        return {
            "rooms": self.entered,
            "cleared": len(self.times),
            "deaths": self.deaths,
            "deaths_per_10": round(10.0 * self.deaths / self.entered, 2) if self.entered else None,
            "time_median": round(statistics.median(self.times), 2) if self.times else None,
            "time_mean": round(statistics.fmean(self.times), 2) if self.times else None,
            "time_vs_plain": round(statistics.median(self.ratios), 3) if self.ratios else None,
            "damage_mean": round(statistics.fmean(self.damage), 1) if self.damage else None,
            "kinds": dict(self.kinds),
            "counters": {key: round(value, 2) for key, value in self.counters.items()},
        }


def summarise(records: list[dict]) -> dict:
    """{"files", "runs_with_field", "tiers": {tier: {decree or "": Group.as_dict()}}, "unknown": [ids]}."""
    rooms: list[dict] = []
    with_field = 0
    for record in records:
        has = False
        for room in record.get("rooms") or []:
            if not isinstance(room, dict):
                continue
            has = has or "decree" in room
            if room.get("tier_type") not in ORDINARY:
                continue
            if not room.get("finished") and not room.get("died_here"):
                continue
            rooms.append(room)
        with_field += has
    # The plain rooms' median time by tier and kind, and by tier: what a decree room is set against.
    plain_times: dict[tuple[int, str], list[float]] = defaultdict(list)
    plain_tier: dict[int, list[float]] = defaultdict(list)
    for room in rooms:
        if decree_of(room) == PLAIN and room.get("finished") and not room.get("died_here"):
            tier = int(room.get("level", 0))
            plain_times[(tier, room["tier_type"])].append(float(room.get("time_sec", 0.0)))
            plain_tier[tier].append(float(room.get("time_sec", 0.0)))
    groups: dict[int, dict[str, Group]] = defaultdict(lambda: defaultdict(Group))
    unknown: set[str] = set()
    for room in rooms:
        tier = int(room.get("level", 0))
        decree = decree_of(room)
        if decree != PLAIN and decree not in DECREE_NAMES:
            unknown.add(decree)
        group = groups[tier][decree]
        group.entered += 1
        group.kinds[room["tier_type"]] += 1
        group.damage.append(float(room.get("damage_taken", 0.0)))
        if room.get("died_here"):
            group.deaths += 1
        else:
            time = float(room.get("time_sec", 0.0))
            group.times.append(time)
            if decree != PLAIN:
                base = plain_times.get((tier, room["tier_type"])) or plain_tier.get(tier)
                if base and statistics.median(base) > 0.0:
                    group.ratios.append(time / statistics.median(base))
        for key, value in counters_of(room).items():
            group.counters[key] += value
    order = [PLAIN] + [d for d, _ in DECREES] + sorted(unknown)
    tiers = {
        tier: {decree: groups[tier][decree].as_dict() for decree in order if decree in groups[tier]}
        for tier in sorted(groups)
    }
    return {"files": len(records), "runs_with_field": with_field, "tiers": tiers, "unknown": sorted(unknown)}


def cell(value: object, digits: int = 1, prefix: str = "") -> str:
    if value is None:
        return "—"
    if isinstance(value, float):
        return f"{prefix}{value:.{digits}f}"
    return f"{prefix}{value}"


def markdown(summary: dict) -> str:
    out = [
        "# Постановления: время и смерти против обычных боевых",
        "",
        f"Записей плейтеста: {summary['files']}, из них с полем `decree`: {summary['runs_with_field']}. "
        "Обычные боевые — бой, стычка, наплыв (§8ям.1). Время — только пройденных комнат; «против обычных» — "
        "медиана отношения времени комнаты к медиане обычных того же яруса и вида (×1.30 — на 30 % дольше).",
        "",
    ]
    if not summary["tiers"]:
        out += ["Боевых комнат в записях нет.", ""]
    for tier, by_decree in summary["tiers"].items():
        out += [f"## Ярус {tier}", ""]
        out.append("| Комнаты | Вошёл | Прошёл | Время, медиана, с | Время, среднее, с | Против обычных | Смертей | На 10 комнат | Урон герою, среднее | Виды |")
        out.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
        for decree, row in by_decree.items():
            name = "обычные боевые" if decree == PLAIN else DECREE_NAMES.get(decree, f"`{decree}` (неизвестное)")
            kinds = ", ".join(f"{KIND_NAMES.get(k, k)} {n}" for k, n in sorted(row["kinds"].items(), key=lambda i: ORDINARY.index(i[0]) if i[0] in ORDINARY else 9))
            out.append(
                f"| {name} | {row['rooms']} | {row['cleared']} | {cell(row['time_median'])} | {cell(row['time_mean'])} | "
                f"{cell(row['time_vs_plain'], 2, '×') if decree != PLAIN else '—'} | {row['deaths']} | {cell(row['deaths_per_10'])} | "
                f"{cell(row['damage_mean'], 0)} | {kinds or '—'} |"
            )
        out.append("")
        counted = [(decree, row) for decree, row in by_decree.items() if decree != PLAIN and row["counters"]]
        if counted:
            out += [f"Счётчики постановлений, ярус {tier} (сумма · на комнату):", ""]
            for decree, row in counted:
                parts = ", ".join(f"{key} {value:g} · {value / row['rooms']:.1f}" for key, value in sorted(row["counters"].items()))
                out.append(f"- {DECREE_NAMES.get(decree, decree)}: {parts}")
            out.append("")
    if summary["unknown"]:
        out += [f"Неизвестные id постановлений в записях: {', '.join(summary['unknown'])}.", ""]
    return "\n".join(out)


def self_test() -> int:
    """The numbers on records built here (nothing read or written on disk)."""
    def room(tier: int, kind: str, time: float, decree: str | None = None, died: bool = False, damage: float = 0.0, **extra) -> dict:
        data = {"level": tier, "tier_type": kind, "time_sec": time, "finished": not died, "died_here": died, "damage_taken": damage}
        if decree is not None:
            data["decree"] = decree
        data.update(extra)
        return data

    records = [
        {"rooms": [
            room(1, "stairway", 5.0), room(1, "skirmish", 40.0, ""), room(1, "fight", 60.0, ""), room(1, "rest", 4.0),
            room(1, "fight", 90.0, "crowding", damage=30.0, decree_stats={"moved_in": 5.0, "held_sec": 12.0}),
            room(1, "elite", 80.0, "capital"),  # an elite is never counted
            room(1, "horde", 100.0, ""),
        ]},
        {"rooms": [
            room(1, "fight", 80.0, ""), room(1, "skirmish", 50.0, "crowding", decree_stats={"moved_in": 3.0}),
            room(1, "fight", 0.0, "capital", died=True, damage=100.0),
            {"level": 1, "tier_type": "fight", "time_sec": 20.0, "finished": False, "died_here": False, "decree": "jog"},  # quit
        ]},
        {"rooms": [room(2, "fight", 70.0), room(2, "horde", 120.0, "flood", decree_falls=3), room(2, "horde", 110.0, "")]},
        {"rooms": [room(2, "skirmish", 45.0)]},  # a record from before the field
    ]
    summary = summarise(records)
    problems = []

    def expect(what: str, got: object, want: object) -> None:
        if got != want:
            problems.append(f"{what}: {got!r}, want {want!r}")

    t1 = summary["tiers"][1]
    expect("files", summary["files"], 4)
    expect("records with the field", summary["runs_with_field"], 3)
    expect("tier 1 groups", list(t1), ["", "capital", "crowding"])
    expect("plain rooms", t1[""]["rooms"], 4)
    expect("plain median", t1[""]["time_median"], 70.0)
    expect("crowding rooms", t1["crowding"]["rooms"], 2)
    # 90 against the fights' median 70 (60, 80); 50 against the skirmishes' 40.
    expect("crowding against plain", t1["crowding"]["time_vs_plain"], round(statistics.median([90.0 / 70.0, 50.0 / 40.0]), 3))
    expect("crowding counters", t1["crowding"]["counters"], {"moved_in": 8.0, "held_sec": 12.0})
    expect("capital: one died, the elite not counted", (t1["capital"]["rooms"], t1["capital"]["deaths"], t1["capital"]["cleared"]), (1, 1, 0))
    expect("capital deaths per 10", t1["capital"]["deaths_per_10"], 10.0)
    expect("the quit room not counted", "jog" in t1, False)
    t2 = summary["tiers"][2]
    expect("tier 2: a missing field is plain", t2[""]["rooms"], 3)
    expect("flood against the hordes", t2["flood"]["time_vs_plain"], round(120.0 / 110.0, 3))
    expect("flood top-level counter", t2["flood"]["counters"], {"falls": 3.0})
    text = markdown(summary)
    for needle in ("## Ярус 1", "Уплотнение", "Капремонт", "Затопление", "обычные боевые"):
        if needle not in text:
            problems.append(f"markdown without {needle!r}")
    sys.stdout.reconfigure(encoding="utf-8")
    for problem in problems:
        print("FAIL " + problem)
    print("self-test: " + ("ok" if not problems else f"{len(problems)} failed"))
    return 0 if not problems else 1


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0], formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="*", type=Path, help="playtest_*.json files or folders (default: the game's user folder)")
    parser.add_argument("--recursive", action="store_true", help="read every playtest_*.json under the folders")
    parser.add_argument("--out", type=Path, help="write the Markdown here instead of stdout")
    parser.add_argument("--json", type=Path, help="also write the numbers as JSON here")
    parser.add_argument("--self-test", action="store_true", help="check the numbers on built-in records and exit")
    args = parser.parse_args()
    if args.self_test:
        return self_test()
    paths = files_of(args.paths or [default_folder()], args.recursive)
    records = load(paths)
    if not records:
        print("no playtest records found", file=sys.stderr)
        return 1
    summary = summarise(records)
    text = markdown(summary)
    if args.json:
        args.json.write_text(json.dumps(summary, ensure_ascii=False, indent=1), encoding="utf-8")
    if args.out:
        args.out.write_text(text, encoding="utf-8")
    else:
        sys.stdout.reconfigure(encoding="utf-8")
        print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
