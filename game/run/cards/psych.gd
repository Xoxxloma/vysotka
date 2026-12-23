## The fourth style's cards (`psych`, «Любитель хрома»: the first step's «Без тормозов», «Препарат Н-7», step 2's) and
## its rung (rules §8яу.17-18); a CardTable. Their strength is the psychosis over the floor; the cards lay knobs
## PsychEffects reads. «Перепрошивка» and the style's first card with no source of psychosis act as taken.
extends CardTable

const PSYCH := &"psych"
const ROWS: Array[Dictionary] = [
	{"id": &"n7", "title": "Препарат Н-7", "style": PSYCH, "catalog": 14},
	{"id": &"nobrakes", "title": "Без тормозов", "style": PSYCH, "catalog": 15, "verb": true},
	{"id": &"overload", "title": "Перепрошивка", "style": PSYCH, "verb": true,
		"text": "Перепрошивает модуль под курком. Каждый новый уровень — ещё один."},
	{"id": &"sweep", "title": "Амплитуда", "style": PSYCH,
		"text": "Чем выше психоз, тем дальше и шире бьёт кулак и дальше отбрасывает: +1% за единицу над кобальтом."},
	{"id": &"comedown", "title": "Аварийный режим", "style": PSYCH,
		"text": "Урон кулака +100%, входящий урон −50%. 6 с после срыва или укола ампулы."},
	{"id": &"haze", "title": "Под напряжением", "style": PSYCH,
		"text": "Враг, ударивший героя, оглушён на 1 с. При психозе от 40, не чаще раза в 3 с."},
	{"id": &"numb", "title": "Нейроблок", "style": PSYCH,
		"text": "Чем выше психоз, тем меньше входящий урон: −3% за каждые 4 над кобальтом, до −60%."},
	{"id": &"on_demand", "title": "Замыкание", "style": PSYCH,
		"text": "Срыв бьёт каждого врага на экране на 100, не чаще раза в 30 с."},
	{"id": &"resonance", "title": "Резонанс", "style": PSYCH, "rung": true,
		"text": "«Без тормозов», «Препарат Н-7», «Амплитуда» и «Нейроблок» сильнее в 1,3 раза."},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1»: the rules' number ÷ 1.5 by
## the gain, KNOB_TRAITS); the thresholds, the seconds and the rung's ×1.3 never grow.
const TUNING: Dictionary[StringName, float] = {
	## «Без тормозов» (§8яу.18): the fists' damage a unit of psychosis over the floor (+3 / +6 / +8 % for 4 in the
	## game; psy/fists_max the most) ...
	&"upgrade/nobrakes_per": 0.005,
	&"upgrade/nobrakes_per_l2": 0.01,
	&"upgrade/nobrakes_per_l3": 0.02 / 1.5,
	## «Препарат Н-7» (design «Общие механики»): a blow on a stunned or slowed one more a unit (+2 / +3 / +4 %; its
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
const PSYCH_EFFECTS := preload("res://run/psych_effects.gd")


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


## The card's line by its knobs at its level (`at`; the catalog's word for word: at power
## 1.5 its «в игре», at 1 its «сила 1»).
func line(id: StringName, at: Dictionary) -> String:
	match id:
		&"n7":
			return "Чем выше психоз, тем сильнее удар по оглушённому и замедленному: +%s, до +%d%%." % [per_units(Upgrades.powered(&"upgrade/n7_per", at) * ladder(), 1), Strings.percent(held_max())]
		&"nobrakes":
			return "Чем выше психоз, тем сильнее кулак: +%s." % per_units(Upgrades.powered(&"upgrade/nobrakes_per", at) * ladder(), 4)
		&"sweep":
			return "Чем выше психоз, тем дальше и шире бьёт кулак и дальше отбрасывает: +%s." % per_units(Upgrades.powered(&"upgrade/sweep_per", at) * ladder(), 1)
		&"comedown":
			return "Урон кулака +%d%%, входящий урон −%d%%. %s с после срыва или укола ампулы." % [
				Strings.percent(Upgrades.powered(&"upgrade/comedown_fists", at) * ladder()), Strings.percent((1.0 - Upgrades.powered(&"upgrade/comedown_taken", at)) * ladder()),
				Strings.decimal(Upgrades.leveled(&"comedown/sec", at, &"comedown"), 0.1)]
		&"haze":
			return "Враг, ударивший героя, оглушён на %s с. При психозе от %d, не чаще раза в %s с." % [
				Strings.decimal(Upgrades.powered(&"upgrade/haze_stun", at) * ladder(), 0.1), roundi(Upgrades.leveled(&"haze/from", at, &"haze")), Strings.decimal(Upgrades.leveled(&"haze/every", at, &"haze"), 0.1)]
		&"numb":
			return "Чем выше психоз, тем меньше входящий урон: −%s, до −%d%%." % [per_units(Upgrades.powered(&"upgrade/numb_per", at) * ladder(), 4), Strings.percent(Upgrades.leveled(&"numb/max", at, &"numb"))]
		&"on_demand":
			return "Срыв бьёт каждого врага на экране на %d, не чаще раза в %s с." % [roundi(Upgrades.powered(&"upgrade/on_demand", at) * ladder()), Strings.decimal(Upgrades.leveled(&"on_demand/every", at, &"on_demand"), 0.1)]
		&"resonance":
			return "«Без тормозов», «Препарат Н-7», «Амплитуда» и «Нейроблок» сильнее в %s раза." % Strings.decimal(Upgrades.tuned(&"psy/rung"), 0.1)
	return ""


## §8яу.45: with the psychosis ladder on, its cards' numbers × `ladder/psych_cards`
## (PsychEffects.card_scale) - their lines say them so.
static func ladder() -> float:
	return PSYCH_EFFECTS.card_scale()


## «Препарат Н-7»'s own cap (PsychEffects' psy/held_max) - its card says it.
static func held_max() -> float:
	return PSYCH_EFFECTS.tuned(&"psy/held_max")


## «3% за каждые 4 над кобальтом» («за единицу» at one) of a share `rate` a unit: by
## `base` units when that gives a whole percent, else by the fewest that do (one formula
## for all the psychosis' cards).
static func per_units(rate: float, base: int) -> String:
	var units := base
	if absf(rate * units * 100.0 - roundf(rate * units * 100.0)) > WHOLE:
		for each in range(1, 11):
			if absf(rate * each * 100.0 - roundf(rate * each * 100.0)) <= WHOLE:
				units = each
				break
	return "%d%% за %s над кобальтом" % [roundi(rate * units * 100.0), "единицу" if units == 1 else "каждые %d" % units]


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
	for id: StringName in LEVELED:
		if holds(taken, id):
			for key: StringName in LEVELED[id]:
				add.call(key, Tuning.Op.SET, Upgrades.leveled(key, taken, id))


## What card `id` taken in `run` does to the drum (the director's take_upgrade and
## grant_upgrade): «Перепрошивка» its overload() (a level of it overclocks one more chamber);
## §8яц.4 - the run's first card of the style, with no source of psychosis in the drum (no
## overclocked augmentation in a chamber), the same: it works at once, never empty at
## psychosis 0. The chamber overclocked, -1 none.
static func on_drum(run: RunState, id: StringName, drum: Drum) -> int:
	if id == &"overload" or (first_of_style(run, id) and not has_source(drum)):
		return overload(drum)
	return -1


## True when `id` is a card of the style and the only one `run` holds (taken already,
## once: not a level up).
static func first_of_style(run: RunState, id: StringName) -> bool:
	if run == null or Styles.style_of(id) != PSYCH:
		return false
	var held := 0
	for taken in run.upgrades:
		held += 1 if Styles.style_of(StringName(taken)) == PSYCH and int(run.upgrades[taken]) > 0 else 0
	# A level up of it is no first card (Styles.take put it in cards_taken again).
	return held == 1 and int(run.upgrades.get(id, 0)) > 0 and run.cards_taken.count(id) <= 1


## A source of psychosis in `drum`: an overclocked augmentation in a chamber (§8яу.2-3).
static func has_source(drum: Drum) -> bool:
	if drum == null:
		return false
	for chamber in drum.chamber_count():
		if drum.is_overclocked_chamber(chamber):
			return true
	return false


## «Перепрошивка» (§8яу.18, role 3): the module under the hammer overclocked; if it
## already is, or the chamber is empty, the nearest plain one on the hammer's way
## (none overclocked always; §8яу.4а: a firing one, never a passive).
## The chamber it overclocked, -1 none.
static func overload(drum: Drum) -> int:
	var chamber := overload_target(drum)
	if chamber >= 0 and drum.overclock(drum.module_at(chamber)):
		return chamber
	return -1


## The chamber overload() would overclock in `drum` now, nothing changed (-1 none) - the
## card says it before it is taken.
static func overload_target(drum: Drum) -> int:
	if drum == null:
		return -1
	var count := drum.chamber_count()
	for step in count:
		var chamber := (drum.hammer + step) % count
		var id := drum.module_at(chamber)
		if id == ModuleDb.NONE or ModuleDb.always_overclocked(id) or ModuleDb.is_passive(id) or drum.is_overclocked(id):
			continue
		return chamber
	return -1


## True when card `id` offered in `run` overclocks a module as it is taken (on_drum before
## the take: «Перепрошивка», or the style's first card with no source in `drum`) - the card
## has to say so.
static func overclocks_on_take(run: RunState, id: StringName, drum: Drum) -> bool:
	if id == &"overload":
		return true
	if Styles.style_of(id) != PSYCH or run == null or has_source(drum):
		return false
	for taken in run.upgrades:
		if Styles.style_of(StringName(taken)) == PSYCH and int(run.upgrades[taken]) > 0:
			return false
	return true


## `card` (CardChoiceScreen's) with its note of the overclock it makes as it is taken
## (CARD_NOTE_OVERCLOCK with the module's name; «Перепрошивка» with none to overclock
## CARD_NOTE_OVERCLOCK_NONE), "note_overclock" true; the card as it was otherwise.
static func noted(card: Dictionary, run: RunState, drum: Drum) -> Dictionary:
	var id := StringName(card.get("id", &""))
	if drum == null or not overclocks_on_take(run, id, drum):
		return card
	var chamber := overload_target(drum)
	if chamber < 0 and id != &"overload":
		return card
	var out := card.duplicate()
	out["note"] = Strings.of(&"CARD_NOTE_OVERCLOCK") % _title(drum.module_at(chamber)) if chamber >= 0 else Strings.of(&"CARD_NOTE_OVERCLOCK_NONE")
	out["note_overclock"] = true
	return out


## A module's name on the screen (its id with no def).
static func _title(id: StringName) -> String:
	var def := ModuleDb.get_def(id)
	return def.title if def != null else String(id)
