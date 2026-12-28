## The cross of light on a body the beam strikes harder (rules §8яяг): across the beam and up, white, out in SEC. No
## class_name: preload("res://drum/passives/rail/rail_prey_look.gd").
extends RefCounted

const REACH_FX := preload("res://drum/reach_fx.gd")
const HIGH := 1.0
const ARM := 0.9
const WIDTH := 0.1
const SEC := 0.3


## On the body at `at`, `aim` - the beam's way; under `room`.
static func on(room: Node, at: Vector3, aim: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "PreyCross"
	room.add_child(holder)
	var middle := Vector3(at.x, at.y + HIGH, at.z)
	var side := Vector3(-aim.z, 0.0, aim.x) * ARM
	var tween := holder.create_tween().set_parallel()
	for arm: Vector3 in [side, Vector3.UP * ARM]:
		var strip := REACH_FX.strip(holder, middle - arm, middle + arm, WIDTH, REACH_FX.glow(Color.WHITE), "Arm")
		tween.tween_property(strip.material_override, ^"albedo_color:a", 0.0, SEC)
	tween.chain().tween_callback(holder.queue_free)
