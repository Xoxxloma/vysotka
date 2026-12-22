## Rules §8яц.1 (task 59): the Brigade's count to its overheat under the HUD's
## «ПЛАН» bar - N marks the plan bar's width, lit white (UiStyle.COLOR_TEXT, the
## HUD's captions: the hero's window, no signal colour) as its formations end; all
## lit in the overheat. Put under the plan bar by attach(); shown with it.
extends HBoxContainer

const SELF := preload("res://ui/overheat_marks.gd")
const NAME := "OverheatMarks"
const HEIGHT := 6.0
const GAP := 4
const UNLIT := Color(1.0, 1.0, 1.0, 0.16)

var _plan_bar: Control
var _of: int = -1
var _lit: int = -1


func _init(plan_bar: Control = null) -> void:
	_plan_bar = plan_bar


## The marks under `hud`'s plan bar (made once a HUD).
static func attach(hud: GameHud) -> Control:
	var bar := hud.get_plan_bar() if hud != null else null
	if bar == null or bar.get_parent() == null:
		return null
	var found := bar.get_parent().get_node_or_null(NodePath(NAME)) as Control
	if found != null:
		return found
	var marks := SELF.new(bar)
	marks.name = NAME
	bar.get_parent().add_child(marks)
	bar.get_parent().move_child(marks, bar.get_index() + 1)
	return marks


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	visible = false


## `of` marks, `lit` of them white; hidden unless `shown` and the plan bar is.
func show_count(of: int, lit: int, shown: bool) -> void:
	visible = shown and is_instance_valid(_plan_bar) and _plan_bar.visible
	if of != _of:
		_of = of
		_lit = -1
		for child in get_children():
			remove_child(child)
			child.queue_free()
		var width := maxf(_plan_bar.custom_minimum_size.x, _plan_bar.size.x) if is_instance_valid(_plan_bar) else GameHud.BOSS_BAR_SIZE.x
		var each := maxf((width - float(GAP * (of - 1))) / float(maxi(of, 1)), 4.0)
		for index in of:
			var mark := ColorRect.new()
			mark.name = "Mark%d" % index
			mark.custom_minimum_size = Vector2(each, HEIGHT)
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(mark)
	if lit != _lit:
		_lit = lit
		for index in get_child_count():
			(get_child(index) as ColorRect).color = UiStyle.COLOR_TEXT if index < lit else UNLIT


## The marks now: how many, how many lit (tests).
func marks() -> Vector2i:
	return Vector2i(_of, _lit)
