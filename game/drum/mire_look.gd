## Black oil dragging at the legs of one in a mire of «Керогаз» (rules §8яяг): clots of it round his feet, stretching
## up his shins as he pulls, while on() keeps being called; gone a moment after. No class_name:
## preload("res://drum/mire_look.gd").
extends Node3D

const SELF := preload("res://drum/mire_look.gd")
const NODE_NAME := "FxMire"
const HOLD_SEC := 0.15
const CLOTS := 7
## A clot: its size, how high it stretches (m), how fast.
const CLOT := 0.2
const STRETCH := Vector2(0.3, 0.85)
const BEAT := 5.0

static var _clot_mesh: SphereMesh

var _left: float = HOLD_SEC
var _clock: float = 0.0


## `body` in the mire this step.
static func on(body: Actor) -> void:
	var look := body.get_node_or_null(NODE_NAME) as SELF
	if look == null:
		look = SELF.new()
		look.name = NODE_NAME
		body.add_child(look)
		look.lay(Shot.body_of(body))
	look.hold()


## It drags on for HOLD_SEC more.
func hold() -> void:
	_left = HOLD_SEC


## Its clots round feet of `radius`.
func lay(radius: float) -> void:
	for index in CLOTS:
		var clot := MeshInstance3D.new()
		clot.mesh = _mesh()
		clot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := TAU * index / CLOTS
		clot.position = Vector3(cos(angle), 0.0, sin(angle)) * radius * (0.75 if index % 2 == 0 else 1.05)
		add_child(clot)
	_stretch()


static func _mesh() -> SphereMesh:
	if _clot_mesh == null:
		_clot_mesh = SphereMesh.new()
		_clot_mesh.radius = CLOT
		_clot_mesh.height = CLOT * 2.0
		_clot_mesh.radial_segments = 10
		_clot_mesh.rings = 6
		var oil := StandardMaterial3D.new()
		oil.albedo_color = ChamberFx.OIL
		oil.roughness = 0.15
		oil.metallic_specular = 0.8
		_clot_mesh.material = oil
	return _clot_mesh


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_clock += delta
	_stretch()


func _stretch() -> void:
	for index in get_child_count():
		var clot := get_child(index) as MeshInstance3D
		var share := 0.5 + 0.5 * sin(_clock * BEAT + index * 2.1)
		var height := lerpf(STRETCH.x, STRETCH.y, share)
		clot.scale = Vector3(lerpf(1.2, 0.7, share), height / (CLOT * 2.0), lerpf(1.2, 0.7, share))
		clot.position.y = height * 0.4
