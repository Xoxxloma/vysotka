## A talk in the basement in the game's own scene (rules §8и.3-5, R-83): by the
## doctor E opens the window at the bottom of the screen - «Врач», her line (§8н.14:
## the dialogue's lines first, E through them), then «E — купить здоровье +25 · 40
## лома»; E buys and the window says «куплено»; Esc ends the talk and closes the
## window without opening the pause.
## Rules §8к.5, §8к.8 (task 16): in the shelter none of the game's interface -
## «Убежище» on the room line; in a talk to the engineer or the doctor the drum
## and the psychosis, at the teacher not; the hero pushing into its door stays,
## E by it - room 1 and the interface as it was.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const META := "user://test_basement_talk_meta.cfg"
const SOURCE := &"test_basement_talk"


## Rules §8л.4: the one-run purchases of §8и.5 are `meta/perks` 0's.
func pinned() -> Dictionary:
	return {&"run/basement": 1.0, &"meta/perks": 0.0}


func cleanup() -> void:
	super.cleanup()
	for action: StringName in [&"interact", &"move_up"]:
		Input.action_release(action)
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	DirAccess.remove_absolute(META)
	MetaStore.path = ""


func test_the_panel_of_a_talk() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	MetaStore.add_scrap(150)
	Tuning.add_modifier(SOURCE, &"meta/hp_price", Tuning.Op.SET, 40.0)
	Tuning.add_modifier(SOURCE, &"meta/hp_bonus", Tuning.Op.SET, 25.0)
	Tuning.add_modifier(SOURCE, &"meta/purchases", Tuning.Op.SET, 2.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	var director: RunDirector = scene.get(&"director")
	var overlay: RunOverlay = scene.get(&"overlay")
	var player: Player = scene.get(&"player")
	check(director.in_basement(), "control: the run begins in the basement")
	var panel := overlay.talk_panel
	check(panel != null and tree.get_nodes_in_group(TalkPanel.GROUP).has(panel), "the panel in the overlay")
	check(not panel.is_shown(), "no talk, no panel")
	var doctor: BasementAlly = null
	for ally in director.get_allies():
		if ally.who == BasementAlly.DOCTOR:
			doctor = ally
	check(doctor != null, "control: the doctor")
	if doctor == null:
		return true
	player.call(&"teleport", doctor.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	check(director.basement_talk().hint_ally() == doctor, "control: her hint")
	await _tap(&"interact")
	check(director.talking_ally() == doctor, "E: the talk")
	check(panel.is_shown(), "§8и.3 the panel")
	check_eq(panel.name_text(), "Врач", "§8и.4 her name")
	check_eq(panel.line_text(), tr(&"TALK_DOCTOR_MEET_1"), "§8о.2 her first talk: her meeting's first line")
	check(not panel.line_text().is_empty(), "control: a line")
	check_eq(panel.offer_text(), "", "§8н.14 no purchase in the lines")
	await _to_choice(director.basement_talk())
	check_eq(panel.offer_text(), "E — купить здоровье +25 · 40 лома", "§8и.5 the line of her purchase after the lines")
	var box := panel.box_rect()
	var screen := tree.root.get_visible_rect()
	check(box.end.y <= screen.end.y and box.position.y > screen.size.y * 0.6, "at the bottom of the screen: %s in %s" % [box, screen.size])
	check(absf(box.get_center().x - screen.get_center().x) < 2.0, "in its middle")
	await _tap(&"interact")
	check_eq(MetaStore.scrap(), 110, "E bought it")
	check(panel.is_shown() and panel.offer_text() == "Здоровье +25 — куплено", "R-83 the talk goes on, the line says so: %s" % panel.offer_text())
	# A real Esc: the talk takes it before the pause.
	_key_event(&"pause", true)
	await physics_frames(2)
	_key_event(&"pause", false)
	await physics_frames(2)
	check(director.talking_ally() == null, "R-83 Esc ends the talk")
	check(not panel.is_shown(), "the panel gone")
	check(not tree.paused and not PauseOverlay.is_menu_open(tree), "and no pause opened by that Esc")
	return true


## §8к.8: what of the HUD shows in the shelter, in its talks and out of it.
func test_the_shelter_shows_none_of_the_game_hud() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	var director: RunDirector = scene.get(&"director")
	var overlay: RunOverlay = scene.get(&"overlay")
	var player: Player = scene.get(&"player")
	var hud := overlay.hud
	check(director.in_basement(), "control: the run begins in the basement")
	check(hud.is_shelter(), "§8к.8 the shelter's HUD")
	check_eq(hud.get_room_text(), "Убежище", "§8к.8 «Убежище» on the room line")
	_check_hud(hud, false, false, "in the shelter")
	for who: StringName in [BasementAlly.TEACHER, BasementAlly.ENGINEER, BasementAlly.DOCTOR]:
		var ally: BasementAlly = null
		for each in director.get_allies():
			if each.who == who:
				ally = each
		player.call(&"teleport", ally.talk_from() + Vector3(0.0, 0.0, 0.3))
		await physics_frames(3)
		await _tap(&"interact")
		check(director.talking_ally() == ally, "control: the talk to %s" % who)
		await _to_choice(director.basement_talk())
		_check_hud(hud, false, who != BasementAlly.TEACHER, "in the talk to %s" % who)
		_key_event(&"pause", true)
		await physics_frames(2)
		_key_event(&"pause", false)
		await physics_frames(2)
		check(director.talking_ally() == null, "control: the talk ended")
		_check_hud(hud, false, false, "after the talk to %s" % who)
	# §8к.5: pushing into the door takes the hero nowhere; E by it leads up.
	var door := director.basement_exit().door
	player.call(&"teleport", door.get_entry_point() + door.global_basis.z * 0.5)
	await physics_frames(2)
	Input.action_press(&"move_up")
	await physics_frames(60)
	Input.action_release(&"move_up")
	await physics_frames(2)
	check(director.in_basement(), "§8к.5 a walk into the door takes him nowhere")
	check(director.basement_exit().is_hint_visible(), "«E — выйти» by it")
	await _tap(&"interact")
	await physics_frames(5)
	check_eq(director.run.room, 1, "E: the tier's first room")
	check(not hud.is_shelter(), "§8к.8 out of the shelter")
	check(hud.get_room_text().begins_with("Ярус"), "the room line as it was: %s" % hud.get_room_text())
	_check_hud(hud, true, true, "in room 1")
	check(hud.is_controls_hint_visible(), "the controls hint in room 1")
	return true


## The health and the dash shown (`body`), the drum and the psychosis (`drum`).
func _check_hud(hud: GameHud, body: bool, drum: bool, where: String) -> void:
	check_eq(hud.get_health_bar().is_visible_in_tree(), body, "%s: the health shown %s" % [where, body])
	var dash := hud.find_child("Dash", true, false) as Control
	check(dash != null and dash.is_visible_in_tree() == body, "%s: the dash shown %s" % [where, body])
	check_eq(hud.drum_widget.get_parent().get_parent().is_visible_in_tree(), drum, "%s: the drum's corner shown %s" % [where, drum])
	check_eq(hud.psychosis_bar.get_parent().is_visible_in_tree(), drum, "%s: the psychosis shown %s" % [where, drum])
	if not body:
		check(not (hud.find_child("ControlsHint", true, false) as Control).is_visible_in_tree(), "%s: no controls hint" % where)


## E through the talk's lines to its choice (§8н.14).
func _to_choice(talk: BasementTalk) -> void:
	for i in 12:
		if talk.at_choice():
			break
		await _tap(&"interact")
	# The window shows what the talk holds on its next frame.
	await frames(1)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func _key_event(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
