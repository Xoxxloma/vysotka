## Rules §8х.5 (task 21, idea 7), slice C: the credits after «очнуться» - the
## scriptwriter's CREDITS_1..CREDITS_10 in their order, one at a time in the
## middle of a black screen (each in, held, out: LINE_SEC); held E or Esc
## Cutscene.HOLD_SEC skips them, its ring and words as the cutscene's.
class_name CreditsRoll
extends CanvasLayer

signal finished(skipped: bool)

const LAYER := 86
const COUNT := 10
const KEY := "CREDITS_%d"
const FADE_SEC := 0.4
const HOLD_SEC := 1.6
const LINE_SEC := FADE_SEC * 2.0 + HOLD_SEC
const FIRST_SIZE := 64
const LINE_SIZE := 36

var label: Label
var skipped: bool = false
## The line shown now (its key; &"" between them).
var shown: StringName = &""
var _skip: Label
var _ring: Control
var _held: float = 0.0
var _running: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var black := ColorRect.new()
	black.name = "Black"
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	label = Label.new()
	label.name = "Line"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_color_override(&"font_color", UiStyle.COLOR_TEXT)
	label.modulate.a = 0.0
	add_child(label)
	_skip = Label.new()
	_skip.name = "Skip"
	_skip.anchor_left = 0.72
	_skip.anchor_right = 0.97
	_skip.anchor_top = 0.92
	_skip.anchor_bottom = 0.97
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.add_theme_font_size_override(&"font_size", 20)
	_skip.add_theme_color_override(&"font_color", Color(0.6, 0.62, 0.66))
	_skip_text()
	add_child(_skip)
	# Rules §8э.3 (task 21): its key by the device of the last input.
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _skip_text())
	_ring = Control.new()
	_ring.name = "Ring"
	_ring.anchor_left = 0.985
	_ring.anchor_right = 0.985
	_ring.anchor_top = 0.945
	_ring.anchor_bottom = 0.945
	_ring.draw.connect(_draw_ring)
	add_child(_ring)


## The keys of its lines, in order.
static func lines() -> Array[StringName]:
	var out: Array[StringName] = []
	for index in COUNT:
		out.append(StringName(KEY % (index + 1)))
	return out


func _skip_text() -> void:
	var text := String(TranslationServer.translate(Cutscene.SKIP_KEY))
	_skip.text = Settings.hint(text if text != Cutscene.SKIP_KEY else Cutscene.SKIP_TEXT, Settings.is_gamepad())


## Plays the lines; returns when done or skipped (finished too).
func play() -> void:
	_running = true
	skipped = false
	var first := true
	for key in lines():
		if skipped:
			break
		shown = key
		label.text = Strings.of(key)
		label.add_theme_font_size_override(&"font_size", FIRST_SIZE if first else LINE_SIZE)
		first = false
		await _fade(1.0, FADE_SEC)
		await _wait(HOLD_SEC)
		await _fade(0.0, FADE_SEC)
	shown = &""
	_running = false
	finished.emit(skipped)


func is_running() -> bool:
	return _running


func _fade(to: float, sec: float) -> void:
	var from := label.modulate.a
	var t := 0.0
	while t < sec and not skipped:
		await get_tree().process_frame
		t += get_process_delta_time()
		label.modulate.a = lerpf(from, to, clampf(t / sec, 0.0, 1.0))


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


func _process(delta: float) -> void:
	if not _running:
		_held = 0.0
		return
	var holding := false
	for action in Cutscene.SKIP_ACTIONS:
		holding = holding or Input.is_action_pressed(action)
	_held = _held + delta if holding else 0.0
	if _held >= Cutscene.HOLD_SEC:
		skipped = true
	_ring.queue_redraw()


func _draw_ring() -> void:
	_ring.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 2.0)
	if _held > 0.0:
		_ring.draw_arc(Vector2.ZERO, 11.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_held / Cutscene.HOLD_SEC, 0.0, 1.0), 32, Color(0.9, 0.92, 0.95), 3.0)
