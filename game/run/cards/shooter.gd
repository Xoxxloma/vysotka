## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the shooter's cards - dev3 (game-developer-3)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## The rung ("rung": true): never offered, it comes with the style's third card;
## the power never grows it (the catalog).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"caliber", "title": "Калибр", "style": &"shooter", "times": 2,
		"text": "урон модулей барабана +20%"},
	{"id": &"clip", "title": "Обойма", "style": &"shooter", "times": 1,
		"text": "+1 заряд барабана: второй копится своей перезарядкой"},
	{"id": &"long_range", "title": "Дальнобой", "style": &"shooter", "times": 1,
		"text": "дальность и ширина модулей +15%"},
	{"id": &"bolt", "title": "Разгон затвора", "style": &"shooter", "times": 1,
		"text": "каждый выстрел ускоряет перезарядку на 5%, до 3 раз подряд; сброс, если 8 с без выстрела"},
	{"id": &"recoil", "title": "Отдача", "style": &"shooter", "times": 1,
		"text": "выстрел отталкивает всех в 2 м от героя"},
	{"id": &"cover", "title": "Укрытие", "style": &"shooter", "times": 1,
		"text": "пока ближайший враг дальше 4 м, входящий урон −40%"},
	{"id": &"belt", "title": "Пулемётная лента", "style": &"shooter", "times": 1, "rung": true,
		"text": "перезарядка барабана −20%; перед каждым выстрелом барабан крутится рулеткой: стреляющие каморы и заряженная проклятая; курок и проворот не работают; психоз за выстрел ×0,4"},
]
## Its chambers (ModuleDb's PASSIVE_ROWS, "step" 2): their style.
const AUGMENTS: Dictionary[StringName, StringName] = {&"doubler": &"shooter", &"ricochet": &"shooter"}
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
