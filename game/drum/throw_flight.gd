## A drum's thing thrown at the aim (rules §8яб.2, §8яб.4): from the hero to its shot's aim point on a low arc, its
## flight's seconds in the air, its body there (throw_look.gd). The thrown modules' effects keep theirs and move them.
## No class_name: preload("res://drum/throw_flight.gd").
extends RefCounted

const LOOK := preload("res://drum/throw_look.gd")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
## The arc's top this high over the floor; down, its body this high.
const ARC_PEAK := 1.6
const DOWN_HEIGHT := 0.2
## The shortest flight.
const MIN_FLIGHT := 0.05


## One thing in the air.
class Thrown:
	extends RefCounted

	## The thrower's word for it (its landing's `kind`).
	var kind: StringName = &""
	## The shot that threw it: its scales and metres go with it (§8яу.3).
	var shot: Shot
	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var age: float = 0.0
	var flight: float = MIN_FLIGHT
	## Its body in the air (freed with its stage, or by its thrower).
	var node: MeshInstance3D

	## `p_kind` thrown by `p_shot` from the hero to its aim point, `seconds` in the air: the core (`core`) or the
	## canister, its body under the shot's stage.
	static func launch(p_shot: Shot, p_kind: StringName, seconds: float, core: bool) -> Thrown:
		var thrown := Thrown.new()
		thrown.kind = p_kind
		thrown.shot = p_shot
		thrown.from = p_shot.from()
		thrown.to = p_shot.aim_point()
		thrown.flight = maxf(seconds, MIN_FLIGHT)
		thrown.node = LOOK.body(core)
		thrown.node.name = "Thrown_%s" % p_kind
		p_shot.stage.add_child(thrown.node)
		thrown.node.global_position = thrown.from + Vector3(0.0, Shot.LINE_HEIGHT, 0.0)
		return thrown

	## One step of `delta` s on its arc; true once it is down.
	func step(delta: float) -> bool:
		age += delta
		var share := clampf(age / flight, 0.0, 1.0)
		if is_instance_valid(node):
			var height := lerpf(Shot.LINE_HEIGHT, DOWN_HEIGHT, share) + ARC_PEAK * 4.0 * share * (1.0 - share)
			node.global_position = from.lerp(to, share) + Vector3(0.0, height, 0.0)
		return share >= 1.0

	## Its mark while it flies into `out` (aim_shape.gd): its landing's circle of `radius` (0: none), the hero's point.
	func add_mark(out: Array[Dictionary], radius: float) -> void:
		out.append({"kind": AIM_SHAPE.RING, "at": to, "radius": radius, "point": true})
