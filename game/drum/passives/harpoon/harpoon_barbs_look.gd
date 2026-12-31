## The broken hook in a body (harpoon_barbs.gd): its steel shank and two barbs out of the chest on the side the cable
## came from and a torn end of the cable off it, swinging; it stays while the wound does. One a body.
## No class_name: preload("res://drum/passives/harpoon/harpoon_barbs_look.gd").
extends Node3D

const SELF := preload("res://drum/passives/harpoon/harpoon_barbs_look.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const REACH_FX := preload("res://drum/reach_fx.gd")
const NODE_NAME := "HarpoonBarbs"
const HIGH := 1.25
const TILT_DEG := 28.0
const SHANK := 0.5
const SHANK_RADIUS := 0.045
const BARB := 0.2
## The torn cable: its pieces' length and radius, how much each hangs lower than the last (deg), its swing.
const PIECE := 0.24
const PIECE_RADIUS := 0.035
const PIECES := 4
const HANG_DEG := 24.0
const SWING_DEG := 14.0
const SWING_HZ := 1.6

static var _cable: StandardMaterial3D

var _body: Actor
var _wound: StringName
var _joints: Array[Node3D] = []
var _age: float = 0.0


## In `enemy` from the side of `from`, while the wound of `source` lasts.
static func stick(enemy: Actor, from: Vector3, source: StringName) -> void:
	if enemy.has_node(NODE_NAME):
		return
	var stub := SELF.new()
	stub.name = NODE_NAME
	enemy.add_child(stub)
	var out := (Shot.flat(from) - Shot.flat(enemy.global_position)).normalized()
	if out == Vector3.ZERO:
		out = Vector3.BACK
	stub.position = Vector3(0.0, HIGH, 0.0)
	stub.global_basis = Basis.looking_at(out, Vector3.UP).rotated(out.cross(Vector3.UP).normalized(), deg_to_rad(TILT_DEG))
	stub.hold(enemy, source)


## In `body` till its wound of `source` is over.
func hold(body: Actor, source: StringName) -> void:
	_body = body
	_wound = source
	_build(body.body_radius * 0.6)


func _process(delta: float) -> void:
	var wounds := WOUNDS.on(_body)
	if wounds == null or wounds.left(_wound) <= 0.0:
		queue_free()
		return
	_age += delta
	for index in _joints.size():
		_joints[index].rotation.z = deg_to_rad(SWING_DEG) * sin(_age * TAU * SWING_HZ + index)


## Along its -Z, from `inside` m off the body's middle.
func _build(inside: float) -> void:
	_rod(self, Vector3(0.0, 0.0, -inside), SHANK, SHANK_RADIUS, REACH_FX.steel())
	for turn: float in [-1.0, 1.0]:
		var barb := Node3D.new()
		barb.position = Vector3(0.0, 0.0, -inside - 0.12)
		barb.rotation.y = deg_to_rad(130.0) * turn
		add_child(barb)
		_rod(barb, Vector3.ZERO, BARB, SHANK_RADIUS * 0.8, REACH_FX.steel())
	var joint: Node3D = self
	var at := Vector3(0.0, 0.0, -inside - SHANK)
	for index in PIECES:
		var next := Node3D.new()
		next.position = at
		next.rotation.x = -deg_to_rad(HANG_DEG)
		joint.add_child(next)
		_rod(next, Vector3.ZERO, PIECE, PIECE_RADIUS, _cable_material())
		_joints.append(next)
		joint = next
		at = Vector3(0.0, 0.0, -PIECE)


static func _rod(under: Node3D, from: Vector3, length: float, radius: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 1
	var rod := MeshInstance3D.new()
	rod.mesh = mesh
	rod.material_override = material
	rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rod.rotation.x = -PI * 0.5
	rod.position = from + Vector3(0.0, 0.0, -length * 0.5)
	under.add_child(rod)


static func _cable_material() -> StandardMaterial3D:
	if _cable == null:
		_cable = StandardMaterial3D.new()
		_cable.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cable.albedo_color = REACH_FX.WHITE_HOT
	return _cable
