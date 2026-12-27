## A kettledrum of the Conductor's orchestra: a gilt bowl on a tripod, its pale skin, the house's own arm with a mallet
## over it - nobody has stood behind it since the switch-off. It rolls as the orchestra plays, the mallet goes up for a
## warning and comes down with the blow. No class_name: preload("res://art/orchestra_kettle.gd").
extends Node3D

const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")
const RINGS := preload("res://art/sound_rings.gd")
const RADIUS := 0.47
const SKIN_HIGH := 1.0
const SCREWS := 8
const COLOR_SKIN := Color(0.7, 0.66, 0.57)
const COLOR_FELT := Color(0.72, 0.71, 0.68)
## The mallet's arm: its joint behind the bowl, over the skin; its lengths.
const JOINT := Vector3(0.0, 1.3, -0.55)
const REACH := 0.52
## Its angles (degrees off level): on the skin, as it rolls, thrown up, hanging.
const DOWN := 20.0
const ROLL := 5.0
const UP := -78.0
const HANGS := 62.0
const BEAT := RINGS.BEAT

enum Move { PLAY, LIFT, STRIKE, DROP }

## Where in the waltz's beat it strikes (0..1).
var phase: float = 0.0
var lead := MusicLead.new()
var _move: Move = Move.PLAY
var _arm: Node3D
var _speed: float = 200.0
var _clock: float = 0.0


func _ready() -> void:
	var bowl := SphereMesh.new()
	bowl.radius = RADIUS
	bowl.height = RADIUS
	bowl.is_hemisphere = true
	bowl.radial_segments = 28
	bowl.rings = 8
	_part("Bowl", bowl, Vector3(0.0, SKIN_HIGH, 0.0), STAND_INS.COLOR_GILT).rotation.x = PI
	var skin := CylinderMesh.new()
	skin.top_radius = RADIUS * 0.98
	skin.bottom_radius = RADIUS * 0.98
	skin.height = 0.04
	skin.radial_segments = 28
	_part("Skin", skin, Vector3(0.0, SKIN_HIGH + 0.02, 0.0), COLOR_SKIN)
	var hoop := TorusMesh.new()
	hoop.inner_radius = RADIUS * 0.96
	hoop.outer_radius = RADIUS * 1.15
	hoop.rings = 28
	_part("Hoop", hoop, Vector3(0.0, SKIN_HIGH + 0.02, 0.0), STAND_INS.COLOR_GILT)
	for screw in SCREWS:
		var round_it := TAU * (screw + 0.5) / SCREWS
		var key := BoxMesh.new()
		key.size = Vector3(0.07, 0.14, 0.07)
		_part("Screw%d" % screw, key, Vector3(cos(round_it), 0.0, sin(round_it)) * RADIUS * 1.14 + Vector3(0.0, SKIN_HIGH + 0.02, 0.0), STAND_INS.COLOR_STEEL)
	for leg in 3:
		var turn := TAU * leg / 3.0
		var rod := BoxMesh.new()
		rod.size = Vector3(0.05, 0.7, 0.05)
		_part("Leg%d" % leg, rod, Vector3(cos(turn) * 0.26, 0.35, sin(turn) * 0.26), STAND_INS.COLOR_GRAPHITE)
	var post := BoxMesh.new()
	post.size = Vector3(0.08, 1.5, 0.08)
	_part("Post", post, Vector3(0.0, 0.75, -0.56), STAND_INS.COLOR_GRAPHITE)
	_arm = Node3D.new()
	_arm.name = "Arm"
	_arm.position = JOINT
	add_child(_arm)
	var stick := BoxMesh.new()
	stick.size = Vector3(0.045, 0.045, REACH)
	_part("Stick", stick, Vector3(0.0, 0.0, REACH * 0.5), STAND_INS.COLOR_STEEL, _arm)
	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.24
	_part("Mallet", head, Vector3(0.0, 0.0, REACH), COLOR_FELT, _arm)
	_arm.rotation_degrees.x = ROLL


func _part(part_name: String, mesh: Mesh, at: Vector3, color: Color, holder: Node3D = self) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = STAND_INS.material(color)
	part.position = at
	holder.add_child(part)
	return part


func play() -> void:
	_move = Move.PLAY
	_speed = 260.0


## Its mallet up in `seconds`; `whole` false - half way: another plays this blow.
func lift(seconds: float, whole: bool) -> void:
	_move = Move.LIFT if whole else Move.PLAY
	_speed = absf(UP - ROLL) / maxf(seconds, 0.05)


func strike() -> void:
	_move = Move.STRIKE
	_speed = 1600.0


func drop() -> void:
	_move = Move.DROP
	_speed = 240.0


func _process(delta: float) -> void:
	delta *= WorldTime.of(self) * lead.pace_now()
	_clock += delta
	var wanted := DOWN
	match _move:
		Move.PLAY:
			wanted = lerpf(DOWN, ROLL, absf(sin(PI * (_clock / BEAT + phase))))
		Move.LIFT:
			wanted = UP
		Move.DROP:
			wanted = HANGS
	_arm.rotation_degrees.x = move_toward(_arm.rotation_degrees.x, wanted, _speed * delta)
