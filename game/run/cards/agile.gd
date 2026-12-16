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
	{"id": &"dodge", "title": "Уклон", "style": &"agile", "times": 1,
		"text": "рывок из-под замаха врага рядом: перезарядка F −0,5 с, не чаще раза в 2 с"},
	{"id": &"second_wind", "title": "Болевая точка", "style": &"agile", "times": 1, "rung": true,
		"text": "крит — тройной урон вместо двойного"},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column); POWERED: their
## Upgrades.Gain (a whole one - charges, blows - none, or WHOLE).
## «Глазомер»: its share of a crit's chance (Crit: crit/chance, the two add);
## «Уклон» (`dodge`; task 53: «Увёртка» renamed; task 67.2 remade): its numbers
## StyleEffects' (style/dodge_drum_l1..l3), the card lays its level on style/dodge;
## «Болевая точка»: a crit's multiplier (the rung: no power).
const TUNING: Dictionary[StringName, float] = {
	&"upgrade/keen_eye": 0.15,
	&"upgrade/second_wind": 3.0,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/keen_eye": Upgrades.Gain.ADD,
}


## The card's line by its knobs ("": the row's text - StyleCards.line).
static func line(id: StringName) -> String:
	match id:
		&"keen_eye":
			return "шанс крита кулаком %d%%, крит — двойной урон" % roundi(snappedf(Upgrades.powered(&"upgrade/keen_eye") * 100.0, 0.001))
		&"opening":
			return "первый удар после рывка — крит, не чаще раза в %s с" % _seconds(Tuning.f(&"style/lunge_every", 2.0))
		&"dodge":
			return "рывок из-под замаха врага рядом: перезарядка F −%s с, не чаще раза в %s с" % [_seconds(Tuning.f(&"style/dodge_drum_l1", 0.5)), _seconds(Tuning.f(&"style/dodge_every", 2.0))]
	return ""


## Seconds as the cards write them: «2», «0,8».
static func _seconds(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0").replace(".", ",")


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value): the
## crit's (Crit), «Выпад»'s and «Уклон»'s switches (StyleEffects).
static func apply(taken: Dictionary, add: Callable) -> void:
	var keen := int(taken.get(&"keen_eye", 0))
	if keen > 0:
		add.call(&"crit/chance", Tuning.Op.ADD, Upgrades.powered(&"upgrade/keen_eye") * keen)
	if int(taken.get(&"opening", 0)) > 0:
		add.call(&"style/lunge", Tuning.Op.SET, 1.0)
	if int(taken.get(&"dodge", 0)) > 0:  # Task 67.2: its level (copies till 67.3а's levels).
		add.call(&"style/dodge", Tuning.Op.SET, float(mini(int(taken[&"dodge"]), 3)))
	if int(taken.get(&"second_wind", 0)) > 0:
		add.call(&"crit/mult", Tuning.Op.SET, Upgrades.tuned(&"upgrade/second_wind"))


## What a card does to the run as it is taken (Styles.take, step 2).
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
