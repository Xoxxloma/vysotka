## The two levels of a run as data: rooms, their layouts, waves and elite places.
## Levels and rooms are numbered from 1, as in the rules ("1·3" is level 1, room 3)
## and in the `run/start_level` key; waves are numbered from 1 in ELITE_SLOTS.
## Rules: docs/features/drum-brawl/design.md, section 8.
class_name LevelTable
extends RefCounted

const FIGHT := &"fight"
const REST := &"rest"

const CREEP := &"creep"
const BRUTE := &"brute"
const SUPPORT := &"support"

const LEVELS := 2
const ROOMS := 6
## The room behind the two doors: a fight or a rest, as the player chose.
const CHOICE_ROOM := 4

const DEFAULTS: Dictionary[StringName, float] = {
	&"level/elites": 3.0,
}

## The layout of the rest room, on both levels.
const REST_TEMPLATE := &"hall"

## LEVEL_ROOMS[level - 1][room - 1]: the RoomTemplates id, whether it is mirrored,
## and the waves as lists of [role, count] in the order of the rules table.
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


## Room `index` (1..6) of `level` (1..2). `fight` matters only for the choice
## room: false makes it the rest room. `elites` is the value of `level/elites`.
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
	var row: Dictionary = LEVEL_ROOMS[level - 1][index - 1]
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
	info["kind"] = FIGHT
	info["template"] = row["template"]
	info["mirrored"] = row["mirrored"]
	info["waves"] = waves
	return info


## Marks the first enemy of `role` in `wave` that is not an elite yet.
static func _make_elite(wave: Array[Dictionary], role: StringName) -> void:
	for enemy in wave:
		if enemy["role"] == role and not enemy["elite"]:
			enemy["elite"] = true
			return
	push_error("elite slot names role `%s` the wave does not have" % role)
