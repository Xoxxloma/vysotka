## The neutral cards (rules §8б.16, §8ж.5, §8яс.11, docs/catalog.md): the first step's and step 2's; a CardTable.
## «Старьёвщик»: all the scrap the hero gets in a run +`reward/scavenger` of it (rooms' rewards, pick-ups,
## events, scrapped modules); its fraction is carried to the next (RunState.scavenger_carry).
## «Нанорем» lays no knob: the director heals by its numbers (Upgrades.nanorem_heal).
extends CardTable

const ROWS: Array[Dictionary] = [
	{"id": &"serum", "title": "Сыворотка Неверова", "style": &"", "catalog": 1},
	{"id": &"servo", "title": "Сервошарнир", "style": &"", "catalog": 3},
	{"id": &"thrust", "title": "Тяга Кораблева", "style": &"", "catalog": 6},
	{"id": &"nanorem", "title": "Нанорем", "style": &"", "catalog": 13},
	{"id": &"scavenger", "title": "Старьёвщик", "style": &"",
		"text": "Весь лом за забег +20%."},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column; the first step's: the game's number at 1.5 ÷ 1.5 by
## the gain); KNOB_TRAITS: how the power grows each (a whole one - charges, blows - none, or WHOLE).
const TUNING: Dictionary[StringName, float] = {
	## «Сыворотка Неверова»: +38 / +75 / +110 health in the game.
	&"upgrade/serum_hp": 25.0,
	&"upgrade/serum_hp_l2": 50.0,
	&"upgrade/serum_hp_l3": 110.0 / 1.5,
	## «Сервошарнир»: fists/range set to this, m: 2.8 / 3.1 / 3.4 in the game.
	&"upgrade/servo_range": 2.6,
	&"upgrade/servo_range_l2": 2.8,
	&"upgrade/servo_range_l3": 3.0,
	## «Тяга Кораблева»: the run speed: +15 / +25 / +30 %.
	&"upgrade/thrust": 1.1,
	&"upgrade/thrust_l2": 1.0 + 0.25 / 1.5,
	&"upgrade/thrust_l3": 1.2,
	## «Нанорем» (rules §8ж.5): gives back this much health a second (1.5; 2.5 at 3) ...
	&"upgrade/nanorem_rate": 1.0,
	&"upgrade/nanorem_rate_l3": 2.5 / 1.5,
	## ... while the health is under this share of the most, up to it (50 % from 2) ...
	&"upgrade/nanorem_below": 0.3,
	&"upgrade/nanorem_below_l2": 0.5,
	## ... and not for this long after a hit ...
	&"upgrade/nanorem_pause": 3.0,
	## ... and no more than this a room (§8ян.7: not grown by upgrade/power - no trait; 45 at 3).
	&"upgrade/nanorem_room_cap": 30.0,
	&"upgrade/nanorem_room_cap_l3": 45.0,
	## «Старьёвщик»: the scrap more, a share (+20 / +30 / +40 % in the game).
	&"upgrade/scavenger": 0.2 / 1.5,
	&"upgrade/scavenger_l2": 0.2,
	&"upgrade/scavenger_l3": 0.4 / 1.5,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"upgrade/serum_hp": Knob.CARD_COUNT,
	&"upgrade/servo_range": Knob.CARD_RANGE,
	&"upgrade/thrust": Knob.CARD_UP,
	&"upgrade/nanorem_rate": Knob.CARD_ADD,
	&"upgrade/scavenger": Knob.CARD_ADD,
}


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


## The card's line by its knobs at its level (`at`): the catalog's «в игре» at power 1.5, «сила 1» at 1.
func line(id: StringName, at: Dictionary) -> String:
	match id:
		&"serum":
			# §8яд: one rule - +25 to the maximum, those 25 full at once.
			return "Максимум здоровья +%d. Столько же лечит сразу." % roundi(Upgrades.powered(&"upgrade/serum_hp", at))
		&"servo":
			return "Кулак достаёт на %s м вместо %s." % [Strings.decimal(Upgrades.powered(&"upgrade/servo_range", at)), Strings.decimal(Tuning.base(&"fists/range", Fists.TUNING[&"fists/range"]))]
		&"thrust":
			return "Скорость бега +%d%%." % Strings.percent(Upgrades.powered(&"upgrade/thrust", at) - 1.0)
		&"nanorem":
			return "Ниже %d%% здоровья лечит %s в секунду, до %d за комнату. После удара — пауза %s с." % [
				roundi(Upgrades.leveled(&"upgrade/nanorem_below", at) * 100.0), Strings.decimal(Upgrades.powered(&"upgrade/nanorem_rate", at)),
				roundi(Upgrades.leveled(&"upgrade/nanorem_room_cap", at)), Strings.decimal(Upgrades.tuned(&"upgrade/nanorem_pause")),
			]
		&"scavenger":
			return "Весь лом за забег +%d%%." % Strings.percent(Upgrades.powered(&"upgrade/scavenger", at))
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value), read at the levels of `taken`.
func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, &"serum"):
		add.call(&"player/max_hp", Tuning.Op.ADD, Upgrades.powered(&"upgrade/serum_hp", taken))
	if holds(taken, &"servo"):
		add.call(&"fists/range", Tuning.Op.SET, Upgrades.powered(&"upgrade/servo_range", taken))
	if holds(taken, &"thrust"):
		add.call(&"player/speed", Tuning.Op.MUL, Upgrades.powered(&"upgrade/thrust", taken))
	if holds(taken, &"scavenger"):
		add.call(&"reward/scavenger", Tuning.Op.SET, Upgrades.powered(&"upgrade/scavenger", taken))
