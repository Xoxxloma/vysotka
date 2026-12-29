## The playtest record (PlaytestExport): a run log snapshot turned into the short record.
extends TestCase


func _snapshot() -> Dictionary:
	var room_1 := {
		"level": 1, "room": 1, "template": "kitchen", "finished": true, "duration_sec": 52.5,
		"damage_taken": 40.0, "damage_dealt": {"punch": 120.0, "throw": 30.0, "drum": 75.0, "other": 0.0},
		"kills_by_method": {"punch": 5, "drum": 3, "throw_env": 1, "friendly_brute": 1, "shaft": 0},
		"actions": {"punch": 30, "dash": 9, "grab": 3},
		"presses": {"punch": 34, "dash": 10},
		"grabs": 3, "throws": 2, "throw_hits": 1, "dash_strikes": 4,
		"throws_into": {"pipe": 1, "shaft": 0},
		"shots": [
			{"outcome": "module", "module": "wave", "wasted": false},
			{"outcome": "module", "module": "wave", "wasted": false},
			{"outcome": "module", "module": "lunge", "wasted": true},
			{"outcome": "misfire", "module": "", "wasted": false},
		],
		"misfires": 1, "glitches": 0,
		"hits_taken_by": {"creep_lunge": 3, "brute_charge": 1, "brute_grab": 1},
		"damage_taken_by": {"creep_lunge": 24.0, "brute_charge": 20.0, "brute_grab": 50.0},
		"breaks": [
			{"t": 4.5, "class": "small", "cause": "hit", "wave": 1},
			{"t": 9.0, "class": "cover", "cause": "throw", "wave": 1},
			{"t": 21.0, "class": "cover", "cause": "charge", "wave": 2},
			{"t": 22.0, "class": "hazard", "cause": "charge", "wave": 2},
		],
	}
	var room_2 := {
		"level": 1, "room": 2, "template": "hall", "finished": false, "duration_sec": 20.0,
		"damage_taken": 100.0, "damage_dealt": {"punch": 40.0},
		"kills_by_method": {"punch": 2},
		"shots": [], "hits_taken_by": {"brute_circle": 2}, "damage_taken_by": {"brute_circle": 50.0},
	}
	return {
		"header": {"started_at": "2026-12-01T03:00:00", "player_label": "А", "seed": 7, "waves_set": 3},
		"rooms": [room_1, room_2],
		"events": [{"type": "death", "killer": "brute", "attack": "brute_circle", "level": 1, "room": 2}],
		"result": {"outcome": "death", "level": 1, "room": 2, "run_time_sec": 72.5},
	}


func test_the_run_header_names_the_preset_and_the_death() -> bool:
	var record := PlaytestExport.summary(_snapshot())
	var run: Dictionary = record["run"]
	check_eq(run["waves_set"], 3, "the waves set")
	check_eq(run["outcome"], "death", "how the run ended")
	check_eq((run["death"] as Dictionary).get("attack"), "brute_circle", "what killed the hero")
	var rooms: Array = record["rooms"]
	check(not bool(rooms[0]["died_here"]) and bool(rooms[1]["died_here"]), "the room the hero died in is marked")
	return true


func test_a_room_counts_what_the_author_asked_for() -> bool:
	var room: Dictionary = PlaytestExport.summary(_snapshot())["rooms"][0]
	check_eq(room["time_sec"], 52.5, "time in the room")
	check_eq(room["damage_taken"], 40.0, "damage taken")
	check_eq(room["damage_dealt"], 225.0, "damage dealt, all sources")
	check_eq(room["kills"], 10, "kills, all methods")
	check_eq(room["kills_by"]["friendly"], 1, "a friendly kill of any enemy goes to friendly")
	check_eq(room["drum_kill_share"], 0.3, "the drum's share of the kills")
	var uses: Dictionary = room["uses"]
	check_eq(uses["punch"], 34, "punches: every press")
	check_eq(uses["grab"], 3, "grabs")
	check_eq(uses["throw_at_enemy"], 1, "throws that hit an enemy")
	check_eq(uses["throw_into_hazard"], 1, "throws a hazard took")
	check_eq(uses["dash"], 9, "dashes")
	var drum: Dictionary = room["drum"]
	check_eq(drum["shots"], 4, "every shot of the drum")
	check_eq((drum["by_module"] as Dictionary).get("wave"), 2, "shots by module")
	check_eq(drum["misfires"], 1, "misfires")
	check_eq(drum["wasted"], 1, "shots into the void")
	var brute: Dictionary = room["brute"]
	check_eq(brute["hits_by"]["charge"], 1, "the brute's charge hits")
	check_eq(brute["hits_by"]["grab"], 1, "the brute's grab hits")
	check_eq(brute["damage_by"]["grab"], 50.0, "with their damage")
	var breaks: Dictionary = room["breaks"]
	check_eq(breaks["by_class"]["cover"], 2, "covers broken")
	check_eq(breaks["by_cause"]["charge"], 2, "things the brute's charge broke")
	check_eq(breaks["counts"]["throws_through_cover"], 1, "a throw through a table")
	check_eq(breaks["counts"]["covers_by_brute"], 1, "a cover the brute broke")
	check_eq(breaks["counts"]["hazards_set_off"], 1, "a hazard set off by a break")
	check_eq(breaks["counts"]["covers_before_wave2"], 1, "covers gone before the second wave")
	check_eq(breaks["first_cover_sec"], 9.0, "when the first cover broke")
	return true


func test_totals_add_the_rooms_up() -> bool:
	var totals: Dictionary = PlaytestExport.summary(_snapshot())["totals"]
	check_eq(totals["rooms"], 2, "two rooms")
	check_eq(totals["damage_taken"], 140.0, "damage taken over the run")
	check_eq(totals["kills"], 12, "kills over the run")
	check_eq(totals["brute_hits_by"]["circle"], 2, "brute hits over the run")
	check_eq(totals["drum_kill_share"], 0.25, "the drum's share over the run")
	return true


## What of the build worked: the bosses' rooms and the others apart; a record made before it reads as before.
func test_the_build_s_work_in_rooms_and_with_bosses_apart() -> bool:
	var snapshot := _snapshot()
	check_eq(PlaytestExport.summary(snapshot)["totals"]["build"], {"rooms": {}, "bosses": {}}, "an old record: none")
	var third: Dictionary = (snapshot["rooms"][0] as Dictionary).duplicate(true)
	third["tier_type"] = "boss"
	(snapshot["rooms"] as Array).append(third)
	for index: int in 3:
		snapshot["rooms"][index]["build"] = {
			"perks": {"kinetic": {"kind": "card", "damage": 10.5 * (index + 1), "hits": index + 1, "procs": 1}},
			"again": {"harpoon": {"taken": 1, "to_drum": 2, "denied": 0}}, "shots": 3, "missed": index,
		}
	var build: Dictionary = PlaytestExport.summary(snapshot)["totals"]["build"]
	check_eq(build["rooms"], {
		"perks": {"kinetic": {"kind": "card", "damage": 31.5, "hits": 3, "procs": 2}},
		"again": {"harpoon": {"taken": 2, "to_drum": 4, "denied": 0}}, "shots": 6, "missed": 1,
	}, "two rooms summed")
	check_eq([build["bosses"]["perks"]["kinetic"]["damage"], build["bosses"]["missed"]], [31.5, 2], "the boss's apart")
	return true


func test_the_file_is_named_after_the_run_log() -> bool:
	check_eq(PlaytestExport.file_name_for("C:/x/logs/run_20261201_030000_seed7.json"),
		"playtest_20261201_030000_seed7.json", "the same stamp and seed")
	return true
