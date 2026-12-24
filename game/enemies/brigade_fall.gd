## The Brigade's fall (§8у.8): the chain bursts link by link while they go down where they stand, then their bodies
## shrink away as the other bosses go. The Brigade's part `fall`.
extends RefCounted

## The fall played through: they lie. Their bodies gone.
signal ended
signal gone

const LINK_SEC := 0.18
const SEC := 2.5

## True from its bar out to its fall played through.
var falling: bool = false
var _links: Array = []
var _bodies: Array = []
## What is left of the fall, then of their going away; that one -1 not yet.
var _left: float = 0.0
var _vanish_left: float = -1.0
var _vanish_sec: float = 0.0


## The chain's `links` burst, the `bodies` go `vanish_sec` after they lie (both Node3D).
func begin(links: Array, bodies: Array, vanish_sec: float) -> void:
	_links = links
	_bodies = bodies
	_vanish_sec = maxf(vanish_sec, 0.0)
	_left = SEC
	falling = true


## Its step; false before the last blow: the fight's own step goes on.
func tick(delta: float) -> bool:
	if falling:
		_burst(delta)
	elif _vanish_left >= 0.0:
		_vanish(delta)
	else:
		return false
	return true


## A link gone each LINK_SEC.
func _burst(delta: float) -> void:
	_left -= delta
	for index: int in mini(int((SEC - _left) / LINK_SEC), _links.size()):
		if is_instance_valid(_links[index]):
			var link := _links[index] as Node3D
			link.visible = false
			link.set_physics_process(false)
	if _left <= 0.0:
		falling = false
		_vanish_left = _vanish_sec
		ended.emit()


func _vanish(delta: float) -> void:
	_vanish_left = maxf(_vanish_left - delta, 0.0)
	for body: Node3D in _bodies:
		if body != null:
			body.scale = Vector3.ONE * clampf(_vanish_left / maxf(_vanish_sec, 0.01), 0.01, 1.0)
	if _vanish_left <= 0.0:
		gone.emit()
