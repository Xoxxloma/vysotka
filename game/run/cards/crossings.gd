## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the crossings' cards - dev2 (game-developer2)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## A crossing comes into a choice of upgrades when the hero holds two cards of
## each of its pair (Styles.open_crossings), once on a place of its own; it counts
## to no style; the power never grows it (the catalog).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"dash_ram", "title": "Наскок", "style": &"", "times": 1, "pair": [&"heavy", &"agile"],
		"text": "удар из рывка отбрасывает, как сильный удар: 16 м/с, во врагов и в опасности"},
	{"id": &"armored", "title": "Броневик", "style": &"", "times": 1, "pair": [&"heavy", &"agile"],
		"text": "+1 заряд рывка и +25 к максимуму здоровья"},
	{"id": &"spark", "title": "Искра", "style": &"", "times": 1, "pair": [&"agile", &"shooter"],
		"text": "крит снимает 0,4 с перезарядки барабана"},
	{"id": &"execute", "title": "Добивание", "style": &"", "times": 1, "pair": [&"agile", &"shooter"],
		"text": "удар по оглушённому — всегда крит"},
	{"id": &"buckshot", "title": "Картечь", "style": &"", "times": 1, "pair": [&"heavy", &"shooter"],
		"text": "выстрел в упор, до 2 м, ещё и бьёт по кругу 3 м вокруг героя: урон и отброс заряженного сильного удара"},
	{"id": &"breach", "title": "Пробой", "style": &"", "times": 1, "pair": [&"heavy", &"shooter"],
		"text": "2 с после выстрела удар кулаком бьёт броню и щит, как выстрел"},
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
