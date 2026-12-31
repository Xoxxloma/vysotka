## The cross of light on a body the shot strikes harder than the others (rules §8яяг): across the shot's way and up, white
## with a dark rim, out in SEC. No class_name: preload("res://drum/passives/cross_look.gd").
extends RefCounted

const REACH_FX := preload("res://drum/reach_fx.gd")
const HIGH := 1.0
const ARM := 1.1
const WIDTH := 0.16
## Under it, wider: white alone is lost on a light floor.
const RIM_WIDTH := 0.26
const RIM := Color(0.02, 0.02, 0.03, 0.75)
const SEC := 0.3
## Brought this near to the camera, metres: a boss's body would hide it.
const NEARER := 1.6


## On the body at `at`, `aim` - the shot's way; `size` - a share of its own; under `room`.
static func on(room: Node, at: Vector3, aim: Vector3, size: float = 1.0) -> void:
	var holder := Node3D.new()
	holder.name = "PreyCross"
	room.add_child(holder)
	var middle := Vector3(at.x, at.y + HIGH, at.z)
	var camera := room.get_viewport().get_camera_3d()
	if camera != null:
		middle = middle.move_toward(camera.global_position, NEARER)
	var side := Vector3(-aim.z, 0.0, aim.x) * ARM * size
	var tween := holder.create_tween().set_parallel()
	for arm: Vector3 in [side, Vector3.UP * ARM * size]:
		var rim := REACH_FX.strip(holder, middle - arm, middle + arm, RIM_WIDTH, REACH_FX.body(RIM), "Rim")
		var strip := REACH_FX.strip(holder, middle - arm, middle + arm, WIDTH, REACH_FX.glow(Color.WHITE), "Arm")
		strip.material_override.render_priority = 1
		for piece: MeshInstance3D in [rim, strip]:
			tween.tween_property(piece.material_override, ^"albedo_color:a", 0.0, SEC)
	tween.chain().tween_callback(holder.queue_free)
