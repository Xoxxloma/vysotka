## The crossings' cards (rules §8яс.11, docs/catalog.md); a CardTable.
## A crossing comes into a choice of upgrades when the hero holds two cards of each of its pair
## (Styles.open_crossings), once, on a place of its own; it counts to no style, the power never grows it.
extends CardTable

const ROWS: Array[Dictionary] = [
	{"id": &"dash_ram", "gives": [BuildWords.WALL], "takes": [BuildWords.DASH], "style": &"", "pair": [&"heavy", &"agile"]},
	{"id": &"armored", "says": [&"max_hp", &"dash_charges"], "gives": [BuildWords.DASH], "style": &"", "pair": [&"heavy", &"agile"], "cap": &"dash"},
	{"id": &"spark", "takes": [BuildWords.CRIT], "style": &"", "pair": [&"agile", &"shooter"]},
	{"id": &"execute", "says": [&"crit_weakened"], "gives": [BuildWords.CRIT], "takes": [BuildWords.WEAK], "style": &"", "pair": [&"agile", &"shooter"]},
	{"id": &"buckshot", "gives": [BuildWords.WALL], "style": &"", "pair": [&"heavy", &"shooter"]},
	{"id": &"breach", "style": &"", "pair": [&"heavy", &"shooter"], "shelved": true},
	# Rules §8яу.20: the fourth style's six (PsychEffects acts).
	{"id": &"berserk", "style": &"", "pair": [&"heavy", &"psych"], "shelved": true},
	{"id": &"straitjacket", "gives": [BuildWords.WALL], "style": &"", "pair": [&"heavy", &"psych"], "overclocked_only": true},
	{"id": &"tremor", "says": [&"psychosis_crit"], "gives": [BuildWords.CRIT], "style": &"", "pair": [&"agile", &"psych"], "overclocked_only": true},
	{"id": &"mania", "gives": [BuildWords.DASH], "takes": [BuildWords.DASH], "style": &"", "pair": [&"agile", &"psych"], "overclocked_only": true},
	{"id": &"overheat", "style": &"", "pair": [&"shooter", &"psych"], "overclocked_only": true},
	# Rules §8яяг: the wheel stands on the one chamber that fires anyway.
	{"id": &"double_count", "style": &"", "pair": [&"shooter", &"psych"], "shelved": true},
]
## Its knobs (the power never grows a crossing's: no KNOB_TRAITS).
## «Вездеход»: its dash charge and health; «Искра»: the drum's seconds a crit cuts.
const TUNING: Dictionary[StringName, float] = {
	&"upgrade/armored_dash": 1.0,
	&"upgrade/armored_hp": 25.0,
	&"upgrade/spark": 0.4,
	## «Добивание»: the crit chance more on a weakened one (+30 %).
	&"upgrade/execute": 0.3,
	## «Тремор» (§8яу.20): the crit chance a unit over the floor (+1 % for 4).
	&"upgrade/tremor": 0.0025,
	## «Больше хрома»: the overclocked chambers' weight in the belt's draw × this.
	&"upgrade/double_count": 2.0,
}
const STYLE_EFFECTS := preload("res://run/style_effects.gd")


func _init() -> void:
	super(ROWS, TUNING)


## The numbers in the card's line (UPGRADE_<ID>_LINE), by its knobs; a crossing has no levels.
func _numbers(id: StringName, _at: Dictionary) -> Dictionary:
	match id:
		&"dash_ram":
			# The strong strike's push as it is (Strike.push).
			return {"push": roundi(Strike.push())}
		&"spark":
			return {"sec": snappedf(Upgrades.tuned(&"upgrade/spark"), 0.01)}
		&"execute":
			return {"more": Strings.percent(Upgrades.tuned(&"upgrade/execute"))}
		&"double_count":
			# Its deed is the wheel's: an overclocked chamber stands longer.
			return {"times": snappedf(Upgrades.tuned(&"upgrade/double_count"), 0.1)}
		&"buckshot":
			# The strong strike's blow as it is (the loop's solo one, the fists' scale in it).
			return {"radius": STYLE_EFFECTS.tuned(&"style/buckshot_radius"), "damage": roundi(STYLE_EFFECTS.buckshot_damage()),
				"push": roundi(Strike.push()), "near": STYLE_EFFECTS.tuned(&"style/buckshot_near")}
	return {}


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value): the
## switches of StyleEffects («Наскок», «Искра», «Картечь», «Пробой») and the
## crit's («Добивание»); «Вездеход»'s charge and health.
func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, &"dash_ram"):
		add.call(&"style/dash_ram", Tuning.Op.SET, 1.0)
	if holds(taken, &"armored"):
		add.call(&"player/dash_charges", Tuning.Op.ADD, Upgrades.tuned(&"upgrade/armored_dash"))
		add.call(&"player/max_hp", Tuning.Op.ADD, Upgrades.tuned(&"upgrade/armored_hp"))
	if holds(taken, &"spark"):
		add.call(&"style/spark", Tuning.Op.SET, Upgrades.tuned(&"upgrade/spark"))
	if holds(taken, &"execute"):
		add.call(&"crit/stunned", Tuning.Op.SET, 1.0)
		add.call(&"crit/weakened", Tuning.Op.SET, Upgrades.tuned(&"upgrade/execute"))
	if holds(taken, &"buckshot"):
		add.call(&"style/buckshot", Tuning.Op.SET, 1.0)
	if holds(taken, &"breach"):
		add.call(&"style/breach", Tuning.Op.SET, 1.0)
	# §8яу.20: the fourth style's - switches (PsychEffects', Strike's, the drum's); «Больше хрома» the draw's weight.
	var switches := {&"berserk": &"strike/berserk", &"straitjacket": &"psy/straitjacket", &"mania": &"psy/mania", &"overheat": &"drum/overheat"}
	for id: StringName in switches:
		if holds(taken, id):
			add.call(switches[id], Tuning.Op.SET, 1.0)
	if holds(taken, &"tremor"):
		add.call(&"psy/crit_per", Tuning.Op.ADD, Upgrades.tuned(&"upgrade/tremor"))
	if holds(taken, &"double_count"):
		add.call(&"decree/roulette_overclock_weight", Tuning.Op.MUL, Upgrades.tuned(&"upgrade/double_count"))
		# The wheel (no roulette on F) stands on an overclocked chamber this many times as long
		# with the belt.
		if holds(taken, &"belt"):
			add.call(&"drum/wheel_overclock_hold", Tuning.Op.MUL, Upgrades.tuned(&"upgrade/double_count"))
