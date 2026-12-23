## The Kadrovik's «Опечатать» (§8яэ.4): for `kadr/seal_sec` the hero's F is silent (DrumController.fire denies it).
## A flag of the fight held by the Kadrovik who sealed: it runs out with his ticks and goes with him (clear).
## While it holds the drum widget wears a stamp (SealMark, prototype): a red frame and «ОПЕЧАТАНО».
class_name KadrSeal
extends RefCounted

## Seconds left of the seal; who set it (its instance id: no holder, no seal).
static var left: float = 0.0
static var holder: int = 0


## True while F is silent.
static func sealed() -> bool:
	if left <= 0.0 or holder == 0:
		return false
	if not is_instance_id_valid(holder):
		clear()
		return false
	return true


## The seal set by `by` for `seconds` (a second seal keeps the longer); the
## widgets of the drum wear its stamp.
static func seal(by: Object, seconds: float) -> void:
	if by == null or seconds <= 0.0:
		return
	holder = by.get_instance_id()
	left = maxf(left, seconds)
	var node := by as Node
	if node != null and node.is_inside_tree():
		for widget in node.get_tree().root.find_children("*", "DrumWidget", true, false):
			if widget.get_node_or_null(^"KadrSealMark") == null:
				widget.add_child(SealMark.new())


## The holder's step: the seal runs out.
static func tick(by: Object, delta: float) -> void:
	if by == null or by.get_instance_id() != holder:
		return
	left = maxf(left - delta, 0.0)
	if left <= 0.0:
		clear()


static func clear() -> void:
	left = 0.0
	holder = 0


## The stamp on the drum widget while the seal holds (it frees itself after).
class SealMark:
	extends Control

	const TEXT := "ОПЕЧАТАНО"
	const INK := Color(0.95, 0.13, 0.1)
	const PAPER := Color(0.1, 0.02, 0.02, 0.55)

	## Its word (made in _ready, never replaced).
	var _word: Label

	func _ready() -> void:
		name = "KadrSealMark"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var label := Label.new()
		label.name = "Word"
		label.text = TEXT
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.add_theme_color_override(&"font_color", INK)
		label.add_theme_color_override(&"font_outline_color", Color.BLACK)
		label.add_theme_constant_override(&"outline_size", 6)
		label.add_theme_font_size_override(&"font_size", 22)
		label.rotation_degrees = -18.0
		add_child(label)
		_word = label

	func _process(_delta: float) -> void:
		if not KadrSeal.sealed():
			queue_free()
			return
		label_pivot()
		queue_redraw()

	func label_pivot() -> void:
		if _word != null:
			_word.pivot_offset = size * 0.5

	func _draw() -> void:
		var inset := size * 0.12
		var box := Rect2(inset, size - inset * 2.0)
		draw_rect(box, PAPER, true)
		draw_rect(box, INK, false, 3.0)
