## §13.11: a level's fight music as data (docs/engineering.md §14 П4): the tracks of its ordinary rooms, the track of
## its crowded ones, what its pick remembers from run to run. The rows are MusicVariants.SETS; a level names its row by
## the row's first ordinary track (TierDef.music). from_row() checks a row's keys.
class_name MusicSet
extends RefCounted

## What the pick of the ordinary rooms' track avoids while another one is left: NONE - nothing, the run's seed alone;
## OWN - the set's own last track; SHARED - its own last too, and the kind (the place in `plain`) heard last in any set
## of SHARED: their tracks of one place are of one kind.
enum Memory { NONE, OWN, SHARED }

const KEYS: Array[String] = ["plain", "crowd", "memory"]

## The set's number: its key in RunState.music, in the launch's memory and in the draw of the run's seed.
var number: int
## The ordinary rooms' tracks: one for the whole tier, by the run's seed; the first is the set's name.
var plain: Array[StringName] = []
## The crowded rooms' track (MusicVariants.crowded); &"" - they play the ordinary one.
var crowd: StringName
var memory: Memory


## Set `at` of `row` (KEYS, each once); null, with an error, for a row that is none (row_errors).
static func from_row(at: int, row: Dictionary) -> MusicSet:
	var wrong := row_errors(row)
	if not wrong.is_empty():
		push_error("MusicSet %d: %s" % [at, ", ".join(wrong)])
		return null
	var out := MusicSet.new()
	out.number = at
	out.plain.assign(row["plain"] as Array)
	out.crowd = row["crowd"]
	out.memory = row["memory"]
	return out


## What is wrong with `row`: "missing <key>", "unknown <key>", "no plain track"; [] none.
static func row_errors(row: Dictionary) -> PackedStringArray:
	var wrong := PackedStringArray()
	for key: String in KEYS:
		if not row.has(key):
			wrong.append("missing %s" % key)
	for key: Variant in row:
		if not KEYS.has(str(key)):
			wrong.append("unknown %s" % key)
	if wrong.is_empty() and (row["plain"] as Array).is_empty():
		wrong.append("no plain track")
	return wrong


## The first ordinary track: what the tier plays with no variants.
func first() -> StringName:
	return plain[0]


## Every track of the set: the ordinary ones, then the crowd's.
func tracks() -> Array[StringName]:
	var out := plain.duplicate()
	if crowd != &"":
		out.append(crowd)
	return out
