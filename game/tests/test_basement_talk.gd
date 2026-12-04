## A talk in the basement in the game's own scene (rules §8и.3-5, R-83): by the
## doctor E opens the panel at the bottom of the screen - «Врач», her line, «E —
## купить здоровье +25 · 40 лома»; E buys and the panel says «куплено»; Esc
## ends the talk and closes the panel without opening the pause.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const META := "user://test_basement_talk_meta.cfg"
const SOURCE := &"test_basement_talk"


func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func cleanup() -> void:
	super.cleanup()
	Input.action_release(&"interact")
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
	check_eq(panel.line_text(), BasementLines.line_of(BasementAlly.DOCTOR), "her line (a stub)")
	check(not panel.line_text().is_empty(), "control: a line")
	check_eq(panel.offer_text(), "E — купить здоровье +25 · 40 лома", "§8и.5 the line of her purchase")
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
