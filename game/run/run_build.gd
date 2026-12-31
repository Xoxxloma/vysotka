## A run's build as its words tie it (rules §8яяг.17, §8яяг.26): the chamber, its passives, the bosses' trophies and the
## hero's cards, each with what its row `gives` and `takes` (BuildWords). The one place that asks whether the build has the
## other half of a word; no thing is known here by name. No class_name: preload("res://run/run_build.gd").
extends RefCounted

## A row's key of words -> the key its other half stands in.
const OTHER: Dictionary[String, String] = {"takes": "gives", "gives": "takes"}


## Its thing's words put on `card` (Upgrades.card's form): "words" - a row's key -> {word: paired}, paired while another
## thing of the build of `run` and `drum` (null: none) has the word's other half; no "words" on a thing of none.
static func mark(card: Dictionary, run: RunState, drum: Drum) -> void:
	var id: StringName = card.get("id", &"")
	var row := _row(id)
	var words := {}
	for key in OTHER:
		var said := {}
		for word: StringName in row.get(key, []):
			said[word] = _has(_others(id, run, drum), OTHER[key], word)
		if not said.is_empty():
			words[key] = said
	if not words.is_empty():
		card["words"] = words


## True when one of `things` has `word` under `key` of its row.
static func _has(things: Array[StringName], key: String, word: StringName) -> bool:
	return things.any(func(id: StringName) -> bool: return (_row(id).get(key, []) as Array).has(word))


## The things of the build but `id` itself.
static func _others(id: StringName, run: RunState, drum: Drum) -> Array[StringName]:
	var out: Array[StringName] = []
	if drum != null:
		out.append_array(drum.module_ids())
		out.append_array(drum.trophy_slots())
	if run != null:
		out.append_array(run.upgrades.keys())
	return out.filter(func(other: StringName) -> bool: return other != id)


static func _row(id: StringName) -> Dictionary:
	var def := ModuleDb.get_def(id)
	return {"gives": def.gives, "takes": def.takes} if def != null else StyleCards.row(id)
