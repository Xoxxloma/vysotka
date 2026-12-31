## The show between the tiers (docs/tasks/139_tower_between_tiers.md): from the street up to the cut house and on to
## the next place, 6.2 s and 4 s a repeat; a new press skips it, a held one does not; its clock is the real one; its
## pictures live no longer than it does; the static and the flicker by the settings.
extends TestCase

const HOUSE := preload("res://story/tower/tower_house.gd")
const PLACES := preload("res://story/tower/tower_places.gd")
const PLACE := preload("res://story/tower/tower_place.gd")
const STEP := 1.0 / 60.0
## The rule's lengths, seconds.
const FULL := 6.2
const REPEAT := 4.0
const LOAD_MSEC := 20000

var _size_was := Vector2i.ZERO


func pin() -> void:
	super.pin()
	_size_was = tree.root.size
	tree.root.size = Vector2i(1600, 900)


func cleanup() -> void:
	tree.paused = false
	Engine.time_scale = 1.0
	tree.root.size = _size_was
	Settings.set_flicker(true)
	Settings.set_glitches(Settings.GLITCH_FULL)
	super.cleanup()


## A show out of its first dark, its own clock stopped: the test calls its seconds.
func _show(from: int, to: int, repeat: bool = false) -> TowerShow:
	var show := add_node(TowerShow.new()) as TowerShow
	show.play(from, to, repeat)
	var until := Time.get_ticks_msec() + LOAD_MSEC
	while show.dark.color.a >= 1.0 and Time.get_ticks_msec() < until:
		await frames(1)
	check(show.view != null, "%d -> %d: the show began" % [from, to])
	show.set_process(false)
	return show


## Seconds `show` goes on for from now till it says it is over (at most `most`).
func _length(show: TowerShow, most: float) -> float:
	var passed := 0.0
	while show.is_running() and passed < most:
		show.advance(STEP)
		passed += STEP
	return passed


static func _key(pressed: bool = true, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_W
	event.keycode = KEY_W
	event.pressed = pressed
	event.echo = echo
	return event


func test_every_way_up_plays_to_its_end_in_the_dark() -> bool:
	for from in PLACES.ROWS.size() - 1:
		var show := await _show(from, from + 1)
		var ends: Array[int] = [0]
		show.finished.connect(func() -> void: ends[0] += 1)
		var passed := _length(show, FULL * 2.0)
		check_near(passed, FULL, "%d: the whole show is 6.2 s" % from, 0.15)
		check_eq(ends[0], 1, "%d: it says it is over once" % from)
		check_near(show.dark.color.a, 1.0, "%d: it ends dark" % from)
		show.queue_free()
		await frames(2)
	return true


## The picture comes in among the children after the dark: by their order alone it flashed over the dark for a frame.
func test_the_dark_is_over_the_picture_from_its_first_frame() -> bool:
	var show := await _show(0, 1)
	check(show.dark.z_index > show.view.z_index, "over it by its z, which waits for no frame")
	return true


func test_a_repeat_is_four_seconds_and_gives_the_new_tier_its_time() -> bool:
	var show := await _show(1, 2, true)
	check_near(_length(show, FULL * 2.0), REPEAT, "a repeat is 4 s", 0.15)
	check_near(TowerShow.show_second(FULL, false), FULL, "the whole show goes by its clock")
	var left := TowerShow.show_second(REPEAT, true) - TowerShow.show_second(REPEAT - 1.8, true)
	check_near(left, 1.8, "a repeat's last 1.8 s go at the usual pace", 0.01)
	var before := -1.0
	for at in 41:
		var second := TowerShow.show_second(at * 0.1, true)
		check(second > before, "a repeat never stands or goes back: %.1f s" % (at * 0.1))
		before = second
	return true


func test_the_name_he_leaves_then_the_name_he_comes_to() -> bool:
	var show := await _show(1, 2)
	var places := PLACES.of(HOUSE.new())
	check_eq(show.view.leaving.text, Strings.of(places[1].name_key), "the name of the place he leaves")
	check_eq(show.view.coming.text, Strings.of(places[2].name_key), "the name of the place he comes to")
	show.advance(0.9)
	check(show.view.leaving.modulate.a > 0.5 and is_zero_approx(show.view.coming.modulate.a), "from the street: where he is")
	show.advance(2.0)
	check(is_zero_approx(show.view.leaving.modulate.a) and is_zero_approx(show.view.coming.modulate.a), "on the way: no name")
	show.advance(2.0)
	check(is_zero_approx(show.view.leaving.modulate.a) and show.view.coming.modulate.a > 0.9, "at the end: where he comes")
	return true


func test_a_name_of_fourteen_letters_is_whole_on_the_screen() -> bool:
	for from in PLACES.ROWS.size() - 1:
		var show := await _show(from, from + 1)
		show.view.leaving.text = "Щ".repeat(14)
		show.view.coming.text = "Щ".repeat(14)
		for pair: Array in [[show.view.leaving, 1.0], [show.view.coming, 4.0]]:
			var label: Label = pair[0]
			var passed: float = pair[1]
			show.advance(passed)
			var box := Rect2(label.position, label.get_minimum_size())
			check(Rect2(Vector2.ZERO, show.view.size).encloses(box), "%d: «%s» at %s in %s" % [from, label.name, box, show.view.size])
			check_eq(label.get_line_count(), 1, "%d: one line" % from)
		show.queue_free()
		await frames(2)
	return true


func test_the_camera_goes_up_and_straightens() -> bool:
	var house := HOUSE.new()
	var show := await _show(1, 2)
	var eye := show.view.model.eye
	var tilt := eye.tilt
	check(tilt > 0.2, "from the street it looks up: %.2f" % tilt)
	var height := eye.height
	show.advance(5.0)
	check(absf(eye.tilt) < 0.001, "before the cut house it stands straight")
	check(eye.height > height + 3.0, "it has gone up")
	var next := house.storeys[&"2"]
	for corner: Vector2 in [Vector2(-next.half, next.floor_at), Vector2(next.half, next.ceiling)]:
		var at := eye.at(corner)
		check(Rect2(Vector2.ZERO, show.view.size).has_point(Vector2(at.x, at.y)), "the storey he comes to is whole on the screen: %s" % at)
	return true


func test_a_new_press_skips_it() -> bool:
	var show := await _show(1, 2)
	show.advance(1.0)
	tree.root.push_input(_key())
	check(tree.root.is_input_handled(), "the press is the show's, not the game's")
	check(_length(show, FULL) < 0.25, "dark and over at once")
	return true


func test_a_key_held_since_the_fight_does_not_skip_it() -> bool:
	var show := await _show(1, 2)
	show.advance(1.0)
	tree.root.push_input(_key(true, true))
	tree.root.push_input(_key(false))
	check(_length(show, FULL * 2.0) > 4.0, "its repeats and its release skip nothing")
	return true


func test_a_press_in_the_first_moment_does_not_skip_it() -> bool:
	var show := await _show(1, 2)
	show.advance(0.1)
	tree.root.push_input(_key())
	check(_length(show, FULL * 2.0) > 4.0, "a press before 0.3 s skips nothing")
	return true


func test_a_button_of_the_mouse_or_the_pad_skips_a_wheel_does_not() -> bool:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	for pair: Array in [[click, true], [pad, true], [wheel, false]]:
		var show := await _show(0, 1)
		show.advance(1.0)
		var event: InputEvent = pair[0]
		var skips: bool = pair[1]
		tree.root.push_input(event)
		check_eq(_length(show, FULL * 2.0) < 1.0, skips, "skipped by %s" % event)
		show.queue_free()
		await frames(2)
	return true


func test_its_clock_stands_neither_in_a_pause_nor_with_the_game_s_time() -> bool:
	tree.paused = true
	Engine.time_scale = 0.01
	var show := await _show(0, 1)
	show.set_process(true)
	var until := Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < until:
		await frames(1)
	check_near(show.dark.color.a, 0.0, "half a second of a held game: the show is out of its dark")
	return true


func test_a_frozen_frame_slows_it_and_never_jumps() -> bool:
	var show := await _show(0, 1)
	var before := show.dark.color.a
	show.set_process(true)
	OS.delay_msec(500)
	await frames(1)
	check(show.dark.color.a > 0.0, "half a second frozen: it is still coming out of its dark (%.2f, then %.2f)" % [before, show.dark.color.a])
	return true


func test_it_goes_on_past_its_length_till_it_may_end() -> bool:
	for from: int in [1, 4]:
		var ready: Array[bool] = [false]
		var show := add_node(TowerShow.new()) as TowerShow
		show.play(from, from + 1, false, func() -> bool: return ready[0])
		while show.dark.color.a >= 1.0:
			await frames(1)
		show.set_process(false)
		_length(show, FULL + 2.0)
		check(show.is_running(), "%d: past its length and on" % from)
		check_near(show.dark.color.a, 0.0, "%d: its last picture, no dark" % from)
		var away := show.view.model.eye.away
		_length(show, 1.0)
		var moved := absf(show.view.model.eye.away - away) / away
		check(moved > 0.002 and moved < 0.02, "%d: its camera goes on, slowly: %.4f a second" % [from, moved])
		ready[0] = true
		check(_length(show, FULL) < 0.5, "%d: it may end - over at once, by its own dark" % from)
		show.queue_free()
		await frames(2)
	return true


func test_a_load_that_never_ends_does_not_hold_it_for_ever() -> bool:
	var show := add_node(TowerShow.new()) as TowerShow
	show.play(1, 2, true, func() -> bool: return false)
	while show.dark.color.a >= 1.0:
		await frames(1)
	show.set_process(false)
	check_near(_length(show, 60.0), REPEAT + TowerShow.HOLD_MAX_SEC, "its length and the longest wait", 0.5)
	return true


func test_its_pictures_live_no_longer_than_the_show() -> bool:
	var house := HOUSE.new()
	await frames(3)
	check(_loaded(house).is_empty(), "none before it: %s" % _loaded(house))
	var show := await _show(4, 5)
	check(not _loaded(house).is_empty(), "control: they are in while it plays")
	_length(show, FULL * 2.0)
	await frames(4)
	check(_loaded(house).is_empty(), "none once it is over: %s" % _loaded(house))
	return true


func _loaded(house: HOUSE) -> PackedStringArray:
	var out := PackedStringArray()
	for layer_name in house.layers:
		if ResourceLoader.has_cached(house.layers[layer_name].path):
			out.append(layer_name)
	return out


## The largest of the shader numbers `key` among the pictures of the house now.
static func _most(show: TowerShow, key: StringName) -> float:
	var most := 0.0
	for node in show.view.model.find_children("*", "MeshInstance3D", true, false):
		var value: Variant = ((node as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter(key)
		if value is float:
			var number: float = value
			most = maxf(most, number)
	return most


func test_the_static_goes_by_the_settings() -> bool:
	for pair: Array in [[1, &"strength", 3.7], [4, &"static_alpha", 3.7]]:
		var from: int = pair[0]
		var key: StringName = pair[1]
		var at: float = pair[2]
		var show := await _show(from, from + 1)
		show.advance(at)
		var full := _most(show, key)
		check(full > 0.0, "control: the static runs: %s" % key)
		if key == &"static_alpha":
			check(full <= 0.25, "before the roof it covers the screen at a quarter at most: %.2f" % full)
		Settings.set_glitches(Settings.GLITCH_WEAK)
		show.advance(0.0)
		check_near(_most(show, key), full * 0.5, "weak: half as strong: %s" % key)
		Settings.set_glitches(Settings.GLITCH_OFF)
		show.advance(0.0)
		check_near(_most(show, key), 0.0, "off: none: %s" % key)
		Settings.set_glitches(Settings.GLITCH_FULL)
		show.queue_free()
		await frames(2)
	return true


func test_a_light_comes_on_evenly_without_flicker() -> bool:
	for place in PLACES.of(HOUSE.new()):
		var before := place.light_levels(0.0, true)
		for at in range(1, 100):
			var now := place.light_levels(at * 0.02, true)
			for piece in now.size():
				check(now[piece] >= before[piece], "%s: a steady light never goes down" % place.name_key)
			before = now
		for level in before:
			check_near(level, 1.0, "%s: all of it is on at the end" % place.name_key)
	return true


func test_every_place_has_its_name_in_the_table() -> bool:
	for place in PLACES.of(HOUSE.new()):
		var text := Strings.of(place.name_key)
		check(text != String(place.name_key) and not text.is_empty(), "%s has its word" % place.name_key)
		check(text.length() <= 14, "%s: at most 14 letters: %s" % [place.name_key, text])
	return true
