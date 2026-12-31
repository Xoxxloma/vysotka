"""tools/playtests_to_csv.py: the tier's record (game/run/playtest_export.gd, rules §8ж.6, §7а.11) reaches the two
CSV tables - each column there, with its value. Was test_tier_log's test_the_csv_tool_has_the_tier_s_columns.

    python tools/tests/test_playtests_to_csv.py
"""
import csv
import json
import os
import subprocess
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import TOOLS, Scratch, plant  # noqa: E402 - beside this test

TOOL = os.path.join(TOOLS, "playtests_to_csv.py")
RECORD = {
    "run": {"seed": 1, "death": {"tier_room": 4, "tier_type": "fight", "wave": 2}},
    "rooms": [{"level": 1, "room": 4, "tier_type": "fight", "path": "vent", "place_path": "stairs", "misfire_share": 0.25,
               "hp_enter": 90.0, "hp_exit": 41.0, "kills_by_role": {"creep": 20, "brute": 1}, "nanorem_healed": 4.5}],
    "totals": {},
    "tier": {
        "time_sec": 300.0, "forks_taken": "vent>flats", "rewards": {"offered": 2, "taken": 2, "scrap_paid": 10},
        "scrap_run": 15, "scrap_meta": 40,
        "modules": {"dropped": 3, "installed": 1, "scrapped": 1, "not_picked": 1, "pick_sec": [3.5, 2.0], "pick_sec_mean": 2.75,
                    "screen_sec": [12.0, 4.0], "screen_sec_mean": 8.0, "first_install_room": 3,
                    "detail": "arson@2<wave+1; chain:scrap; stun:left"},
        "climb": {"bought": "hp", "price": 25, "scrap_before": 60, "module": ""},
        "boss": {"fight_sec": 150.0, "switches": 4, "damage_by_persona": {"cook": 20.0, "cleaner": 5.0, "concierge": 0.0},
                 "phase_sec": {"1": 45.0, "2": 60.0, "3": 45.0}, "phase_reached": 3,
                 "turns": [{"who": "cook", "damage": 300.0, "phase": 1}],
                 "turn_damage": {"cook": 300.0, "cleaner": 0.0, "concierge": 0.0},
                 "damage_by_attack": {"boil": 12.0, "knife": 5.0}, "shield": {"raised": 2, "wave": 1, "thrown": 1, "change": 0},
                 "windows": {"opened": 6, "used": 4, "hits": 9}, "hastened": 2, "attempt": 3, "won_on_attempt": 3},
        "forks": [{"room": 2, "offered": ["stairs", "flats"], "taken": "flats", "change": "fight>elite"}],
        "choices": {"upgrades": 2, "augments": 1, "screen_sec_mean": 6.5, "detail": "upgrade:karepin@3; augment:lunge@4>2"},
        "fists_at_boss": {"damage": 1.3, "tempo": 1.2, "product": 1.56},
        "guards": {"armor": {"shot": 3, "hazard": 2}, "shield": {"behind": 1, "knocked": 1}},
        "kills_total": 43, "kills_by_role": {"brute": 3, "creep": 40}, "first_brute_room": 2, "first_brute_sec": 61.5,
        "nanorem_healed": 12.0, "hp_exit": {"1": 63.5},
    },
}
RUNS_COLUMNS = [
    "tier_time_sec", "forks_taken", "rewards_offered", "rewards_taken", "scrap_run", "scrap_meta", "modules_dropped",
    "modules_installed", "modules_scrapped", "modules_not_picked", "pick_sec_mean", "screen_sec_mean",
    "first_install_room", "modules_detail", "climb_bought", "climb_scrap_before", "climb_module", "death_tier_room",
    "death_tier_type", "death_wave", "boss_fight_sec", "boss_switches", "boss_damage_cook",
    "boss_phase1_sec", "boss_phase3_sec", "boss_phase_reached", "boss_turn_damage_cook", "boss_turns",
    "boss_damage_by_attack", "boss_shield_raised", "boss_shield_wave", "boss_shield_thrown", "boss_shield_change",
    "boss_windows", "boss_windows_used", "boss_window_hits", "boss_hastened", "boss_attempt", "boss_won_on_attempt",
    "upgrades_taken", "augments_taken", "choice_screen_sec_mean", "choices_detail", "forks_changes",
    "fists_at_boss_damage", "fists_at_boss_tempo", "fists_at_boss_product",
    "kills_total", "kills_by_role", "first_brute_room", "first_brute_sec", "nanorem_healed",
    "tier1_hp_exit", "tier2_hp_exit", "tier3_hp_exit", "tier4_hp_exit",
    "armor_broken_by_shot", "armor_broken_by_hazard", "shields_broken",
]
ROOMS_COLUMNS = ["tier_type", "path", "place_path", "misfire_share", "hp_enter", "hp_exit", "kills_by_role", "nanorem_healed"]


def header(table):
    """The columns of a table (";" and a BOM for Excel): its first line exactly - no column found inside another's."""
    return table.split("\n", 1)[0].strip().removeprefix("\ufeff").split(";")


BUILD = {
    "perks": {"harpoon_current": {"kind": "passive", "damage": 40.5, "hits": 4, "procs": 2},
              "kinetic": {"kind": "card", "damage": 90.0, "hits": 3, "procs": 1}},
    "own": {"harpoon": {"kind": "chamber", "damage": 60.0, "hits": 2, "procs": 2}},
    "no_owner": {"damage": 12.0, "hits": 1, "by": {"wall": 12.0}}, "environment": 0.0,
    "again": {"harpoon": {"taken": 3, "to_drum": 5, "denied": 1}}, "shots": 4, "missed": 1,
}


def tables(record):
    """[the runs' rows, the rooms' rows] of the tool on one record, each row {column: value}."""
    with Scratch() as folder:
        plant(folder, "playtest_test.json", json.dumps(record))
        run = subprocess.run([sys.executable, "-I", TOOL, folder], capture_output=True, text=True, encoding="utf-8")
        assert run.returncode == 0, run.stdout + run.stderr
        out = []
        for name in ("playtest_runs.csv", "playtest_rooms.csv"):
            with open(os.path.join(folder, name), encoding="utf-8-sig", newline="") as f:
                out.append(list(csv.DictReader(f, delimiter=";")))
        return out


class BuildColumns(unittest.TestCase):

    def test_what_of_the_build_worked(self):
        record = json.loads(json.dumps(RECORD))
        record["rooms"][0]["build"] = BUILD
        record["totals"]["build"] = {"rooms": BUILD, "bosses": {}}
        runs, rooms = tables(record)
        self.assertEqual(rooms[0]["perks"], "kinetic:90/3/1 harpoon_current:40.5/4/2", "damage/hits/procs, the most first")
        self.assertEqual([rooms[0][key] for key in ("no_owner_damage", "again_taken", "again_to_drum", "chamber_missed")], ["12.0", "3", "5", "1"])
        self.assertEqual([runs[0]["rooms_perks"], runs[0]["bosses_perks"]], ["kinetic:90/3/1 harpoon_current:40.5/4/2", ""])

    def test_a_record_made_before_it_has_empty_cells(self):
        runs, rooms = tables(RECORD)
        self.assertEqual([rooms[0]["perks"], rooms[0]["chamber_missed"], runs[0]["rooms_again_taken"]], ["", "", ""])


class TierColumns(unittest.TestCase):

    def test_the_tier_s_columns_and_values(self):
        with Scratch() as folder:
            plant(folder, "playtest_test.json", json.dumps(RECORD))
            run = subprocess.run([sys.executable, "-I", TOOL, folder], capture_output=True, text=True, encoding="utf-8")
            self.assertEqual(run.returncode, 0, "the tool ran: " + run.stdout + run.stderr)
            with open(os.path.join(folder, "playtest_runs.csv"), encoding="utf-8", newline="") as f:
                runs = f.read().replace("\r\n", "\n")
            with open(os.path.join(folder, "playtest_rooms.csv"), encoding="utf-8", newline="") as f:
                rooms = f.read().replace("\r\n", "\n")
        for column in RUNS_COLUMNS:
            self.assertIn(column, header(runs), "the runs' table")
        # The row's last three (a quoted field before them may hold a ";").
        values = runs.split("\n")[1].strip().split(";")
        self.assertEqual(header(runs)[-3:], ["armor_broken_by_shot", "armor_broken_by_hazard", "shields_broken"])
        self.assertEqual(values[-3:], ["3", "2", "2"], "§8в.17 the armour by a shot 3, by a hazard 2; shields 2")
        self.assertIn("vent>flats", runs)
        self.assertIn("arson@2<wave+1", runs)
        self.assertIn("boil:12.0 knife:5.0", runs, "the boss's damage by attack")
        self.assertIn("cook:300.0", runs, "her turns' damage")
        self.assertIn("upgrade:karepin@3; augment:lunge@4>2", runs, "§8б.24 the choices")
        self.assertIn("flats:fight>elite", runs, "the forks' changes")
        self.assertIn("1.56", runs, "the fists at the boss")
        for column in ROOMS_COLUMNS:
            self.assertIn(column, header(rooms), "the rooms' table")
        self.assertIn("creep:40 brute:3", runs, "§8ж.6 the kills by role in one cell, most first")
        self.assertIn("creep:20 brute:1", rooms)
        columns = header(runs)
        cells = dict(zip(columns[-7:], values[-7:]))
        self.assertEqual([cells["tier1_hp_exit"], cells["tier2_hp_exit"]], ["63.5", ""], "§8в.17 tier 1 left with 63.5, tier 2 not")


if __name__ == "__main__":
    unittest.main()
