## The player's settings (rules §8н.4-5, task 19, autoload `Settings`): sound,
## screen, controls, accessibility, language and the mark of the flash warning,
## in user://settings.cfg - not tuning.cfg (the host's numbers), not meta.cfg (the
## save). Every change is put on at once and written.
##
## What changes the game's numbers lies on the knobs as modifiers of its own
## source SOURCE: the base values and F1 stay as they were and tuning.cfg never
## sees them. A value at its default adds nothing, so a clean user:// leaves the
## source empty.
##
## Headless (the tests, the gate's smoke and soak) reads and writes no file
## unless `path` is set (§8н.15б): every run on the machine shares one user://,
## and the author's settings are his. TestCase puts the defaults back before each
## test.
##
## The window (its mode, size, vsync, the frame cap) is put on by the game's
## start (Boot, apply_screen()) and by the settings' screen, not by this autoload:
## the team's frame scripts load their scenes in a window of their own. With no
## file the first start is full screen at the monitor's own size (§8н.15б).
##
## The controls (§8н.15б): the player's actions (REBINDABLE) have one key or
## mouse button and one gamepad button or trigger each - moving only its keys
## (the left stick stays), the pause none (Esc and Start stay), the aim none (the
## mouse and the right stick). rebind() puts a new one on, and the action that
## held it takes the old one (they change places); Esc, Enter, F1-F12 and
## Backspace are never the player's. key_name() and hint() name what an action
## has now, for the hints on the screen: "{interact} — подобрать" -> "E — подобрать".
##
## The slice build (export feature `slice`) has no host's keys: F1, F2-F4, F6 and
## Backspace lose their events at every load of the keys.
extends Node

## A value changed (its key, as in the file: &"audio/Music", &"access/shake").
signal changed(key: StringName)
## The keys of the actions changed (a rebind, the reset, a file read).
signal controls_changed

const SOURCE := &"settings"
const DEFAULT_PATH := "user://settings.cfg"

## Sound: the sliders' buses (AudioBuses), 0-100 %.
const BUSES: Array[StringName] = [AudioBuses.MASTER, AudioBuses.MUSIC, AudioBuses.SFX, AudioBuses.AMBIENCE, AudioBuses.UI]
## Screen: the window's modes - a window, the full screen (Godot's
## WINDOW_MODE_FULLSCREEN, not exclusive), a window of the chosen size with no frame.
const WINDOWED := 0
const FULLSCREEN := 1
const BORDERLESS := 2
## The window's sizes offered (those that fit the monitor).
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
## The frame caps offered; 0 none.
const FPS_CAPS: Array[int] = [30, 60, 120, 0]
## Accessibility: the screen's glitches at psychosis.
const GLITCH_FULL := 0
const GLITCH_WEAK := 1
const GLITCH_OFF := 2
## Weak glitches: rate and strength times this (§8н.15а, R-86).
const GLITCH_WEAK_SCALE := 0.5
## Rules §8яд (the author's task 25, section 10): the enemies' health bars -
## always (the default), after a hit (§8яд.5а: 3 s), off.
const BARS_ALWAYS := 0
const BARS_HURT := 1
const BARS_OFF := 2
## §8яд.5г (task 25, section 11): the size of the game's cursor (FightCursor).
const CURSOR_SMALL := 0
const CURSOR_MEDIUM := 1
const CURSOR_LARGE := 2
const CURSOR_SCRIPT := "res://ui/fight_cursor.gd"
## The languages offered (the strings table's columns that are filled).
const LOCALES: Array[String] = ["ru"]

## The knobs the accessibility settings lie on.
const SHAKE_KEYS: Array[StringName] = [&"camera/shake_max_offset", &"camera/shake_max_roll_deg"]
const FLICKER_KEY := &"light/flicker"
const GLITCH_KEY := &"psychosis/screen_glitch"
const HIT_STOP_KEY := &"feel/hit_stop_scale"

## The player's actions that may take other keys (§8н.4, §8н.15б): moving (its
## keys), the punch, the strong strike and shot, the dash, turning a chamber,
## interacting.
const REBINDABLE: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"punch", &"grab", &"dash", &"drum_click", &"interact",
	# Rules §8яа.3 (task 22): the ampoule - C, the pad's B; rebound as the others.
	&"ampoule",
]
## Moving's keys in the order of "WASD".
const MOVE_ORDER: Array[StringName] = [&"move_up", &"move_left", &"move_down", &"move_right"]
const AIM_ORDER: Array[StringName] = [&"aim_up", &"aim_left", &"aim_down", &"aim_right"]
## Actions whose gamepad side stays (the left stick moves).
const KEYS_ONLY: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]
## Keys never given to the player's actions (§8н.15б): the menus' and the host's.
const REFUSED_KEYS: Array[Key] = [
	KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_BACKSPACE,
	KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12,
]
## The host's actions: their keys are never given to the player's.
const RESERVED: Array[StringName] = [
	&"debug_toggle", &"session_drum", &"session_mode", &"session_peek", &"range_toggle", &"toggle_fullscreen",
]
## The player's actions that are not rebound and whose keys no rebound one takes (§8ящ.2,
## task 66: the shot's F and RB - the strike given RB would fire and strike at once).
const FIXED: Array[StringName] = [&"drum_fire"]
## The host's actions the slice build has no keys for (§8н.15б).
const SLICE_STRIPPED: Array[StringName] = [
	&"debug_toggle", &"session_drum", &"session_mode", &"session_peek", &"range_toggle", &"quit_game",
]
## The names hint() puts into "{name}": each the action of the same name, but
## "move" and "aim" (the four keys or the stick as one).
const HINT_ACTIONS: Array[StringName] = [
	&"punch", &"grab", &"dash", &"drum_fire", &"drum_click", &"drum_spin", &"interact", &"pause", &"ampoule",
]

const DEFAULTS: Dictionary[StringName, Variant] = {
	&"screen/mode": FULLSCREEN,
	&"screen/width": 1600,
	&"screen/height": 900,
	&"screen/vsync": true,
	&"screen/fps_cap": 0,
	&"access/shake": 100,
	&"access/flicker": true,
	&"access/glitches": GLITCH_FULL,
	&"access/hit_stop": true,
	&"access/health_bars": BARS_ALWAYS,
	&"access/cursor_size": CURSOR_MEDIUM,
	# The author's plan 26, А9: the first meeting's hints (FirstHints).
	&"access/hints": true,
	&"language/locale": "ru",
	&"boot/flash_seen": false,
	# Rules §8яс.17 (task 63.2): «Стиль забега» - a style's code (Styles), "" any.
	&"run/style": "",
}
const VOLUME_DEFAULT := 100
## The gamepad's buttons by SDL's index, named as on an Xbox pad (rules §9).
const PAD_BUTTONS: Array[String] = ["A", "B", "X", "Y", "Back", "Guide", "Start", "LS", "RS", "LB", "RB", "D↑", "D↓", "D←", "D→"]
const CONTROLS_SECTION := "controls"

## The file in use: "" is the default (user://settings.cfg with a window, none
## headless). A test sets its own and calls reload().
var path: String = ""

var _values: Dictionary[StringName, Variant] = {}
## Something differs from a clean start: a file read, a value set, a key bound.
var _touched: bool = false
## The device the player touched last: &"keyboard" (keys and the mouse) or
## &"gamepad" (the playtest log's header, §8н.15б).
var last_device: StringName = &"keyboard"
## Rules §8э.3 (task 21): the device of the last input changed - the screens
## redraw their keys' lines (UiFocus.keys).
signal device_changed(gamepad: bool)
## §8э.3: the screens' own substitutions - {accept} {back} {tab_left} {tab_right}
## {scrap} the actions' keys, {choose} the words of choosing by the device.
const SCREEN_ACTIONS: Dictionary[String, StringName] = {
	"accept": &"ui_accept", "back": &"ui_cancel", "tab_left": &"ui_tab_left", "tab_right": &"ui_tab_right", "scrap": &"ui_scrap",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reload()
	# §8яд.5г (task 25, section 11): the game's own cursor over every scene, with a
	# window (headless there is no mouse to draw; tests make their own).
	if DisplayServer.get_name() != "headless":
		_attach_cursor.call_deferred()


func _attach_cursor() -> void:
	var script := load(CURSOR_SCRIPT) as GDScript
	if script != null:
		script.call(&"attach", get_tree())


func _input(event: InputEvent) -> void:
	var was := last_device
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= 0.5):
		last_device = &"gamepad"
	elif event is InputEventKey or event is InputEventMouseButton:
		last_device = &"keyboard"
	if last_device != was:
		device_changed.emit(is_gamepad())


## §8э.3: the last input was the gamepad's.
func is_gamepad() -> bool:
	return last_device == &"gamepad"


## F11 anywhere: the window full screen and back (kept in the file).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		get_viewport().set_input_as_handled()
		toggle_fullscreen()


## The file read now: "" when there is none (headless with no path).
func file() -> String:
	if path != "":
		return path
	return "" if DisplayServer.get_name() == "headless" else DEFAULT_PATH


## True when the settings file exists (not the first start).
func has_file() -> bool:
	return file() != "" and FileAccess.file_exists(file())


## True when anything differs from a clean start (TestCase's question).
func is_touched() -> bool:
	return _touched or path != ""


## Reads the file (a missing one: every default) and puts everything on but the
## window (apply_screen()).
func reload() -> void:
	_values.clear()
	for bus in BUSES:
		_values[_volume_key(bus)] = VOLUME_DEFAULT
	for key: StringName in DEFAULTS:
		_values[key] = DEFAULTS[key]
	_load_keys()
	_touched = false
	# Rules §8ы (task 21): read through SaveFile - its copy when broken, the version.
	var source := file()
	var config := SaveFile.read(source) if source != "" else ConfigFile.new()
	if source != "" and SaveFile.status_of(source) != SaveFile.Status.NONE:
		_touched = true
		for key: StringName in _values.keys():
			var parts := String(key).split("/")
			if config.has_section_key(parts[0], parts[1]):
				_values[key] = _typed(config.get_value(parts[0], parts[1]), _values[key])
		if config.has_section(CONTROLS_SECTION):
			for action in REBINDABLE:
				for entry: Variant in config.get_value(CONTROLS_SECTION, String(action), []):
					var event := event_from(entry)
					# Task 66: a file of before may hold the shot's key on another - not taken.
					if event != null and not _is_fixed(event):
						_put_event(action, is_pad(event), event)
	_apply_all()
	controls_changed.emit()


## Every setting back to its default (the mark of the warning too) and written.
func reset_all() -> void:
	for bus in BUSES:
		_values[_volume_key(bus)] = VOLUME_DEFAULT
	for key: StringName in DEFAULTS:
		_values[key] = DEFAULTS[key]
	_load_keys()
	_apply_all()
	_save()
	controls_changed.emit()


func value(key: StringName) -> Variant:
	return _values.get(key)


# --- sound ----------------------------------------------------------------

## The slider of `bus` (0-100).
func volume(bus: StringName) -> int:
	return int(_values.get(_volume_key(bus), VOLUME_DEFAULT))


func set_volume(bus: StringName, percent: int) -> void:
	_store(_volume_key(bus), clampi(percent, 0, 100))
	_apply_volume(bus)


## The bus's level for a slider at `percent`: 0 % silence, 100 % as made, the
## way between on a curve in decibels (40·log10: half the slider -12 dB).
static func volume_db(percent: float) -> float:
	var share := clampf(percent / 100.0, 0.0, 1.0)
	return linear_to_db(share * share) if share > 0.0 else -80.0


func _apply_volume(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return
	var percent := volume(bus)
	AudioServer.set_bus_volume_db(index, volume_db(percent))
	AudioServer.set_bus_mute(index, percent <= 0)


# --- screen ---------------------------------------------------------------

func window_mode() -> int:
	return int(_values[&"screen/mode"])


func set_window_mode(mode: int) -> void:
	_store(&"screen/mode", clampi(mode, WINDOWED, BORDERLESS))
	apply_screen()


## F11: full screen from a window, a window from either full screen.
func toggle_fullscreen() -> void:
	set_window_mode(FULLSCREEN if window_mode() == WINDOWED else WINDOWED)


## The window's size in a window.
func resolution() -> Vector2i:
	return Vector2i(int(_values[&"screen/width"]), int(_values[&"screen/height"]))


func set_resolution(size: Vector2i) -> void:
	_store(&"screen/width", size.x)
	_store(&"screen/height", size.y)
	apply_screen()


## The sizes of RESOLUTIONS the monitor takes (the smallest always).
func resolutions() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var screen := DisplayServer.screen_get_size() if DisplayServer.get_name() != "headless" else Vector2i(1 << 20, 1 << 20)
	for size in RESOLUTIONS:
		if out.is_empty() or (size.x <= screen.x and size.y <= screen.y):
			out.append(size)
	return out


func vsync() -> bool:
	return bool(_values[&"screen/vsync"])


func set_vsync(on: bool) -> void:
	_store(&"screen/vsync", on)
	apply_screen()


## The frame cap (0 none).
func fps_cap() -> int:
	return int(_values[&"screen/fps_cap"])


func set_fps_cap(cap: int) -> void:
	_store(&"screen/fps_cap", maxi(cap, 0))
	apply_screen()


## Puts the window as the settings say (the game's start, every change of the
## screen's settings); headless only the frame cap.
func apply_screen() -> void:
	Engine.max_fps = fps_cap()
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync() else DisplayServer.VSYNC_DISABLED)
	match window_mode():
		FULLSCREEN:
			# Not exclusive (the lead, §8н.15б): a recording (OBS) and Alt+Tab keep
			# the picture - the monitor's whole screen, no frame.
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			# A window of the chosen size in the middle; BORDERLESS with no frame.
			if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, window_mode() == BORDERLESS)
			var size := resolution()
			var screen := DisplayServer.window_get_current_screen()
			var area := DisplayServer.screen_get_usable_rect(screen)
			size = Vector2i(mini(size.x, area.size.x), mini(size.y, area.size.y))
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_position(area.position + (area.size - size) / 2)


# --- accessibility ----------------------------------------------------------

## The camera's shake, 0-100 % of its amplitude.
func shake() -> int:
	return int(_values[&"access/shake"])


func set_shake(percent: int) -> void:
	_store(&"access/shake", clampi(percent, 0, 100))
	_apply_access()


## The neon's flicker: the lit posters, the LED boards, the hologram.
func flicker() -> bool:
	return bool(_values[&"access/flicker"])


func set_flicker(on: bool) -> void:
	_store(&"access/flicker", on)
	_apply_access()


## The screen's glitches at psychosis: GLITCH_FULL, GLITCH_WEAK, GLITCH_OFF.
func glitches() -> int:
	return int(_values[&"access/glitches"])


func set_glitches(level: int) -> void:
	_store(&"access/glitches", clampi(level, GLITCH_FULL, GLITCH_OFF))
	_apply_access()


func hit_stop() -> bool:
	return bool(_values[&"access/hit_stop"])


func set_hit_stop(on: bool) -> void:
	_store(&"access/hit_stop", on)
	_apply_access()


## §8яд: the enemies' health bars - BARS_ALWAYS, BARS_HURT, BARS_OFF
## (EnemyHealthBar reads it every frame).
func health_bars() -> int:
	return int(_values[&"access/health_bars"])


func set_health_bars(mode: int) -> void:
	_store(&"access/health_bars", clampi(mode, BARS_ALWAYS, BARS_OFF))


## §8яд.5г: the cursor's size - CURSOR_SMALL, CURSOR_MEDIUM (the default), CURSOR_LARGE
## (FightCursor reads it every frame).
func cursor_size() -> int:
	return int(_values.get(&"access/cursor_size", CURSOR_MEDIUM))


func set_cursor_size(size: int) -> void:
	_store(&"access/cursor_size", clampi(size, CURSOR_SMALL, CURSOR_LARGE))


## Rules §8яс.17 (task 63.2): the style of the coming runs (Styles.chosen() checks it), &"" any.
func run_style() -> StringName:
	return StringName(str(_values.get(&"run/style", "")))


func set_run_style(style: StringName) -> void:
	_store(&"run/style", String(style))


## Plan 26, А9: the first meeting's hints shown (FirstHints reads it every frame).
func hints() -> bool:
	return bool(_values.get(&"access/hints", true))


func set_hints(on: bool) -> void:
	_store(&"access/hints", on)


## The modifiers of SOURCE as the accessibility settings stand: none at the defaults.
func _apply_access() -> void:
	Tuning.remove_modifiers(SOURCE)
	if shake() < 100:
		for key in SHAKE_KEYS:
			Tuning.add_modifier(SOURCE, key, Tuning.Op.MUL, float(shake()) / 100.0)
	if not flicker():
		Tuning.add_modifier(SOURCE, FLICKER_KEY, Tuning.Op.SET, 0.0)
	if glitches() == GLITCH_WEAK:
		Tuning.add_modifier(SOURCE, GLITCH_KEY, Tuning.Op.MUL, GLITCH_WEAK_SCALE)
	elif glitches() == GLITCH_OFF:
		Tuning.add_modifier(SOURCE, GLITCH_KEY, Tuning.Op.SET, 0.0)
	if not hit_stop():
		# Time runs at its own pace through a hit-stop: none is felt.
		Tuning.add_modifier(SOURCE, HIT_STOP_KEY, Tuning.Op.SET, 1.0)


# --- language and the warning ---------------------------------------------

func locale() -> String:
	return String(_values[&"language/locale"])


func set_locale(code: String) -> void:
	_store(&"language/locale", code if LOCALES.has(code) else LOCALES[0])
	TranslationServer.set_locale(locale())


## The flash warning has been shown (§8н.5): not again at a start.
func flash_seen() -> bool:
	return bool(_values[&"boot/flash_seen"])


func set_flash_seen(seen: bool) -> void:
	_store(&"boot/flash_seen", seen)


# --- controls ---------------------------------------------------------------

## The action's key or mouse button (`gamepad` false) or its gamepad button or
## axis (true) now; null with none.
func event_of(action: StringName, gamepad: bool) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for event in InputMap.action_get_events(action):
		if is_pad(event) == gamepad and is_bindable_kind(event):
			return event
	return null


## The name of what the action has now ("E", "ЛКМ", "пробел", "Y", "RT"); "—"
## none. "move" and "aim": the four keys or the stick as one (move_name()).
func key_name(action: StringName, gamepad: bool) -> String:
	if action == &"move":
		return move_name(gamepad)
	if action == &"aim":
		return aim_name(gamepad)
	return event_name(event_of(action, gamepad))


## `text` with each "{name}" of HINT_ACTIONS, "{move}" and "{aim}" the key the
## action has now on a gamepad or not: "{interact} — подобрать" -> "E — подобрать".
func hint(text: String, gamepad: bool) -> String:
	if not text.contains("{"):
		return text
	var names := {"move": move_name(gamepad), "aim": aim_name(gamepad)}
	for action in HINT_ACTIONS:
		names[String(action)] = key_name(action, gamepad)
	# §8э.3: the screens' keys.
	for name: String in SCREEN_ACTIONS:
		names[name] = key_name(SCREEN_ACTIONS[name], gamepad)
	names["choose"] = _t(&"KEY_CHOOSE_PAD" if gamepad else &"KEY_CHOOSE")
	return text.format(names)


## Moving's four keys as one name: "WASD" when each is a letter, else the four
## by «/»; a gamepad's stick by its name when the four are its.
func move_name(gamepad: bool) -> String:
	return _four_name(MOVE_ORDER, gamepad)


## The aim: the mouse; on a gamepad its stick by name.
func aim_name(gamepad: bool) -> String:
	return _four_name(AIM_ORDER, true) if gamepad else _t(&"KEY_MOUSE")


func _four_name(order: Array[StringName], gamepad: bool) -> String:
	var names := PackedStringArray()
	var sides := PackedStringArray()
	for action: StringName in order:
		var event := event_of(action, gamepad)
		names.append(event_name(event))
		var motion := event as InputEventJoypadMotion
		sides.append("%d%s" % [motion.axis, "+" if motion.axis_value > 0.0 else "-"] if motion != null else "")
	if gamepad:
		if sides == PackedStringArray(["1-", "0-", "1+", "0+"]):
			return _t(&"KEY_PAD_LEFT_STICK")
		if sides == PackedStringArray(["3-", "2-", "3+", "2+"]):
			return _t(&"KEY_PAD_RIGHT_STICK")
		return "/".join(names)
	for name in names:
		if name.length() != 1:
			return "/".join(names)
	return "".join(names)


## Puts `event` on `action` (its column by its kind: a key or the mouse, or the
## gamepad's). The action that held it takes the action's old one: they change
## places. Returns that action; &"" when none gave it up or nothing changed (an
## action not the player's, a host's key, a kind of input that binds nothing).
func rebind(action: StringName, event: InputEvent) -> StringName:
	if not REBINDABLE.has(action) or not bindable(event):
		return &""
	var gamepad := is_pad(event)
	if gamepad and KEYS_ONLY.has(action):
		return &""
	var clean := clean_event(event)
	var old := event_of(action, gamepad)
	if old != null and same(old, clean):
		return &""
	var other := &""
	for candidate in REBINDABLE:
		if candidate == action:
			continue
		var held := event_of(candidate, gamepad)
		if held != null and same(held, clean):
			other = candidate
			break
	_put_event(action, gamepad, clean)
	if other != &"":
		_put_event(other, gamepad, old)
	_touched = true
	_save()
	controls_changed.emit()
	return other


## The project's keys again (InputMap.load_from_project_settings), written.
func reset_controls() -> void:
	_load_keys()
	_touched = true
	_save()
	controls_changed.emit()


## The project's keys; in the slice build and the build for people (task 49.P5)
## without the host's.
func _load_keys() -> void:
	InputMap.load_from_project_settings()
	if OS.has_feature("slice") or Tuning.public_build:
		strip_host_keys()


## The host's actions (SLICE_STRIPPED) lose their events: no F1, F2-F4, F6 or
## Backspace - the slice build's start (§8н.15б), the build for people's too.
## The next load of the keys (reload(), reset_controls()) brings them back
## outside those builds.
static func strip_host_keys() -> void:
	for action in SLICE_STRIPPED:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)


## True when `event` may be bound: a key, a mouse button (not the wheel), a
## gamepad button or a stick's or trigger's push - and not Esc, Enter, F1-F12,
## Backspace, a host's key or the shot's (FIXED: F, RB).
func bindable(event: InputEvent) -> bool:
	if event == null or not is_bindable_kind(event):
		return false
	if event is InputEventKey and REFUSED_KEYS.has(_key_code(event as InputEventKey)):
		return false
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		return false
	var motion := event as InputEventJoypadMotion
	if motion != null and absf(motion.axis_value) < 0.5:
		return false
	var clean := clean_event(event)
	for action in RESERVED:
		if not InputMap.has_action(action):
			continue
		for held in InputMap.action_get_events(action):
			if same(held, clean):
				return false
	return not _is_fixed(clean)


## `event` is a key of a FIXED action (the shot's F or RB).
static func _is_fixed(event: InputEvent) -> bool:
	for action in FIXED:
		if InputMap.has_action(action):
			for held in InputMap.action_get_events(action):
				if same(held, event):
					return true
	return false


static func is_bindable_kind(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventJoypadMotion


static func is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## `event` as the project keeps its keys: the physical key, the button, the axis
## and its side; any device, not pressed.
static func clean_event(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var key := InputEventKey.new()
		var source := event as InputEventKey
		key.physical_keycode = source.physical_keycode if source.physical_keycode != KEY_NONE else source.keycode
		return key
	if event is InputEventMouseButton:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = (event as InputEventMouseButton).button_index
		return mouse
	if event is InputEventJoypadButton:
		var button := InputEventJoypadButton.new()
		button.button_index = (event as InputEventJoypadButton).button_index
		return button
	if event is InputEventJoypadMotion:
		var motion := InputEventJoypadMotion.new()
		motion.axis = (event as InputEventJoypadMotion).axis
		motion.axis_value = signf((event as InputEventJoypadMotion).axis_value)
		return motion
	return null


## Two events of one key, button or axis side.
static func same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return _key_code(a as InputEventKey) == _key_code(b as InputEventKey)
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		var first := a as InputEventJoypadMotion
		var second := b as InputEventJoypadMotion
		return first.axis == second.axis and signf(first.axis_value) == signf(second.axis_value)
	return false


static func _key_code(key: InputEventKey) -> Key:
	return key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode


## An event's name for the player: the key as on a US keyboard (the game reads
## physical keys), the mouse's and the gamepad's buttons by their names.
static func event_name(event: InputEvent) -> String:
	if event is InputEventKey:
		var code := _key_code(event as InputEventKey)
		# §8э: a key with Shift (Shift+Tab, the tabs back).
		if (event as InputEventKey).shift_pressed and code != KEY_SHIFT:
			var plain := (event as InputEventKey).duplicate() as InputEventKey
			plain.shift_pressed = false
			return "Shift+" + event_name(plain)
		match code:
			KEY_SPACE:
				return _t(&"KEY_SPACE")
			KEY_ESCAPE:
				return "Esc"
			KEY_UP:
				return "↑"
			KEY_DOWN:
				return "↓"
			KEY_LEFT:
				return "←"
			KEY_RIGHT:
				return "→"
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return _t(&"KEY_MOUSE_LEFT")
			MOUSE_BUTTON_RIGHT:
				return _t(&"KEY_MOUSE_RIGHT")
			MOUSE_BUTTON_MIDDLE:
				return _t(&"KEY_MOUSE_MIDDLE")
		return _t(&"KEY_MOUSE_N") % int((event as InputEventMouseButton).button_index)
	if event is InputEventJoypadButton:
		var index := int((event as InputEventJoypadButton).button_index)
		return PAD_BUTTONS[index] if index >= 0 and index < PAD_BUTTONS.size() else "#%d" % index
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		var positive := motion.axis_value > 0.0
		match motion.axis:
			JOY_AXIS_LEFT_X:
				return _t(&"KEY_PAD_LEFT_STICK") + (" →" if positive else " ←")
			JOY_AXIS_LEFT_Y:
				return _t(&"KEY_PAD_LEFT_STICK") + (" ↓" if positive else " ↑")
			JOY_AXIS_RIGHT_X:
				return _t(&"KEY_PAD_RIGHT_STICK") + (" →" if positive else " ←")
			JOY_AXIS_RIGHT_Y:
				return _t(&"KEY_PAD_RIGHT_STICK") + (" ↓" if positive else " ↑")
			JOY_AXIS_TRIGGER_LEFT:
				return "LT"
			JOY_AXIS_TRIGGER_RIGHT:
				return "RT"
		return "axis %d" % int(motion.axis)
	return "—"


## An event as the file keeps it: {"key": code} / {"mouse": button} /
## {"button": index} / {"axis": axis, "side": ±1}.
static func event_to(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"key": int(_key_code(event as InputEventKey))}
	if event is InputEventMouseButton:
		return {"mouse": int((event as InputEventMouseButton).button_index)}
	if event is InputEventJoypadButton:
		return {"button": int((event as InputEventJoypadButton).button_index)}
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		return {"axis": int(motion.axis), "side": signf(motion.axis_value)}
	return {}


static func event_from(entry: Variant) -> InputEvent:
	if entry is not Dictionary:
		return null
	var data: Dictionary = entry
	if data.has("key"):
		var key := InputEventKey.new()
		key.physical_keycode = int(data["key"]) as Key
		return key
	if data.has("mouse"):
		var mouse := InputEventMouseButton.new()
		mouse.button_index = int(data["mouse"]) as MouseButton
		return mouse
	if data.has("button"):
		var button := InputEventJoypadButton.new()
		button.button_index = int(data["button"]) as JoyButton
		return button
	if data.has("axis"):
		var motion := InputEventJoypadMotion.new()
		motion.axis = int(data["axis"]) as JoyAxis
		motion.axis_value = 1.0 if float(data.get("side", 1.0)) > 0.0 else -1.0
		return motion
	return null


## The action's event of one column replaced by `event` (null: none left).
func _put_event(action: StringName, gamepad: bool, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	for held in InputMap.action_get_events(action):
		if is_pad(held) == gamepad and is_bindable_kind(held):
			InputMap.action_erase_event(action, held)
	if event != null:
		InputMap.action_add_event(action, event)


# --- the file ---------------------------------------------------------------

func _store(key: StringName, to: Variant) -> void:
	_touched = true
	if _values.get(key) == to:
		return
	_values[key] = to
	_save()
	changed.emit(key)


func _apply_all() -> void:
	AudioBuses.ensure()
	for bus in BUSES:
		_apply_volume(bus)
	_apply_access()
	# The cap is the engine's, not the window's: a test's own goes with the defaults.
	Engine.max_fps = fps_cap()
	TranslationServer.set_locale(locale())
	# The author's plan 26, А8: the strings stretched by the knob ui/strings_stretch.
	StringsStretch.apply_knob()


func _save() -> void:
	var target := file()
	if target == "":
		return
	var config := ConfigFile.new()
	for key: StringName in _values:
		var parts := String(key).split("/")
		config.set_value(parts[0], parts[1], _values[key])
	for action in REBINDABLE:
		var entries: Array = []
		for gamepad: bool in [false, true]:
			var event := event_of(action, gamepad)
			if event != null:
				entries.append(event_to(event))
		config.set_value(CONTROLS_SECTION, String(action), entries)
	# §8ы: a .tmp, one .bak, the version; a newer file never written over (its warning SaveFile's).
	var error := SaveFile.write(config, target)
	if error != OK and error != ERR_UNAUTHORIZED and error != ERR_BUSY:
		push_warning("Settings: cannot write %s (%s)" % [target, error_string(error)])


## The text of `key` in the language now.
static func _t(key: StringName) -> String:
	return String(TranslationServer.translate(key))


static func _volume_key(bus: StringName) -> StringName:
	return StringName("audio/" + String(bus))


## A value read from the file in the type of its default (the file is edited by hand).
static func _typed(raw: Variant, default: Variant) -> Variant:
	if default is bool:
		return bool(raw) if (raw is bool or raw is int or raw is float) else default
	if default is int:
		return int(raw) if (raw is int or raw is float) else default
	if default is String:
		return str(raw) if raw is String else default
	return raw
