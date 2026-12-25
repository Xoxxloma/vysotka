## The neighbours' tour (event/tour 1, NeighbourTour): the run is the residents' rooms alone, each in his own
## room (§8яр.1), «Дальше» to the next, laps repeated, no enemies; the hero never dies, psychosis stops short of
## the breakdown. event/tour 0 (TestCase's pin) keeps the plan and the game's own rules.
extends TestCase

const SOURCE := &"test_neighbour_tour37"
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const TIER_1: Array[StringName] = [ResidentEvents.MOONSHINE, ResidentEvents.QUEUE, ResidentEvents.SNITCH, ResidentEvents.RADIO, ResidentEvents.GRANNY]
const TIER_2: Array[StringName] = [ResidentEvents.FOREMAN, ResidentEvents.STOREKEEPER, ResidentEvents.RED_CORNER, ResidentEvents.OFF_SHIFT, ResidentEvents.STRAY_THING]

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	Input.action_release(&"interact")
	if tree != null:
		tree.paused = false
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene, a run of `seed` with event/tour `tour` (the game's one event
## room a tier, as out of the tests).
func _run(tour: float, seed: int) -> void:
	_close()
	_knob(&"event/tour", tour)
	_knob(&"tier/event_rooms", 1.0)
	# The loop's psychosis whatever preset a test before left.
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")


## The room now: [tier, room, its event, its place, enemies, its state, its door open, the stray thing].
func _room_now() -> Array:
	var info := _director.room_info()
	var enemies := 0
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		if not EnemyWarmup.is_warmup(node):
			enemies += 1
	var doors := (_scene.get(&"arena") as Arena).get_doors()
	var open := not doors.is_empty() and doors[0].is_open()
	return [_director.run.level, _director.run.room, info.event, StringName(info.template), enemies, _director.state, open, _director.services.events.deal.stray]


## Out by «Дальше».
func _next() -> void:
	_director.services.doors.on_door_entered(Door.KIND_NEXT)
	await RunSteps.room_built(_director)


## E by the resident: the lines he opens with.
func _opening() -> Array[String]:
	var who := _director.resident()
	if who == null:
		return []
	var player := _scene.get(&"player") as Player
	player.teleport(who.global_position + Vector3(0.0, 0.0, 1.4))
	await physics_frames(3)
	who.talk_asked.emit()
	await physics_frames(10)
	var talk := _resident_talk()
	return talk.lines if talk != null else ([] as Array[String])


static func _text(id: StringName, part: String) -> String:
	return Strings.of(ResidentEvents.key(id, part))


func test_the_tour_the_residents_alone_lap_after_lap() -> bool:
	await _run(1.0, 3771)
	check_eq(_director.plan().size(), 5, "the tour: tier 1's five rooms")
	for room in range(1, 6):
		check_eq(_director.plan().type_of(room), Tiers.EVENT, "the tour: room %d a resident's" % room)
	var seen: Array[Array] = []
	for step in 20:
		seen.append(_room_now())
		await _next()
	seen.append(_room_now())
	var want_stray: Array[StringName] = [&"DRIP", &"JACKET"]
	for step in 20:
		var lap := step / 10
		var tier := 1 if step % 10 < 5 else 2
		var room := step % 5 + 1
		var row: Array = seen[step]
		var stops := TIER_1 if tier == 1 else TIER_2
		var where := "lap %d, tier %d, room %d" % [lap + 1, tier, room]
		check_eq([row[0], row[1]], [tier, room], "the tour's order: %s" % where)
		check_eq(StringName(row[2]), stops[room - 1], "the resident of %s" % where)
		var own := EventRoom.room_of(tier, stops[room - 1])
		check(own != &"" and StringName(row[3]) == own, "§8яр.1 his own room: %s: expected %s, got %s" % [where, own, row[3]])
		check_eq(int(row[4]), 0, "no enemy: %s" % where)
		check_eq(int(row[5]), RunDirector.State.CLEARED, "no fight: %s" % where)
		check(bool(row[6]), "«Дальше» open: %s" % where)
		if StringName(row[2]) == ResidentEvents.STRAY_THING:
			check_eq(StringName(row[7]), want_stray[lap], "the stray thing of lap %d" % (lap + 1))
	check_eq([seen[20][0], seen[20][1], StringName(seen[20][2])], [1, 1, ResidentEvents.MOONSHINE], "the third lap as the first")
	return true


func test_the_first_lap_his_talk_whatever_the_save_the_next_greetings() -> bool:
	# Heard already in the save, and TestCase's pin (event/meeting_talks 0) on.
	NeighbourTalks.set_heard(ResidentEvents.MOONSHINE)
	await _run(1.0, 3772)
	var want: Array[String] = []
	for k in ResidentEvents.def(ResidentEvents.MOONSHINE).talk.size():
		want.append(_text(ResidentEvents.MOONSHINE, "TALK_%d" % (k + 1)))
	want.append(_text(ResidentEvents.MOONSHINE, "LINE_2"))
	check_eq(await _opening(), want, "lap 1: his meeting talk whatever his save's mark, then his deal")
	_director.services.f1.start_tour(2, 1)
	await physics_frames(4)
	var foreman := await _opening()
	check(not foreman.is_empty() and foreman[0] == _text(ResidentEvents.FOREMAN, "TALK_1"), "lap 1, tier 2: the foreman's talk: %s" % [foreman])
	_director.services.f1.start_tour(1, 2)
	await physics_frames(4)
	check_eq(StringName(_director.room_info().event), ResidentEvents.MOONSHINE, "control: lap 2's first room")
	var greets: Array[String] = []
	for n in NeighbourTalks.greet_speakers(ResidentEvents.MOONSHINE).size():
		greets.append(_text(ResidentEvents.MOONSHINE, "GREET_%d" % (n + 1)))
	var lines := await _opening()
	check_eq(lines.size(), 2, "lap 2: a greeting and his deal: %s" % [lines])
	if lines.size() == 2:
		check(greets.has(lines[0]), "lap 2: a greeting of his: «%s»" % lines[0])
		check_eq(lines[1], _text(ResidentEvents.MOONSHINE, "LINE_2"), "lap 2: then his deal")
	return true


func test_on_the_tour_no_death_no_breakdown() -> bool:
	await _run(1.0, 3773)
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	var drum: DrumController = _scene.get(&"drum")
	health.apply_hit(HitInfo.make(health.hp + 500.0, HitInfo.KIND_AREA))
	check(not health.is_dead(), "the tour: the hero never dies")
	check_near(health.hp, Health.NON_LETHAL_FLOOR, "the tour: down to 1 at most", 0.001)
	drum.add_psychosis(500.0, false)
	await physics_frames(3)
	check_near(drum.psychosis_total(), NeighbourTour.PSYCHOSIS_TOP, "the tour: psychosis 99 at most", 0.001)
	check(not PsychosisLoop.breaking(tree), "the tour: no breakdown")
	# The moonshine's deal at 99: +15 psychosis - none past 99, no breakdown.
	check(_director.services.events.choose_event(&"opt_1"), "control: the moonshine's deal taken")
	await physics_frames(3)
	check_near(drum.psychosis_total(), NeighbourTour.PSYCHOSIS_TOP, "the tour's deal: psychosis 99 at most", 0.001)
	check(not PsychosisLoop.breaking(tree), "the tour's deal: no breakdown")
	_close()
	check_eq(Psychosis.ceiling, Psychosis.MAX, "the tour's ceiling gone with its director")
	return true


func test_the_foreman_s_competition_its_prize_with_no_rival() -> bool:
	await _run(1.0, 3775)
	_director.services.f1.start_tour(2, 1)
	await physics_frames(4)
	check_eq(StringName(_director.room_info().event), ResidentEvents.FOREMAN, "control: the foreman's room")
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.UPGRADE_CHOICE:
			offered.assign(offer.options()))
	var scrap := _director.run.scrap
	await _opening()
	check(_director.services.events.choose_event(&"opt_1"), "control: the competition taken")
	var talk := _resident_talk()
	if talk != null:
		talk.end()
	var rivals := 0
	for step in 60:
		await physics_frames(2)
		var waves := _scene.get(&"waves") as WaveDirector
		rivals = maxi(rivals, waves.get_enemies().size())
		for node in tree.get_nodes_in_group(Groups.ENEMIES):
			if not EnemyWarmup.is_warmup(node):
				rivals = maxi(rivals, 1)
	check_eq(rivals, 0, "the tour: no shock-worker")
	check_eq(_director.state, RunDirector.State.CHOOSE, "the tour: the prize's choice of an upgrade at once")
	check_eq(offered.size(), Upgrades.choice_size(), "the prize's cards")
	check(_director.run.scrap >= scrap + roundi(Knob.default_of(&"event/foreman/scrap")), "the prize's +scrap: %d from %d" % [_director.run.scrap, scrap])
	if not offered.is_empty():
		_director.services.rewards.take_upgrade(offered[0])
	await physics_frames(2)
	var doors := (_scene.get(&"arena") as Arena).get_doors()
	check(not doors.is_empty() and doors[0].is_open(), "«Дальше» open after the prize")
	return true


func test_off_the_plan_and_the_rules_as_before() -> bool:
	await _run(0.0, 3774)
	var types: Array[StringName] = []
	for room in range(1, _director.plan().size() + 1):
		types.append(_director.plan().type_of(room))
	var plan := TierPlan.build(3774)
	var want: Array[StringName] = []
	for room in range(1, plan.size() + 1):
		want.append(plan.type_of(room))
	check_eq(types, want, "event/tour 0: the tier's plan as before")
	check(types.has(Tiers.BOSS) and types.has(Tiers.FIGHT), "control: fights and the boss in it")
	check_eq(NeighbourTour.lap_of(_director.plan(), 1), 0, "event/tour 0: no tour room")
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	check(not health.never_dies, "event/tour 0: the hero may die")
	check_eq(Psychosis.ceiling, Psychosis.MAX, "event/tour 0: the breakdown at 100")
	return true


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
