## The residents of tier 4 (rules §8ш.9): what each one's deal takes, what it gives, till when.
extends "res://tests/resident_case.gd"

const ALARM := preload("res://run/alarm.gd")
const WHEEL := preload("res://drum/drum_wheel.gd")
const PRIZE_PLATE := preload("res://ui/prize_plate.gd")
const DASHES := &"player/dash_charges"
const ARMOR := &"player/max_armor"
const DAMAGE := &"module/damage_scale"


func _tier() -> int:
	return 4


## The Lightman: scrap for a rung off the tier's crowd till its end; with less than his price he takes what
## there is.
func test_the_lightman_leads_the_beam_away() -> bool:
	await _meet(&"lightman", 118401)
	var run := _director.run
	var price := roundi(Knob.default_of(&"event/lightman/price"))
	run.scrap = price - 1
	var text: String = _row()["text"]
	check(text.contains("−%d лома, всё, что есть" % (price - 1)), "short of the price: all there is: «%s»" % text)
	run.scrap = 0
	text = _row()["text"]
	check(text.contains("(бесплатно:"), "with none: for nothing: «%s»" % text)
	run.scrap = price
	var rungs := ALARM.rungs(run)
	check(rungs > 0, "control: something to take off")
	var kept := ALARM.saved(_tier()).level
	_take()
	check_eq(run.scrap, 0, "paid")
	check_eq(rungs - ALARM.rungs(run), roundi(Knob.default_of(&"event/lightman/alarm")), "the tier's alarm down")
	check_eq(ALARM.saved(_tier()).level, kept, "the save's alarm as it was")
	run.alarm_shift = -100
	check_eq(ALARM.rungs(run), 0, "never under none")
	run.alarm_shift = -1
	await _leave_tier()
	check_eq(run.alarm_shift, 0, "gone with the tier")
	return true


## The Prompter: the prize named now comes with the next fight's own rewards, once; psychosis for it.
func test_the_prompter_names_the_next_prize() -> bool:
	await _meet(&"prompter", 118402)
	var run := _director.run
	var psychosis := _drum().psychosis_total()
	_take()
	check_near(_drum().psychosis_total() - psychosis, Knob.default_of(&"event/prompter/psychosis"), "psychosis up")
	check_eq(_offer.options().size() if _offer != null else 0, 3, "three prizes")
	check(_offer.title != _director.services.events.deal.words(ResidentDef.NAME), "the heading asks what to choose, not who offers: «%s»" % _offer.title)
	for card in _offer.cards:
		check(PRIZE_PLATE.is_plate(card), "%s: its sign on the card" % card["id"])
	_pick(&"upgrade")
	run.fighting_cleared = 0  # The first of two: the room's own rewards have no upgrade.
	await _next_fight()
	await _win()
	check_eq(_director.services.rewards.get_upgrade_pickups().size(), 1, "an upgrade lies in the room")
	run.fighting_cleared = 0
	await _next_fight()
	await _win()
	check_eq(_director.services.rewards.get_upgrade_pickups().size(), 0, "once")
	for prize: StringName in [&"scrap", &"health"]:
		await _enter_his_room(&"prompter")
		_take()
		_pick(prize)
		await _next_fight()
		_health().hp = 10.0
		_told.clear()
		await _win()
		check_eq(_told.size(), 1, "%s: paid with the room" % prize)
		var deal := _told[0] if not _told.is_empty() else EventDeal.new()
		check(deal.choice == ResidentDeal.PAID and deal.gift == prize, "%s: told" % prize)
		var gave := float(deal.scrap) if prize == &"scrap" else deal.hp_gained
		check_near(gave, Knob.default_of(StringName("event/prompter/%s" % prize)), "%s: its measure" % prize)
	return true


## No fight ahead: psychosis at once, the prize past the boss - on the stairs, once, by the card that lies there anyway.
## An upgrade alone, nothing to choose: health is whole after the rest there, scrap buys nothing on the roof.
func test_the_prompter_before_the_boss_gives_an_upgrade() -> bool:
	await _meet(&"prompter", 118402)
	var run := _director.run
	for room: Dictionary in _director.plan().rooms.slice(run.room):
		if Tiers.FIGHTING.has(room["type"]):
			room["type"] = Tiers.REST
	var text: String = _row()["text"]
	check(text.contains("после победы над боссом") and text.contains("улучшение"), "says when and what: «%s»" % text)
	var psychosis := _drum().psychosis_total()
	_offer = null
	_take()
	check_near(_drum().psychosis_total() - psychosis, Knob.default_of(&"event/prompter/psychosis"), "psychosis at once")
	check(_offer == null, "no choice of prizes")
	run.room = _director.plan().size()
	_director.start_room()
	await physics_frames(3)
	check_eq(_director.room_type(), Tiers.BOSS, "control: the boss's room")
	var scrap := run.scrap
	check(_told.filter(func(deal: EventDeal) -> bool: return deal.choice == ResidentDeal.PAID).is_empty(), "nothing before the stairs")
	_told.clear()
	await _leave_tier()
	check(_director.on_stairs() and _director.on_roof(), "control: the stairs to the roof")
	check(_told.size() == 1 and _told[0].choice == ResidentDeal.PAID and _told[0].gift == &"upgrade", "paid on the stairs")
	check_eq(run.scrap, scrap, "no scrap")
	check_eq(_director.services.rewards.get_upgrade_pickups().size(), 2, "it lies by the card of the stairs")
	check_eq(_director.services.rewards.get_upgrade_pickups().map(func(card: UpgradePickup) -> int: return card.more_cards), [1, 0], "§8яь.3 a card more in the stairs' choice, none in his")
	_told.clear()
	_director.services.events.end_terms(true)
	check(_told.is_empty(), "once")
	return true


## The Tuner: the chosen chamber never fires till the tier's end, the others hit harder; one firing chamber - it hits
## harder itself, nothing silent.
func test_the_tuner_stops_a_chamber() -> bool:
	await _meet(&"tuner", 118403)
	var controller := _drum()
	var drum := controller.drum
	check_eq(WHEEL.firing(drum).size(), 1, "control: the run's first chamber alone fires")
	var alone := Tuning.f(DAMAGE, Knob.default_of(DAMAGE))
	_offer = null
	_take()
	check(_offer == null and drum.muted == ModuleDb.NONE and WHEEL.firing(drum).size() == 1, "one to fire: no choice, none silent")
	check_near(Tuning.f(DAMAGE, 1.0), alone * (1.0 + Knob.default_of(&"event/tuner/damage")), "it hits harder")
	Tuning.remove_modifiers(ResidentDeal.SOURCE)
	await _enter_his_room(&"tuner")
	for id: StringName in ModuleDb.augment_actives().filter(func(each: StringName) -> bool: return not drum.module_ids().has(each)).slice(0, 2):
		for chamber in drum.chamber_count():
			if controller.can_install(chamber, id):
				controller.install(chamber, id)
				break
	for id: StringName in ModuleDb.passive_ids().slice(0, 1):
		for chamber in drum.chamber_count():
			if controller.can_install(chamber, id):
				controller.install(chamber, id)
				break
	var firing := WHEEL.firing(drum)
	check_eq(firing.size(), 3, "control: three fire, one is passive")
	var damage := Tuning.f(DAMAGE, Knob.default_of(DAMAGE))
	_take()
	check_eq(_offer.options() if _offer != null else [], firing.map(func(at: int) -> StringName: return drum.module_at(at)), "the ones that fire, no passive")
	for card in _offer.cards:
		var held: StringName = card["id"]
		check_eq(card.get("level", 1), drum.level_of(held), "%s: the card at the level held, no rise promised" % held)
	var id := drum.module_at(drum.hammer)
	_pick(id)
	check(not WHEEL.firing(drum).map(drum.module_at).has(id), "the chosen one is silent")
	check_eq(WHEEL.firing(drum).size(), 2, "it alone")
	check(drum.module_at(drum.shot_chamber()) != id, "the hammer off it at once")
	for shot in 4:
		check(drum.fire_chamber(RandomNumberGenerator.new()).module != id, "passed by")
	check_near(Tuning.f(DAMAGE, 1.0), damage * (1.0 + Knob.default_of(&"event/tuner/damage")), "the others harder")
	await _leave_tier()
	check_eq(WHEEL.firing(drum).size(), 3, "the tier over: it fires again")
	check_near(Tuning.f(DAMAGE, 1.0), damage, "the damage as it was")
	return true


## The Fifth from the Left: a dash more till the tier's end, the most of the health down till the run's.
func test_the_fifth_from_the_left_teaches_a_step() -> bool:
	await _meet(&"fifth_left", 118404)
	var hero := _scene.player
	var most := _health().max_hp
	var dashes := hero.get_max_dash_charges()
	_health().hp = most
	var deal := _take()
	await physics_frames(2)
	check_eq(hero.get_max_dash_charges() - dashes, roundi(Knob.default_of(&"event/fifth_left/dashes")), "a dash more")
	var less := Knob.default_of(&"event/fifth_left/hp_max")
	check_near(most - _health().max_hp, less, "the most of the health down")
	check(_health().hp > 0.0 and _health().hp <= _health().max_hp, "alive, within it")
	check_near(deal.hp_max, -less, "told")
	await _leave_tier()
	await physics_frames(2)
	check_eq(hero.get_max_dash_charges(), dashes, "the tier over: the dash gone")
	check_near(most - _health().max_hp, less, "the health stays down")
	return true


## The Fifth from the Left and a hero with every dash he may have (§8б.15): no fourth, they come back sooner till the
## tier's end, at the same price.
func test_the_fifth_from_the_left_with_the_dashes_full() -> bool:
	await _meet(&"fifth_left", 118406)
	var hero := _scene.player
	Tuning.add_modifier(&"test_full", DASHES, Tuning.Op.ADD, 2.0)
	await physics_frames(2)
	check(Hero.dashes_full(), "control: the dashes full")
	var most := _health().max_hp
	var cooldown := Tuning.f(&"player/dash_cooldown", 0.0)
	_take()
	await physics_frames(2)
	check_eq(hero.get_max_dash_charges(), Hero.dash_charges_cap(), "no dash past the most")
	check_near(Tuning.f(&"player/dash_cooldown", 0.0), cooldown * (1.0 - Knob.default_of(&"event/fifth_left/sooner")), "the dashes back sooner")
	check_near(most - _health().max_hp, Knob.default_of(&"event/fifth_left/hp_max"), "the same price")
	await _leave_tier()
	check_near(Tuning.f(&"player/dash_cooldown", 0.0), cooldown, "the tier over: as it was")
	Tuning.remove_modifiers(&"test_full")
	return true


## The Guest lends his armour till the tier's end; with nothing in the drum that psychosis grows by it is his only row.
func test_the_guest_lends_his_armour() -> bool:
	await _meet(&"guest", 118405)
	check(not _drum().drum.has_overclocked(), "control: nothing overclocked")
	var rows := _director.services.events.event_rows()
	check_eq(rows.map(func(row: Dictionary) -> StringName: return row["id"]), [&"opt_2"], "one row")
	check_eq(rows[0]["instead"], "ARMOR", "his words of it alone (LINE_2_ARMOR)")
	var most := Tuning.f(ARMOR, Knob.default_of(ARMOR))
	var psychosis := _drum().psychosis_total()
	check(_director.services.events.choose_event(&"opt_2"), "taken")
	var lent := Knob.default_of(&"event/guest/armor")
	check_near(_health().max_armor - most, lent, "armour")
	check_near(_health().armor, _health().max_armor, "full at once")
	_drum().add_psychosis(5.0, false)
	check_near(_drum().psychosis_total() - psychosis, 5.0, "psychosis his own")
	_drum().psychosis.to_floor()
	await _leave_tier()
	check_near(_health().max_armor, most, "gone with the tier")
	check_near(_drum().psychosis_total(), _drum().psychosis_floor(), "no debt for it")
	return true


## A flashed taking alone in the drum: its shots add psychosis, so he has his offer to put it off.
func test_the_guest_counts_the_flashed() -> bool:
	await _meet(&"guest", 118405)
	check_eq(_director.services.events.event_rows().size(), 1, "control: a clean drum - the armour alone")
	check(_drum().drum.flash(_drum().drum.own_chamber()), "control: flashed")
	Events.drum_changed.emit()
	var rows := _director.services.events.event_rows()
	check(rows.any(func(row: Dictionary) -> bool: return row["id"] == &"opt_1"), "the first row: %s" % [rows])
	return true


## An overclocked module into the drum: psychosis has what to grow by.
func _overclock_one() -> void:
	var id: StringName = ModuleDb.augment_actives().filter(func(each: StringName) -> bool: return not _drum().drum.module_ids().has(each))[0]
	for chamber in _drum().drum.chamber_count():
		if _drum().can_install(chamber, id):
			_drum().install(chamber, id)
			_drum().drum.overclock(id)
			Events.drum_changed.emit()
			return


## The Guest: nothing adds psychosis till the tier's end, a rest still takes it off; the debt comes on the stairs over
## what he carried there, all at once, short of the breakdown.
func test_the_guest_puts_psychosis_off() -> bool:
	await _meet(&"guest", 118405)
	_overclock_one()
	var drum := _drum()
	drum.set_psychosis_total(50.0)
	_take()
	drum.add_psychosis(20.0)
	drum.add_psychosis(20.0, false)
	check_near(drum.psychosis_total(), 50.0, "no growth of any kind")
	drum.relieve(10.0)
	check_near(drum.psychosis_total(), 40.0, "it still goes down")
	drum.set_psychosis_total(20.0)
	_told.clear()
	var captions: Array[String] = []
	var heard := func(text: String, _kind: StringName) -> void: captions.append(text)
	Events.caption_requested.connect(heard)
	await _leave_tier()
	Events.caption_requested.disconnect(heard)
	var debt := Knob.default_of(&"event/guest/debt")
	check(_director.on_stairs(), "control: the calm of the stairs")
	check_near(drum.psychosis_total(), minf(20.0 + debt, Psychosis.MAX - 1.0), "all at once, over what he carried")
	check(_told.size() == 1 and _told[0].choice == ResidentDeal.PAID, "told")
	check(captions.has(Strings.fill(&"EVENT_GUEST_DEBT", {"psychosis": roundi(_told[0].psychosis)})), "said on the screen with its number: %s" % [captions])
	drum.add_psychosis(5.0, false)
	check_near(drum.psychosis_total(), minf(20.0 + debt, Psychosis.MAX - 1.0) + 5.0, "and it grows again")
	return true


## A term cut by the run's end leaves nothing on the next run.
func test_a_new_run_has_none_of_it() -> bool:
	await _meet(&"guest", 118406)
	_overclock_one()
	_take()
	await _enter_his_room(&"fifth_left")
	_take()
	var dashes := Tuning.f(DASHES, Knob.default_of(DASHES))
	_director.begin(118407)
	check(Tuning.f(DASHES, Knob.default_of(DASHES)) < dashes, "the dash gone")
	check(is_zero_approx(_director.run.max_hp), "the health's most the run's own")
	var before := _drum().psychosis_total()
	_drum().add_psychosis(5.0, false)
	check(_drum().psychosis_total() > before, "psychosis grows")
	return true


func test_the_residents_of_tier_4_are_remembered() -> bool:
	await _each_is_remembered(ResidentEvents.ids().filter(func(id: StringName) -> bool: return ResidentEvents.def(id).tier == _tier()))
	return true
