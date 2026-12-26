## Gamepad navigation for every screen (§8э): one place for the focus and the key hint lines - hover() (the
## mouse never steals focus from the stick, §8э.2), open() (focus on a screen's first control, §8э.2) and keys()
## (hint strings by the device of the last input, §8э.3). Screens redraw hints on Settings.device_changed.
class_name UiFocus
extends RefCounted


## `control` takes the focus as the mouse comes over it - when the last input
## was the keyboard or the mouse, never from the stick.
static func hover(control: Control) -> void:
	control.mouse_entered.connect(func() -> void:
		if not Settings.is_gamepad() and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE:
			control.grab_focus())


## As hover(), for a control in a list that scrolls: taken only by the mouse's own move. The list scrolled to the
## keys' or the stick's focus brings another control under a mouse that lies still, and that one takes nothing.
static func hover_moved(control: Control) -> void:
	control.gui_input.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null and not motion.relative.is_zero_approx() and not Settings.is_gamepad() and not control.has_focus():
			control.grab_focus())


## The first control under `root` the focus may take (seen, enabled), in the
## tree's order; null none.
static func first(root: Node) -> Control:
	if root == null:
		return null
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree() and not (control is BaseButton and (control as BaseButton).disabled):
			return control
	return null


## The focus on the first control of `root` (a screen opening); that control, or null.
static func open(root: Node) -> Control:
	var control := first(root)
	if control != null:
		control.grab_focus()
	return control


## A keys' line `key` of the strings by the device of the last input.
static func keys(key: StringName) -> String:
	return keys_for(key, Settings.is_gamepad())


## The parts of a keys' line in a row, the empty ones out: wider apart on a gamepad's.
static func in_row(parts: PackedStringArray) -> String:
	var said := Array(parts).filter(func(part: String) -> bool: return not part.is_empty())
	return ("   ·   " if Settings.is_gamepad() else "  ·  ").join(PackedStringArray(said))


## `text` with its count when it has a «%d» (a KEY_PAD line may not).
static func with_count(text: String, count: int) -> String:
	return text % count if text.contains("%d") else text


static func keys_for(key: StringName, gamepad: bool) -> String:
	var text := Strings.of(key)
	if gamepad:
		# The KEY / KEY_PAD pair, where the keys' names alone do not make the pad's line.
		var pad_key := StringName(String(key) + "_PAD")
		var pad_text := Strings.of(pad_key)
		if not pad_text.is_empty() and pad_text != String(pad_key):
			text = pad_text
	return Settings.hint(text, gamepad)
