"""Turns the playtest records of the game into two CSV tables (autonomous run 1, item 4).

    python tools/playtests_to_csv.py [folder] [--out folder]

The game writes one playtest_*.json per run into user://playtests/ (game/run/playtest_export.gd),
again after every room and when the run ends. On Windows that folder is
%APPDATA%\\Godot\\app_userdata\\Высотка\\playtests — the default when no folder is given.

Writes, into --out (default: the folder read):
  playtest_rooms.csv — one row per room: who, which drum preset, the room, time, damage,
                       kills and the drum's share of them, what the hero used, the drum's
                       shots by module, misfires, overclocked shots (task 50), Q and R, shots into the void,
                       the brute's hits on the hero by attack; the perks that struck («id:damage/hits/procs»),
                       F's second presses, the chamber's shots that struck nobody;
  playtest_runs.csv  — one row per run: the same numbers summed over its rooms, how it ended
                       and what killed the hero.
Both are UTF-8 with a BOM and ";" between columns, so Excel opens them with Cyrillic as is.
Standard library only.
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import sys
from pathlib import Path

MODULES = ["wave", "lunge", "stun", "chain", "arson", "casing", "heartburst", "ram", "uppercut", "stim", "rage", "rewind"]
USES = ["punch", "grab", "throw", "throw_at_enemy", "throw_into_hazard", "dash", "dash_strike"]
DRUM = ["shots", "misfires", "overclocked", "steps", "skips", "spins", "wasted"]
KILLS = ["punch", "dash_strike", "throw", "throw_env", "shaft", "wall", "drum", "friendly", "other"]
BRUTE = ["circle", "piston", "charge", "grab", "other"]
# Task 5: what broke things (game/run/playtest_export.gd, breaks).
BREAK_CLASSES = ["small", "cover", "hazard"]
BREAK_CAUSES = ["hit", "throw", "dash", "charge", "knock", "module"]
BREAK_COUNTS = ["throws_through_cover", "hazards_set_off", "covers_by_brute", "covers_before_wave2"]
SOURCES = ["punch", "throw", "drum", "other"]
# Task 6: the boss's personalities (game/run/playtest_export.gd, tier.boss).
PERSONAS = ["cook", "cleaner", "concierge"]
# Rules 8v.17: the tiers whose exit health gets a column of its own (4 tiers and the roof).
TIERS = 4


def tier_columns(tier: dict, death: dict) -> dict:
    """The tier of a run (task 6): time, the way, rewards, scrap, modules, death, boss."""
    if not tier:
        return {}
    rewards = tier.get("rewards") or {}
    modules = tier.get("modules") or {}
    boss = tier.get("boss") or {}
    row = {
        "tier_time_sec": tier.get("time_sec", 0),
        "forks_taken": tier.get("forks_taken", ""),
        "rewards_offered": rewards.get("offered", 0),
        "rewards_taken": rewards.get("taken", 0),
        "scrap_paid": rewards.get("scrap_paid", 0),
        "scrap_run": tier.get("scrap_run", 0),
        "scrap_meta": tier.get("scrap_meta", 0),
        "modules_dropped": modules.get("dropped", 0),
        "modules_installed": modules.get("installed", 0),
        "modules_scrapped": modules.get("scrapped", 0),
        "modules_not_picked": modules.get("not_picked", 0),
        "pick_sec_mean": modules.get("pick_sec_mean", -1),
        "pick_sec": " ".join(str(s) for s in modules.get("pick_sec") or []),
        "screen_sec_mean": modules.get("screen_sec_mean", -1),
        "first_install_room": modules.get("first_install_room", 0),
        "modules_detail": modules.get("detail", ""),
        "climb_bought": (tier.get("climb") or {}).get("bought", ""),
        "climb_scrap_before": (tier.get("climb") or {}).get("scrap_before", ""),
        "climb_module": (tier.get("climb") or {}).get("module", ""),
        "death_tier_room": death.get("tier_room", ""),
        "death_tier_type": death.get("tier_type", ""),
        "death_wave": death.get("wave", ""),
        "boss_fight_sec": boss.get("fight_sec", -1),
        "boss_switches": boss.get("switches", 0),
    }
    for persona in PERSONAS:
        row[f"boss_damage_{persona}"] = (boss.get("damage_by_persona") or {}).get(persona, 0)
    # Rules 7a.11 (task 7): her phases, her damage by turn, the hero's by her attack,
    # the shield, the windows, the drum's stuns that hastened a change, the attempt.
    phases = boss.get("phase_sec") or {}
    for phase in ("1", "2", "3"):
        row[f"boss_phase{phase}_sec"] = phases.get(phase, 0)
    row["boss_phase_reached"] = boss.get("phase_reached", "")
    for persona in PERSONAS:
        row[f"boss_turn_damage_{persona}"] = (boss.get("turn_damage") or {}).get(persona, 0)
    row["boss_turns"] = " ".join(
        f"{t.get('who', '')}:{t.get('damage', 0)}" for t in boss.get("turns") or [])
    row["boss_damage_by_attack"] = " ".join(
        f"{k}:{v}" for k, v in sorted((boss.get("damage_by_attack") or {}).items()))
    shield = boss.get("shield") or {}
    row["boss_shield_raised"] = shield.get("raised", 0)
    for cause in ("wave", "thrown", "change"):
        row[f"boss_shield_{cause}"] = shield.get(cause, 0)
    windows = boss.get("windows") or {}
    row["boss_windows"] = windows.get("opened", 0)
    row["boss_windows_used"] = windows.get("used", 0)
    row["boss_window_hits"] = windows.get("hits", 0)
    row["boss_hastened"] = boss.get("hastened", 0)
    row["boss_attempt"] = boss.get("attempt", 0)
    row["boss_won_on_attempt"] = boss.get("won_on_attempt", 0)
    # Rules 8b.24 (task 8): the choices of the tier, what each path did at its
    # fork, the fists' factors from the upgrades at the boss's door.
    choices = tier.get("choices") or {}
    row["upgrades_taken"] = choices.get("upgrades", 0)
    row["augments_taken"] = choices.get("augments", 0)
    row["choice_screen_sec_mean"] = choices.get("screen_sec_mean", -1)
    row["choices_detail"] = choices.get("detail", "")
    row["forks_changes"] = " ".join(
        f"{f.get('taken', '')}:{f.get('change', '') or '-'}" for f in tier.get("forks") or [] if f.get("taken"))
    fists = tier.get("fists_at_boss") or {}
    row["fists_at_boss_damage"] = fists.get("damage", "")
    row["fists_at_boss_tempo"] = fists.get("tempo", "")
    row["fists_at_boss_product"] = fists.get("product", "")
    # Rules 8zh.6 (task 14): the tier's kills, all and by role, the room of the
    # first brute, what «Нанорем» gave back.
    row["kills_total"] = tier.get("kills_total", 0)
    row["kills_by_role"] = by_role(tier.get("kills_by_role") or {})
    row["first_brute_room"] = tier.get("first_brute_room", 0)
    row["first_brute_sec"] = tier.get("first_brute_sec", -1)
    row["nanorem_healed"] = tier.get("nanorem_healed", 0)
    # Rules 8v.17: the health he left each tier with, up its stairs too ("": not left).
    hp_exit = tier.get("hp_exit")
    hp_exit = hp_exit if isinstance(hp_exit, dict) else {}
    for number in range(1, TIERS + 1):
        row[f"tier{number}_hp_exit"] = hp_exit.get(str(number), "")
    # Rules 8c.17 (task 10): what broke the brutes' armour, and the elites' shields.
    guards = tier.get("guards") or {}
    armor = guards.get("armor") or {}
    row["armor_broken_by_shot"] = armor.get("shot", 0)
    row["armor_broken_by_hazard"] = armor.get("hazard", 0)
    row["shields_broken"] = sum((guards.get("shield") or {}).values())
    return row


def by_role(kills: dict) -> str:
    """The kills by role as one cell: "creep:40 brute:3" (most first)."""
    return " ".join(f"{role}:{count}" for role, count in sorted(kills.items(), key=lambda item: (-item[1], item[0])))


def default_folder() -> Path:
    appdata = os.environ.get("APPDATA", "")
    return Path(appdata) / "Godot" / "app_userdata" / "Высотка" / "playtests"


def load(folder: Path) -> list[tuple[str, dict]]:
    records = []
    for path in sorted(folder.glob("playtest_*.json")):
        try:
            records.append((path.name, json.loads(path.read_text(encoding="utf-8"))))
        except (OSError, ValueError) as error:
            print(f"skipped {path.name}: {error}", file=sys.stderr)
    return records


def run_columns(name: str, run: dict) -> dict:
    death = run.get("death") or {}
    return {
        "file": name,
        "player": run.get("player_label", ""),
        "started_at": run.get("started_at", ""),
        "seed": run.get("seed", ""),
        "preset": run.get("drum_preset_name", ""),
        "waves_set": run.get("waves_set", ""),
    } | ({"outcome": run.get("outcome", ""), "death_attack": death.get("attack", ""), "death_killer": death.get("killer", "")})


def breaks(by_class: dict, by_cause: dict, counts: dict) -> dict:
    row = {}
    for key in BREAK_CLASSES:
        row[f"broken_{key}"] = by_class.get(key, 0)
    for key in BREAK_CAUSES:
        row[f"broken_by_{key}"] = by_cause.get(key, 0)
    for key in BREAK_COUNTS:
        row[key] = counts.get(key, 0)
    return row


def numbers(source: dict, by_module: dict, brute_hits: dict, brute_damage: dict) -> dict:
    row = {
        "time_sec": source.get("time_sec", 0),
        "damage_taken": source.get("damage_taken", 0),
        "damage_dealt": source.get("damage_dealt", 0),
    }
    for key in SOURCES:
        row[f"dealt_{key}"] = (source.get("damage_dealt_by") or {}).get(key, 0)
    row["kills"] = source.get("kills", 0)
    for key in KILLS:
        row[f"kills_{key}"] = (source.get("kills_by") or {}).get(key, 0)
    row["drum_kill_share"] = source.get("drum_kill_share", -1)
    for key in USES:
        row[f"use_{key}"] = (source.get("uses") or {}).get(key, 0)
    drum = source.get("drum") or {}
    for key in DRUM:
        row[f"drum_{key}"] = drum.get(key, 0)
    # Q per shot: steps of steps 2-3 and dry clicks of 4A against the shots fired.
    shots = drum.get("shots", 0) or 0
    row["q_per_shot"] = round((drum.get("steps", 0) + drum.get("skips", 0)) / shots, 2) if shots else ""
    for module in MODULES:
        row[f"shot_{module}"] = by_module.get(module, 0)
    others = sum(v for k, v in by_module.items() if k not in MODULES)
    row["shot_other"] = others
    for key in BRUTE:
        row[f"brute_hits_{key}"] = brute_hits.get(key, 0)
        row[f"brute_damage_{key}"] = brute_damage.get(key, 0)
    return row


def build_columns(build: dict) -> dict:
    """What of the hero's build worked (game/run/run_log_build.gd): the perks that struck, most damage first, F's second
    presses the chamber took and the presses that went to the drum, the chamber's shots that struck nobody. A record made
    before it has none: empty cells."""
    if not build:
        return {"perks": "", "no_owner_damage": "", "again_taken": "", "again_to_drum": "", "chamber_missed": ""}
    perks = sorted((build.get("perks") or {}).items(), key=lambda item: (-item[1].get("damage", 0), item[0]))
    again = (build.get("again") or {}).values()
    return {
        "perks": " ".join(f"{perk}:{line.get('damage', 0):g}/{line.get('hits', 0)}/{line.get('procs', 0)}" for perk, line in perks),
        "no_owner_damage": (build.get("no_owner") or {}).get("damage", 0),
        "again_taken": sum(row.get("taken", 0) for row in again),
        "again_to_drum": sum(row.get("to_drum", 0) for row in again),
        "chamber_missed": build.get("missed", 0),
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", nargs="?", default=None, help="folder with playtest_*.json (default: the game's user folder)")
    parser.add_argument("--out", default=None, help="where the CSV files go (default: the folder read)")
    args = parser.parse_args()
    folder = Path(args.folder) if args.folder else default_folder()
    if not folder.is_dir():
        print(f"no such folder: {folder}", file=sys.stderr)
        return 1
    out = Path(args.out) if args.out else folder
    out.mkdir(parents=True, exist_ok=True)
    records = load(folder)
    rooms_rows, runs_rows = [], []
    for name, record in records:
        run = record.get("run") or {}
        head = run_columns(name, run)
        for room in record.get("rooms") or []:
            row = dict(head)
            row.update({"level": room.get("level", ""), "room": room.get("room", ""), "template": room.get("template", ""),
                        "finished": room.get("finished", ""), "died_here": room.get("died_here", ""),
                        "tier_type": room.get("tier_type", ""), "path": room.get("path", ""),
                        "place_path": room.get("place_path", ""), "misfire_share": room.get("misfire_share", -1),
                        # Rules 8zh.6 (task 14): health in and out, kills by role, «Нанорем».
                        "hp_enter": room.get("hp_enter", ""), "hp_exit": room.get("hp_exit", ""),
                        "kills_by_role": by_role(room.get("kills_by_role") or {}),
                        "nanorem_healed": room.get("nanorem_healed", 0)})
            brute = room.get("brute") or {}
            row.update(numbers(room, (room.get("drum") or {}).get("by_module") or {}, brute.get("hits_by") or {}, brute.get("damage_by") or {}))
            br = room.get("breaks") or {}
            row.update(breaks(br.get("by_class") or {}, br.get("by_cause") or {}, br.get("counts") or {}))
            row["first_cover_broken_sec"] = br.get("first_cover_sec", -1)
            row.update(build_columns(room.get("build") or {}))
            rooms_rows.append(row)
        totals = record.get("totals") or {}
        row = dict(head)
        row.update({"rooms": totals.get("rooms", 0), "last_level": run.get("level", ""), "last_room": run.get("room", ""),
                    "run_time_sec": run.get("run_time_sec", 0)})
        flat = dict(totals)
        row.update(numbers(flat, totals.get("drum_by_module") or {}, totals.get("brute_hits_by") or {}, totals.get("brute_damage_by") or {}))
        row.update(breaks(totals.get("breaks_by_class") or {}, totals.get("breaks_by_cause") or {}, totals.get("breaks") or {}))
        for part, build in (("rooms", (totals.get("build") or {}).get("rooms")), ("bosses", (totals.get("build") or {}).get("bosses"))):
            row.update({f"{part}_{key}": value for key, value in build_columns(build or {}).items()})
        row.update(tier_columns(record.get("tier") or {}, run.get("death") or {}))
        runs_rows.append(row)
    for file_name, rows in (("playtest_rooms.csv", rooms_rows), ("playtest_runs.csv", runs_rows)):
        path = out / file_name
        fields: list[str] = []
        for row in rows:
            for key in row:
                if key not in fields:
                    fields.append(key)
        with path.open("w", encoding="utf-8-sig", newline="") as handle:
            writer = csv.DictWriter(handle, fieldnames=fields, delimiter=";")
            writer.writeheader()
            writer.writerows(rows)
        print(f"{path}: {len(rows)} rows")
    return 0


if __name__ == "__main__":
    sys.exit(main())
