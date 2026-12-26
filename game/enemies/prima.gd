## The Prima of the Conductor's ballet (docs/tasks/121_conductor_rework.md): a ballerina whose one run is ordered -
## along the way given, over the whole stage, till a wall or a stand lays her down. Then she runs off to the wings.
## Till her run is over she attacks on no wish of her own; a blow that breaks it off ends it too.
class_name Prima
extends Ballerina

## She ran into a wall or a stand: where she lies now (the world).
signal crashed(at: Vector3)

const SCENE := "res://enemies/prima.tscn"
## Off to the wings: no longer than so many seconds, gone this near the wall (m), shrinking away in the last of it.
const LEAVE_SEC := 1.2
const VANISH_SEC := 0.25
const WINGS := 0.6

var _ordered: Vector3 = Vector3.ZERO
var _metres: float = 0.0
var _danced: bool = false
var _leave_left: float = LEAVE_SEC


## Her run: `way` from where she stands, `metres` at most.
func order(way: Vector3, metres: float) -> void:
	_ordered = Flat.of(way).normalized()
	_metres = metres
	face(_ordered)


func is_dancing() -> bool:
	return not _danced and not health.is_dead()


## No run any more: off to the wings (the fight has gone on without her).
func leave() -> void:
	_danced = true
	if is_pirouetting():
		_enter(State.APPROACH)


func _aim_way() -> Vector3:
	return _ordered


func _run_m() -> float:
	return _metres


func _approach(delta: float) -> void:
	if _danced:
		_go_off(delta)
	elif _ordered != Vector3.ZERO:
		_enter(State.AIM)


## To the nearer side wall, then she is gone.
func _go_off(delta: float) -> void:
	if room_nav == null:
		queue_free()
		return
	var walls := room_nav.bounds()
	var here := global_position.x
	var wing := walls.position.x if here - walls.position.x < walls.end.x - here else walls.end.x
	walk_to(Vector3(wing, 0.0, global_position.z), tune(&"ballerina/run_speed"), delta)
	face(move_velocity)
	_leave_left -= delta
	visual.scale = Vector3.ONE * clampf(_leave_left / VANISH_SEC, 0.05, 1.0)
	if absf(here - wing) < WINGS + body_radius:
		_leave_left = minf(_leave_left, VANISH_SEC)
	if _leave_left <= 0.0:
		queue_free()


func _fall_down() -> void:
	_danced = true
	super._fall_down()
	crashed.emit(Flat.of(global_position))


func _sway() -> void:
	_danced = true
	super._sway()


func _interrupt() -> void:
	if is_pirouetting():
		_danced = true
	super._interrupt()
