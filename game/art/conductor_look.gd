## The Conductor's look, a stand-in of primitives till his model (assets/characters/conductor): a tall black figure
## with six arms in three pairs - his own the middle ones, the top and the bottom ones steel arms on his back - and a
## baton with a red light in each hand. The fight calls only: pose, strike, rest, set_conducting, set_pairs,
## set_batons, flash, break_last. Forward is -Z. No class_name: preload("res://art/conductor_look.gd").
extends Node3D

## What he does: a blow's warning, or how he stands (OPEN on his knees, BOW bent to the hall).
enum Pose { IDLE, LUNGE, CADENZA, FORTE, WAVE, FANFARE, TIMPANI, OPEN, BOW }

const PAIRS := 3
const TOP := 0
const MIDDLE := 1
const BOTTOM := 2
## Each pair's shoulders: out to the side, up, back (m); its upper arm and forearm (m).
const SHOULDERS: Array[Vector3] = [Vector3(0.2, 1.62, 0.14), Vector3(0.24, 1.48, 0.0), Vector3(0.18, 1.28, 0.14)]
const UPPER := 0.42
const FOREARM := 0.4
const BATON := 0.62
const LIGHT_RADIUS := 0.1
## An arm's angles (degrees): out from forward, up from level, the elbow's further out, the elbow's further up.
## A pose's three pairs, top to bottom; every pose spreads the pairs so that each is seen from above.
const POSES: Dictionary[Pose, Array] = {
	Pose.IDLE: [[62.0, 45.0, -6.0, 10.0], [82.0, -12.0, -15.0, 20.0], [125.0, -20.0, -10.0, 15.0]],
	Pose.LUNGE: [[24.0, 12.0, -14.0, -6.0], [14.0, 0.0, -12.0, 0.0], [30.0, -14.0, -26.0, 4.0]],
	Pose.CADENZA: [[60.0, 20.0, 25.0, 0.0], [90.0, 5.0, 25.0, 0.0], [120.0, -5.0, 25.0, 0.0]],
	Pose.FORTE: [[35.0, 60.0, 0.0, 10.0], [80.0, 45.0, 0.0, 10.0], [130.0, 35.0, 0.0, 10.0]],
	Pose.WAVE: [[14.0, -35.0, -30.0, 0.0], [24.0, -45.0, -40.0, 10.0], [40.0, -50.0, -30.0, 10.0]],
	Pose.FANFARE: [[50.0, 35.0, 0.0, 15.0], [30.0, 5.0, 25.0, 5.0], [125.0, -20.0, -10.0, 15.0]],
	Pose.TIMPANI: [[50.0, 30.0, 0.0, 15.0], [85.0, -10.0, -15.0, 15.0], [70.0, 45.0, -10.0, 40.0]],
	Pose.OPEN: [[55.0, -55.0, 0.0, -10.0], [80.0, -60.0, 0.0, 0.0], [120.0, -60.0, 0.0, 0.0]],
	Pose.BOW: [[100.0, -5.0, 10.0, 0.0], [40.0, -35.0, -60.0, 0.0], [130.0, -10.0, 10.0, 0.0]],
}
## The blow of each: the pose its arms fly to.
const BLOWS: Dictionary[Pose, Array] = {
	Pose.LUNGE: [[4.0, 0.0, -4.0, 0.0], [6.0, -4.0, -6.0, 0.0], [10.0, -8.0, -10.0, 4.0]],
	Pose.CADENZA: [[75.0, -8.0, 10.0, 0.0], [95.0, -10.0, 10.0, 0.0], [120.0, -14.0, 10.0, 0.0]],
	Pose.FORTE: [[40.0, -30.0, 0.0, -10.0], [85.0, -30.0, 0.0, -10.0], [130.0, -30.0, 0.0, -10.0]],
	Pose.WAVE: [[14.0, -35.0, -30.0, 0.0], [24.0, -45.0, -40.0, 10.0], [40.0, -50.0, -30.0, 10.0]],
	Pose.FANFARE: [[50.0, 35.0, 0.0, 15.0], [12.0, 0.0, 0.0, 0.0], [125.0, -20.0, -10.0, 15.0]],
	Pose.TIMPANI: [[50.0, 30.0, 0.0, 15.0], [85.0, -10.0, -15.0, 15.0], [55.0, -35.0, -20.0, 0.0]],
}
## A wave's side: its three arms drawn aside and back before it, flung forward at its blow; the other side's tucked in.
const DRAWN: Array = [[112.0, 38.0, 12.0, 0.0], [104.0, 12.0, 12.0, 0.0], [110.0, -14.0, 10.0, 0.0]]
const FLUNG: Array = [[40.0, 14.0, 0.0, 0.0], [56.0, 0.0, 0.0, 0.0], [72.0, -14.0, 0.0, 0.0]]
## A pair put out hangs by his side, dark.
const HANGING: Array[float] = [95.0, -78.0, 0.0, 0.0]
## How he leans (degrees, forward) and how low he sinks (m) in a pose; none said - upright.
const LEANS: Dictionary[Pose, float] = {Pose.LUNGE: 16.0, Pose.OPEN: 24.0, Pose.BOW: 58.0}
const SINKS: Dictionary[Pose, float] = {Pose.OPEN: 0.55}
## The arms' pace: a share of the way left a second; a blow's is the quicker.
const EASE := 9.0
const EASE_BLOW := 26.0
const FLASH_SEC := 0.08

const COAT := Color(0.035, 0.035, 0.045)
const STEEL := Color(0.12, 0.12, 0.14)
const PALE := Color(0.72, 0.72, 0.74)
const GILT := Color(0.42, 0.35, 0.22)
const ROD_OUT := Color(0.1, 0.1, 0.11)
const LIGHT_OUT := Color(0.05, 0.05, 0.055)

static var _materials: Dictionary[StringName, StandardMaterial3D] = {}


## One arm: its joints and its baton.
class Arm:
	var pair: int
	## +1 his right, -1 his left.
	var side: float
	var shoulder: Node3D
	var elbow: Node3D
	var wrist: Node3D
	var rod: MeshInstance3D
	var light: MeshInstance3D
	var angles: Vector4 = Vector4.ZERO


## His body (leans and sinks), its arms on it: top left, top right, middle left, ... bottom right.
var _figure: Node3D
var _arms: Array[Arm] = []
var _meshes: Array[MeshInstance3D] = []
var _shown: Pose = Pose.IDLE
var _side: int = 0
var _blow_left: float = 0.0
var _lit: Array[bool] = [true, true, true, true, true, true]
var _flash_left: float = 0.0
var _clock: float = 0.0
var _conducting: bool = false


func _ready() -> void:
	_figure = Node3D.new()
	_figure.name = "Figure"
	add_child(_figure)
	_body()
	for pair in PAIRS:
		for side: float in [-1.0, 1.0]:
			_arms.append(_arm(pair, side))
	_pose_arms(1.0)
	_show_lights()


# --- the fight's calls ---------------------------------------------------------

## The warning of `kind` begins, its blow in `seconds` (the hands reach the pose well before it). `side`: his hand
## (-1 left, +1 right) a wave is drawn with, or the way a cadenza goes.
func pose(kind: Pose, _seconds: float, side: int = 0) -> void:
	_shown = kind
	_side = side
	_blow_left = 0.0


## The blow itself of the pose shown, `seconds` long.
func strike(seconds: float) -> void:
	_blow_left = seconds


func rest() -> void:
	pose(Pose.IDLE, 0.0)


## On his podium: his hands beat the time as he rests.
func set_conducting(on: bool) -> void:
	_conducting = on


## `lit` pairs burn (3..0): they go out from the top down.
func set_pairs(lit: int) -> void:
	for index in _lit.size():
		_lit[index] = floori(index / 2.0) >= PAIRS - lit
	_show_lights()


## `lit` single batons burn (0..6), from the bottom up: the forte lights them one by one.
func set_batons(lit: int) -> void:
	for index in _lit.size():
		_lit[index] = index >= _lit.size() - lit
	_show_lights()


func flash() -> void:
	_flash_left = FLASH_SEC
	_whiten(true)


## His end: every light out, he sinks over `seconds`.
func break_last(seconds: float) -> void:
	set_batons(0)
	pose(Pose.OPEN, seconds)


# --- its motion --------------------------------------------------------------------

func _process(delta: float) -> void:
	delta *= WorldTime.of(self)
	_clock += delta
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_whiten(false)
	var quick := _blow_left > 0.0
	_blow_left = maxf(_blow_left - delta, 0.0)
	var share := 1.0 - exp(-(EASE_BLOW if quick else EASE) * delta)
	_pose_arms(share)
	var lean: float = LEANS.get(_shown, 0.0)
	var sink: float = SINKS.get(_shown, 0.0)
	_figure.rotation.x = lerpf(_figure.rotation.x, -deg_to_rad(lean), share)
	_figure.position.y = lerpf(_figure.position.y, -sink, share)


func _pose_arms(share: float) -> void:
	for index in _arms.size():
		var arm := _arms[index]
		var to := _angles_of(arm, _lit[index])
		arm.angles = arm.angles.lerp(to, share)
		arm.shoulder.rotation = Vector3(deg_to_rad(arm.angles.y), -arm.side * deg_to_rad(arm.angles.x), 0.0)
		arm.elbow.rotation = Vector3(deg_to_rad(arm.angles.w), -arm.side * deg_to_rad(arm.angles.z), 0.0)


func _angles_of(arm: Arm, lit: bool) -> Vector4:
	var row: Array = POSES[_shown][arm.pair]
	if _blow_left > 0.0 and BLOWS.has(_shown):
		row = BLOWS[_shown][arm.pair]
	if _shown == Pose.WAVE and arm.side == float(_side):
		row = FLUNG[arm.pair] if _blow_left > 0.0 else DRAWN[arm.pair]
	if not lit and _shown != Pose.FORTE:
		row = HANGING
	var out := Vector4(row[0] as float, row[1] as float, row[2] as float, row[3] as float)
	if _conducting and lit and _shown == Pose.IDLE:
		out.y += 14.0 * sin(_clock * 5.0 + float(arm.pair) * 1.3)
	return out


func _show_lights() -> void:
	for index in _arms.size():
		_arms[index].rod.material_override = _material(&"rod_lit" if _lit[index] else &"rod")
		_arms[index].light.material_override = _material(&"light" if _lit[index] else &"light_out")
		_arms[index].light.scale = Vector3.ONE * (1.0 if _lit[index] else 0.55)


func _whiten(on: bool) -> void:
	for mesh in _meshes:
		mesh.material_overlay = _material(&"flash") if on else null


# --- its parts ------------------------------------------------------------------------

## The coat to the floor, its shoulders, the shirt, the head, the mount of the steel arms on his back.
func _body() -> void:
	var coat := CylinderMesh.new()
	coat.bottom_radius = 0.42
	coat.top_radius = 0.17
	coat.height = 1.15
	coat.radial_segments = 14
	_mesh(_figure, "Coat", coat, &"coat", Vector3(0.0, 0.575, 0.06))
	_mesh(_figure, "Chest", _box(Vector3(0.42, 0.5, 0.26)), &"coat", Vector3(0.0, 1.35, 0.0))
	_mesh(_figure, "Shoulders", _box(Vector3(0.62, 0.09, 0.3)), &"coat", Vector3(0.0, 1.58, 0.0))
	_mesh(_figure, "Lapels", _box(Vector3(0.64, 0.03, 0.08)), &"gilt", Vector3(0.0, 1.62, -0.12))
	_mesh(_figure, "Shirt", _box(Vector3(0.12, 0.34, 0.02)), &"pale", Vector3(0.0, 1.42, -0.14))
	var head := SphereMesh.new()
	head.radius = 0.13
	head.height = 0.3
	_mesh(_figure, "Head", head, &"pale", Vector3(0.0, 1.84, -0.02))
	var hair := SphereMesh.new()
	hair.radius = 0.14
	hair.height = 0.26
	_mesh(_figure, "Hair", hair, &"coat", Vector3(0.0, 1.9, 0.03))
	_mesh(_figure, "Mount", _box(Vector3(0.24, 0.42, 0.12)), &"steel", Vector3(0.0, 1.45, 0.18))


func _arm(pair: int, side: float) -> Arm:
	var arm := Arm.new()
	arm.pair = pair
	arm.side = side
	var own := pair == MIDDLE
	var at := SHOULDERS[pair]
	arm.shoulder = _joint(_figure, "Shoulder", Vector3(at.x * side, at.y, at.z))
	arm.shoulder.name = "%s%s" % [["Top", "Middle", "Bottom"][pair], "Right" if side > 0.0 else "Left"]
	var thick := 0.11 if own else 0.075
	var skin: StringName = &"coat" if own else &"steel"
	_mesh(arm.shoulder, "Upper", _box(Vector3(thick, thick, UPPER)), skin, Vector3(0.0, 0.0, -UPPER * 0.5))
	arm.elbow = _joint(arm.shoulder, "Elbow", Vector3(0.0, 0.0, -UPPER))
	_mesh(arm.elbow, "Forearm", _box(Vector3(thick * 0.85, thick * 0.85, FOREARM)), skin, Vector3(0.0, 0.0, -FOREARM * 0.5))
	_mesh(arm.elbow, "Cuff", _box(Vector3(thick * 1.2, thick * 1.2, 0.05)), &"gilt", Vector3(0.0, 0.0, -FOREARM + 0.05))
	arm.wrist = _joint(arm.elbow, "Wrist", Vector3(0.0, 0.0, -FOREARM))
	_mesh(arm.wrist, "Hand", _box(Vector3(0.1, 0.07, 0.13)), &"pale", Vector3(0.0, 0.0, -0.05))
	arm.rod = _mesh(arm.wrist, "Baton", _box(Vector3(0.035, 0.035, BATON)), &"rod", Vector3(0.0, 0.0, -0.1 - BATON * 0.5))
	var ball := SphereMesh.new()
	ball.radius = LIGHT_RADIUS
	ball.height = LIGHT_RADIUS * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	arm.light = _mesh(arm.wrist, "Light", ball, &"light", Vector3(0.0, 0.0, -0.1 - BATON))
	return arm


static func _joint(under: Node3D, joint_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = joint_name
	node.position = at
	under.add_child(node)
	return node


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


func _mesh(under: Node3D, mesh_name: String, shape: PrimitiveMesh, skin: StringName, at: Vector3) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = mesh_name
	mesh.mesh = shape
	mesh.material_override = _material(skin)
	mesh.position = at
	under.add_child(mesh)
	_meshes.append(mesh)
	return mesh


## The figure's materials, made once and kept (docs/engineering.md §11.1); the body's wear the enemies' red line.
static func _material(id: StringName) -> StandardMaterial3D:
	if _materials.is_empty():
		for row: Array in [[&"coat", COAT], [&"steel", STEEL], [&"pale", PALE], [&"gilt", GILT]]:
			var skin := _flat(row[1] as Color)
			skin.next_pass = EnemyLine.passes()
			_materials[row[0] as StringName] = skin
		_materials[&"rod"] = _flat(ROD_OUT)
		_materials[&"light_out"] = _flat(LIGHT_OUT)
		_materials[&"rod_lit"] = _glow(Palette.DANGER)
		_materials[&"light"] = _glow(Palette.DANGER.lightened(0.25))
		_materials[&"flash"] = _glow(Color.WHITE)
	return _materials[id]


static func _flat(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = color
	out.roughness = 0.7
	return out


static func _glow(color: Color) -> StandardMaterial3D:
	var out := _flat(color)
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return out
