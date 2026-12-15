## Task 35.7 (slice 4; tasks/35-neighbours.md): the fixer off shift - the enemy's
## model (art/characters/fixer) not at work. He sits on a crate (the doctor's
## hands_thighs, its hips' way all its own; the crate fitted under his hips); his
## pack off his back, stood on
## the floor beside him - its triangles cut from his body (all on Spine2 since 28
## §2: behind his spine or over his head) into a mesh of their own; his visor and
## the pack's lamp out (no emission map; OFF_SHIFT_PICTURE: his picture's red
## greyed, his light grey suit a faded khaki - made once from his own picture, no
## Meshy). Task 38.9 (the author: «мелкие наверное вообще убрать»): no kefir by
## his feet any more. No class_name:
## preload("res://art/off_shift_look.gd").
extends "res://art/neighbour_look.gd"

const OFF_SHIFT_PICTURE := "res://art/characters/fixer/off_shift.jpg"
## His crate under his hips: its top this far below them (metres), its size.
const SEAT_BELOW := 0.1
const SEAT := Vector2(0.62, 0.46)
const SEAT_PROP := "crate_scrap"
## Task 39 (the author on the tour: «парят»; QA's seated measure): an upturned
## crate_scrap's planks lie 12 cm under its rim, and the crate was fitted before his
## stand's lift (10 cm) - he sat 32 cm over the planks. Fitted after the lift now
## (_ground), a board laid flush on its rim his seat, in the crate's own paint: its
## thickness, its margin in from the rim's edge; the rim's vertices this far under
## its top (its box is wider than its rim: Meshy's crate).
const BOARD := 0.025
const BOARD_IN := 0.015
const RIM_BAND := 0.1
## His pack this far to his side, on the floor.
const PACK_SIDE := 0.75
const SPINE := "mixamorig_Spine2"
const HEAD_TOP := "mixamorig_HeadTop_End"

var pack: MeshInstance3D
var seat: Node3D


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null:
		return
	_unpack()


## His crate under his hips once his stand is on the floor (CharacterVisual's lift).
func _ground() -> void:
	super._ground()
	_seat_me()


## His seat under his hips as his clip has them now: the crate, its rim BOARD's
## thickness under SEAT_BELOW, the board on it as wide as its rim.
func _seat_me() -> void:
	if not has_model() or skeleton == null or seat != null:
		return
	animation_player.advance(0.0)
	var hips := skeleton.find_bone("mixamorig_Hips")
	var under := Vector3(0.0, 0.45, 0.0)
	if hips >= 0:
		under = global_transform.affine_inverse() * (skeleton.global_transform * skeleton.get_bone_global_pose(hips).origin)
	seat = EnvTarget._model(SEAT_PROP, Vector3(SEAT.x, maxf(under.y - SEAT_BELOW - BOARD, 0.2), SEAT.y))
	if seat == null:
		return
	seat.name = "Seat"
	seat.position = Vector3(under.x, 0.0, under.z)
	add_child(seat)
	# The board on the crate's rim as it came out (its fit keeps its proportions).
	var rim := _rim(seat)
	if rim.size == Vector3.ZERO:
		return
	var board := MeshInstance3D.new()
	board.name = "Board"
	var box := BoxMesh.new()
	box.size = Vector3(maxf(rim.size.x - BOARD_IN * 2.0, 0.1), BOARD, maxf(rim.size.z - BOARD_IN * 2.0, 0.1))
	var crate := seat.find_children("*", "MeshInstance3D", true, false)
	if not crate.is_empty():
		box.material = (crate[0] as MeshInstance3D).get_active_material(0)
	board.mesh = box
	board.position = Vector3(rim.get_center().x, rim.end.y + BOARD * 0.5, rim.get_center().z)
	seat.add_child(board)


## The crate's rim in `seat`'s space: its vertices within RIM_BAND of its top, their box.
static func _rim(seat: Node3D) -> AABB:
	var points := PackedVector3Array()
	var top := -INF
	for node in seat.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var to_seat := seat.global_transform.affine_inverse() * mesh.global_transform if mesh.is_inside_tree() else mesh.transform
		var parent := mesh.get_parent()
		while not mesh.is_inside_tree() and parent != null and parent != seat:
			to_seat = (parent as Node3D).transform * to_seat
			parent = parent.get_parent()
		for surface in mesh.mesh.get_surface_count():
			for v: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at := to_seat * v
				points.append(at)
				top = maxf(top, at.y)
	var rim := AABB()
	var first := true
	for at in points:
		if at.y >= top - RIM_BAND:
			rim = AABB(at, Vector3.ZERO) if first else rim.expand(at)
			first = false
	return rim


## His picture off shift, no emission (NeighbourLook._lift's copy).
func _dress(lifted: BaseMaterial3D) -> void:
	if ResourceLoader.exists(OFF_SHIFT_PICTURE):
		lifted.albedo_texture = load(OFF_SHIFT_PICTURE)
	lifted.emission_enabled = false
	lifted.emission_texture = null


## His pack's triangles cut from his skinned body into a mesh of their own, stood
## on the floor at his side, upright as it hung on him.
func _unpack() -> void:
	var skinned: MeshInstance3D = null
	for node in model.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).skin != null:
			skinned = node
	var spine := skeleton.find_bone(SPINE)
	var head_top := skeleton.find_bone(HEAD_TOP)
	if skinned == null or spine < 0 or head_top < 0:
		return
	var spine_at := _bind(skinned, spine).affine_inverse().origin
	var top_y := _bind(skinned, head_top).affine_inverse().origin.y
	var body := ArrayMesh.new()
	var bag := ArrayMesh.new()
	var low := Vector3.INF
	var high := -Vector3.INF
	for surface in skinned.mesh.get_surface_count():
		var arrays := skinned.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / maxi(points.size(), 1)
		var on_pack := PackedByteArray()
		on_pack.resize(points.size())
		for k in points.size():
			var spine_share := 0.0
			for j in per:
				if bones[k * per + j] == spine:
					spine_share += weights[k * per + j]
			var at := points[k]
			on_pack[k] = 1 if spine_share > 0.99 and (at.z < spine_at.z - 0.06 or at.y > top_y + 0.03) else 0
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		var cut := PackedInt32Array()
		for t in range(0, indices.size(), 3):
			if on_pack[indices[t]] == 1 and on_pack[indices[t + 1]] == 1 and on_pack[indices[t + 2]] == 1:
				cut.append_array([indices[t], indices[t + 1], indices[t + 2]])
				for j in 3:
					low = low.min(points[indices[t + j]])
					high = high.max(points[indices[t + j]])
			else:
				kept.append_array([indices[t], indices[t + 1], indices[t + 2]])
		arrays[Mesh.ARRAY_INDEX] = kept
		body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if not cut.is_empty():
			bag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _compact(arrays, cut))
	skinned.mesh = body
	if bag.get_surface_count() == 0:
		return
	pack = MeshInstance3D.new()
	pack.name = "Pack"
	pack.mesh = bag
	pack.material_override = skinned.material_override
	pack.layers = skinned.layers
	pack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Its mesh's space to his look's: as the body's mesh at rest, then down to the
	# floor beside him (its bottom on it, its middle at PACK_SIDE).
	var to_look := global_transform.affine_inverse() * skinned.global_transform
	var box := to_look * AABB(low, high - low)
	pack.transform = Transform3D(to_look.basis, to_look.origin + Vector3(PACK_SIDE - box.get_center().x, -box.position.y, -box.get_center().z))
	add_child(pack)


func _bind(mesh: MeshInstance3D, bone: int) -> Transform3D:
	for i in mesh.skin.get_bind_count():
		if mesh.skin.get_bind_bone(i) == bone or mesh.skin.get_bind_name(i) == StringName(skeleton.get_bone_name(bone)):
			return mesh.skin.get_bind_pose(i)
	return skeleton.get_bone_global_rest(bone).affine_inverse()


## `arrays` of only the vertices `indices` use (renumbered), no skin: the pack's
## own mesh (its box its own, not the whole body's).
static func _compact(arrays: Array, indices: PackedInt32Array) -> Array:
	var new_of: Dictionary = {}
	var order := PackedInt32Array()
	var renumbered := PackedInt32Array()
	for index in indices:
		if not new_of.has(index):
			new_of[index] = order.size()
			order.append(index)
		renumbered.append(new_of[index])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		var source: Variant = arrays[kind]
		if source == null:
			continue
		var picked: Variant = source.duplicate()
		picked.resize(order.size())
		for k in order.size():
			picked[k] = source[order[k]]
		out[kind] = picked
	var tangents: Variant = arrays[Mesh.ARRAY_TANGENT]
	if tangents != null:
		var picked := PackedFloat32Array()
		picked.resize(order.size() * 4)
		for k in order.size():
			for j in 4:
				picked[k * 4 + j] = tangents[order[k] * 4 + j]
		out[Mesh.ARRAY_TANGENT] = picked
	out[Mesh.ARRAY_INDEX] = renumbered
	return out
