## Rules §8э (task 21, idea 13; D-070): every screen by the gamepad - one place
## for the focus and the keys' lines:
## - hover(): the mouse over a control takes the focus only when the last input
##   was the keyboard or the mouse (§8э.2: the mouse never steals it from the stick);
## - open(): the focus on a screen's first control as it opens (§8э.2), its frame
##   seen (SettingsScreen.style_button's «focus»);
## - keys(): a keys' line of the strings by the device of the last input (§8э.3:
##   its {accept} {back} {choose} {tab_left} {tab_right} {scrap} and the actions'
##   {interact}... the keyboard's keys or the gamepad's buttons; a line of the old
##   pair KEY / KEY_PAD - the pad's on a gamepad).
## A screen redraws its lines on Settings.device_changed.
class_name UiFocus
extends RefCounted


## `control` takes the focus as the mouse comes over it - when the last input
## was the keyboard or the mouse, never from the stick.
static func hover(control: Control) -> void:
	control.mouse_entered.connect(func() -> void:
		if not Settings.is_gamepad() and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE:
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


## `text` with its count when it has a «%d» (a pad's line of the old pair may not).
static func with_count(text: String, count: int) -> String:
	return text % count if text.contains("%d") else text


static func keys_for(key: StringName, gamepad: bool) -> String:
	var text := Strings.of(key)
	if gamepad and not text.contains("{"):
		# The old pair, till the line has its substitutions.
		var pad_key := StringName(String(key) + "_PAD")
		var pad_text := Strings.of(pad_key)
		if not pad_text.is_empty() and pad_text != String(pad_key):
			return pad_text
	return Settings.hint(text, gamepad)
