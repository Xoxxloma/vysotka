## The heavyweight's cards (rules §8б.16, §8яс.11, docs/catalog.md): the first step's and step 2's; a CardTable.
## The rung ("rung": true) is never offered: it comes on the stairs after the run's first boss.
## The effects live in their systems, which read the knobs apply() lays (0 off).
extends CardTable

# «Торсион» (§8яс.11а) - Strike's gain of the blow by the time since the last one (`strike/torsion`,
#   `strike/torsion_sec`); on a stunned one the blow × `strike/torsion_stunned`;
# «Молот» - Strike's ring round the hero (`strike/hammer`, `strike/hammer_radius`);
# «Ответка» - Fists' blows after a hit on the hero (`fists/payback`, `fists/payback_blows`);
# «Неваляшка» - the hero's Tumbler (player/tumbler.gd, `player/tumbler`, `player/tumbler_still`,
#   `player/tumbler_taken`, `player/tumbler_radius`, `player/tumbler_slow`): while he stands the enemies near are
#   slowed;
# «Тяжёлая рука» - the third punch's damage and push (`fists/heavy_hand`, `fists/heavy_hand_push`;
#   the strike out of a dash keeps its own); «Разгон» raises the same `fists/heavy_hand`;
# «Чапаев», «Утилизатор», «Пятилетка» - run/shove_cards.gd, which asks the run whether it holds them.
const ROWS: Array[Dictionary] = [
	{"id": &"karepin", "says": [&"fist_damage", &"strike_damage"], "style": &"heavy", "catalog": 2, "cap": &"punch"},
	{"id": &"windup", "says": [&"third_damage", &"third_pause"], "style": &"heavy", "catalog": 8},
	{"id": &"hydraulics", "says": [&"wall_slam", &"strike_push"], "gives": [BuildWords.WALL], "style": &"heavy", "catalog": 9},
	{"id": &"damper", "says": [&"damage_taken"], "style": &"heavy", "catalog": 12},
	{"id": &"torsion", "says": [&"strike_rested"], "takes": [BuildWords.STRIKE], "style": &"heavy", "verb": true},
	{"id": &"hammer", "says": [&"strike_ring"], "takes": [BuildWords.STRIKE], "style": &"heavy", "verb": true},
	{"id": &"payback", "style": &"heavy", "shelved": true},
	{"id": &"tumbler", "style": &"heavy", "shelved": true},
	{"id": &"chapaev", "takes": [BuildWords.WALL], "style": &"heavy"},
	{"id": &"utilizer", "takes": [BuildWords.KILL, BuildWords.WALL], "style": &"heavy"},
	{"id": &"five_year", "takes": [BuildWords.WALL], "style": &"heavy"},
	{"id": &"heavy_hand", "says": [&"third_damage", &"third_push"], "gives": [BuildWords.WALL], "style": &"heavy", "rung": true},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column; the first step's: the game's number at 1.5 ÷ 1.5 by
## the gain); KNOB_TRAITS: how the power grows each (a whole one - charges, blows, seconds, metres - none, or WHOLE).
const TUNING: Dictionary[StringName, float] = {
	## «Карепин»: added to fists/damage_scale: +23 / +45 / +68 %.
	&"upgrade/karepin": 0.15,
	&"upgrade/karepin_l2": 0.3,
	&"upgrade/karepin_l3": 0.45,
	## «Разгон» (§8яс): the recovery after the third blow of a series times this:
	## −55 / −70 / −80 % in the game (not the strong strike's windup: offered with the grab too).
	&"upgrade/windup_recovery": 1.0 - 0.55 / 1.5,
	&"upgrade/windup_recovery_l2": 1.0 - 0.7 / 1.5,
	&"upgrade/windup_recovery_l3": 1.0 - 0.8 / 1.5,
	## ... and the third blow's damage times this: +50 / +75 / +100 %.
	&"upgrade/windup_damage": 1.0 + 0.5 / 1.5,
	&"upgrade/windup_damage_l2": 1.0 + 0.75 / 1.5,
	&"upgrade/windup_damage_l3": 1.0 + 1.0 / 1.5,
	## «Гидравлика»: player/knockback_scale times this: ×1.3 / ×1.45 / ×1.6.
	&"upgrade/hydraulics": 1.2,
	&"upgrade/hydraulics_l2": 1.3,
	&"upgrade/hydraulics_l3": 1.4,
	## ... and player/slam_scale times this: +60 / +80 / +100 %.
	&"upgrade/hydraulics_slam": 1.0 + 0.6 / 1.5,
	&"upgrade/hydraulics_slam_l2": 1.0 + 0.8 / 1.5,
	&"upgrade/hydraulics_slam_l3": 1.0 + 1.0 / 1.5,
	## «Демпфер»: −23 / −35 / −42 %.
	&"upgrade/damper": 0.85,
	&"upgrade/damper_l2": 1.0 - 0.35 / 1.5,
	&"upgrade/damper_l3": 1.0 - 0.42 / 1.5,
	## «Торсион»: the strong strike's damage more at the most (+80 / +120 / +150 % in the game) ...
	&"upgrade/torsion": 0.8 / 1.5,
	&"upgrade/torsion_l2": 1.2 / 1.5,
	&"upgrade/torsion_l3": 1.5 / 1.5,
	## ... once this long has gone by since the last one, s (no power on it): 2.5 / 2.5 / 2.
	&"upgrade/torsion_sec": 2.5,
	&"upgrade/torsion_sec_l3": 2.0,
	## ... the strong strike on a stunned one × this (×1.5 / ×1.75 / ×2 in the game).
	&"upgrade/torsion_stunned": 1.0 + 0.5 / 1.5,
	&"upgrade/torsion_stunned_l2": 1.0 + 0.75 / 1.5,
	&"upgrade/torsion_stunned_l3": 1.0 + 1.0 / 1.5,
	## «Молот»: the share of the strike's own damage the ring takes (70 / 80 / 90 %) ...
	&"upgrade/hammer": 0.7 / 1.5,
	&"upgrade/hammer_l2": 0.8 / 1.5,
	&"upgrade/hammer_l3": 0.9 / 1.5,
	## ... and its radius round the hero, m: 4.5 / 5 / 5.5.
	&"upgrade/hammer_radius": 4.5,
	&"upgrade/hammer_radius_l2": 5.0,
	&"upgrade/hammer_radius_l3": 5.5,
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
	## ... the enemies within this, m (3 / 3 / 3.5, beyond their bodies), ...
	&"upgrade/tumbler_radius": 3.0,
	&"upgrade/tumbler_radius_l3": 3.5,
	## ... slowed this share (20 / 25 / 30 %: their walk, windup and blow).
	&"upgrade/tumbler_slow": 0.2 / 1.5,
	&"upgrade/tumbler_slow_l2": 0.25 / 1.5,
	&"upgrade/tumbler_slow_l3": 0.2,
	## The three of run/shove_cards.gd, their level 1 there, none grown by the power. «Чапаев»: 40 / 60 / 80 damage,
	## 8 / 10 / 12 m/s.
	&"aug/chapaev/damage_l2": 60.0,
	&"aug/chapaev/damage_l3": 80.0,
	&"aug/chapaev/push_l2": 10.0,
	&"aug/chapaev/push_l3": 12.0,
	## «Утилизатор»: heals 5 / 8 / 10, at 3 a scrap too.
	&"aug/utilizer/heal_l2": 8.0,
	&"aug/utilizer/heal_l3": 10.0,
	&"aug/utilizer/scrap_l3": 1.0,
	## ... and one dead of a slam 1 / 2 / 3, 4 / 7 / 10 a room at most.
	&"aug/utilizer/slam_heal_l2": 2.0,
	&"aug/utilizer/slam_heal_l3": 3.0,
	&"aug/utilizer/slam_most_l2": 7.0,
	&"aug/utilizer/slam_most_l3": 10.0,
	## «Пятилетка»: 0.5 / 0.75 / 1 s a slam.
	&"aug/five_year/cut_l2": 0.75,
	&"aug/five_year/cut_l3": 1.0,
	## «Тяжёлая рука» (the rung, not grown by the power): the third punch's damage times this.
	&"upgrade/heavy_hand": 2.0,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"upgrade/karepin": Knob.CARD_ADD,
	&"upgrade/windup_recovery": Knob.CARD_DOWN,
	&"upgrade/windup_damage": Knob.CARD_UP,
	&"upgrade/hydraulics": Knob.CARD_UP,
	&"upgrade/hydraulics_slam": Knob.CARD_UP,
	&"upgrade/damper": Knob.CARD_DOWN,
	&"upgrade/torsion": Knob.CARD_ADD,
	&"upgrade/torsion_stunned": Knob.CARD_UP,
	&"upgrade/hammer": Knob.CARD_ADD,
	&"upgrade/payback": Knob.CARD_ADD,
	&"upgrade/tumbler_taken": Knob.CARD_DOWN,
	&"upgrade/tumbler_slow": Knob.CARD_ADD,
}
## Its systems' knobs at a level, laid on them (SET) by the card at its level.
const LEVELED: Dictionary[StringName, Array] = {
	&"chapaev": [&"aug/chapaev/damage", &"aug/chapaev/push"],
	&"utilizer": [&"aug/utilizer/heal", &"aug/utilizer/scrap", &"aug/utilizer/slam_heal", &"aug/utilizer/slam_most"],
	&"five_year": [&"aug/five_year/cut"],
}
## «Гидравлика»'s knob.
const KNOCKBACK_KEY := &"player/knockback_scale"


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


## The numbers in the card's line (UPGRADE_<ID>_LINE), by its knobs at its level (`at`).
func _numbers(id: StringName, at: Dictionary) -> Dictionary:
	match id:
		&"karepin":
			return {"more": Strings.percent(Upgrades.powered(&"upgrade/karepin", at))}
		&"windup":
			return {"cut": Strings.percent(1.0 - Upgrades.powered(&"upgrade/windup_recovery", at)),
				"more": Strings.percent(Upgrades.powered(&"upgrade/windup_damage", at) - 1.0)}
		&"hydraulics":
			# The catalog's «вдвое» of ×1.4: under the enemy's friction the way goes as its square.
			return {"times": snappedf(pow(Upgrades.powered(&"upgrade/hydraulics", at), 2.0), 0.1),
				"slam": Strings.percent(Upgrades.powered(&"upgrade/hydraulics_slam", at) - 1.0)}
		&"damper":
			return {"cut": Strings.percent(1.0 - Upgrades.powered(&"upgrade/damper", at))}
		&"torsion":
			return {"sec": Upgrades.leveled(&"upgrade/torsion_sec", at), "more": Strings.percent(Upgrades.powered(&"upgrade/torsion", at)),
				"stunned": snappedf(Upgrades.powered(&"upgrade/torsion_stunned", at), 0.01)}
		&"hammer":
			return {"radius": Upgrades.leveled(&"upgrade/hammer_radius", at), "share": Strings.percent(Upgrades.powered(&"upgrade/hammer", at))}
		&"payback":
			return {"blows": roundi(Upgrades.leveled(&"upgrade/payback_blows", at)), "more": Strings.percent(Upgrades.powered(&"upgrade/payback", at))}
		&"tumbler":
			return {"still": Upgrades.leveled(&"upgrade/tumbler_still", at), "cut": Strings.percent(1.0 - Upgrades.powered(&"upgrade/tumbler_taken", at)),
				"radius": Upgrades.leveled(&"upgrade/tumbler_radius", at), "slow": Strings.percent(Upgrades.powered(&"upgrade/tumbler_slow", at))}
		&"chapaev":
			return {"damage": roundi(Upgrades.leveled(&"aug/chapaev/damage", at, &"chapaev")), "push": roundi(Upgrades.leveled(&"aug/chapaev/push", at, &"chapaev")),
				"reach": Upgrades.tuned(&"aug/chapaev/reach")}
		&"utilizer":
			return {"heal": roundi(Upgrades.leveled(&"aug/utilizer/heal", at, &"utilizer")), "scrap": roundi(Upgrades.leveled(&"aug/utilizer/scrap", at, &"utilizer")),
				"slam": roundi(Upgrades.leveled(&"aug/utilizer/slam_heal", at, &"utilizer")), "most": roundi(Upgrades.leveled(&"aug/utilizer/slam_most", at, &"utilizer"))}
		&"five_year":
			return {"cut": Upgrades.leveled(&"aug/five_year/cut", at, &"five_year"), "most": Upgrades.tuned(&"aug/five_year/most")}
		&"heavy_hand":
			return {"times": Upgrades.tuned(&"upgrade/heavy_hand"), "push": roundi(_strike_push())}
	return {}


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value), read at the levels of `taken`.
func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, &"karepin"):
		add.call(&"fists/damage_scale", Tuning.Op.ADD, Upgrades.punch(Upgrades.level_in(taken, &"karepin")))
	if holds(taken, &"windup"):
		# §8яс: the third punch's recovery (Fists.MIN_RECOVERY its floor) and its damage, over «Тяжёлая рука»'s.
		add.call(&"fists/finisher_recovery", Tuning.Op.MUL, Upgrades.powered(&"upgrade/windup_recovery", taken))
		add.call(&"fists/heavy_hand", Tuning.Op.MUL, Upgrades.powered(&"upgrade/windup_damage", taken))
	if holds(taken, &"hydraulics"):
		add.call(KNOCKBACK_KEY, Tuning.Op.MUL, Upgrades.powered(&"upgrade/hydraulics", taken))
		add.call(PlayerDamage.SLAM_KEY, Tuning.Op.MUL, Upgrades.powered(&"upgrade/hydraulics_slam", taken))
	if holds(taken, &"damper"):
		add.call(&"player/damage_taken_scale", Tuning.Op.MUL, Upgrades.powered(&"upgrade/damper", taken))
	if holds(taken, &"torsion"):
		add.call(&"strike/torsion", Tuning.Op.SET, Upgrades.powered(&"upgrade/torsion", taken))
		add.call(&"strike/torsion_sec", Tuning.Op.SET, Upgrades.leveled(&"upgrade/torsion_sec", taken))
		add.call(&"strike/torsion_stunned", Tuning.Op.SET, Upgrades.powered(&"upgrade/torsion_stunned", taken))
	if holds(taken, &"hammer"):
		add.call(&"strike/hammer", Tuning.Op.SET, Upgrades.powered(&"upgrade/hammer", taken))
		add.call(&"strike/hammer_radius", Tuning.Op.SET, Upgrades.leveled(&"upgrade/hammer_radius", taken))
	if holds(taken, &"payback"):
		add.call(&"fists/payback", Tuning.Op.SET, Upgrades.powered(&"upgrade/payback", taken))
		add.call(&"fists/payback_blows", Tuning.Op.SET, Upgrades.leveled(&"upgrade/payback_blows", taken))
	if holds(taken, &"tumbler"):
		add.call(&"player/tumbler", Tuning.Op.SET, 1.0)
		add.call(&"player/tumbler_still", Tuning.Op.SET, Upgrades.leveled(&"upgrade/tumbler_still", taken))
		add.call(&"player/tumbler_taken", Tuning.Op.SET, Upgrades.powered(&"upgrade/tumbler_taken", taken))
		add.call(&"player/tumbler_radius", Tuning.Op.SET, Upgrades.leveled(&"upgrade/tumbler_radius", taken))
		add.call(&"player/tumbler_slow", Tuning.Op.SET, Upgrades.powered(&"upgrade/tumbler_slow", taken))
	Upgrades.lay_leveled(LEVELED, taken, add)
	if holds(taken, &"heavy_hand"):
		# The third punch as the strong strike pushes; its tag stays the fists' (a brute's
		# armour counts it one blow, a shield takes it as a fist - neither broken by it).
		add.call(&"fists/heavy_hand", Tuning.Op.MUL, Upgrades.tuned(&"upgrade/heavy_hand"))
		add.call(&"fists/heavy_hand_push", Tuning.Op.SET, _strike_push())


## The strong strike's push, m/s (the rung's «как у сильного удара», Strike.push).
static func _strike_push() -> float:
	return Strike.push()
