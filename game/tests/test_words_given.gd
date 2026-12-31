## Rules §8яяг.17, §8яяг.26: a word on a card is a promise - what its row `gives` happens in the fight by the hero, so that
## whoever takes it goes off. Every row of the game that gives a word plays the same short fight with its thing and without.
extends TestCase

const Fight := preload("res://tests/stubs/word_fight.gd")
## The chamber a card or a trophy is tried beside: one that gives none of the word itself.
const SILENT: Dictionary[StringName, StringName] = {
	BuildWords.DASH: &"wave", BuildWords.WEAK: &"wave", BuildWords.WALL: &"rail", BuildWords.CRIT: &"wave",
}

## Two fights alike differ by less: a dash, a wall's blow, a crit is one, a stun half a second.
const SAME := 0.1

var _fight: Fight
## What a fight with nothing beside the chamber has: many things ask for the same one.
var _before: Array[Node] = []
var _bare: Dictionary[String, Array] = {}


## The cards and the trophies of the whole game are open.
func pinned() -> Dictionary:
	return {&"meta/unlock_stage": 4.0}


func cleanup() -> void:
	_end()
	_bare.clear()
	super.cleanup()


func _end() -> void:
	if _fight == null:
		return
	_fight.close()
	_fight = null
	# With all the fight left in the room: a puddle, a flying bar.
	for node in tree.root.get_children():
		if not _before.has(node):
			node.queue_free()
	_nodes.clear()


func test_the_chambers() -> bool:
	for id in ModuleDb.start_chambers():
		for word in ModuleDb.get_def(id).gives:
			var had := await _play(word, id)
			check(had.any(func(part: float) -> bool: return part > SAME), "«%s» gives `%s`: %s" % [id, word, had])
	return true


func test_the_chambers_own_passives() -> bool:
	for chamber in ModuleDb.start_chambers():
		for id in ModuleDb.own_passives(chamber):
			var def := ModuleDb.get_def(id)
			await _gives(id, chamber, def.gives, def.takes)
	return true


func test_the_trophies() -> bool:
	for id in ModuleDb.all_trophies():
		var def := ModuleDb.get_def(id)
		# One whose blow is the psychosis keeps its word with the psychosis up alone.
		await _gives(id, ModuleDb.NONE, def.gives, def.takes, [false, true])
	return true


func test_the_cards() -> bool:
	for id in StyleCards.all_ids():
		var row := StyleCards.row(id)
		var gives: Array[StringName] = []
		gives.assign(row.get("gives", []) as Array)
		var takes: Array[StringName] = []
		takes.assign(row.get("takes", []) as Array)
		# The psych's and its crossings' live by psychosis.
		await _gives(id, ModuleDb.NONE, gives, takes, [Styles.style_of(id) == &"psych" or StyleCards.pair(id).has(&"psych")])
	return true


## `id` makes more of each word it `gives` in some part of the fight than there is without it, beside `chamber` (NONE - a silent one);
## `heats` - the fights to try in turn, true with the psychosis up: the word is kept in one of them.
func _gives(id: StringName, chamber: StringName, gives: Array[StringName], takes: Array[StringName], heats: Array[bool] = [false]) -> void:
	for word in gives:
		if chamber != ModuleDb.NONE and ModuleDb.get_def(chamber).gives.has(word):
			continue  # The chamber's own shot keeps the word: test_the_chambers.
		var beside := chamber if chamber != ModuleDb.NONE else SILENT[word]
		var more := false
		var played := PackedStringArray()
		for hot in heats:
			var key := "%s %s %s %s" % [beside, word, takes, hot]
			if not _bare.has(key):
				_bare[key] = await _play(word, beside, ModuleDb.NONE, takes, hot)
			var has := await _play(word, beside, id, takes, hot)
			more = range(has.size()).any(func(part: int) -> bool: return has[part] > _bare[key][part] + SAME)
			if more:
				break
			played.append("hot %s: %s, without it %s" % [hot, has, _bare[key]])
		check(more, "«%s» gives `%s`: %s" % [id, word, "; ".join(played)])


func _play(word: StringName, chamber: StringName, thing: StringName = ModuleDb.NONE, takes: Array[StringName] = [], hot: bool = false) -> Array[float]:
	_end()
	# Those of the last fight are gone from the room before the next one.
	await physics_frames(2)
	_before = tree.root.get_children()
	_fight = Fight.new(self, chamber, thing)
	return await _fight.play(word, takes, hot)
