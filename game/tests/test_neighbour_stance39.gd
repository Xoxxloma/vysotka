## Task 39 (the author on the neighbours' tour): 39.2 «модели все как будто парят над
## полом и немного болтаются, те которые стоят» - a standing neighbour's ankles stay
## put on the floor (his clip keeps its hips' way: they walked 9 cm round still hips
## and rose 2.5 cm), his head sways no more than before (his stand calmed, CALM);
## 39.1/40.10 «ключ у передовика не в руке» - the spanner through his fist; the radio
## ham (the lead's (а)) seated at his room's table, on his stool, his soles on the
## floor, his set on the table's top before him; the fixer on the board on his
## crate's rim (32 cm over its planks before); §8яр.1 -
## each neighbour's room says where he faces, where his things and those with him
## stand (Resident's layout meta, game-developer's rooms), as before without it.
extends TestCase

const SOURCE := &"test_neighbour_stance39"
const MAIN_SCENE := preload("res://main.tscn")
const NEIGHBOUR_LOOK := preload("res://art/neighbour_look.gd")
## The tour's rooms whose neighbours stand on a calm stand (the radio ham works his
## set kneeling, the granny holds still, the fixer sits).
const STANDING: Array[StringName] = [ResidentEvents.MOONSHINE, ResidentEvents.QUEUE, ResidentEvents.SNITCH, ResidentEvents.FOREMAN, ResidentEvents.STOREKEEPER, ResidentEvents.RED_CORNER]
const FEET: Array[String] = ["mixamorig_LeftFoot", "mixamorig_RightFoot"]
## A free foot's top (the lead's [РЕШЕНИЕ] 10 Dec, 39.2; QA's test_qa_tour39 FREE_FOOT).
const FREE_FOOT := 0.035

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene on the neighbours' tour, in the room of `event`.
func _in_the_room(event: StringName) -> Resident:
	if _scene == null:
		_knob(&"event/tour", 1.0)
		(load("res://main.gd") as GDScript).set(&"pending_seed", 3901)
		_scene = MAIN_SCENE.instantiate()
		add_node(_scene)
		await physics_frames(4)
		_director = _scene.get(&"director")
	for tier in [1, 2]:
		var stops: Array = NeighbourTour.STOPS[tier]
		if stops.has(event):
			(_director.get(&"_f1_part") as Node).call(&"start_tour", tier, 1)
			await physics_frames(2)
			_director.run.room = stops.find(event) + 1
			_director.call(&"_start_tier_room")
			await physics_frames(4)
	return _director.resident()


func _bone_at(look: CharacterVisual, bone_name: String) -> Vector3:
	var bone := look.skeleton.find_bone(bone_name)
	return look.skeleton.global_transform * look.skeleton.get_bone_global_pose(bone).origin if bone >= 0 else Vector3.INF


func test_standing_neighbours_ankles_stay_put_heads_calm() -> bool:
	for event in STANDING:
		var who := await _in_the_room(event)
		check(who != null, "control: %s in his room" % event)
		if who == null:
			continue
		var looks: Array[CharacterVisual] = []
		for node in who.find_children("*", "CharacterVisual", true, false):
			if (node as CharacterVisual).has_model():
				looks.append(node)
		check(not looks.is_empty(), "control: %s drawn" % event)
		var tracks := {}
		for step in 45:
			await physics_frames(4)
			for look in looks:
				for bone_name: String in FEET + ["mixamorig_Head"]:
					var key := "%s|%s" % [look.model_name, bone_name]
					if not tracks.has(key):
						tracks[key] = []
					tracks[key].append(_bone_at(look, bone_name))
		for key: String in tracks:
			var points: Array = tracks[key]
			var mean := Vector3.ZERO
			for p: Vector3 in points:
				mean += p
			mean /= float(points.size())
			var way := 0.0
			var low := INF
			var high := -INF
			for p: Vector3 in points:
				way = maxf(way, Vector2(p.x - mean.x, p.z - mean.z).length())
				low = minf(low, p.y)
				high = maxf(high, p.y)
			# 40.8 (the author: «стоят мертво»): the calm stand's (idle_breathing) head and heels as 39.2 left
			# them; the others' stands move him (look round, shift his weight, talk) by
			# design - a heel off the floor within a free foot's FREE_FOOT (QA's test_qa_tour39).
			var stand: String = NEIGHBOUR_LOOK.STANDS.get(key.get_slice("|", 0), NEIGHBOUR_LOOK.DEFAULT_CLIP)
			var calm := stand == NEIGHBOUR_LOOK.DEFAULT_CLIP
			if key.ends_with("Head"):
				if calm:
					check(way <= 0.05, "39.2 %s sways no more than before (≤ 5 cm): %.1f cm" % [key, way * 100.0])
			else:
				check(way <= 0.02, "39.2 %s stays put on the floor (≤ 2 cm): %.1f cm" % [key, way * 100.0])
				var rise := 0.01 if calm else FREE_FOOT
				check(high - low <= rise, "39.2 %s does not rise (≤ %.1f cm): %.1f cm" % [key, rise * 100.0, (high - low) * 100.0])
	return true


## 40.10 (the author a second time: «ключ не лежит в руке» - 39.1 had its handle in
## the palm's middle by an open hand): his right hand a fist in his model (its grip
## bone in the fist's hole, tools/models/rig/fist.py), his fingers round the hole;
## the spanner's handle through it - its axis through the grip, its top out past his
## little finger, its body forward and down from the fist. Read as drawn (the
## skeleton's update: his wrist bent by a modifier there).
func test_the_spanner_through_the_foreman_s_fist() -> bool:
	var who := await _in_the_room(ResidentEvents.FOREMAN)
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	var spanner := look.get_node_or_null(^"Held_spanner") as Node3D if look != null else null
	check(spanner != null, "control: the foreman's spanner")
	if spanner == null:
		return true
	var grip := look.skeleton.find_bone("mixamorig_RightGrip")
	check(grip >= 0, "40.10 his right hand closed in a fist (its grip bone)")
	if grip < 0:
		return true
	_fingers_round(look, grip)
	var drawn := [Transform3D()]
	var read := func() -> void:
		drawn[0] = look.skeleton.global_transform * look.skeleton.get_bone_global_pose(grip)
	look.skeleton.skeleton_updated.connect(read)
	for step in 4:
		await physics_frames(10)
		var at: Transform3D = drawn[0]
		var axis := -spanner.global_basis.y
		var off := (at.origin - spanner.global_position) - axis * axis.dot(at.origin - spanner.global_position)
		check(off.length() <= 0.005, "40.10 its handle through his fist's hole: %.1f cm off" % (off.length() * 100.0))
		check_near(spanner.global_position.distance_to(at.origin), float(NEIGHBOUR_LOOK.GRIP_OUT[&"spanner"]), "40.10 its top out past his little finger", 0.01)
		var below := rad_to_deg(asin(clampf(-axis.y, -1.0, 1.0)))
		check(below >= 25.0 and below <= 80.0, "40.10 it hangs down from his fist: %.0f degrees below level" % below)
		check(axis.dot(-look.global_basis.z) > 0.1, "40.10 forward of his fist, not back: %.2f" % axis.dot(-look.global_basis.z))
	look.skeleton.skeleton_updated.disconnect(read)
	return true


## His model's skin round the grip's hole (its rest, his mesh as made): within
## 4 cm of its axis, 3 cm along it, vertices on all four sides - the palm and the
## curled fingers round it, not an open hand by it.
func _fingers_round(look: CharacterVisual, grip: int) -> void:
	var sides := [0, 0, 0, 0]
	for mesh in look.body_meshes():
		if mesh.skin == null:
			continue
		var bind := -1
		for k in mesh.skin.get_bind_count():
			if String(mesh.skin.get_bind_name(k)) == look.skeleton.get_bone_name(grip):
				bind = k
		if bind < 0:
			continue
		var to_grip := mesh.skin.get_bind_pose(bind)
		for surface in mesh.mesh.get_surface_count():
			for p: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var q := to_grip * p
				if absf(q.y) < 0.03 and Vector2(q.x, q.z).length() < 0.04:
					sides[int(fposmod(atan2(q.z, q.x), TAU) / (PI * 0.5)) % 4] += 1
	check(sides.min() >= 3, "40.10 his fingers and palm round the hole on all four sides: %s" % [sides])


func test_the_radio_ham_sits_at_his_table() -> bool:
	var who := await _in_the_room(ResidentEvents.RADIO)
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	check(look != null and look.has_model(), "control: the radio ham drawn")
	if look == null or not look.has_model():
		return true
	var seat := look.get(&"seat") as Node3D
	var radio := look.get_node_or_null(^"Held_set") as Node3D
	check(seat != null, "39 his stool under him")
	check(radio != null, "39 his set on the table")
	if seat == null or radio == null:
		return true
	await _seated(look, "the radio ham")
	var set_box := _box(radio)
	for step in 3:
		await physics_frames(15)
		var hips := _bone_at(look, "mixamorig_Hips")
		var ahead := -look.global_basis.z
		var to_set := set_box.get_center() - hips
		check(Vector2(to_set.x, to_set.z).dot(Vector2(ahead.x, ahead.z)) >= 0.5, "39 his set before him: %.2f m" % Vector2(to_set.x, to_set.z).length())
	var desk := float(look.get(&"desk_top"))
	var layout := (_scene.get(&"arena") as Arena).layout
	if layout != null and layout.has_meta(Resident.DESK_META):
		desk = float(layout.get_meta(Resident.DESK_META))
		check_near(float(look.get(&"desk_top")), desk, "39 his table's top his room's (desk_top)", 0.001)
	check_near(set_box.position.y, desk, "39 his set on the table's top", 0.01)
	# The table's drawn face under it (a model's top is no table's face: 6bbfd660's
	# cloth lay at 0.617 under a 0.70 box - its dishes).
	var face := _face_under(set_box.get_center(), set_box.position.y + 0.05, look)
	check_near(face, set_box.position.y, "39 the table's drawn face under his set (not under the air)", 0.02)
	return true


## The highest drawn face under `at` (the floor plan) no higher than `ceiling`:
## a primitive's box top over it, a model's vertices within 0.12 m of it; `skip`'s
## meshes not counted.
func _face_under(at: Vector3, ceiling: float, skip: Node) -> float:
	var face := -INF
	for node in (_scene.get(&"arena") as Node).find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if skip.is_ancestor_of(mesh) or mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		if box.position.x > at.x or box.end.x < at.x or box.position.z > at.z or box.end.z < at.z:
			continue
		if mesh.mesh is PrimitiveMesh:
			if box.end.y <= ceiling:
				face = maxf(face, box.end.y)
			continue
		# A ray down onto its triangles (40.5, dev1: a Meshy desk's top is a few big
		# triangles, no vertex of it near the set - its apron's were taken, 2 cm low).
		face = maxf(face, _ray_mesh(Vector3(at.x, ceiling, at.z), mesh))
	return face


## The fixer off shift on his crate (39: he sat 32 cm over its planks - fitted
## before his stand's lift, its planks 12 cm under its rim): on the board on its rim.
func test_the_fixer_sits_on_his_crate() -> bool:
	var who := await _in_the_room(ResidentEvents.OFF_SHIFT)
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	check(look != null and look.has_model(), "control: the fixer drawn")
	if look != null and look.has_model():
		await _seated(look, "the fixer")
	return true


## `look` seated: his hips 4-16 cm over the seat's drawn face straight under them (a
## ray down onto its triangles: a seat's box top is no seat), his toes on the floor.
func _seated(look: CharacterVisual, who: String) -> void:
	var seat := look.get(&"seat") as Node3D
	check(seat != null, "39 %s's seat under him" % who)
	if seat == null:
		return
	for step in 6:
		await physics_frames(15)
		var hips := _bone_at(look, "mixamorig_Hips")
		var face := _ray_down(hips, seat)
		check(hips.y - face >= 0.04 and hips.y - face <= 0.16, "39 %s's hips on his seat (%.1f cm over its face)" % [who, (hips.y - face) * 100.0])
		for toe in ["mixamorig_LeftToe_End", "mixamorig_RightToe_End"]:
			var y := _bone_at(look, toe).y
			check(y >= -0.02 and y <= 0.07, "39 %s's %s on the floor: %.1f cm" % [who, toe, y * 100.0])


## The highest of `node`'s triangles straight under `from` (-INF: none).
func _ray_down(from: Vector3, node: Node3D) -> float:
	var hit := -INF
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		hit = maxf(hit, _ray_mesh(from, mesh))
	return hit


## The highest of `mesh`'s triangles straight under `from` (-INF: none).
func _ray_mesh(from: Vector3, mesh: MeshInstance3D) -> float:
	var hit := -INF
	if mesh.mesh != null:
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var count := indices.size() if not indices.is_empty() else vertices.size()
			for t in range(0, count - 2, 3):
				var corners: Array[Vector3] = []
				for k in 3:
					corners.append(mesh.global_transform * vertices[indices[t + k] if not indices.is_empty() else t + k])
				var at: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, corners[0], corners[1], corners[2])
				if at == null:
					at = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, corners[0], corners[2], corners[1])
				if at != null:
					hit = maxf(hit, (at as Vector3).y)
	return hit


## The meshes under `node`, one world box.
func _box(node: Node3D) -> AABB:
	var box := AABB()
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	for k in meshes.size():
		var mesh := meshes[k] as MeshInstance3D
		box = (mesh.global_transform * mesh.get_aabb()) if k == 0 else box.merge(mesh.global_transform * mesh.get_aabb())
	return box


func test_his_room_says_where_he_faces_and_his_things_stand() -> bool:
	var layout := RoomLayout.new()
	layout.set_meta(Resident.FACE_META, Vector2(3.0, -2.0))
	layout.set_meta(Resident.THING_META, Vector2(-2.5, 1.0))
	layout.set_meta(Resident.THING_YAW_META, -90.0)
	layout.set_meta(Resident.COMPANIONS_META, [Vector2(1.0, -1.0), Vector2(0.4, -0.2)] as Array[Vector2])
	var room := Node3D.new()
	add_node(room)
	var who := Resident.new().setup(ResidentEvents.QUEUE, "queue_woman", ResidentEvents.THINGS[ResidentEvents.QUEUE], null)
	who.layout = layout
	who.position = Vector3(1.5, 0.0, -1.5)
	room.add_child(who)
	who.face(Vector3(0.0, 0.0, 1.0))
	await physics_frames(3)
	var thing := who.thing_node()
	check(thing != null, "control: the queue's thing")
	if thing != null:
		check(thing.global_position.is_equal_approx(Vector3(-2.5, 0.0, 1.0)), "§8яр.1 his thing at his room's spot: %s" % thing.global_position)
		# A kit's yaw (ObstacleLook: turned by its minus) - -90 faces east, +X.
		var front := thing.global_basis * Vector3.BACK
		check(front.dot(Vector3.RIGHT) > 0.99, "§8яр.1 its turn the room's, a kit's: yaw -90 faces east: %s" % front)
		check(thing.is_in_group(Resident.THINGS_GROUP), "39.4 his thing in neighbour_things")
	var ahead := -(who.get_node(^"Look") as Node3D).global_basis.z
	var want := Vector3(3.0 - 1.5, 0.0, -2.0 + 1.5).normalized()
	check(ahead.dot(want) > 0.99, "§8яр.1 he faces his room's point (the issue window): %s" % ahead)
	var spots: Array[Vector2] = [Vector2(1.0, -1.0), Vector2(0.4, -0.2)]
	for k in spots.size():
		var with_him := who.get_node_or_null(NodePath("With_%s" % ResidentEvents.COMPANIONS[ResidentEvents.QUEUE][k])) as Node3D
		check(with_him != null, "control: the queue's %d" % k)
		if with_him == null:
			continue
		var at := Vector2(with_him.global_position.x, with_him.global_position.z)
		check(at.is_equal_approx(spots[k]), "§8яр.1 the queue's %d at his room's spot: %s" % [k, at])
		var faces := -with_him.global_basis.z
		var to := Vector3(3.0 - spots[k].x, 0.0, -2.0 - spots[k].y).normalized()
		check(faces.dot(to) > 0.99, "§8яр.1 the queue's %d faces the window: %s" % [k, faces])
	# The room's own thing (Vector2.INF): none of his.
	layout.set_meta(Resident.THING_META, Vector2.INF)
	var other := Resident.new().setup(ResidentEvents.MOONSHINE, "moonshiner", ResidentEvents.THINGS[ResidentEvents.MOONSHINE], null)
	other.layout = layout
	room.add_child(other)
	await physics_frames(2)
	check(other.thing_node() == null, "§8яр.1 Vector2.INF: the room's thing, none of his")
	# No meta: as before - his thing at his right, THING_SIDE.
	var plain := Resident.new().setup(ResidentEvents.MOONSHINE, "moonshiner", ResidentEvents.THINGS[ResidentEvents.MOONSHINE], null)
	plain.position = Vector3(-1.0, 0.0, 0.0)
	room.add_child(plain)
	await physics_frames(2)
	var own := plain.thing_node()
	check(own != null and own.global_position.is_equal_approx(Vector3(-1.0 + Resident.THING_SIDE, 0.0, 0.0)), "no meta: his thing at his side as before")
	var beside := room.get_node_or_null(^"Beside") as Node3D
	check(beside != null and beside.is_in_group(Resident.THINGS_GROUP), "the moonshine's barrel beside it, in neighbour_things")
	return true
