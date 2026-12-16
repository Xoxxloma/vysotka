## Task 30.1 (the author, 8 Dec: «после замены каморы — игра зависла»): every
## swap into the drum through the screens as the player goes - the event's
## screen, the cards, the circle - ends the choice and the game goes on. The
## storekeeper's exchange (§8ш.3) went into a chamber holding an augmentation
## only, while the circle offered those §8б.9 gives an install (the empty ones
## while there are, else any but the cursed one): with an empty chamber left -
## the author's drum, the loop's with one augmentation - no chamber of the
## circle was taken, the circle shut and the game stood paused in the choice.
## The circle now shows the director's chambers, and a chamber the director
## turns down brings the cards back. The same way: the radio's passives, an
## elite's augmentation over a full drum, the off-shift's reorder.
extends TestCase

const SOURCE := &"test_chamber_swaps30"
const MAIN_SCENE := preload("res://main.tscn")

var _scene: Node
var _director: RunDirector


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


## The real scene in an event room with `event` (as test_resident_deals), the
## loop's drum (the author's preset 7).
func _event_room(event: StringName, seed: int) -> void:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	_knob(&"drum/preset", float(DrumPresets.LOOP))
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var room := 0
	for index in _director.run.tier.size():
		if _director.run.tier.type_of(index + 1) == TierPlan.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = event
	_director.call(&"_start_tier_room")
	await physics_frames(3)


func _overlay() -> RunOverlay:
	return _scene.get(&"overlay") as RunOverlay


func _drum() -> DrumController:
	return _scene.get(&"drum")


## Loads augmentations into the drum's empty chambers, `count` of them at most
## (as the run's installs: into an empty one first). The ids put in.
func _load(count: int) -> Array[StringName]:
	var put: Array[StringName] = []
	var pool: Array[StringName] = ModuleDb.augment_actives()
	pool.append_array(ModuleDb.passive_ids())
	pool.erase(Augments.NEVEROV_BREAK)
	for chamber in _drum().drum.chamber_count():
		if put.size() >= count or not _drum().drum.is_empty_chamber(chamber):
			continue
		for id in pool:
			if not _drum().drum.module_ids().has(id) and _drum().can_install(chamber, id):
				_drum().install(chamber, id)
				put.append(id)
				break
	return put


func _held_augments() -> Array:
	return _director.call(&"_augment_chambers_held") as Array


## The event's row `choice` chosen on its screen, as the player does.
func _choose_on_event_screen(choice: StringName) -> void:
	_director.call(&"_offer_event")
	check(_overlay().event_choice.is_open(), "the event's screen")
	check(_overlay().event_choice.choose(choice), "its row %s" % choice)


## The card of `id` chosen: the circle open. Its chambers (the ringed ones).
func _card(id: StringName) -> Array[int]:
	var cards := _overlay().cards
	var index := -1
	var shown := cards.cards()
	for i in shown.size():
		if StringName(shown[i].get("id", &"")) == id:
			index = i
	check(cards.is_open() and index >= 0 and cards.choose(index), "the card %s" % id)
	check(_overlay().chambers.is_open(), "the circle for %s" % id)
	return _overlay().chambers.allowed()


## Esc as the keyboard gives it (the pause action), pressed and let go.
func _esc() -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = &"pause"
		event.pressed = pressed
		tree.root.push_input(event)


## An offer that is not the exchange: «В ЛОМ» under its cards, Esc does nothing.
func _check_scrap_kept(label: String) -> void:
	var cards := _overlay().cards
	check(cards.extra_button().visible, "%s: «В ЛОМ» kept" % label)
	_esc()
	check(cards.is_open() and _director.state == RunDirector.State.CHOOSE, "%s: Esc - the choice still to be made" % label)


## The choice over and the room going on.
func _check_over(label: String) -> void:
	check(_director.state != RunDirector.State.CHOOSE, "%s: the choice over (state %d)" % [label, _director.state])
	check(not tree.paused, "%s: the game goes on" % label)
	check(not _overlay().cards.is_open() and not _overlay().chambers.is_open(), "%s: no screen left" % label)


## The author's drum: the loop's, one augmentation, empty chambers left. The
## exchange's circle rings only the chamber holding it; chosen, it is the new one's.
func test_storekeeper_with_empty_chambers_left_ends_the_choice() -> bool:
	await _event_room(ResidentEvents.STOREKEEPER, 3001)
	if _held_augments().is_empty():
		_load(1)
	var held := _held_augments()
	check(not held.is_empty() and _drum().drum.has_empty(), "control: an augmentation and empty chambers (%s)" % [_drum().drum.module_ids()])
	var scrap := _director.run.scrap
	var offered: Array[StringName] = []
	_director.augment_offered.connect(func(ids: Array[StringName]) -> void: offered.assign(ids))
	_choose_on_event_screen(&"opt_1")
	check(not offered.is_empty() and tree.paused, "the exchange's cards, the game still")
	if offered.is_empty():
		return true
	var id := offered[0]
	var allowed := _card(id)
	check(not allowed.is_empty(), "§8ш.3 a chamber to give up")
	for chamber in allowed:
		check(held.has(chamber), "§8ш.3 only a chamber holding one: %d (held %s)" % [chamber, held])
	check(_overlay().chambers.get_text().contains(Strings.of(&"CHAMBER_NOTE_EXCHANGE")), "the exchange's line on the circle: %s" % _overlay().chambers.get_text())
	if allowed.is_empty():
		return true
	var given := _drum().drum.module_at(allowed[0])
	check(_overlay().chambers.choose(allowed[0]), "the chamber chosen")
	_check_over("the storekeeper")
	check_eq(_drum().drum.module_at(allowed[0]), id, "the new one in")
	check(not _drum().drum.module_ids().has(given), "the old one given up: %s" % given)
	check(_drum().drum.has_empty(), "the empty chambers stay empty")
	check_eq(_director.run.scrap, scrap, "§8ш.3 nothing for the old one")
	return true


## The lead (task 30.1, §8ш.3: a new one for the old, nothing for it): no «В
## ЛОМ» under the exchange's cards (it paid +15 and kept the old one); Esc -
## also from the circle, back to the cards first - declines: nothing taken,
## nothing given, the room goes on.
func test_storekeeper_no_scrap_and_esc_declines() -> bool:
	await _event_room(ResidentEvents.STOREKEEPER, 3008)
	if _held_augments().is_empty():
		_load(1)
	var held: Array[StringName] = _drum().drum.module_ids()
	var scrap := _director.run.scrap
	_choose_on_event_screen(&"opt_1")
	var cards := _overlay().cards
	check(cards.is_open() and _director.state == RunDirector.State.CHOOSE, "control: the exchange's cards")
	if not cards.is_open():
		return true
	check(not cards.extra_button().visible, "no «В ЛОМ» under the exchange's cards")
	check(not _director.scrap_augments(), "no scrap for it by the director either")
	check(cards.get_text().contains(UiFocus.keys(&"CARD_KEYS_LEAVE").strip_edges()), "the keys' line says Esc declines: %s" % cards.get_text())
	# A card, the circle, Esc: back to the cards (as ever); Esc again: declined.
	var shown := cards.cards()
	if not shown.is_empty():
		_card(StringName(shown[0].get("id", &"")))
		_esc()
		check(cards.is_open() and not _overlay().chambers.is_open(), "Esc on the circle: back to the cards")
	_esc()
	_check_over("Esc on the exchange's cards")
	check_eq(_director.state, RunDirector.State.CLEARED, "the room as it was")
	check_eq(_drum().drum.module_ids(), held, "the drum as it was")
	check_eq(_director.run.scrap, scrap, "no scrap")
	check(_director.resident().talked, "the deal spent")
	await physics_frames(5)
	check(not tree.paused and _director.state == RunDirector.State.CLEARED, "5 frames on: still going")
	return true


## QA (30.1): the old drum (drum/preset -1, F1 only) has augmentations in its
## chambers but none to exchange (Drum.can_exchange: a preset drum's) - the
## storekeeper's row grey, not a circle with nothing ringed.
func test_storekeeper_grey_on_the_old_drum() -> bool:
	await _event_room(ResidentEvents.STOREKEEPER, 3009)
	# The old drum of seven, as drum/preset -1 lays it (its starting modules).
	_drum().drum.setup(5)
	check(not _drum().drum.is_preset_drum() and not _held_augments().is_empty(), "control: the old drum, augmentations in it (%s)" % [_drum().drum.module_ids()])
	var row := {}
	for each in _director.event_rows():
		if StringName(each["id"]) == &"opt_1":
			row = each
	check(not row.is_empty() and not bool(row.get("on", true)), "the exchange grey: %s" % row)
	check(not _director.choose_event(&"opt_1"), "not chosen")
	return true


## A full drum: the circle rings the chambers holding an augmentation (the
## loop's own «волна» one of them), never the cursed one; chosen, the game goes
## on (green on the old code too: with no empty chamber the two agreed).
func test_storekeeper_over_a_full_drum_ends_the_choice() -> bool:
	await _event_room(ResidentEvents.STOREKEEPER, 3002)
	_load(99)
	check(not _drum().drum.has_empty(), "control: no empty chamber")
	var held := _held_augments()
	var offered: Array[StringName] = []
	_director.augment_offered.connect(func(ids: Array[StringName]) -> void: offered.assign(ids))
	_choose_on_event_screen(&"opt_1")
	check(not offered.is_empty(), "the exchange's cards")
	if offered.is_empty():
		return true
	var allowed := _card(offered[0])
	check(not allowed.is_empty(), "a chamber to give up")
	for chamber in allowed:
		check(held.has(chamber), "only an augmentation's chamber: %d (%s)" % [chamber, _drum().drum.module_at(chamber)])
	if allowed.is_empty():
		return true
	# The first ringed one, as Enter on the circle takes it.
	check(_overlay().chambers.choose(allowed[0]), "chosen")
	_check_over("the storekeeper, full drum")
	check_eq(_drum().drum.module_at(allowed[0]), offered[0], "the new one in")
	return true


## A chamber the director turns down (a circle out of step with it): the same
## cards again, the choice still to be made - never a paused room with no screen.
func test_a_chamber_turned_down_brings_the_cards_back() -> bool:
	await _event_room(ResidentEvents.STOREKEEPER, 3003)
	if _held_augments().is_empty():
		_load(1)
	var offered: Array[StringName] = []
	_director.augment_offered.connect(func(ids: Array[StringName]) -> void: offered.assign(ids))
	_choose_on_event_screen(&"opt_1")
	if offered.is_empty():
		check(false, "control: the exchange's cards")
		return true
	var empty := -1
	for chamber in _drum().drum.chamber_count():
		if empty < 0 and _drum().drum.is_empty_chamber(chamber):
			empty = chamber
	check(empty >= 0, "control: an empty chamber")
	var cards := _overlay().cards
	check(cards.is_open() and cards.choose(0), "a card")
	var id := _overlay().chambers.augment()
	# The circle of an install's chambers (the old one's), the empty one chosen.
	_overlay().chambers.open(id, _drum().drum, [empty] as Array[int], true, 15)
	check(_overlay().chambers.choose(empty), "an empty chamber chosen")
	check_eq(_director.state, RunDirector.State.CHOOSE, "turned down: the choice still to be made")
	check(cards.is_open(), "the cards back on the screen")
	check_eq(cards.cards().size(), offered.size(), "the same cards")
	check(_drum().drum.is_empty_chamber(empty), "nothing put in")
	# Taken the right way after it: over.
	var allowed := _card(offered[0])
	if not allowed.is_empty():
		_overlay().chambers.choose(allowed[0])
	_check_over("after the cards came back")
	return true


## The radio's wave (§8ш.3): a choice of 2 passives - the circle's chambers the
## director's, any of them taken; with empty chambers left and over a full drum.
func test_radio_passives_with_empty_chambers_left() -> bool:
	await _radio(false)
	return true


func test_radio_passives_over_a_full_drum() -> bool:
	await _radio(true)
	return true


func _radio(full: bool) -> void:
	await _event_room(ResidentEvents.RADIO, 3004 + int(full))
	if full:
		_load(99)
	var offered: Array[StringName] = []
	_director.augment_offered.connect(func(ids: Array[StringName]) -> void: offered.assign(ids))
	_choose_on_event_screen(&"opt_2")
	var label := "the radio, %s" % ("full drum" if full else "empty chambers left")
	check_eq(offered.size(), 2, "%s: 2 passives" % label)
	if offered.is_empty():
		return
	_check_scrap_kept(label)
	var id := offered[offered.size() - 1]
	var allowed := _card(id)
	check(not allowed.is_empty(), "%s: a chamber" % label)
	check_eq(allowed, _director.augment_chambers(id), "%s: the circle's chambers the director's" % label)
	if not allowed.is_empty():
		_overlay().chambers.choose(allowed[allowed.size() - 1])
		check_eq(_drum().drum.module_at(allowed[allowed.size() - 1]), id, "%s: in" % label)
	_check_over(label)


## An elite's augmentation over a full drum (§8б.9): the container opened, any
## chamber but the cursed one, the old one to scrap.
func test_elite_augment_over_a_full_drum_through_the_screens() -> bool:
	await _event_room(ResidentEvents.STOREKEEPER, 3006)
	_load(99)
	check(not _drum().drum.has_empty(), "control: no empty chamber")
	check_eq(_director.state, RunDirector.State.CLEARED, "control: a cleared room")
	var spot := Node3D.new()
	_scene.get(&"arena").add_child(spot)
	spot.global_position = (_scene.get(&"player") as Node3D).global_position + Vector3(1.0, 0.0, 0.0)
	_director.call(&"_elite_drop", spot, null)
	var pickups := _director.get_augment_pickups()
	check_eq(pickups.size(), 1, "control: the container")
	if pickups.is_empty():
		return true
	var offered: Array[StringName] = []
	_director.augment_offered.connect(func(ids: Array[StringName]) -> void: offered.assign(ids))
	pickups[0].taken.emit(pickups[0])
	check(not offered.is_empty() and tree.paused, "its cards, the game still")
	if offered.is_empty():
		return true
	_check_scrap_kept("the elite's augmentation")
	# Task 67.3б: a held one's card is its next level (no circle) - a new one's.
	var new := offered.filter(func(id: StringName) -> bool: return not _drum().drum.module_ids().has(id))
	var pick: StringName = new[0] if not new.is_empty() else offered[0]
	var allowed := _card(pick)
	check_eq(allowed, _director.augment_chambers(pick), "the circle's chambers the director's")
	check(not allowed.is_empty(), "any chamber of the drum: %s" % [allowed])
	var scrap := _director.run.scrap
	if not allowed.is_empty():
		_overlay().chambers.choose(allowed[0])
	_check_over("the elite's augmentation")
	check_eq(_director.run.scrap, scrap + roundi(TierRewards.tuned(&"reward/module_scrap")), "the old one to scrap")
	return true


## The off-shift's reorder (§8ш.3): the drum's circle over the paused room, shut
## - the game goes on.
func test_off_shift_reorder_through_the_screens() -> bool:
	await _event_room(ResidentEvents.OFF_SHIFT, 3007)
	_load(2)
	_choose_on_event_screen(&"opt_1")
	var reorder := _overlay().reorder
	check(reorder.is_open() and tree.paused, "the reorder's circle over the paused room")
	reorder.close()
	check(not reorder.is_open() and not tree.paused, "shut: the game goes on")
	check(not _director.reorder_open(), "the free reorder spent")
	check_eq(_director.state, RunDirector.State.CLEARED, "the room as it was")
	return true
