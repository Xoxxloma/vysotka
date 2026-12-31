## Turns of «Гарпун»'s cable wound round a fist (rules §8яяг): amber rings one over another, each wider, so that so many of
## them are counted from the fight's camera; `lines` of them seen. Its owner frees it. No class_name:
## preload("res://drum/passives/coil_look.gd").
extends Node3D

const REACH_FX := preload("res://drum/reach_fx.gd")
const MOST := 3
## The lowest ring's radius, how much wider and higher the next is, the cable's thickness, its dark rim past it (m).
const RADIUS := 0.15
const WIDER := 0.075
const HIGHER := 0.06
const THICK := 0.03
const RIM := 0.015
const RIM_COLOR := Color(0.02, 0.02, 0.03)
## Turns a second, how far it leans.
const SPIN := 1.2
const LEAN_DEG := 14.0

var lines: int = MOST:
	set(value):
		lines = value
		for index in _rings.size():
			_rings[index].visible = index < value

var _rings: Array[Node3D] = []

static var _amber: StandardMaterial3D
static var _dark: StandardMaterial3D


func _init() -> void:
	rotation.x = deg_to_rad(LEAN_DEG)
	if _amber == null:
		_amber = _flat(REACH_FX.AMBER)
		_dark = _flat(RIM_COLOR)
		# Its far side alone: a line round the cable.
		_dark.cull_mode = BaseMaterial3D.CULL_FRONT
	for index in MOST:
		var turn := Node3D.new()
		turn.position.y = HIGHER * index
		var radius := RADIUS + WIDER * index
		turn.add_child(_ring(radius, THICK, _amber))
		turn.add_child(_ring(radius, THICK + RIM * 2.0, _dark))
		add_child(turn)
		_rings.append(turn)


func _process(delta: float) -> void:
	rotate_y(delta * SPIN * TAU)


static func _ring(radius: float, thick: float, material: StandardMaterial3D) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - thick * 0.5
	torus.outer_radius = radius + thick * 0.5
	torus.rings = 24
	torus.ring_segments = 6
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring


static func _flat(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.albedo_color = color
	return out
