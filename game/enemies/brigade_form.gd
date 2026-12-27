## A Brigade formation in a file of its own (§8у.15), the Brigade's child asked by its Form (Brigade.shapes):
## begin() lays it (places kept on the open floor), warn() its warning, link() its chain, places() its five's
## places, advance(step) true once done, drive() its places' speed. Its red telegraph lines while it gathers.
extends Node3D

## The telegraph's line: its width, its height over the floor, an arc's step (rad).
const LINE_WIDTH := 0.16
const LINE_HEIGHT := 0.04
const ARC_STEP := 0.06

## Its Brigade (its parent) and its own Form there.
var brigade: Brigade
var form: int = 0
var telegraph: MeshInstance3D
## One material for every formation's telegraph, made as the first Brigade comes in (engineering §11.1: not
## mid-fight); the star's circle's kind.
static var _glow: StandardMaterial3D


func _ready() -> void:
	brigade = get_parent() as Brigade
	telegraph = MeshInstance3D.new()
	telegraph.name = "Telegraph"
	telegraph.material_override = glow()
	telegraph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	telegraph.top_level = true
	telegraph.visible = false
	add_child(telegraph)


## The telegraph's material: unshaded red (danger), seen through a column too (§8як.11).
static func glow() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.albedo_color = Palette.DANGER
		SeeThrough.show_through(_glow, Palette.DANGER)
	return _glow


func _physics_process(_delta: float) -> void:
	if telegraph != null:
		telegraph.visible = brigade != null and brigade.form == form and not brigade.running and brigade.is_active() and not brigade.is_falling()


## The formation's own: as it is laid, its warning, its chain, its places, its run.
func begin() -> void:
	pass


func warn() -> float:
	return 0.5


func link() -> void:
	pass


func places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for worker in brigade.workers:
		out.append(worker.global_position)
	return out


## How far off the walls and the room's things worker `index`'s place is kept: its body and a little room.
func room_of(index: int) -> float:
	return brigade.open_floor.body_of(index)


## The hero nearer the foreman than this is shoved off now (StarPush; 0 - nobody).
func shove_from() -> float:
	return 0.0


## The way he is shoved, `away` straight off the foreman.
func shove_way(away: Vector3) -> Vector3:
	return away


func advance(_step: float) -> bool:
	return true


func drive() -> float:
	return 1.0


## A flat unit way at `angle` (the Brigade's measure: x = cos, z = sin).
static func way(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


## The angle of a flat way.
static func angle_of(along: Vector3) -> float:
	return atan2(along.z, along.x)


## Points of an arc round `middle` at `radius`, from angle `from` to `to`.
static func arc(middle: Vector3, radius: float, from: float, to: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var steps := maxi(ceili(absf(to - from) / ARC_STEP), 1)
	for index in steps + 1:
		out.append(middle + way(lerpf(from, to, float(index) / float(steps))) * radius)
	return out


## The telegraph drawn anew: each of `lines` (flat points, world) a red strip LINE_WIDTH
## wide on the floor (both its faces: no culling on the shared material).
func draw(lines: Array[PackedVector3Array]) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for points in lines:
		for index in points.size() - 1:
			var a := Vector3(points[index].x, LINE_HEIGHT, points[index].z)
			var b := Vector3(points[index + 1].x, LINE_HEIGHT, points[index + 1].z)
			if a.distance_to(b) < 0.001:
				continue
			var side := (b - a).cross(Vector3.UP).normalized() * LINE_WIDTH * 0.5
			for corner: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
				tool.add_vertex(corner)
			for corner: Vector3 in [a - side, b + side, a + side, a - side, b - side, b + side]:
				tool.add_vertex(corner)
	telegraph.mesh = tool.commit()
	telegraph.global_transform = Transform3D.IDENTITY


## A chain piece's length while it runs (as the star's spokes): as long as its two places
## apart, never shorter than its span (never stretched by a wall), between `least` and `most`.
static func fit(chain: BrigadeChain, apart: float, least: float, most: float) -> void:
	chain.length = clampf(maxf(apart, chain.span()), least, most)
