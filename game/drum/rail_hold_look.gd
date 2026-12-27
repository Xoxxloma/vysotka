## «Гиперболоид»'s standing beam (effects/rail.gd, its passive's): an even white beam out of the hero's hand, following
## him and his aim, two thinner ones to its sides when it goes in three; brighter at each blow, a faint light on the
## floor over its width - the enemies' red telegraphs read through it. No class_name:
## preload("res://drum/rail_hold_look.gd").
extends Node3D

const REACH_FX := preload("res://drum/reach_fx.gd")
const HIGH := 1.0
const START := 0.45
const CORE := 0.13
const HEAT := 0.42
const HEAT_ALPHA := 0.4
const FLOOR_ALPHA := 0.13
## A side beam's width and light next to the middle one's.
const SIDE := 0.6
const BEAT_SEC := 0.16
const BEAT_WIDER := 0.9
const OUT_SEC := 0.12
const FLARE := 0.75


## One beam's strips.
class Strips:
	extends RefCounted

	var core: MeshInstance3D
	var heat: MeshInstance3D
	var trace: MeshInstance3D
	var share: float = 1.0


var _hero: Hero
var _beams: Array[Strips] = []
var _ways: Array[Vector3] = []
var _length: float = 0.0
var _width: float = 0.0
var _beat: float = 0.0
var _left: float = 1.0
var _going: bool = false
var _flare: MeshInstance3D


func begin(hero: Hero) -> void:
	_hero = hero
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## The beams point along `ways` from now on, `length` m long, `width` m wide on the floor.
func point(ways: Array[Vector3], length: float, width: float) -> void:
	_ways = ways
	_length = length
	_width = width
	while _beams.size() < ways.size():
		_beams.append(_made(1.0 if _beams.is_empty() else SIDE))


func beat() -> void:
	_beat = BEAT_SEC


## Out: its thinning is its own, it lives past the shot.
func go() -> void:
	_going = true
	reparent(get_parent().get_parent())


func _process(delta: float) -> void:
	if not is_instance_valid(_hero):
		queue_free()
		return
	_beat = maxf(_beat - delta, 0.0)
	if _going:
		_left -= delta / OUT_SEC
		if _left <= 0.0:
			queue_free()
			return
	var viewer := get_viewport().get_camera_3d()
	var foot := _hero.get_global_transform_interpolated().origin
	var wider := (1.0 + BEAT_WIDER * _beat / BEAT_SEC) * _left
	for index in _ways.size():
		var beam := _beams[index]
		var way := _ways[index]
		var a := foot + Vector3(0.0, HIGH, 0.0) + way * START
		var b := foot + Vector3(0.0, HIGH, 0.0) + way * _length
		_lay(beam.core, a, b, CORE * beam.share * wider, viewer)
		_lay(beam.heat, a, b, HEAT * beam.share * wider, viewer)
		var low := Vector3(0.0, REACH_FX.FLOOR_Y - HIGH, 0.0)
		_lay(beam.trace, a + low, b + low, _width * _left, null)
	if _flare == null:
		_flare = _hand()
	_flare.global_position = foot + Vector3(0.0, HIGH, 0.0) + (_ways[0] * START if not _ways.is_empty() else Vector3.ZERO)
	_flare.scale = Vector3.ONE * maxf(wider, 0.01)


static func _lay(strip: MeshInstance3D, from: Vector3, to: Vector3, width: float, viewer: Camera3D) -> void:
	strip.global_transform = Transform3D(REACH_FX.strip_basis(from, to, width, viewer, viewer == null), (from + to) * 0.5)


func _made(share: float) -> Strips:
	var made := Strips.new()
	made.share = share
	made.core = _strip(REACH_FX.body(Color(1.0, 1.0, 1.0, 1.0)), "Core")
	made.heat = _strip(REACH_FX.glow(Color(0.95, 0.97, 1.0, HEAT_ALPHA)), "Heat")
	made.trace = _strip(REACH_FX.glow(Color(0.95, 0.97, 1.0, FLOOR_ALPHA)), "Trace")
	return made


func _strip(material: Material, strip_name: String) -> MeshInstance3D:
	return REACH_FX.strip(self, Vector3.ZERO, Vector3.FORWARD, 0.01, material, strip_name, true)


func _hand() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(FLARE, FLARE)
	var flare := MeshInstance3D.new()
	flare.name = "Hand"
	flare.mesh = quad
	flare.material_override = REACH_FX.flare_material(Color(1.0, 1.0, 1.0, 0.8))
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flare)
	return flare
