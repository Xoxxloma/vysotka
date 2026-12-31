## What a line the player reads says: its numbers in their order, whatever its words are; whose words it is, whatever
## its numbers are. No class_name:
## preload("res://tests/stubs/said.gd").
extends RefCounted


## The numbers of `line` as they are written («1,5», «30»).
static func numbers(line: String) -> Array[String]:
	var out: Array[String] = []
	for found in RegEx.create_from_string("\\d+(?:,\\d+)?").search_all(line):
		out.append(found.get_string())
	return out


## The modules of `ids` whose words `line` is: the words of its text in their order from the start, anything in the
## places of its numbers; a level's sentence more may follow.
static func whose(line: String, ids: Array[StringName]) -> Array[StringName]:
	return ids.filter(func(id: StringName) -> bool: return _is_of(_plain(line), _plain(ModuleDb.get_def(id).text)))


static func _is_of(line: String, text: String) -> bool:
	const PLACE := "\n"
	var at := 0
	for words in RegEx.create_from_string("\\{[^}]*\\}").sub(text, PLACE, true).split(PLACE, false):
		var found := line.find(words, at)
		if found < 0 or (at == 0 and found > 0 and text.begins_with(words)):
			return false
		at = found + words.length()
	return at > 0


static func _plain(text: String) -> String:
	return text.replace("\u00a0", " ")
