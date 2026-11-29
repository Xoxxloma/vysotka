## One assembled floor: a map of 2 x 2 m tiles and what stands in its places.
## Pure data. The symbols of the map: docs/features/levels/design.md and LevelBuilder.
class_name LevelDef
extends RefCounted

var id: StringName
## Floor number shown to the player.
var number: int = 50
var title: String = ""
## The map, north row first. Every row has the same length.
var rows: PackedStringArray = PackedStringArray()
## Label symbol of the map -> the place. Insertion order is the order of the halls.
var places: Dictionary[String, LevelPlace] = {}
## Seconds the lift takes to arrive. Negative: the value of exit/lift_wait.
var lift_wait: float = -1.0
## True: the lift is called only at its doors. False: by walking into its hall.
var lift_call_at_doors: bool = false
## Enemies that ride in the lift whatever the player does (the finale).
var lift_cargo: Array[StringName] = []
## Who the house sends when a call of the snitch goes through. Empty: whoever
## the planner picks for the budget of the hunt.
var call_crew: Array[StringName] = []
## What the house says when the floor begins. Empty: nothing.
var intro: String = ""
## The same for a player who fell through the floor above. Empty: `intro`.
var intro_hot: String = ""
## Tuning changes that hold on this floor only: rows of [key, Tuning.Op, value].
var modifiers: Array[Array] = []


## Builder for levels made in code. Returns the level, so calls chain.
func place(
	label: String, place_title: String, kind: StringName, group: Array[StringName] = [],
	carrier: int = -1, note: String = ""
) -> LevelDef:
	var entry := LevelPlace.new()
	entry.title = place_title
	entry.kind = kind
	entry.group = group
	entry.carrier = carrier
	entry.note = note
	places[label] = entry
	return self


func enemy_count() -> int:
	var total := lift_cargo.size()
	for label in places:
		total += places[label].group.size()
	return total
