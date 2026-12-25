## The residents of tier 3 (rules §8ш.9): what each one's deal takes, what it gives, till when.
extends "res://tests/resident_case.gd"

const ALARM := preload("res://run/alarm.gd")


## An upgrade that may still grow at this stage of the cards.
static func _growing() -> StringName:
	for id in Upgrades.pool():
		if Upgrades.LEVELS.has_levels(id) and Upgrades.LEVELS.cap(id) > 1:
			return id
	return &""


## The Deputy: one of the upgrades taken a level up, the cobalt up; with nothing to raise - a new one
## for the same.
func test_the_deputy_raises_an_upgrade_for_cobalt() -> bool:
	await _meet(&"deputy", 118301)
	_director.run.upgrades.clear()
	var cobalt := _drum().psychosis_floor()
	var paid := _take()
	check_eq(_upgrades.size(), Upgrades.choice_size(), "nothing taken: another's copy, new ones to choose from")
	check(_director.services.rewards.take_upgrade(_upgrades[0]) and _director.run.card_level(_upgrades[0]) >= 1, "one of them his")
	check_near(_drum().psychosis_floor() - cobalt, Knob.default_of(&"event/deputy/floor"), "the same cobalt")
	check_near(paid.cobalt, Knob.default_of(&"event/deputy/floor"), "and told")
	_director.run.upgrades.clear()
	await _enter_his_room(&"deputy")
	var id := _growing()
	check(id != &"", "control: a card that may grow")
	_director.run.upgrades[id] = 1
	Upgrades.apply(_director.run.upgrades)
	check(_open(), "one to raise: open")
	var floor_before := _drum().psychosis_floor()
	_take()
	check_eq(_offer.options() if _offer != null else [], [id] as Array[StringName], "the ones that may grow")
	check_eq(_director.run.card_level(id), 1, "nothing before the choice")
	var deal := _pick(id)
	check_eq(_director.run.card_level(id), 2, "a level up")
	check_near(_drum().psychosis_floor() - floor_before, Knob.default_of(&"event/deputy/floor"), "the cobalt up")
	check(deal.choice == ResidentDeal.PICKED and deal.upgrade == id, "and told")
	return true


## The run's drum with `ids` beside its first module, the modules' ceiling at level 2; the ids in their chambers' order.
func _load_drum(ids: Array[StringName]) -> Array[StringName]:
	_director.run.unlock_stage = 2
	for id in ids:
		for chamber in _drum().drum.chamber_count():
			if _drum().can_install(chamber, id):
				_drum().install(chamber, id)
				break
	return _drum().drum.module_ids()


## An active module the run's first drum has not, and a passive one.
func _spare(passive: bool) -> StringName:
	var ids := ModuleDb.passive_ids() if passive else ModuleDb.augment_actives()
	return ids.filter(func(id: StringName) -> bool: return not _drum().drum.module_ids().has(id))[0]


## What a drum holds: its chambers' modules with their levels.
func _held() -> Array:
	var drum := _drum().drum
	return range(drum.chamber_count()).map(func(at: int) -> Array: return [drum.module_at(at), drum.level_at(at)])


## The Accountant: any module out of the drum with its level, its chamber empty; another one a level up. A trophy is
## neither given nor raised.
func test_the_chip_keeper_takes_a_module_for_a_level() -> bool:
	await _meet(&"chip_keeper", 118302)
	var active := _spare(false)
	var passive := _spare(true)
	var ids := _load_drum([active, passive])
	var drum := _drum().drum
	var first := ids[0]
	var trophy := ModuleDb.trophies_of_tier(1)[0]
	check(_drum().take_trophy(trophy) >= 0 and drum.raise_level(active, 2), "control: a trophy, an active one at the ceiling")
	drum.hammer = 1
	var before := _held()
	var scrap := _director.run.scrap
	_take()
	check_eq(_offer.options(), ids, "any of the drum's to give, no trophy")
	for card in _offer.cards:
		var id: StringName = card["id"]
		check_eq([card["level_from"], card["level"]], [drum.level_of(id), drum.level_of(id)], "%s as it stands" % id)
		check_eq(card["place"], ids.find(id) + 1, "%s: the chamber it stands in" % id)
	check(_offer.choose(active), "one given")
	check_eq(_offer.options(), [first, passive] as Array[StringName], "then one of the others to raise")
	check(_offer.cards.all(func(card: Dictionary) -> bool: return card["level_from"] == 1 and card["level"] == 2 and card["place"] == ids.find(card["id"]) + 1), "each with its rise and its chamber")
	check_eq(_held(), before, "nothing gone before the second choice")
	var deal := _pick(passive)
	check_eq(_held(), [[first, 1], [ModuleDb.NONE, 0], [passive, 2]] + before.slice(3), "the given one's chamber empty, the other a level up")
	check(not drum.is_empty_chamber(drum.hammer), "the hammer on from it")
	check(drum.has_trophy(trophy) and drum.level_of(trophy) == 1, "the trophy as it was")
	check_eq(_director.run.scrap, scrap, "no scrap in it")
	check(deal.choice == ResidentDeal.PICKED and deal.given_up == active and deal.gift == passive, "told")
	return true


## She takes only what leaves one that fires and one to raise; with no such pair - a module of the
## drum for a new one, the drum's own first one too, and what comes in its place fires.
func test_the_chip_keeper_leaves_one_that_fires_and_one_to_raise() -> bool:
	await _meet(&"chip_keeper", 118302)
	var alone := _drum().drum.module_ids()[0]
	for seed_value in 20:
		_director.resident().deal = &""
		_take()
		check(_augments.size() == 3 and not _augments.any(ModuleDb.is_passive), "one module: three that fire for it: %s" % [_augments])
		if seed_value < 19:
			_director.services.rewards.leave_augments()
	check_eq(_director.services.rewards.augment_chambers(_augments[0]), [0] as Array[int], "into its chamber alone")
	check(_director.services.rewards.take_augment(_augments[0], 0), "taken")
	check_eq(_drum().drum.module_ids(), [_augments[0]] as Array[StringName], "one for one")
	_drum().exchange(0, alone)
	await _enter_his_room(&"chip_keeper")
	var passive := _spare(true)
	var first := _load_drum([passive])[0]
	var drum := _drum().drum
	_take()
	check_eq(_offer.options(), [passive] as Array[StringName], "the only one that fires stays")
	check(_offer.choose(passive), "given")
	_pick(first)
	check_eq(_held()[0], [first, 2], "it grows")
	check_eq(drum.module_ids(), [first] as Array[StringName], "alone in the drum")
	return true


## The one module below its ceiling is not hers to take; with every one at it she trades one for a
## new one.
func test_the_chip_keeper_with_nothing_to_raise() -> bool:
	await _meet(&"chip_keeper", 118302)
	var active := _spare(false)
	var first := _load_drum([active])[0]
	check(_drum().drum.raise_level(active, 2), "control: one at the ceiling")
	_take()
	check_eq(_offer.options(), [active] as Array[StringName], "the only one to raise is not given")
	check(_drum().drum.raise_level(first, 2), "control: the last one at the ceiling")
	tree.paused = false
	await _enter_his_room(&"chip_keeper")
	_take()
	check_eq(_augments.size(), roundi(Knob.default_of(&"event/chip_keeper/choice")), "every module at the ceiling: new ones to choose from")
	check(_director.services.rewards.take_augment(_augments[0], 1), "taken")
	check_eq(_drum().drum.module_ids(), [first, _augments[0]] as Array[StringName], "the old one gone")
	return true


## Neither of her choices is left by Esc; cut short between them (the room gone) the drum is as it was.
func test_the_chip_keeper_cut_short_takes_nothing() -> bool:
	await _meet(&"chip_keeper", 118302)
	var given := _spare(false)
	_load_drum([given, _spare(true)])
	var before := _held()
	_take()
	for step in 2:
		var screen := _scene.overlay.screen(CARD_OFFER.KIND)
		screen.back()
		check(screen.is_open() and not _offer.answered(), "choice %d: Esc leaves it on" % (step + 1))
		if step == 0:
			check(_offer.choose(given), "one given")
	_told.clear()
	tree.paused = false
	await _next_fight()
	check_eq(_held(), before, "the drum as it was")
	check(_told.is_empty(), "and nothing told")
	return true


## Window No. 7: a choice of upgrades now; the next fighting room with no decree of its own gets one of the tier's, the
## one after it none.
func test_window_seven_gives_a_paper_and_a_decree() -> bool:
	await _meet(&"window_seven", 118303)
	for room in _director.plan().rooms:
		room["decree"] = &""
	_take()
	check_eq(_upgrades.size(), Upgrades.choice_size(), "the choice of upgrades at once")
	check(not _upgrades.is_empty() and _director.services.rewards.take_upgrade(_upgrades[0]), "one taken")
	await _next_fight()
	var id := _director.decree_id()
	check(Decree.open_on(_tier()).has(id), "the next fight under a decree of the tier's: «%s»" % id)
	await _win()
	await _next_fight()
	check_eq(_director.decree_id(), &"", "one room only")
	return true


## With every fighting room ahead under a decree already, the paper would cost nothing: grey.
## No fight ahead that could have a decree: the paper at once all the same, the decree on the next tier's first fight.
func test_window_seven_with_no_room_for_a_decree() -> bool:
	await _meet(&"window_seven", 118304)
	for room in _director.plan().rooms:
		room["decree"] = Decree.open_on(_tier())[0]
	check(_open(), "open")
	var text: String = _row()["text"]
	check(text.contains("следующего яруса"), "says when: «%s»" % text)
	_take()
	check_eq(_upgrades.size(), Upgrades.choice_size(), "the choice of upgrades at once")
	check(not _upgrades.is_empty() and _director.services.rewards.take_upgrade(_upgrades[0]), "one taken")
	await _leave_tier()
	for room in _director.plan().rooms:
		room["decree"] = &""
	await _next_fight()
	var id := _director.decree_id()
	check(Decree.open_on(_tier() + 1).has(id), "the next tier's first fight under a decree of its: «%s»" % id)
	await _win()
	await _next_fight()
	check_eq(_director.decree_id(), &"", "one room only")
	return true


## The Overtime Sleeper: health back, no more than he is short of; the tier's crowd a rung heavier till its end, the save's alarm as it was.
func test_the_sleeper_heals_and_wakes_the_alarm() -> bool:
	await _meet(&"overtime_sleeper", 118305)
	var health := _health()
	var slept := health.max_hp * Knob.default_of(&"event/overtime_sleeper/hp_share")
	check(slept < health.max_hp - 20.0, "control: less than the whole")
	health.hp = 20.0
	var rungs := ALARM.rungs(_director.run)
	var waves := ALARM.count_scale(_director.run, 5)
	var kept := ALARM.saved(_tier()).level
	var deal := _take()
	check_near(health.hp, 20.0 + slept, "health back")
	check_near(deal.hp_gained, slept, "and told")
	var up := roundi(Knob.default_of(&"event/overtime_sleeper/alarm"))
	check_eq(ALARM.rungs(_director.run) - rungs, up, "the tier's alarm up")
	check_eq(deal.alarm, up, "and told")
	check(ALARM.count_scale(_director.run, 5) > waves, "more of them to come")
	check_eq(ALARM.saved(_tier()).level, kept, "the save's alarm as it was")
	await _next_fight()
	check_eq(ALARM.rungs(_director.run) - rungs, up, "in the rooms after")
	await _leave_tier()
	check_eq(_director.run.alarm_shift, 0, "gone with the tier")
	return true


## The rung he wakes is the tier's boss's too: his health a step of the alarm up from the next room on.
func test_the_sleeper_wakes_the_boss_too() -> bool:
	await _meet(&"overtime_sleeper", 118305)
	var key := Tiers.def(_tier()).boss.hp_key
	ALARM.enter(_director.run, 0)
	var before := Tuning.f(key, Knob.default_of(key))
	_take()
	ALARM.enter(_director.run, 0)
	var step := Knob.default_of(&"alarm/boss_step") * Knob.default_of(&"event/overtime_sleeper/alarm")
	check_near(Tuning.f(key, Knob.default_of(key)) - before, Knob.default_of(key) * step, "a rung heavier")
	ALARM.clear()
	return true


## Short of less than a sleep gives he is full, no more; all but whole he sleeps ahead - the most of it up for the run.
func test_the_sleeper_heals_no_higher_than_full() -> bool:
	await _meet(&"overtime_sleeper", 118305)
	var health := _health()
	var short := health.max_hp * (1.0 - Knob.default_of(&"event/overtime_sleeper/full_from")) + 1.0
	health.hp = health.max_hp - short
	check_near(_take().hp_gained, short, "what he was short of")
	check_near(health.hp, health.max_hp, "full")
	await _enter_his_room(&"overtime_sleeper")
	var most := health.max_hp
	health.hp = most
	var more := Knob.default_of(&"event/overtime_sleeper/hp_max")
	check_near(_take().hp_max, more, "whole: told")
	check_near(health.max_hp - most, more, "the most of it up")
	check_near(health.hp, health.max_hp, "and full")
	await _leave_tier()
	check_near(health.max_hp - most, more, "past the tier too")
	return true
