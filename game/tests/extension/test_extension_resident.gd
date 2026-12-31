## Extension probe «a new resident» (rules §8ш; docs/engineering.md §14 П4): a stand-in resident deals in an event room
## through the extension point alone. Green means, with no file of the game edited:
## 1. a row given at run time (ResidentEvents.give) and a deal script of his own under tests/extension/: his tier's
##    rooms may draw him once he is ready, the neighbours' tour stops at him; not ready - neither, and the tier's draw
##    is as it was;
## 2. in his room he stands by his row's model and thing, says his row's talk, offers his script's rows with their
##    numbers (its own knob), his deal is done and written, his hooks heard in order to the room's end;
## 3. a row short of its price stays to be seen, grey; one that gives nothing is left out while another is open;
## 4. taken back, nothing of him is left.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const PROBE := preload("res://tests/extension/probe_resident.gd")
const WHO := &"probe_resident"
const SEED := 118100

var _scene: MAIN
var _director: RunDirector
var _table: Translation
var _deals: Array[EventDeal] = []


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null
	_deals.clear()
	ResidentEvents.take(WHO)
	if _table != null:
		TranslationServer.remove_translation(_table)
	_table = null
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


static func _row(ready: bool) -> Dictionary:
	return {
		"tier": 1, "ready": ready, "deal": "res://tests/extension/probe_resident.gd", "model": "snitch",
		"thing": ["stool", Vector3(0.45, 0.5, 0.45)], "talk": ["NAME", "HERO"], "greets": ["NAME"],
	}


func _give_words() -> void:
	_table = Translation.new()
	_table.locale = TranslationServer.get_locale()
	for part: String in ["NAME", "TALK_1", "TALK_2", "LINE_2", "AFTER_1", "AGAIN"]:
		_table.add_message(ResidentEvents.key(WHO, part), "Слова %s." % part)
	_table.add_message(ResidentEvents.key(WHO, "OPT_1"), "Отдать {price}")
	TranslationServer.add_translation(_table)


func test_his_row_puts_him_on_his_tier() -> bool:
	var was := ResidentEvents.pool(1, {}, 0)
	var stops := NeighbourTour.stops(1)
	check(ResidentEvents.def(WHO) == null and not was.has(WHO), "control: no such resident")
	check(ResidentEvents.give(WHO, _row(false)), "given, not ready")
	check_eq(ResidentEvents.pool(1, {}, 0), was, "not ready: the tier's draw as it was")
	check_eq(NeighbourTour.stops(1), stops, "nor on the tour of the ready ones")
	ResidentEvents.take(WHO)
	check(ResidentEvents.give(WHO, _row(true)), "given, ready")
	check_eq(ResidentEvents.pool(1, {}, 0), was + ([WHO] as Array[StringName]), "ready: among his tier's")
	check(not ResidentEvents.pool(1, {WHO: "leave"}, 0).has(WHO), "§8ш.3: once a run")
	check_eq(NeighbourTour.stops(1), stops + ([WHO] as Array[StringName]), "the tour's last stop on his tier")
	ResidentEvents.take(WHO)
	check(ResidentEvents.def(WHO) == null, "taken back")
	check_eq(ResidentEvents.pool(1, {}, 0), was, "the draw as before")
	return true


func test_his_room_his_talk_his_deal() -> bool:
	check(ResidentEvents.give(WHO, _row(true)), "control: given")
	_give_words()
	await _enter_his_room()
	var who := _director.resident()
	var deal := _director.services.events.deal as PROBE
	check(who != null and deal != null, "his room: he stands in it, his own deal")
	if who == null or deal == null:
		return true
	check_eq(who.model, "snitch", "by his row's model")
	check(who.thing_node() != null, "his row's thing by him")
	var said := NeighbourTalks.opening(WHO, _director.run.rng(1), NeighbourTalks.TALK)
	check_eq(said.map(func(entry: Dictionary) -> bool: return entry["hero"]), [false, true, false], "his row's speakers, then his deal's line")
	var price := roundi(PROBE.tuned(PROBE.PRICE))
	_director.run.scrap = price - 1
	var open: bool = _director.services.events.event_rows()[0]["on"]
	check(not open, "short of the price: his row grey")
	check(not _director.services.events.choose_event(&"opt_1"), "and not chosen")
	_director.run.scrap = price + 3
	var row := _director.services.events.event_rows()[0]
	check_eq(row["text"], "Отдать %d" % price, "his row with its number")
	open = row["on"]
	check(open, "open with the scrap")
	check(_director.services.events.choose_event(&"opt_1"), "taken")
	await physics_frames(2)
	check_eq(_director.run.scrap, 3, "its price paid")
	check(_deals.size() == 1 and _deals[0].event == WHO and _deals[0].scrap == -price, "event_done tells it")
	check(not _director.services.events.choose_event(&"opt_1"), "never twice")
	_director.services.events.drop_resident()
	check_eq(deal.calls, [&"entered", &"opt_1", &"talked", &"left"] as Array[StringName], "his hooks in order")
	return true


func test_a_grey_row_is_seen_for_its_price_alone() -> bool:
	check(ResidentEvents.give(WHO, _row(true)), "control: given")
	_give_words()
	await _enter_his_room()
	var events := _director.services.events
	var deal := events.deal as PROBE
	_director.run.scrap = 0
	deal.more = [deal.row(&"opt_2", {}, false)]
	check_eq(_shown(), {&"opt_1": false, &"opt_2": false} as Dictionary[StringName, bool], "none open: both seen")
	deal.more.append(deal.row(&"opt_3", {}))
	check_eq(_shown(), {&"opt_1": false, &"opt_3": true} as Dictionary[StringName, bool], "one open: the empty one gone, the dear one grey")
	check(not events.choose_event(&"opt_1") and not events.choose_event(&"opt_2"), "neither taken")
	return true


## His rows on the screen: which, open or grey.
func _shown() -> Dictionary[StringName, bool]:
	var out: Dictionary[StringName, bool] = {}
	for row in _director.services.events.event_rows():
		var id: StringName = row["id"]
		out[id] = row["on"]
	return out


## The real scene on the game's defaults, tier 1's event room with him in it.
func _enter_his_room() -> void:
	MAIN.pending_seed = _seed_with_an_event()
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.director
	await RunSteps.past_the_intro(_director)
	_director.basement_talk().exit_asked.emit()
	await RunSteps.room_built(_director)
	_director.event_done.connect(func(made: EventDeal) -> void: _deals.append(made))
	var plan := _director.plan()
	_director.run.room = _event_room(plan)
	check_eq(plan.type_of(_director.run.room), Tiers.EVENT, "control: the tier's event room")
	_director.next_event = WHO
	_director.start_room()
	await physics_frames(3)


## The number of the plan's event room; 0 none (§8ят: a plan whose skirmishes all stand in its soft rooms).
static func _event_room(plan: TierPlan) -> int:
	for index in plan.size():
		if plan.type_of(index + 1) == Tiers.EVENT:
			return index + 1
	return 0


static func _seed_with_an_event() -> int:
	var run_seed := SEED
	while _event_room(TierPlan.build(run_seed, 1)) == 0 and run_seed < SEED + 60:
		run_seed += 1
	return run_seed
