## «Сверхурочные» (rules §8яэ.7), tiers 3-4: the room cleared, E at the spot under its board brings every
## wave of the room again (RoomsPart.restart_waves) and its reward once more as it clears. Once a room;
## leaving by a door - no.
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 11).
const ORDER := 11
## §8яю.2: the player's own deal, never a full alarm's; the room's waves again would bring its elite twice.
const NOT_ON: Array[StringName] = [Tiers.ELITE]

const KNOBS := {
	&"decree/overtime_reach": 2.0,
}
const ASK_KEY := &"DECREE_OVERTIME_ASK"
const PROMPT_KEY := &"DECREE_OVERTIME_PROMPT"
const TAKEN_KEY := &"DECREE_OVERTIME_TAKEN"
## The hint over the spot (as BasementExit's: white, the doors' signs).
const HINT_HEIGHT := 1.4
## From a wall's board this far into the room.
const IN_FROM_WALL := 1.6

var offered := false
var taken := false
var _spot := Vector3.INF
var _hint: Label3D


func begin() -> void:
	counters["taken"] = 0.0


## The room cleared: the offer, once (never after the overtime's own clear).
func cleared() -> void:
	if taken or offered:
		return
	offered = true
	_spot = spot()
	_hint = Label3D.new()
	_hint.name = "OvertimeHint"
	_hint.font_size = 40
	_hint.outline_size = 18
	_hint.pixel_size = 0.008
	_hint.modulate = Palette.WHITE
	_hint.outline_modulate = Color.BLACK
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.no_depth_test = true
	own(_hint)
	_hint.global_position = _spot + Vector3.UP * HINT_HEIGHT
	tell_event(Strings.of(ASK_KEY))


## The floor under the room's first board, IN_FROM_WALL into the room; the room's
## middle with no board.
func spot() -> Vector3:
	if not is_instance_valid(arena):
		return Vector3.ZERO
	var boards := _boards()
	if boards.is_empty() or arena.layout == null:
		return arena.global_position
	var local := arena.to_local(boards[0].global_position)
	var half := arena.layout.size * 0.5 - Vector2.ONE * IN_FROM_WALL
	return arena.to_global(Vector3(clampf(local.x, -half.x, half.x), 0.0, clampf(local.z, -half.y, half.y)))


func _physics_process(_delta: float) -> void:
	if not offered or taken or not is_begun() or not is_instance_valid(player) or not is_instance_valid(director):
		return
	if director.state != RunLive.State.CLEARED:
		return
	var near := Vector2(player.global_position.x - _spot.x, player.global_position.z - _spot.z).length() <= knob(&"decree/overtime_reach")
	if is_instance_valid(_hint):
		_hint.visible = near
		_hint.text = Strings.hint(PROMPT_KEY, Settings.is_gamepad())
	if near and InputMap.has_action(&"interact") and Input.is_action_just_pressed(&"interact"):
		take()


## E at the spot: the doors shut, the room's waves again.
func take() -> void:
	if taken or not offered or not is_instance_valid(director):
		return
	taken = true
	count("taken")
	if is_instance_valid(_hint):
		_hint.queue_free()
	tell_event(Strings.of(TAKEN_KEY))
	ask_waves_again()
