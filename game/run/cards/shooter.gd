## The shooter's cards (rules §8б.16, §8яс.11, docs/catalog.md): the first step's and step 2's; a CardTable.
## The rung ("rung": true) is never offered: it comes on the stairs after the run's first boss.
## A system's knob at a level (clip/charges, bolt/stacks, recoil/radius ...) is laid on it (SET) by the card; a card
## whose effect is a behaviour (bolt, recoil, cover, belt) ShooterEffects asks the run about, «Пристрелка» run/zeroing.gd. «Рекуператор» lays no
## knob: the director cuts the drum's recharge by its number.
extends CardTable

const ROWS: Array[Dictionary] = [
	{"id": &"tsiatim", "title": "Циатим-46", "style": &"shooter", "catalog": 10, "verb": true, "cap": &"drum"},
	{"id": &"recuperator", "title": "Рекуператор", "style": &"shooter", "catalog": 11},
	{"id": &"caliber", "title": "Накал Корчатова", "style": &"shooter",
		"text": "Урон выстрелов барабана +15%."},
	{"id": &"clip", "title": "Конденсатор", "style": &"shooter", "verb": true,
		"text": "+1 заряд барабана: два выстрела подряд. Запасной копится вдвое дольше."},
	{"id": &"long_range", "title": "Дальнобой", "style": &"shooter",
		"text": "Выстрелы барабана бьют на 15% дальше и шире. Задетые выстрелом замедлены на 30% на 2 с."},
	{"id": &"bolt", "title": "Барабанная дробь", "style": &"shooter",
		"text": "Каждый выстрел подряд — перезарядка −5%, до 3 раз. 8 с без выстрела — сброс."},
	{"id": &"recoil", "title": "Отдача", "style": &"shooter",
		"text": "Выстрел отталкивает всех в 2 м от героя."},
	{"id": &"cover", "title": "Периметр", "style": &"shooter",
		"text": "Пока в 4 м нет врагов, входящий урон −40%. Оглушённые не в счёт."},
	{"id": &"zeroing", "title": "Пристрелка", "style": &"shooter",
		"text": "Каждый выстрел прибавляет 5% к шансу крита выстрела. Крит — двойной урон, и счёт сначала."},
	{"id": &"belt", "title": "Пулемётная лента", "style": &"shooter", "rung": true,
		"text": "Перезарядка барабана −10%. Вертушка щёлкает вдвое чаще."},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column: the matrix's ÷ 1.5 by
## the gain, KNOB_TRAITS); the whole ones (charges, stacks) and the rung's never grow.
## The systems' knobs the cards lay (apply: clip/spare; the numbers at a level; module/damage_scale,
## module/reach_scale) are ShooterEffects' (its TUNING: their level 1); here their `_l2`, `_l3`.
const TUNING: Dictionary[StringName, float] = {
	## «Циатим-46»: the drum's recharge: −20 / −28 / −36 % in the game.
	&"upgrade/tsiatim": 0.867,
	&"upgrade/tsiatim_l2": 1.0 - 0.28 / 1.5,
	&"upgrade/tsiatim_l3": 1.0 - 0.36 / 1.5,
	## «Рекуператор»: seconds more off the drum's recharge for a swing that touched anyone
	## (the fists' charge strengthened, rules §8в.5): 0.3 / 0.45 / 0.6 s.
	&"upgrade/recuperator": 0.2,
	&"upgrade/recuperator_l2": 0.3,
	&"upgrade/recuperator_l3": 0.4,
	## +15 / +30 / +45 % in the game.
	&"upgrade/caliber": 0.1,
	&"upgrade/caliber_l2": 0.2,
	&"upgrade/caliber_l3": 0.3,
	## +15 / +22 / +30 %.
	&"upgrade/long_range": 0.1,
	&"upgrade/long_range_l2": 0.22 / 1.5,
	&"upgrade/long_range_l3": 0.2,
	## Those a shot hit slowed this share (30 / 35 / 40 %) ...
	&"upgrade/long_range_slow": 0.2,
	&"upgrade/long_range_slow_l2": 0.35 / 1.5,
	&"upgrade/long_range_slow_l3": 0.4 / 1.5,
	## ... for this long, s (2 / 2 / 2.5: long_range/slow_sec).
	&"long_range/slow_sec_l3": 2.5,
	## −5 / −5 / −6 % a shot.
	&"upgrade/bolt": 1.0 - 0.05 / 1.5,
	&"upgrade/bolt_l3": 1.0 - 0.06 / 1.5,
	## −40 / −46 / −50 %.
	&"upgrade/cover": 1.0 - 0.4 / 1.5,
	&"upgrade/cover_l2": 1.0 - 0.46 / 1.5,
	&"upgrade/cover_l3": 1.0 - 0.5 / 1.5,
	## «Пристрелка» (run/zeroing.gd): +5 / +8 / +16 % a shot.
	&"upgrade/zeroing": 0.05 / 1.5,
	&"upgrade/zeroing_l2": 0.08 / 1.5,
	&"upgrade/zeroing_l3": 0.16 / 1.5,
	## «Конденсатор»: its charges (1 / 1 / 2) and how fast one fills (half / whole / whole:
	## clip/spare_rate).
	&"clip/charges": 1.0,
	&"clip/charges_l3": 2.0,
	&"clip/spare_rate_l2": 1.0,
	## «Барабанная дробь»: up to 3 / 4 / 4 in a row, back to none after 8 / 8 / 10 s.
	&"bolt/stacks_l2": 4.0,
	&"bolt/reset_sec_l3": 10.0,
	## «Отдача»: 2 / 2.5 / 3 m, 8 / 10 / 12 m/s.
	&"recoil/radius_l2": 2.5,
	&"recoil/radius_l3": 3.0,
	&"recoil/speed_l2": 10.0,
	&"recoil/speed_l3": 12.0,
	## «Периметр»: the nearest enemy past 4 / 4 / 3.5 m (a stunned one counts none).
	&"cover/distance_l3": 3.5,
	## §8яу.15: ×0.9.
	&"belt/reload": 0.9,
	## Under the wheel the roulette on F stands: the wheel's wait × this - it clicks twice as
	## often (`drum/wheel_min`, `drum/wheel_max`).
	&"belt/wheel_wait": 0.5,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"upgrade/tsiatim": Knob.CARD_DOWN, &"upgrade/recuperator": Knob.CARD_ADD,
	&"upgrade/caliber": Knob.CARD_ADD, &"upgrade/long_range": Knob.CARD_ADD, &"upgrade/long_range_slow": Knob.CARD_ADD,
	&"upgrade/bolt": Knob.CARD_DOWN, &"upgrade/cover": Knob.CARD_DOWN, &"upgrade/zeroing": Knob.CARD_ADD,
}
## «Барабанная дробь», «Периметр»: their factor (upgrade/<id> at the card's level, by the
## power) laid on ShooterEffects' knob, which it reads in the fight.
const FACTORS: Dictionary[StringName, StringName] = {&"bolt": ShooterEffects.BOLT_CUT, &"cover": ShooterEffects.COVER_TAKEN}
## Its cards' systems' knobs at a level, laid on them (SET) by the card at its level.
const LEVELED: Dictionary[StringName, Array] = {
	&"bolt": [&"bolt/stacks", &"bolt/reset_sec"], &"recoil": [&"recoil/radius", &"recoil/speed"],
	&"cover": [&"cover/distance"], &"clip": [&"clip/spare_rate"], &"long_range": [&"long_range/slow_sec"],
}


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


## The card's line by its knobs at its level (`at`; the catalog's word for word: at power
## 1.5 its «в игре», at 1 its «сила 1»).
func line(id: StringName, at: Dictionary) -> String:
	match id:
		&"tsiatim":
			return "Перезарядка барабана −%d%%." % Strings.percent(1.0 - Upgrades.powered(&"upgrade/tsiatim", at))
		&"recuperator":
			return "Каждый попавший взмах кулака снимает с перезарядки барабана ещё %s с." % Strings.decimal(Upgrades.powered(&"upgrade/recuperator", at))
		&"caliber":
			return "Урон выстрелов барабана +%d%%." % Strings.percent(Upgrades.powered(&"upgrade/caliber", at))
		&"clip":
			var charges := roundi(Upgrades.leveled(&"clip/charges", at, &"clip"))
			var slow := Upgrades.leveled(&"clip/spare_rate", at, &"clip") < 1.0 - Upgrades.EPS
			return "+%d %s барабана: %s выстрела подряд.%s" % [charges, "заряд" if charges == 1 else "заряда",
				"два" if charges <= 1 else "три", " Запасной копится вдвое дольше." if slow else ""]
		&"long_range":
			return "Выстрелы барабана бьют на %d%% дальше и шире. Задетые выстрелом замедлены на %d%% на %s с." % [Strings.percent(Upgrades.powered(&"upgrade/long_range", at)),
				Strings.percent(Upgrades.powered(&"upgrade/long_range_slow", at)), Strings.decimal(Upgrades.leveled(&"long_range/slow_sec", at, &"long_range"))]
		&"bolt":
			return "Каждый выстрел подряд — перезарядка −%d%%, до %d раз. %s с без выстрела — сброс." % [
				Strings.percent(1.0 - Upgrades.powered(&"upgrade/bolt", at)), roundi(Upgrades.leveled(&"bolt/stacks", at, &"bolt")),
				Strings.decimal(Upgrades.leveled(&"bolt/reset_sec", at, &"bolt"))]
		&"recoil":
			return "Выстрел отталкивает всех в %s м от героя." % Strings.decimal(Upgrades.leveled(&"recoil/radius", at, &"recoil"))
		&"cover":
			return "Пока в %s м нет врагов, входящий урон −%d%%. Оглушённые не в счёт." % [
				Strings.decimal(Upgrades.leveled(&"cover/distance", at, &"cover")), Strings.percent(1.0 - Upgrades.powered(&"upgrade/cover", at))]
		&"zeroing":
			return "Каждый выстрел прибавляет %d%% к шансу крита выстрела. Крит — двойной урон, и счёт сначала." % Strings.percent(Upgrades.powered(&"upgrade/zeroing", at))
		&"belt":
			# The wheel's clicks come oftener (the wheel holds F's chamber).
			return "Перезарядка барабана −%d%%. Вертушка щёлкает %s чаще." % [
				Strings.percent(1.0 - Upgrades.tuned(&"belt/reload")),
				times_word(1.0 / maxf(Upgrades.tuned(&"belt/wheel_wait"), 0.01))]
	return ""


## «вдвое», «в 3 раза», «в 1,5 раза» - `times` as a card says it.
static func times_word(times: float) -> String:
	return "вдвое" if is_equal_approx(times, 2.0) else "в %s раза" % Strings.decimal(snappedf(times, 0.1))


## Its cards' modifiers (Upgrades.apply's `add`), read at the levels of `taken`: «Циатим-46» on the drum's recharge
## (never under its floor, Upgrades.drum_factor), «Накал Корчатова» and «Дальнобой» on the modules' scales, the
## factors, «Конденсатор»'s charges; «Лента» (the rung) the drum's recharge (§8яу.15; with «Рулетка» the
## recharges multiply).
func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, &"tsiatim"):
		add.call(Upgrades.DRUM_KEY, Tuning.Op.MUL, Upgrades.drum_factor(Upgrades.level_in(taken, &"tsiatim")))
	if holds(taken, &"caliber"):
		add.call(ShooterEffects.DAMAGE_KEY, Tuning.Op.ADD, Upgrades.powered(&"upgrade/caliber", taken))
	if holds(taken, &"long_range"):
		add.call(ShooterEffects.REACH_KEY, Tuning.Op.ADD, Upgrades.powered(&"upgrade/long_range", taken))
		add.call(&"long_range/slow", Tuning.Op.SET, Upgrades.powered(&"upgrade/long_range_slow", taken))
	for id: StringName in FACTORS:
		if holds(taken, id):
			add.call(FACTORS[id], Tuning.Op.SET, Upgrades.powered(StringName("upgrade/" + String(id)), taken))
	for id: StringName in LEVELED:
		if holds(taken, id):
			for key: StringName in LEVELED[id]:
				add.call(key, Tuning.Op.SET, Upgrades.leveled(key, taken, id))
	if holds(taken, &"clip"):
		add.call(&"clip/spare", Tuning.Op.SET, float(roundi(Upgrades.leveled(&"clip/charges", taken, &"clip"))))
	if holds(taken, &"belt"):
		add.call(&"drum/cooldown", Tuning.Op.MUL, maxf(Upgrades.tuned(&"belt/reload"), 0.0))
		# Under the wheel its clicks come belt/wheel_wait as long apart (none without it).
		for key: StringName in [&"drum/wheel_min", &"drum/wheel_max"]:
			add.call(key, Tuning.Op.MUL, maxf(Upgrades.tuned(&"belt/wheel_wait"), 0.01))
