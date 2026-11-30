## The two levels of a run as data: rooms, their layouts, waves and elite places.
## Levels and rooms are numbered from 1, as in the rules ("1·3" is level 1, room 3)
## and in the `run/start_level` key; waves are numbered from 1 in ELITE_SLOTS.
## Rules: docs/features/drum-brawl/design.md, section 8.
##
## Two wave tables, chosen by `level/waves_legacy`: 1 (the default since D-038,
## the author's choice in his blind session) is the table before D-036, up to 6
## creeps in a mixed wave (LEVEL_ROOMS_LEGACY); 0 is that of D-035 with the
## places of the jumper and the kamikaze left empty, 2-4 creeps in a mixed wave
## (LEVEL_ROOMS), kept for when they come. The elite places are the same in both.
class_name LevelTable
extends RefCounted

const FIGHT := &"fight"
const REST := &"rest"

const CREEP := &"creep"
const BRUTE := &"brute"
const SUPPORT := &"support"
const SHOOTER := &"shooter"
## Roles `wave/count_scale` does not multiply (rules §8: the shooters of a wave are
## `shooter/per_wave`, whatever the scale).
const UNSCALED_ROLES: Array[StringName] = [SHOOTER]
## A wave with this many creeps or more gives `shooter/per_wave` of them to the shooter.
const SHOOTER_MIN_CREEPS := 3

const LEVELS := 2
const ROOMS := 6
## The room behind the two doors: a fight or a rest, as the player chose.
const CHOICE_ROOM := 4

const LEGACY_KEY := &"level/waves_legacy"
const DEFAULTS: Dictionary[StringName, float] = {
	&"level/elites": 3.0,
	## 1: the waves before D-036 (LEVEL_ROOMS_LEGACY), the rules' default since D-038;
	## 0: those of D-035 without the jumper and the kamikaze (LEVEL_ROOMS).
	&"level/waves_legacy": 1.0,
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

## The waves before D-036, kept for the "before / after" session (`level/waves_legacy`).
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


## Rooms the player walks through on one level.
static func room_count() -> int:
	return ROOMS


static func is_choice_room(index: int) -> bool:
	return index == CHOICE_ROOM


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


## True when `level/waves_legacy` asks for the waves before D-036. Reading it
## registers the key (the F1 panel lists it from the first room on).
static func waves_legacy() -> bool:
	return Tuning.f(LEGACY_KEY, DEFAULTS[LEGACY_KEY]) >= 0.5


## Room `index` (1..6) of `level` (1..2). `fight` matters only for the choice
## room: false makes it the rest room. `elites` is the value of `level/elites`;
## the waves are those of `level/waves_legacy`.
## Returns {level, index, kind, choice, template, mirrored, waves}:
##  - kind: FIGHT or REST;
##  - choice: the room is entered through one of two doors;
##  - template, mirrored: arguments of RoomTemplates.make();
##  - waves: Array of waves, a wave is an Array of {role, elite}; empty for a rest.
## An empty Dictionary (and an error) when there is no such room.
static func room(level: int, index: int, fight: bool, elites: int) -> Dictionary:
	if level < 1 or level > LEVELS or index < 1 or index > ROOMS:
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
	var table: Array[Array] = LEVEL_ROOMS_LEGACY if waves_legacy() else LEVEL_ROOMS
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
