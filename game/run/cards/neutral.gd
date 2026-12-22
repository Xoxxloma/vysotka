## The neutral step-2 cards (rules §8яс.11, docs/catalog.md); the table contract is StyleCards'.
## «Старьёвщик»: all the scrap the hero gets in a run +`reward/scavenger` of it (rooms' rewards, pick-ups,
## events, scrapped modules); its fraction is carried to the next (RunState.scavenger_carry).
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
			return "Весь лом за забег +%d%%." % Strings.percent(Upgrades.powered(&"upgrade/scavenger"))
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value).
static func apply(taken: Dictionary, add: Callable) -> void:
	if int(taken.get(&"scavenger", 0)) > 0:
		add.call(&"reward/scavenger", Tuning.Op.SET, Upgrades.powered(&"upgrade/scavenger"))


## What a card does to the run as it is taken (Styles.take, step 2): nothing of these.
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
