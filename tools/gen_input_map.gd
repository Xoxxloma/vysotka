# Writes the named input actions into game/project.godot.
# The input map is owned by the architect: change the tables below and re-run,
# do not edit the [input] section by hand.
#
#   godot --headless --path game --script <abs path>/tools/gen_input_map.gd
extends SceneTree

const KEY_ACTIONS: Dictionary[String, Key] = {
	"move_left": KEY_A,
	"move_right": KEY_D,
	"move_up": KEY_W,
	"move_down": KEY_S,
	"dash": KEY_SPACE,
	"restart": KEY_R,
	"pause": KEY_ESCAPE,
	"debug_toggle": KEY_F1,
	"choose_1": KEY_1,
	"choose_2": KEY_2,
	"choose_3": KEY_3,
	"new_run": KEY_N,
	"quit_game": KEY_Q,
	"toggle_fullscreen": KEY_F11,
}

const MOUSE_ACTIONS: Dictionary[String, MouseButton] = {
	"melee": MOUSE_BUTTON_LEFT,
	"shoot": MOUSE_BUTTON_RIGHT,
}


func _initialize() -> void:
	for action: String in KEY_ACTIONS:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_ACTIONS[action]
		_store(action, key)
	for action: String in MOUSE_ACTIONS:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_ACTIONS[action]
		_store(action, button)
	var err := ProjectSettings.save()
	if err != OK:
		push_error("could not save project.godot: %s" % error_string(err))
		quit(1)
		return
	print("input map written: %d actions" % (KEY_ACTIONS.size() + MOUSE_ACTIONS.size()))
	quit(0)


func _store(action: String, event: InputEvent) -> void:
	event.device = -1  # all devices, same as the editor's Input Map dialog writes
	ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": [event]})
