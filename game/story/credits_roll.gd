## Rules §8х.5: the credits after «очнуться» - CREDITS_1..CREDITS_10 one at a time
## on black (LINE_SEC each); E or Esc held skips them (HoldSkip).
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
var _skip: HoldSkip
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
	_skip = HoldSkip.new(Cutscene.SKIP_KEY, Cutscene.SKIP_ACTIONS, Color(0.6, 0.62, 0.66))
	_skip.place(Vector2(0.72, 0.92), Vector2(0.97, 0.97))
	_skip.held_out.connect(func() -> void: skipped = true)
	add_child(_skip)


## The keys of its lines, in order.
static func lines() -> Array[StringName]:
	var out: Array[StringName] = []
	for index in COUNT:
		out.append(StringName(KEY % (index + 1)))
	return out


## Plays the lines; returns when done or skipped (finished too).
func play() -> void:
	_running = true
	skipped = false
	_skip.start()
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
	_skip.stop()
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
