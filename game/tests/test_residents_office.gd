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
	check(not bool(_row()["on"]), "nothing taken: seen, grey")
	check(not _director.services.events.choose_event(OPT), "and not taken")
	var id := _growing()
	check(id != &"", "control: a card that may grow")
	_director.run.upgrades[id] = 1
	Upgrades.apply(_director.run.upgrades)
	check(bool(_row()["on"]), "one to raise: open")
	var floor_before := _drum().psychosis_floor()
	_take()
	check_eq(_offer.options() if _offer != null else [], [id] as Array[StringName], "the ones that may grow")
	check_eq(_director.run.card_level(id), 1, "nothing before the choice")
	var deal := _pick(id)
	check_eq(_director.run.card_level(id), 2, "a level up")
	check_near(_drum().psychosis_floor() - floor_before, Knob.default_of(&"event/deputy/floor"), "the cobalt up")
	check(deal.choice == ResidentDeal.PICKED and deal.upgrade == id, "and told")
	return true


## The Chip Keeper: an upgrade gone for good - scrap, psychosis down to the cobalt, which stays.
func test_the_chip_keeper_takes_an_upgrade() -> bool:
	await _meet(&"chip_keeper", 118302)
	_director.run.upgrades.clear()
	check(not bool(_row()["on"]), "nothing to give up: grey")
	var held := Upgrades.pool().slice(0, 6)
	for id in held:
		_director.run.upgrades[id] = 1
	Upgrades.apply(_director.run.upgrades)
	_drum().set_psychosis_total(75.0)
	var floor_before := _drum().psychosis_floor()
	var scrap := _director.run.scrap
	_take()
	var shown := _offer.options() if _offer != null else ([] as Array[StringName])
	check(shown.size() == roundi(Knob.default_of(&"event/chip_keeper/choice")), "of many, a few to choose from: %s" % [shown])
	var id := shown[0]
	_pick(id)
	check(not _director.run.has_card(id), "the chosen one gone")
	check_eq(_director.run.upgrades.size(), held.size() - 1, "it alone")
	check_eq(_director.run.scrap - scrap, roundi(Knob.default_of(&"event/chip_keeper/scrap")), "scrap for it")
	check_near(_drum().psychosis_total(), floor_before, "psychosis down to the cobalt")
	check_near(_drum().psychosis_floor(), floor_before, "the cobalt as it was")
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
	check(not bool(_row()["on"]), "grey")
	return true


## The Overtime Sleeper: health full; the tier's crowd a rung heavier till its end, the save's alarm as it was.
func test_the_sleeper_heals_and_wakes_the_alarm() -> bool:
	await _meet(&"overtime_sleeper", 118305)
	var health := _health()
	health.hp = 20.0
	var rungs := ALARM.rungs(_director.run)
	var waves := ALARM.count_scale(_director.run, 5)
	var kept := ALARM.saved(_tier()).level
	var deal := _take()
	check_near(health.hp, health.max_hp, "health full")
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
	check_eq(_director.run.fighting_cleared, cleared + 1, "counted as cleared")
	check_near(_health().hp, 1.0, "the ride never kills")
	check(_director.ctx.arena.get_doors()[0].is_open(), "the way on open")
	return true


## His row is grey when only an elite, a rest and the boss are ahead.
func test_the_delivery_man_with_no_way_round() -> bool:
	await _meet(&"delivery_man", 118307)
	for at in range(_director.run.room, _director.plan().size()):
		if Tiers.FIGHTING.has(_director.plan().type_of(at + 1)):
			_director.plan().rooms[at]["type"] = Tiers.ELITE
	check(not bool(_row()["on"]), "grey")
	return true
