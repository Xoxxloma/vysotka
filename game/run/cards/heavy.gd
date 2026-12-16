## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the heavyweight's cards - dev1 (game-developer)'s.
## The contract: StyleCards. The rung ("rung": true): never offered, it comes on the
## stairs after the run's first boss (task 67); the power never grows it (the catalog).
## Task 67: the cards' levels 1-3 by their knobs `_l2`, `_l3` (the critic's table).
## Their effects live in their systems, which read the knobs apply() lays (0 off):
##   «Торсион» (§8яс.11а, task 51: in place of «Довесок») - Strike's gain of the blow by the
##     time since the last one (`strike/torsion`, `strike/torsion_sec`);
##   «Молот» - Strike's ring round the hero (`strike/hammer`, `strike/hammer_radius`);
##   «Ответка» - Fists' blows after a hit on the hero (`fists/payback`, `fists/payback_blows`);
##   «Неваляшка» - the hero's Tumbler (player/tumbler.gd, `player/tumbler`);
##   «Тяжёлая рука» - the third punch's damage and push (`fists/heavy_hand`, `fists/heavy_hand_push`;
##     the strike out of a dash keeps its own).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"torsion", "title": "Торсион", "style": &"heavy",
		"text": "чем дольше без сильного удара, тем он тяжелее: за 4 с — до +60% урона"},
	{"id": &"hammer", "title": "Молот", "style": &"heavy",
		"text": "сильный удар бьёт и всех в 3 м вокруг: 25% его урона, без отброса"},
	{"id": &"payback", "title": "Ответка", "style": &"heavy",
		"text": "после удара по герою следующие 4 удара кулаком +100%"},
	{"id": &"tumbler", "title": "Неваляшка", "style": &"heavy",
		"text": "стоит на месте 0,5 с — его не толкнуть, входящий урон −20%, урон кулака +15%"},
	{"id": &"heavy_hand", "title": "Тяжёлая рука", "style": &"heavy", "rung": true,
		"text": "третий удар серии — двойной урон и отброс 17 м/с, как у сильного удара"},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column); POWERED: their
## Upgrades.Gain (a whole one - charges, blows, seconds, metres - none, or WHOLE).
const TUNING: Dictionary[StringName, float] = {
	## «Торсион»: the strong strike's damage more at the most (+60 / +100 / +120 % in the
	## game; its +200 % «эталонный» gone) ...
	&"upgrade/torsion": 0.6 / 1.5,
	&"upgrade/torsion_l2": 1.0 / 1.5,
	&"upgrade/torsion_l3": 1.2 / 1.5,
	## ... once this long has gone by since the last one, s (no power on it): 4 / 4 / 3.
	&"upgrade/torsion_sec": 4.0,
	&"upgrade/torsion_sec_l3": 3.0,
	## «Молот»: the share of the strike's own damage the ring takes (25 / 35 / 45 %) ...
	&"upgrade/hammer": 0.25 / 1.5,
	&"upgrade/hammer_l2": 0.35 / 1.5,
	&"upgrade/hammer_l3": 0.45 / 1.5,
	## ... and its radius round the hero, m: 3 / 3 / 3.5.
	&"upgrade/hammer_radius": 3.0,
	&"upgrade/hammer_radius_l3": 3.5,
	## «Ответка»: the punches' damage more (+100 / +150 / +150 %) ...
	&"upgrade/payback": 1.0 / 1.5,
	&"upgrade/payback_l2": 1.0,
	## ... for this many swings after a hit on the hero: 4 / 4 / 5.
	&"upgrade/payback_blows": 4.0,
	&"upgrade/payback_blows_l3": 5.0,
	## «Неваляшка»: the damage he takes times this (−20 / −23 / −25 %), ...
	&"upgrade/tumbler_taken": 1.0 - 0.2 / 1.5,
	&"upgrade/tumbler_taken_l2": 1.0 - 0.23 / 1.5,
	&"upgrade/tumbler_taken_l3": 1.0 - 0.25 / 1.5,
	## ... the fists' damage more (+15 / +22 / +30 %), ...
	&"upgrade/tumbler_fists": 0.15 / 1.5,
	&"upgrade/tumbler_fists_l2": 0.22 / 1.5,
	&"upgrade/tumbler_fists_l3": 0.3 / 1.5,
	## ... once he has stood still this long, s: 0.5 / 0.5 / 0.3.
	&"upgrade/tumbler_still": 0.5,
	&"upgrade/tumbler_still_l3": 0.3,
	## «Тяжёлая рука» (the rung, not grown by the power): the third punch's damage times this.
	&"upgrade/heavy_hand": 2.0,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/torsion": Upgrades.Gain.ADD,
	&"upgrade/hammer": Upgrades.Gain.ADD,
	&"upgrade/payback": Upgrades.Gain.ADD,
	&"upgrade/tumbler_taken": Upgrades.Gain.DOWN,
	&"upgrade/tumbler_fists": Upgrades.Gain.ADD,
}


## The card's line by its knobs at its level (Upgrades.line's): the catalog's «в игре»
## at power 1.5, «сила 1» at 1.
static func line(id: StringName) -> String:
	match id:
		&"torsion":
			return "чем дольше без сильного удара, тем он тяжелее: за %s с — до +%d%% урона" % [Upgrades._metres(Upgrades.leveled(&"upgrade/torsion_sec")), Upgrades._percent(Upgrades.powered(&"upgrade/torsion"))]
		&"hammer":
			return "сильный удар бьёт и всех в %s м вокруг: %d%% его урона, без отброса" % [Upgrades._metres(Upgrades.leveled(&"upgrade/hammer_radius")), Upgrades._percent(Upgrades.powered(&"upgrade/hammer"))]
		&"payback":
			var blows := roundi(Upgrades.leveled(&"upgrade/payback_blows"))
			return "после удара по герою следующие %d %s кулаком +%d%%" % [blows, "удара" if blows % 10 >= 2 and blows % 10 <= 4 and (blows % 100 < 12 or blows % 100 > 14) else "ударов", Upgrades._percent(Upgrades.powered(&"upgrade/payback"))]
		&"tumbler":
			return "стоит на месте %s с — его не толкнуть, входящий урон −%d%%, урон кулака +%d%%" % [Upgrades._metres(Upgrades.leveled(&"upgrade/tumbler_still")), Upgrades._percent(1.0 - Upgrades.powered(&"upgrade/tumbler_taken")), Upgrades._percent(Upgrades.powered(&"upgrade/tumbler_fists"))]
		&"heavy_hand":
			var twice := is_equal_approx(Upgrades.tuned(&"upgrade/heavy_hand"), 2.0)
			return "третий удар серии — %s урон и отброс %d м/с, как у сильного удара" % ["двойной" if twice else "×%s" % Upgrades._metres(Upgrades.tuned(&"upgrade/heavy_hand")), roundi(_strike_push())]
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value).
static func apply(taken: Dictionary, add: Callable) -> void:
	var times := func(id: StringName) -> int: return int(taken.get(id, 0))
	if times.call(&"torsion") > 0:
		add.call(&"strike/torsion", Tuning.Op.SET, Upgrades.powered(&"upgrade/torsion"))
		add.call(&"strike/torsion_sec", Tuning.Op.SET, Upgrades.leveled(&"upgrade/torsion_sec"))
	if times.call(&"hammer") > 0:
		add.call(&"strike/hammer", Tuning.Op.SET, Upgrades.powered(&"upgrade/hammer"))
		add.call(&"strike/hammer_radius", Tuning.Op.SET, Upgrades.leveled(&"upgrade/hammer_radius"))
	if times.call(&"payback") > 0:
		add.call(&"fists/payback", Tuning.Op.SET, Upgrades.powered(&"upgrade/payback"))
		add.call(&"fists/payback_blows", Tuning.Op.SET, Upgrades.leveled(&"upgrade/payback_blows"))
	if times.call(&"tumbler") > 0:
		add.call(&"player/tumbler", Tuning.Op.SET, 1.0)
	if times.call(&"heavy_hand") > 0:
		# The third punch as the strong strike pushes; its tag stays the fists' (a brute's
		# armour counts it one blow, a shield takes it as a fist - neither broken by it).
		add.call(&"fists/heavy_hand", Tuning.Op.SET, Upgrades.tuned(&"upgrade/heavy_hand"))
		add.call(&"fists/heavy_hand_push", Tuning.Op.SET, _strike_push())


## The strong strike's push, m/s (the rung's «как у сильного удара»; task 66: the loop's
## solo blow's 17, Strike.push).
static func _strike_push() -> float:
	return Strike.push()


## What a card does to the run as it is taken (Styles.take, step 2).
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
