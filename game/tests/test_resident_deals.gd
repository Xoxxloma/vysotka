## Rules §8ш.3, §8ш.6: the deals with a choice or a mark - each gives exactly its own (the queue's random upgrade shown
## after it is paid, the snitch's bare elite or wave more, the radio's and the granny's choices, the storekeeper's
## augmentation, the off-shift's free reorder or +10 % fists to the tier's end within its cap).
extends TestCase

const SOURCE := &"test_resident_deals"
const MAIN_SCENE := preload("res://main.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const MODULE_LEVELS := preload("res://drum/module_levels.gd")

var _scene: Node
var _director: RunDirector


## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
## §8яс.14: step 1 (`upgrade/styles_step` 1; the game's is 2) - the test of step 1's caps, pool or chambers
## (§8яс.10: step 2 has no caps, its own cards and augments).
func pinned() -> Dictionary:
	return {&"upgrade/power": 1.0, &"upgrade/styles_step": 1.0}


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene in tier 1's event room with `event`, its deals offered.
func _deals(event: StringName, seed: int) -> Resident:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	# The loop's psychosis and shields whatever preset a test before left.
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var room := 0
	for index in _director.plan().size():
		if _director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = event
	_director.start_room()
	await physics_frames(3)
	return _director.resident()


func _row(choice: StringName) -> Dictionary:
	for row in _director.services.events.event_rows():
		if StringName(row["id"]) == choice:
			return row
	return {}


func _health() -> Health:
	return (_scene.get(&"player") as Node).get(&"health")


func _drum() -> DrumController:
	return _scene.get(&"drum")


func test_queue_40_scrap_for_a_random_upgrade() -> bool:
	await _deals(ResidentEvents.QUEUE, 2601)
	_director.run.scrap = 50
	var taken := 0
	for id in _director.run.upgrades:
		taken += int(_director.run.upgrades[id])
	check(_director.services.events.choose_event(&"opt_1"), "bought")
	check_eq(_director.run.scrap, 10, "§8ш.6 the fixed 40")
	var now := 0
	for id in _director.run.upgrades:
		now += int(_director.run.upgrades[id])
	check_eq(now, taken + 1, "a random upgrade")
	return true


## §8ш.3: no card before the payment - the row as it was; paid, the
## card that came into the run shown on the screen till closed (E, A, Esc).
func test_queue_shows_the_card_it_gave() -> bool:
	await _deals(ResidentEvents.QUEUE, 2611)
	var screen := ((_scene.get(&"overlay") as RunOverlay).screen(EVENT_OFFER.KIND) as EventChoiceScreen)
	var row := _row(&"opt_1")
	check(not row.has("card") and String(row.get("text", "")).contains("случайное улучшение"), "§8ш.3 before it is paid the row as it was, no card: %s" % row.get("text", ""))
	# The deals open on a screen of the test's own (the overlay's would leave the event).
	var deals := EventChoiceScreen.new()
	add_node(deals)
	deals.show_offer(EVENT_OFFER.new("Очередь", _director.services.events.event_rows()))
	check(deals.shown_card() == null, "47.2 no card before the payment")
	deals.queue_free()
	tree.paused = false
	_director.run.scrap = 50
	var before := _director.run.upgrades.duplicate()
	# Bought on the overlay's screen of his deals' offer.
	_director.services.events.offer_event()
	check(screen.choose(&"opt_1"), "bought")
	var given := &""
	for id: StringName in _director.run.upgrades:
		if int(_director.run.upgrades[id]) > int(before.get(id, 0)):
			given = id
	check(given != &"", "control: an upgrade came")
	check(screen.is_open() and screen.shown_card() != null, "47.2 paid: the screen shows its card")
	if screen.shown_card() != null:
		var title := screen.shown_card().find_child("Title", true, false) as Label
		check(title != null and title.text.contains(Upgrades.title_of(given)), "47.2 the card shown the one that came: %s" % (title.text if title != null else "none"))
	check(screen.choose(ResidentEvents.LEAVE) and not screen.is_open(), "Esc closes it")
	check(screen.shown_card() == null, "closed: no card")
	return true


func test_snitch_paid_the_next_elite_has_no_shield() -> bool:
	await _deals(ResidentEvents.SNITCH, 2602)
	_director.run.scrap = 25
	check(_director.services.events.choose_event(&"opt_1"), "paid")
	check_eq(_director.run.scrap, 5, "§8ш.3 -20")
	check_eq(_director.run.bare_elites, 1, "the next elite's shield off")
	# A wave of the loop with the shield drawn for every elite: the first comes bare.
	_knob(&"elite/shield_share", 1.0)
	var waves := WaveDirector.new()
	add_node(waves)
	waves.bare_elites = 1
	var spawned: Array[Enemy] = []
	waves.enemy_spawned.connect(func(enemy: Node3D) -> void: spawned.append(enemy as Enemy))
	var wave := WaveDef.new().add(CREEP_SCENE, 2, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	waves.start([wave] as Array[WaveDef], _scene.get(&"arena"), _scene.get(&"player"), rng)
	await seconds(2.5)
	check_eq(spawned.size(), 2, "control: two elites")
	var bare := spawned.filter(func(enemy: Enemy) -> bool: return is_instance_valid(enemy) and enemy.guard_of(EliteShield) == null)
	check_eq(bare.size(), 1, "§8ш.3 one with no shield, the next as ever")
	waves.stop()
	return true


func test_snitch_told_on_plus_30_and_a_wave_more_in_the_next_fight() -> bool:
	await _deals(ResidentEvents.SNITCH, 2603)
	_director.run.scrap = 0
	check(_director.services.events.choose_event(&"opt_2"), "told on")
	check_eq(_director.run.scrap, 30, "§8ш.3 +30")
	check_eq(_director.run.extra_waves, 1, "a wave more due")
	# A fighting room after it (or, with none, the first of the tier).
	var room := 0
	for index in range(_director.run.room + 1, _director.plan().size() + 1):
		if room == 0 and Tiers.FIGHTING.has(_director.plan().type_of(index)):
			room = index
	for index in range(1, _director.plan().size() + 1):
		if room == 0 and Tiers.FIGHTING.has(_director.plan().type_of(index)):
			room = index
	_director.run.room = room
	_director.start_room()
	await physics_frames(2)
	var more := int(_director.room_info().waves)
	check_eq(_director.run.extra_waves, 0, "§8ш.6 spent in the next fighting room")
	_director.start_room()
	await physics_frames(2)
	check_eq(more, int(_director.room_info().waves) + 1, "§8ш.6 one wave more than it has")
	return true


func test_radio_wave_20_health_for_a_choice_of_2_passives() -> bool:
	await _deals(ResidentEvents.RADIO, 2604)
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			offered.assign(offer.options()))
	var hp := _health().hp
	check(_director.services.events.choose_event(&"opt_2"), "catch the wave")
	check_near(hp - _health().hp, 20.0, "§8ш.6 20 health", 0.01)
	check_eq(offered.size(), 2, "§8ш.6 a choice of 2")
	for id in offered:
		check(ModuleDb.is_passive(id), "§8ш.6 passive: %s" % id)
	check_near(_drum().psychosis_accumulated(), 0.0, "no psychosis", 0.01)
	if not offered.is_empty():
		var chambers := _director.services.rewards.augment_chambers(offered[0])
		check(not chambers.is_empty() and _director.services.rewards.take_augment(offered[0], chambers[0]), "taken")
	tree.paused = false
	return true


## §8ш.11: a row that gives nothing is not shown while another is open - the wave with none of the chamber's own left.
func test_radio_no_wave_with_no_passive_left() -> bool:
	await _deals(ResidentEvents.RADIO, 2604)
	var passives := AugmentDraw.fresh(_drum().drum)
	var last: StringName = passives.pop_back()
	# More than the drum has chambers for: a longer one holds them all.
	var layout: Array[StringName] = [&"wave"]
	layout.append_array(passives)
	layout.append(Drum.EMPTY)
	_drum().drum.setup_augments(layout)
	var one: String = _row(&"opt_2").get("text", "")
	check(one.contains("из 1"), "one left: said so: «%s»" % one)
	_drum().drum.install(passives.size() + 1, last)
	check(_row(&"opt_2").is_empty(), "none left: no row of the wave: %s" % _row(&"opt_2"))
	check(bool(_row(&"opt_1").get("on", false)), "the other one there, open")
	check(not _director.services.events.choose_event(&"opt_2"), "the wave not taken")
	return true


func test_granny_25_health_for_a_choice_of_3_upgrades() -> bool:
	await _deals(ResidentEvents.GRANNY, 2605)
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.UPGRADE_CHOICE:
			offered.assign(offer.options()))
	var hp := _health().hp
	check(_director.services.events.choose_event(&"opt_1"), "the cat down")
	check_near(hp - _health().hp, 25.0, "§8ш.6 25 health", 0.01)
	check_eq(offered.size(), 3, "§8ш.3 a choice of 3")
	if not offered.is_empty():
		check(_director.services.rewards.take_upgrade(offered[0]), "taken")
		check_eq(int(_director.run.upgrades.get(offered[0], 0)), 1, "the upgrade")
	tree.paused = false
	return true


## The cards say what they do in their lower half: the talk's window, still open under them, is not seen till they go.
func test_the_talk_window_is_off_the_cards_of_a_choice() -> bool:
	await _deals(ResidentEvents.GRANNY, 2605)
	var panel := tree.get_first_node_in_group(TalkPanel.GROUP) as TalkPanel
	check(panel != null, "control: the talk's window")
	if panel == null:
		return true
	panel.show_speaker(ResidentEvents.GRANNY, "", "...", -1, "")
	await frames(3)
	check(panel.is_shown() and panel.modulate.a > 0.0, "control: the talk on the screen")
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.UPGRADE_CHOICE:
			offered.assign(offer.options()))
	check(_director.services.events.choose_event(&"opt_1"), "the deal")
	await frames(3)
	check(not offered.is_empty(), "control: the cards are up")
	check_near(panel.modulate.a, 0.0, "nothing over the cards' words")
	tree.paused = false
	return true


func test_storekeeper_an_augmentation_for_one_of_3_into_its_chamber() -> bool:
	await _deals(ResidentEvents.STOREKEEPER, 2606)
	check(not bool(_row(&"opt_1").get("on", false)), "§8яяг the run's one chamber alone in the drum: nothing to give")
	var own := AugmentDraw.fresh(_drum().drum)
	_drum().drum.install(1, own[0])
	_drum().drum.install(3, own[1])
	_drum().drum.open_levels(2)
	_drum().drum.raise_level(own[0], 2)
	var held := AugmentDraw.chambers_held(_drum().drum) as Array
	check_eq(held, [1, 3], "§8яяг never the run's chamber")
	check(not held.is_empty(), "control: an augmentation in the drum")
	check(bool(_row(&"opt_1").get("on", false)), "the exchange open")
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			offered.assign(offer.options()))
	var scrap := _director.run.scrap
	check(_director.services.events.choose_event(&"opt_1"), "exchange")
	check_eq(offered.size(), 3, "§8ш.3 a choice of 3")
	if not offered.is_empty():
		var chambers := _director.services.rewards.augment_chambers(offered[0])
		for chamber in chambers:
			check(held.has(chamber), "§8ш.3 only into a chamber holding one: %d" % chamber)
		if not chambers.is_empty():
			check(_director.services.rewards.take_augment(offered[0], chambers[0]), "taken")
			check_eq(_drum().drum.module_at(chambers[0]), offered[0], "the new one in")
			check_eq(_drum().drum.level_of(offered[0]), 2, "§8яяг.5 at the level of its place")
	check_eq(_director.run.scrap, scrap, "§8ш.3 no scrap for the old one: given up")
	tree.paused = false
	return true


## §8яу.57: every one offered is new - a module the drum holds has no chamber to go into (Drum.can_exchange).
func test_storekeeper_offers_none_the_drum_holds() -> bool:
	await _deals(ResidentEvents.STOREKEEPER, 2606)
	_drum().drum.install(1, AugmentDraw.fresh(_drum().drum)[0])
	_drum().drum.open_levels(2)
	var held := _drum().drum.module_ids()
	check(held.any(func(id: StringName) -> bool: return MODULE_LEVELS.can_raise(_drum().drum, id)), "control: one of them could go a level up")
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			offered.assign(offer.options()))
	for turn in 25:
		_director.run.events_met.erase(ResidentEvents.STOREKEEPER)
		_director.resident().deal = &""
		check(_director.services.events.choose_event(&"opt_1"), "exchange %d" % turn)
		check(not offered.is_empty() and not offered.any(func(id: StringName) -> bool: return held.has(id)), "exchange %d: %s, held %s" % [turn, offered, held])
		_director.services.rewards.leave_augments()
	tree.paused = false
	return true


func test_off_shift_reorder_free_and_the_fists_within_the_cap() -> bool:
	await _deals(ResidentEvents.OFF_SHIFT, 2607)
	check(not _director.is_rest_room(), "control: no rest room")
	check(not _row(&"opt_1").get("on", false), "§8яяг.13 the run's chamber alone fires: nothing to reorder")
	_drum().install(1, ModuleDb.own_passives(_drum().drum.module_at(0))[0])
	check(not _row(&"opt_1").get("on", false), "a passive's place is all one too")
	_drum().install(2, &"stun")
	check(_director.services.events.choose_event(&"opt_1"), "reorder")
	check(_director.services.purchases.reorder_open(), "§8ш.3 the chambers' reorder open, free")
	var screen := (_scene.get(&"overlay") as RunOverlay).screen(REORDER_OFFER.KIND) as ChamberReorderScreen
	check(screen.is_open(), "its screen")
	screen.close()
	check(not _director.services.purchases.reorder_open(), "shut with its screen")
	tree.paused = false
	# The fists, near the cap (the tier's +25 % already): what is left of it.
	_director.run.punch_tier = 0.25
	_director.run.events_met.erase(ResidentEvents.OFF_SHIFT)
	_director.resident().deal = &""
	var hp := _health().hp
	var row := _row(&"opt_2")
	check(bool(row.get("on", false)) and String(row.get("text", "")).contains("5"), "§8ш.6 +5 %% left of the cap: %s" % row.get("text"))
	check(_director.services.events.choose_event(&"opt_2"), "the fists")
	check_near(hp - _health().hp, 20.0, "§8ш.3 20 health", 0.01)
	check_near(_director.run.punch_tier, 0.3, "§8ш.6 within the cap: +5 %% more")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.3, "the fists at +30 %%", 0.001)
	_director.resident().deal = &""
	_director.run.events_met.erase(ResidentEvents.OFF_SHIFT)
	check(_row(&"opt_2").is_empty() and not _row(&"opt_1").is_empty(), "§8ш.11 at the cap: no row of the fists, the reorder's there")
	check(not _director.services.events.choose_event(&"opt_2"), "nor taken")
	# To the tier's end: gone with it.
	_director.services.rooms.enter_tier(2)
	await physics_frames(2)
	check_near(_director.run.punch_tier, 0.0, "§8ш.3 to the tier's end")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.0, "the fists as they were before the tier's", 0.001)
	return true
