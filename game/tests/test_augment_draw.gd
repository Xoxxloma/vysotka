## Rules §8яяг: a run is played with one chamber. What its choices of augmentations bring - one place the chamber's own,
## the others common ones; the choice after the first fight all own; the chamber neither given nor replaced.
extends TestCase

const LINES := preload("res://drum/module_lines.gd")
const LEVEL := preload("res://ui/card_level.gd")
const DRAWS := 400
## The four common ones no choice brings (the task's list).
const SHELVED: Array[StringName] = [&"vent", &"whisper", &"thorns", &"neverov_break"]


func pinned() -> Dictionary:
	# The last opening stage: the levels open (at the first ones no card comes a level up).
	return {&"meta/unlock_stage": 4.0}


func _drum(chamber: StringName, held: Array[StringName] = []) -> Drum:
	var layout: Array[StringName] = [chamber]
	layout.append_array(held)
	while layout.size() < Drum.CHAMBERS:
		layout.append(Drum.EMPTY)
	var drum := Drum.new()
	drum.setup_augments(layout)
	return drum


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Every one of the 36 has its words; the rows without an effect yet are in no choice.
func test_the_six_chambers_and_their_passives() -> bool:
	for chamber in ModuleDb.start_chambers():
		check(not ModuleDb.is_passive(chamber) and not ModuleDb.get_def(chamber).play.is_empty(), "%s fires, its card says how it is played" % chamber)
		for row: Dictionary in ModuleDb.OWN_ROWS[chamber]:
			var own: StringName = row["id"]
			var def := ModuleDb.get_def(own)
			check(def.chamber == chamber and def.passive, "%s of %s" % [def.id, chamber])
			check(not def.title.is_empty() and not def.text.is_empty() and def.letters() != ModuleDef.NO_LETTERS, "%s: its name, its words, its letters" % def.id)
			check_eq(ModuleDb.own_passives(chamber).has(def.id), not def.effect.is_empty(), "%s in the choices only with its effect" % def.id)
			var card := {}
			LINES.offered_card(card, _drum(chamber), def.id)
			check(LEVEL.info(card).is_empty() and str(card["line"]) == def.text, "%s: no level on its card, its words alone" % def.id)
			check(ChamberIcon.has_icon(def.id), "%s: a picture, its chamber's till its own" % def.id)
	return true


func test_one_place_of_a_choice_is_the_chamber_s_own() -> bool:
	for chamber in ModuleDb.start_chambers():
		var drum := _drum(chamber)
		var own := ModuleDb.own_passives(chamber)
		for seed_value in DRAWS:
			var ids := AugmentDraw.offer(drum, _rng(seed_value))
			check_eq(ids.size(), 3, "%s: three cards (seed %d)" % [chamber, seed_value])
			var mine := ids.filter(func(id: StringName) -> bool: return id == chamber or own.has(id))
			check_eq(mine.size(), 1, "%s: one of its own, the others common: %s" % [chamber, ids])
			check(not ids.any(func(id: StringName) -> bool: return id != chamber and not ModuleDb.is_passive(id)), "%s: no other chamber that fires: %s" % [chamber, ids])
			check(not ids.any(func(id: StringName) -> bool: return SHELVED.has(id)), "%s: none of the shelved: %s" % [chamber, ids])
	return true


## 65 in a hundred of the own places a passive, the rest the chamber's level; where one has nothing the other.
func test_the_own_place_s_shares() -> bool:
	var drum := _drum(&"wave")
	var levels := 0
	for seed_value in DRAWS * 5:
		if AugmentDraw.offer(drum, _rng(seed_value)).has(&"wave"):
			levels += 1
	check_near(float(levels) / (DRAWS * 5), 0.35, "the chamber's level in 35 % of the choices", 0.04)
	while drum.raise_level(&"wave", 3):
		pass
	for seed_value in 50:
		var ids := AugmentDraw.offer(drum, _rng(seed_value))
		check(not ids.has(&"wave") and ids.any(func(id: StringName) -> bool: return ModuleDb.own_passives(&"wave").has(id)), "at its ceiling: a passive of its own always: %s" % [ids])
	return true


## Three of its own in the drum: the own place brings the chamber's next level, at its ceiling a common passive; an
## exchange (no levels) none of the chamber's, till one of the three is given up.
func test_with_three_of_its_own_no_choice_brings_a_fourth() -> bool:
	for chamber in ModuleDb.start_chambers():
		var own := ModuleDb.own_passives(chamber)
		var three := _drum(chamber, own.slice(0, 3))
		var top := _drum(chamber, own.slice(0, 3))
		while top.raise_level(chamber, 3):
			pass
		var two := _drum(chamber, own.slice(0, 2))
		var back := 0
		for seed_value in 60:
			check(AugmentDraw.offer(three, _rng(seed_value)).has(chamber), "%s: its level in the own place (seed %d)" % [chamber, seed_value])
			for ids: Array[StringName] in [AugmentDraw.offer(three, _rng(seed_value)), AugmentDraw.offer(top, _rng(seed_value)), _exchange(three, seed_value)]:
				check(ids.size() == 3 and not ids.any(own.has), "%s: three cards, no fourth of its own: %s" % [chamber, ids])
			back += 1 if _exchange(two, seed_value).any(own.has) else 0
		check_eq(back, 60, "%s: one given up - its own ones are offered again" % chamber)
		check(not AugmentDraw.fresh(three).any(own.has) and AugmentDraw.fresh(two).any(own.has), "%s: the radio's wave alike" % chamber)
		check_eq(AugmentDraw.own(two, _rng(1)).size(), 3, "%s: the early choice as ever" % chamber)
	return true


## What a resident offers in an exchange: new ones only, no levels.
func _exchange(drum: Drum, seed_value: int) -> Array[StringName]:
	return AugmentDraw.offer(drum, _rng(seed_value), 3, &"", 1, 0.0, [] as Array[StringName], &"", false)


## «Дублёр» flies «Стриж» a second time unasked: never with it, with the others it comes.
## The first runs' stages open no levels, and a run may hold every passive of its own: a common one in the place then.
func test_an_own_place_with_nothing_to_bring() -> bool:
	Tuning.set_value(&"meta/unlock_stage", 0.0)
	for seed_value in 50:
		check(not AugmentDraw.offer(_drum(&"wave"), _rng(seed_value)).has(&"wave"), "no level open: a passive of its own")
	check_eq(AugmentDraw.offer(_drum(&"wave", ModuleDb.own_passives(&"wave")), _rng(1)).size(), 3, "neither left: three cards still")
	return true


func test_the_doubler_is_not_the_swift_s() -> bool:
	check(not AugmentDraw.commons(&"lunge").has(&"doubler"), "not with «Стриж»")
	check(AugmentDraw.commons(&"wave").has(&"doubler"), "with another chamber")
	return true


func test_the_choice_after_the_first_fight_is_all_own() -> bool:
	var drum := _drum(&"wave")
	var own := ModuleDb.own_passives(&"wave")
	for seed_value in 30:
		var ids := AugmentDraw.own(drum, _rng(seed_value))
		check_eq(ids.size(), mini(own.size(), 3), "three while there are")
		check(ids.all(own.has), "all the chamber's own: %s" % [ids])
	return true


func test_the_one_chamber_is_neither_replaced_nor_given() -> bool:
	var drum := _drum(&"rail", [&"kinetic", &"nozzle", &"screen", &"counter", &"utilizer"] as Array[StringName])
	check(not drum.can_install(0, &"chapaev"), "a full drum: nothing goes over the one that fires")
	check(drum.can_install(1, &"chapaev"), "over a passive - as ever")
	check(not drum.can_exchange(0, &"chapaev") and not drum.can_exchange(0, Drum.EMPTY), "not exchanged, not given")
	check(not AugmentDraw.chambers_held(drum).has(0), "the storekeeper does not take it")
	var two := _drum(&"rail", [&"wave"] as Array[StringName])
	check(two.can_exchange(0, &"chapaev"), "control: with another that fires it is one of the drum's")
	return true
