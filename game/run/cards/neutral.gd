## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the neutral cards - dev1 (game-developer)'s.
## The contract: StyleCards.
##   «Трофейщик» - all the scrap the hero gets in a run +`reward/scavenger` of it (the
##     director's _add_scrap: the rooms' rewards, the ones picked up, the events,
##     the modules scrapped; its fraction carried to the next, RunState.scavenger_carry).
##   «Заявка» - the leading style's two places in the next two choices of upgrades
##     and augmentations (run.request_left, Styles.leading_slots; a reroll the same choice).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"scavenger", "title": "Трофейщик", "style": &"", "times": 1,
		"text": "лом за комнату +20%"},
	{"id": &"request", "title": "Заявка", "style": &"", "times": 1,
		"text": "в двух следующих выборах — по две карты ведущего стиля"},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column); POWERED: their
## Upgrades.Gain (a whole one - charges, blows - none, or WHOLE).
const TUNING: Dictionary[StringName, float] = {
	## «Трофейщик»: the scrap more, a share (+20 % in the game).
	&"upgrade/scavenger": 0.2 / 1.5,
	## «Заявка»: the choices with two cards of the leading style.
	&"upgrade/request_choices": 2.0,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/scavenger": Upgrades.Gain.ADD,
}


## The card's line by its knobs: the catalog's «в игре» at power 1.5, «сила 1» at 1.
static func line(id: StringName) -> String:
	match id:
		&"scavenger":
			return "лом за комнату +%d%%" % Upgrades._percent(Upgrades.powered(&"upgrade/scavenger"))
		&"request":
			var choices := roundi(Upgrades.tuned(&"upgrade/request_choices"))
			return "в %s следующих выборах — по две карты ведущего стиля" % ("двух" if choices == 2 else str(choices))
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value).
static func apply(taken: Dictionary, add: Callable) -> void:
	if int(taken.get(&"scavenger", 0)) > 0:
		add.call(&"reward/scavenger", Tuning.Op.SET, Upgrades.powered(&"upgrade/scavenger"))


## What a card does to the run as it is taken (Styles.take, step 2): «Заявка» -
## its choices to come.
static func on_take(run: RunState, id: StringName) -> void:
	if id == &"request" and run != null:
		run.request_left = roundi(Upgrades.tuned(&"upgrade/request_choices"))
