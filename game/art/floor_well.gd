## §8яр.1 (task 40.7, the author on the snitch's landing: «если слева от него
## лестница вниз — она выглядит ужаснейше»; the lead's Meshy flight, 7a10351e,
## «площадку ставь вровень с полом, пролёт уходит вниз, в полу вырез»): a room's
## well - its layout's meta WELL_META, a Rect2 in its x, z. The floor's look cut
## round it: the Floor block's mesh hidden, the floor in pieces round the well
## in its own material (world-mapped: no seam); its body whole (the well is the
## room's kit's obstacle: nobody walks or falls in; rules 2.13 of task 41 - a
## dash over a hole - untouched: no hole to the game). The well's
## walls and bottom dark concrete DEPTH down - the flight's steps go down into it.
extends RefCounted

const WELL_META := &"floor_well"
const DEPTH := 2.0
const COLOR_WELL := Color(0.1, 0.1, 0.11)
const NAME := "FloorWell"


## Cuts `layout`'s well into the floor of `geometry` (the arena's), its look under
## `look`. 0 with no well.
static func dress(layout: RoomLayout, geometry: Node3D, look: Node3D) -> int:
	if layout == null or not layout.has_meta(WELL_META) or geometry == null:
		return 0
	var floor := geometry.get_node_or_null(^"Floor") as Node3D
	if floor == null:
		return 0
	var shown: MeshInstance3D = null
	for node in floor.find_children("*", "MeshInstance3D", false, false):
		shown = node as MeshInstance3D
	if shown == null or shown.mesh is not BoxMesh:
		return 0
	var well: Rect2 = layout.get_meta(WELL_META)
	var box := shown.mesh as BoxMesh
	var material: Material = shown.material_override if shown.material_override != null else box.material
	var top := floor.position.y + box.size.y * 0.5
	var whole := Rect2(Vector2(floor.position.x, floor.position.z) - Vector2(box.size.x, box.size.z) * 0.5, Vector2(box.size.x, box.size.z))
	shown.visible = false
	var holder := Node3D.new()
	holder.name = NAME
	look.add_child(holder)
	var pieces := _round(whole, well)
	for index in pieces.size():
		var slab := _slab(pieces[index], top, box.size.y, material)
		slab.name = "Floor%d" % index
		holder.add_child(slab)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = COLOR_WELL
	dark.roughness = 0.95
	var mid := well.get_center()
	var depth_mid := top - DEPTH * 0.5
	# Its four walls (their faces inward), its bottom.
	var parts := 0
	for side: Array in [
		[Vector3(well.position.x, depth_mid, mid.y), Vector3(0.04, DEPTH, well.size.y)],
		[Vector3(well.end.x, depth_mid, mid.y), Vector3(0.04, DEPTH, well.size.y)],
		[Vector3(mid.x, depth_mid, well.position.y), Vector3(well.size.x, DEPTH, 0.04)],
		[Vector3(mid.x, depth_mid, well.end.y), Vector3(well.size.x, DEPTH, 0.04)],
		[Vector3(mid.x, top - DEPTH, mid.y), Vector3(well.size.x, 0.04, well.size.y)],
	]:
		var mesh := BoxMesh.new()
		mesh.size = side[1]
		mesh.material = dark
		var part := MeshInstance3D.new()
		part.name = "Wall%d" % parts
		parts += 1
		part.mesh = mesh
		part.position = side[0]
		holder.add_child(part)
	return 1


## The floor's top `rect` at `top`, `thick` down, in `material`.
static func _slab(rect: Rect2, top: float, thick: float, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(rect.size.x, thick, rect.size.y)
	var slab := MeshInstance3D.new()
	slab.name = "Floor"
	slab.mesh = mesh
	slab.material_override = material
	slab.position = Vector3(rect.get_center().x, top - thick * 0.5, rect.get_center().y)
	return slab


## `whole` without `hole`: up to four rectangles (its rows north and south of the
## hole, its pieces west and east of it between them).
static func _round(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	var cut := whole.intersection(hole)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		return [whole] as Array[Rect2]
	var out: Array[Rect2] = []
	if cut.position.y > whole.position.y:
		out.append(Rect2(whole.position.x, whole.position.y, whole.size.x, cut.position.y - whole.position.y))
	if cut.end.y < whole.end.y:
		out.append(Rect2(whole.position.x, cut.end.y, whole.size.x, whole.end.y - cut.end.y))
	if cut.position.x > whole.position.x:
		out.append(Rect2(whole.position.x, cut.position.y, cut.position.x - whole.position.x, cut.size.y))
	if cut.end.x < whole.end.x:
		out.append(Rect2(cut.end.x, cut.position.y, whole.end.x - cut.end.x, cut.size.y))
	return out
