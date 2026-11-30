## The lift shaft in the look of the gutted flat (D-037): a dark well going down
## through a hole in the floor instead of a black sheet on it. The floor is drawn
## round the hole in four thin slabs of its own material (the Floor's box is hidden;
## its body stays whole); the well's walls go PIT_DEPTH down, dark at the top
## and black below, onto a black bottom. The white and black edge of the shaft
## stays where it is (rules §2.12). It only draws: the shaft's body, the edge
## that keeps walkers out and the fall stay the Arena's.
class_name ShaftLook
extends RefCounted

const PIT_DEPTH := 3.0
## The slabs round the hole are this thin: a thick one shows its tiled side down
## the well, where its dark wall should be.
const SLAB := 0.05
const COLOR_TOP := Color(0.13, 0.135, 0.15)
const COLOR_DEEP := Color(0.0, 0.0, 0.0)
const FLOOR_NAME := "AroundShaft"
const WELL_NAME := "Well"


## Dresses the shaft of `layout` in `geometry` (with its Floor and Shaft
## bodies): the floor gets its hole, `look` the well. Nothing without a shaft.
static func dress(layout: RoomLayout, geometry: Node3D, look: Node3D) -> bool:
	if not layout.has_shaft():
		return false
	var floor_body := geometry.get_node_or_null(^"Floor") as Node3D
	var shaft_body := geometry.get_node_or_null(^"Shaft") as Node3D
	if floor_body == null or shaft_body == null:
		return false
	var floor_meshes := floor_body.find_children("*", "MeshInstance3D", false, false)
	if floor_meshes.is_empty():
		return false
	var floor_mesh := floor_meshes[0] as MeshInstance3D
	var slab := floor_mesh.mesh as BoxMesh
	if slab == null:
		return false
	# The floor's box in the room: its top at y = 0.
	var floor_size := slab.size
	var floor_centre := floor_body.position + floor_mesh.position
	var top := floor_centre.y + floor_size.y * 0.5
	var outer := Rect2(floor_centre.x - floor_size.x * 0.5, floor_centre.z - floor_size.z * 0.5, floor_size.x, floor_size.z)
	var hole := layout.shaft
	# The slabs hang under the Floor's body, in its space, the floor's material on them.
	var around := Node3D.new()
	around.name = FLOOR_NAME
	floor_body.add_child(around)
	for piece: Rect2 in _around(outer, hole):
		if piece.size.x <= 0.001 or piece.size.y <= 0.001:
			continue
		var box := BoxMesh.new()
		box.size = Vector3(piece.size.x, SLAB, piece.size.y)
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.material_override = floor_mesh.material_override
		mesh.position = Vector3(
			piece.get_center().x - floor_body.position.x, top - SLAB * 0.5 - floor_body.position.y, piece.get_center().y - floor_body.position.z
		)
		around.add_child(mesh)
	floor_mesh.visible = false
	# The black sheet the grey room draws over the hole gives way to the well.
	var pit := shaft_body.get_node_or_null(^"Pit") as MeshInstance3D
	if pit != null:
		pit.visible = false
	look.add_child(_well(hole, top))
	return true


## The floor round `hole` inside `outer`: the strips north and south of it the
## whole width, the pieces west and east of it its depth.
static func _around(outer: Rect2, hole: Rect2) -> Array[Rect2]:
	return [
		Rect2(outer.position.x, outer.position.y, outer.size.x, hole.position.y - outer.position.y),
		Rect2(outer.position.x, hole.end.y, outer.size.x, outer.end.y - hole.end.y),
		Rect2(outer.position.x, hole.position.y, hole.position.x - outer.position.x, hole.size.y),
		Rect2(hole.end.x, hole.position.y, outer.end.x - hole.end.x, hole.size.y),
	]


## Four walls down from the edge of `hole` at height `top`, facing in, and a
## black bottom: dark grey at the top, black below.
static func _well(hole: Rect2, top: float) -> MeshInstance3D:
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [
		Vector2(hole.position.x, hole.position.y), Vector2(hole.end.x, hole.position.y),
		Vector2(hole.end.x, hole.end.y), Vector2(hole.position.x, hole.end.y),
	]
	var bottom := top - PIT_DEPTH
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var a_top := Vector3(a.x, top, a.y)
		var b_top := Vector3(b.x, top, b.y)
		var a_low := Vector3(a.x, bottom, a.y)
		var b_low := Vector3(b.x, bottom, b.y)
		for vertex: Array in [[a_top, COLOR_TOP], [b_top, COLOR_TOP], [b_low, COLOR_DEEP], [a_top, COLOR_TOP], [b_low, COLOR_DEEP], [a_low, COLOR_DEEP]]:
			shape.surface_set_color(vertex[1])
			shape.surface_add_vertex(vertex[0])
	for vertex: Vector2 in [corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]]:
		shape.surface_set_color(COLOR_DEEP)
		shape.surface_add_vertex(Vector3(vertex.x, bottom, vertex.y))
	shape.surface_end()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	# The colours above are as seen on the screen, not linear.
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var well := MeshInstance3D.new()
	well.name = WELL_NAME
	well.mesh = shape
	well.material_override = material
	well.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return well
