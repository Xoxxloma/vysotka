extends TestCase
## The level table against docs/features/drum-brawl/design.md, section 8.
## Levels, rooms and waves are numbered from 1, as in the rules.

const CREEP := &"creep"
const BRUTE := &"brute"
const SUPPORT := &"support"
const SHOOTER := &"shooter"

const SET_KEY := &"level/waves_set"
const SOURCE := &"test_level_table"

## The table of D-035 (section 8, `level/waves_set` = 0) with the places of
## the jumper and the kamikaze empty, typed as [creeps, brutes, supports] per
## wave. WAVES[level - 1][room - 1]; room 4 is its fight variant.
const WAVES: Array[Array] = [
	[
		[[3, 0, 0], [4, 0, 0]],
		[[4, 0, 0], [4, 0, 0]],
		[[0, 1, 0], [3, 1, 0]],
		[[4, 0, 0], [3, 1, 0]],
		[[2, 0, 1], [3, 1, 1]],
		[[2, 0, 0], [3, 1, 1]],
	],
	[
		[[4, 0, 1], [3, 1, 0]],
		[[3, 0, 0], [3, 1, 1]],
		[[2, 1, 0], [3, 1, 1]],
		[[4, 0, 1], [3, 1, 0]],
		[[3, 0, 2], [2, 2, 0]],
		[[4, 0, 1], [2, 1, 2], [2, 2, 1]],
	],
]

## The table of the rules by default since D-038 (`level/waves_set` = 1):
## the one before D-036, the author's choice in his blind session.
const WAVES_LEGACY: Array[Array] = [
	[
		[[3, 0, 0], [4, 0, 0]],
		[[4, 0, 0], [4, 0, 0]],
		[[0, 1, 0], [3, 1, 0]],
		[[4, 0, 0], [3, 1, 0]],
		[[2, 0, 1], [3, 1, 1]],
		[[5, 0, 0], [4, 1, 1]],
	],
	[
		[[4, 0, 1], [4, 1, 0]],
		[[5, 0, 0], [3, 1, 1]],
		[[3, 1, 0], [4, 1, 1]],
		[[5, 0, 1], [3, 2, 0]],
		[[4, 0, 2], [3, 2, 0]],
		[[6, 0, 1], [3, 1, 2], [4, 2, 1]],
	],
]

## The elite table of the rules in switch-on order: [room, wave, role].
const ELITES: Array[Array] = [
	[[2, 2, CREEP], [5, 2, BRUTE], [3, 2, CREEP], [5, 2, SUPPORT], [2, 1, CREEP]],
	[[1, 2, BRUTE], [3, 2, SUPPORT], [5, 1, CREEP], [2, 2, CREEP], [5, 2, BRUTE]],
]


func _count(wave: Array, role: StringName) -> int:
	var count := 0
	for enemy: Dictionary in wave:
		if enemy["role"] == role:
			count += 1
	return count


## The creeps of the rules table: the shooter takes the place of one (§8, D-039).
func _creeps(wave: Array) -> int:
	return _count(wave, CREEP) + _count(wave, SHOOTER)


## Rules §8: one shooter in a wave of 3 creeps or more, from 1·4 on and on all of level 2.
static func _shooters_due(level: int, index: int, creeps: int) -> int:
	return 1 if creeps >= 3 and (level == 2 or index >= 4) else 0


## Elites of a room as "room.wave.role" strings.
func _elites_of(room: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var waves: Array = room["waves"]
	for wave_index in waves.size():
		for enemy: Dictionary in waves[wave_index]:
			if enemy["elite"]:
				out.append("%d.%d.%s" % [room["index"], wave_index + 1, enemy["role"]])
	return out


func _elites_of_level(level: int, fight: bool, elites: int) -> Array[String]:
	var out: Array[String] = []
	for index in range(1, LevelTable.room_count() + 1):
		out.append_array(_elites_of(LevelTable.room(level, index, fight, elites)))
	out.sort()
	return out


func _has_role(room: Dictionary, role: StringName) -> bool:
	for wave: Array in room["waves"]:
		if _count(wave, role) > 0:
			return true
	return false


func test_two_levels_of_six_rooms() -> bool:
	_legacy_set()
	check_eq(LevelTable.level_count(), 2, "a run is two levels")
	check_eq(LevelTable.room_count(), 6, "a level is six rooms")
	check_near(LevelTable.DEFAULTS[&"level/elites"], 3.0, "level/elites default")
	for level: int in [1, 2]:
		for index in range(1, 7):
			var room := LevelTable.room(level, index, true, 3)
			check_eq(room["level"], level, "%d·%d knows its level" % [level, index])
			check_eq(room["index"], index, "%d·%d knows its number" % [level, index])
			check_eq(room["kind"], &"fight", "%d·%d is a fight" % [level, index])
			check_eq(room["choice"], index == 4, "%d·%d: only the fourth room is a choice" % [level, index])
	return true


## The waves of every room against `table`, with the knob as it is now.
func _check_waves(table: Array[Array], what: String) -> void:
	for level: int in [1, 2]:
		for index in range(1, 7):
			var label := "%s %d·%d" % [what, level, index]
			var expected: Array = table[level - 1][index - 1]
			var waves: Array = LevelTable.room(level, index, true, 0)["waves"]
			check_eq(waves.size(), expected.size(), "%s: number of waves" % label)
			check(waves.size() >= 2 and waves.size() <= 3, "%s: a room is 2-3 waves" % label)
			for wave_index in mini(waves.size(), expected.size()):
				var wave: Array = waves[wave_index]
				var want: Array = expected[wave_index]
				var wave_label := "%s wave %d" % [label, wave_index + 1]
				check_eq(_creeps(wave), want[0], "%s: creeps (a shooter among them)" % wave_label)
				check_eq(_count(wave, SHOOTER), _shooters_due(level, index, want[0]), "%s: shooters" % wave_label)
				check_eq(_count(wave, BRUTE), want[1], "%s: brutes" % wave_label)
				check_eq(_count(wave, SUPPORT), want[2], "%s: supports" % wave_label)
				check_eq(wave.size(), want[0] + want[1] + want[2], "%s: nobody else" % wave_label)


## D-038: the table the author chose, the one before D-036 (set 1); the default
## since task 4 is set 3.
func test_waves_match_the_rules_table() -> bool:
	Tuning.remove_modifiers(SOURCE)
	check_near(LevelTable.DEFAULTS[SET_KEY], 3.0, "level/waves_set is 3 by default since task 4")
	check_eq(LevelTable.waves_set(), LevelTable.SET_TASK4, "and the knob says so")
	_legacy_set()
	check_eq(LevelTable.waves_set(), LevelTable.SET_LEGACY, "pinned at 1: the table of D-038")
	_check_waves(WAVES_LEGACY, "rules:")
	return true


## Rules, section 8: the table of D-035 holds 2-4 creeps in a mixed wave, the
## rest of the room is for the other types.
func test_mixed_waves_of_d035_hold_two_to_four_creeps() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, SET_KEY, Tuning.Op.SET, 0.0)
	for level: int in [1, 2]:
		for index in range(1, 7):
			var waves: Array = LevelTable.room(level, index, true, 0)["waves"]
			for wave_index in waves.size():
				var wave: Array = waves[wave_index]
				var creeps := _creeps(wave)
				# Mixed: creeps and somebody else (a brute alone in 1·3 is no mixed wave).
				if creeps == 0 or creeps == wave.size():
					continue
				check(creeps >= 2 and creeps <= 4, "%d·%d wave %d is mixed: %d creeps" % [level, index, wave_index + 1, creeps])
	Tuning.remove_modifiers(SOURCE)
	return true


## level/waves_set = 0: the table of D-035 (without the jumper and the
## kamikaze); the elites stand where they do in the default one.
func test_the_knob_at_zero_gives_the_waves_of_d035() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	var before := LevelTable.room(2, 6, true, 3)
	check(Tuning.has_key(SET_KEY), "building a room registers the knob: the F1 panel lists it")
	Tuning.add_modifier(SOURCE, SET_KEY, Tuning.Op.SET, 0.0)
	check_eq(LevelTable.waves_set(), LevelTable.SET_D035, "0: the waves of D-035")
	_check_waves(WAVES, "D-035:")
	for level: int in [1, 2]:
		for elites in range(1, 6):
			var expected: Array[String] = []
			for i in elites:
				expected.append("%d.%d.%s" % ELITES[level - 1][i])
			expected.sort()
			check_eq(_elites_of_level(level, true, elites), expected, "D-035: level %d with %d elites in their places" % [level, elites])
	check(LevelTable.room(2, 6, true, 3)["waves"] != before["waves"], "the 2·6 of D-035 is another room than the default one")
	Tuning.remove_modifiers(SOURCE)
	check_eq(LevelTable.waves_set(), LevelTable.SET_LEGACY, "the knob back at set 1 (pinned): the rules' waves again")
	check_eq(LevelTable.room(2, 6, true, 3)["waves"], before["waves"], "the same 2·6 as before")
	return true


func test_fourth_room_is_a_fight_or_a_rest() -> bool:
	_legacy_set()
	for level: int in [1, 2]:
		var rest := LevelTable.room(level, 4, false, 3)
		check_eq(rest["kind"], &"rest", "%d·4 behind the rest door is a rest" % level)
		check_eq(rest["waves"].size(), 0, "%d·4 rest has no enemies" % level)
		check(rest["choice"], "%d·4 rest is a choice room" % level)
		check_eq(rest["index"], 4, "%d·4 rest is still the fourth room" % level)
		var fight := LevelTable.room(level, 4, true, 3)
		check_eq(fight["kind"], &"fight", "%d·4 behind the fight door is a fight" % level)
		check_eq(fight["waves"].size(), 2, "%d·4 fight has two waves" % level)
		# The door choice exists only after the third room.
		for index: int in [1, 2, 3, 5, 6]:
			var room := LevelTable.room(level, index, false, 3)
			check_eq(room["kind"], &"fight", "%d·%d is a fight whatever the door flag" % [level, index])
			check_eq(room["waves"], LevelTable.room(level, index, true, 3)["waves"],
				"%d·%d: the same waves whatever the door flag" % [level, index])
	return true


func test_new_roles_arrive_alone_or_nearly() -> bool:
	_legacy_set()
	# The brute comes first in 1·3, alone in its wave.
	for index: int in [1, 2]:
		check(not _has_role(LevelTable.room(1, index, true, 3), BRUTE), "no brute in 1·%d" % index)
	var brute_wave: Array = LevelTable.room(1, 3, true, 3)["waves"][0]
	check_eq(_count(brute_wave, BRUTE), 1, "1·3 wave 1 brings one brute")
	check_eq(brute_wave.size(), 1, "and nobody else")
	# The support comes first in 1·5, with two creeps.
	Tuning.remove_modifiers(SOURCE)
	for index: int in [1, 2, 3, 4]:
		check(not _has_role(LevelTable.room(1, index, true, 3), SUPPORT), "no support in 1·%d" % index)
	var support_wave: Array = LevelTable.room(1, 5, true, 3)["waves"][0]
	check_eq(_count(support_wave, SUPPORT), 1, "1·5 wave 1 brings one support")
	check_eq(_count(support_wave, CREEP), 2, "with two creeps")
	check_eq(support_wave.size(), 3, "and nobody else")
	# The first room of the run is creeps only.
	var first: Array = LevelTable.room(1, 1, true, 3)["waves"][0]
	check_eq(_count(first, CREEP), first.size(), "1·1 wave 1 is creeps only")
	return true


func test_elite_count_equals_the_knob() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	for level: int in [1, 2]:
		for elites in range(1, 6):
			for fight: bool in [true, false]:
				check_eq(_elites_of_level(level, fight, elites).size(), elites,
					"level %d, level/elites = %d, fourth room fight = %s" % [level, elites, fight])
	return true


func test_elites_stand_where_the_rules_put_them() -> bool:
	_legacy_set()
	for level: int in [1, 2]:
		for elites in range(1, 6):
			var expected: Array[String] = []
			for i in elites:
				var place: Array = ELITES[level - 1][i]
				expected.append("%d.%d.%s" % place)
			expected.sort()
			check_eq(_elites_of_level(level, true, elites), expected,
				"level %d with %d elites: room.wave.role" % [level, elites])
	return true


func test_no_elites_in_choice_and_sixth_rooms() -> bool:
	_legacy_set()
	for level: int in [1, 2]:
		for elites in range(1, 6):
			for index: int in [4, 6]:
				for fight: bool in [true, false]:
					var room := LevelTable.room(level, index, fight, elites)
					check_eq(_elites_of(room).size(), 0, "no elite in %d·%d (elites = %d, fight = %s)"
						% [level, index, elites, fight])
	return true


func test_elite_knob_out_of_range() -> bool:
	_legacy_set()
	for level: int in [1, 2]:
		check_eq(_elites_of_level(level, true, 0).size(), 0, "level %d: no elites at 0" % level)
		check_eq(_elites_of_level(level, true, -3).size(), 0, "level %d: no elites below 0" % level)
		check_eq(_elites_of_level(level, true, 9).size(), 5, "level %d: five places at most" % level)
	return true


func test_elite_slots_in_switch_on_order() -> bool:
	_legacy_set()
	for level: int in [1, 2]:
		for count in range(0, 6):
			var slots := LevelTable.elite_slots(level, count)
			check_eq(slots.size(), count, "level %d: %d slots" % [level, count])
			for i in slots.size():
				var place: Array = ELITES[level - 1][i]
				var slot: Dictionary = slots[i]
				check_eq([slot["room"], slot["wave"], slot["role"]], place,
					"level %d, place %d" % [level, i + 1])
	return true


func test_every_enemy_is_a_known_role_with_an_elite_flag() -> bool:
	_legacy_set()
	var roles: Array[StringName] = [CREEP, BRUTE, SUPPORT, SHOOTER]
	for level: int in [1, 2]:
		for index in range(1, 7):
			for wave: Array in LevelTable.room(level, index, true, 5)["waves"]:
				check(wave.size() > 0, "%d·%d: no empty wave" % [level, index])
				for enemy: Dictionary in wave:
					check(roles.has(enemy["role"]), "%d·%d: role `%s`" % [level, index, enemy["role"]])
					check(enemy["elite"] is bool, "%d·%d: elite is a flag" % [level, index])
	return true


func test_rooms_use_existing_layouts() -> bool:
	_legacy_set()
	for level: int in [1, 2]:
		var used: Array[StringName] = []
		for index in range(1, 7):
			var room := LevelTable.room(level, index, true, 3)
			var template: StringName = room["template"]
			check(RoomTemplates.IDS.has(template), "%d·%d: layout `%s` exists" % [level, index, template])
			check(room["mirrored"] is bool, "%d·%d: mirrored is a flag" % [level, index])
			check(not used.has(template), "%d·%d: layout `%s` is not repeated on the level"
				% [level, index, template])
			used.append(template)
		var rest := LevelTable.room(level, 4, false, 3)
		check(RoomTemplates.IDS.has(rest["template"]), "%d·4 rest: layout `%s` exists" % [level, rest["template"]])
	return true


func test_room_is_a_fresh_copy() -> bool:
	_legacy_set()
	var first := LevelTable.room(1, 2, true, 1)
	var waves: Array = first["waves"]
	var wave: Array = waves[0]
	wave[0]["elite"] = true
	wave[0]["role"] = BRUTE
	waves.clear()
	var second := LevelTable.room(1, 2, true, 1)
	check_eq(second["waves"].size(), 2, "the table still has both waves of 1·2")
	check_eq(_count(second["waves"][0], CREEP), 4, "and four creeps in the first")
	check_eq(_elites_of(second).size(), 1, "and its one elite")
	return true


# --- task 2 step 4: the stream and three rooms a level -----------------------------

## Rules §8, "Волны задания 2": [creeps, shooters, brutes, healers] per wave.
const TASK2: Array[Array] = [
	[
		[[6, 0, 0, 0], [8, 0, 0, 0], [10, 0, 0, 0]],
		[[8, 0, 0, 0], [7, 2, 0, 0], [8, 0, 1, 0]],
		[[10, 0, 0, 0], [8, 2, 0, 0], [9, 0, 1, 1]],
	],
	[
		[[10, 0, 0, 0], [8, 2, 0, 1], [8, 0, 1, 0]],
		[[12, 0, 0, 0], [9, 3, 0, 0], [10, 0, 1, 1]],
		[[12, 0, 0, 0], [10, 3, 0, 0], [8, 0, 2, 1]],
	],
]


func _task2(rooms: float = 3.0) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, SET_KEY, Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, &"level/rooms", Tuning.Op.SET, rooms)


func test_the_task2_set_matches_its_table() -> bool:
	_legacy_set()
	_task2()
	# Neither the scale, nor the shooters per wave, nor the elites touch it.
	Tuning.add_modifier(SOURCE, &"wave/count_scale", Tuning.Op.SET, 3.0)
	Tuning.add_modifier(SOURCE, &"shooter/per_wave", Tuning.Op.SET, 2.0)
	for level: int in [1, 2]:
		for index in range(1, 4):
			var room := LevelTable.room(level, index, true, 5)
			var label := "%d·%d" % [level, index]
			check_eq(room["kind"], &"fight", "%s is a fight" % label)
			check(not room["choice"], "%s: no choice room with three rooms a level" % label)
			check_eq(room["scaled"], false, "%s: wave/count_scale does not touch it" % label)
			var waves: Array = room["waves"]
			check_eq(waves.size(), 3, "%s: three waves" % label)
			var total := 0
			for wave_index in mini(waves.size(), 3):
				var wave: Array = waves[wave_index]
				var want: Array = TASK2[level - 1][index - 1][wave_index]
				var wave_label := "%s wave %d" % [label, wave_index + 1]
				check_eq([_count(wave, CREEP), _count(wave, SHOOTER), _count(wave, BRUTE), _count(wave, SUPPORT)], want, "%s: creeps, shooters, brutes, healers" % wave_label)
				for enemy: Dictionary in wave:
					check(not enemy["elite"], "%s: no elites in this set" % wave_label)
				total += wave.size()
			check(total >= 24 and total <= 40, "%s: 25-40 enemies in the room (the first room a little fewer): %d" % [label, total])
	Tuning.remove_modifiers(SOURCE)
	return true


func test_the_task2_waves_come_on_their_own_rules() -> bool:
	_legacy_set()
	_task2()
	var room := LevelTable.room(1, 3, true, 0)
	var rules: Array = room["wave_rules"]
	check_eq(rules.size(), 3, "a rule for each wave")
	check_near(float(rules[0].get("next_share", -1.0)), 0.5, "the second comes at half of the first")
	check_eq(int(rules[1].get("next_alive_max", -1)), 3, "the third once no more than 3 of the second live")
	check_eq(rules[1].get("next_without"), SHOOTER, "and none of them a shooter")
	check(room.get("from_world", false), "the stream comes in from the world, through the ways in (B2)")
	var second_brute := LevelTable.room(2, 3, true, 0)["waves"][2] as Array
	var delays: Array[float] = []
	for enemy: Dictionary in second_brute:
		if enemy["role"] == BRUTE:
			delays.append(enemy["delay"])
	check_eq(delays, [0.0, 5.0] as Array[float], "2·3: the second brute 5 s after the first")
	var apart := 0
	for enemy: Dictionary in LevelTable.room(2, 1, true, 0)["waves"][1]:
		if enemy["role"] == SHOOTER and enemy["apart"]:
			apart += 1
	check_eq(apart, 2, "2·1 wave 2: the two shooters come from far apart")
	for enemy: Dictionary in LevelTable.room(1, 2, true, 0)["waves"][1]:
		check(not enemy["apart"], "1·2: its shooters come as the others do")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_six_rooms_of_the_task2_set_repeat_its_last_three() -> bool:
	_legacy_set()
	_task2(6.0)
	check(LevelTable.is_choice_room(4), "six rooms: the fourth is behind two doors")
	for level: int in [1, 2]:
		for index in range(4, 7):
			check_eq(LevelTable.room(level, index, true, 0)["waves"], LevelTable.room(2, index - 3, true, 0)["waves"],
				"%d·%d repeats 2·%d" % [level, index, index - 3])
	Tuning.remove_modifiers(SOURCE)
	return true


func test_level_rooms_three_has_no_choice_room() -> bool:
	_legacy_set()
	Tuning.remove_modifiers(SOURCE)
	check_near(LevelTable.DEFAULTS[&"level/rooms"], 6.0, "level/rooms is 6 by default")
	Tuning.add_modifier(SOURCE, &"level/rooms", Tuning.Op.SET, 3.0)
	check_eq(LevelTable.room_count(), 3, "three rooms a level")
	check(not LevelTable.is_choice_room(LevelTable.CHOICE_ROOM), "the fourth room, where the choice was, is no choice: there is none")
	for index in range(1, 4):
		check(not LevelTable.is_choice_room(index), "room %d: no choice room" % index)
		check_eq(LevelTable.room(1, index, true, 3)["kind"], &"fight", "room %d is a fight, as in the default set" % index)
	Tuning.remove_modifiers(SOURCE)
	return true


## The wave set is 3 by default since task 4; the tests here were written for
## set 1 (the default of D-038) and pin it for themselves. A test that sets
## another set adds its own SET later: the last SET wins.
const LEGACY_SET := &"legacy_waves_set"


func _legacy_set() -> void:
	Tuning.add_modifier(LEGACY_SET, &"level/waves_set", Tuning.Op.SET, 1.0)


func cleanup() -> void:
	Tuning.remove_modifiers(LEGACY_SET)
	super.cleanup()
