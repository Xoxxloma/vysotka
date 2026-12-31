## Every swap into the drum through the screens as the player goes - the event's screen, the cards, the circle -
## ends the choice and the game goes on (the circle shows the director's chambers; a chamber the director turns
## down brings the cards back). The storekeeper's exchange (§8ш.3), the radio's passives, an elite's augmentation
## over a full drum, the off-shift's reorder.
extends TestCase

const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const SOURCE := &"test_chamber_swaps30"
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const PLACE_KEYS := preload("res://tests/stubs/place_keys.gd")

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
## loop's drum (preset 7).
func _event_room(event: StringName, seed: int) -> void:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	var room := 0
	for index in _director.plan().size():
		if _director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = event
	_director.start_room()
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


## The director's places for `id`, never the run's own chamber (§8яяг.2).
func _places_for(id: StringName) -> Array[int]:
	return _director.services.rewards.augment_chambers(id).filter(PLACE_KEYS.places(_drum().drum).has)


func _held_augments() -> Array:
	return AugmentDraw.chambers_held(_drum().drum) as Array


## The event's row `choice` chosen on its screen, as the player does.
func _choose_on_event_screen(choice: StringName) -> void:
	_director.services.events.offer_event()
	check((_overlay().screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open(), "the event's screen")
	check((_overlay().screen(EVENT_OFFER.KIND) as EventChoiceScreen).choose(choice), "its row %s" % choice)


## The card of `id` chosen: the circle open. Its chambers (the ringed ones).
func _card(id: StringName) -> Array[int]:
	var cards := (_overlay().screen(&"cards") as CardChoiceScreen)
	var index := -1
	var shown := cards.cards()
	for i in shown.size():
		if StringName(shown[i].get("id", &"")) == id:
			index = i
	check(cards.is_open() and index >= 0 and cards.choose(index), "the card %s" % id)
	check((_overlay().screen(&"chamber") as ChamberChoiceScreen).is_open(), "the circle for %s" % id)
	return (_overlay().screen(&"chamber") as ChamberChoiceScreen).allowed()


## Esc as the keyboard gives it (the pause action), pressed and let go.
func _esc() -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = &"pause"
		event.pressed = pressed
		tree.root.push_input(event)


## An offer that is not the exchange: «В ЛОМ» under its cards, Esc does nothing.
func _check_scrap_kept(label: String) -> void:
	var cards := (_overlay().screen(&"cards") as CardChoiceScreen)
	check(cards.extra_button().visible, "%s: «В ЛОМ» kept" % label)
	_esc()
	check(cards.is_open() and _director.state == RunDirector.State.CHOOSE, "%s: Esc - the choice still to be made" % label)


## The choice over and the room going on.
func _check_over(label: String) -> void:
	check(_director.state != RunDirector.State.CHOOSE, "%s: the choice over (state %d)" % [label, _director.state])
	check(not tree.paused, "%s: the game goes on" % label)
	check(not (_overlay().screen(&"cards") as CardChoiceScreen).is_open() and not (_overlay().screen(&"chamber") as ChamberChoiceScreen).is_open(), "%s: no screen left" % label)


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
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			offered.assign(offer.options()))
	_choose_on_event_screen(&"opt_1")
	check(not offered.is_empty() and tree.paused, "the exchange's cards, the game still")
	if offered.is_empty():
		return true
	var id := offered[0]
	var allowed := _card(id)
	check(not allowed.is_empty(), "§8ш.3 a chamber to give up")
	for chamber in allowed:
		check(held.has(chamber), "§8ш.3 only a chamber holding one: %d (held %s)" % [chamber, held])
	check((_overlay().screen(&"chamber") as ChamberChoiceScreen).get_text().contains(Strings.of(&"CHAMBER_NOTE_EXCHANGE")), "the exchange's line on the circle: %s" % (_overlay().screen(&"chamber") as ChamberChoiceScreen).get_text())
	if allowed.is_empty():
		return true
	var given := _drum().drum.module_at(allowed[0])
	check((_overlay().screen(&"chamber") as ChamberChoiceScreen).choose(allowed[0]), "the chamber chosen")
	_check_over("the storekeeper")
	check_eq(_drum().drum.module_at(allowed[0]), id, "the new one in")
	check(not _drum().drum.module_ids().has(given), "the old one given up: %s" % given)
	check(_drum().drum.has_empty(), "the empty chambers stay empty")
	check_eq(_director.run.scrap, scrap, "§8ш.3 nothing for the old one")
	return true


## §8ш.3 (a new one for the old, nothing for it): no «В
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
	var cards := (_overlay().screen(&"cards") as CardChoiceScreen)
	check(cards.is_open() and _director.state == RunDirector.State.CHOOSE, "control: the exchange's cards")
	if not cards.is_open():
		return true
	check(not cards.extra_button().visible, "no «В ЛОМ» under the exchange's cards")
	check(not _director.services.rewards.scrap_augments(), "no scrap for it by the director either")
	check(cards.get_text().contains(UiFocus.keys(&"CARD_KEYS_LEAVE").strip_edges()), "the keys' line says Esc declines: %s" % cards.get_text())
	# A card, the circle, Esc: back to the cards (as ever); Esc again: declined.
	var shown := cards.cards()
	if not shown.is_empty():
		_card(StringName(shown[0].get("id", &"")))
		_esc()
		check(cards.is_open() and not (_overlay().screen(&"chamber") as ChamberChoiceScreen).is_open(), "Esc on the circle: back to the cards")
	_esc()
	_check_over("Esc on the exchange's cards")
	check_eq(_director.state, RunDirector.State.CLEARED, "the room as it was")
	check_eq(_drum().drum.module_ids(), held, "the drum as it was")
	check_eq(_director.run.scrap, scrap, "no scrap")
	check(_director.resident().talked, "the deal spent")
	await physics_frames(5)
	check(not tree.paused and _director.state == RunDirector.State.CLEARED, "5 frames on: still going")
	return true


## A full drum: the circle rings the chambers holding an augmentation (the
## loop's own «волна» one of them), never the cursed one; chosen, the game goes
## on (green on the old code too: with no empty chamber the two agreed).
func test_storekeeper_over_a_full_drum_ends_the_choice() -> bool:
	await _event_room(ResidentEvents.STOREKEEPER, 3009)
	_load(99)
	check(not _drum().drum.has_empty(), "control: no empty chamber")
	var held := _held_augments()
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			offered.assign(offer.options()))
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
	check((_overlay().screen(&"chamber") as ChamberChoiceScreen).choose(allowed[0]), "chosen")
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
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			offered.assign(offer.options()))
	_choose_on_event_screen(&"opt_1")
	if offered.is_empty():
		check(false, "control: the exchange's cards")
		return true
	var empty := -1
	for chamber in _drum().drum.chamber_count():
		if empty < 0 and _drum().drum.is_empty_chamber(chamber):
			empty = chamber
	check(empty >= 0, "control: an empty chamber")
	var circles: Array[Offer] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.kind == CHAMBER_OFFER.KIND:
			circles.append(offer))
	var cards := (_overlay().screen(&"cards") as CardChoiceScreen)
	check(cards.is_open() and cards.choose(0), "a card")
	check(not circles.is_empty(), "control: the circle offered")
	if circles.is_empty():
		return true
	# The circle of an install's chambers (the old one's, out of step with the run), the empty one chosen.
	var circle := circles.back() as CHAMBER_OFFER
	circle.allowed.append(empty)
	check(circle.put_in(empty), "an empty chamber chosen")
	check_eq(_director.state, RunDirector.State.CHOOSE, "turned down: the choice still to be made")
	check(cards.is_open(), "the cards back on the screen")
	check_eq(cards.cards().size(), offered.size(), "the same cards")
	check(_drum().drum.is_empty_chamber(empty), "nothing put in")
	# Taken the right way after it: over.
	var allowed := _card(offered[0])
	if not allowed.is_empty():
		(_overlay().screen(&"chamber") as ChamberChoiceScreen).choose(allowed[0])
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
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			offered.assign(offer.options()))
	_choose_on_event_screen(&"opt_2")
	var label := "the radio, %s" % ("full drum" if full else "empty chambers left")
	check_eq(offered.size(), 2, "%s: 2 passives" % label)
	if offered.is_empty():
		return
	_check_scrap_kept(label)
	var id := offered[offered.size() - 1]
	var allowed := _card(id)
	check(not allowed.is_empty(), "%s: a chamber" % label)
	check_eq(allowed, _places_for(id), "%s: the circle's places the director's" % label)
	if not allowed.is_empty():
		(_overlay().screen(&"chamber") as ChamberChoiceScreen).choose(allowed[allowed.size() - 1])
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
	_director.services.rewards.elite_drop(spot, null)
	var pickups := _director.get_augment_pickups()
	check_eq(pickups.size(), 1, "control: the container")
	if pickups.is_empty():
		return true
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.AUGMENT_CHOICE:
			offered.assign(offer.options()))
	pickups[0].taken.emit(pickups[0])
	check(not offered.is_empty() and tree.paused, "its cards, the game still")
	if offered.is_empty():
		return true
	_check_scrap_kept("the elite's augmentation")
	# A held one's card is its next level (no circle) - a new one's.
	var new := offered.filter(func(id: StringName) -> bool: return not _drum().drum.module_ids().has(id))
	var pick: StringName = new[0] if not new.is_empty() else offered[0]
	var allowed := _card(pick)
	check_eq(allowed, _places_for(pick), "the circle's places the director's")
	check(not allowed.is_empty(), "any chamber of the drum: %s" % [allowed])
	var scrap := _director.run.scrap
	if not allowed.is_empty():
		(_overlay().screen(&"chamber") as ChamberChoiceScreen).choose(allowed[0])
	_check_over("the elite's augmentation")
	check_eq(_director.run.scrap, scrap + roundi(TierRewards.tuned(&"reward/module_scrap")), "the old one to scrap")
	return true


## The off-shift's reorder (§8ш.3): the drum's circle over the paused room, shut
## - the game goes on.
func test_off_shift_reorder_through_the_screens() -> bool:
	await _event_room(ResidentEvents.OFF_SHIFT, 3007)
	_load(2)
	_choose_on_event_screen(&"opt_1")
	var reorder := _overlay().screen(REORDER_OFFER.KIND) as ChamberReorderScreen
	check(reorder.is_open() and tree.paused, "the reorder's circle over the paused room")
	reorder.close()
	check(not reorder.is_open() and not tree.paused, "shut: the game goes on")
	check(not _director.services.purchases.reorder_open(), "the free reorder spent")
	check_eq(_director.state, RunDirector.State.CLEARED, "the room as it was")
	return true
