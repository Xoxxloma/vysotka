## The middle of «Импульс» (wave_core.gd): a short white burst by the hero as wide as it reaches, a crack of white light
## down a body struck in it. No class_name: preload("res://drum/passives/wave/wave_core_look.gd").
extends RefCounted

const REACH_FX := preload("res://drum/reach_fx.gd")
const HIGH := 0.9
const SEC := 0.22
## A crack down a body, m off its place on the floor, and how long it burns.
const CRACK: Array[Vector2] = [Vector2(0.16, 1.9), Vector2(-0.1, 1.45), Vector2(0.18, 1.05), Vector2(-0.16, 0.6), Vector2(0.05, 0.15)]
const CRACK_SEC := 0.35
const CRACK_WIDTH := 0.2
## Over white: the crack burns through the body's own flash.
const CRACK_LIGHT := Color(2.0, 2.0, 2.0)


static func flash(parent: Node, at: Vector3, reach: float) -> void:
	REACH_FX.flare(_holder(parent, SEC), at + Vector3.UP * HIGH, reach * 1.6, Color.WHITE, SEC)


## It goes with the body as the wave throws it.
static func crack(body: Actor) -> void:
	var holder := _holder(body, CRACK_SEC)
	var material := REACH_FX.glow(CRACK_LIGHT)
	var here := body.global_position
	var camera := body.get_viewport().get_camera_3d()
	var side := camera.global_basis.x if camera != null else Vector3.RIGHT
	for index in range(1, CRACK.size()):
		var from := here + side * CRACK[index - 1].x + Vector3.UP * CRACK[index - 1].y
		var to := here + side * CRACK[index].x + Vector3.UP * CRACK[index].y
		REACH_FX.strip(holder, from, to, CRACK_WIDTH, material, "Crack")
	holder.create_tween().tween_property(material, ^"albedo_color:a", 0.0, CRACK_SEC).set_ease(Tween.EASE_IN)


static func _holder(parent: Node, seconds: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = "WaveCore"
	parent.add_child(holder)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(seconds)
	return holder
