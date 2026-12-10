## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the neutral cards - dev1 (game-developer)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"scavenger", "title": "Трофейщик", "style": &"", "times": 1,
		"text": "лом за комнату +20%"},
	{"id": &"request", "title": "Заявка", "style": &"", "times": 1,
		"text": "в двух следующих выборах — по две карты ведущего стиля"},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column); POWERED: their
## Upgrades.Gain (a whole one - charges, blows - none, or WHOLE).
const TUNING: Dictionary[StringName, float] = {}
const POWERED: Dictionary[StringName, int] = {}


## The card's line by its knobs ("": the row's text - StyleCards.line).
static func line(_id: StringName) -> String:
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value).
static func apply(_taken: Dictionary, _add: Callable) -> void:
	pass


## What a card does to the run as it is taken (Styles.take, step 2).
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
