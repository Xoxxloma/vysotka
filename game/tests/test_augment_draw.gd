## Rules §8яяг: a run is played with one chamber, and its choices bring that chamber's own passives - new ones and the
## held ones a level up; the levels are the drum's places' and grow with the tiers; the chamber itself never comes.
extends TestCase

const LINES := preload("res://drum/module_lines.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const LEVEL := preload("res://ui/card_level.gd")
const SAID := preload("res://tests/stubs/said.gd")
const DRAWS := 200
const IN_A_ROW := 1000
const RUNS := 100
## §8яяг.4: the choice after a tier's first fight and its two elites'.
const CHOICES_A_TIER := 3
const PLACES := Drum.CHAMBERS - 1


## The drum of `chamber` with `held` beside it, as tier `tier` opens its levels.
func _drum(chamber: StringName, held: Array[StringName] = [], tier: int = 1) -> Drum:
	var layout: Array[StringName] = [chamber]
	layout.append_array(held)
	while layout.size() < Drum.CHAMBERS:
		layout.append(Drum.EMPTY)
	var drum := Drum.new()
	drum.setup_augments(layout)
	drum.open_levels(Tiers.def(tier).drum_level)
	return drum


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## The card `id` taken as the hero takes it: a level up, into an empty place, on a full drum in place of another.
static func _take(drum: Drum, id: StringName, rng: RandomNumberGenerator) -> void:
	if LEVELS.is_raise(drum, false, id):
		drum.raise_level(id, drum.level_cap)
		return
	var at: Array[int] = []
	for chamber in drum.chamber_count():
		if drum.can_install(chamber, id):
			at.append(chamber)
	drum.install(at[rng.randi_range(0, at.size() - 1)], id)


## Every chamber's own passive has its words; one without an effect yet is in no choice; its card says its level.
func test_the_six_chambers_and_their_passives() -> bool:
	var owns: Array[StringName] = []
	for chamber in ModuleDb.start_chambers():
		for row: Dictionary in ModuleDb.OWN_ROWS[chamber]:
			owns.append(row["id"])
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
			var line := str(card["line"])
			check(not LEVEL.info(card).is_empty() and not line.is_empty() and not line.contains("{"), "%s: its level on its card, its words: %s" % [def.id, line])
			check_eq(SAID.whose(line, owns), [own] as Array[StringName], "%s: its own words, no other's: «%s»" % [def.id, line])
			check(def.numbers.is_empty() == (line == def.text), "%s: its level's numbers in them" % def.id)
			check(ChamberIcon.has_icon(def.id), "%s: a picture, its chamber's till its own" % def.id)
	return true


## Rules §8яяг.24: «Воронка» throws nobody, «Кувалда» has nothing to throw harder - one held, the other never comes; with
## neither held both may.
func test_a_passive_is_not_offered_beside_one_it_does_nothing_with() -> bool:
	for pair: Array in [[&"wave_pull", &"wave_wall"], [&"wave_wall", &"wave_pull"]]:
		var held: StringName = pair[0]
		var other: StringName = pair[1]
		var drum := _drum(&"wave", [held] as Array[StringName], 2)
		for seed_value in DRAWS:
			check(not AugmentDraw.offer(drum, _rng(seed_value)).has(other), "%s held: no %s" % [held, other])
			check(not AugmentDraw.offer_new(drum, _rng(seed_value), 3).has(other), "%s held, an exchange: no %s" % [held, other])
	check(AugmentDraw.fresh(_drum(&"wave")).has(&"wave_pull") and AugmentDraw.fresh(_drum(&"wave")).has(&"wave_wall"), "neither held: both")
	for chamber: StringName in ModuleDb.OWN_ROWS:
		for id in ModuleDb.own_passives(chamber):
			for named in ModuleDb.get_def(id).not_with:
				check(ModuleDb.own_passives(chamber).has(named), "%s names %s: the same chamber's" % [id, named])
	return true


func test_every_card_is_the_chamber_s_own_passive() -> bool:
	for tier: int in [1, 2, 3, 4]:
		for chamber in ModuleDb.start_chambers():
			var own := ModuleDb.own_passives(chamber)
			var drum := _drum(chamber, own.slice(0, 2), tier)
			for seed_value in DRAWS:
				var ids := AugmentDraw.offer(drum, _rng(seed_value))
				check_eq(ids.size(), 3, "tier %d, %s: three cards (seed %d)" % [tier, chamber, seed_value])
				check(ids.all(own.has) and ids.all(func(id: StringName) -> bool: return ids.count(id) == 1), "tier %d, %s: its own, different: %s" % [tier, chamber, ids])
	return true


## Tier 1 raises nothing; from tier 2 one new, one level, the third either as likely; a full drum's two levels and one new.
func test_what_the_three_cards_are() -> bool:
	for chamber in ModuleDb.start_chambers():
		var own := ModuleDb.own_passives(chamber)
		check(_kinds(_drum(chamber, own.slice(0, 2), 1)).keys() == [3], "%s, tier 1: three new" % chamber)
		var with_room := _kinds(_drum(chamber, own.slice(0, 2), 2))
		var one_new: int = with_room.get(1, 0)
		check_near(float(one_new) / DRAWS, 0.5, "%s, tier 2, a place free: one new or two, as often: %s" % [chamber, with_room], 0.12)
		check_eq(with_room.get(1, 0) + with_room.get(2, 0), DRAWS, "%s: no other share" % chamber)
		check(_kinds(_drum(chamber, own.slice(0, PLACES), 2)).keys() == [1], "%s, a full drum: two levels and one new" % chamber)
		var grown := _drum(chamber, own.slice(0, 2), 2)
		for id: StringName in own.slice(0, 2):
			grown.raise_level(id, grown.level_cap)
		check(_kinds(grown).keys() == [3], "%s: nothing to raise, three new" % chamber)
	return true


## How many of the choices of `drum` bring so many new ones.
static func _kinds(drum: Drum) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for seed_value in DRAWS:
		var fresh := AugmentDraw.offer(drum, _rng(seed_value)).filter(func(id: StringName) -> bool: return not drum.module_ids().has(id)).size()
		out[fresh] = out.get(fresh, 0) + 1
	return out


## One drum on through a thousand choices, a card at random taken from each, on every tier: there is always one.
func test_a_thousand_choices_in_a_row_and_none_empty() -> bool:
	for tier: int in [1, 2, 3, 4]:
		for chamber in ModuleDb.start_chambers():
			var rng := _rng(tier)
			var drum := _drum(chamber, [], tier)
			var empty := 0
			for turn in IN_A_ROW:
				var ids := AugmentDraw.offer(drum, rng)
				if ids.is_empty():
					empty += 1
				else:
					_take(drum, ids[rng.randi_range(0, ids.size() - 1)], rng)
			check_eq(empty, 0, "tier %d, %s: a choice with nothing in it" % [tier, chamber])
			check_eq(drum.module_at(0), chamber, "tier %d: the chamber where it was" % tier)
	return true


## The build is there by the end of tier 2: he who takes the new ones has filled the drum, he who takes any has more than
## three of a chamber's own in most runs.
func test_more_than_three_own_by_the_end_of_tier_2() -> bool:
	for chamber in ModuleDb.start_chambers():
		var more := 0
		for index in RUNS:
			check_eq(_held_after_two_tiers(chamber, index, true), PLACES, "%s, run %d: the new ones taken - no place left empty" % [chamber, index])
			more += 1 if _held_after_two_tiers(chamber, index, false) > 3 else 0
		check(more > RUNS * 0.5, "%s: a card at random each time - more than three in %d runs of %d" % [chamber, more, RUNS])
	return true


static func _new_first(drum: Drum, ids: Array[StringName]) -> StringName:
	for id in ids:
		if not drum.module_ids().has(id):
			return id
	return ids[0]


func _held_after_two_tiers(chamber: StringName, index: int, new_first: bool) -> int:
	var rng := _rng(index)
	var drum := _drum(chamber)
	for tier: int in [1, 2]:
		drum.open_levels(Tiers.def(tier).drum_level)
		for turn in CHOICES_A_TIER:
			var ids := AugmentDraw.offer(drum, rng)
			_take(drum, _new_first(drum, ids) if new_first else ids[rng.randi_range(0, ids.size() - 1)], rng)
	return drum.module_ids().size() - 1


## A resident's exchange and the radio's wave: new ones alone, whatever could be raised.
func test_an_exchange_offers_new_ones_alone() -> bool:
	var own := ModuleDb.own_passives(&"rail")
	var drum := _drum(&"rail", own.slice(0, 3), 3)
	for seed_value in 50:
		var ids := AugmentDraw.offer_new(drum, _rng(seed_value), 3)
		check(ids.size() == 3 and ids.all(own.has) and not ids.any(drum.module_ids().has), "three new ones of its own: %s" % [ids])
	return true


func test_the_one_chamber_is_neither_replaced_nor_given() -> bool:
	var own := ModuleDb.own_passives(&"rail")
	var drum := _drum(&"rail", own.slice(0, PLACES))
	check(not drum.can_install(0, own[PLACES]), "a full drum: nothing goes over the one that fires")
	check(drum.can_install(1, own[PLACES]), "over a passive - as ever")
	check(not drum.can_exchange(0, own[PLACES]) and not drum.can_exchange(0, Drum.EMPTY), "not exchanged, not given")
	check(not AugmentDraw.chambers_held(drum).has(0), "the storekeeper does not take it")
	var two := _drum(&"rail", [&"wave"] as Array[StringName])
	check(two.can_exchange(0, own[0]), "control: with another that fires it is one of the drum's")
	return true
