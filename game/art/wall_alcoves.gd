## A room's wall opened to the rooms its own look has past it (RoomLayout.alcoves): the wall's body stays whole, its one
## mesh gives way to pieces between the openings, each with the arena's doorways cut through it.
## No class_name: preload("res://art/wall_alcoves.gd").
extends RefCounted

const WALL_HOLES := preload("res://rooms/wall_holes.gd")
## The way into the room -> the wall's body.
const WALLS: Dictionary[Vector2, NodePath] = {
	Vector2.DOWN: ^"WallNorth", Vector2.RIGHT: ^"WallWest", Vector2.LEFT: ^"WallEast",
}


## The wall one enters the room by going `inward` from opened to those of `rooms` past it, its pieces put under `holder`.
static func open(holder: Node3D, geometry: Node3D, layout: RoomLayout, inward: Vector2, rooms: Array[Rect2]) -> void:
	var wall := geometry.get_node_or_null(WALLS[inward]) as Node3D
	if wall == null:
		return
	var material: Material = null
	for node: MeshInstance3D in wall.find_children("*", "MeshInstance3D", false, false):
		material = node.material_override
		node.visible = false
	# Along the wall: the world's x of the far wall, the world's z of a side one.
	var along := Vector2(absf(inward.y), absf(inward.x))
	var face := -inward * layout.size * 0.5
	var half := (layout.size * 0.5).dot(along)
	var cuts: Array[Vector2] = []
	for room in rooms:
		if (room.get_center() - face).dot(inward) < 0.0 and absf(room.get_center().dot(along)) < half:
			cuts.append(Vector2(room.position.dot(along), room.end.dot(along)))
	cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	# The far wall holds the corners.
	var end := half + (ArenaFrame.WALL_THICKNESS if inward == Vector2.DOWN else 0.0)
	cuts.append(Vector2(end, end))
	var from := -end
	for cut in cuts:
		_piece(holder, layout, material, inward, along, from, cut.x)
		from = cut.y


## The wall's piece from `from` to `to` along it, its doorways through it.
static func _piece(holder: Node3D, layout: RoomLayout, material: Material, inward: Vector2, along: Vector2, from: float, to: float) -> void:
	if to - from <= 0.01:
		return
	var middle := (from + to) * 0.5
	var turn := atan2(inward.x, inward.y)
	# The piece's own x in the room (WALL_HOLES: its face is +Z, to the room).
	var own := Vector2(cos(turn), -sin(turn))
	var face := -inward * layout.size * 0.5
	var holes: Array[Vector2] = []
	for door in layout.doors:
		var place := door.dot(along)
		if absf((door - face).dot(inward)) < 0.01 and place > from and place < to:
			holes.append(Vector2((place - middle) * along.dot(own), Door.WIDTH))
	var mesh := MeshInstance3D.new()
	mesh.name = "WallPiece%d" % holder.get_child_count()
	mesh.mesh = WALL_HOLES.mesh(Vector3(to - from, ArenaFrame.WALL_HEIGHT, ArenaFrame.WALL_THICKNESS), holes, Door.HEIGHT)
	mesh.material_override = material
	var at := face - inward * ArenaFrame.WALL_THICKNESS * 0.5 + along * middle
	mesh.position = Vector3(at.x, ArenaFrame.WALL_HEIGHT * 0.5, at.y)
	mesh.rotation.y = turn
	holder.add_child(mesh)
