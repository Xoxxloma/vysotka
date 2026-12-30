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


## The run's drum with `ids` beside its first module, the ids in their chambers' order.
func _load_drum(ids: Array[StringName]) -> Array[StringName]:
	for id in ids:
		for chamber in _drum().drum.chamber_count():
			if _drum().can_install(chamber, id):
				_drum().install(chamber, id)
				break
	return _drum().drum.module_ids()


## `id` raised to the tier's ceiling.
func _grow(id: StringName) -> void:
	while _drum().drum.raise_level(id, _drum().drum.level_cap):
		pass


## The run's chamber's own passive `index` (from 0) of those its first drum has not.
func _spare(index: int = 0) -> StringName:
	return AugmentDraw.fresh(_drum().drum)[index]


## What a drum holds: its chambers' modules with their levels.
func _held() -> Array:
	var drum := _drum().drum
	return range(drum.chamber_count()).map(func(at: int) -> Array: return [drum.module_at(at), drum.level_at(at)])


## The Accountant: a module out of the drum, its chamber empty at the level it had; another one a level up. A trophy is
## neither given nor raised.
func test_the_chip_keeper_takes_a_module_for_a_level() -> bool:
	await _meet(&"chip_keeper", 118302)
	var grown := _spare()
	var plain := _spare(1)
	var ids := _load_drum([grown, plain])
	var drum := _drum().drum
	var trophy := ModuleDb.trophies_of_tier(1, false)[0]
	check(_drum().take_trophy(trophy) >= 0, "control: a trophy")
	_grow(grown)
	drum.hammer = 0
	var before := _held()
	var scrap := _director.run.scrap
	_take()
	check_eq(_offer.options(), [grown] as Array[StringName], "never the run's chamber, the trophy or the one left to raise")
	for card in _offer.cards:
		var id: StringName = card["id"]
		check_eq([card["level_from"], card["level"]], [drum.level_of(id), drum.level_of(id)], "%s as it stands" % id)
		check_eq(card["place"], ids.find(id), "%s: the chamber it stands in" % id)
	check(_offer.choose(grown), "one given")
	check_eq(_offer.options(), [plain] as Array[StringName], "then one of the others to raise, the chamber at its ceiling")
	check(_offer.cards.all(func(card: Dictionary) -> bool: return card["level_from"] == 1 and card["level"] == 2 and card["place"] == ids.find(card["id"])), "each with its rise and its chamber")
	check_eq(_held(), before, "nothing gone before the second choice")
	var deal := _pick(plain)
	check_eq(_held(), [[ModuleDb.NONE, 3], [plain, 2]] + before.slice(2), "the given one's chamber empty, its level kept (§8яяг.5), the other a level up")
	check_eq([drum.own_chamber(), drum.own_level()], [ids[0], 3], "the run's chamber as it was")
	check(not drum.is_empty_chamber(drum.hammer), "the hammer on from it")
	check(drum.trophy_slots().has(trophy) and drum.level_of(trophy) == 1, "the trophy as it was")
	check_eq(_director.run.scrap, scrap, "no scrap in it")
	check(deal.choice == ResidentDeal.PICKED and deal.given_up == grown and deal.gift == plain, "told")
	return true


## She takes only what leaves one to raise, never the run's chamber; the chamber alone - nothing.
func test_the_chip_keeper_leaves_one_to_raise() -> bool:
	await _meet(&"chip_keeper", 118302)
	var rows := _director.services.events.event_rows()
	check(not rows.is_empty() and rows.all(func(row: Dictionary) -> bool: return not row["on"]), "§8яяг.2 the run's chamber alone: nothing to give: %s" % [rows])
	var given := _spare()
	var kept := _spare(1)
	var ids := _load_drum([given, kept])
	_take()
	check_eq(_offer.options(), [given, kept] as Array[StringName], "either of the two to raise, the one that fires stays")
	check(_offer.choose(given), "given")
	_pick(kept)
	check_eq(_drum().drum.module_ids(), [ids[0], kept] as Array[StringName], "the chamber and the raised one in the drum")
	check_eq(_drum().drum.level_of(kept), 2, "it grew")
	return true


## With every one at its ceiling she trades one for a new one, which stands at its place's level (§8яяг.5).
func test_the_chip_keeper_with_nothing_to_raise() -> bool:
	await _meet(&"chip_keeper", 118302)
	var old := _spare()
	var first := _load_drum([old])[0]
	_grow(old)
	_take()
	check_eq(_augments.size(), roundi(Knob.default_of(&"event/chip_keeper/choice")), "every module at the ceiling: new ones to choose from")
	check(_director.services.rewards.take_augment(_augments[0], 0), "taken")
	check_eq(_drum().drum.module_ids(), [first, _augments[0]] as Array[StringName], "the old one gone")
	check_eq(_drum().drum.level_of(_augments[0]), 3, "the new one at its place's level")
	return true


## Neither of her choices is left by Esc; cut short between them (the room gone) the drum is as it was.
func test_the_chip_keeper_cut_short_takes_nothing() -> bool:
	await _meet(&"chip_keeper", 118302)
	var given := _spare()
	_load_drum([given, _spare(1)])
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
