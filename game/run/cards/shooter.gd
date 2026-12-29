## The shooter's cards (rules §8б.16, §8яс.11, docs/catalog.md): the first step's and step 2's; a CardTable.
## The rung ("rung": true) is never offered: it comes on the stairs after the run's first boss.
## A system's knob at a level (clip/charges, bolt/stacks, recoil/radius ...) is laid on it (SET) by the card; a card
## whose effect is a behaviour (bolt, recoil, cover, doubler, ricochet, belt) ShooterEffects asks the run about,
## «Пристрелка» run/zeroing.gd. «Рекуператор» lays no knob: the director cuts the drum's recharge by its number.
extends CardTable

const ROWS: Array[Dictionary] = [
	{"id": &"tsiatim", "says": [&"recharge"], "style": &"shooter", "catalog": 10, "verb": true, "cap": &"drum"},
	{"id": &"recuperator", "says": [&"swing_cut"], "style": &"shooter", "catalog": 11},
	{"id": &"caliber", "says": [&"chamber_damage"], "style": &"shooter"},
	{"id": &"clip", "says": [&"drum_charges"], "style": &"shooter", "verb": true},
	{"id": &"long_range", "says": [&"chamber_size"], "gives": [BuildWords.WEAK], "style": &"shooter"},
	{"id": &"bolt", "says": [&"recharge_row"], "style": &"shooter"},
	{"id": &"recoil", "gives": [BuildWords.WALL], "style": &"shooter"},
	{"id": &"cover", "style": &"shooter", "shelved": true},
	{"id": &"zeroing", "style": &"shooter"},
	# Its repeat of a flight would come unasked (§8яяг).
	{"id": &"doubler", "says": [&"chamber_repeat"], "style": &"shooter", "no_flight": true},
	{"id": &"ricochet", "says": [&"chamber_ricochet"], "takes": [BuildWords.KILL], "style": &"shooter"},
	{"id": &"belt", "says": [&"recharge"], "style": &"shooter", "rung": true},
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
	## «Отдача»: 2 / 2.5 / 3 m, 12 / 13 / 14 m/s.
	&"recoil/radius_l2": 2.5,
	&"recoil/radius_l3": 3.0,
	&"recoil/speed_l2": 13.0,
	&"recoil/speed_l3": 14.0,
	## «Периметр»: the nearest enemy past 4 / 4 / 3.5 m (a stunned one counts none).
	&"cover/distance_l3": 3.5,
	## «Дублёр»: every 4th / 3rd / 3rd shot, 50 / 50 / 75 %.
	&"doubler/every_l2": 3.0,
	&"doubler/scale_l3": 0.75,
	## «Рикошет»: 50 / 60 / 75 %, 5 / 6 / 7 m.
	&"ricochet/scale_l2": 0.6,
	&"ricochet/scale_l3": 0.75,
	&"ricochet/radius_l2": 6.0,
	&"ricochet/radius_l3": 7.0,
	## «Пулемётная лента» (§8яяг): the drum's recharge × this.
	&"belt/reload": 0.8,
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
	&"doubler": [&"doubler/every", &"doubler/scale"], &"ricochet": [&"ricochet/scale", &"ricochet/radius"],
}


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


## The numbers in the card's line (UPGRADE_<ID>_LINE), by its knobs at its level (`at`).
func _numbers(id: StringName, at: Dictionary) -> Dictionary:
	match id:
		&"tsiatim":
			return {"cut": Strings.percent(1.0 - Upgrades.powered(&"upgrade/tsiatim", at))}
		&"recuperator":
			return {"sec": Upgrades.powered(&"upgrade/recuperator", at)}
		&"caliber":
			return {"more": Strings.percent(Upgrades.powered(&"upgrade/caliber", at))}
		&"clip":
			var charges := roundi(Upgrades.leveled(&"clip/charges", at, &"clip"))
			var slow := Upgrades.leveled(&"clip/spare_rate", at, &"clip") < 1.0 - Upgrades.EPS
			return {"charges": charges, "shots": charges + 1, "slow": 1 if slow else 0}
		&"long_range":
			return {"more": Strings.percent(Upgrades.powered(&"upgrade/long_range", at)), "slow": Strings.percent(Upgrades.powered(&"upgrade/long_range_slow", at)),
				"sec": Upgrades.leveled(&"long_range/slow_sec", at, &"long_range")}
		&"bolt":
			return {"cut": Strings.percent(1.0 - Upgrades.powered(&"upgrade/bolt", at)), "shots": roundi(Upgrades.leveled(&"bolt/stacks", at, &"bolt")),
				"sec": Upgrades.leveled(&"bolt/reset_sec", at, &"bolt")}
		&"recoil":
			return {"radius": Upgrades.leveled(&"recoil/radius", at, &"recoil")}
		&"cover":
			return {"radius": Upgrades.leveled(&"cover/distance", at, &"cover"), "cut": Strings.percent(1.0 - Upgrades.powered(&"upgrade/cover", at))}
		&"zeroing":
			return {"more": Strings.percent(Upgrades.powered(&"upgrade/zeroing", at))}
		&"doubler":
			return {"every": roundi(Upgrades.leveled(&"doubler/every", at, &"doubler")), "scale": Strings.percent(Upgrades.leveled(&"doubler/scale", at, &"doubler"))}
		&"ricochet":
			return {"scale": Strings.percent(Upgrades.leveled(&"ricochet/scale", at, &"ricochet")), "radius": Upgrades.leveled(&"ricochet/radius", at, &"ricochet")}
		&"belt":
			return {"cut": Strings.percent(1.0 - Upgrades.tuned(&"belt/reload"))}
	return {}


## «Рекуператор»: the seconds more a swing that touched anyone takes off the drum's recharge; 0 with no such card.
static func swing_cut(taken: Dictionary) -> float:
	return Upgrades.powered(&"upgrade/recuperator", taken) if holds(taken, &"recuperator") else 0.0


## Its cards' modifiers (Upgrades.apply's `add`), read at the levels of `taken`: «Циатим-46» on the drum's recharge
## (never under its floor, Upgrades.drum_factor), «Накал Корчатова» and «Дальнобой» on the modules' scales, the
## factors, «Конденсатор»'s charges; «Лента» (the rung) the drum's recharge (§8яу.15; with «Рулетка» the
## recharges multiply).
func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, &"tsiatim"):
		add.call(DrumController.CARDS_SHARE, Tuning.Op.MUL, Upgrades.drum_factor(Upgrades.level_in(taken, &"tsiatim")))
	if holds(taken, &"caliber"):
		add.call(ShooterEffects.DAMAGE_KEY, Tuning.Op.ADD, Upgrades.powered(&"upgrade/caliber", taken))
	if holds(taken, &"long_range"):
		add.call(ShooterEffects.REACH_KEY, Tuning.Op.ADD, Upgrades.powered(&"upgrade/long_range", taken))
		add.call(&"long_range/slow", Tuning.Op.SET, Upgrades.powered(&"upgrade/long_range_slow", taken))
	for id: StringName in FACTORS:
		if holds(taken, id):
			add.call(FACTORS[id], Tuning.Op.SET, Upgrades.powered(StringName("upgrade/" + String(id)), taken))
	Upgrades.lay_leveled(LEVELED, taken, add)
	if holds(taken, &"clip"):
		add.call(&"clip/spare", Tuning.Op.SET, float(roundi(Upgrades.leveled(&"clip/charges", taken, &"clip"))))
	if holds(taken, &"belt"):
		add.call(DrumController.CARDS_SHARE, Tuning.Op.MUL, maxf(Upgrades.tuned(&"belt/reload"), 0.0))
