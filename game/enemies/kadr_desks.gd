## The Kadrovik's desks (§8яэ.4): the places he sits at, by his hall's table (OfficeRooms.BOSS_DESKS), a desk of its own
## at each whether he is there or not - its look, its body (as an enemy's: nobody passes it on foot, a dash does) and
## its block of the clerks' ways. Knows his place now and draws the next one, never the one he sits at.
## No class_name: preload("res://enemies/kadr_desks.gd").
extends Node3D

const LOOK := preload("res://art/kadr_look.gd")
## A desk's body on the floor round its seat (XZ; he looks along -z): the desk, to the wall at his back, and the side
## leg at his left hand.
const BODY: Array[Rect2] = [Rect2(-1.7, 0.35, 3.3, 1.75), Rect2(-1.7, -1.15, 0.9, 1.5)]
const HEIGHT := 0.9
## A way over the floor is looked at this often (m).
const CROSS_STEP := 0.2
## Where on the floor before a desk his ride begins and ends (m off its seat): clear of its side leg.
const OUT: Array[float] = [2.2, 3.2, 4.2]


## One place: the seat in the world, the way he faces there, its desk.
class Place:
	extends RefCounted

	var at: Vector3
	var facing: Vector3
	var look: Node3D
	var body: StaticBody3D
	## The desk's body on the world's XZ.
	var solids: Array[Rect2] = []

	## The spots before the desk a ride may begin from and end at (OUT).
	func out() -> Array[Vector3]:
		var spots: Array[Vector3] = []
		for far: float in OUT:
			spots.append(at + facing * far)
		return spots


var places: Array[Place] = []
## His place now (an index of `places`).
var now: int = 0
var _arena: Arena
var _blocks: Array[Rect2] = []


func _init() -> void:
	name = "Desks"
	top_level = true


func _exit_tree() -> void:
	_unblock()


## The desks of `rows` ([seat, the way he faces (the hall's XZ), the side leg at his right hand]) stood in `arena`; he
## is at the `first`.
func lay(arena: Arena, rows: Array[Array], first: int) -> void:
	_arena = arena
	for row: Array in rows:
		var seat: Vector2 = row[0]
		var way: Vector2 = row[1]
		var mirrored: bool = row[2]
		var place := _stand(arena.to_global(Vector3(seat.x, 0.0, seat.y)), Vector3(way.x, 0.0, way.y), mirrored)
		for solid: Rect2 in place.solids:
			var corner := arena.to_local(Vector3(solid.position.x, 0.0, solid.position.y))
			_block(Rect2(Vector2(corner.x, corner.z), solid.size))
	now = clampi(first, 0, places.size() - 1)


## The one desk of a place with no table of his: at `at`, he facing `facing`.
func lay_one(at: Vector3, facing: Vector3) -> void:
	_stand(at, facing, false)


## His place now.
func his() -> Place:
	return places[now]


## True when `spot` is on a desk, or nearer than `margin` to one.
func covers(spot: Vector3, margin: float) -> bool:
	for place: Place in places:
		for solid: Rect2 in place.solids:
			if solid.grow(margin).has_point(Vector2(spot.x, spot.z)):
				return true
	return false


## True when a body `margin` wide each side goes over a desk from `from` to `to`.
func crosses(from: Vector3, to: Vector3, margin: float) -> bool:
	var steps := maxi(ceili(from.distance_to(to) / CROSS_STEP), 1)
	for i in steps + 1:
		if covers(from.lerp(to, float(i) / float(steps)), margin):
			return true
	return false


## The place he rides to next: any but his own, by `rng`; null - there is no other.
func draw(rng: RandomNumberGenerator) -> Place:
	if places.size() < 2:
		return null
	return places[(now + rng.randi_range(1, places.size() - 1)) % places.size()]


## He is at `place` now.
func sit_at(place: Place) -> void:
	now = places.find(place)


## His fall begins: the desks hold nobody and block no way.
func let_go() -> void:
	_unblock()
	for place: Place in places:
		place.body.collision_layer = 0


## The desks shrink away with him (KadrFall): `share` of their size left.
func shrink(share: float) -> void:
	for place: Place in places:
		place.look.scale = Vector3.ONE * share


func _stand(at: Vector3, facing: Vector3, mirrored: bool) -> Place:
	var place := Place.new()
	place.at = at
	place.facing = facing
	place.look = LOOK.desk(mirrored)
	place.body = _body(mirrored)
	for part: Node3D in [place.look, place.body]:
		add_child(part)
		part.global_position = at
		part.rotation.y = atan2(-facing.x, -facing.z)
	for part: Rect2 in _parts(mirrored):
		var box := place.body.global_transform * AABB(Vector3(part.position.x, 0.0, part.position.y), Vector3(part.size.x, HEIGHT, part.size.y))
		place.solids.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	places.append(place)
	return place


## BODY, or its mirror (the side leg at his right hand).
static func _parts(mirrored: bool) -> Array[Rect2]:
	if not mirrored:
		return BODY
	var out: Array[Rect2] = []
	for part: Rect2 in BODY:
		out.append(Rect2(-part.end.x, part.position.y, part.size.x, part.size.y))
	return out


static func _body(mirrored: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "DeskBody"
	body.collision_layer = Layers.ENEMY_BODY
	body.collision_mask = 0
	for part: Rect2 in _parts(mirrored):
		var box := BoxShape3D.new()
		box.size = Vector3(part.size.x, HEIGHT, part.size.y)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(part.get_center().x, HEIGHT * 0.5, part.get_center().y)
		body.add_child(shape)
	return body


## The clerks' ways round `rect` (the arena's XZ), as round a pile lying (FallingChunk).
func _block(rect: Rect2) -> void:
	_blocks.append(rect)
	_arena.layout.blocks.append(rect)
	if _arena.nav != null:
		_arena.nav.open(rect)


func _unblock() -> void:
	if is_instance_valid(_arena) and _arena.layout != null:
		for rect: Rect2 in _blocks:
			_arena.layout.blocks.erase(rect)
			if _arena.nav != null:
				_arena.nav.open(rect)
	_blocks.clear()
