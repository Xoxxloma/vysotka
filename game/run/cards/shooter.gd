## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the shooter's cards - dev3 (game-developer-3)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## The rung ("rung": true): never offered, it comes on the stairs after the run's
## first boss (task 67); the power never grows it (the catalog).
## Task 67: the cards' levels 1-3 by their knobs `_l2`, `_l3` (the critic's table); a
## system's knob at a level (clip/charges, bolt/stacks, recoil/radius ...) laid on it
## (SET) by the card at its level.
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"caliber", "title": "Накал Корчатова", "style": &"shooter",
		"text": "Урон выстрелов барабана +15%."},
	{"id": &"clip", "title": "Конденсатор", "style": &"shooter",
		"text": "+1 заряд барабана: два выстрела подряд. Запасной копится вдвое дольше."},
	{"id": &"long_range", "title": "Дальнобой", "style": &"shooter",
		"text": "Выстрелы барабана бьют на 15% дальше и шире. Задетые выстрелом замедлены на 30% на 2 с."},
	{"id": &"bolt", "title": "Барабанная дробь", "style": &"shooter",
		"text": "Каждый выстрел подряд — перезарядка −5%, до 3 раз. 8 с без выстрела — сброс."},
	{"id": &"recoil", "title": "Отдача", "style": &"shooter",
		"text": "Выстрел отталкивает всех в 2 м от героя."},
	{"id": &"cover", "title": "Периметр", "style": &"shooter",
		"text": "Пока в 4 м нет врагов, входящий урон −40%. Оглушённые не в счёт."},
	{"id": &"belt", "title": "Пулемётная лента", "style": &"shooter", "rung": true,
		"text": "Перезарядка барабана −10%. Каждый выстрел — случайной стреляющей каморой."},
]
## Its chambers (ModuleDb's PASSIVE_ROWS, "step" 2): their style.
const AUGMENTS: Dictionary[StringName, StringName] = {&"doubler": &"shooter", &"ricochet": &"shooter"}
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column: the matrix's ÷ 1.5 by
## the gain, POWERED); the whole ones (charges, stacks) and the rung's never grow.
## The flags (bolt/on, recoil/on, cover/on, belt/on, clip/spare) the cards set
## (apply); ShooterEffects reads them in the fight; module/damage_scale and
## module/reach_scale the drum's modules' (the shop's purchases add there too).
const TUNING: Dictionary[StringName, float] = {
	## Matrix 3.1 (the lead): +15 % in the game; task 67 +30 / +45 % at 2 / 3.
	&"upgrade/caliber": 0.1,
	&"upgrade/caliber_l2": 0.2,
	&"upgrade/caliber_l3": 0.3,
	## +15 / +22 / +30 %.
	&"upgrade/long_range": 0.1,
	&"upgrade/long_range_l2": 0.22 / 1.5,
	&"upgrade/long_range_l3": 0.2,
	## Task 81.3: those a shot hit slowed this share (30 / 35 / 40 %) ...
	&"upgrade/long_range_slow": 0.2,
	&"upgrade/long_range_slow_l2": 0.35 / 1.5,
	&"upgrade/long_range_slow_l3": 0.4 / 1.5,
	## ... for this long, s (2 / 2 / 2.5; ShooterEffects reads the two, 0 - none).
	&"long_range/slow": 0.0,
	&"long_range/slow_sec": 2.0,
	&"long_range/slow_sec_l3": 2.5,
	## −5 / −5 / −6 % a shot.
	&"upgrade/bolt": 1.0 - 0.05 / 1.5,
	&"upgrade/bolt_l3": 1.0 - 0.06 / 1.5,
	## −40 / −46 / −50 %.
	&"upgrade/cover": 1.0 - 0.4 / 1.5,
	&"upgrade/cover_l2": 1.0 - 0.46 / 1.5,
	&"upgrade/cover_l3": 1.0 - 0.5 / 1.5,
	&"module/damage_scale": 1.0,
	&"module/reach_scale": 1.0,
	## «Конденсатор»: its charges (1 / 1 / 2) and how fast one fills (half / whole / whole).
	&"clip/charges": 1.0,
	&"clip/charges_l3": 2.0,
	&"clip/spare_rate": 0.5,
	&"clip/spare_rate_l2": 1.0,
	&"clip/spare": 0.0,
	&"bolt/on": 0.0,
	## «Барабанная дробь»: up to 3 / 4 / 4 in a row, back to none after 8 / 8 / 10 s.
	&"bolt/stacks": 3.0,
	&"bolt/stacks_l2": 4.0,
	&"bolt/reset_sec": 8.0,
	&"bolt/reset_sec_l3": 10.0,
	&"recoil/on": 0.0,
	## «Отдача»: 2 / 2.5 / 3 m, 8 / 10 / 12 m/s (the lead: 8 at 1).
	&"recoil/radius": 2.0,
	&"recoil/radius_l2": 2.5,
	&"recoil/radius_l3": 3.0,
	&"recoil/speed": 8.0,
	&"recoil/speed_l2": 10.0,
	&"recoil/speed_l3": 12.0,
	&"cover/on": 0.0,
	## «Периметр»: the nearest enemy past 4 / 4 / 3.5 m (task 81.3: a stunned one counts none).
	&"cover/distance": 4.0,
	&"cover/distance_l3": 3.5,
	&"belt/on": 0.0,
	## §8яу.15 (task 50): ×0.9 (was ×0.8; its psychosis ×0.4 gone with the clean shots' psychosis).
	&"belt/reload": 0.9,
	## Task 67 (the lead: under the wheel the roulette on F stands): the wheel's wait ×
	## this - it clicks twice as often (`drum/wheel_min`, `drum/wheel_max`).
	&"belt/wheel_wait": 0.5,
	## «Дублёр»: every this many modules fired (the lead: misfires not),
	## at this share, this late.
	&"doubler/every": 4.0,
	&"doubler/scale": 0.5,
	&"doubler/delay": 0.5,
	## «Рикошет»: the nearest to the one killed within this (the lead: as the chain's jump), at this share.
	&"ricochet/radius": 5.0,
	&"ricochet/scale": 0.5,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/caliber": Upgrades.Gain.ADD, &"upgrade/long_range": Upgrades.Gain.ADD, &"upgrade/long_range_slow": Upgrades.Gain.ADD,
	&"upgrade/bolt": Upgrades.Gain.DOWN, &"upgrade/cover": Upgrades.Gain.DOWN,
}
## Task 67: the drum's wheel (its mode reads «Ленту» by its clicks).
const WHEEL := preload("res://drum/drum_wheel.gd")
const DAMAGE_KEY := &"module/damage_scale"
const REACH_KEY := &"module/reach_scale"
## The cards whose effect is a flag ShooterEffects reads, and their numbers at a level.
const FLAGS: Dictionary[StringName, StringName] = {&"bolt": &"bolt/on", &"recoil": &"recoil/on", &"cover": &"cover/on"}
const LEVELED: Dictionary[StringName, Array] = {
	&"bolt": [&"bolt/stacks", &"bolt/reset_sec"], &"recoil": [&"recoil/radius", &"recoil/speed"],
	&"cover": [&"cover/distance"], &"clip": [&"clip/spare_rate"], &"long_range": [&"long_range/slow_sec"],
}


## The card's line by its knobs at its level (the catalog's word for word: at power
## 1.5 its «в игре», at 1 its «сила 1»).
static func line(id: StringName) -> String:
	match id:
		&"caliber":
			return "Урон выстрелов барабана +%d%%." % Upgrades._percent(Upgrades.powered(&"upgrade/caliber"))
		&"clip":
			var charges := roundi(Upgrades.leveled(&"clip/charges", &"clip"))
			var slow := Upgrades.leveled(&"clip/spare_rate", &"clip") < 1.0 - Upgrades.EPS
			return "+%d %s барабана: %s выстрела подряд.%s" % [charges, "заряд" if charges == 1 else "заряда",
				"два" if charges <= 1 else "три", " Запасной копится вдвое дольше." if slow else ""]
		&"long_range":
			return "Выстрелы барабана бьют на %d%% дальше и шире. Задетые выстрелом замедлены на %d%% на %s с." % [Upgrades._percent(Upgrades.powered(&"upgrade/long_range")),
				Upgrades._percent(Upgrades.powered(&"upgrade/long_range_slow")), Upgrades._metres(Upgrades.leveled(&"long_range/slow_sec", &"long_range"))]
		&"bolt":
			return "Каждый выстрел подряд — перезарядка −%d%%, до %d раз. %s с без выстрела — сброс." % [
				Upgrades._percent(1.0 - Upgrades.powered(&"upgrade/bolt")), roundi(Upgrades.leveled(&"bolt/stacks", &"bolt")),
				Upgrades._metres(Upgrades.leveled(&"bolt/reset_sec", &"bolt"))]
		&"recoil":
			return "Выстрел отталкивает всех в %s м от героя." % Upgrades._metres(Upgrades.leveled(&"recoil/radius", &"recoil"))
		&"cover":
			return "Пока в %s м нет врагов, входящий урон −%d%%. Оглушённые не в счёт." % [
				Upgrades._metres(Upgrades.leveled(&"cover/distance", &"cover")), Upgrades._percent(1.0 - Upgrades.powered(&"upgrade/cover"))]
		&"belt":
			# Task 67: under the wheel (the author's default) the roulette on F stands - its clicks instead.
			if WHEEL.is_on():
				return "Перезарядка барабана −%d%%. Вертушка щёлкает %s чаще." % [
					Upgrades._percent(1.0 - Upgrades.tuned(&"belt/reload")),
					times_word(1.0 / maxf(Upgrades.tuned(&"belt/wheel_wait"), 0.01))]
			return "Перезарядка барабана −%d%%. Каждый выстрел — случайной стреляющей каморой." % Upgrades._percent(1.0 - Upgrades.tuned(&"belt/reload"))
	return ""


## «вдвое», «в 3 раза», «в 1,5 раза» - `times` as a card says it.
static func times_word(times: float) -> String:
	return "вдвое" if is_equal_approx(times, 2.0) else "в %s раза" % Upgrades._metres(snappedf(times, 0.1))


## Its cards' modifiers (Upgrades.apply's `add`): «Накал Корчатова» and «Дальнобой» on the
## modules' scales, the flags, «Конденсатор»'s charges; «Лента» (the rung) the drum's
## recharge (§8яу.15; with «Рулетка» the recharges multiply).
static func apply(taken: Dictionary, add: Callable) -> void:
	if int(taken.get(&"caliber", 0)) > 0:
		add.call(DAMAGE_KEY, Tuning.Op.ADD, Upgrades.powered(&"upgrade/caliber"))
	if int(taken.get(&"long_range", 0)) > 0:
		add.call(REACH_KEY, Tuning.Op.ADD, Upgrades.powered(&"upgrade/long_range"))
		add.call(&"long_range/slow", Tuning.Op.SET, Upgrades.powered(&"upgrade/long_range_slow"))
	for id: StringName in FLAGS:
		if int(taken.get(id, 0)) > 0:
			add.call(FLAGS[id], Tuning.Op.SET, 1.0)
	for id: StringName in LEVELED:
		if int(taken.get(id, 0)) > 0:
			for key: StringName in LEVELED[id]:
				add.call(key, Tuning.Op.SET, Upgrades.leveled(key, id))
	if int(taken.get(&"clip", 0)) > 0:
		add.call(&"clip/spare", Tuning.Op.SET, float(roundi(Upgrades.leveled(&"clip/charges", &"clip"))))
	if int(taken.get(&"belt", 0)) > 0:
		add.call(&"belt/on", Tuning.Op.SET, 1.0)
		add.call(&"drum/cooldown", Tuning.Op.MUL, maxf(Upgrades.tuned(&"belt/reload"), 0.0))
		# Task 67: under the wheel its clicks come belt/wheel_wait as long apart (none without it).
		for key: StringName in [&"drum/wheel_min", &"drum/wheel_max"]:
			add.call(key, Tuning.Op.MUL, maxf(Upgrades.tuned(&"belt/wheel_wait"), 0.01))


## What a card does to the run as it is taken (Styles.take, step 2): nothing of these.
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
