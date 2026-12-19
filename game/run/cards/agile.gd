## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the agile's cards - dev2 (game-developer2)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## The rung ("rung": true): never offered, it comes on the stairs after the run's
## first boss (task 67); the power never grows it (the catalog).
## Task 67: the cards' levels 1-3 by their knobs `_l2`, `_l3` (the critic's table).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"keen_eye", "title": "Глазомер", "style": &"agile",
		"text": "Шанс крита +20%. Крит — двойной урон."},
	{"id": &"opening", "title": "Выпад", "style": &"agile",
		"text": "Первый удар после рывка — крит, не чаще раза в 2 с."},
	{"id": &"dodge", "title": "Уклон", "style": &"agile",
		"text": "Первый удар по оглушённому или замедленному врагу — крит."},
	{"id": &"second_wind", "title": "Болевая точка", "style": &"agile", "rung": true,
		"text": "Крит — тройной урон вместо двойного."},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column); POWERED: their
## Upgrades.Gain (a whole one - charges, blows - none, or WHOLE).
## «Глазомер»: its share of a crit's chance (Crit: crit/chance, the sources add, task
## 67 crit/chance_max the most of them all): 20 / 30 / 40 % in the game;
## «Выпад»: the blows after a dash that crit for sure (1 / 2 / 2; StyleEffects:
## style/lunge_blows), style/lunge_every times this (1 / 1 / 0.75: 2 s, 1.5 s at 3);
## «Уклон» (`dodge`; task 53: «Увёртка» renamed; task 81.3 remade - the drum's seconds of
## 67.2 gone, design «Общие механики»): the first blows on a stunned or slowed enemy, each
## stretch of it, crit for sure (1 / 2 / 3; Crit: crit/held_blows, outside crit/chance_max);
## «Болевая точка»: a crit's multiplier (the rung: no power).
const TUNING: Dictionary[StringName, float] = {
	&"upgrade/keen_eye": 0.2 / 1.5,
	&"upgrade/keen_eye_l2": 0.2,
	&"upgrade/keen_eye_l3": 0.4 / 1.5,
	&"upgrade/opening_blows": 1.0,
	&"upgrade/opening_blows_l2": 2.0,
	&"upgrade/opening_every": 1.0,
	&"upgrade/opening_every_l3": 0.75,
	&"upgrade/dodge_blows": 1.0,
	&"upgrade/dodge_blows_l2": 2.0,
	&"upgrade/dodge_blows_l3": 3.0,
	&"upgrade/second_wind": 3.0,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/keen_eye": Upgrades.Gain.ADD,
}


## The card's line by its knobs ("": the row's text - StyleCards.line).
static func line(id: StringName) -> String:
	match id:
		&"keen_eye":
			return "Шанс крита +%d%%. Крит — двойной урон." % roundi(snappedf(Upgrades.powered(&"upgrade/keen_eye") * 100.0, 0.001))
		&"opening":
			var blows := roundi(Upgrades.leveled(&"upgrade/opening_blows"))
			var every := Tuning.base(&"style/lunge_every", 2.0) * maxf(Upgrades.leveled(&"upgrade/opening_every"), 0.0)
			return "%s после рывка — крит, не чаще раза в %s с." % ["Первый удар" if blows <= 1 else "Первые %d удара" % blows, _seconds(every)]
		&"dodge":
			var held := roundi(Upgrades.leveled(&"upgrade/dodge_blows"))
			return "%s по оглушённому или замедленному врагу — крит." % ["Первый удар" if held <= 1 else "Первые %d удара" % held]
	return ""


## Seconds as the cards write them: «2», «0,8».
static func _seconds(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0").replace(".", ",")


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value): the
## crit's (Crit: «Глазомер», «Уклон»), «Выпад»'s switch (StyleEffects).
static func apply(taken: Dictionary, add: Callable) -> void:
	if int(taken.get(&"keen_eye", 0)) > 0:
		add.call(&"crit/chance", Tuning.Op.ADD, Upgrades.powered(&"upgrade/keen_eye"))
	if int(taken.get(&"opening", 0)) > 0:
		add.call(&"style/lunge", Tuning.Op.SET, 1.0)
		add.call(&"style/lunge_blows", Tuning.Op.SET, Upgrades.leveled(&"upgrade/opening_blows"))
		var every := Upgrades.leveled(&"upgrade/opening_every")
		if not is_equal_approx(every, 1.0):
			add.call(&"style/lunge_every", Tuning.Op.MUL, maxf(every, 0.0))
	if int(taken.get(&"dodge", 0)) > 0:  # Task 81.3: its sure blows at its level.
		add.call(&"crit/held_blows", Tuning.Op.SET, Upgrades.leveled(&"upgrade/dodge_blows"))
	if int(taken.get(&"second_wind", 0)) > 0:
		add.call(&"crit/mult", Tuning.Op.SET, Upgrades.tuned(&"upgrade/second_wind"))


## What a card does to the run as it is taken (Styles.take, step 2).
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
