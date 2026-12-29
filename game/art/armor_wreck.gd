## The plates off a broken armour (BruteArmor, §8г.7): each flies out of it, turns flat as it falls and lies still on the
## floor, gone in GONE_SEC, shrinking away over its last FADE_SEC. The room's own, not the brute's: it lies where the
## armour broke though that very shot killed him, and goes with the room. No class_name: preload.
extends Node3D

## Dark steel with a light edge: on the floor a plate as light as it is worn reads as a scrap of paper.
const RIM := preload("res://art/armor_rim_lying.tres")
## Out of the armour and up, m/s, and what pulls them down: about 0.4 s in the air from a brute's height - from the
## camera above a longer flight reads as plates hanging.
const FLY_SPEED := 4.0
const FLY_UP := 1.0
const GRAVITY := 30.0
const GONE_SEC := 3.5
const FADE_SEC := 0.5
## A plate lies this clear of the walls, the things and the pits, its way out looked along by WAY_STEP.
const CLEAR := 0.2
const WAY_STEP := 0.2
## Broken over a pit: it falls this deep past the floor.
const PIT_DEPTH := 3.0


## A plate on its way or lying: where it is comes of its age alone, so it lands on the floor at any frame's step.
class Piece:
	var plate: Node3D
	var size: float
	var from: Transform3D
	## Lying flat: its turn, its middle's height.
	var flat: Quaternion
	var rest: float
	## Flat, m/s; seconds till it lies.
	var way: Vector3
	var air: float
	var age: float = 0.0

	func place() -> void:
		var t := minf(age, air)
		var at := from.origin + way * t + Vector3.UP * (FLY_UP * t - GRAVITY * t * t * 0.5)
		var turn := from.basis.get_rotation_quaternion().slerp(flat, t / air)
		if age >= air:
			at.y = rest
		var shown := clampf((GONE_SEC - age) / FADE_SEC, 0.01, 1.0)
		plate.global_transform = Transform3D(Basis(turn).scaled(Vector3.ONE * size * shown), at)


var _pieces: Array[Piece] = []


func _init() -> void:
	name = "ArmorWreck"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## `plate` of `size` comes off an armour round `centre` (its brute's place), in `arena` (null: no walls, a floor all over).
## This node is in the tree.
func fling(plate: Node3D, size: float, centre: Vector3, arena: Arena) -> void:
	var piece := Piece.new()
	piece.plate = plate
	piece.size = size
	piece.from = Transform3D(plate.global_basis.orthonormalized(), plate.global_position)
	plate.reparent(self, false)
	plate.visible = true
	var thick := _lay_flat(piece)
	var over_pit := arena != null and arena.drop_at(centre)
	piece.rest = -PIT_DEPTH if over_pit else thick * size * 0.5
	var fall := piece.from.origin.y - piece.rest
	piece.air = maxf((FLY_UP + sqrt(maxf(FLY_UP * FLY_UP + 2.0 * GRAVITY * fall, 0.0))) / GRAVITY, 0.05)
	var from := Flat.of(piece.from.origin)
	var middle := Flat.of(centre)
	var out := (from - middle).normalized() if from.distance_to(middle) > 0.01 else Vector3.FORWARD
	var reach := from.distance_to(middle) + FLY_SPEED * piece.air
	if arena != null and not over_pit:
		reach = _clear_way(arena, middle, out, reach)
	piece.way = (middle + out * reach - from) / piece.air
	_pieces.append(piece)
	piece.place()


## `piece` lying: its thinnest side up or down, whichever is the shorter turn. Its thickness, of size 1.
func _lay_flat(piece: Piece) -> float:
	var box := AABB()
	for node: Node in piece.plate.find_children("*", "MeshInstance3D", true, false) + [piece.plate]:
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		# On the brute it was culled by his body's box (CharacterVisual.adopt).
		mesh.custom_aabb = AABB()
		_edge(mesh)
		var own := piece.plate.global_transform.affine_inverse() * mesh.global_transform * mesh.mesh.get_aabb()
		box = box.merge(own) if box.has_volume() else own
	var turn := piece.from.basis.get_rotation_quaternion()
	var up := Vector3.ZERO
	up[box.get_shortest_axis_index()] = 1.0
	up = turn * up
	piece.flat = Quaternion(up, Vector3.UP if up.y >= 0.0 else Vector3.DOWN) * turn
	return box.get_shortest_axis_size()


## The steel of `mesh` (its own, BruteArmor) with the light at its edges alone.
static func _edge(mesh: MeshInstance3D) -> void:
	for surface: int in mesh.get_surface_override_material_count():
		var steel := mesh.get_surface_override_material(surface)
		if steel != null:
			steel.next_pass = RIM


## How far from `middle` along `out` a plate lands, `reach` m at most: short of a wall, a thing or a pit on its way.
func _clear_way(arena: Arena, middle: Vector3, out: Vector3, reach: float) -> float:
	var clear := 0.0
	while clear < reach:
		var next := minf(clear + WAY_STEP, reach)
		var at := arena.to_local(middle + out * next)
		if not arena.layout.is_free(Vector2(at.x, at.z), CLEAR):
			break
		clear = next
	return clear


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	for piece in _pieces:
		piece.age += delta
		if piece.age >= GONE_SEC:
			piece.plate.queue_free()
		else:
			piece.place()
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.age < GONE_SEC)
	if _pieces.is_empty():
		queue_free()
