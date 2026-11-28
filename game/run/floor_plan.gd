## Everything decided in advance about one floor of a run. Pure data.
class_name FloorPlan
extends RefCounted

## Offsets added to `seed` for independent random streams on the floor.
const STREAM_SPAWNS := 1
const STREAM_IMPLANTS := 2
const STREAM_HUNT := 3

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
var waves: Array[Array] = []


func make_layout() -> RoomLayout:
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
	return total


## One line that identifies the floor, for determinism checks and the death screen.
func describe() -> String:
	var wave_texts := PackedStringArray()
	for wave in waves:
		wave_texts.append("+".join(PackedStringArray(wave.map(func(id: StringName) -> String: return String(id)))))
	return "%d %s%s [%s]" % [number, template_id, " (mirrored)" if mirrored else "", " | ".join(wave_texts)]
