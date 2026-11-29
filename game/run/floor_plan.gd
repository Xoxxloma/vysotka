## Everything decided in advance about one floor of a run. Pure data.
class_name FloorPlan
extends RefCounted

## Offsets added to `seed` for independent random streams on the floor.
const STREAM_SPAWNS := 1
const STREAM_IMPLANTS := 2
const STREAM_HUNT := 3
const STREAM_REINFORCEMENTS := 4

## Floor number shown to the player: 50 at the top, 41 is the last one of the prototype.
var number: int = 50
## Sub-seed of this floor, derived from the run seed.
var seed: int = 0
var template_id: StringName = &"open"
var mirrored: bool = false
var is_boss: bool = false
## Enemy budget spent on this floor (raider 1, shooter 2, heavy 4).
var budget: int = 0
## One entry per wave; a wave is a list of archetype ids (&"raider", &"shooter", &"heavy", &"miniboss").
## Empty on a big floor: its enemies stand in the halls (see `groups`).
var waves: Array[Array] = []

## A big floor (FloorComposer): one room template per hall, in cell order. Empty: one arena.
var hall_templates: Array[StringName] = []
var hall_mirrored: Array[bool] = []
## The enemies of each hall, as lists of archetype ids; same order as `hall_templates`.
var groups: Array[Array] = []
## Shift of each doorway from the middle of its hall edge (FloorComposer.DOOR_*).
var doors: PackedFloat32Array = PackedFloat32Array()
## The doorway that is walled up on this floor, or -1.
var closed_door: int = -1
## The hall the player starts in; its group fights from the first second.
## -1 on a level: the player starts in a place where nobody stands.
var start_hall: int = 0

## An assembled floor (LevelDb): the halls are the places of the level, `groups`
## holds who stands in each. Empty: the floor is planned from the seed.
var level_id: StringName = &""
var title: String = ""
## Halls with a carrier of an implant...
var carriers: Array[int] = []
## ...and which enemy of the hall's group he is, one entry per entry of `carriers`.
var carrier_slots: Array[int] = []
## Who the part is taken from, one line per entry of `carriers`.
var carrier_notes: PackedStringArray = PackedStringArray()
## Seconds the lift takes to arrive. Negative: the value of exit/lift_wait.
var lift_wait: float = -1.0
## True: the lift is called only at its doors. False: by walking into its hall.
var lift_call_at_doors: bool = false
## Enemies that ride in the lift whatever the player does.
var lift_cargo: Array[StringName] = []
## Who the house sends when a call goes through. Empty: picked from the budget of the hunt.
var call_crew: Array[StringName] = []
## What the house says when the floor begins...
var intro: String = ""
## ...and when the player came down through the hole. Empty: `intro`.
var intro_hot: String = ""
## Tuning changes that hold on this floor only: rows of [key, Tuning.Op, value].
var modifiers: Array[Array] = []


func is_big() -> bool:
	return not hall_templates.is_empty()


## A floor the player leaves through an exit and does not have to clear.
func is_level() -> bool:
	return level_id != &""


## The hall a snitch stands in, or -1 when the floor has none. That hall has no
## loudspeaker: he has to run to another hall to call.
func snitch_hall() -> int:
	for hall in groups.size():
		if groups[hall].has(RunPlanner.SNITCH):
			return hall
	return -1


func make_layout() -> RoomLayout:
	if is_level():
		return LevelBuilder.build(LevelDb.find(level_id))
	if is_big():
		return FloorComposer.compose(
			hall_templates, hall_mirrored, doors, closed_door, start_hall, snitch_hall()
		)
	return RoomTemplates.make(template_id, mirrored)


## A generator for one of the STREAM_* streams; the same floor always gives the same sequence.
func rng(stream: int) -> RandomNumberGenerator:
	var generator := RandomNumberGenerator.new()
	generator.seed = seed + stream
	return generator


func enemy_count() -> int:
	var total := 0
	for wave in waves:
		total += wave.size()
	for group in groups:
		total += group.size()
	return total + lift_cargo.size()


## One line that identifies the floor, for determinism checks and the death screen.
func describe() -> String:
	if is_big():
		var hall_texts := PackedStringArray()
		for index in hall_templates.size():
			hall_texts.append("%s%s%s: %s" % [
				hall_templates[index], "*" if hall_mirrored[index] else "",
				" (start)" if index == start_hall else "", _join(groups[index]),
			])
		var door_texts := PackedStringArray()
		for door in doors.size():
			door_texts.append("x" if door == closed_door else "%+d" % roundi(doors[door]))
		return "%d %s doors %s [%s]" % [number, template_id, ",".join(door_texts), " | ".join(hall_texts)]
	var wave_texts := PackedStringArray()
	for wave in waves:
		wave_texts.append(_join(wave))
	return "%d %s%s [%s]" % [number, template_id, " (mirrored)" if mirrored else "", " | ".join(wave_texts)]


static func _join(ids: Array) -> String:
	return "+".join(PackedStringArray(ids.map(func(id: StringName) -> String: return String(id))))
