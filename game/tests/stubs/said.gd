## What a line the player reads says in numbers, in its order - whatever its words are. No class_name:
## preload("res://tests/stubs/said.gd").
extends RefCounted


## The numbers of `line` as they are written («1,5», «30»).
static func numbers(line: String) -> Array[String]:
	var out: Array[String] = []
	for found in RegEx.create_from_string("\\d+(?:,\\d+)?").search_all(line):
		out.append(found.get_string())
	return out
