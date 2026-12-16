## Task 68.5 (the author, 16 Dec: «возьми маятник и ножницы и добавь обе, а там посмотрим»; rules §8у.15): a
## formation of the Brigade's in a file of its own - the Brigade's child, asked by its Form (Brigade.shapes):
## - begin() as it is laid (its middle the Brigade's `_middle`: the places are kept on the open floor, drawn in
##   toward it, as the star's and the ring's), warn() its warning's seconds, link() its chain's pieces;
## - places() its five's places now (Brigade.workers' order);
## - advance(step) as it runs (`step` the seconds × the Brigade's pace) - true once it is done (a break then);
## - drive() the speed its places move at now (m/s at the pace).
## Its telegraph - red lines on the floor (danger, as the star's circle) - while it gathers.
extends Node3D

## The telegraph's line: its width, its height over the floor, an arc's step (rad).
const LINE_WIDTH := 0.16
const LINE_HEIGHT := 0.04
const ARC_STEP := 0.06

## Its Brigade (its parent) and its own Form there.
var brigade: Brigade
var form: int = 0
var telegraph: MeshInstance3D
## One material for every formation's telegraph, made as the first Brigade comes in
## (rules engineering §7: not mid-fight); the star's circle's kind.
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
