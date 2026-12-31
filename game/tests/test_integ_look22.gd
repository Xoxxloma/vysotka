## (1) A talk's window in a room hides the bottom HUD, all back as it shuts (the shelter keeps its drum, §8к.8);
## (2) a speaker with no portrait: no hero's frame either, the line the window's whole width; (3) the psychosis
## block on a dark translucent backing, no colour of its own.
extends TestCase

const SOURCE := &"test_integ_look22"
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")

var _scene: Node
var _director: RunDirector
var _controller: DrumController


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
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A drum with the floor on (its ampoules' row shown), as test_ampoule stages it.
func _drum_rig() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	for row: Array in [[&"psychosis/start_accumulated", 0.0], [&"psychosis/ampoules", 1.0],
			[&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0]]:
		_knob(row[0], row[1])
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true


func _shown(hud: GameHud, part: String) -> bool:
	var node := hud.find_child(part, true, false) as CanvasItem
	check(node != null, "control: the HUD's %s" % part)
	return node != null and node.visible


# --- (1) the bottom HUD under a talk's window ------------------------------------------

func test_the_bottom_hud_hidden_while_a_talk_is_open_back_as_it_shuts() -> bool:
	var hud := GameHud.new()
	add_node(hud)
	await frames(1)
	hud.set_controls_hint_visible(true)
	check(_shown(hud, "Resources") and _shown(hud, "Drum") and hud.is_controls_hint_visible(), "control: all shown in a room")
	hud.set_talk_open(true)
	check(hud.is_talk_open(), "a talk open")
	check(not _shown(hud, "Resources"), "no health, no dash under the window")
	check(not _shown(hud, "Drum"), "no drum, no psychosis, no ampoules' row")
	check(not hud.is_controls_hint_visible(), "no controls hint")
	hud.set_talk_open(false)
	check(_shown(hud, "Resources") and _shown(hud, "Drum") and hud.is_controls_hint_visible(), "all back as it shuts")
	# §8к.8: in the shelter the drum stays by the engineer's and the doctor's talks.
	hud.set_shelter(true)
	hud.set_shelter_drum(true)
	hud.set_talk_open(true)
	check(_shown(hud, "Drum"), "§8к.8 the shelter's talk: the drum shown")
	check(not _shown(hud, "Resources") and not hud.is_controls_hint_visible(), "the shelter's own: no health, no hint")
	hud.set_shelter(false)
	check(not _shown(hud, "Drum"), "out of the shelter with the window still open: hidden")
	hud.set_talk_open(false)
	check(_shown(hud, "Drum") and _shown(hud, "Resources"), "back")
	return true


## The real scene: a resident's talk hides the HUD's bottom, his window has no
## frames, the line the whole width; «Уйти» and the window shut - all back.
func test_a_resident_s_talk_through_the_real_scene() -> bool:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2507)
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
	_director.next_event = ResidentEvents.MOONSHINE
	_director.start_room()
	await physics_frames(3)
	var who := _director.resident()
	if who == null:
		failures.append("no resident")
		return true
	var overlay := _scene.get(&"overlay") as RunOverlay
	var hud := overlay.hud
	var panel := overlay.talk_panel
	check(_shown(hud, "Resources") and _shown(hud, "Drum"), "control: the HUD in his room")
	var player: Player = _scene.get(&"player")
	player.teleport(who.global_position + Vector3(0.0, 0.0, 1.4))
	await physics_frames(3)
	who.talk_asked.emit()
	await physics_frames(10)
	check(panel.visible, "control: his window")
	check(hud.is_talk_open(), "(1) the HUD knows")
	check(not _shown(hud, "Resources") and not _shown(hud, "Drum"), "(1) no health, dash, drum, psychosis under it")
	var ally_frame := panel.find_child("AllyFrame", true, false) as Control
	var hero_frame := panel.find_child("HeroFrame", true, false) as Control
	var column := panel.find_child("Text", true, false) as Control
	# The neighbours' portraits: his on the left, the hero's dimmed on the right; a speaker
	# with none (the stray thing) the plate alone - (2), test_neighbour_portraits.
	check(ally_frame.visible and String(panel.portraits()["ally"]).contains("/moonshiner/"), "his portrait on the left: %s" % panel.portraits()["ally"])
	check(hero_frame.visible and not bool(panel.portraits()["hero_bright"]), "the hero's on the right, dimmed")
	check(column.get_global_rect().size.x > 0.0, "control: the text column")
	# Through his lines to the deals, then «Уйти».
	for line in 4:
		var talk := _resident_talk()
		if talk == null or talk.is_waiting():
			break
		for press in 2:
			Input.action_press(&"interact")
			await physics_frames(1)
			Input.action_release(&"interact")
			await physics_frames(1)
		await physics_frames(10)
	var screen := (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen)
	check(screen.is_open(), "control: the deals")
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	# Between the physics ticks, as the game's input comes: its unpause inside a tick let
	# the step run with the paused tick's flush skipped - a second add of each awake body
	# («p_elem->_root»).
	await frames(1)
	screen.get_viewport().push_input(cancel)
	for wait in 12:
		if not panel.visible:
			break
		await seconds(0.5)
	check(not panel.visible, "control: the window shut")
	check(not hud.is_talk_open(), "(1) the HUD knows it shut")
	check(_shown(hud, "Resources") and _shown(hud, "Drum"), "(1) all back")
	return true


## A speaker with a portrait (the Trio's heads) keeps both frames.
func test_a_speaker_with_a_portrait_keeps_both_frames() -> bool:
	var panel := TalkPanel.new()
	add_node(panel)
	await frames(1)
	panel.show_speaker(&"engineer", "Инженер", "строка", -1, "")
	check((panel.find_child("AllyFrame", true, false) as Control).visible, "the speaker's frame")
	check((panel.find_child("HeroFrame", true, false) as Control).visible, "the hero's, dimmed")
	panel.show_speaker(&"resident", "Самогонщик", "строка", -1, "")
	check(not (panel.find_child("HeroFrame", true, false) as Control).visible, "(2) none: no hero's frame")
	panel.show_speaker(&"engineer", "Инженер", "строка", -1, "")
	check((panel.find_child("HeroFrame", true, false) as Control).visible, "back with a picture")
	return true


# --- (3) the psychosis block's backing -------------------------------------------------

func test_the_psychosis_block_on_a_dark_backing() -> bool:
	_drum_rig()
	var bar := PsychosisBar.new()
	bar.size = Vector2(360.0, 90.0)
	add_node(bar)
	bar.bind(_controller)
	await frames(2)
	var backing := bar.get_backing()
	check(backing != null and backing.get_index() == 0, "(3) the backing, first: all of the block over it")
	if backing == null:
		return true
	check(backing.color.a >= 0.3 and backing.color.a <= 0.7, "(3) translucent: %s" % backing.color)
	check(maxf(backing.color.r, maxf(backing.color.g, backing.color.b)) < 0.05, "(3) dark, no colour of its own (no signal): %s" % backing.color)
	check(not bar.ampoule_text().is_empty(), "control: the floor on, the ampoules' row shown")
	var rect := backing.get_rect()
	for part in ["Caption", "MidLabel", "HighLabel", "BaseLabel", "Back", "Ampoule", "AmpouleRing"]:
		var node := bar.find_child(part, true, false) as Control
		check(node != null, "control: %s" % part)
		if node != null:
			check(rect.encloses(node.get_rect()), "(3) %s on the backing: %s in %s" % [part, node.get_rect(), rect])
	return true


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
