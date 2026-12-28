## «Стриж» lands covered (rules §8яяг): for `lunge_guard/sec` s after the landing the first blow at the hero does not go
## through, not oftener than once in `lunge_guard/every` s. A fall over an edge does (it is true damage). A white line
## round him while it holds.
extends PassiveEffect

const CONTOUR := preload("res://drum/passives/lunge/contour_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_guard/sec": 2.0,
	&"lunge_guard/every": 6.0,
}
const LINE_PX := 4.0
const META := &"lunge_guard"
## «Заслон»'s: the blow stopped.
const SOUND := &"screen_block"

## Seconds it still holds; seconds till it may hold again after a blow it took.
var _left: float = 0.0
var _rest: float = 0.0
var _line: Array[MeshInstance3D] = []


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	port.hero.health.add_hit_interceptor(_on_hit)
	var look := SkinShell.look_of(port.hero)
	if look != null and look.has_model():
		_line = SkinShell.over(look.model, CONTOUR.line(Color.WHITE, LINE_PX), META, "Guard")
	_show()


func stop() -> void:
	if is_instance_valid(port.hero) and port.hero.health != null:
		port.hero.health.remove_hit_interceptor(_on_hit)
	for shell in _line:
		if is_instance_valid(shell):
			shell.queue_free()
	_line.clear()


func room_started() -> void:
	_left = 0.0
	_show()


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	_left = tune(&"lunge_guard/sec")
	_show()


func advance(delta: float) -> void:
	if _left <= 0.0 and _rest <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	_rest = maxf(_rest - delta, 0.0)
	_show()


func _holds() -> bool:
	return _left > 0.0 and _rest <= 0.0


func _on_hit(hit: HitInfo) -> bool:
	if not _holds() or hit.amount <= 0.0:
		return true
	_left = 0.0
	_rest = tune(&"lunge_guard/every")
	_show()
	Events.sfx.emit(SOUND, Vector3.INF)
	return false


func _show() -> void:
	for shell in _line:
		if is_instance_valid(shell):
			shell.visible = _holds()
