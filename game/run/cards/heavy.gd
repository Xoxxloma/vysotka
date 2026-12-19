## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the heavyweight's cards - dev1 (game-developer)'s.
## The contract: StyleCards. The rung ("rung": true): never offered, it comes on the
## stairs after the run's first boss (task 67); the power never grows it (the catalog).
## Task 67: the cards' levels 1-3 by their knobs `_l2`, `_l3` (the critic's table).
## Their effects live in their systems, which read the knobs apply() lays (0 off):
##   «Торсион» (§8яс.11а, task 51: in place of «Довесок») - Strike's gain of the blow by the
##     time since the last one (`strike/torsion`, `strike/torsion_sec`); task 81.3 - on a
##     stunned one the blow × `strike/torsion_stunned`;
##   «Молот» - Strike's ring round the hero (`strike/hammer`, `strike/hammer_radius`);
##   «Ответка» - Fists' blows after a hit on the hero (`fists/payback`, `fists/payback_blows`);
##   «Неваляшка» - the hero's Tumbler (player/tumbler.gd, `player/tumbler`); task 81.3 - while
##     he stands the enemies near slowed, its fists' share gone;
##   «Тяжёлая рука» - the third punch's damage and push (`fists/heavy_hand`, `fists/heavy_hand_push`;
##     the strike out of a dash keeps its own).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"torsion", "title": "Торсион", "style": &"heavy",
		"text": "Сильный удар копит урон, пока им не бьют: за 4 с — до +60%. По оглушённому — ×1,5."},
	{"id": &"hammer", "title": "Молот", "style": &"heavy",
		"text": "Сильный удар задевает и всех в 3 м вокруг: 25% урона, без отброса."},
	{"id": &"payback", "title": "Ответка", "style": &"heavy",
		"text": "После удара по герою 4 следующих взмаха кулаком — урон +100%."},
	{"id": &"tumbler", "title": "Неваляшка", "style": &"heavy",
		"text": "Герой простоял 0,5 с: его не сдвинуть, входящий урон −20%, враги в 3 м замедлены на 30%."},
	{"id": &"heavy_hand", "title": "Тяжёлая рука", "style": &"heavy", "rung": true,
		"text": "Третий удар серии бьёт вдвое и отбрасывает, как сильный удар: 17 м/с."},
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
	## ... task 81.3: the strong strike on a stunned one × this (×1.5 / ×1.75 / ×2 in the game).
	&"upgrade/torsion_stunned": 1.0 + 0.5 / 1.5,
	&"upgrade/torsion_stunned_l2": 1.0 + 0.75 / 1.5,
	&"upgrade/torsion_stunned_l3": 1.0 + 1.0 / 1.5,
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
	## ... once he has stood still this long, s: 0.5 / 0.5 / 0.3; ...
	&"upgrade/tumbler_still": 0.5,
	&"upgrade/tumbler_still_l3": 0.3,
	## ... task 81.3 (the fists' +15 / +22 / +30 % gone): the enemies within this, m (3 / 3 /
	## 3.5, beyond their bodies), ...
	&"upgrade/tumbler_radius": 3.0,
	&"upgrade/tumbler_radius_l3": 3.5,
	## ... slowed this share (30 / 35 / 40 %: their walk, windup and blow).
	&"upgrade/tumbler_slow": 0.3 / 1.5,
	&"upgrade/tumbler_slow_l2": 0.35 / 1.5,
	&"upgrade/tumbler_slow_l3": 0.4 / 1.5,
	## «Тяжёлая рука» (the rung, not grown by the power): the third punch's damage times this.
	&"upgrade/heavy_hand": 2.0,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/torsion": Upgrades.Gain.ADD,
	&"upgrade/torsion_stunned": Upgrades.Gain.UP,
	&"upgrade/hammer": Upgrades.Gain.ADD,
	&"upgrade/payback": Upgrades.Gain.ADD,
	&"upgrade/tumbler_taken": Upgrades.Gain.DOWN,
	&"upgrade/tumbler_slow": Upgrades.Gain.ADD,
}


## The card's line by its knobs at its level (Upgrades.line's): the catalog's «в игре»
## at power 1.5, «сила 1» at 1.
static func line(id: StringName) -> String:
	match id:
		&"torsion":
			return "Сильный удар копит урон, пока им не бьют: за %s с — до +%d%%. По оглушённому — ×%s." % [Upgrades._metres(Upgrades.leveled(&"upgrade/torsion_sec")), Upgrades._percent(Upgrades.powered(&"upgrade/torsion")),
				Upgrades._metres(snappedf(Upgrades.powered(&"upgrade/torsion_stunned"), 0.01))]
		&"hammer":
			return "Сильный удар задевает и всех в %s м вокруг: %d%% урона, без отброса." % [Upgrades._metres(Upgrades.leveled(&"upgrade/hammer_radius")), Upgrades._percent(Upgrades.powered(&"upgrade/hammer"))]
		&"payback":
			var blows := roundi(Upgrades.leveled(&"upgrade/payback_blows"))
			return "После удара по герою %d следующих %s кулаком — урон +%d%%." % [blows, "взмаха" if blows % 10 >= 2 and blows % 10 <= 4 and (blows % 100 < 12 or blows % 100 > 14) else "взмахов", Upgrades._percent(Upgrades.powered(&"upgrade/payback"))]
		&"tumbler":
			return "Герой простоял %s с: его не сдвинуть, входящий урон −%d%%, враги в %s м замедлены на %d%%." % [Upgrades._metres(Upgrades.leveled(&"upgrade/tumbler_still")), Upgrades._percent(1.0 - Upgrades.powered(&"upgrade/tumbler_taken")),
				Upgrades._metres(Upgrades.leveled(&"upgrade/tumbler_radius")), Upgrades._percent(Upgrades.powered(&"upgrade/tumbler_slow"))]
		&"heavy_hand":
			var twice := is_equal_approx(Upgrades.tuned(&"upgrade/heavy_hand"), 2.0)
			return "Третий удар серии бьёт %s и отбрасывает, как сильный удар: %d м/с." % ["вдвое" if twice else "×%s" % Upgrades._metres(Upgrades.tuned(&"upgrade/heavy_hand")), roundi(_strike_push())]
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value).
static func apply(taken: Dictionary, add: Callable) -> void:
	var times := func(id: StringName) -> int: return int(taken.get(id, 0))
	if times.call(&"torsion") > 0:
		add.call(&"strike/torsion", Tuning.Op.SET, Upgrades.powered(&"upgrade/torsion"))
		add.call(&"strike/torsion_sec", Tuning.Op.SET, Upgrades.leveled(&"upgrade/torsion_sec"))
		add.call(&"strike/torsion_stunned", Tuning.Op.SET, Upgrades.powered(&"upgrade/torsion_stunned"))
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
