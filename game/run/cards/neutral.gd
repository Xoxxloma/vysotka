## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the neutral cards - dev1 (game-developer)'s.
## The contract: StyleCards.
##   «Старьёвщик» - all the scrap the hero gets in a run +`reward/scavenger` of it (the
##     director's _add_scrap: the rooms' rewards, the ones picked up, the events,
##     the modules scrapped; its fraction carried to the next, RunState.scavenger_carry).
## Task 67: «Заявка» gone with no card in its place, «Модернизация» gone from the choice
## (a risky room's choice brings its cards a level higher: level/risk_step); the
## levels 1-3 by the knobs `_l2`, `_l3` (the critic's table).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"scavenger", "title": "Старьёвщик", "style": &"",
		"text": "Весь лом за забег +20%."},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column); POWERED: their
## Upgrades.Gain (a whole one - charges, blows - none, or WHOLE).
const TUNING: Dictionary[StringName, float] = {
	## «Старьёвщик»: the scrap more, a share (+20 / +30 / +40 % in the game).
	&"upgrade/scavenger": 0.2 / 1.5,
	&"upgrade/scavenger_l2": 0.2,
	&"upgrade/scavenger_l3": 0.4 / 1.5,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/scavenger": Upgrades.Gain.ADD,
}


## The card's line by its knobs at its level: the catalog's «в игре» at power 1.5, «сила 1» at 1.
static func line(id: StringName) -> String:
	match id:
		&"scavenger":
			return "Весь лом за забег +%d%%." % Upgrades._percent(Upgrades.powered(&"upgrade/scavenger"))
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value).
static func apply(taken: Dictionary, add: Callable) -> void:
	if int(taken.get(&"scavenger", 0)) > 0:
		add.call(&"reward/scavenger", Tuning.Op.SET, Upgrades.powered(&"upgrade/scavenger"))


## What a card does to the run as it is taken (Styles.take, step 2): nothing of these.
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
