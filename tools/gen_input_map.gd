# Writes the named input actions into game/project.godot.
# The input map is owned by the architect: change the tables below and re-run,
# do not edit the [input] section by hand. Bindings: rules, section 9
# (docs/features/drum-brawl/design.md); the list of actions: docs/ARCHITECTURE.md.
#
#   godot --headless --path game --script <abs path>/tools/gen_input_map.gd
extends SceneTree

# Every action of the game, in the order it is written. An action missing from
# all the tables below would be an action nobody can press: the run fails.
const ACTIONS: PackedStringArray = [
	"move_left", "move_right", "move_up", "move_down",
	"aim_left", "aim_right", "aim_up", "aim_down",
	"punch", "grab", "dash", "drum_fire", "drum_click", "drum_spin", "interact",
	"pause", "confirm", "debug_toggle", "session_drum", "session_mode", "session_peek",
	"quit_game", "toggle_fullscreen",
]

# Actions of the game before the drum-and-brawl prototype: removed from the file.
const RETIRED: PackedStringArray = [
	"melee", "shoot", "restart", "new_run", "choose_1", "choose_2", "choose_3", "show_plan",
]

const KEYS: Dictionary[String, Array] = {
	"move_left": [KEY_A],
	"move_right": [KEY_D],
	"move_up": [KEY_W],
	"move_down": [KEY_S],
	"dash": [KEY_SPACE],
	"drum_fire": [KEY_F],
	"drum_click": [KEY_Q],
	"drum_spin": [KEY_R],
	"interact": [KEY_E],
	"pause": [KEY_ESCAPE],
	"confirm": [KEY_ENTER, KEY_KP_ENTER],
	"debug_toggle": [KEY_F1],
	"session_drum": [KEY_F2],
	"session_mode": [KEY_F3],
	"session_peek": [KEY_F4],
	# Only the pause menu listens to it, and it only asks whether to leave. Not Q:
	# in the revolver mode Q is a drum key, pressed in a hurry.
	"quit_game": [KEY_BACKSPACE],
	"toggle_fullscreen": [KEY_F11],
}

const MOUSE_BUTTONS: Dictionary[String, MouseButton] = {
	"punch": MOUSE_BUTTON_LEFT,
	"grab": MOUSE_BUTTON_RIGHT,
}

const JOY_BUTTONS: Dictionary[String, JoyButton] = {
	"punch": JOY_BUTTON_X,
	"dash": JOY_BUTTON_A,
	"interact": JOY_BUTTON_Y,
	"drum_fire": JOY_BUTTON_RIGHT_SHOULDER,
	"drum_click": JOY_BUTTON_LEFT_SHOULDER,
	"pause": JOY_BUTTON_START,
	# A confirms on screens, as Enter does; in a fight it is the dash and nothing listens to confirm.
	"confirm": JOY_BUTTON_A,
}

# Godot's own interface actions: a focused button is pressed by ui_accept,
# ui_cancel takes a choice back. Written whole, so their default keys are
# listed again; the gamepad adds A and B (Godot's defaults have no gamepad).
# Action -> [keys (by keycode, as Godot's defaults), gamepad buttons].
const UI_ACTIONS: Dictionary[String, Array] = {
	"ui_accept": [[KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A]],
	"ui_cancel": [[KEY_ESCAPE], [JOY_BUTTON_B]],
}
const UI_DEADZONE := 0.5

# Action -> [axis, direction]: sticks and triggers.
const JOY_AXES: Dictionary[String, Array] = {
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	"move_down": [JOY_AXIS_LEFT_Y, 1.0],
	"aim_left": [JOY_AXIS_RIGHT_X, -1.0],
	"aim_right": [JOY_AXIS_RIGHT_X, 1.0],
	"aim_up": [JOY_AXIS_RIGHT_Y, -1.0],
	"aim_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"grab": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"drum_spin": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}

const STICK_DEADZONE := 0.2
# A trigger is a button here: it counts as pressed from half of its travel.
const TRIGGER_DEADZONE := 0.5
const TRIGGER_AXES: Array[JoyAxis] = [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]


func _initialize() -> void:
	for action in RETIRED:
		if ProjectSettings.has_setting("input/" + action):
			ProjectSettings.set_setting("input/" + action, null)
	for action in ACTIONS:
		var events: Array = []
		var deadzone := STICK_DEADZONE
		for keycode: Key in KEYS.get(action, []):
			var key := InputEventKey.new()
			key.physical_keycode = keycode
			events.append(key)
		if MOUSE_BUTTONS.has(action):
			var button := InputEventMouseButton.new()
			button.button_index = MOUSE_BUTTONS[action]
			events.append(button)
		if JOY_BUTTONS.has(action):
			var joy_button := InputEventJoypadButton.new()
			joy_button.button_index = JOY_BUTTONS[action]
			events.append(joy_button)
		if JOY_AXES.has(action):
			var row: Array = JOY_AXES[action]
			var motion := InputEventJoypadMotion.new()
			motion.axis = row[0]
			motion.axis_value = row[1]
			events.append(motion)
			if TRIGGER_AXES.has(motion.axis):
				deadzone = TRIGGER_DEADZONE
		if events.is_empty():
			push_error("action `%s` has no binding" % action)
			quit(1)
			return
		for event: InputEvent in events:
			event.device = -1  # all devices, same as the editor's Input Map dialog writes
		ProjectSettings.set_setting("input/" + action, {"deadzone": deadzone, "events": events})
	for action: String in UI_ACTIONS:
		var row: Array = UI_ACTIONS[action]
		var events: Array = []
		for keycode: Key in row[0]:
			var key := InputEventKey.new()
			key.keycode = keycode
			events.append(key)
		for button: JoyButton in row[1]:
			var joy_button := InputEventJoypadButton.new()
			joy_button.button_index = button
			events.append(joy_button)
		for event: InputEvent in events:
			event.device = -1
		ProjectSettings.set_setting("input/" + action, {"deadzone": UI_DEADZONE, "events": events})
	var err := ProjectSettings.save()
	if err != OK:
		push_error("could not save project.godot: %s" % error_string(err))
		quit(1)
		return
	print("input map written: %d actions and %d interface actions" % [ACTIONS.size(), UI_ACTIONS.size()])
	quit(0)
