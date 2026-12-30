## The fourth style's cards (`psych`, «Любитель хрома»: the first step's «Без тормозов», «Препарат Н-7», step 2's) and
## its rung (rules §8яу.17-18); a CardTable. Their strength is the psychosis over the floor, which
## overclocked shots bring: all but «Перепрошивка» wait for one ("overclocked_only"). The cards lay knobs PsychEffects reads;
## «Перепрошивка» acts as taken.
extends CardTable

const PSYCH := &"psych"
const OVERLOAD := &"overload"
const ROWS: Array[Dictionary] = [
	{"id": &"n7", "says": [&"psychosis_weakened"], "takes": [BuildWords.WEAK], "style": PSYCH, "catalog": 14, "overclocked_only": true},
	{"id": &"nobrakes", "says": [&"psychosis_fist"], "style": PSYCH, "catalog": 15, "verb": true, "overclocked_only": true},
	{"id": &"overload", "says": [&"chamber_damage"], "overclocks": true, "style": PSYCH, "verb": true},
	{"id": &"sweep", "says": [&"psychosis_reach"], "gives": [BuildWords.WALL], "style": PSYCH, "overclocked_only": true},
	{"id": &"comedown", "says": [&"breakdown_fist", &"breakdown_taken"], "style": PSYCH, "overclocked_only": true},
	{"id": &"haze", "style": PSYCH, "shelved": true},
	{"id": &"numb", "says": [&"psychosis_taken"], "style": PSYCH, "overclocked_only": true},
	{"id": &"on_demand", "style": PSYCH, "overclocked_only": true},
	{"id": &"resonance", "says": [&"psychosis_fist", &"psychosis_taken", &"psychosis_weakened", &"psychosis_reach"], "style": PSYCH, "rung": true},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1»: the rules' number ÷ 1.5 by
## the gain, KNOB_TRAITS); the thresholds, the seconds and the rung's ×1.3 never grow.
const TUNING: Dictionary[StringName, float] = {
	## «Без тормозов» (§8яу.18): the fists' damage a unit of psychosis over the floor (+3 / +6 / +8 % for 4 in the
	## game; psy/fists_max the most) ...
	&"upgrade/nobrakes_per": 0.005,
	&"upgrade/nobrakes_per_l2": 0.01,
	&"upgrade/nobrakes_per_l3": 0.02 / 1.5,
	## «Препарат Н-7» (design «Общие механики»): a blow on a weakened one more a unit (+2 / +3 / +4 %; its
	## own cap psy/held_max +60 %).
	&"upgrade/n7_per": 0.02 / 1.5,
	&"upgrade/n7_per_l2": 0.03 / 1.5,
	&"upgrade/n7_per_l3": 0.04 / 1.5,
	## «Амплитуда»: +1 / +1.5 / +2 % a unit (psy/reach_max the most), the push too.
	&"upgrade/sweep_per": 0.00667,
	&"upgrade/sweep_per_l2": 0.01,
	&"upgrade/sweep_per_l3": 0.02 / 1.5,
	## «Аварийный режим»: +100 / +125 / +150 %, −50 / −55 / −60 %, for 6 / 7 / 8 s.
	&"upgrade/comedown_fists": 0.667,
	&"upgrade/comedown_fists_l2": 1.25 / 1.5,
	&"upgrade/comedown_fists_l3": 1.0,
	&"upgrade/comedown_taken": 0.667,
	&"upgrade/comedown_taken_l2": 1.0 - 0.55 / 1.5,
	&"upgrade/comedown_taken_l3": 0.6,
	&"comedown/sec": 6.0,
	&"comedown/sec_l2": 7.0,
	&"comedown/sec_l3": 8.0,
	## «Под напряжением»: from 40 / 40 / 30, stunned 1 / 1.2 / 1.5 s, once in 3 / 2.5 / 2 s.
	&"upgrade/haze_stun": 0.667,
	&"upgrade/haze_stun_l2": 0.8,
	&"upgrade/haze_stun_l3": 1.0,
	&"haze/from": 40.0,
	&"haze/from_l3": 30.0,
	&"haze/every": 3.0,
	&"haze/every_l2": 2.5,
	&"haze/every_l3": 2.0,
	## «Нейроблок»: −3 / −3.5 / −4 % for 4 units, never past −60 %.
	&"upgrade/numb_per": 0.005,
	&"upgrade/numb_per_l2": 0.035 / 4.0 / 1.5,
	&"upgrade/numb_per_l3": 0.04 / 4.0 / 1.5,
	&"numb/max": 0.6,
	## «Замыкание»: 100 / 125 / 150 to each, once in 30 / 30 / 25 s.
	&"upgrade/on_demand": 66.7,
	&"upgrade/on_demand_l2": 125.0 / 1.5,
	&"upgrade/on_demand_l3": 100.0,
	&"on_demand/every": 30.0,
	&"on_demand/every_l3": 25.0,
	&"psy/rung": 1.3,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"upgrade/nobrakes_per": Knob.CARD_ADD, &"upgrade/n7_per": Knob.CARD_ADD,
	&"upgrade/sweep_per": Knob.CARD_ADD, &"upgrade/comedown_fists": Knob.CARD_ADD,
	&"upgrade/comedown_taken": Knob.CARD_DOWN, &"upgrade/haze_stun": Knob.CARD_ADD,
	&"upgrade/numb_per": Knob.CARD_ADD, &"upgrade/on_demand": Knob.CARD_COUNT,
}
## Its systems' knobs at a level, laid on them (SET) by the card at its level.
const LEVELED: Dictionary[StringName, Array] = {
	&"comedown": [&"comedown/sec"], &"haze": [&"haze/from", &"haze/every"], &"numb": [&"numb/max"],
	&"on_demand": [&"on_demand/every"],
}
## The share a unit over the floor reads as a whole percent within this.
const WHOLE := 0.02
const OVERCLOCK := preload("res://drum/overclock.gd")
const PSYCH_EFFECTS := preload("res://run/psych_effects.gd")


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


## The numbers in the card's line (UPGRADE_<ID>_LINE), by its knobs at its level (`at`).
func _numbers(id: StringName, at: Dictionary) -> Dictionary:
	match id:
		&"n7":
			return _per_units(Upgrades.powered(&"upgrade/n7_per", at) * ladder(), 1).merged({"most": Strings.percent(held_max())})
		&"nobrakes":
			return _per_units(Upgrades.powered(&"upgrade/nobrakes_per", at) * ladder(), 4)
		&"sweep":
			return _per_units(Upgrades.powered(&"upgrade/sweep_per", at) * ladder(), 1)
		&"comedown":
			return {"more": Strings.percent(Upgrades.powered(&"upgrade/comedown_fists", at) * ladder()), "cut": Strings.percent((1.0 - Upgrades.powered(&"upgrade/comedown_taken", at)) * ladder()),
				"sec": snappedf(Upgrades.leveled(&"comedown/sec", at, &"comedown"), 0.1)}
		&"haze":
			return {"stun": snappedf(Upgrades.powered(&"upgrade/haze_stun", at) * ladder(), 0.1), "from": roundi(Upgrades.leveled(&"haze/from", at, &"haze")),
				"every": snappedf(Upgrades.leveled(&"haze/every", at, &"haze"), 0.1)}
		&"numb":
			return _per_units(Upgrades.powered(&"upgrade/numb_per", at) * ladder(), 4).merged({"most": Strings.percent(Upgrades.leveled(&"numb/max", at, &"numb"))})
		&"on_demand":
			return {"damage": roundi(Upgrades.powered(&"upgrade/on_demand", at) * ladder()), "every": snappedf(Upgrades.leveled(&"on_demand/every", at, &"on_demand"), 0.1)}
		OVERLOAD:
			return {"damage": snappedf(OVERCLOCK.tuned(&"overclock/damage"), 0.01), "area": snappedf(OVERCLOCK.tuned(&"overclock/area"), 0.01),
				"price": roundi(PsychosisLoop.tuned(&"psychosis/overclock_shot")), "least": roundi(PsychosisLoop.tuned(&"psychosis/overclock_least")),
				"silent": snappedf(PsychosisLoop.tuned(&"psychosis/breakdown_sec"), 0.1)}
		&"resonance":
			return {"times": snappedf(Upgrades.tuned(&"psy/rung"), 0.1)}
	return {}


## §8яу.45: with the psychosis ladder on, its cards' numbers × `ladder/psych_cards`
## (PsychEffects.card_scale) - their lines say them so.
static func ladder() -> float:
	return PSYCH_EFFECTS.card_scale()


## «Препарат Н-7»'s own cap (PsychEffects' psy/held_max) - its card says it.
static func held_max() -> float:
	return PSYCH_EFFECTS.tuned(&"psy/held_max")


## «3% за каждые 4 над кобальтом» («за единицу» at one) of a share `rate` a unit: by
## `base` units when that gives a whole percent, else by the fewest that do (one formula
## for all the psychosis' cards) - {"share" (percent), "units"}.
static func _per_units(rate: float, base: int) -> Dictionary:
	var units := base
	if absf(rate * units * 100.0 - roundf(rate * units * 100.0)) > WHOLE:
		for each in range(1, 11):
			if absf(rate * each * 100.0 - roundf(rate * each * 100.0)) <= WHOLE:
				units = each
				break
	return {"share": roundi(rate * units * 100.0), "units": units}


## Its cards' knobs for PsychEffects (Upgrades.apply's `add`), read at the levels of `taken`: the rates a unit over
## the floor, the switches with their numbers; the rung's factor.
func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, &"nobrakes"):
		add.call(&"psy/fists_per", Tuning.Op.ADD, Upgrades.powered(&"upgrade/nobrakes_per", taken))
	if holds(taken, &"n7"):
		add.call(&"psy/held_per", Tuning.Op.ADD, Upgrades.powered(&"upgrade/n7_per", taken))
	if holds(taken, &"sweep"):
		add.call(&"psy/reach_per", Tuning.Op.ADD, Upgrades.powered(&"upgrade/sweep_per", taken))
	if holds(taken, &"comedown"):
		add.call(&"psy/comedown_fists", Tuning.Op.SET, Upgrades.powered(&"upgrade/comedown_fists", taken))
		add.call(&"psy/comedown_taken", Tuning.Op.SET, Upgrades.powered(&"upgrade/comedown_taken", taken))
	if holds(taken, &"haze"):
		add.call(&"psy/haze_stun", Tuning.Op.SET, Upgrades.powered(&"upgrade/haze_stun", taken))
	if holds(taken, &"numb"):
		add.call(&"psy/taken_per", Tuning.Op.ADD, Upgrades.powered(&"upgrade/numb_per", taken))
	if holds(taken, &"on_demand"):
		add.call(&"psy/on_demand", Tuning.Op.SET, Upgrades.powered(&"upgrade/on_demand", taken))
	if holds(taken, &"resonance"):
		add.call(&"psy/rung_scale", Tuning.Op.SET, Upgrades.tuned(&"psy/rung"))
	Upgrades.lay_leveled(LEVELED, taken, add)


## «Перепрошивка» overclocks the drum's chamber as it is taken, no other card and no lot does (rules §8яяд.5).
func on_drum(id: StringName, drum: Drum) -> int:
	return overload(drum) if id == OVERLOAD else -1


## «Перепрошивка» comes from tier 2, once: a chamber overclocked already has no use for it (rules §8яяд.5). It opens the
## style's other cards, so a run of this one style (§8яс.17) has it from the first choice.
func held_back(run: RunState) -> Array[StringName]:
	return [OVERLOAD] if run.overclocked or (Tiers.def(run.level).base and run.style_only != PSYCH) else []


## «Перепрошивка» (§8яу.18, role 3): overload_target() of `drum` overclocked. The chamber, -1 none.
static func overload(drum: Drum) -> int:
	var chamber := overload_target(drum)
	if chamber < 0 or not drum.overclock(drum.module_at(chamber)):
		return -1
	Events.drum_changed.emit()
	return chamber


## The chamber «Перепрошивка» overclocks in `drum`, nothing changed yet (-1 none): the one that fires (rules §8яяг.15),
## never a passive (§8яу.4а), one overclocked already or always. The card says it before it is taken.
static func overload_target(drum: Drum) -> int:
	if drum == null:
		return -1
	# What is under the hammer goes first, the others round the circle.
	var circle := drum.places(drum.hammer)
	circle.push_front(drum.hammer)
	for chamber in circle:
		var id := drum.module_at(chamber)
		if id == ModuleDb.NONE or ModuleDb.always_overclocked(id) or ModuleDb.is_passive(id) or drum.is_overclocked(id):
			continue
		return chamber
	return -1


## `card` (CardChoiceScreen's) with «Перепрошивка»'s note: the chamber of `drum` it overclocks as it is taken
## (CARD_NOTE_OVERCLOCK), with none to overclock CARD_NOTE_OVERCLOCK_NONE. "note_overclock" true; another card as it was.
static func noted(card: Dictionary, drum: Drum) -> Dictionary:
	if drum == null or StringName(card.get("id", &"")) != OVERLOAD:
		return card
	var chamber := overload_target(drum)
	var out := card.duplicate()
	out["note"] = Strings.of(&"CARD_NOTE_OVERCLOCK") % _title(drum.module_at(chamber)) if chamber >= 0 else Strings.of(&"CARD_NOTE_OVERCLOCK_NONE")
	out["note_overclock"] = true
	return out


## A module's name on the screen (its id with no def).
static func _title(id: StringName) -> String:
	var def := ModuleDb.get_def(id)
	return def.title if def != null else String(id)
