## The class on the screen (rules §8яяв). Its one line - the key and what it does - at the foot of the screen under the
## hero: it stays till the thing is done and goes with it, a done one blinking out in green; off with
## Settings.hints(). In the right corner, a row higher, «hold to skip the class» (HoldSkip). The HUD in the class is
## the shelter's (none), the drum's corner alone where the lesson has the drum.
## No class_name: preload("res://ui/lesson_line.gd").
extends CanvasLayer

## The rest of the class skipped.
signal skip_asked

const LESSON := preload("res://run/lessons/lesson.gd")
const LAYER := 55
const FONT := 26
## The strip's middle this far from the foot of the screen (base 1600 x 900).
const FROM_FOOT := 48.0
const FADE_SEC := 0.25
const DONE_SEC := 0.45
const SKIP_KEY := &"CLASS_SKIP"
const SKIP_ACTIONS: Array[StringName] = [&"interact"]
## A row over the line's own: no words of it, however long the key's name, reach the skip.
const SKIP_FROM := Vector2(0.6, 1.0 - 130.0 / 900.0)
const SKIP_TO := Vector2(0.965, 1.0 - 84.0 / 900.0)

var _hud: GameHud
var _card: PanelContainer
var _text: Label
var _key: StringName = &""
var _lesson: LESSON
var _skip: HoldSkip
var _tween: Tween


func setup(hud: GameHud) -> void:
	_hud = hud


func _ready() -> void:
	name = "LessonLine"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override(&"panel", _style(Palette.UI_HEAD))
	_card.visible = false
	# A row as wide as the screen keeps the card in its middle whatever its words.
	var row := CenterContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -FROM_FOOT - 26.0
	row.offset_bottom = -FROM_FOOT + 26.0
	add_child(row)
	row.add_child(_card)
	_text = UiStyle.label("", FONT, UiStyle.COLOR_TEXT)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.add_child(_text)
	_skip = HoldSkip.new(SKIP_KEY, SKIP_ACTIONS)
	_skip.place(SKIP_FROM, SKIP_TO)
	_skip.visible = false
	_skip.held_out.connect(skip_asked.emit)
	add_child(_skip)
	Settings.device_changed.connect(_write.unbind(1))


## A room of the class: its name, its drum, its line.
func on_room_opened(lesson: LESSON) -> void:
	if not _skip.visible:
		# The E that led out of the shelter is not a hold of this.
		_skip.visible = true
		_skip.start(true)
	_lesson = lesson
	_hud.set_place(Strings.of(lesson.place()))
	_hud.set_shelter(true)
	_hud.set_shelter_drum(lesson.has_drum())
	lesson.told.connect(_on_told)
	lesson.tree_exiting.connect(_on_left.bind(lesson))


## The lesson gone: the last one takes the line and the drum's corner with it (the next room's is up already).
func _on_left(lesson: LESSON) -> void:
	if lesson == _lesson and is_inside_tree():
		_lesson = null
		_hud.set_shelter_drum(false)
		_on_told(&"")
		_skip.stop()
		_skip.visible = false


func _on_told(key: StringName) -> void:
	if key == _key:
		return
	var had := _key != &""
	_key = key
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if had and _card.visible:
		# The old one done: green a moment, then out.
		_card.add_theme_stylebox_override(&"panel", _style(Palette.GREEN))
		_tween.tween_interval(DONE_SEC)
		_tween.tween_property(_card, ^"modulate:a", 0.0, FADE_SEC)
	_tween.tween_callback(_show)
	_tween.tween_property(_card, ^"modulate:a", 1.0, FADE_SEC)


func _show() -> void:
	_card.add_theme_stylebox_override(&"panel", _style(Palette.UI_HEAD))
	_card.modulate.a = 0.0
	_card.visible = _key != &"" and Settings.hints()
	_write()


func _write() -> void:
	_text.text = Settings.hint(Strings.of(_key), Settings.is_gamepad()) if _key != &"" else ""


static func _style(bar: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = UiStyle.COLOR_PANEL
	box.border_color = bar
	box.border_width_left = 5
	box.set_corner_radius_all(3)
	box.content_margin_left = 22.0
	box.content_margin_right = 24.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box
