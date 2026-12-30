## The agile style's cards (rules §8б.16, §8яо.4-5, §8яс.11, docs/catalog.md): the first step's and step 2's; a
## CardTable. A card's line is the catalog's in the game, its numbers the knobs'.
## The rung ("rung": true) is never offered: it comes on the stairs after the run's first boss. The dash's three
## («Хронослед», «Жёсткая посадка», «Кинетик») act in dash_upgrades.gd, which asks the run whether it holds them.
extends CardTable

const DASH_UPS := preload("res://run/dash_upgrades.gd")

const ROWS: Array[Dictionary] = [
	{"id": &"synapse", "says": [&"dash_charges", &"dash_recharge"], "gives": [BuildWords.DASH], "style": &"agile", "catalog": 4, "cap": &"dash", "beyond": &"upgrade/synapse_cooldown"},
	{"id": &"reflex", "says": [&"fist_pace", &"strike_every"], "style": &"agile", "catalog": 5},
	{"id": &"tupolin", "says": [&"dash_length", &"dash_ram"], "takes": [BuildWords.DASH], "style": &"agile", "catalog": 7},
	{"id": &"chronotrail", "takes": [BuildWords.DASH], "style": &"agile", "catalog": 16},
	{"id": &"hard_landing", "says": [&"dash_landing"], "takes": [BuildWords.DASH], "style": &"agile", "catalog": 17},
	{"id": &"keen_eye", "says": [&"crit_chance"], "gives": [BuildWords.CRIT], "style": &"agile", "verb": true},
	{"id": &"opening", "gives": [BuildWords.CRIT], "takes": [BuildWords.DASH], "style": &"agile", "verb": true},
	{"id": &"dodge", "gives": [BuildWords.CRIT], "takes": [BuildWords.WEAK], "style": &"agile"},
	{"id": &"kinetic", "gives": [BuildWords.WALL], "takes": [BuildWords.DASH], "style": &"agile"},
	{"id": &"second_wind", "takes": [BuildWords.CRIT], "style": &"agile", "rung": true},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column; the first step's: the game's number at 1.5 ÷ 1.5 by
## the gain); KNOB_TRAITS: how the power grows each (a whole one - charges, blows - none, or WHOLE).
## «Синапс»: the dash's charges more: +1 / +2 / +2 (whole: not grown by the power), at 3 its recharge × this (−25 %);
## «Рефлекс Палова»: the attack's speed, the series' and the strong strike's (AttackSpeed), × this: +30 / +55 / +75 %;
## «Туполинский разгон»: the dash longer (+50 / +75 / +75 %), and (§8яс) it hits all on its way for this share of a
## fist's blow: 25 / 30 / 35 % in the game;
## «Хронослед» (dash_upgrades.gd): its hurt a second at the default power (10 / 15 / 20), its strip's seconds
## (3 / 3 / 4), the enemies' slow in it (none / 20 / 30 %), at 3 the enemies' shots slowed in it too;
## «Жёсткая посадка»: its share of a fist (100 / 140 / 180 %), its radius (3 / 3 / 3.5 m), its stun at 3
## (the floor cracks: 0.5 s); their level 1 is dash_upgrades.gd's.
## «Глазомер»: its share of a crit's chance (Crit: crit/chance, the sources add up to
## crit/chance_max): 20 / 30 / 40 % in the game;
## «Выпад»: the blows after a dash that crit for sure (1 / 2 / 2; StyleEffects:
## style/lunge_blows), style/lunge_every times this (1 / 1 / 0.75: 2 s, 1.5 s at 3);
## «Уклон» (`dodge`, design «Общие механики»): the first blows on a weakened enemy, each
## stretch of it, crit for sure (1 / 2 / 3; Crit: crit/held_blows, outside crit/chance_max);
## «Кинетик» (dash_upgrades.gd): its wave's radius (2.5 / 3 / 3.5 m) and damage (10 / 15 / 20), not grown by the
## power; their level 1 is dash_upgrades.gd's;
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
	&"chronotrail/slow_l2": 0.2,
	&"chronotrail/slow_l3": 0.3,
	&"chronotrail/shots_l3": 1.0,
	&"hard_landing/share_l2": 1.4,
	&"hard_landing/share_l3": 1.8,
	&"hard_landing/radius_l3": 3.5,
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
	&"aug/kinetic/radius_l2": 3.0,
	&"aug/kinetic/radius_l3": 3.5,
	&"aug/kinetic/damage_l2": 15.0,
	&"aug/kinetic/damage_l3": 20.0,
	&"upgrade/second_wind": 2.5,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"upgrade/reflex": Knob.CARD_UP,
	&"upgrade/tupolin": Knob.CARD_UP,
	&"upgrade/tupolin_hit": Knob.CARD_ADD,
	&"upgrade/keen_eye": Knob.CARD_ADD,
}
## The dash's three's numbers by level, laid on dash_upgrades.gd's knobs (SET).
const LEVELED: Dictionary[StringName, Array] = {
	&"chronotrail": [&"chronotrail/dps", &"chronotrail/sec", &"chronotrail/slow", &"chronotrail/shots"],
	&"hard_landing": [&"hard_landing/share", &"hard_landing/radius", &"hard_landing/stun"],
	&"kinetic": [&"aug/kinetic/radius", &"aug/kinetic/damage"],
}


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


## The numbers in the card's line (UPGRADE_<ID>_LINE), by its knobs at its level (`at`).
func _numbers(id: StringName, at: Dictionary) -> Dictionary:
	match id:
		&"synapse":
			return {"charges": roundi(Upgrades.leveled(&"upgrade/synapse", at)), "cut": Strings.percent(1.0 - Upgrades.leveled(&"upgrade/synapse_cooldown", at))}
		&"reflex":
			return {"more": Strings.percent(Upgrades.powered(&"upgrade/reflex", at) - 1.0)}
		&"tupolin":
			return {"longer": Strings.percent(Upgrades.powered(&"upgrade/tupolin", at) - 1.0), "share": Strings.percent(Upgrades.powered(&"upgrade/tupolin_hit", at))}
		&"chronotrail":
			return {"sec": Upgrades.leveled(&"chronotrail/sec", at, &"chronotrail"), "damage": roundi(Upgrades.leveled(&"chronotrail/dps", at, &"chronotrail") * DASH_UPS.power_share()),
				"slow": Strings.percent(Upgrades.leveled(&"chronotrail/slow", at, &"chronotrail"))}
		&"hard_landing":
			return {"radius": Upgrades.leveled(&"hard_landing/radius", at, &"hard_landing"), "share": Strings.percent(Upgrades.leveled(&"hard_landing/share", at, &"hard_landing") * DASH_UPS.power_share()),
				"stun": Upgrades.leveled(&"hard_landing/stun", at, &"hard_landing")}
		&"keen_eye":
			return {"more": Strings.percent(Upgrades.powered(&"upgrade/keen_eye", at))}
		&"opening":
			var every := Tuning.base(&"style/lunge_every", 2.0) * maxf(Upgrades.leveled(&"upgrade/opening_every", at), 0.0)
			return {"blows": roundi(Upgrades.leveled(&"upgrade/opening_blows", at)), "every": snappedf(every, 0.1)}
		&"dodge":
			return {"blows": roundi(Upgrades.leveled(&"upgrade/dodge_blows", at))}
		&"kinetic":
			return {"radius": Upgrades.leveled(&"aug/kinetic/radius", at, &"kinetic"), "damage": roundi(Upgrades.leveled(&"aug/kinetic/damage", at, &"kinetic"))}
		&"second_wind":
			return {"times": Upgrades.tuned(&"upgrade/second_wind"), "before": Tuning.base(&"crit/mult", Crit.TUNING[&"crit/mult"])}
	return {}


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value), read at the levels of `taken`: the
## dash's, the attack's speed, the dash's three's numbers, the crit's (Crit: «Глазомер», «Уклон»), «Выпад»'s switch
## (StyleEffects).
func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, &"synapse"):
		add.call(&"player/dash_charges", Tuning.Op.ADD, Upgrades.leveled(&"upgrade/synapse", taken))
		var cooldown := Upgrades.leveled(&"upgrade/synapse_cooldown", taken)
		if not is_equal_approx(cooldown, 1.0):
			add.call(&"player/dash_cooldown", Tuning.Op.MUL, maxf(cooldown, 0.0))
	if holds(taken, &"reflex"):
		AttackSpeed.lay(add, Upgrades.powered(&"upgrade/reflex", taken))
	if holds(taken, &"tupolin"):
		add.call(&"player/dash_speed", Tuning.Op.MUL, Upgrades.powered(&"upgrade/tupolin", taken))
		# §8яс.11: and it strikes those on its way (dash_upgrades.gd).
		add.call(&"tupolin/hit", Tuning.Op.SET, Upgrades.powered(&"upgrade/tupolin_hit", taken))
	# §8яо.4-5: the dash's three - their numbers at the level (dash_upgrades.gd asks the run whether they are held).
	Upgrades.lay_leveled(LEVELED, taken, add)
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
