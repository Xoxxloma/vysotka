## The exit line of the HUD on a floor the player leaves instead of clearing:
## where to go, how long the lift takes, how long its doors stay open, and what
## stands in the way. Hidden on a floor without exits.
##
## The state is read from the ExitDirector every frame, so the line cannot
## disagree with the rules. Two things come from events (RunOverlay passes them
## on): who rides in the lift, which the house announces only when the lift is
## called, and that the lift has left without the player.
class_name ExitMeter
extends VBoxContainer

const TEXT_TO_LIFT := "К ЛИФТУ"
const TEXT_LIFT_LEFT := "ЛИФТ УЕХАЛ · ВЫЗОВИ СНОВА"
const TEXT_WAITING := "ЛИФТ: %d"
const TEXT_OPEN := "ЛИФТ ОТКРЫТ: %d"
const TEXT_CLOSING := "ДВЕРИ ЗАКРЫВАЮТСЯ"
const TEXT_BLOCKED := "ПОРОГ ЗАНЯТ"
const TEXT_TO_HOLE := "К ПРОЛОМУ"
const TEXT_HOLE_OPEN := "ПРОЛОМ ОТКРЫТ"
const TEXT_CARGO := "В ЛИФТЕ ЕДУТ: %d"

var _exits: ExitDirector
var _active: bool = false
var _lift_left: bool = false
var _cargo: int = 0
var _line: Label
var _cargo_line: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 0)
	_line = UiStyle.label("", UiStyle.FONT_BODY, UiStyle.COLOR_EXIT)
	_line.name = "Line"
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_line)
	_cargo_line = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_ALARM)
	_cargo_line.name = "Cargo"
	_cargo_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_cargo_line)
	refresh()


func _ready() -> void:
	set_process(_active and _exits != null)


func _process(_delta: float) -> void:
	refresh()


## Whose exits the line shows. Without it the line stays hidden.
func bind(exits: ExitDirector) -> void:
	_exits = exits
	set_process(_active and _exits != null)
	refresh()


## On for the time a floor is being played. Switching it on starts a clean
## floor: nobody rides in the lift and it has not left yet.
func set_active(active: bool) -> void:
	_active = active
	if active:
		_lift_left = false
		_cargo = 0
	set_process(_active and _exits != null)
	refresh()


## `count` enemies ride in the lift and have not stepped out yet.
func set_cargo(count: int) -> void:
	_cargo = maxi(count, 0)
	refresh()


## The lift has been called: whatever happened to the one before is old news.
func note_lift_called() -> void:
	_lift_left = false
	refresh()


## The lift left without the player.
func note_lift_left() -> void:
	_lift_left = true
	refresh()


## What the line says now; empty while it is hidden.
func get_text() -> String:
	return _line.text if visible else ""


## What the line under it says about the riders; empty while it is hidden.
func get_cargo_text() -> String:
	return _cargo_line.text if visible and _cargo_line.visible else ""


func get_color() -> Color:
	return _line.get_theme_color(&"font_color")


## Reads the exits and rewrites the line. Called every frame while a floor is played.
func refresh() -> void:
	if not _active or not is_instance_valid(_exits) or not _exits.has_exits():
		visible = false
		return
	visible = true
	var text := ""
	var color := UiStyle.COLOR_EXIT
	match _exits.lift_state:
		ExitDirector.LiftState.IDLE:
			text = TEXT_LIFT_LEFT if _lift_left else TEXT_TO_LIFT
		ExitDirector.LiftState.WAITING:
			text = TEXT_WAITING % _whole_seconds(_exits.wait_left())
		ExitDirector.LiftState.OPEN:
			if _exits.blocked():
				text = TEXT_BLOCKED
				color = UiStyle.COLOR_ALARM
			else:
				text = TEXT_OPEN % _whole_seconds(_exits.open_left())
		ExitDirector.LiftState.CLOSING:
			text = TEXT_CLOSING
		_:
			text = TEXT_HOLE_OPEN if _has_open_hole() else TEXT_TO_HOLE
	if _line.text != text:
		_line.text = text
	_line.add_theme_color_override(&"font_color", color)
	var cargo_text := TEXT_CARGO % _cargo if _cargo > 0 else ""
	if _cargo_line.text != cargo_text:
		_cargo_line.text = cargo_text
	_cargo_line.visible = _cargo > 0


## A countdown shows the second it is in: 7.2 s left reads 8, and it never reads 0.
static func _whole_seconds(left: float) -> int:
	return maxi(ceili(left - 0.0001), 1)


func _has_open_hole() -> bool:
	for slab in _exits.get_slabs():
		if is_instance_valid(slab) and slab.has_method(&"is_broken") and slab.call(&"is_broken"):
			return true
	return false
