## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the heavyweight's cards - dev1 (game-developer)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## The rung ("rung": true): never offered, it comes with the style's third card;
## the power never grows it (the catalog).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"second_swing", "title": "Второй замах", "style": &"heavy", "times": 1,
		"text": "+1 заряд незаряженного сильного удара: второй копится своей паузой"},
	{"id": &"hammer", "title": "Молот", "style": &"heavy", "times": 1,
		"text": "сильный удар бьёт и всех в 3 м вокруг: 25% его урона, без отброса"},
	{"id": &"payback", "title": "Ответка", "style": &"heavy", "times": 1,
		"text": "после удара по герою следующие 4 удара кулаком +100%"},
	{"id": &"tumbler", "title": "Неваляшка", "style": &"heavy", "times": 1,
		"text": "стоит на месте 0,5 с — его не толкнуть, входящий урон −20%, урон кулака +15%"},
	{"id": &"heavy_hand", "title": "Тяжёлая рука", "style": &"heavy", "times": 1, "rung": true,
		"text": "третий удар серии — двойной урон и отброс 16 м/с, как у сильного удара"},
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
