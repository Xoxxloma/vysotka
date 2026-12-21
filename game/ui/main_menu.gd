## The main menu (rules §8н.2, task 19): Продолжить · Новая игра · Настройки ·
## Выход over the key art (task 47.8: Boot's MenuBackdrop, alive), «ВЫСОТКА» on
## top (the LED board under it gone: the author found it garish). In the pause's
## inks (PauseOverlay: cream words, the muted ochre's focus, no white), a soft
## shade under the buttons (they read over the art).
##
## «Продолжить» only with a save (MetaStore.has_progress()); «Новая игра» with a
## save asks first («Начать заново? …») and wipes it (MetaStore.new_game()), the
## settings kept; both lead into the game (play_requested: Boot loads main.tscn,
## the run starts in the basement). Mouse, keyboard (↑/↓, W/S, Enter) and
## gamepad (the stick, A; B takes the question back).
## Task 86: «Открыть всё» in the top left corner only with `meta/test_unlock_all` 1 (the
## author's test build; run/meta_unlock.gd lays everything the meta gives; not one of
## buttons(): the column keeps its room over the keys' line), its note under the buttons.
class_name MainMenu
extends CanvasLayer

## Into the game (the save as it is now: kept, or wiped by «Новая игра»).
signal play_requested
signal settings_requested
signal quit_requested

const GROUP := &"main_menu"
const TITLE_SIZE := 120
## The name's top and the buttons' column (base 1600 x 900): the key art's city
## between them (task 47.8; the LED board stood there before).
const TITLE_TOP := 96.0
const BUTTONS_TOP := 470.0
const BUTTON_SIZE := Vector2(420.0, 56.0)
## Rules §8ы.2-3: the save's lines and how high over the bottom they stand.
const SAVE_RESTORED := &"SAVE_RESTORED"
const SAVE_NEWER := &"SAVE_NEWER"
const NOTE_MARGIN := 64.0
## Task 47.8: the shade under the buttons - its box (base px) over BUTTONS_TOP, its dark.
const SHADE_SIZE := Vector2(980.0, 520.0)
const SHADE_ABOVE := 70.0
const SHADE := Color(0.0, 0.0, 0.02, 0.62)
## §8яс.17 (task 63.2): «Стиль забега» in the top right corner (not one of buttons()).
const RunStyleButton := preload("res://ui/run_style_button.gd")
const STYLE_MARGIN := 24.0
## Task 86: the test build's «Открыть всё» and its note.
const MetaUnlock := preload("res://run/meta_unlock.gd")
const UNLOCK_DONE := &"MENU_UNLOCK_DONE"

var _root: Control
var _list: VBoxContainer
var _question: VBoxContainer
var _keys: Label
var _gamepad: bool = false
## Rules §8ы.2-3 (task 21): the save's line under the buttons and its key.
var _note: Label
var _note_key: StringName = &""
var _style: RunStyleButton
var _unlock: Button


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "MainMenu"
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_unlock = _unlock_corner()
	show_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _root != null:
		_retext()


func _input(event: InputEvent) -> void:
	if not is_shown():
		return
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_keys.text = UiFocus.keys_for(&"MENU_KEYS", _gamepad)
	if is_confirming() and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		cancel_new_game()
		return
	var key := event as InputEventKey
	if key != null and key.pressed and (key.physical_keycode == KEY_W or key.physical_keycode == KEY_S):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null:
			var next := focused.find_valid_focus_neighbor(SIDE_TOP if key.physical_keycode == KEY_W else SIDE_BOTTOM)
			if next != null:
				next.grab_focus()


## Shows the menu as the save is now («Продолжить» or not), focus on the first.
func show_menu() -> void:
	visible = true
	_root.visible = true
	_show_question(false)
	(_list.get_node(^"Continue") as Button).visible = can_continue()
	# Task 27 §3: the intro again, while there is one to play.
	(_list.get_node(^"Intro") as Button).visible = StoryDirector.intro_playable()
	_unlock.visible = MetaUnlock.shown()
	var done := _root.get_node_or_null(^"Done") as Label
	if done != null:
		done.visible = MetaStore.ending() == MetaStore.ENDING_WAKE
	_show_save_note()
	_style.refresh()
	var first := buttons()
	if not first.is_empty():
		first[0].grab_focus()


## Rules §8ы.2-3: the save of a newer version (each time while so), else the
## save restored from its copy (once); none, nothing.
func _show_save_note() -> void:
	if SaveFile.is_newer(MetaStore.file()) or SaveFile.is_newer(Settings.file()):
		_note_key = SAVE_NEWER
	elif SaveFile.take_restored():
		_note_key = SAVE_RESTORED
	elif MetaUnlock.shown() and MetaUnlock.is_done():
		_note_key = UNLOCK_DONE
	else:
		_note_key = &""
	_place_note()


func _place_note() -> void:
	_note.text = tr(_note_key) if _note_key != &"" else ""
	_note.visible = _note_key != &""
	# A label never shrinks below its old text: sized and centred again.
	_note.reset_size()
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, NOTE_MARGIN)


## The save's line shown now ("" none).
func save_note() -> String:
	return _note.text if _note != null and _note.visible else ""


func hide_menu() -> void:
	_root.visible = false


func is_shown() -> bool:
	return _root != null and _root.visible


## There is a save to go on with (§8н.2) - not after «очнуться» (§8х.10: the
## game ended, only «Новая игра»).
func can_continue() -> bool:
	return MetaStore.has_progress() and MetaStore.ending() != MetaStore.ENDING_WAKE


## Rules §8х.5: «Пройдено» under the title after «очнуться».
func is_done_shown() -> bool:
	var done := _root.get_node_or_null(^"Done") as Label if _root != null else null
	return done != null and done.visible


## The «Стиль забега» button (§8яс.17; tests).
func run_style_button() -> Button:
	return _style


## Task 86: the test build's «Открыть всё» (tests).
func unlock_button() -> Button:
	return _unlock


## The buttons shown, in order (of "Continue", "NewGame", "Intro", "Settings", "Quit").
func buttons() -> Array[Button]:
	var out: Array[Button] = []
	for button: Button in _list.get_children():
		if button.visible:
			out.append(button)
	return out


func press_continue() -> void:
	if is_shown() and can_continue():
		play_requested.emit()


## «Новая игра»: with a save the question first (§8х.10: after «очнуться» too -
## the game done, its save still there), without one straight in.
func press_new_game() -> void:
	if not is_shown():
		return
	if MetaStore.has_progress():
		_show_question(true)
		return
	MetaStore.new_game()
	play_requested.emit()


## Task 86: «Открыть всё» (only with `meta/test_unlock_all` 1) - everything the meta
## gives laid in the save as it is (after «Новая игра» or on any save); the menu as
## the save is now (its «Продолжить»), the note under the buttons.
func press_unlock_all() -> void:
	if not is_shown() or not MetaUnlock.shown() or is_confirming():
		return
	MetaUnlock.apply()
	show_menu()
	# The focus on «Продолжить» (show_menu): the next press goes into the game.
	_note_key = UNLOCK_DONE
	_place_note()


## The test build's note is shown (task 86).
func unlock_note_shown() -> bool:
	return _note != null and _note.visible and _note_key == UNLOCK_DONE


func is_confirming() -> bool:
	return is_shown() and _question.visible


## The answer is yes: the save wiped (the settings kept), into the game.
func confirm_new_game() -> void:
	if not is_confirming():
		return
	MetaStore.new_game()
	_show_question(false)
	play_requested.emit()


func cancel_new_game() -> void:
	if not is_confirming():
		return
	_show_question(false)
	(_list.get_node(^"NewGame") as Button).grab_focus()


## Task 27 §3: «Вступление» - the intro comic again over the menu (its own
## ComicPlayer: no game under it), the menu back after it.
var intro: ComicPlayer


func press_intro() -> void:
	if not is_shown() or not StoryDirector.intro_playable() or (intro != null and is_instance_valid(intro)):
		return
	var book := ComicBook.load_id(StoryDirector.intro_id())
	if book == null or book.pages.is_empty():
		return
	intro = ComicPlayer.new()
	intro.name = "Intro"
	add_child(intro)
	intro.cover(book.fade_color)
	await intro.play(book)
	if is_instance_valid(intro):
		intro.queue_free()
	intro = null
	var first := buttons()
	if not first.is_empty() and is_inside_tree():
		(_list.get_node(^"Intro") as Button).grab_focus()


func press_settings() -> void:
	if is_shown():
		settings_requested.emit()


func press_quit() -> void:
	if is_shown():
		quit_requested.emit()


func _show_question(shown: bool) -> void:
	_question.visible = shown
	_list.visible = not shown
	if shown:
		(_question.get_node(^"Answers/No") as Button).grab_focus()


func _retext() -> void:
	(_root.get_node(^"Title") as Label).text = tr(&"MENU_TITLE")
	(_root.get_node(^"Done") as Label).text = tr(&"MENU_DONE")
	for pair: Array in [["Continue", &"MENU_CONTINUE"], ["NewGame", &"MENU_NEW_GAME"], ["Intro", &"MENU_INTRO"], ["Settings", &"MENU_SETTINGS"], ["Quit", &"MENU_QUIT"]]:
		(_list.get_node(NodePath(pair[0])) as Button).text = tr(pair[1])
	if _unlock != null:
		_unlock.text = tr(&"MENU_UNLOCK_ALL")
	(_question.get_node(^"Ask") as Label).text = tr(&"MENU_NEW_GAME_ASK")
	(_question.get_node(^"Answers/Yes") as Button).text = tr(&"MENU_NEW_GAME_YES")
	(_question.get_node(^"Answers/No") as Button).text = tr(&"MENU_NEW_GAME_NO")
	_keys.text = UiFocus.keys_for(&"MENU_KEYS", _gamepad)
	if _note != null and _note_key != &"":
		_place_note()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.add_child(_shade())
	var title := UiStyle.label("", TITLE_SIZE, PauseOverlay.PAPER)
	title.name = "Title"
	title.add_theme_constant_override(&"outline_size", 0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.offset_top = TITLE_TOP
	_root.add_child(title)
	# Rules §8х.5: «Пройдено», small, under the title after «очнуться».
	var done := UiStyle.label(tr(&"MENU_DONE"), UiStyle.FONT_BODY, PauseOverlay.PAPER)
	done.name = "Done"
	done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	done.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	done.grow_horizontal = Control.GROW_DIRECTION_BOTH
	done.offset_top = TITLE_TOP + TITLE_SIZE * 1.25
	done.visible = false
	_root.add_child(done)
	_list = VBoxContainer.new()
	_list.name = "Buttons"
	_list.add_theme_constant_override(&"separation", 10)
	_list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_list.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_list.offset_top = BUTTONS_TOP
	_list.offset_left = -BUTTON_SIZE.x * 0.5
	_list.offset_right = BUTTON_SIZE.x * 0.5
	_root.add_child(_list)
	for pair: Array in [["Continue", press_continue], ["NewGame", press_new_game], ["Intro", press_intro], ["Settings", press_settings], ["Quit", press_quit]]:
		_list.add_child(_button(pair[0], pair[1]))
	_question = VBoxContainer.new()
	_question.name = "Question"
	_question.add_theme_constant_override(&"separation", 24)
	_question.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_question.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_question.offset_top = BUTTONS_TOP
	_question.visible = false
	_root.add_child(_question)
	var ask := UiStyle.label("", UiStyle.FONT_HEADING, PauseOverlay.PAPER)
	ask.name = "Ask"
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question.add_child(ask)
	var answers := HBoxContainer.new()
	answers.name = "Answers"
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	answers.add_theme_constant_override(&"separation", 28)
	_question.add_child(answers)
	var yes := _button("Yes", confirm_new_game)
	var no := _button("No", cancel_new_game)
	answers.add_child(yes)
	answers.add_child(no)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, PauseOverlay.PAPER_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.offset_bottom = -24.0
	_root.add_child(_keys)
	_note = UiStyle.label("", UiStyle.FONT_SMALL, PauseOverlay.PAPER_DIM)
	_note.name = "SaveNote"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_note.visible = false
	_root.add_child(_note)
	_style = RunStyleButton.new()
	PauseOverlay.style_button(_style, UiStyle.FONT_BODY)
	_style.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_style.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_style.offset_left = -STYLE_MARGIN
	_style.offset_right = -STYLE_MARGIN
	_style.offset_top = STYLE_MARGIN
	_root.add_child(_style)
	_retext()


## Task 86: «Открыть всё» in the top left corner (as «Стиль забега» in the right), hidden.
func _unlock_corner() -> Button:
	var button := _button("UnlockAll", press_unlock_all)
	button.text = tr(&"MENU_UNLOCK_ALL")
	PauseOverlay.style_button(button, UiStyle.FONT_BODY)
	button.custom_minimum_size = Vector2.ZERO
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	button.offset_left = STYLE_MARGIN
	button.offset_top = STYLE_MARGIN
	button.visible = false
	_root.add_child(button)
	return button


## Task 47.8: a soft dark under the buttons (a radial fade), the art round it.
func _shade() -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, SHADE)
	gradient.set_color(1, Color(SHADE, 0.0))
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	var shade := TextureRect.new()
	shade.name = "Shade"
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	shade.offset_left = -SHADE_SIZE.x * 0.5
	shade.offset_right = SHADE_SIZE.x * 0.5
	shade.offset_top = BUTTONS_TOP - SHADE_ABOVE
	shade.offset_bottom = BUTTONS_TOP - SHADE_ABOVE + SHADE_SIZE.y
	return shade


func _button(node_name: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = BUTTON_SIZE
	PauseOverlay.style_button(button, UiStyle.FONT_HEADING)
	button.pressed.connect(action)
	# Task 47.7b (No. 84): its moves and its presses heard.
	button.pressed.connect(func() -> void: Events.sfx.emit(&"menu_ok", Vector3.INF))
	button.focus_entered.connect(func() -> void: Events.sfx.emit(&"menu_move", Vector3.INF))
	# Rules §8э.2: the mouse never steals the focus from the stick.
	UiFocus.hover(button)
	return button
