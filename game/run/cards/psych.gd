## Rules §8яу.17-18 (task 50, slice 2; docs/catalog.md, the author's names - task 50,
## «Имена»): the fourth style's step-2 cards (`psych`, «Любитель хрома» - Styles.NAMES)
## and its rung. The contract: StyleCards. Its strength is the psychosis over the
## floor (DrumController.psychosis_over_floor: 0 after a rest and a breakdown);
## the cards lay knobs PsychEffects reads in the fight (run/psych_effects.gd), the
## old «Без тормозов» and «Препарат Н-7» too (Upgrades, reworked here by §8яу.18).
## «Перепрошивка» acts as it is taken (overload(): the director's take_upgrade), and so
## does the run's first card of the style with no source of psychosis (on_drum(), §8яц.4).
## Task 67: the cards' levels 1-3 by their knobs `_l2`, `_l3` (the critic's table); a
## level of «Перепрошивка» overclocks one more chamber as it is taken.
extends RefCounted

const PSYCH := &"psych"
const ROWS: Array[Dictionary] = [
	{"id": &"overload", "title": "Перепрошивка", "style": PSYCH,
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
## the gain, POWERED); the thresholds, the seconds and the rung's ×1.3 never grow.
const TUNING: Dictionary[StringName, float] = {
	## «Амплитуда»: +1 / +1.5 / +2 % a unit (psy/reach_max the most); task 81.3 - the push too.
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
	## «Замыкание»: 100 / 125 / 150 to each (its 200 «эталонное» gone), once in 30 / 30 / 25 s.
	&"upgrade/on_demand": 66.7,
	&"upgrade/on_demand_l2": 125.0 / 1.5,
	&"upgrade/on_demand_l3": 100.0,
	&"on_demand/every": 30.0,
	&"on_demand/every_l3": 25.0,
	&"psy/rung": 1.3,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/sweep_per": Upgrades.Gain.ADD, &"upgrade/comedown_fists": Upgrades.Gain.ADD,
	&"upgrade/comedown_taken": Upgrades.Gain.DOWN, &"upgrade/haze_stun": Upgrades.Gain.ADD,
	&"upgrade/numb_per": Upgrades.Gain.ADD, &"upgrade/on_demand": Upgrades.Gain.COUNT,
}
## Its systems' knobs at a level, laid on them (SET) by the card at its level.
const LEVELED: Dictionary[StringName, Array] = {
	&"comedown": [&"comedown/sec"], &"haze": [&"haze/from", &"haze/every"], &"numb": [&"numb/max"],
	&"on_demand": [&"on_demand/every"],
}
## The share a unit over the floor reads as a whole percent within this.
const WHOLE := 0.02


## The card's line by its knobs at its level (the catalog's word for word: at power
## 1.5 its «в игре», at 1 its «сила 1»).
static func line(id: StringName) -> String:
	match id:
		&"sweep":
			return "Чем выше психоз, тем дальше и шире бьёт кулак и дальше отбрасывает: +%s." % per_units(Upgrades.powered(&"upgrade/sweep_per") * ladder(), 1)
		&"comedown":
			return "Урон кулака +%d%%, входящий урон −%d%%. %s с после срыва или укола ампулы." % [
				Upgrades._percent(Upgrades.powered(&"upgrade/comedown_fists") * ladder()), Upgrades._percent((1.0 - Upgrades.powered(&"upgrade/comedown_taken")) * ladder()),
				_seconds(Upgrades.leveled(&"comedown/sec", &"comedown"))]
		&"haze":
			return "Враг, ударивший героя, оглушён на %s с. При психозе от %d, не чаще раза в %s с." % [
				_seconds(Upgrades.powered(&"upgrade/haze_stun") * ladder()), roundi(Upgrades.leveled(&"haze/from", &"haze")), _seconds(Upgrades.leveled(&"haze/every", &"haze"))]
		&"numb":
			return "Чем выше психоз, тем меньше входящий урон: −%s, до −%d%%." % [per_units(Upgrades.powered(&"upgrade/numb_per") * ladder(), 4), Upgrades._percent(Upgrades.leveled(&"numb/max", &"numb"))]
		&"on_demand":
			return "Срыв бьёт каждого врага на экране на %d, не чаще раза в %s с." % [roundi(Upgrades.powered(&"upgrade/on_demand") * ladder()), _seconds(Upgrades.leveled(&"on_demand/every", &"on_demand"))]
		&"resonance":
			return "«Без тормозов», «Препарат Н-7», «Амплитуда» и «Нейроблок» сильнее в %s раза." % _seconds(Upgrades.tuned(&"psy/rung"))
	return ""


## §8яу.45 (task 58; the scriptwriter's 67.4): with the psychosis ladder on its cards'
## numbers × `ladder/psych_cards` (PsychEffects.card_scale) - their lines say them so.
static func ladder() -> float:
	return float((load("res://run/psych_effects.gd") as GDScript).call(&"card_scale"))


## Task 81.3: «Препарат Н-7»'s own cap (PsychEffects' psy/held_max) - its card says it.
static func held_max() -> float:
	return float((load("res://run/psych_effects.gd") as GDScript).call(&"tuned", &"psy/held_max"))


## «3% за каждые 4 над кобальтом» («за единицу» at one) of a share `rate` a unit: by
## `base` units when that gives a whole percent, else by the fewest that do (task 67.4:
## the scriptwriter's one formula of the psychosis' cards).
static func per_units(rate: float, base: int) -> String:
	var units := base
	if absf(rate * units * 100.0 - roundf(rate * units * 100.0)) > WHOLE:
		for each in range(1, 11):
			if absf(rate * each * 100.0 - roundf(rate * each * 100.0)) <= WHOLE:
				units = each
				break
	return "%d%% за %s над кобальтом" % [roundi(rate * units * 100.0), "единицу" if units == 1 else "каждые %d" % units]


static func units_word(units: int) -> String:
	if units == 1:
		return "каждую единицу"
	if units % 10 >= 2 and units % 10 <= 4 and (units % 100 < 12 or units % 100 > 14):
		return "каждые %d единицы" % units
	return "каждые %d единиц" % units


static func _seconds(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0").replace(".", ",")


## Its cards' knobs for PsychEffects (Upgrades.apply's `add`): the rates a unit over
## the floor, the switches with their numbers; the rung's factor.
static func apply(taken: Dictionary, add: Callable) -> void:
	var has := func(id: StringName) -> bool: return int(taken.get(id, 0)) > 0
	if has.call(&"sweep"):
		add.call(&"psy/reach_per", Tuning.Op.ADD, Upgrades.powered(&"upgrade/sweep_per"))
	if has.call(&"comedown"):
		add.call(&"psy/comedown_fists", Tuning.Op.SET, Upgrades.powered(&"upgrade/comedown_fists"))
		add.call(&"psy/comedown_taken", Tuning.Op.SET, Upgrades.powered(&"upgrade/comedown_taken"))
	if has.call(&"haze"):
		add.call(&"psy/haze_stun", Tuning.Op.SET, Upgrades.powered(&"upgrade/haze_stun"))
	if has.call(&"numb"):
		add.call(&"psy/taken_per", Tuning.Op.ADD, Upgrades.powered(&"upgrade/numb_per"))
	if has.call(&"on_demand"):
		add.call(&"psy/on_demand", Tuning.Op.SET, Upgrades.powered(&"upgrade/on_demand"))
	if has.call(&"resonance"):
		add.call(&"psy/rung_scale", Tuning.Op.SET, Upgrades.tuned(&"psy/rung"))
	for id: StringName in LEVELED:
		if has.call(id):
			for key: StringName in LEVELED[id]:
				add.call(key, Tuning.Op.SET, Upgrades.leveled(key, id))


## What a card does to the run as it is taken (Styles.take): «Перепрошивка» needs
## the drum - the director's take_upgrade calls overload().
static func on_take(_run: RunState, _id: StringName) -> void:
	pass


## What card `id` taken in `run` does to the drum (the director's take_upgrade and
## grant_upgrade): «Перепрошивка» its overload(); §8яц.4 (task 59.5, the author: «первая
## карта перепрошивает») - the run's first card of the style, with no source of
## psychosis in the drum (no overclocked augmentation in a chamber), the same: it
## works at once, never empty at psychosis 0. The chamber overclocked, -1 none.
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
	# Task 67: a level up of it is no first card (Styles.take put it in cards_taken again).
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
## (none overclocked always; §8яу.4а, task 64.5: a firing one, never a passive).
## The chamber it overclocked, -1 none.
static func overload(drum: Drum) -> int:
	var chamber := overload_target(drum)
	if chamber >= 0 and drum.overclock(drum.module_at(chamber)):
		return chamber
	return -1


## Task 62.3: the chamber overload() would overclock in `drum` now, nothing changed
## (-1 none) - the card says it before it is taken.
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


## Task 62.3 (the author: «пикаю карточку с эффектом импланта - она сразу разгоняет
## имплант (но нигде это не указано)»): card `id` offered in `run` overclocks a module as it
## is taken (on_drum before the take: «Перепрошивка», or the style's first card with no
## source in `drum`).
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
