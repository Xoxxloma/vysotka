## The words of a room's painted door signs (DoorStencil) kept off one another and off the pictograms: a word lies under
## its own pictogram, moved along its line or a line further off when a neighbour's sign is there (the residents'
## rooms: a door in the north wall, one in the east wall by it). The arrows stay. No class_name: preload it.
extends RefCounted

## The names of a sign's nodes under its door: the sign, its pictogram, its word, a decree's before the decree's id.
const SIGN := "DoorStencil"
const ICON := "Icon"
const WORD := "Word"
const DECREE_PREFIX := "Decree_"
## A word's height and the floor between it and its pictogram, m.
const HIGH := 0.32
const GAP := 0.1
## The least floor between a word and another sign, m.
const CLEAR := 0.08
## How a word is moved: by this much at once, this far at most; the lines past its own, one's cost in metres.
const STEP := 0.05
const MOST := 1.6
const LINES := 3
const LINE_COST := 0.5
## Wider than any room, m.
const ROOM_MOST := 1000.0


## Where a word lies under its pictogram (its middle `icon`, its side `size`) with no neighbour in the way.
static func under(icon: Vector3, size: float) -> Vector3:
	return icon + Vector3(0.0, 0.0, (size + HIGH) * 0.5 + GAP)


## Lays the words of the signs seen now on `room`'s doors (its children), each under its pictogram, the first door's
## first.
static func settle(room: Node3D) -> void:
	var signs: Array[Node3D] = []
	var taken: Array[Rect2] = []
	var ground := Rect2(-ROOM_MOST, -ROOM_MOST, ROOM_MOST * 2.0, ROOM_MOST * 2.0)
	for door in room.get_children():
		var painted := door.get_node_or_null(SIGN) as Node3D
		if painted == null or not painted.visible or painted.get_node_or_null(ICON) == null:
			continue
		signs.append(painted)
		ground = ground.intersection(_before(door as Node3D))
		for part in painted.get_children():
			if part.name == ICON or String(part.name).begins_with(DECREE_PREFIX):
				taken.append(floor_of(painted, part as MeshInstance3D))
	for painted in signs:
		var word := painted.get_node_or_null(WORD) as MeshInstance3D
		if word == null:
			continue
		var icon := painted.get_node(ICON) as MeshInstance3D
		word.position = under(icon.position, icon.mesh.get_aabb().size.y)
		word.position += _aside(painted, word, taken, ground, HIGH + GAP)
		taken.append(floor_of(painted, word))


## The floor on the room's side of `door`'s wall.
static func _before(door: Node3D) -> Rect2:
	var into := door.basis.z
	var middle := Vector2(door.position.x, door.position.z) + Vector2(into.x, into.z) * ROOM_MOST * 2.0
	return Rect2(middle, Vector2.ZERO).grow(ROOM_MOST * 2.0)


## The least move of `word` along its line (x) and off it (z) that keeps it off `taken` on the `ground`; none when
## there is none.
static func _aside(painted: Node3D, word: MeshInstance3D, taken: Array[Rect2], ground: Rect2, line: float) -> Vector3:
	var own := floor_of(painted, word).grow(CLEAR)
	var door := painted.get_parent() as Node3D
	var best := Vector3.ZERO
	var least := INF
	for row in LINES:
		for step in roundi(MOST / STEP) + 1:
			var cost := step * STEP + row * LINE_COST
			if cost >= least:
				break
			for side: float in [1.0, -1.0]:
				var move := Vector3(side * step * STEP, 0.0, row * line)
				var over := door.basis * move
				var there := Rect2(own.position + Vector2(over.x, over.z), own.size)
				if cost < least and ground.encloses(there) and not taken.any(func(other: Rect2) -> bool: return there.intersects(other)):
					least = cost
					best = move
	return best


## The floor `part` of the sign `painted` (a pictogram, a decree, a word with its letters) lies on, in its room's plane.
static func floor_of(painted: Node3D, part: MeshInstance3D) -> Rect2:
	var place := (painted.get_parent() as Node3D).transform * painted.transform * part.transform
	var boxes: Array[AABB] = []
	if part.mesh != null:
		boxes.append(place * part.mesh.get_aabb())
	for node in part.get_children():
		var letter := node as MeshInstance3D
		boxes.append(place * letter.transform * letter.mesh.get_aabb())
	if boxes.is_empty():
		return Rect2(place.origin.x, place.origin.z, 0.0, 0.0)
	var box := boxes[0]
	for each in boxes:
		box = box.merge(each)
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
