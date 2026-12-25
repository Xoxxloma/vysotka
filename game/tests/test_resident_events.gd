## Rules §8ш, §8ш.6: the residents' event rooms - one a tier in place of a skirmish, no fight, the resident
## in his own model (lighter than the enemies), harmless to blows; E: his lines and deals («Уйти» last), each
## deal gives exactly its own, a price in health never kills; the record has the event and the choice.
extends TestCase

const SOURCE := &"test_resident_events"
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")

var _scene: Node
var _director: RunDirector


## The deals right after the greeting (event/meeting_talks 0): the meeting talk is test_meeting_talks37's.
func pinned() -> Dictionary:
	return {&"event/meeting_talks": 0.0}


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	for action: StringName in [&"interact", &"ui_cancel"]:
		Input.action_release(action)
	if tree != null:
		tree.paused = false
	# The gamepad's test sends a pad's buttons: the next test's hints must be the keyboard's again.
	Settings.last_device = &"keyboard"
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene in the event room of tier 1 with `event` (its door open).
func _in_the_event(event: StringName, seed: int) -> Resident:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	# The loop's psychosis whatever preset a test before left.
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
	check(room >= 4, "control: the plan's event room: %d" % room)
	_director.run.room = room
	_director.next_event = event
	_director.start_room()
	await physics_frames(3)
	return _director.resident()


## Talk to him through his lines (the deals offered).
func _talk(who: Resident) -> void:
	var player: Player = _scene.get(&"player")
	player.teleport(who.global_position + Vector3(0.0, 0.0, 1.4))
	await physics_frames(3)
	who.talk_asked.emit()
	for line in 4:
		await physics_frames(10)
		var talk := _resident_talk()
		if talk == null or talk.is_waiting():
			break
		Input.action_press(&"interact")
		await physics_frames(1)
		Input.action_release(&"interact")
		await physics_frames(1)
		Input.action_press(&"interact")
		await physics_frames(1)
		Input.action_release(&"interact")


func _drum() -> DrumController:
	return _scene.get(&"drum")


# --- the plan ------------------------------------------------------------------------

func test_one_event_a_tier_from_room_four_in_place_of_a_skirmish() -> bool:
	_knob(&"tier/event_rooms", 1.0)
	# §8ш.7: 500 plans a tier, exactly one each - but a plan of tier 1 whose skirmishes all stand in its soft
	# rooms (§8ят: the first tier/soft_rooms fighting rooms), which has none (R-3).
	var off := 0
	var none := 0
	var soft := TierPlan.SOFT_START.rooms()
	for seed in range(1, 501):
		for tier in [1, 2]:
			var plan := TierPlan.build(seed, tier)
			var events := 0
			var ordinal := 0
			var all_soft := true
			for index in plan.size():
				var type := plan.type_of(index + 1)
				ordinal += 1 if Tiers.FIGHTING.has(type) else 0
				all_soft = all_soft and (type != Tiers.SKIRMISH or ordinal <= soft)
				if type == Tiers.EVENT:
					events += 1
					if index + 1 < 4:
						off += 1
			if events == 0 and tier == 1 and all_soft:
				none += 1
			elif events != 1:
				off += 1
	check_eq(off, 0, "§8ш.7 one event a tier from room 4 in every plan but R-3's (500 seeds, both tiers)")
	check(none > 0 and none < 100, "control: R-3's plans on tier 1: %d of 500" % none)
	_knob(&"tier/event_rooms", 0.0)
	for seed in range(1, 11):
		var plan := TierPlan.build(seed, 1)
		for index in plan.size():
			check(plan.type_of(index + 1) != Tiers.EVENT, "tier/event_rooms 0: none")
	return true


func test_the_pool_is_the_tier_s_ready_events_not_met() -> bool:
	var one := ResidentEvents.pool(1, {}, 0)
	check(one.has(ResidentEvents.MOONSHINE) and one.has(ResidentEvents.RADIO), "tier 1's: %s" % [one])
	check(not one.has(ResidentEvents.RED_CORNER), "not tier 2's")
	check(ResidentEvents.pool(2, {}, 0).has(ResidentEvents.RED_CORNER), "tier 2's red corner")
	check(not ResidentEvents.pool(1, {ResidentEvents.MOONSHINE: "leave"}, 0).has(ResidentEvents.MOONSHINE), "§8ш.3 once a run")
	check(not ResidentEvents.pool(1, {}, 1).has(ResidentEvents.STRAY_THING), "§8ш.5 the stray thing not before breakthrough 2")
	for key: StringName in [&"ROOM_EVENT", &"EVENT_KEYS", &"EVENT_KEYS_PAD", ResidentEvents.LEAVE_KEY]:
		check(Strings.of(key) != String(key), "the strings table has %s" % key)
	return true


# --- the room ------------------------------------------------------------------------

func test_the_event_room_no_fight_its_door_open_the_resident_in_his_own_picture() -> bool:
	var who := await _in_the_event(ResidentEvents.MOONSHINE, 2501)
	check(who != null, "§8ш.2 the resident")
	check_eq(_director.state, RunDirector.State.CLEARED, "§8ш.1 no fight")
	check_eq(_director.room_type(), Tiers.EVENT, "the event room")
	var open := false
	for door in (_scene.get(&"arena") as Arena).get_doors():
		open = open or door.is_open()
	check(open, "§8ш.1 the door on open at once")
	var line := (_scene.get(&"overlay") as RunOverlay).hud.get_room_text()
	var this_room := line.split(" · дальше")[0]
	check(this_room.contains(Strings.of(&"ROOM_EVENT")) and not this_room.contains(Strings.of(&"ROOM_REST")), "the HUD: a resident's room, no rest: %s" % line)
	if who == null:
		return true
	check(not who.is_in_group(Groups.ENEMIES), "no enemy: not in the count")
	var meshes := who.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(), "control: his model")
	for node in meshes:
		var mesh := node as MeshInstance3D
		if mesh.get_parent() != null and mesh.get_parent().name == "Thing":
			continue
		# The things in his hands (HeldThings) keep their own paints.
		var in_hand := false
		for up in [mesh.get_parent(), mesh.get_parent().get_parent() if mesh.get_parent() != null else null]:
			in_hand = in_hand or (up != null and String(up.name).begins_with("Held_"))
		if in_hand:
			continue
		var toon := mesh.material_override as ShaderMaterial
		check(toon != null or ArtToon.mode == ArtToon.Mode.OFF, "§8ш.7 a toon material")
		if toon != null:
			# §8ш.7: his own picture, no grey, lifted over the enemies'.
			var colour: Color = toon.get_shader_parameter(&"albedo_color")
			check(colour.r > 1.2 and colour.r > colour.b, "35.7 his paint lifted, warm: %s" % colour)
			check(bool(toon.get_shader_parameter(&"use_texture")), "35.7 his own picture")
	return true


func test_a_blow_does_him_no_harm_he_flinches_and_steps_back() -> bool:
	var who := await _in_the_event(ResidentEvents.MOONSHINE, 2502)
	if who == null:
		failures.append("no resident")
		return true
	var player: Player = _scene.get(&"player")
	player.teleport(who.global_position + Vector3(0.0, 0.0, 1.2))
	await physics_frames(2)
	var at := who.global_position
	var thing := who.thing_node()
	var thing_at := thing.global_position if thing != null else Vector3.ZERO
	var sign_of_him := who.get_node_or_null(^"Name") as Label3D
	check((sign_of_him != null and sign_of_him.visible) or Resident._flat(player.global_position - at).length() > Resident.SEEN_REACH, "§8ш.7 his name seen near")
	Events.player_swung.emit()
	await seconds(0.4)
	check_eq(who.flinches, 1, "§8ш.6 he flinches")
	check(Resident._flat(who.global_position - at).length() > 0.3, "and steps back: %.2f m" % Resident._flat(who.global_position - at).length())
	if thing != null:
		check(thing.global_position.distance_to(thing_at) < 0.01, "§8ш.7 his thing stays put")
	await seconds(2.8)
	check(Resident._flat(who.global_position - at).length() < 0.05, "§8ш.7 back to his spot")
	return true


# --- the deals -----------------------------------------------------------------------

func test_moonshine_heals_40_and_adds_15_psychosis() -> bool:
	var who := await _in_the_event(ResidentEvents.MOONSHINE, 2503)
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	health.apply_hit(HitInfo.make(60.0, HitInfo.KIND_AREA))
	var hp := health.hp
	var psychosis := _drum().psychosis_accumulated()
	await _talk(who)
	var talk := _resident_talk()
	check(talk != null and talk.is_waiting(), "§8ш.2 his lines over: the deals")
	var screen := ((_scene.get(&"overlay") as RunOverlay).screen(EVENT_OFFER.KIND) as EventChoiceScreen)
	check(screen.is_open(), "the deals' screen")
	check_eq(screen.row_ids(), [&"opt_1", ResidentEvents.LEAVE] as Array[StringName], "§8ш.2 «Уйти» the last")
	check(screen.choose(&"opt_1"), "drink")
	await physics_frames(2)
	check_near(health.hp - hp, 40.0, "§8ш.3 +40 health", 0.01)
	check_near(_drum().psychosis_accumulated() - psychosis, 15.0, "+15 psychosis", 0.01)
	check(who.talked, "once")
	check_eq(String(_director.run.events_met.get(ResidentEvents.MOONSHINE, "")), "opt_1", "met this run")
	return true


func test_radio_tunes_minus_20_psychosis_for_10_health_never_killing() -> bool:
	var who := await _in_the_event(ResidentEvents.RADIO, 2504)
	_drum().add_psychosis(30.0, false)
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	health.apply_hit(HitInfo.make(health.hp - 5.0, HitInfo.KIND_AREA))
	var psychosis := _drum().psychosis_accumulated()
	await _talk(who)
	check(((_scene.get(&"overlay") as RunOverlay).screen(EVENT_OFFER.KIND) as EventChoiceScreen).choose(&"opt_1"), "tune")
	await physics_frames(2)
	check_near(psychosis - _drum().psychosis_accumulated(), 20.0, "§8ш.6 psychosis −20", 0.01)
	check(health.hp >= 1.0 and not health.is_dead(), "§8ш.3 the price never kills: %.1f" % health.hp)
	check_near(health.hp, 1.0, "5 - 10: down to 1", 0.01)
	return true


func test_red_corner_minus_30_psychosis_and_a_fifth_of_the_run_s_scrap() -> bool:
	var who := await _in_the_event(ResidentEvents.RED_CORNER, 2508)
	_director.run.scrap = 50
	_drum().add_psychosis(40.0, false)
	var psychosis := _drum().psychosis_accumulated()
	await _talk(who)
	check(((_scene.get(&"overlay") as RunOverlay).screen(EVENT_OFFER.KIND) as EventChoiceScreen).choose(&"opt_1"), "read the rules")
	await physics_frames(2)
	check_near(psychosis - _drum().psychosis_accumulated(), 30.0, "§8ш.3 psychosis −30", 0.01)
	check_eq(_director.run.scrap, 40, "§8ш.3 the run's scrap −20 %%: 50 - 10")
	return true


func test_leave_takes_nothing_and_the_record_has_it() -> bool:
	var who := await _in_the_event(ResidentEvents.MOONSHINE, 2506)
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	var hp := health.hp
	await _talk(who)
	var screen := ((_scene.get(&"overlay") as RunOverlay).screen(EVENT_OFFER.KIND) as EventChoiceScreen)
	# Esc / B: «Уйти».
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	screen.get_viewport().push_input(cancel)
	await physics_frames(3)
	check(not screen.is_open(), "§8ш.2 Esc: left")
	check(who.talked, "the talk over")
	check_near(health.hp, hp, "nothing taken", 0.01)
	var log: RunLog = _scene.get(&"run_log")
	var events := (log.snapshot().get("events", []) as Array).filter(func(event: Dictionary) -> bool: return event.get("type", "") == "resident")
	check_eq(events.size(), 1, "§8ш.4 the record: the event")
	if not events.is_empty():
		check_eq(String(events[0].get("event", "")), "moonshine", "its id")
		check_eq(String(events[0].get("choice", "")), "leave", "the choice")
	return true


func test_the_choice_by_a_gamepad_grey_rows_skipped() -> bool:
	var screen := EventChoiceScreen.new()
	add_node(screen)
	await physics_frames(1)
	var offer := EVENT_OFFER.new("Тест", [
		{"id": &"opt_1", "text": "первый", "on": true},
		{"id": &"opt_2", "text": "серый", "on": false},
	] as Array[Dictionary])
	var chosen: Array[StringName] = []
	offer.chosen.connect(func(id: StringName) -> void: chosen.append(id))
	check(screen.show_offer(offer), "the deals' offer shown")
	check(not screen.choose(&"opt_2"), "§8ш.6 a grey row not chosen")
	check(screen.row(&"opt_1").has_focus(), "the first row focused")
	await physics_frames(2)
	var down := InputEventJoypadButton.new()
	down.button_index = JOY_BUTTON_DPAD_DOWN
	down.pressed = true
	Input.parse_input_event(down)
	await physics_frames(2)
	var up := down.duplicate() as InputEventJoypadButton
	up.pressed = false
	Input.parse_input_event(up)
	await physics_frames(1)
	check(screen.row(ResidentEvents.LEAVE).has_focus(), "§8ш.5 the cross down: past the grey row to «Уйти»")
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.pressed = true
	Input.parse_input_event(accept)
	await physics_frames(2)
	var release := accept.duplicate() as InputEventJoypadButton
	release.pressed = false
	Input.parse_input_event(release)
	await physics_frames(1)
	check_eq(chosen, [ResidentEvents.LEAVE] as Array[StringName], "§8ш.5 A chooses")
	tree.paused = false
	return true


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
