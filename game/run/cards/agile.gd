## The agile style's cards (rules §8б.16, §8яо.4-5, §8яс.11, docs/catalog.md): the first step's and step 2's; a
## CardTable. A row's text is the catalog's line in the game, word for word, till line() builds it from the knobs.
## The rung ("rung": true) is never offered: it comes on the stairs after the run's first boss. The dash's two
## («Хронослед», «Жёсткая посадка») act in dash_upgrades.gd, which asks the run whether it holds them.
extends CardTable

const DASH_UPS := preload("res://run/dash_upgrades.gd")

const ROWS: Array[Dictionary] = [
	{"id": &"synapse", "title": "Синапс", "style": &"agile", "catalog": 4},
	{"id": &"reflex", "title": "Рефлекс Палова", "style": &"agile", "catalog": 5},
	{"id": &"tupolin", "title": "Туполинский разгон", "style": &"agile", "catalog": 7},
	{"id": &"chronotrail", "title": "Хронослед", "style": &"agile", "catalog": 16},
	{"id": &"hard_landing", "title": "Жёсткая посадка", "style": &"agile", "catalog": 17},
	{"id": &"keen_eye", "title": "Глазомер", "style": &"agile", "verb": true,
		"text": "Шанс крита +20%. Крит — двойной урон."},
	{"id": &"opening", "title": "Выпад", "style": &"agile", "verb": true,
		"text": "Первый удар после рывка — крит, не чаще раза в 2 с."},
	{"id": &"dodge", "title": "Уклон", "style": &"agile",
		"text": "Первый удар по оглушённому или замедленному врагу — крит."},
	{"id": &"second_wind", "title": "Болевая точка", "style": &"agile", "rung": true,
		"text": "Крит — тройной урон вместо двойного."},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column; the first step's: the game's number at 1.5 ÷ 1.5 by
## the gain); KNOB_TRAITS: how the power grows each (a whole one - charges, blows - none, or WHOLE).
## «Синапс»: the dash's charges more: +1 / +2 / +2 (whole: not grown by the power), at 3 its recharge × this (−25 %);
## «Рефлекс Палова»: fists/interval and fists/finisher_recovery divided by this: +30 / +55 / +75 %;
## «Туполинский разгон»: the dash longer (+50 / +75 / +75 %), and (§8яс) it hits all on its way for this share of a
## fist's blow: 25 / 30 / 35 % in the game;
## «Хронослед» (dash_upgrades.gd): its hurt a second at the default power (10 / 15 / 20), its strip's seconds
## (3 / 3 / 4), the enemies' slow in it (none / 30 / 50 %), at 3 the enemies' shots slowed in it too;
## «Жёсткая посадка»: its share of a fist (a third / a half / a half), its radius (2.5 / 2.5 / 3 m), its stun at 3
## (the floor cracks: 0.5 s); their level 1 is dash_upgrades.gd's.
## «Глазомер»: its share of a crit's chance (Crit: crit/chance, the sources add up to
## crit/chance_max): 20 / 30 / 40 % in the game;
## «Выпад»: the blows after a dash that crit for sure (1 / 2 / 2; StyleEffects:
## style/lunge_blows), style/lunge_every times this (1 / 1 / 0.75: 2 s, 1.5 s at 3);
## «Уклон» (`dodge`, design «Общие механики»): the first blows on a stunned or slowed enemy, each
## stretch of it, crit for sure (1 / 2 / 3; Crit: crit/held_blows, outside crit/chance_max);
## «Болевая точка»: a crit's multiplier (the rung: no power).
const TUNING: Dictionary[StringName, float] = {
	&"upgrade/synapse": 1.0,
	&"upgrade/synapse_l2": 2.0,
	&"upgrade/synapse_cooldown": 1.0,
	&"upgrade/synapse_cooldown_l3": 0.75,
	&"upgrade/reflex": 1.2,
	&"upgrade/reflex_l2": 1.0 + 0.55 / 1.5,
	&"upgrade/reflex_l3": 1.5,
	&"upgrade/tupolin": 1.0 + 0.5 / 1.5,
	&"upgrade/tupolin_l2": 1.5,
	&"upgrade/tupolin_hit": 0.25 / 1.5,
	&"upgrade/tupolin_hit_l2": 0.3 / 1.5,
	&"upgrade/tupolin_hit_l3": 0.35 / 1.5,
	&"chronotrail/dps_l2": 15.0,
	&"chronotrail/dps_l3": 20.0,
	&"chronotrail/sec_l3": 4.0,
	&"chronotrail/slow_l2": 0.3,
	&"chronotrail/slow_l3": 0.5,
	&"chronotrail/shots_l3": 1.0,
	&"hard_landing/share_l2": 0.5,
	&"hard_landing/radius_l3": 3.0,
	&"hard_landing/stun_l3": 0.5,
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
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"upgrade/reflex": Knob.CARD_UP,
	&"upgrade/tupolin": Knob.CARD_UP,
	&"upgrade/tupolin_hit": Knob.CARD_ADD,
	&"upgrade/keen_eye": Knob.CARD_ADD,
}
## The dash's two's numbers by level, laid on dash_upgrades.gd's knobs (SET).
const LEVELED: Dictionary[StringName, Array] = {
	&"chronotrail": [&"chronotrail/dps", &"chronotrail/sec", &"chronotrail/slow", &"chronotrail/shots"],
	&"hard_landing": [&"hard_landing/share", &"hard_landing/radius", &"hard_landing/stun"],
}


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


## The card's line by its knobs at its level (`at`; "": the row's text - StyleCards.line).
func line(id: StringName, at: Dictionary) -> String:
	match id:
		&"synapse":
			var charges := roundi(Upgrades.leveled(&"upgrade/synapse", at))
			var cut := 1.0 - Upgrades.leveled(&"upgrade/synapse_cooldown", at)
			return "+%d %s рывка.%s" % [charges, "заряд" if charges == 1 else "заряда", " Перезарядка рывка −%d%%." % Strings.percent(cut) if cut > Upgrades.EPS else ""]
		&"reflex":
			return "Кулак бьёт на %d%% чаще." % Strings.percent(Upgrades.powered(&"upgrade/reflex", at) - 1.0)
		&"tupolin":
			var longer := Upgrades.powered(&"upgrade/tupolin", at) - 1.0
			return "Рывок на %d%% длиннее и бьёт всех на пути: %d%% урона кулака." % [Strings.percent(longer), Strings.percent(Upgrades.powered(&"upgrade/tupolin_hit", at))]
		&"chronotrail":
			var slow := Upgrades.leveled(&"chronotrail/slow", at, &"chronotrail")
			return "Рывок оставляет след на %s с: враги в нём получают %d урона в секунду%s." % [
				Strings.decimal(Upgrades.leveled(&"chronotrail/sec", at, &"chronotrail")), roundi(Upgrades.leveled(&"chronotrail/dps", at, &"chronotrail") * DASH_UPS.power_share()),
				" и замедлены на %d%%" % Strings.percent(slow) if slow > Upgrades.EPS else ""]
		&"hard_landing":
			var share := Upgrades.leveled(&"hard_landing/share", at, &"hard_landing") * DASH_UPS.power_share()
			var part := "половина" if is_equal_approx(share, 0.5) else ("треть" if absf(share - 1.0 / 3.0) < 0.005 else "%d%%" % Strings.percent(share))
			var stun := Upgrades.leveled(&"hard_landing/stun", at, &"hard_landing")
			return "В конце рывка удар вокруг на %s м: %s урона кулака и отброс.%s" % [
				Strings.decimal(Upgrades.leveled(&"hard_landing/radius", at, &"hard_landing")), part, " Пол трескается: оглушение %s с." % Strings.decimal(stun) if stun > Upgrades.EPS else ""]
		&"keen_eye":
			return "Шанс крита +%d%%. Крит — двойной урон." % roundi(snappedf(Upgrades.powered(&"upgrade/keen_eye", at) * 100.0, 0.001))
		&"opening":
			var blows := roundi(Upgrades.leveled(&"upgrade/opening_blows", at))
			var every := Tuning.base(&"style/lunge_every", 2.0) * maxf(Upgrades.leveled(&"upgrade/opening_every", at), 0.0)
			return "%s после рывка — крит, не чаще раза в %s с." % ["Первый удар" if blows <= 1 else "Первые %d удара" % blows, Strings.decimal(every, 0.1)]
		&"dodge":
			var held := roundi(Upgrades.leveled(&"upgrade/dodge_blows", at))
			return "%s по оглушённому или замедленному врагу — крит." % ["Первый удар" if held <= 1 else "Первые %d удара" % held]
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value), read at the levels of `taken`: the
## dash's, the fists' tempo, the dash's two's numbers, the crit's (Crit: «Глазомер», «Уклон»), «Выпад»'s switch
## (StyleEffects).
func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, &"synapse"):
		add.call(&"player/dash_charges", Tuning.Op.ADD, Upgrades.leveled(&"upgrade/synapse", taken))
		var cooldown := Upgrades.leveled(&"upgrade/synapse_cooldown", taken)
		if not is_equal_approx(cooldown, 1.0):
			add.call(&"player/dash_cooldown", Tuning.Op.MUL, maxf(cooldown, 0.0))
	if holds(taken, &"reflex"):
		var tempo := maxf(Upgrades.powered(&"upgrade/reflex", taken), Upgrades.EPS)
		add.call(&"fists/interval", Tuning.Op.MUL, 1.0 / tempo)
		add.call(&"fists/finisher_recovery", Tuning.Op.MUL, 1.0 / tempo)
	if holds(taken, &"tupolin"):
		add.call(&"player/dash_speed", Tuning.Op.MUL, Upgrades.powered(&"upgrade/tupolin", taken))
		# §8яс.11: and it strikes those on its way (dash_upgrades.gd).
		add.call(&"tupolin/hit", Tuning.Op.SET, Upgrades.powered(&"upgrade/tupolin_hit", taken))
	# §8яо.4-5: the dash's two - their numbers at the level (dash_upgrades.gd asks the run whether they are held).
	for id: StringName in LEVELED:
		if holds(taken, id):
			for key: StringName in LEVELED[id]:
				add.call(key, Tuning.Op.SET, Upgrades.leveled(key, taken, id))
	if holds(taken, &"keen_eye"):
		add.call(&"crit/chance", Tuning.Op.ADD, Upgrades.powered(&"upgrade/keen_eye", taken))
	if holds(taken, &"opening"):
		add.call(&"style/lunge", Tuning.Op.SET, 1.0)
		add.call(&"style/lunge_blows", Tuning.Op.SET, Upgrades.leveled(&"upgrade/opening_blows", taken))
		var every := Upgrades.leveled(&"upgrade/opening_every", taken)
		if not is_equal_approx(every, 1.0):
			add.call(&"style/lunge_every", Tuning.Op.MUL, maxf(every, 0.0))
	if holds(taken, &"dodge"):
		add.call(&"crit/held_blows", Tuning.Op.SET, Upgrades.leveled(&"upgrade/dodge_blows", taken))
	if holds(taken, &"second_wind"):
		add.call(&"crit/mult", Tuning.Op.SET, Upgrades.tuned(&"upgrade/second_wind"))
