## The residents of tier 3 (rules §8ш.9): what each one's deal takes, what it gives, till when, and when it is grey.
extends "res://tests/resident_case.gd"

const ALARM := preload("res://run/alarm.gd")


## An upgrade that may still grow at this stage of the cards.
static func _growing() -> StringName:
	for id in Upgrades.pool():
		if Upgrades.LEVELS.has_levels(id) and Upgrades.LEVELS.cap(id) > 1:
			return id
	return &""


## The Deputy: one of the upgrades taken a level up, the cobalt up; with nothing to raise his row is grey.
func test_the_deputy_raises_an_upgrade_for_cobalt() -> bool:
	await _meet(&"deputy", 118301)
	_director.run.upgrades.clear()
	check(not _open(), "nothing taken: seen, grey")
	check(not _director.services.events.choose_event(OPT), "and not taken")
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
	check(_offer.choose(active), "one given")
	check_eq(_offer.options(), [first, passive] as Array[StringName], "then one of the others to raise")
	check(_offer.cards.all(func(card: Dictionary) -> bool: return card["level_from"] == 1 and card["level"] == 2), "each with its rise")
	check_eq(_held(), before, "nothing gone before the second choice")
	var deal := _pick(passive)
	check_eq(_held(), [[first, 1], [ModuleDb.NONE, 0], [passive, 2]] + before.slice(3), "the given one's chamber empty, the other a level up")
	check(not drum.is_empty_chamber(drum.hammer), "the hammer on from it")
	check(drum.has_trophy(trophy) and drum.level_of(trophy) == 1, "the trophy as it was")
	check_eq(_director.run.scrap, scrap, "no scrap in it")
	check(deal.choice == ResidentDeal.PICKED and deal.given_up == active and deal.gift == passive, "told")
	return true


## She takes only what leaves one that fires and one to raise; with no such pair her row is grey.
func test_the_chip_keeper_leaves_one_that_fires_and_one_to_raise() -> bool:
	await _meet(&"chip_keeper", 118302)
	check(not _open(), "one module: grey")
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


## The one module below its ceiling is not hers to take; with every one at it her row is grey.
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
	check(not _open(), "every module at the ceiling: grey")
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
func test_window_seven_with_no_room_for_a_decree() -> bool:
	await _meet(&"window_seven", 118304)
	for room in _director.plan().rooms:
		room["decree"] = Decree.open_on(_tier())[0]
	check(not _open(), "grey")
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


## Short of less than a sleep gives he is full, no more.
func test_the_sleeper_heals_no_higher_than_full() -> bool:
	await _meet(&"overtime_sleeper", 118305)
	var health := _health()
	health.hp = health.max_hp - 5.0
	check(_open(), "his deal open all the same")
	check_near(_take().hp_gained, 5.0, "what he was short of")
	check_near(health.hp, health.max_hp, "full")
	return true


## The Delivery Man: the nearest ordinary fight ahead passed by with its reward; the ride never kills.
func test_the_delivery_man_leads_round_a_fight() -> bool:
	await _meet(&"delivery_man", 118306)
	var plan := _director.plan()
	var types := func() -> Array: return plan.rooms.map(func(room: Dictionary) -> StringName: return room["type"])
	var before: Array = types.call()
	var cleared := _director.run.fighting_cleared
	_health().hp = 5.0
	var deal := _take()
	var after: Array = types.call()
	check_eq(after.size(), before.size() - 1, "a room fewer")
	for type: StringName in [Tiers.ELITE, Tiers.REST, Tiers.REST_BOSS, Tiers.BOSS]:
		check_eq(after.count(type), before.count(type), "none of %s passed by" % type)
	check(Tiers.FIGHTING.has(deal.gift) and deal.gift != Tiers.ELITE, "an ordinary fight: %s" % deal.gift)
	check_eq(_director.run.fighting_cleared, cleared, "the upgrade due there comes in the next fight")
	check_near(_health().hp, 1.0, "the ride never kills")
	check(_director.ctx.arena.get_doors()[0].is_open(), "the way on open")
	return true


## His row is grey when only an elite, a rest and the boss are ahead.
func test_the_delivery_man_with_no_way_round() -> bool:
	await _meet(&"delivery_man", 118307)
	for at in range(_director.run.room, _director.plan().size()):
		if Tiers.FIGHTING.has(_director.plan().type_of(at + 1)):
			_director.plan().rooms[at]["type"] = Tiers.ELITE
	check(not _open(), "grey")
	return true
