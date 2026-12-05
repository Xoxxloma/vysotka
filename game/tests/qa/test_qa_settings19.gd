## Acceptance, rules 8н.4 (task 19, D-056; 1d44c76, e0adc9d, 81f96e9 R-86; the author's
## tasks/19_menu.md 2): the settings.
## - In user://settings.cfg - not tuning.cfg, not meta.cfg; applied at once; kept.
##   What changes the game's numbers lies on the knobs as a modifier source `settings`:
##   the base and F1 untouched, nothing into tuning.cfg.
## - Sound: 0-100 % on Master, Music, SFX (Hero, Enemies, World), Ambience, UI - in
##   decibels, 0 % silence; UI Master's child (e0adc9d): the effects at 0 leave it.
## - Screen: window / fullscreen / borderless; the resolution; vsync; frames 30 / 60 /
##   120 / none.
## - Controls: the keyboard with the mouse and the gamepad for every player's action; F1-F6
##   and the host's keys not rebound; a key taken by another action - they swap; reset to
##   the defaults; the hints show the key bound.
## - Accessibility: the shake 0-100 % (its amplitude times it); the neon's flicker off
##   (the lit posters, the LED boards, the hologram steady); the screen's glitches full /
##   weak (x0.5 in rate and strength, R-86) / off; the hit-stop off.
## - Language: a list of «Русский» alone.
##
## The code (game-developer2, his names of 5 December): the autoload Settings (path,
## reload(), SOURCE, set_volume(bus, percent), set_window_mode(), set_resolution(),
## set_vsync(), set_fps_cap(), set_locale(), REBINDABLE, event_of(action, gamepad),
## key_name(action, gamepad), rebind(action, event), reset_controls(), set_shake(),
## set_flicker(), set_glitches(GLITCH_FULL | GLITCH_WEAK | GLITCH_OFF), set_hit_stop()).
## By name only: PENDING till `func set_volume(` is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "func set_volume("
const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"Ambience", &"UI"]
## Rules 8н.4, 15б (c8c625e): the player's actions rebound - the movement (WASD; the left
## stick not), the punch, the strong strike and the shot (grab: RMB, RT), the dash, the
## chamber's turn (drum_click: Q, LB), interact. The pause, the aim (the mouse, the right
## stick) and the loop's idle drum_fire, drum_spin not in the settings.
const PLAYER_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"punch", &"grab", &"dash", &"drum_click", &"interact",
]
const FIXED_ACTIONS: Array[StringName] = [&"pause", &"aim_left", &"aim_right", &"aim_up", &"aim_down", &"drum_fire", &"drum_spin"]
## The host's keys (F1-F4, the tier's, F11, Backspace): never rebound.
const HOST_ACTIONS: Array[StringName] = [&"debug_toggle", &"session_drum", &"session_mode", &"session_peek", &"range_toggle", &"toggle_fullscreen", &"quit_game"]
## 15б: keys no player's action takes.
const FORBIDDEN: Array[Key] = [KEY_ESCAPE, KEY_ENTER, KEY_F1, KEY_F5, KEY_F6, KEY_F12, KEY_BACKSPACE]
## 15б: the loop's defaults ({action: [key or mouse button, pad button or axis]}); the
## keyboard's by physical keys, the mouse's by MOUSE_BUTTON_*, the pad's by JOY_BUTTON_*
## or [axis] for a trigger.
const DEFAULTS := {
	&"move_up": [KEY_W, null], &"move_left": [KEY_A, null], &"move_down": [KEY_S, null], &"move_right": [KEY_D, null],
	&"punch": [MOUSE_BUTTON_LEFT, JOY_BUTTON_X], &"grab": [MOUSE_BUTTON_RIGHT, [JOY_AXIS_TRIGGER_RIGHT]],
	&"dash": [KEY_SPACE, JOY_BUTTON_A], &"drum_click": [KEY_Q, JOY_BUTTON_LEFT_SHOULDER],
	&"interact": [KEY_E, JOY_BUTTON_Y], &"pause": [KEY_ESCAPE, JOY_BUTTON_START],
}
const SHAKE_KEYS: Array[StringName] = [&"camera/shake_max_offset", &"camera/shake_max_roll_deg"]

var _path := ""


func _s() -> Node:
	return tree.root.get_node_or_null(^"Settings")


func _const(name: String) -> Variant:
	return (_s().get_script() as GDScript).get_script_constant_map().get(name)


## This test's own settings.cfg, clean.
func _own_file() -> void:
	_path = "user://qa_settings19_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))
	_s().set(&"path", _path)
	_s().call(&"reload")


## Back to no file: the defaults, the source's modifiers gone.
func _no_file() -> void:
	var settings := _s()
	if settings != null:
		settings.call(&"reset_controls")
		settings.set(&"path", "")
		settings.call(&"reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))


func _file() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(_path)
	return config


## settings.cfg its own file, kept and read again; tuning.cfg and meta.cfg not touched;
## nothing in it with no file (the source empty).
func test_the_file_its_own_kept_and_read_again() -> bool:
	if not awaits_text(MARK, "rules 8n.4: settings.cfg"):
		return true
	var settings := _s()
	check(settings != null, "control: the autoload Settings")
	if settings == null:
		return true
	MetaStore.path = qa_meta_path("settings19")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	var meta_before := FileAccess.get_file_as_string(MetaStore.file())
	var tuning_path := Tuning.config_path
	var tuning_before := FileAccess.get_file_as_string(tuning_path) if not tuning_path.is_empty() else ""
	var shake_base := Tuning.base(SHAKE_KEYS[0], 0.0)
	var shake_plain := Tuning.f(SHAKE_KEYS[0], 0.0)
	_own_file()
	check_near(Tuning.f(SHAKE_KEYS[0], 0.0), shake_plain, "§8н.4 no file: the source `settings` changes nothing", 0.0001)
	settings.call(&"set_shake", 40)
	settings.call(&"set_volume", &"Music", 50)
	settings.call(&"set_fps_cap", 30)
	settings.call(&"set_hit_stop", false)
	var text := FileAccess.get_file_as_string(_path)
	check(not text.is_empty(), "§8н.4 each change written to settings.cfg at once")
	check_near(Tuning.f(SHAKE_KEYS[0], 0.0), shake_plain * 0.4, "§8н.4 applied at once: the shake 40 %", 0.0001)
	check_near(Tuning.base(SHAKE_KEYS[0], 0.0), shake_base, "§8н.4 the base untouched (F1's)", 0.0001)
	check_eq(Engine.max_fps, 30, "§8н.4 applied at once: frames capped at 30")
	check_eq(FileAccess.get_file_as_string(MetaStore.file()), meta_before, "§8н.4 meta.cfg not touched")
	if not tuning_path.is_empty():
		check_eq(FileAccess.get_file_as_string(tuning_path), tuning_before, "§8н.4 tuning.cfg not touched")
	# Read again from the file: the same.
	settings.set(&"path", "")
	settings.call(&"reload")
	check_near(Tuning.f(SHAKE_KEYS[0], 0.0), shake_plain, "control: no file - the defaults again", 0.0001)
	settings.set(&"path", _path)
	settings.call(&"reload")
	check_near(Tuning.f(SHAKE_KEYS[0], 0.0), shake_plain * 0.4, "§8н.4 kept: read again, the shake 40 %", 0.0001)
	check_eq(Engine.max_fps, 30, "§8н.4 kept: the frames' cap 30")
	check_near(Tuning.f(&"feel/hit_stop_scale", 0.0), 1.0, "§8н.4 kept: the hit-stop off", 0.0001)
	_no_file()
	MetaStore.path = ""
	return true


## Sound: each bus by its slider in decibels, rising with it, 0 % silent; the UI bus
## Master's child - the effects at 0 % leave the interface.
func test_the_sound_sliders_on_the_buses() -> bool:
	if not awaits_text(MARK, "rules 8n.4: the sound"):
		return true
	var settings := _s()
	_own_file()
	for bus: StringName in BUSES:
		var index := AudioServer.get_bus_index(bus)
		check(index >= 0, "control: the bus %s" % bus)
		if index < 0:
			continue
		var levels: Array[float] = []
		for percent: int in [100, 50, 25, 0]:
			settings.call(&"set_volume", bus, percent)
			levels.append(-200.0 if AudioServer.is_bus_mute(index) else AudioServer.get_bus_volume_db(index))
		check(levels[0] > levels[1] and levels[1] > levels[2] and levels[2] > levels[3], "§8н.4 %s: louder with the slider (100, 50, 25, 0 %%): %s dB" % [bus, levels])
		check(levels[0] >= -1.0, "§8н.4 %s at 100 %%: full (%.1f dB)" % [bus, levels[0]])
		check(levels[3] <= -60.0, "§8н.4 %s at 0 %%: silence (%.1f dB or muted)" % [bus, levels[3]])
		settings.call(&"set_volume", bus, 100)
	var ui := AudioServer.get_bus_index(&"UI")
	check(ui >= 0 and AudioServer.get_bus_send(ui) == &"Master", "§8н.4 (e0adc9d) the UI bus Master's child: %s" % (AudioServer.get_bus_send(ui) if ui >= 0 else &"none"))
	_no_file()
	return true


## Screen: the frames' cap 30 / 60 / 120 / none; the window's mode, the resolution and the
## vsync kept in the file (no window in --headless to look at).
func test_the_screen() -> bool:
	if not awaits_text(MARK, "rules 8n.4: the screen"):
		return true
	var settings := _s()
	_own_file()
	for cap: int in [30, 60, 120, 0]:
		settings.call(&"set_fps_cap", cap)
		check_eq(Engine.max_fps, cap, "§8н.4 frames capped: %s" % (str(cap) if cap > 0 else "none"))
	var before := FileAccess.get_file_as_string(_path)
	settings.call(&"set_vsync", false)
	settings.call(&"set_resolution", Vector2i(1600, 900))
	settings.call(&"set_window_mode", _const("BORDERLESS"))
	var after := FileAccess.get_file_as_string(_path)
	check(after != before and after.contains("1600"), "§8н.4 the window's mode, its resolution and the vsync kept in settings.cfg")
	# 15б: the first start full screen - the default with no file.
	_no_file()
	check_eq(_s().call(&"window_mode"), _const("FULLSCREEN"), "§8н.15б no settings.cfg: full screen by default")
	return true


## Controls: the player's actions rebindable, the host's not (F1-F6, F11); a key taken -
## they swap; the gamepad's column its own; reset to the defaults; the key bound acts in
## the game and the hints name it.
func test_rebinding_the_keys_and_the_pad() -> bool:
	if not awaits_text(MARK, "rules 8n.4: rebinding"):
		return true
	var settings := _s()
	_own_file()
	var rebindable: Array = _const("REBINDABLE") if _const("REBINDABLE") is Array else []
	for action: StringName in PLAYER_ACTIONS:
		check(rebindable.has(action), "§8н.4 %s rebindable" % action)
	for action: StringName in FIXED_ACTIONS:
		check(not rebindable.has(action), "§8н.15б %s not in the settings" % action)
	for action: StringName in HOST_ACTIONS:
		check(not rebindable.has(action), "§8н.4 the host's %s not rebindable" % action)
	# The loop's defaults (15б's table).
	settings.call(&"reset_controls")
	for action: StringName in DEFAULTS:
		var row: Array = DEFAULTS[action]
		var key_event_now: Variant = settings.call(&"event_of", action, false)
		var want_key: InputEvent = _key(row[0]) if action != &"punch" and action != &"grab" else _mouse(row[0])
		check(_same(key_event_now, want_key), "§8н.15б the default of %s on the keyboard: %s" % [action, key_event_now])
		if row[1] != null:
			var pad_now: Variant = settings.call(&"event_of", action, true)
			var want_pad: InputEvent = _axis(int((row[1] as Array)[0])) if row[1] is Array else _pad(int(row[1]))
			check(_same(pad_now, want_pad), "§8н.15б the default of %s on the pad: %s" % [action, pad_now])
	# The movement on the pad (the left stick) not rebound.
	var pad_up: Variant = settings.call(&"event_of", &"move_up", true)
	settings.call(&"rebind", &"move_up", _pad(JOY_BUTTON_X))
	var pad_up_now: Variant = settings.call(&"event_of", &"move_up", true)
	check((pad_up == null and pad_up_now == null) or _same(pad_up_now, pad_up), "§8н.15б the left stick's movement not rebound: %s" % [pad_up_now])
	# Esc, Enter, F1-F12, Backspace given to the dash: nothing changes.
	var dash_key: InputEvent = settings.call(&"event_of", &"dash", false)
	for code: Key in FORBIDDEN:
		settings.call(&"rebind", &"dash", _key(code))
		check(_same(settings.call(&"event_of", &"dash", false), dash_key), "§8н.15б %s is not given to a player's action" % OS.get_keycode_string(code))
	# E (interact's) given to the dash: they swap.
	var interact_key: InputEvent = settings.call(&"event_of", &"interact", false)
	var gave: Variant = settings.call(&"rebind", &"dash", _key(KEY_E))
	check_eq(StringName(gave) if gave != null else &"", &"interact", "§8н.4 a key taken: the action that had it named")
	check(_same(settings.call(&"event_of", &"dash", false), _key(KEY_E)), "§8н.4 the dash on E")
	check(_same(settings.call(&"event_of", &"interact", false), dash_key), "§8н.4 interact on the dash's old key (they swap)")
	check(_same(settings.call(&"event_of", &"interact", false), interact_key) == false, "control: interact's key changed")
	check_eq(String(settings.call(&"key_name", &"dash", false)), "E", "§8н.4 the dash's key named «E»")
	# The pad's column its own: the dash's button unchanged by the keyboard's swap.
	var pad_dash: InputEvent = settings.call(&"event_of", &"dash", true)
	check(pad_dash is InputEventJoypadButton or pad_dash is InputEventJoypadMotion, "§8н.4 the dash has its pad button: %s" % pad_dash)
	var pad_new := InputEventJoypadButton.new()
	pad_new.button_index = JOY_BUTTON_RIGHT_STICK
	settings.call(&"rebind", &"dash", pad_new)
	check(_same(settings.call(&"event_of", &"dash", true), pad_new), "§8н.4 the pad's column: the dash on the right stick's press")
	check(_same(settings.call(&"event_of", &"dash", false), _key(KEY_E)), "§8н.4 the keyboard's column kept")
	# In the game: E dashes, the old key does not; the hint names E.
	await start_main(19301)
	await physics_frames(2)
	key_event(KEY_E, true)
	await physics_frames(1)
	check(Input.is_action_pressed(&"dash"), "§8н.4 the key bound acts: E is the dash")
	key_event(KEY_E, false)
	await physics_frames(1)
	var hint := String(overlay.hud.call(&"get_controls_text"))
	check(hint.contains("E — рывок") or hint.contains("E – рывок"), "§8н.4 the hint names the key bound: %s" % hint)
	await finish()
	settings.call(&"reset_controls")
	check(_same(settings.call(&"event_of", &"dash", false), dash_key) and _same(settings.call(&"event_of", &"interact", false), interact_key), "§8н.4 reset to the defaults")
	_no_file()
	return true


## 15б: the hints «E — …» name the key of the last device - after the pad its Y, after
## the keyboard E (the defaults).
func test_the_hints_by_the_last_device() -> bool:
	if not awaits_text(MARK, "rules 8n.15b: the hints by the device"):
		return true
	_own_file()
	_s().call(&"reset_controls")
	await start_main(19305)
	await physics_frames(2)
	await press_pad(JOY_BUTTON_DPAD_UP)
	await frames(3)
	var hint := String(overlay.hud.call(&"get_controls_text"))
	check(hint.contains("Y —") and not hint.contains("E —"), "§8н.15б after the pad the hint names Y for interact: %s" % hint)
	await press_key(KEY_W)
	await frames(3)
	hint = String(overlay.hud.call(&"get_controls_text"))
	check(hint.contains("E —") and not hint.contains("Y —"), "§8н.15б after the keyboard the hint names E: %s" % hint)
	await finish()
	_no_file()
	return true


static func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	return event


static func _mouse(button: int) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button as MouseButton
	return event


static func _pad(button: int) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button as JoyButton
	return event


static func _axis(axis: int) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis as JoyAxis
	event.axis_value = 1.0
	return event


## Two events the same key or button (a key by its physical or plain code).
static func _same(a: Variant, b: Variant) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var ka := a as InputEventKey
		var kb := b as InputEventKey
		var code_a := ka.physical_keycode if ka.physical_keycode != KEY_NONE else ka.keycode
		var code_b := kb.physical_keycode if kb.physical_keycode != KEY_NONE else kb.keycode
		return code_a == code_b
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		return (a as InputEventJoypadMotion).axis == (b as InputEventJoypadMotion).axis and signf((a as InputEventJoypadMotion).axis_value) == signf((b as InputEventJoypadMotion).axis_value)
	return false


## Accessibility on the knobs, the source `settings` (the base untouched): the shake
## times its percent; the glitches weak x0.5, off 0 (R-86); the hit-stop off; the flicker
## off.
func test_accessibility_on_the_knobs() -> bool:
	if not awaits_text(MARK, "rules 8n.4: accessibility"):
		return true
	var settings := _s()
	_own_file()
	var plain := {}
	for key: StringName in SHAKE_KEYS + [&"psychosis/screen_glitch", &"light/flicker", &"feel/hit_stop_scale"]:
		plain[key] = Tuning.f(key, -1.0)
		check(float(plain[key]) >= 0.0, "control: the knob %s known" % key)
	for percent: int in [100, 50, 0]:
		settings.call(&"set_shake", percent)
		for key: StringName in SHAKE_KEYS:
			check_near(Tuning.f(key, -1.0), float(plain[key]) * percent / 100.0, "§8н.4 the shake %d %%: %s" % [percent, key], 0.0001)
	var bases := {}
	for key: StringName in plain:
		bases[key] = Tuning.base(key, -1.0)
	settings.call(&"set_glitches", _const("GLITCH_WEAK"))
	check_near(Tuning.f(&"psychosis/screen_glitch", -1.0), float(plain[&"psychosis/screen_glitch"]) * 0.5, "§8н.4 (R-86) the glitches weak: x0.5", 0.0001)
	settings.call(&"set_glitches", _const("GLITCH_OFF"))
	check_near(Tuning.f(&"psychosis/screen_glitch", -1.0), 0.0, "§8н.4 the glitches off", 0.0001)
	settings.call(&"set_glitches", _const("GLITCH_FULL"))
	check_near(Tuning.f(&"psychosis/screen_glitch", -1.0), float(plain[&"psychosis/screen_glitch"]), "§8н.4 the glitches full: as the knob", 0.0001)
	settings.call(&"set_flicker", false)
	check_near(Tuning.f(&"light/flicker", -1.0), 0.0, "§8н.4 the flicker off", 0.0001)
	settings.call(&"set_hit_stop", false)
	check_near(Tuning.f(&"feel/hit_stop_scale", -1.0), 1.0, "§8н.4 the hit-stop off (time not slowed)", 0.0001)
	for key: StringName in bases:
		check_near(Tuning.base(key, -1.0), float(bases[key]), "§8н.4 the base of %s untouched (a source of its own)" % key, 0.0001)
	_no_file()
	for key: StringName in plain:
		check_near(Tuning.f(key, -1.0), float(plain[key]), "§8н.4 no file again: %s as before" % key, 0.0001)
	return true


## The flicker off in a room: a lit poster's tube never goes out in 30 s (on, it does).
func test_the_flicker_off_holds_the_lit_poster_steady() -> bool:
	if not awaits_text(MARK, "rules 8n.4: the flicker off"):
		return true
	var settings := _s()
	for flicker: bool in [true, false]:
		_own_file()
		settings.call(&"set_flicker", flicker)
		await start_main(19302, {&"creep/damage": 0.0, &"player/max_hp": 100000.0})
		await stage()
		var poster: Node = null
		for id: StringName in [&"kitchen_v2", &"gallery_v2", &"corridor_l", &"pillar_hall_v2"]:
			for dress_seed in 4:
				if poster != null:
					break
				var layout := RoomTemplates.make(id, false, null, dress_seed)
				layout.dress_seed = hash([13700, dress_seed, id])
				arena.build(layout)
				await physics_frames(2)
				for node in arena.find_children("*", "", true, false):
					var script := node.get_script() as Script
					if script != null and script.resource_path == "res://art/light_poster.gd" and not node.is_queued_for_deletion():
						poster = node
						break
		check(poster != null, "control: a lit poster")
		if poster != null:
			var stretches: Array = poster.get(&"stretches")
			var dead := int(poster.get(&"dead_stretch"))
			var outs := 0
			for t in 1800:
				await physics_frames(1)
				for i in stretches.size():
					if i != dead and float((stretches[i]["tube"] as ShaderMaterial).get_shader_parameter(&"lit")) < 0.5:
						outs += 1
						break
			if flicker:
				check(outs > 0, "control: the flicker on - the tube goes out in 30 s")
			else:
				check_eq(outs, 0, "§8н.4 the flicker off: the lit poster's tube steady (ticks out in 30 s)")
		await finish()
		_no_file()
	return true


## The hit-stop off in a fight: the time never slows on the punches that land.
func test_the_hit_stop_off_in_a_fight() -> bool:
	if not awaits_text(MARK, "rules 8n.4: the hit-stop off"):
		return true
	var settings := _s()
	for on: bool in [true, false]:
		_own_file()
		settings.call(&"set_hit_stop", on)
		await start_main(19303, {&"creep/damage": 0.0, &"creep/hp": 1000.0, &"player/max_hp": 100000.0})
		await stage()
		var at := player.global_position
		var creep := spawn(&"creep", at + Vector3.RIGHT * 1.2)
		aim(Vector3.RIGHT)
		await physics_frames(3)
		var slowest := 1.0
		for i in 6:
			Input.action_press(&"punch")
			for t in 8:
				await physics_frames(1)
				slowest = minf(slowest, Engine.time_scale)
			Input.action_release(&"punch")
			for t in 10:
				await physics_frames(1)
				slowest = minf(slowest, Engine.time_scale)
		check(not enemy_hits.is_empty(), "control: the punches landed")
		if on:
			check(slowest < 0.99, "control: the hit-stop on slows the time: %.2f" % slowest)
		else:
			check_near(slowest, 1.0, "§8н.4 the hit-stop off: the time never slowed", 0.001)
		if is_instance_valid(creep):
			creep.queue_free()
		await finish()
		_no_file()
	return true


## 15б: the playtest's record has the accessibility (shake, glitches, flicker, hit-stop)
## and the device in its header; the source `settings` not among the knobs changed.
func test_the_record_s_header_has_the_accessibility() -> bool:
	if not awaits_text(MARK, "rules 8n.15b: the record's header"):
		return true
	var settings := _s()
	_own_file()
	settings.call(&"set_shake", 40)
	settings.call(&"set_flicker", false)
	settings.call(&"set_glitches", _const("GLITCH_WEAK"))
	settings.call(&"set_hit_stop", false)
	await start_main(19306)
	var log := main.get(&"run_log") as RunLog
	log.directory = OS.get_user_data_dir().path_join("qa_logs_settings19_%d" % OS.get_process_id())
	log.flush()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(log.file_path()))
	var header: Dictionary = (data as Dictionary).get("header", {}) if data is Dictionary else {}
	# game-developer2's names: header.settings {shake, glitches, flicker, hit_stop}, input_device.
	var said: Dictionary = header.get("settings", {}) if header.get("settings") is Dictionary else {}
	check_near(float(said.get("shake", -1.0)), 40.0, "§8н.15б the record's header: the shake 40", 0.01)
	check_eq(String(said.get("glitches", "")), "weak", "§8н.15б the record's header: the glitches weak")
	check(said.has("flicker") and not bool(said["flicker"]), "§8н.15б the record's header: the flicker off: %s" % [said.get("flicker")])
	check(said.has("hit_stop") and not bool(said["hit_stop"]), "§8н.15б the record's header: the hit-stop off: %s" % [said.get("hit_stop")])
	check(["keyboard", "gamepad"].has(String(header.get("input_device", ""))), "§8н.15б the record's header: the input device: %s" % [header.get("input_device")])
	var changed: Array = header.get("tuning_changed", [])
	var from_settings := changed.filter(func(entry: Variant) -> bool: return entry is Dictionary and [&"camera/shake_max_offset", &"camera/shake_max_roll_deg", &"light/flicker", &"psychosis/screen_glitch", &"feel/hit_stop_scale"].has(StringName(String((entry as Dictionary).get("key", "")))))
	check(from_settings.is_empty(), "§8н.15б the settings' knobs not among tuning_changed: %s" % [from_settings])
	await finish()
	_no_file()
	return true


## Language: a list of «Русский» alone; the settings' sections.
func test_the_language_and_the_sections() -> bool:
	if not awaits_text(MARK, "rules 8n.4: the language"):
		return true
	if not awaits_text("func to_menu(", "rules 8n.4: the settings from the pause"):
		return true
	# 15б: ru by default and as the fallback (on an English Windows no keys instead of text).
	check_eq(String(ProjectSettings.get_setting("internationalization/locale/fallback", "")), "ru", "§8н.15б the fallback locale ru")
	await start_main(19304)
	check(TranslationServer.get_locale().begins_with("ru"), "§8н.15б the locale ru at the start: %s" % TranslationServer.get_locale())
	var pause := main.get_node(^"PauseOverlay")
	await press_key(KEY_ESCAPE)
	await click(pause.find_child("Settings", true, false) as Button)
	await frames(3)
	var shown := " | ".join(visible_texts(main))
	for section: String in ["Звук", "Экран", "Управление", "Доступность", "Язык"]:
		check(shown.contains(section), "§8н.4 the section «%s»" % section)
	var lists: Array = main.find_children("*", "OptionButton", true, false).filter(func(node: Node) -> bool:
		var list := node as OptionButton
		for i in list.item_count:
			if list.get_item_text(i) == "Русский":
				return true
		return false)
	check_eq(lists.size(), 1, "§8н.4 the language's list")
	if lists.size() == 1:
		check_eq((lists[0] as OptionButton).item_count, 1, "§8н.4 «Русский» alone for now")
	await press_key(KEY_ESCAPE)
	await press_key(KEY_ESCAPE)
	await finish()
	return true
