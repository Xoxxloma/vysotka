## The frame of the tests of a resident's deal (rules §8ш.9): the real scene on the game's defaults, a run on _tier(),
## the resident met in its event room; its deal taken, the offer it makes answered, the tier's next fighting room
## entered and cleared, the tier left - each by the way the game itself goes. No tests of its own.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")
const OPT := &"opt_1"
const SEEDS := 60

var _scene: MAIN
var _director: RunDirector
var _told: Array[EventDeal] = []
var _offer: CARD_OFFER
## The upgrades of the choice opened last (granny's, the window's).
var _upgrades: Array[StringName] = []
## The augmentations of the choice opened last (the storekeeper's, the accountant's).
var _augments: Array[StringName] = []


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null
	_offer = null
	_told.clear()
	_upgrades.clear()
	_augments.clear()
	Tuning.remove_modifiers(ResidentDeal.SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	Upgrades.clear()
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _tier() -> int:
	return 3


## The run straight onto the stairs before the tier: the way up to it is no rule of a resident's.
func pinned() -> Dictionary:
	return {&"run/start_tier": float(_tier())}


## `id` met in the tier's event room of a run by the first seed from `run_seed` that has one.
func _meet(id: StringName, run_seed: int) -> ResidentDeal:
	MetaPerks.open_tier(_tier())
	var found := run_seed
	while _event_room(TierPlan.build(found, _tier())) == 0 and found < run_seed + SEEDS:
		found += 1
	MAIN.pending_seed = found
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.director
	await RunSteps.past_the_intro(_director)
	_director.event_done.connect(func(deal: EventDeal) -> void: _told.append(deal))
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer is CARD_OFFER:
			_offer = offer as CARD_OFFER
		if offer.opens == Offer.UPGRADE_CHOICE:
			_upgrades.assign(offer.options())
		if offer.opens == Offer.AUGMENT_CHOICE:
			_augments.assign(offer.options()))
	check_eq(_director.run.level, _tier(), "control: the tier")
	return await _enter_his_room(id)


func _enter_his_room(id: StringName) -> ResidentDeal:
	_director.run.room = _event_room(_director.plan())
	check(_director.run.room > 0, "control: the tier's event room")
	_director.next_event = id
	_director.start_room()
	await physics_frames(3)
	var deal := _director.services.events.deal
	check(deal != null and deal.def.id == id, "control: %s in his room" % id)
	return deal


static func _event_room(plan: TierPlan) -> int:
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == Tiers.EVENT:
			return room
	return 0


## His first row as the screen has it: {id, text, on}.
func _row() -> Dictionary:
	var row := _director.services.events.event_rows()[0]
	var text: String = row["text"]
	_said(text)
	return row


## `text` is words, not its key, and every number is in its place.
func _said(text: String) -> void:
	check(not text.is_empty() and not text.begins_with("EVENT_") and not text.contains("{"), "words with their numbers: «%s»" % text)


## His first row can be taken; false - grey.
func _open() -> bool:
	var on: bool = _row()["on"]
	return on


## Each of `ids` met twice: the talk, then a greeting; his deal's row in words with every number in its place; the run's
## record has him.
func _each_is_remembered(ids: Array[StringName]) -> void:
	for id in ids:
		if _director == null:
			await _meet(id, 118600)
		else:
			await _enter_his_room(id)
		var one := ResidentEvents.def(id)
		var speakers := one.talk.duplicate()
		speakers.append(ResidentDef.NAME)
		var rng := RandomNumberGenerator.new()
		var talk := NeighbourTalks.opening(id, rng)
		check_eq(talk.map(func(line: Dictionary) -> bool: return line["hero"]), speakers.map(func(who: String) -> bool: return who == ResidentDef.HERO), "%s: the first meeting his whole talk, each line its speaker's, then his deal" % id)
		NeighbourTalks.set_heard(id)
		check_eq(NeighbourTalks.opening(id, rng).size(), 2, "%s: the next one a greeting and his deal" % id)
		_row()
		check(_director.services.events.choose_event(ResidentEvents.LEAVE), "%s: left" % id)
		check(_director.run.events_met.has(id), "%s: met this run" % id)
		var events: Array = _scene.run_log.snapshot().get("events", [])
		check(events.any(func(event: Dictionary) -> bool: return event.get("type", "") == "resident" and event.get("event", "") == String(id)), "%s: in the run's record" % id)


## The row taken; the record of it.
func _take() -> EventDeal:
	_told.clear()
	_offer = null
	check(_director.services.events.choose_event(OPT), "taken")
	return _told[-1] if not _told.is_empty() else EventDeal.new()


## The card `id` of the offer he made chosen; the record of it.
func _pick(id: StringName) -> EventDeal:
	check(_offer != null, "he offers cards to choose from")
	if _offer == null:
		return EventDeal.new()
	check(tree.paused, "the game stands still")
	_said(_offer.title)
	for card in _offer.cards:
		var name: String = card["title"]
		var line: String = card["line"]
		_said(name)
		_said(line)
	_told.clear()
	check(_offer.choose(id), "%s chosen" % id)
	check(not tree.paused, "the game goes on")
	return _told[-1] if not _told.is_empty() else EventDeal.new()


## On to the tier's next fighting room, the ones between passed by; its number, 0 none left.
func _next_fight() -> int:
	var plan := _director.plan()
	for room in range(_director.run.room + 1, plan.size() + 1):
		if Tiers.FIGHTING.has(plan.type_of(room)):
			_director.run.room = room
			_director.start_room()
			await physics_frames(3)
			check_eq(_director.state, RunDirector.State.FIGHT, "control: a fight in room %d" % room)
			return room
	check(false, "control: a fighting room ahead")
	return 0


## The fight under way won.
func _win() -> void:
	_director.ctx.waves.stop()
	_director.end_room()
	await physics_frames(2)


## The tier over: the stairs to the next one, as its boss's door leads.
func _leave_tier() -> void:
	_director.services.rooms.enter_tier(_tier() + 1)
	await physics_frames(2)


func _health() -> Health:
	return _scene.player.health


func _drum() -> DrumController:
	return _director.ctx.drum
