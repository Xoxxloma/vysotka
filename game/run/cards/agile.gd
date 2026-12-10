## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the agile's cards - dev2 (game-developer2)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## The rung ("rung": true): never offered, it comes with the style's third card;
## the power never grows it (the catalog).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"keen_eye", "title": "Глазомер", "style": &"agile", "times": 2,
		"text": "шанс крита кулаком 23%, крит — двойной урон"},
	{"id": &"opening", "title": "Выпад", "style": &"agile", "times": 1,
		"text": "первый удар после рывка — крит, не чаще раза в 2 с"},
	{"id": &"dodge", "title": "Увёртка", "style": &"agile", "times": 1,
		"text": "0,8 с после рывка входящий урон −60%"},
	{"id": &"second_wind", "title": "Второе дыхание", "style": &"agile", "times": 1, "rung": true,
		"text": "крит — тройной урон вместо двойного"},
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
