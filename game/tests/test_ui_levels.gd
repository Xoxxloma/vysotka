## Run UI of a floor the player leaves instead of clearing: the implant choice
## in the middle of a floor, the exit line, the plan, the arrows to the exits.
extends TestCase

## A director whose offer has a note, as after the case of a carrier.
class NoteDirector:
	extends RunDirector

	var note: String = ""

	func offer_note() -> String:
		return note


## The exits as the HUD sees them: the state is whatever the test sets.
class ExitsStub:
	extends ExitDirector

	var wait: float = 0.0
	var open: float = 0.0
	var close: float = 0.0
	var is_blocked: bool = false
	var slabs: Array[Node3D] = []

	func wait_left() -> float:
		return wait

	func open_left() -> float:
		return open

	func close_left() -> float:
		return close

	func blocked() -> bool:
		return is_blocked

	func has_exits() -> bool:
		return lift_state != LiftState.NONE or not slabs.is_empty()

	func get_slabs() -> Array[Node3D]:
		return slabs


class SlabStub:
	extends Node3D

	var broken: bool = false

	func is_broken() -> bool:
		return broken


## An enemy for the wave director: sleeps and wakes as the contract says.
class SleeperStub:
	extends Node3D

	var dormant: bool = false

	func setup(_target: Node3D, _nav: RoomNav) -> void:
		pass

	func spawn_in(_duration: float) -> void:
		pass

	func spawn_dormant() -> void:
		dormant = true

	func wake(_delay: float) -> void:
		dormant = false

	func is_dormant() -> bool:
		return dormant


const SNITCH_SCENE := preload("res://enemies/snitch.tscn")

var _picked: Array[int] = []
var _target: Node3D


func _record_pick(index: int) -> void:
	_picked.append(index)


func _overlay() -> RunOverlay:
	var overlay := RunOverlay.new()
	add_node(overlay)
	_picked = []
	overlay.implant_chosen.connect(_record_pick)
	return overlay


func _note_director(note: String) -> NoteDirector:
	var director := NoteDirector.new()
	director.note = note
	add_node(director)
	return director


func _pause_menu() -> PauseOverlay:
	var menu := PauseOverlay.new()
	add_node(menu)
	return menu


func _offer(count: int = 3) -> Array[ImplantDef]:
	var implants: Array[ImplantDef] = []
	for implant in ImplantDb.all():
		if implants.size() < count:
			implants.append(implant)
	return implants


## A key press through the engine, so it reaches only the nodes that still process.
func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(2)


func test_choice_is_picked_with_keys_while_the_tree_is_paused() -> bool:
	var overlay := _overlay()
	var director := _note_director("Семёнов, кв. 5002, грузчик. Не обслуживался 412 дней")
	overlay.bind(director)
	tree.paused = true
	director.offer_ready.emit(_offer())
	check(overlay.choice.is_open(), "the offer opens the choice on a paused tree")
	check(overlay.can_process(), "the overlay keeps running on pause")
	check(overlay.choice.can_process(), "and so does the choice")
	check(not overlay.hud.can_process(), "the HUD stands still with the game")
	check_eq(overlay.choice.get_title_text(), ImplantChoice.TITLE_CASE, "the title says the part was taken")
	check_eq(overlay.choice.get_note_text(), director.note, "the note says whom it was taken from")
	check((overlay.choice.get_node(^"Dim").get_parent() as Control).find_child("Note", true, false) != null, "the note is on the choice screen")
	await _press(&"choose_2")
	check_eq(str(_picked), str([1]), "key 2 picks the second card on pause")
	tree.paused = false
	return true


func test_choice_is_picked_with_a_click_while_the_tree_is_paused() -> bool:
	var overlay := _overlay()
	tree.paused = true
	overlay.choice.show_offer(_offer(), true, "")
	overlay.choice.get_card(0).pressed.emit()
	check_eq(_picked.size(), 0, "the click guard is on at first")
	await frames(ceili(ImplantChoice.CLICK_GUARD_SEC * 60.0) + 4)
	check(overlay.choice.is_accepting_clicks(), "the click guard runs out on a paused tree")
	overlay.choice.get_card(0).pressed.emit()
	check_eq(str(_picked), str([0]), "a click picks the card on pause")
	check_eq(overlay.choice.get_note_text(), "", "no note, no line")
	check(not (overlay.choice.find_child("Note", true, false) as Control).visible, "and it takes no room")
	tree.paused = false
	return true


func test_choice_between_floors_looks_as_before() -> bool:
	var overlay := _overlay()
	var director := _note_director("чужая строка")
	overlay.bind(director)
	check(not tree.paused, "the tree runs: the choice between floors")
	director.offer_ready.emit(_offer())
	check_eq(overlay.choice.get_title_text(), ImplantChoice.TITLE_CLEARED, "the floor is cleared")
	check_eq(overlay.choice.get_note_text(), "", "no carrier line between floors")
	await _press(&"choose_1")
	check_eq(str(_picked), str([0]), "keys pick as before")
	return true


func test_esc_during_the_choice_does_not_unfreeze_the_game() -> bool:
	var overlay := _overlay()
	var menu := _pause_menu()
	var director := _note_director("")
	overlay.bind(director)
	tree.paused = true
	director.offer_ready.emit(_offer())

	await _press(&"pause")
	check(menu.is_paused(), "Esc opens the pause menu over the choice")
	check(tree.paused, "the tree is paused")
	await _press(&"choose_1")
	check_eq(_picked.size(), 0, "nothing is chosen under the pause menu")
	check(overlay.choice.is_open(), "the choice is still there")

	await _press(&"pause")
	check(not menu.is_paused(), "Esc again closes the menu")
	check(tree.paused, "the game stays frozen: the choice is not made yet")
	await _press(&"choose_3")
	check_eq(str(_picked), str([2]), "the choice works again")

	# The director lets the game run after the pick; Esc is an ordinary pause again.
	tree.paused = false
	director.implant_taken.emit(_offer()[2])
	await _press(&"pause")
	check(menu.is_paused() and tree.paused, "Esc pauses as before")
	await _press(&"pause")
	check(not menu.is_paused(), "Esc resumes")
	check(not tree.paused, "and the tree runs")
	return true


func test_restart_from_the_menu_during_the_choice_lets_the_tree_run() -> bool:
	var overlay := _overlay()
	var menu := _pause_menu()
	var asked := [0]
	menu.restart_requested.connect(func() -> void: asked[0] += 1)
	tree.paused = true
	overlay.choice.show_offer(_offer(), true, "")
	await _press(&"pause")
	check(menu.is_paused(), "the menu is open over the choice")
	await _press(&"restart")
	check_eq(asked[0], 1, "R asks for a restart")
	check(not menu.is_paused(), "the menu is closed")
	check(not tree.paused, "the tree runs: the frozen choice belonged to the old run")

	tree.paused = true
	await _press(&"pause")
	await _press(&"new_run")
	check(not tree.paused, "N lets the tree run as well")
	tree.paused = false
	return true


func test_set_paused_twice_keeps_what_it_found() -> bool:
	var menu := _pause_menu()
	tree.paused = true
	menu.set_paused(true)
	menu.set_paused(true)
	menu.set_paused(false)
	check(tree.paused, "opening twice does not forget that the tree was frozen")
	menu.set_paused(false)
	check(tree.paused, "closing a closed menu changes nothing")
	tree.paused = false
	menu.set_paused(true)
	menu.set_paused(false)
	check(not tree.paused, "a menu opened on a running tree lets it run again")
	check(not PauseOverlay.is_menu_open(tree), "no menu is open")
	menu.set_paused(true)
	check(PauseOverlay.is_menu_open(tree), "an open menu is found by its group")
	menu.set_paused(false)
	return true


func test_hud_countdown_stands_still_on_pause() -> bool:
	var overlay := _overlay()
	var speaker := Node3D.new()
	add_node(speaker)
	Events.hunt_call_started.emit(speaker, 4.0)
	await frames(6)
	var meter := overlay.hud.get_hunt_meter()
	var before := meter.time_left()
	check(before < 4.0 and before > 3.0, "the call counts down")
	tree.paused = true
	await frames(30)
	check_near(meter.time_left(), before, "the countdown stands still while the tree is paused")
	tree.paused = false
	await frames(6)
	check(meter.time_left() < before, "and goes on afterwards")
	Events.hunt_stopped.emit()
	return true


# --- a level: exits, carriers, the house, the plan ----------------------------------

func _level_plan(number: int = 50, title: String = "Жилая секция") -> FloorPlan:
	var plan := FloorPlan.new()
	plan.number = number
	plan.level_id = &"test_level"
	plan.title = title
	return plan


func _old_plan(number: int = 50) -> FloorPlan:
	var plan := FloorPlan.new()
	plan.number = number
	return plan


func _exits(overlay: RunOverlay) -> ExitsStub:
	var exits := ExitsStub.new()
	add_node(exits)
	overlay.bind_exits(exits)
	return exits


func _director() -> RunDirector:
	var director := RunDirector.new()
	add_node(director)
	return director


## A level overlay: bound to a director and to stub exits, with a level floor started.
func _level(overlay: RunOverlay) -> Array:
	var director := _director()
	overlay.bind(director)
	var exits := _exits(overlay)
	exits.lift_state = ExitDirector.LiftState.IDLE
	director.floor_started.emit(_level_plan())
	return [director, exits]


func _thing(at: Vector3, group: StringName = &"") -> Node3D:
	var node := Node3D.new()
	if group != &"":
		node.add_to_group(group)
	add_node(node)
	node.global_position = at
	return node


func _body(at: Vector3, group: StringName) -> Node3D:
	var node := _thing(at, group)
	var health := Health.new()
	health.name = "Health"
	node.add_child(health)
	return node


## A camera straight above the origin: +X is right on the screen, +Z is down;
## about 12 m to each side and 7 m up and down are in the frame.
func _top_camera() -> Camera3D:
	var camera := Camera3D.new()
	add_node(camera)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.global_position = Vector3(0.0, 20.0, 0.0)
	camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	camera.fov = 40.0
	camera.make_current()
	return camera


func _sleeper_scene() -> PackedScene:
	var root := SleeperStub.new()
	root.name = "Sleeper"
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	root.add_child(health)
	health.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene


## A wide plain room, a target with Health and a wave director the overlay is bound to.
func _waves(overlay: RunOverlay, target_at: Vector3) -> WaveDirector:
	var arena := Arena.new()
	var layout := RoomLayout.new()
	layout.size = Vector2(160.0, 40.0)
	arena.layout = layout
	add_node(arena)
	_target = _body(target_at, &"")
	var waves := WaveDirector.new()
	add_node(waves)
	waves.keep_open = true
	overlay.bind_waves(waves, _target)
	waves.set_meta(&"arena", arena)
	return waves


func _start_halls(waves: WaveDirector, posts: Array[Vector3]) -> void:
	var def := WaveDef.new().add(_sleeper_scene(), posts.size())
	def.posts = PackedVector3Array(posts)
	def.zone = Rect2(posts[0].x - 1.0, posts[0].z - 1.0, 2.0, 2.0)
	def.keep_post_order = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var defs: Array[WaveDef] = [def]
	waves.start(defs, waves.get_meta(&"arena") as Arena, _target, rng)


func test_exit_line_follows_the_lift() -> bool:
	var overlay := _overlay()
	var meter := overlay.hud.get_exit_meter()
	check_eq(meter.get_text(), "", "no exit line before a floor")
	var bound: Array = _level(overlay)
	var exits: ExitsStub = bound[1]
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_TO_LIFT, "a floor with a lift sends the player to it")
	check_eq(meter.get_color(), UiStyle.COLOR_EXIT, "in the colour of exits")
	check_eq(UiStyle.COLOR_EXIT, Lift.EXIT_COLOR, "which is the colour of the lift itself")
	check_eq(meter.get_cargo_text(), "", "nobody rides yet")
	check(not (meter.get_node(^"Cargo") as Control).visible, "and the riders line takes no room")
	var block := (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	check(block.encloses(meter.get_global_rect()), "the line is part of the top block")

	exits.lift_state = ExitDirector.LiftState.WAITING
	exits.wait = 8.0
	await frames(2)
	check_eq(meter.get_text(), "ЛИФТ: 8", "the wait is counted in whole seconds")
	exits.wait = 7.2
	await frames(2)
	check_eq(meter.get_text(), "ЛИФТ: 8", "7.2 s left is still the eighth second")
	exits.wait = 0.3
	await frames(2)
	check_eq(meter.get_text(), "ЛИФТ: 1", "the countdown never reads zero")

	exits.lift_state = ExitDirector.LiftState.OPEN
	exits.open = 5.5
	await frames(2)
	check_eq(meter.get_text(), "ЛИФТ ОТКРЫТ: 6", "open doors count down to the lift leaving")
	exits.is_blocked = true
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_BLOCKED, "an enemy on the threshold is named")
	check_eq(meter.get_color(), UiStyle.COLOR_ALARM, "in the colour of alarms")
	exits.is_blocked = false
	exits.lift_state = ExitDirector.LiftState.CLOSING
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_CLOSING, "closing doors are named")
	check_eq(meter.get_color(), UiStyle.COLOR_EXIT, "green again")

	exits.lift_state = ExitDirector.LiftState.IDLE
	Events.exit_lift_left.emit(null)
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_LIFT_LEFT, "a lift that left has to be called again")
	Events.exit_lift_called.emit(null, 8.0)
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_TO_LIFT, "a new call forgets the lift that left")
	Events.exit_lift_left.emit(null)
	Events.exit_lift_opened.emit(null, 2)
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_TO_LIFT, "and so does a lift the house sent")
	return true


func test_exit_line_names_who_rides_in_the_lift() -> bool:
	var overlay := _overlay()
	var meter := overlay.hud.get_exit_meter()
	var bound: Array = _level(overlay)
	var director: RunDirector = bound[0]
	Events.exit_cargo_changed.emit(3)
	check_eq(meter.get_cargo_text(), "В ЛИФТЕ ЕДУТ: 3", "the riders are counted when the house announces them")
	Events.exit_cargo_changed.emit(0)
	check_eq(meter.get_cargo_text(), "", "nobody rides: no line")
	Events.exit_cargo_changed.emit(2)
	director.floor_started.emit(_level_plan(49))
	check_eq(meter.get_cargo_text(), "", "a new floor starts with an empty lift")
	Events.exit_lift_left.emit(null)
	director.floor_started.emit(_level_plan(48))
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_TO_LIFT, "and with a lift that has not left")
	return true


func test_exit_line_for_a_hole_and_for_no_exits() -> bool:
	var overlay := _overlay()
	var meter := overlay.hud.get_exit_meter()
	var bound: Array = _level(overlay)
	var director: RunDirector = bound[0]
	var exits: ExitsStub = bound[1]
	exits.lift_state = ExitDirector.LiftState.NONE
	await frames(2)
	check_eq(meter.get_text(), "", "a floor without exits has no exit line")
	check(not meter.visible, "the line takes no room")
	var slab := SlabStub.new()
	add_node(slab)
	exits.slabs = [slab]
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_TO_HOLE, "a floor with only a weak slab sends the player to it")
	slab.broken = true
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_HOLE_OPEN, "a broken slab is an open way")
	exits.lift_state = ExitDirector.LiftState.IDLE
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_TO_LIFT, "with a lift on the floor the line is about the lift")

	director.run_ended.emit({"victory": false, "floor": 50})
	await frames(2)
	check_eq(meter.get_text(), "", "the line goes with the end of the run")
	return true


func test_exit_line_needs_the_exits() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	director.floor_started.emit(_level_plan())
	await frames(2)
	check_eq(overlay.hud.get_exit_meter().get_text(), "", "without bind_exits() there is no exit line")
	return true


func test_level_shows_no_halls_line() -> bool:
	var overlay := _overlay()
	var bound: Array = _level(overlay)
	var director: RunDirector = bound[0]
	var waves := _waves(overlay, Vector3.ZERO)
	_start_halls(waves, [Vector3(30.0, 0.0, 0.0), Vector3(32.0, 0.0, 0.0)])
	await frames(2)
	check_eq(waves.garrison_count(), 1, "the floor has a garrison")
	check_eq(overlay.hud.get_wave_text(), "", "a level does not count halls: nobody has to be killed")
	waves.stop()
	director.floor_started.emit(_old_plan(49))
	_start_halls(waves, [Vector3(30.0, 0.0, 0.0), Vector3(32.0, 0.0, 0.0)])
	check_eq(overlay.hud.get_wave_text(), "залы 0 из 1", "a floor that is cleared still counts them")
	waves.stop()
	return true


func test_carriers_line_counts_the_dead() -> bool:
	var overlay := _overlay()
	var bound: Array = _level(overlay)
	var director: RunDirector = bound[0]
	var waves := _waves(overlay, Vector3.ZERO)
	check_eq(overlay.hud.get_carriers_text(), "", "no carriers line before the floor is placed")
	_start_halls(waves, [Vector3(30.0, 0.0, 0.0)])
	# The director marks the carriers right after the wave director has started.
	var first := _body(Vector3(30.0, 0.0, 2.0), EvacPlan.CARRIER_GROUP)
	var second := _body(Vector3(34.0, 0.0, 2.0), EvacPlan.CARRIER_GROUP)
	check_eq(EvacPlan.CARRIER_GROUP, Enemy.CARRIER_GROUP, "the group is the one carriers join")
	await frames(2)
	check_eq(overlay.hud.get_carriers_text(), "НОСИТЕЛИ: 0 из 2", "both carriers are counted")
	var line := overlay.hud.get_node(^"FloorLine/ExitRow/Carriers") as Label
	check_eq(line.get_theme_color(&"font_color"), UiStyle.COLOR_IMPLANT, "in the colour of implants")
	check_eq(UiStyle.COLOR_IMPLANT, Enemy.CARRIER_COLOR, "which is the colour of the carrier itself")

	first.remove_from_group(EvacPlan.CARRIER_GROUP)
	Events.carrier_died.emit(first, first.global_position)
	check_eq(overlay.hud.get_carriers_text(), "НОСИТЕЛИ: 1 из 2", "a dead carrier is counted as done")
	(second.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	Events.carrier_died.emit(second, second.global_position)
	check_eq(overlay.hud.get_carriers_text(), "НОСИТЕЛИ: 2 из 2", "a carrier still in the group but dead is not counted twice")

	waves.stop()
	director.floor_started.emit(_level_plan(49))
	check_eq(overlay.hud.get_carriers_text(), "", "a new floor starts without the line")
	_start_halls(waves, [Vector3(30.0, 0.0, 0.0)])
	await frames(2)
	check_eq(overlay.hud.get_carriers_text(), "", "a floor without carriers shows no line")
	check(not (overlay.hud.get_node(^"FloorLine/ExitRow/Carriers") as Control).visible, "and it takes no room")
	waves.stop()
	return true


func test_house_speaks_with_one_line() -> bool:
	var overlay := _overlay()
	var bound: Array = _level(overlay)
	var director: RunDirector = bound[0]
	var line := overlay.hud.get_house_line()
	check(not line.is_shown(), "the house is silent at first")
	check_eq(line.get_text(), "", "no text")
	Events.house_said.emit("Лифт вызван на 50-й. Жильцы, он у лифта.")
	check(line.is_shown(), "what the house says is shown")
	check_eq(line.get_text(), "Лифт вызван на 50-й. Жильцы, он у лифта.", "word for word")
	await frames(2)
	var view := Rect2(Vector2.ZERO, overlay.hud.size)
	var rect := line.get_global_rect()
	check(view.encloses(rect), "the line is on the screen")
	check(absf(rect.get_center().x - view.size.x * 0.5) < 2.0, "in the middle")
	check(rect.position.y > view.size.y * 0.75, "at the bottom")
	check(not rect.intersects((overlay.hud.get_node(^"Resources") as Control).get_global_rect()), "clear of the pips")
	overlay.hud.set_controls_hint_visible(true)
	await frames(1)
	check(not rect.intersects((overlay.hud.get_node(^"ControlsHint") as Control).get_global_rect()), "clear of the controls hint")
	check_eq(line.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it never takes the mouse")

	await frames(int((HouseLine.FADE_IN_SEC + HouseLine.SHOW_SEC) * 60.0) - 6)
	check(line.is_shown() and line.modulate.a > 0.99, "it stays its time, fully shown")
	Events.house_said.emit("Вторая строка.")
	check_eq(line.get_text(), "Вторая строка.", "a new line replaces the old one at once")
	await frames(int((HouseLine.FADE_IN_SEC + HouseLine.SHOW_SEC) * 60.0) - 6)
	check(line.is_shown(), "the new line has its own full time")
	await frames(int(HouseLine.FADE_OUT_SEC * 60.0) + 12)
	check(not line.is_shown() and not line.visible, "then it is gone")

	Events.house_said.emit("  ")
	check(not line.is_shown(), "blank text shows nothing")
	Events.house_said.emit("Этаж 49.")
	Events.house_said.emit("Ждёт своей очереди.")
	director.floor_started.emit(_level_plan(49))
	check(not line.is_shown(), "a new floor starts in silence")
	check_eq(line.get_pending_text(), "", "and nothing waits from the floor before")
	Events.house_said.emit("Этаж 49.")
	director.run_ended.emit({"victory": false, "floor": 49})
	check(not line.is_shown(), "the end of the run silences the house")
	return true


func test_house_line_never_blinks_and_wraps_long_text() -> bool:
	var overlay := _overlay()
	var line := overlay.hud.get_house_line()
	Events.house_said.emit("Коротко.")
	var last := -1.0
	var rising := true
	for i in int((HouseLine.FADE_IN_SEC + HouseLine.SHOW_SEC + HouseLine.FADE_OUT_SEC) * 60.0) - 2:
		await frames(1)
		var alpha := line.modulate.a
		if rising and alpha < last - 0.001:
			rising = false
		check(rising or alpha <= last + 0.001, "the line comes up once and goes down once (frame %d)" % i)
		last = alpha
	var long_text := "Жильцам секции. " .repeat(12)
	Events.house_said.emit(long_text)
	await frames(2)
	check(line.size.x <= HouseLine.MAX_WIDTH + 60.0, "a long line is wrapped, not run across the screen")
	check(Rect2(Vector2.ZERO, overlay.hud.size).encloses(line.get_global_rect()), "and stays on the screen")
	Events.house_said.emit("Коротко.")
	await frames(int(HouseLine.MIN_SHOW_SEC * 60.0) + 4)
	check_eq(line.get_text(), "Коротко.", "the short line took its turn")
	check(line.size.x < 300.0, "a short line after a long one is short again")
	return true


func test_floor_opens_with_its_name() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var splash := overlay.hud.get_splash()
	check(not splash.is_running(), "nothing before a floor")
	director.floor_started.emit(_level_plan(49, "Общий блок"))
	check(splash.is_running(), "a level opens")
	check_near(splash.blackness(), 1.0, "from a black screen: the rebuilt floor is not seen popping in")
	check_eq(splash.get_title_text(), "ОБЩИЙ БЛОК", "with its name")
	check_eq(splash.get_number_text(), "ЭТАЖ 49", "and its number")
	await frames(2)
	var title := (splash.get_node(^"Title") as Control).get_global_rect()
	check(title.end.y < overlay.hud.size.y * 0.45, "the name stands above the middle, off the player")
	await frames(int((FloorSplash.BLACK_HOLD_SEC + FloorSplash.BLACK_FADE_SEC * 0.5) * 60.0) - 2)
	check(splash.blackness() > 0.2 and splash.blackness() < 0.8, "the black fades, it is not cut (%.2f half way)" % splash.blackness())
	await frames(int(FloorSplash.BLACK_FADE_SEC * 0.5 * 60.0) + 6)
	check_near(splash.blackness(), 0.0, "the screen is clear in about half a second")
	check_eq(splash.get_title_text(), "ОБЩИЙ БЛОК", "the name is still there")
	await frames(int((FloorSplash.TITLE_SEC + FloorSplash.TITLE_FADE_SEC) * 60.0))
	check(not splash.is_running(), "then the opening is over")
	check_eq(splash.get_title_text(), "", "and the name is gone")

	director.floor_started.emit(_level_plan(48, ""))
	check_near(splash.blackness(), 1.0, "a level without a name still fades in")
	check_eq(splash.get_title_text(), "", "with no name")
	director.floor_started.emit(_old_plan(47))
	check(not splash.is_running(), "a floor that is cleared opens as before: no fade, no name")
	check_near(splash.blackness(), 0.0, "nothing black")

	director.floor_started.emit(_level_plan(50))
	director.run_ended.emit({"victory": false, "floor": 50})
	check(not splash.is_running(), "the end screen is not covered by an opening")
	return true


func test_arrow_to_the_called_lift() -> bool:
	var overlay := _overlay()
	_top_camera()
	var bound: Array = _level(overlay)
	var director: RunDirector = bound[0]
	var pointer := overlay.hud.get_lift_pointer()
	var lift := _thing(Vector3(60.0, 0.0, 0.0))
	await frames(2)
	check(not pointer.is_arrow_visible(), "no arrow to a lift nobody called")
	Events.exit_lift_called.emit(lift, 8.0)
	await frames(2)
	check(pointer.is_arrow_visible(), "a called lift outside the frame has an arrow")
	check(pointer.get_arrow_direction().x > 0.99, "pointing at it")
	check_eq(pointer.get_label_text(), "ЛИФТ", "named")
	check_eq(pointer.get_color(), UiStyle.COLOR_EXIT, "in the colour of exits")
	lift.global_position = Vector3(5.0, 0.0, 2.0)
	await frames(2)
	check(not pointer.is_arrow_visible(), "no arrow while the lift is in the frame")
	lift.global_position = Vector3(-60.0, 0.0, 0.0)
	Events.exit_lift_opened.emit(lift, 0)
	await frames(2)
	check(pointer.is_arrow_visible() and pointer.get_arrow_direction().x < -0.99, "the arrow stays while the doors are open")
	Events.exit_lift_left.emit(lift)
	await frames(2)
	check(not pointer.is_arrow_visible(), "the lift left: the arrow goes")
	check(not pointer.is_tracking(), "and the lift is forgotten")

	Events.exit_lift_opened.emit(lift, 3)
	await frames(2)
	check(pointer.is_arrow_visible(), "a lift the house sent has an arrow at once")
	Events.exit_taken.emit(&"lift")
	check(not pointer.is_tracking(), "taking an exit removes the arrow")
	Events.exit_lift_called.emit(lift, 8.0)
	director.floor_started.emit(_level_plan(49))
	check(not pointer.is_tracking(), "a new floor starts without it")
	Events.exit_lift_called.emit(lift, 8.0)
	director.run_ended.emit({"victory": false, "floor": 49})
	check(not pointer.is_tracking(), "and so does the end of the run")
	return true


func test_arrow_to_the_implant_case() -> bool:
	var overlay := _overlay()
	_top_camera()
	_level(overlay)
	var pointer := overlay.hud.get_case_pointer()
	var first := _thing(Vector3(0.0, 0.0, 50.0), ImplantCase.GROUP)
	Events.implant_case_dropped.emit(first)
	await frames(2)
	check(pointer.is_arrow_visible(), "a case outside the frame has an arrow")
	check(pointer.get_arrow_direction().y > 0.99, "pointing at it")
	check_eq(pointer.get_label_text(), "ИМПЛАНТ", "named")
	check_eq(pointer.get_color(), UiStyle.COLOR_IMPLANT, "in the colour of implants")
	var second := _thing(Vector3(50.0, 0.0, 0.0), ImplantCase.GROUP)
	Events.implant_case_dropped.emit(second)
	await frames(2)
	check(pointer.get_arrow_direction().x > 0.99, "the arrow goes to the case that dropped last")
	Events.implant_case_taken.emit(second)
	second.queue_free()
	await frames(2)
	check(pointer.is_arrow_visible() and pointer.get_arrow_direction().y > 0.99, "taken: back to the case that still lies there")
	first.global_position = Vector3(3.0, 0.0, 2.0)
	await frames(2)
	check(not pointer.is_arrow_visible(), "no arrow while the case is in the frame")
	Events.implant_case_taken.emit(first)
	first.queue_free()
	check(not pointer.is_tracking(), "the last case is taken: nothing to point at")
	Events.implant_case_dropped.emit(_thing(Vector3(50.0, 0.0, 0.0), ImplantCase.GROUP))
	check(pointer.is_tracking(), "another case drops: tracked")
	Events.exit_taken.emit(&"hole")
	check(not pointer.is_tracking(), "leaving the floor leaves the case behind")
	return true


func test_enemy_arrow_ignores_sleepers_on_a_level() -> bool:
	var overlay := _overlay()
	_top_camera()
	var bound: Array = _level(overlay)
	var director: RunDirector = bound[0]
	var waves := _waves(overlay, Vector3.ZERO)
	var pointer := overlay.hud.get_enemy_pointer()
	_start_halls(waves, [Vector3(40.0, 0.0, 0.0), Vector3(-45.0, 0.0, 0.0), Vector3(4.0, 0.0, 2.0)])
	var enemies := waves.get_garrison_enemies(0)
	check_eq(enemies.size(), 3, "three sleepers stand")
	var wait := int(EnemyPointer.SHOW_DELAY * 60.0) + 6
	await frames(wait)
	check(pointer.is_active(), "the arrow works on a level")
	check(not pointer.is_arrow_visible(), "sleepers are not searched for: no arrow")

	(enemies[1] as SleeperStub).dormant = false
	await frames(wait)
	check(pointer.is_arrow_visible(), "an awake enemy outside the frame has an arrow")
	check(pointer.get_pointed() == enemies[1], "it points at the one that is awake, not at the nearer sleeper")
	check((enemies[2] as SleeperStub).dormant, "a sleeper in the frame does not hide the arrow: the case under test")

	(enemies[2] as SleeperStub).dormant = false
	await frames(2)
	check(not pointer.is_arrow_visible(), "an awake enemy in the frame hides it")

	# A floor that is cleared: everybody has to be found, asleep or not.
	waves.stop()
	director.floor_started.emit(_old_plan(49))
	_start_halls(waves, [Vector3(40.0, 0.0, 0.0)])
	await frames(wait)
	check(pointer.is_arrow_visible(), "on a floor that is cleared the arrow points at a sleeper as before")
	waves.stop()
	return true


## A floor of 40 x 20 m: a wall across, two named places, a lift in the east wall
## looking west, a weak slab and a loudspeaker.
func _plan_arena() -> Arena:
	var layout := RoomLayout.new()
	layout.size = Vector2(40.0, 20.0)
	layout.obstacles = [Rect2(-2.0, -10.0, 4.0, 12.0), Rect2(6.0, 4.0, 2.0, 2.0)]
	layout.obstacle_kinds = PackedByteArray([RoomLayout.KIND_WALL, RoomLayout.KIND_PROP])
	var west := RoomHall.new()
	west.rect = Rect2(-20.0, -10.0, 18.0, 20.0)
	west.title = "Вахта"
	var east := RoomHall.new()
	east.rect = Rect2(2.0, -10.0, 18.0, 20.0)
	east.title = "Лифтовый холл"
	layout.halls = [west, east]
	var lift := ExitSpot.new()
	lift.kind = ExitSpot.LIFT
	lift.position = Vector2(18.0, 0.0)
	lift.facing = Vector2(-1.0, 0.0)
	var hole := ExitSpot.new()
	hole.kind = ExitSpot.HOLE
	hole.position = Vector2(-10.0, 6.0)
	layout.exits = [lift, hole]
	layout.speakers = PackedVector2Array([Vector2(-10.0, -10.0)])
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _mark_of(plan: EvacPlan, kind: StringName) -> Dictionary:
	for mark in plan.get_marks():
		if mark["kind"] == kind:
			return mark
	return {}


func _count_marks(plan: EvacPlan, kind: StringName) -> int:
	var count := 0
	for mark in plan.get_marks():
		if mark["kind"] == kind:
			count += 1
	return count


func test_plan_shows_the_floor_in_the_corner() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var plan := overlay.hud.get_plan()
	var arena := _plan_arena()
	var player := _thing(Vector3(-15.0, 0.0, 5.0))
	check(not plan.is_shown(), "no plan before a floor")
	director.floor_started.emit(_level_plan())
	check(not plan.is_shown(), "without bind_arena() there is no plan")
	overlay.bind_arena(arena, player)
	director.floor_started.emit(_level_plan())
	await frames(2)
	check(plan.is_shown(), "a level has its plan")
	check(not plan.is_big(), "the small one")
	var view := Rect2(Vector2.ZERO, overlay.hud.size)
	var rect := plan.get_plan_rect()
	check(view.encloses(rect), "the plan is on the screen")
	check(rect.end.x < view.size.x * 0.3 and rect.end.y < view.size.y * 0.4, "in the top left corner")
	check(rect.size.x <= EvacPlan.MINI_BOX.x + 2.0 * EvacPlan.PAD + 0.5, "it fits its box across")
	check(rect.size.y <= EvacPlan.MINI_BOX.y + 2.0 * EvacPlan.PAD + 0.5, "and down")
	for name: NodePath in [^"FloorLine", ^"Resources"]:
		check(not rect.intersects((overlay.hud.get_node(name) as Control).get_global_rect()), "clear of %s" % name)
	check_eq(plan.get_place_names().size(), 0, "the small plan has no room for names")

	# North is up and the scale is one for both axes.
	var a := plan.to_plan(Vector3(-10.0, 0.0, -5.0))
	var b := plan.to_plan(Vector3(10.0, 0.0, -5.0))
	var c := plan.to_plan(Vector3(-10.0, 0.0, 5.0))
	check(b.x > a.x and absf(b.y - a.y) < 0.01, "east is to the right")
	check(c.y > a.y and absf(c.x - a.x) < 0.01, "south is down")
	check_near((b.x - a.x) / 20.0, (c.y - a.y) / 10.0, "one scale for both axes")
	check(rect.has_point(plan.to_plan(Vector3(-20.0, 0.0, -10.0))) and rect.has_point(plan.to_plan(Vector3(20.0, 0.0, 10.0))), "the whole floor is inside the plan")

	var lift := _mark_of(plan, EvacPlan.MARK_LIFT)
	check(not lift.is_empty() and (lift["at"] as Vector2).distance_to(plan.to_plan(Vector3(18.0, 0.0, 0.0))) < 0.01, "the lift is marked at its doors")
	check_eq(lift.get("color"), UiStyle.COLOR_EXIT, "green")
	var hole := _mark_of(plan, EvacPlan.MARK_HOLE)
	check(not hole.is_empty() and (hole["at"] as Vector2).distance_to(plan.to_plan(Vector3(-10.0, 0.0, 6.0))) < 0.01, "the weak slab is marked")
	check_eq(hole.get("color"), UiStyle.COLOR_EXIT, "green as well: it is a way out")
	var speaker := _mark_of(plan, EvacPlan.MARK_SPEAKER)
	check(not speaker.is_empty() and (speaker["at"] as Vector2).distance_to(plan.to_plan(Vector3(-10.0, 0.0, -10.0))) < 0.01, "the loudspeaker is marked")
	check_eq(speaker.get("color"), UiStyle.COLOR_ALARM, "yellow")
	var marks := plan.get_marks()
	check_eq(marks[marks.size() - 1]["kind"], EvacPlan.MARK_PLAYER, "the player is drawn last, over everything")
	check((marks[marks.size() - 1]["at"] as Vector2).distance_to(plan.to_plan(player.global_position)) < 0.01, "where he stands")
	player.global_position = Vector3(12.0, 0.0, -3.0)
	check((_mark_of(plan, EvacPlan.MARK_PLAYER)["at"] as Vector2).distance_to(plan.to_plan(Vector3(12.0, 0.0, -3.0))) < 0.01, "and moves with him")

	director.run_ended.emit({"victory": false, "floor": 50})
	check(not plan.is_shown(), "the plan goes with the end of the run")
	return true


func test_plan_marks_the_living_things() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var plan := overlay.hud.get_plan()
	overlay.bind_arena(_plan_arena(), _thing(Vector3.ZERO))
	director.floor_started.emit(_level_plan())
	check_eq(_count_marks(plan, EvacPlan.MARK_CARRIER), 0, "no carriers yet")
	var carrier := _body(Vector3(-12.0, 0.0, -4.0), EvacPlan.CARRIER_GROUP)
	var mark := _mark_of(plan, EvacPlan.MARK_CARRIER)
	check(not mark.is_empty() and (mark["at"] as Vector2).distance_to(plan.to_plan(carrier.global_position)) < 0.01, "a living carrier is marked where it stands")
	check_eq(mark.get("color"), UiStyle.COLOR_IMPLANT, "blue")
	(carrier.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	check_eq(_count_marks(plan, EvacPlan.MARK_CARRIER), 0, "a dead carrier is not")

	var case := _thing(Vector3(-12.0, 0.0, -4.0), ImplantCase.GROUP)
	mark = _mark_of(plan, EvacPlan.MARK_CASE)
	check(not mark.is_empty() and (mark["at"] as Vector2).distance_to(plan.to_plan(case.global_position)) < 0.01, "the case it left is marked")
	check_eq(mark.get("color"), UiStyle.COLOR_IMPLANT, "blue")
	case.queue_free()
	check_eq(_count_marks(plan, EvacPlan.MARK_CASE), 0, "a case that is being removed is not")

	var snitch := SNITCH_SCENE.instantiate() as Node3D
	snitch.process_mode = Node.PROCESS_MODE_DISABLED
	snitch.position = Vector3(8.0, 0.0, 3.0)
	add_node(snitch)
	mark = _mark_of(plan, EvacPlan.MARK_SNITCH)
	check(not mark.is_empty() and (mark["at"] as Vector2).distance_to(plan.to_plan(snitch.global_position)) < 0.01, "the snitch is marked")
	check_eq(mark.get("color"), UiStyle.COLOR_ALARM, "yellow")
	var raider := (load("res://enemies/raider.tscn") as PackedScene).instantiate() as Node3D
	raider.process_mode = Node.PROCESS_MODE_DISABLED
	add_node(raider)
	check_eq(_count_marks(plan, EvacPlan.MARK_SNITCH), 1, "other enemies are not on the plan")
	for kind: StringName in [EvacPlan.MARK_LIFT, EvacPlan.MARK_HOLE]:
		check_eq(EvacPlan.mark_color(kind), UiStyle.COLOR_EXIT, "%s is green" % kind)
	for kind: StringName in [EvacPlan.MARK_CARRIER, EvacPlan.MARK_CASE]:
		check_eq(EvacPlan.mark_color(kind), UiStyle.COLOR_IMPLANT, "%s is blue" % kind)
	for kind: StringName in [EvacPlan.MARK_SPEAKER, EvacPlan.MARK_SNITCH]:
		check_eq(EvacPlan.mark_color(kind), UiStyle.COLOR_ALARM, "%s is yellow" % kind)
	return true


func test_plan_is_large_while_the_key_is_held() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var plan := overlay.hud.get_plan()
	overlay.bind_arena(_plan_arena(), _thing(Vector3.ZERO))
	director.floor_started.emit(_level_plan(49))
	await frames(2)
	var small := plan.get_plan_rect()
	Input.action_press(EvacPlan.SHOW_ACTION)
	await frames(3)
	check(plan.is_big(), "holding the key opens the large plan")
	var view := Rect2(Vector2.ZERO, overlay.hud.size)
	var large := plan.get_plan_rect()
	check(view.encloses(large), "it is on the screen")
	check(large.size.x > small.size.x * 2.0, "and much larger")
	check(large.get_center().distance_to(view.get_center()) < 2.0, "in the middle of the screen")
	check_eq(str(plan.get_place_names()), str(PackedStringArray(["Вахта", "Лифтовый холл"])), "the places are named")
	check_eq(plan.get_heading_text(), "ПЛАН ЭВАКУАЦИИ · ЭТАЖ 49", "and the floor")
	var font := plan.get_theme_default_font()
	for index in 2:
		var label := plan.get_place_label_rect(index)
		var title: String = plan.get_place_names()[index]
		var whole := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiStyle.FONT_SMALL).x
		check_near(label.size.x, whole, "the name `%s` is written whole" % title, 0.5)
		label.position += plan.global_position
		check(large.encloses(label), "inside the plan")
	check(large.has_point(_mark_of(plan, EvacPlan.MARK_LIFT)["at"]), "the marks moved with the plan")
	check(not get_tree_paused(), "the game goes on under the plan")
	Input.action_release(EvacPlan.SHOW_ACTION)
	await frames(3)
	check(not plan.is_big(), "releasing the key closes it")
	check(plan.get_plan_rect().is_equal_approx(small), "back to the corner")
	check_eq(plan.get_heading_text(), "", "no heading on the small plan")
	return true


func get_tree_paused() -> bool:
	return tree.paused


func test_plan_is_only_for_floors_with_exits() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var plan := overlay.hud.get_plan()
	var arena := Arena.new()
	var layout := RoomLayout.new()
	layout.size = Vector2(40.0, 20.0)
	arena.layout = layout
	add_node(arena)
	overlay.bind_arena(arena, _thing(Vector3.ZERO))
	director.floor_started.emit(_old_plan())
	await frames(2)
	check(not plan.is_shown(), "a floor without exits has no plan")
	check(not plan.get_plan_rect().has_area(), "and it takes no room")
	check_eq(plan.get_marks().size(), 0, "nothing is marked")
	Input.action_press(EvacPlan.SHOW_ACTION)
	await frames(3)
	check(not plan.is_big(), "the key opens nothing there")
	Input.action_release(EvacPlan.SHOW_ACTION)
	check_eq(overlay.hud.get_controls_text(), GameHud.CONTROLS_TEXT, "and the controls do not name the key")
	return true


func test_arrows_keep_off_the_plan_and_the_wide_top_block() -> bool:
	var overlay := _overlay()
	_top_camera()
	var director := _director()
	overlay.bind(director)
	overlay.bind_arena(_plan_arena(), _thing(Vector3.ZERO))
	director.floor_started.emit(_level_plan())
	overlay.hud.set_carriers(1, 2)
	# The hunt line makes the top block tall enough for a word to reach into it.
	overlay.hud.set_hunt_level(0.5)
	await frames(2)
	var plan_rect := overlay.hud.get_plan().get_plan_rect()
	var pointer := overlay.hud.get_lift_pointer()
	var view := overlay.hud.size
	# Towards the top left corner, where the plan is.
	var lift := _thing(Vector3(-80.0, 0.0, -80.0 * view.y / view.x))
	Events.exit_lift_called.emit(lift, 8.0)
	await frames(2)
	var arrow_box := Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(MarkPointer.ARROW_SIZE)
	check(pointer.is_arrow_visible(), "a lift beyond the corner has its arrow")
	check(not arrow_box.intersects(plan_rect), "the arrow does not lie on the plan")
	check(not pointer.get_label_rect().intersects(plan_rect), "and neither does its word")

	# Straight ahead: the arrow stands beside the top block and its word, wider
	# than the arrow, used to reach into the block.
	var block := (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	pointer = overlay.hud.get_case_pointer()
	var case := _thing(Vector3(0.0, 0.0, -40.0), ImplantCase.GROUP)
	Events.implant_case_dropped.emit(case)
	var beside := false
	for shift: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		case.global_position = Vector3(shift, 0.0, -40.0)
		await frames(2)
		arrow_box = Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(MarkPointer.ARROW_SIZE)
		var word := pointer.get_label_rect()
		check(pointer.is_arrow_visible(), "a case straight ahead has its arrow (shift %s)" % shift)
		check(not arrow_box.intersects(block), "the arrow is off the top block (shift %s)" % shift)
		check(not word.intersects(block), "and so is its word (shift %s)" % shift)
		check(Rect2(Vector2.ZERO, view).encloses(word), "the word is on the screen (shift %s)" % shift)
		# The word is wider than the free space the arrow keeps from a block.
		var centre := pointer.get_arrow_position()
		beside = beside or (word.size.x * 0.5 > absf(centre.x - block.position.x) - 2.0 and centre.x < block.position.x)
		beside = beside or (word.size.x * 0.5 > absf(centre.x - block.end.x) - 2.0 and centre.x > block.end.x)
	# Aimed so that the arrow lands on the top edge right next to a side of the block.
	block = (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	var centre_of_view := view * 0.5
	for edge_x: float in [block.position.x - 20.0, block.end.x + 20.0]:
		var towards := Vector2(edge_x, MarkPointer.EDGE_MARGIN) - centre_of_view
		# The top camera: +X is right and +Z is down, a few centimetres per pixel.
		case.global_position = Vector3(towards.x, 0.0, towards.y) * 0.12
		await frames(2)
		arrow_box = Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(MarkPointer.ARROW_SIZE)
		var word := pointer.get_label_rect()
		var at := pointer.get_arrow_position()
		check(pointer.is_arrow_visible() and at.y < block.end.y, "the arrow stands beside the block, level with it (x %d)" % int(edge_x))
		check(not arrow_box.intersects(block), "off the block")
		check(not word.intersects(block), "and its word is off the block too")
		check(Rect2(Vector2.ZERO, view).encloses(word), "and on the screen")
		var gap := minf(absf(at.x - block.position.x), absf(at.x - block.end.x))
		beside = beside or word.size.x * 0.5 > gap - 2.0
	check(beside, "some arrow stood so close to the block that its word had to step aside: the case under test")
	return true


func test_controls_hint_on_a_level() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	overlay.bind_arena(_plan_arena(), _thing(Vector3.ZERO))
	director.floor_started.emit(_level_plan(50))
	check(overlay.hud.is_controls_hint_visible(), "the first floor shows the controls")
	check(overlay.hud.get_controls_text().contains("Tab — план"), "with the key of the plan")
	Events.enemy_died.emit(_thing(Vector3.ZERO), HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check(not overlay.hud.is_controls_hint_visible(), "the first kill hides them: no wave ends on a level")

	director.floor_started.emit(_level_plan(50))
	check(overlay.hud.is_controls_hint_visible(), "shown again on a restart")
	Events.exit_lift_called.emit(_thing(Vector3.ZERO), 8.0)
	check(not overlay.hud.is_controls_hint_visible(), "calling the lift hides them too")
	director.floor_started.emit(_level_plan(49))
	check(not overlay.hud.is_controls_hint_visible(), "lower floors do not show them")
	return true


func test_end_screens_of_a_run_of_levels() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var summary := {
		"victory": true, "floor": 48, "seed": 7, "killer": "", "time_sec": 200.0, "kills": 12,
		"implants": [], "levels": true,
	}
	director.run_ended.emit(summary)
	var text := overlay.end_screen.get_text()
	check(text.contains("ПОБЕДА"), "leaving the last floor is a victory")
	check(text.contains("Этаж 47. Ты вышел из секции."), "the player is out, one floor below the last one")
	check(not text.contains("50–41"), "nothing about ten cleared floors")
	check(not text.contains("повержен"), "and nothing about a kill that was not required")

	summary["victory"] = false
	summary["floor"] = 50
	summary["killer"] = "Налётчик"
	director.run_ended.emit(summary)
	text = overlay.end_screen.get_text()
	check(text.contains("До выхода оставалось этажей: 3"), "three floors to the exit from floor 50")
	summary["floor"] = 48
	director.run_ended.emit(summary)
	check(overlay.end_screen.get_text().contains("До выхода оставалось этажей: 1"), "one from floor 48")

	summary.erase("levels")
	summary["floor"] = 47
	director.run_ended.emit(summary)
	check(overlay.end_screen.get_text().contains("До выхода оставалось этажей: 7"), "the old run still counts ten floors")
	summary["victory"] = true
	summary["floor"] = 41
	director.run_ended.emit(summary)
	check(overlay.end_screen.get_text().contains(EndScreen.VICTORY_TEXT), "and keeps its own victory line")
	return true


func test_pause_menu_names_the_plan_key() -> bool:
	check(PauseOverlay.CONTROLS.contains("Tab — план этажа"), "the pause menu lists the key of the plan")
	return true


## The point of the floor that the current camera shows at `screen`.
func _floor_under(screen: Vector2) -> Vector3:
	var camera := tree.root.get_camera_3d()
	var from := camera.project_ray_origin(screen)
	var along := camera.project_ray_normal(screen)
	return from - along * (from.y / along.y)


func test_top_block_is_compact() -> bool:
	var overlay := _overlay()
	var bound: Array = _level(overlay)
	var exits: ExitsStub = bound[1]
	overlay.hud.set_carriers(0, 2)
	exits.lift_state = ExitDirector.LiftState.OPEN
	exits.open = 6.0
	await frames(3)
	var block := overlay.hud.get_node(^"FloorLine") as Control
	var meter := overlay.hud.get_exit_meter().get_global_rect()
	var carriers := (overlay.hud.get_node(^"FloorLine/ExitRow/Carriers") as Control).get_global_rect()
	check(not meter.intersects(carriers), "the exit line and the carriers do not overlap")
	check(absf(meter.get_center().y - carriers.get_center().y) < 6.0, "they share one row")
	check(block.size.y <= 80.0, "the block with the floor, the exit and the carriers is two rows high (%d px)" % int(block.size.y))
	check(block.get_global_rect().encloses(meter) and block.get_global_rect().encloses(carriers), "both are inside the block")
	check(absf(block.get_global_rect().get_center().x - overlay.hud.size.x * 0.5) < 2.0, "the block stays in the middle")
	check_eq(overlay.hud.get_wave_text(), "", "no wave line on a level")
	check(not (block.get_child(1) as Control).visible, "and the empty line takes no room")
	overlay.hud.set_wave(1, 3)
	check((block.get_child(1) as Control).visible, "a wave line that says something is shown")
	return true


func test_blocks_turn_see_through_over_the_fight() -> bool:
	var overlay := _overlay()
	_top_camera()
	_level(overlay)
	overlay.hud.set_health(6.0, 6.0)
	overlay.hud.set_ammo(6, 6)
	overlay.hud.set_dash_charges(1, 1)
	await frames(3)
	var fader := overlay.hud.get_fader()
	var block := overlay.hud.get_node(^"FloorLine") as Control
	var pips := overlay.hud.get_node(^"Resources") as Control
	var settle := int(BlockFader.FADE_SEC * 60.0) + 4
	check_near(block.modulate.a, 1.0, "the top block is solid with nothing under it")
	check(not fader.is_covered(block), "nothing is under it")

	# An enemy that is awake walks under the text.
	var enemy := SleeperStub.new()
	enemy.add_to_group(&"enemies")
	var health := Health.new()
	health.name = "Health"
	enemy.add_child(health)
	add_node(enemy)
	enemy.global_position = _floor_under(block.get_global_rect().get_center())
	await frames(settle)
	check(fader.is_covered(block), "an enemy is under the top block: the case under test")
	check_near(block.modulate.a, BlockFader.COVERED_ALPHA, "the block turns see-through")
	check(BlockFader.COVERED_ALPHA <= 0.35, "enough for a bullet to be seen through the text")
	check_near(pips.modulate.a, 1.0, "the pips, with nothing under them, stay solid")
	check(block.visible, "the block is still there to be read")

	enemy.dormant = true
	await frames(settle)
	check_near(block.modulate.a, 1.0, "a sleeper under the text threatens nobody: solid again")
	enemy.dormant = false
	await frames(settle)
	check_near(block.modulate.a, BlockFader.COVERED_ALPHA, "awake again, see-through again")
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	await frames(settle)
	check_near(block.modulate.a, 1.0, "a dead body does not count")
	enemy.queue_free()

	# A bullet of an enemy flies under the pips.
	var bullet := _thing(_floor_under(pips.get_global_rect().get_center()) + Vector3.UP, &"enemy_projectiles")
	await frames(settle)
	check_near(pips.modulate.a, BlockFader.COVERED_ALPHA, "a bullet under the pips makes them see-through")
	check_near(block.modulate.a, 1.0, "and leaves the top block alone")
	bullet.global_position = Vector3(0.0, 1.0, 0.0)
	await frames(settle)
	check_near(pips.modulate.a, 1.0, "the bullet flew on: solid again")

	# The player himself under the top block (the camera stops at the wall).
	var player := _thing(_floor_under(block.get_global_rect().get_center()), &"player")
	await frames(settle)
	check_near(block.modulate.a, BlockFader.COVERED_ALPHA, "the player under the block is seen through it")
	player.global_position = Vector3(40.0, 0.0, 40.0)
	await frames(settle)
	check_near(block.modulate.a, 1.0, "and it is solid when he walks on")
	return true


func test_small_plan_turns_see_through_and_the_large_one_does_not() -> bool:
	var overlay := _overlay()
	_top_camera()
	var director := _director()
	overlay.bind(director)
	overlay.bind_arena(_plan_arena(), _thing(Vector3(40.0, 0.0, 40.0)))
	director.floor_started.emit(_level_plan())
	await frames(3)
	var plan := overlay.hud.get_plan()
	var settle := int(BlockFader.FADE_SEC * 60.0) + 4
	check_near(plan.modulate.a, 1.0, "the plan is solid with nothing under it")
	var enemy := _body(_floor_under(plan.get_plan_rect().get_center()), &"enemies")
	await frames(settle)
	check_near(plan.modulate.a, BlockFader.COVERED_ALPHA, "an enemy under the small plan is seen through it")
	plan.set_big_forced(true)
	enemy.global_position = _floor_under(plan.get_plan_rect().get_center())
	await frames(settle)
	check(plan.is_big() and overlay.hud.get_fader().is_covered(plan.get_node(^"Frame") as Control), "an enemy is under the large plan: the case under test")
	check_near(plan.modulate.a, 1.0, "the large plan was opened to be read: it stays solid")
	plan.set_big_forced(false)
	return true


func test_floor_name_gets_out_of_the_way_of_a_fight() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var splash := overlay.hud.get_splash()
	director.floor_started.emit(_level_plan(50, "Жилая секция"))
	await frames(2)
	var title := (splash.get_node(^"Title") as Control).get_global_rect()
	var block := (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	check(title.end.y < overlay.hud.size.y * 0.3, "the name stands in the upper third, far from the player")
	check(not title.intersects(block), "under the top block, not on it")
	check(FloorSplash.TITLE_SEC + FloorSplash.TITLE_FADE_SEC <= 1.5, "left alone, the name is gone in a second and a half")
	await frames(int((FloorSplash.TITLE_SEC + FloorSplash.TITLE_FADE_SEC) * 60.0) + 4)
	check_eq(splash.get_title_text(), "", "and it is")

	# The first blow takes the name away at once, but not before the black has cleared.
	var black_frames := int((FloorSplash.BLACK_HOLD_SEC + FloorSplash.BLACK_FADE_SEC) * 60.0)
	var hurry_frames := int(FloorSplash.HURRY_FADE_SEC * 60.0)
	director.floor_started.emit(_level_plan(50, "Жилая секция"))
	await frames(4)
	Events.player_hit.emit(HitInfo.make(1.0, HitInfo.KIND_BULLET))
	await frames(black_frames - 10)
	check_eq(splash.get_title_text(), "ЖИЛАЯ СЕКЦИЯ", "hit in the dark: the name is still read while the screen clears")
	await frames(10 + hurry_frames + 4)
	check_eq(splash.get_title_text(), "", "and is gone right after: well before its usual time")
	check(float(black_frames + hurry_frames + 8) / 60.0 < FloorSplash.TITLE_SEC, "the case under test: earlier than a name left alone")

	director.floor_started.emit(_level_plan(50, "Жилая секция"))
	await frames(int(FloorSplash.TITLE_SEC * 60.0) - 6)
	check_eq(splash.get_title_text(), "ЖИЛАЯ СЕКЦИЯ", "the next floor has its full time: the hurry of the one before is forgotten")
	Events.enemy_hit.emit(_thing(Vector3.ZERO), HitInfo.make(1.0, HitInfo.KIND_MELEE))
	await frames(hurry_frames + 3)
	check_eq(splash.get_title_text(), "", "the player's own first blow takes it away as well")
	return true


func test_floor_name_goes_when_a_group_wakes() -> bool:
	var overlay := _overlay()
	var bound: Array = _level(overlay)
	var director: RunDirector = bound[0]
	var waves := _waves(overlay, Vector3.ZERO)
	var splash := overlay.hud.get_splash()
	var black_frames := int((FloorSplash.BLACK_HOLD_SEC + FloorSplash.BLACK_FADE_SEC) * 60.0)
	var hurry_frames := int(FloorSplash.HURRY_FADE_SEC * 60.0)

	director.floor_started.emit(_level_plan(49, "Общий блок"))
	_start_halls(waves, [Vector3(30.0, 0.0, 0.0)])
	await frames(black_frames + 6)
	check_eq(splash.get_title_text(), "ОБЩИЙ БЛОК", "sleepers leave the name alone")
	waves.garrison_woken.emit(0)
	await frames(hurry_frames + 3)
	check_eq(splash.get_title_text(), "", "a group that wakes takes it away")
	waves.stop()

	# A fall into a room that is awake: the floor begins in a fight.
	director.floor_started.emit(_level_plan(49, "Общий блок"))
	var def := WaveDef.new().add(_sleeper_scene(), 1)
	def.posts = PackedVector3Array([Vector3(3.0, 0.0, 0.0)])
	def.zone = Rect2(-5.0, -5.0, 10.0, 10.0)
	def.awake_at_start = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var defs: Array[WaveDef] = [def]
	waves.start(defs, waves.get_meta(&"arena") as Arena, _target, rng)
	check(waves.is_garrison_awake(0), "the group is awake from the start: the case under test")
	await frames(black_frames - 6)
	check_eq(splash.get_title_text(), "ОБЩИЙ БЛОК", "the name is read while the screen clears")
	await frames(6 + hurry_frames + 4)
	check_eq(splash.get_title_text(), "", "and is gone as soon as the fight is seen")
	waves.stop()
	return true


## Lines that come one after another: the start of a floor, then the lift
## called from the door of its hall.
func test_house_lines_in_a_row_are_each_read() -> bool:
	var overlay := _overlay()
	var line := overlay.hud.get_house_line()
	var min_frames := int(HouseLine.MIN_SHOW_SEC * 60.0)
	check(HouseLine.MIN_SHOW_SEC >= 1.0 and HouseLine.MIN_SHOW_SEC <= 2.0, "the minimum is long enough to read a line and short enough not to hold up the next")
	Events.house_said.emit("Первая.")
	await frames(10)
	Events.house_said.emit("Вторая.")
	check_eq(line.get_text(), "Первая.", "a line that has just come up is not replaced at once")
	check_eq(line.get_pending_text(), "Вторая.", "the next one waits")
	Events.house_said.emit("Третья.")
	check_eq(line.get_pending_text(), "Третья.", "of several that wait, the last one wins")
	await frames(min_frames - 10 - 6)
	check_eq(line.get_text(), "Первая.", "the first line has its minimum time")
	await frames(10)
	check_eq(line.get_text(), "Третья.", "then the last waiting line takes its place")
	check_eq(line.get_pending_text(), "", "nothing waits any more")
	check(line.modulate.a < 0.9, "it comes up like any line, from clear")

	await frames(min_frames + 4)
	Events.house_said.emit("Четвёртая.")
	check_eq(line.get_text(), "Четвёртая.", "a line that has had its time is replaced at once")

	Events.house_said.emit("Пятая.")
	check_eq(line.get_pending_text(), "Пятая.", "the fifth waits")
	Events.house_said.emit("")
	check(not line.is_shown(), "blank text clears the line")
	check_eq(line.get_pending_text(), "", "and whatever waited")
	await frames(min_frames + 10)
	check(not line.is_shown(), "nothing comes back after a clear")
	return true


## The scene that restarts gets no input while the tree stands still for a choice.
func test_restart_keys_work_on_the_choice_in_the_middle_of_a_floor() -> bool:
	var overlay := _overlay()
	var menu := _pause_menu()
	var asked := {"restart": 0, "new_run": 0}
	menu.restart_requested.connect(func() -> void: asked["restart"] += 1)
	menu.new_run_requested.connect(func() -> void: asked["new_run"] += 1)

	tree.paused = true
	overlay.choice.show_offer(_offer(), true, "")
	check(not menu.is_paused(), "the pause menu is closed: the case under test")
	await _press(&"quit_game")
	check(tree.paused and overlay.choice.is_open(), "Q on the choice does not end the game")
	await _press(&"restart")
	check_eq(asked["restart"], 1, "R on the choice asks for a restart")
	check(not tree.paused, "and lets the tree run")
	check(not menu.is_paused(), "without opening the menu")

	tree.paused = true
	await _press(&"new_run")
	check_eq(asked["new_run"], 1, "N on the choice asks for a new run")
	check(not tree.paused, "and lets the tree run")

	# While the tree runs these keys belong to the scene itself.
	await _press(&"restart")
	await _press(&"new_run")
	check_eq(asked["restart"], 1, "R in a running game is not the menu's business")
	check_eq(asked["new_run"], 1, "and neither is N")
	return true


## A room narrower than its name: the name runs over the walls, it is not cut.
func test_plan_writes_a_long_place_name_whole() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var arena := _plan_arena()
	var narrow := RoomHall.new()
	narrow.rect = Rect2(-20.0, -10.0, 4.0, 4.0)
	narrow.title = "Пассажирский лифтовый холл"
	arena.layout.halls.append(narrow)
	var plan := overlay.hud.get_plan()
	overlay.bind_arena(arena, _thing(Vector3.ZERO))
	director.floor_started.emit(_level_plan(48))
	plan.set_big_forced(true)
	await frames(3)
	var label := plan.get_place_label_rect(2)
	var whole := plan.get_theme_default_font().get_string_size(narrow.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiStyle.FONT_SMALL).x
	var room_width := plan.to_plan(Vector3(-16.0, 0.0, 0.0)).x - plan.to_plan(Vector3(-20.0, 0.0, 0.0)).x
	check(whole > room_width + 20.0, "the name is wider than its room: the case under test")
	check_near(label.size.x, whole, "the name keeps its full width", 0.5)
	label.position += plan.global_position
	var frame := plan.get_plan_rect()
	check(frame.encloses(label), "and stays inside the plan, though the room is in its corner")
	check(plan.get_place_label_rect(7).size == Vector2.ZERO, "a place that does not exist has no label")
	check_near(EvacPlan.COLOR_BACK_BIG.a, 1.0, "the large plan is solid: nothing under it shows through")
	plan.set_big_forced(false)
	return true
