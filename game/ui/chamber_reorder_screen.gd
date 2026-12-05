## «Перестановка» (rules §8м.3, task 18, the engineer's lasting purchase): in a
## rest room E shows the drum's circle, large, as the choice of a chamber does
## (ChamberChoiceScreen: the frames by kind, the number and the short name of
## each). The player picks a chamber, then a second - they trade what they hold;
## as many times as he likes. The cursed chamber stays where it is and is not
## picked (dimmed); the hammer stays where it is (its mark outside the circle) -
## what comes under it fires next. The game stands still (the tree paused, put
## back as found).
##
## Keys: 1-7 (the top row or the numpad) a chamber at once; the arrows, a
## gamepad's cross or stick move the cursor round the circle; Enter or A picks
## the chamber under it; a click picks one; Esc, B or Start - the mark off, with
## none the screen shut; Space does nothing (the dash by reflex).
##
## It knows no director: open() is given the drum and a call that swaps two
## chambers (RunDirector.reorder_chambers); closed() tells its owner it shut.
class_name ChamberReorderScreen
extends Control

## Shut (Esc, B, Start, or close()).
signal closed

const GROUP := &"chamber_reorder"
const TITLE := "ПЕРЕСТАНОВКА"
const SUBTITLE := "Выберите камору, потом вторую — они поменяются местами."
const NOTE := "Проклятая камора и курок — на месте: что встанет под курок, выстрелит следующим."
const KEYS := "1–%d или стрелки — камора   ·   Enter — выбрать   ·   Esc — готово"
const KEYS_PICKED := "1–%d или стрелки — камора   ·   Enter — поменять   ·   Esc — снять выбор"
const KEYS_PAD := "стик — камора   ·   A — выбрать   ·   B — готово"
const KEYS_PICKED_PAD := "стик — камора   ·   A — поменять   ·   B — снять выбор"
const HAMMER_TEXT := "курок"
const CIRCLE_RADIUS := ChamberChoiceScreen.CIRCLE_RADIUS
const CHAMBER_RADIUS := ChamberChoiceScreen.CHAMBER_RADIUS
const NAME_FONT := ChamberChoiceScreen.NAME_FONT
const NAME_GAP := ChamberChoiceScreen.NAME_GAP
const CHAMBER_KEYS := ChamberChoiceScreen.CHAMBER_KEYS
const CHAMBER_PAD_KEYS := ChamberChoiceScreen.CHAMBER_PAD_KEYS
const COLOR_EMPTY := ChamberChoiceScreen.COLOR_EMPTY
const COLOR_DIM := Color(0.0, 0.0, 0.0, 0.55)
## The cursor's ring: white, as the choice of a chamber rings what may be chosen.
const COLOR_CURSOR := Color(1.0, 1.0, 1.0)
## The chamber picked first: the ochre of our own (the purchase is the engineer's).
const COLOR_PICKED := Palette.ALLY
const COLOR_HAMMER := Color(1.0, 1.0, 1.0)
const HAMMER_SIZE := 16.0

var _drum: Drum
var _swap: Callable
var _cursor: int = -1
var _picked: int = -1
var _frozen_before: bool = false
var _gamepad: bool = false
var _circle: Circle
var _keys: Label
var _names: Array[Label] = []


## The circle itself, drawn: the frames, the cursor, the mark, the hammer.
class Circle:
	extends Control

	var screen: ChamberReorderScreen

	func _draw() -> void:
		screen.draw_circle_on(self)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var chamber := screen.chamber_at(click.position)
			if chamber >= 0:
				accept_event()
				screen.pick(chamber)


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "ChamberReorderScreen"
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_refresh_keys()
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	var key := event as InputEventKey
	if key != null and key.physical_keycode == KEY_SPACE:
		# Space is the dash, pressed by reflex, and Godot's ui_accept.
		get_viewport().set_input_as_handled()
		return
	if key != null and key.pressed and not key.echo:
		var index := CHAMBER_KEYS.find(key.physical_keycode)
		if index < 0:
			index = CHAMBER_PAD_KEYS.find(key.physical_keycode)
		if index >= 0:
			get_viewport().set_input_as_handled()
			if _drum != null and index < _drum.chamber_count():
				pick(index)
			return
		# W/A back round the circle, S/D on (the arrows and the cross below).
		if key.physical_keycode == KEY_W or key.physical_keycode == KEY_A:
			get_viewport().set_input_as_handled()
			_step_cursor(-1)
			return
		if key.physical_keycode == KEY_S or key.physical_keycode == KEY_D:
			get_viewport().set_input_as_handled()
			_step_cursor(1)
			return
	if event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_down"):
		get_viewport().set_input_as_handled()
		_step_cursor(1)
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_up"):
		get_viewport().set_input_as_handled()
		_step_cursor(-1)
	elif event.is_action_pressed(&"ui_accept") and _cursor >= 0:
		get_viewport().set_input_as_handled()
		pick(_cursor)


## Shows `drum`'s circle; `swap` is called with two chambers (0-based) to trade
## them and says whether it did (RunDirector.reorder_chambers).
func open(drum: Drum, swap: Callable) -> void:
	if not visible:
		_frozen_before = get_tree().paused
	_drum = drum
	_swap = swap
	_picked = -1
	_cursor = -1
	for chamber in _drum.chamber_count():
		if can_pick(chamber):
			_cursor = chamber
			break
	visible = true
	get_tree().paused = true
	refresh()


## Rereads the drum: the names, the frames, the keys.
func refresh() -> void:
	if _drum == null:
		return
	for chamber in _names.size():
		var label := _names[chamber]
		label.visible = chamber < _drum.chamber_count()
		if label.visible:
			label.text = name_of(chamber)
			label.add_theme_color_override(&"font_color", UiStyle.COLOR_TEXT if can_pick(chamber) else UiStyle.COLOR_TEXT_DIM)
	_refresh_keys()
	_layout_names()
	_circle.queue_redraw()


## Shuts the screen: closed() (the owner settles the hammer, §8м.3).
func close() -> void:
	if not visible:
		return
	visible = false
	_picked = -1
	_drum = null
	_swap = Callable()
	get_tree().paused = _frozen_before
	_frozen_before = false
	closed.emit()


## Esc: the mark off; with none, the screen shut.
func back() -> void:
	if not visible:
		return
	if _picked >= 0:
		_picked = -1
		refresh()
	else:
		close()


func is_open() -> bool:
	return visible


## The chamber picked first (0-based), -1 with none.
func picked() -> int:
	return _picked


## The chamber under the cursor (0-based), -1 with none.
func cursor() -> int:
	return _cursor


## True when `chamber` may be picked: in the drum, not the cursed one.
func can_pick(chamber: int) -> bool:
	return _drum != null and _drum.can_reorder(chamber)


## What a key, a click or Enter on `chamber` does: the first marks it, a second
## one trades places with it (the owner's swap), the same one again takes the
## mark off. False when nothing happened (closed, the cursed chamber, the swap refused).
func pick(chamber: int) -> bool:
	if not visible or not can_pick(chamber):
		return false
	_cursor = chamber
	if _picked < 0:
		_picked = chamber
		refresh()
		return true
	if _picked == chamber:
		_picked = -1
		refresh()
		return true
	var first := _picked
	_picked = -1
	var done := _swap.is_valid() and bool(_swap.call(first, chamber))
	refresh()
	return done


## The number and the short name a chamber shows: «3 · Импульс», «7 · проклятая».
func name_of(chamber: int) -> String:
	if _drum == null:
		return ""
	var what := "пусто"
	if chamber == _drum.black_chamber():
		what = "запечатана" if _drum.sealed else "проклятая"
	else:
		var def := ModuleDb.get_def(_drum.module_at(chamber))
		if def != null:
			what = def.short
	return "%d · %s" % [chamber + 1, what]


func get_text() -> String:
	var parts := PackedStringArray([TITLE, SUBTITLE, NOTE, _keys.text])
	for label in _names:
		if label.visible:
			parts.append(label.text)
	return "\n".join(parts)


## The centre of `chamber` in the circle's own space: the first at twelve
## o'clock, the rest clockwise (as the choice of a chamber).
func chamber_centre(chamber: int) -> Vector2:
	var count := _drum.chamber_count() if _drum != null else Drum.CHAMBERS
	var angle := -PI / 2.0 + TAU * float(chamber) / float(count)
	return _circle.size * 0.5 + Vector2(cos(angle), sin(angle)) * CIRCLE_RADIUS


## The chamber under `point` (the circle's space), -1 when none.
func chamber_at(point: Vector2) -> int:
	if _drum == null:
		return -1
	for chamber in _drum.chamber_count():
		if point.distance_to(chamber_centre(chamber)) <= CHAMBER_RADIUS:
			return chamber
	return -1


func draw_circle_on(canvas: Control) -> void:
	if _drum == null:
		return
	var middle := canvas.size * 0.5
	canvas.draw_arc(middle, CIRCLE_RADIUS + CHAMBER_RADIUS + 18.0, 0.0, TAU, 96, Color(Palette.HERO, 0.5), 4.0, true)
	for chamber in _drum.chamber_count():
		var at := chamber_centre(chamber)
		var kind := ChamberChoiceScreen.frame_kind(_drum, chamber)
		if kind == &"empty":
			canvas.draw_circle(at, CHAMBER_RADIUS, COLOR_EMPTY)
		elif kind == &"sealed":
			CardFrame.draw_frame(canvas, CardFrame.CURSED, at, CHAMBER_RADIUS)
		else:
			CardFrame.draw_frame(canvas, kind, at, CHAMBER_RADIUS)
		if not can_pick(chamber):
			canvas.draw_circle(at, CHAMBER_RADIUS + 2.0, COLOR_DIM)
			continue
		if chamber == _picked:
			canvas.draw_arc(at, CHAMBER_RADIUS + 8.0, 0.0, TAU, 48, COLOR_PICKED, 7.0, true)
		if chamber == _cursor:
			canvas.draw_arc(at, CHAMBER_RADIUS + (17.0 if chamber == _picked else 7.0), 0.0, TAU, 48, COLOR_CURSOR, 3.0, true)
	_draw_hammer(canvas)


## The hammer: a white wedge at the circle's centre pointing at its chamber.
func _draw_hammer(canvas: Control) -> void:
	var hammer := _drum.hammer
	if hammer < 0 or hammer >= _drum.chamber_count():
		return
	var middle := canvas.size * 0.5
	var toward := (chamber_centre(hammer) - middle).normalized()
	var side := Vector2(-toward.y, toward.x)
	var tip := middle + toward * (CIRCLE_RADIUS - CHAMBER_RADIUS - 10.0)
	var base := tip - toward * HAMMER_SIZE * 2.2
	canvas.draw_colored_polygon(PackedVector2Array([tip, base + side * HAMMER_SIZE, base - side * HAMMER_SIZE]), COLOR_HAMMER)
	# Its word behind the wedge, towards the middle.
	var font := canvas.get_theme_default_font()
	var text_size := font.get_string_size(HAMMER_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT)
	var centre := base - toward * (text_size.length() * 0.5 + 4.0)
	var at := centre + Vector2(-text_size.x * 0.5, text_size.y * 0.3)
	canvas.draw_string(font, at, HAMMER_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT, UiStyle.COLOR_TEXT_DIM)


func _step_cursor(step: int) -> void:
	if _drum == null:
		return
	var count := _drum.chamber_count()
	var at := _cursor if _cursor >= 0 else 0
	for i in count:
		at = posmod(at + step, count)
		if can_pick(at):
			_cursor = at
			break
	_circle.queue_redraw()


func _refresh_keys() -> void:
	var count := _drum.chamber_count() if _drum != null else Drum.CHAMBERS
	if _gamepad:
		_keys.text = KEYS_PICKED_PAD if _picked >= 0 else KEYS_PAD
	else:
		_keys.text = (KEYS_PICKED if _picked >= 0 else KEYS) % count


func _layout_names() -> void:
	for chamber in _names.size():
		var label := _names[chamber]
		if not label.visible:
			continue
		var at := chamber_centre(chamber)
		var outward := (at - _circle.size * 0.5).normalized()
		label.size = label.get_minimum_size()
		var half := label.size * 0.5
		var reach := CHAMBER_RADIUS + NAME_GAP + absf(outward.x) * half.x + absf(outward.y) * half.y
		label.position = at + outward * reach - half


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiStyle.COLOR_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override(&"separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(column)
	var title := UiStyle.label(TITLE, UiStyle.FONT_TITLE, Palette.ALLY)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var subtitle := UiStyle.label(SUBTITLE, UiStyle.FONT_BODY)
	subtitle.name = "Subtitle"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	var note := UiStyle.label(NOTE, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	note.name = "Note"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	_circle = Circle.new()
	_circle.name = "Circle"
	_circle.screen = self
	# A little tighter than the choice of a chamber: the keys stay clear of the
	# HUD's hint at the bottom of 900 px.
	var side := (CIRCLE_RADIUS + CHAMBER_RADIUS + 48.0) * 2.0
	_circle.custom_minimum_size = Vector2(side, side)
	_circle.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(_circle)
	for chamber in Drum.CHAMBERS:
		var label := UiStyle.label("", NAME_FONT)
		label.name = "Chamber%d" % (chamber + 1)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_circle.add_child(label)
		_names.append(label)
	_circle.resized.connect(_layout_names)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
