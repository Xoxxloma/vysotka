## The two levels of a run as data: rooms, their layouts, waves and elite places.
## Levels and rooms are numbered from 1, as in the rules ("1·3" is level 1, room 3)
## and in the `run/start_level` key; waves are numbered from 1 in ELITE_SLOTS.
## Rules: docs/features/drum-brawl/design.md, section 8.
##
## Three wave sets, chosen by `level/waves_set`: 1 (the default since D-038,
## the author's choice in his blind session) is the table before D-036, up to 6
## creeps in a mixed wave (LEVEL_ROOMS_LEGACY); 0 is that of D-035 with the
## places of the jumper and the kamikaze left empty, 2-4 creeps in a mixed wave
## (LEVEL_ROOMS), kept for when they come; 2 is the stream of task 2 (rules §8,
## "Волны задания 2"): three rising waves a room, set by the table as it is
## (no `wave/count_scale`, no `shooter/per_wave`, no elites), the next wave
## coming on its own rule (TASK2_WAVE_RULES), a second brute 5 s after the
## first, the two shooters of a test wave from far apart. The elite places of
## sets 0 and 1 are the same.
##
## A level has `level/rooms` rooms (6; 3 for the playtest of stage A): the first
## ones of the table. The room behind two doors is the fourth of six; with fewer
## rooms there is none, every room is a fight. Set 2 is written for 3 rooms: with
## more, rooms 4-6 repeat 2·1-2·3.
class_name LevelTable
extends RefCounted

const FIGHT := &"fight"
const REST := &"rest"

const CREEP := &"creep"
const BRUTE := &"brute"
const SUPPORT := &"support"
const SHOOTER := &"shooter"
## Rules §7 (task 10: grey capsules till their models): the tier's late specials (§8в.15).
const JUMPER := &"jumper"
const KAMIKAZE := &"kamikaze"
## Roles `wave/count_scale` does not multiply (rules §8: the shooters of a wave are
## `shooter/per_wave`, whatever the scale).
const UNSCALED_ROLES: Array[StringName] = [SHOOTER]
## A wave with this many creeps or more gives `shooter/per_wave` of them to the shooter.
const SHOOTER_MIN_CREEPS := 3

const LEVELS := 2
## The most rooms a level has (the tables are written for six).
const ROOMS := 6
## The room behind the two doors: a fight or a rest, as the player chose. Only
## on a level of all ROOMS rooms.
const CHOICE_ROOM := 4

const SET_KEY := &"level/waves_set"
const ROOMS_KEY := &"level/rooms"
const SET_D035 := 0
const SET_LEGACY := 1
const SET_TASK2 := 2
const SET_TASK4 := 3
const DEFAULTS: Dictionary[StringName, float] = {
	&"level/elites": 3.0,
	## 3: the stream of task 4 (TASK4_ROOMS: the brute from the second wave on,
	## 1-2 a room), the default since task 4;
	## 2: the stream of task 2 (TASK2_ROOMS);
	## 1: the waves before D-036 (LEVEL_ROOMS_LEGACY), the default of D-038 to task 4;
	## 0: those of D-035 without the jumper and the kamikaze (LEVEL_ROOMS).
	&"level/waves_set": 3.0,
	## Rooms a level has: 6; 3 for the playtest of stage A (no choice room then).
	&"level/rooms": 6.0,
	## D-039, rules §8: in every wave with SHOOTER_MIN_CREEPS creeps or more, from
	## room `shooter/from_room` of level 1 on and on all of level 2, this many
	## creeps (the last that are not elites) are shooters (2 for the test wave of
	## two shooters from two sides); 0 switches them off.
	&"shooter/per_wave": 1.0,
	&"shooter/from_room": 4.0,
}

## The layout of the rest room, on both levels.
const REST_TEMPLATE := &"hall"

## LEVEL_ROOMS[level - 1][room - 1]: the RoomTemplates id, whether it is mirrored,
## and the waves as lists of [role, count] in the order of the rules table.
## The jumper and the kamikaze are not in the code yet: their places are empty.
const LEVEL_ROOMS: Array[Array] = [
	[
		{"template": &"open", "mirrored": false, "waves": [
			[[CREEP, 3]],
			[[CREEP, 4]],
		]},
		{"template": &"pillars", "mirrored": false, "waves": [
			[[CREEP, 4]],
			[[CREEP, 4]],
		]},
		{"template": &"block", "mirrored": false, "waves": [
			[[BRUTE, 1]],
			[[BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"lanes", "mirrored": false, "waves": [
			[[CREEP, 4]],
			[[BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"courtyard", "mirrored": false, "waves": [
			[[SUPPORT, 1], [CREEP, 2]],
			[[SUPPORT, 1], [BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"bunkers", "mirrored": false, "waves": [
			[[CREEP, 2]],
			[[SUPPORT, 1], [BRUTE, 1], [CREEP, 3]],
		]},
	],
	[
		{"template": &"lanes", "mirrored": true, "waves": [
			[[SUPPORT, 1], [CREEP, 4]],
			[[BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"bunkers", "mirrored": true, "waves": [
			[[CREEP, 3]],
			[[SUPPORT, 1], [BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"open", "mirrored": true, "waves": [
			[[BRUTE, 1], [CREEP, 2]],
			[[BRUTE, 1], [SUPPORT, 1], [CREEP, 3]],
		]},
		{"template": &"courtyard", "mirrored": true, "waves": [
			[[SUPPORT, 1], [CREEP, 4]],
			[[BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"pillars", "mirrored": true, "waves": [
			[[SUPPORT, 2], [CREEP, 3]],
			[[BRUTE, 2], [CREEP, 2]],
		]},
		{"template": &"block", "mirrored": true, "waves": [
			[[SUPPORT, 1], [CREEP, 4]],
			[[BRUTE, 1], [SUPPORT, 2], [CREEP, 2]],
			[[BRUTE, 2], [SUPPORT, 1], [CREEP, 2]],
		]},
	],
]

## The waves before D-036, kept for the "before / after" session (`level/waves_set` = 1).
## The same rooms, layouts and elite places; more creeps in the mixed waves.
const LEVEL_ROOMS_LEGACY: Array[Array] = [
	[
		{"template": &"open", "mirrored": false, "waves": [
			[[CREEP, 3]],
			[[CREEP, 4]],
		]},
		{"template": &"pillars", "mirrored": false, "waves": [
			[[CREEP, 4]],
			[[CREEP, 4]],
		]},
		{"template": &"block", "mirrored": false, "waves": [
			[[BRUTE, 1]],
			[[BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"lanes", "mirrored": false, "waves": [
			[[CREEP, 4]],
			[[BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"courtyard", "mirrored": false, "waves": [
			[[SUPPORT, 1], [CREEP, 2]],
			[[SUPPORT, 1], [BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"bunkers", "mirrored": false, "waves": [
			[[CREEP, 5]],
			[[SUPPORT, 1], [BRUTE, 1], [CREEP, 4]],
		]},
	],
	[
		{"template": &"lanes", "mirrored": true, "waves": [
			[[SUPPORT, 1], [CREEP, 4]],
			[[BRUTE, 1], [CREEP, 4]],
		]},
		{"template": &"bunkers", "mirrored": true, "waves": [
			[[CREEP, 5]],
			[[SUPPORT, 1], [BRUTE, 1], [CREEP, 3]],
		]},
		{"template": &"open", "mirrored": true, "waves": [
			[[BRUTE, 1], [CREEP, 3]],
			[[BRUTE, 1], [SUPPORT, 1], [CREEP, 4]],
		]},
		{"template": &"courtyard", "mirrored": true, "waves": [
			[[SUPPORT, 1], [CREEP, 5]],
			[[BRUTE, 2], [CREEP, 3]],
		]},
		{"template": &"pillars", "mirrored": true, "waves": [
			[[SUPPORT, 2], [CREEP, 4]],
			[[BRUTE, 2], [CREEP, 3]],
		]},
		{"template": &"block", "mirrored": true, "waves": [
			[[SUPPORT, 1], [CREEP, 6]],
			[[BRUTE, 1], [SUPPORT, 2], [CREEP, 3]],
			[[BRUTE, 2], [SUPPORT, 1], [CREEP, 4]],
		]},
	],
]

## The stream of task 2 (rules §8, "Волны задания 2"), written for three rooms a
## level: TASK2_ROOMS[level - 1][room - 1] is a list of three waves of [role,
## count]; its layout is TASK2_TEMPLATES at the same place. SHOOTERS_APART
## marks the waves whose two shooters come from far apart.
const TASK2_ROOMS: Array[Array] = [
	[
		[[[CREEP, 6]], [[CREEP, 8]], [[CREEP, 10]]],
		[[[CREEP, 8]], [[CREEP, 7], [SHOOTER, 2]], [[CREEP, 8], [BRUTE, 1]]],
		[[[CREEP, 10]], [[CREEP, 8], [SHOOTER, 2]], [[CREEP, 9], [BRUTE, 1], [SUPPORT, 1]]],
	],
	[
		[[[CREEP, 10]], [[CREEP, 8], [SHOOTER, 2], [SUPPORT, 1]], [[CREEP, 8], [BRUTE, 1]]],
		[[[CREEP, 12]], [[CREEP, 9], [SHOOTER, 3]], [[CREEP, 10], [BRUTE, 1], [SUPPORT, 1]]],
		[[[CREEP, 12]], [[CREEP, 10], [SHOOTER, 3]], [[CREEP, 8], [BRUTE, 2], [SUPPORT, 1]]],
	],
]
## The layouts of the stream (task 3, rules §8 «Комнаты»): the rooms for 10-15
## enemies at once, TASK2_TEMPLATES[level - 1][room - 1] as TASK2_ROOMS.
const TASK2_TEMPLATES: Array[Array] = [
	[
		{"template": &"pillar_hall", "mirrored": false},
		{"template": &"corridor", "mirrored": false},
		{"template": &"gallery", "mirrored": false},
	],
	[
		{"template": &"kitchen", "mirrored": false},
		{"template": &"gallery", "mirrored": true},
		{"template": &"corridor", "mirrored": true},
	],
]
## The stream of task 4 (tasks/04_spaces.md, «Громила»; the lead's table of the
## autonomous run 1): as TASK2_ROOMS, the brute from the second wave on, one or
## two a room, the healer on level 2.
const TASK4_ROOMS: Array[Array] = [
	[
		[[[CREEP, 6]], [[CREEP, 8]], [[CREEP, 10]]],
		[[[CREEP, 8]], [[CREEP, 6], [BRUTE, 1]], [[CREEP, 7], [SHOOTER, 2]]],
		[[[CREEP, 10]], [[CREEP, 7], [SHOOTER, 2], [BRUTE, 1]], [[CREEP, 8], [BRUTE, 1]]],
	],
	[
		[[[CREEP, 10]], [[CREEP, 7], [BRUTE, 1], [SUPPORT, 1]], [[CREEP, 8], [SHOOTER, 2]]],
		[[[CREEP, 12]], [[CREEP, 8], [SHOOTER, 2], [BRUTE, 1]], [[CREEP, 9], [BRUTE, 1], [SUPPORT, 1]]],
		[[[CREEP, 12]], [[CREEP, 8], [BRUTE, 1], [SUPPORT, 1]], [[CREEP, 8], [SHOOTER, 2], [BRUTE, 1]]],
	],
]
## Its rooms (autonomous run 1, item 5): a tier of six, each with its landmark
## and its story, in the order of the tier's story. The hero climbs in through
## a window of the red corner (its fallen chandelier), breaks through into the
## communal kitchen next door (its barricade and its breach), goes out onto the
## gallery over the city, to the stairwell's T crossing, along the L past the
## fallen slab, to the corridor with its kitchen. Level 2 goes the other way
## round, mirrored. With `level/rooms` 3, the first three of each level: the
## places. A level starts in an open room (the acceptance's charge across the
## room needs one).
const TASK4_TEMPLATES: Array[Array] = [
	[
		{"template": &"pillar_hall_v2", "mirrored": false},
		{"template": &"kitchen_v2", "mirrored": false},
		{"template": &"gallery_v2", "mirrored": false},
		{"template": &"corridor_t", "mirrored": false},
		{"template": &"corridor_l", "mirrored": false},
		{"template": &"corridor_kitchen", "mirrored": false},
	],
	[
		{"template": &"gallery_v2", "mirrored": true},
		{"template": &"kitchen_v2", "mirrored": true},
		{"template": &"pillar_hall_v2", "mirrored": true},
		{"template": &"corridor_kitchen", "mirrored": true},
		{"template": &"corridor_l", "mirrored": true},
		{"template": &"corridor_t", "mirrored": true},
	],
]
## [level, room, wave] (from 1) of the waves whose shooters come from opposite sides.
const SHOOTERS_APART: Array[Vector3i] = [Vector3i(2, 1, 2)]
## When each wave of a task 2 room lets the next one in: the first at half of it
## alive (`wave/next_at_alive_share` of this set); the second when no more than
## 3 of it are alive and none of them a shooter (the shooters outlive the rest,
## and the third wave would bring all four roles at once).
const TASK2_WAVE_RULES: Array[Dictionary] = [
	{"next_share": 0.5},
	{"next_alive_max": 3, "next_without": SHOOTER},
	{},
]
## A second brute of a wave comes this long after the first (task 2).
const SECOND_BRUTE_DELAY := 5.0

## ELITE_SLOTS[level - 1]: the places of elites in the order they are switched on
## by `level/elites`. One enemy of `role` in that wave becomes the elite.
const ELITE_SLOTS: Array[Array] = [
	[
		{"room": 2, "wave": 2, "role": CREEP},
		{"room": 5, "wave": 2, "role": BRUTE},
		{"room": 3, "wave": 2, "role": CREEP},
		{"room": 5, "wave": 2, "role": SUPPORT},
		{"room": 2, "wave": 1, "role": CREEP},
	],
	[
		{"room": 1, "wave": 2, "role": BRUTE},
		{"room": 3, "wave": 2, "role": SUPPORT},
		{"room": 5, "wave": 1, "role": CREEP},
		{"room": 2, "wave": 2, "role": CREEP},
		{"room": 5, "wave": 2, "role": BRUTE},
	],
]


static func level_count() -> int:
	return LEVELS


## Rooms the player walks through on one level: `level/rooms`, 1..ROOMS.
static func room_count() -> int:
	return clampi(roundi(Tuning.f(ROOMS_KEY, DEFAULTS[ROOMS_KEY])), 1, ROOMS)


## The room behind two doors: the fourth, on a level of all six rooms only.
static func is_choice_room(index: int) -> bool:
	return index == CHOICE_ROOM and room_count() == ROOMS


## The wave set of `level/waves_set` (SET_*). Reading it registers the key (the
## F1 panel lists it from the first room on).
static func waves_set() -> int:
	return clampi(roundi(Tuning.f(SET_KEY, DEFAULTS[SET_KEY])), SET_D035, SET_TASK4)


## The elite places switched on at `count` elites per level, in table order:
## each is {room, wave, role} with room and wave numbered from 1.
static func elite_slots(level: int, count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if level < 1 or level > LEVELS:
		push_error("no level %d in the level table" % level)
		return out
	var slots: Array = ELITE_SLOTS[level - 1]
	for i in clampi(count, 0, slots.size()):
		var slot: Dictionary = slots[i]
		out.append(slot.duplicate())
	return out


## Room `index` (1..room_count()) of `level` (1..2). `fight` matters only for
## the choice room: false makes it the rest room. `elites` is the value of
## `level/elites`; the waves are those of `level/waves_set`.
## Returns {level, index, kind, choice, template, mirrored, waves, wave_rules, scaled}:
##  - kind: FIGHT or REST;
##  - choice: the room is entered through one of two doors;
##  - template, mirrored: arguments of RoomTemplates.make();
##  - waves: Array of waves, a wave is an Array of {role, elite} (set 2 adds
##    `delay`, seconds after the wave began, and `apart`); empty for a rest;
##  - wave_rules: for each wave, when the next one comes ({} : the knobs decide);
##  - scaled: whether `wave/count_scale` multiplies the creeps (not in set 2).
## An empty Dictionary (and an error) when there is no such room.
static func room(level: int, index: int, fight: bool, elites: int) -> Dictionary:
	if level < 1 or level > LEVELS or index < 1 or index > room_count():
		push_error("no room %d on level %d in the level table" % [index, level])
		return {}
	var choice := is_choice_room(index)
	var info := {"level": level, "index": index, "choice": choice}
	if choice and not fight:
		info["kind"] = REST
		info["template"] = REST_TEMPLATE
		info["mirrored"] = level % 2 == 0
		info["waves"] = []
		return info
	var wave_set := waves_set()
	if wave_set == SET_TASK2 or wave_set == SET_TASK4:
		return _task2_room(level, index, info, wave_set)
	var table: Array[Array] = LEVEL_ROOMS_LEGACY if wave_set == SET_LEGACY else LEVEL_ROOMS
	var row: Dictionary = table[level - 1][index - 1]
	var waves: Array = []
	for groups: Array in row["waves"]:
		var wave: Array[Dictionary] = []
		for group: Array in groups:
			for i: int in group[1]:
				wave.append({"role": group[0], "elite": false})
		waves.append(wave)
	for slot in elite_slots(level, elites):
		if slot["room"] == index:
			_make_elite(waves[slot["wave"] - 1], slot["role"])
	_add_shooters(waves, level, index)
	info["kind"] = FIGHT
	info["template"] = row["template"]
	info["mirrored"] = row["mirrored"]
	info["waves"] = waves
	var rules: Array[Dictionary] = []
	for wave in waves:
		rules.append({})
	info["wave_rules"] = rules
	info["scaled"] = true
	return info


## A room of the stream of task 2 (or of task 4, `wave_set` SET_TASK4): rooms
## past the third repeat 2·1-2·3.
static func _task2_room(level: int, index: int, info: Dictionary, wave_set: int = SET_TASK2) -> Dictionary:
	var rooms: Array[Array] = TASK4_ROOMS if wave_set == SET_TASK4 else TASK2_ROOMS
	var templates: Array[Array] = TASK4_TEMPLATES if wave_set == SET_TASK4 else TASK2_TEMPLATES
	var row_level := level
	var row_index := index
	if index > rooms[0].size():
		row_level = 2
		row_index = (index - 1) % rooms[1].size() + 1
	# A level of six rooms has six layouts of its own when its set has them.
	var row: Array = templates[level - 1]
	var layout: Dictionary = row[index - 1] if index <= row.size() else templates[row_level - 1][row_index - 1]
	var waves: Array = []
	var wave_number := 0
	for groups: Array in rooms[row_level - 1][row_index - 1]:
		wave_number += 1
		# The two shooters from opposite sides: a wave of task 2 only.
		var apart := wave_set == SET_TASK2 and SHOOTERS_APART.has(Vector3i(row_level, row_index, wave_number))
		var wave: Array[Dictionary] = []
		var brutes := 0
		for group: Array in groups:
			for i: int in group[1]:
				var enemy := {"role": group[0], "elite": false, "delay": 0.0, "apart": false}
				if group[0] == BRUTE:
					brutes += 1
					if brutes >= 2:
						enemy["delay"] = SECOND_BRUTE_DELAY * (brutes - 1)
				if group[0] == SHOOTER and apart:
					enemy["apart"] = true
				wave.append(enemy)
		waves.append(wave)
	var rules: Array[Dictionary] = []
	for i in waves.size():
		rules.append(TASK2_WAVE_RULES[i].duplicate() if i < TASK2_WAVE_RULES.size() else {})
	info["kind"] = FIGHT
	info["template"] = layout["template"]
	info["mirrored"] = layout["mirrored"]
	info["waves"] = waves
	info["wave_rules"] = rules
	info["scaled"] = false
	info["from_world"] = true
	return info


## Rules §8 (D-039): `shooter/per_wave` creeps of every wave with
## SHOOTER_MIN_CREEPS creeps or more become shooters, the last ones that are not
## elites, from room `shooter/from_room` of level 1 on and on all of level 2.
static func _add_shooters(waves: Array, level: int, index: int) -> void:
	var per_wave := roundi(Tuning.f(&"shooter/per_wave", DEFAULTS[&"shooter/per_wave"]))
	var from_room := roundi(Tuning.f(&"shooter/from_room", DEFAULTS[&"shooter/from_room"]))
	if per_wave <= 0 or (level == 1 and index < from_room):
		return
	for wave: Array[Dictionary] in waves:
		var creeps := 0
		for enemy in wave:
			if enemy["role"] == CREEP:
				creeps += 1
		if creeps < SHOOTER_MIN_CREEPS:
			continue
		var left := per_wave
		for i in range(wave.size() - 1, -1, -1):
			if left <= 0:
				break
			if wave[i]["role"] == CREEP and not wave[i]["elite"]:
				wave[i]["role"] = SHOOTER
				left -= 1


## Marks the first enemy of `role` in `wave` that is not an elite yet.
static func _make_elite(wave: Array[Dictionary], role: StringName) -> void:
	for enemy in wave:
		if enemy["role"] == role and not enemy["elite"]:
			enemy["elite"] = true
			return
	push_error("elite slot names role `%s` the wave does not have" % role)
