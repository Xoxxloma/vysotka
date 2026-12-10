## Acceptance, rules 8yar.1 (task 39, docs/tasks/39_playtest_tour.md; the author on build task-35e-tour: «модели
## все как будто парят над полом и немного болтаются, те которые стоят», «пропы их почему-то не у стенки, а перед
## ними, и через них можно пробежать», «выходная опять чёрная пустота, а под ней появляется дверь ... + всегда ещё
## третья дверь заколоченная»), over the neighbours' tour (event/tour 1: tier 1's five rooms, then tier 2's five,
## each left by its way on):
##   39.2 (game-developer2) - the standing neighbours' feet on the floor, over STAND_SEC: each foot's sole as drawn
##     (the lowest of the vertices its foot, toe or shin bone leads, skinned by the pose - as tools/anim_sheet.gd's
##     _soles_now; never the mesh's box): the lower foot within the foot-slide band of a pure pose (FOOT_BAND 2 cm)
##     of the floor at every read, no foot sunk past it; the free foot of a relaxed stance (one foot carries him,
##     the hero's own reads 0.4-1.5 cm up) no higher than FREE_FOOT 3.5 cm ([РЕШЕНИЕ] lead, 10 Dec, 39.2); and
##     planted - its ankle (…LeftFoot, …RightFoot) within the band of its mean on the floor (the sway: the ankles
##     went round 6.5 cm on task-35e-tour); the hips' weight shift a NOTE only. The radio ham and the fixer sit (the
##     lead): the pelvis (…Hips) SEATED_HIPS 4-16 cm over the top of his seat (the look's `seat`: the highest face of
##     its meshes straight under the pelvis - game-developer2's measure, agreed), both soles within the band;
##   39.4 (game-developer) - a neighbour's things (the group neighbour_things; Resident's Thing and Beside) at a wall:
##     their floor print within FLUSH 0.5 m of a wall's inner face (R-55's flush); and solid: a body of the world in
##     its print's inner half at a man's height, and the hero pushed at it from open floor by the keys never deeper
##     into its print than SOLID_SHARE of its smaller side (a hero's radius at most: the meshes' boxes stand out
##     past the thing); the pushes kept off the doors (a door would take him on);
##   39.5 (game-developer) - two doors drawn, the way in and the way on, no third; both of one look (their looks'
##     metas door_look and door_size equal); no near-black (v < DARK_V) mesh in either doorway (its door_size,
##     from the floor to its top: the room's LED board hangs over it), at the room's start and when the hero leaves
##     (the way on open from the start in these rooms). game-developer's names (a21437df): DoorLook.LOOK_META,
##     SIZE_META on the way on's Door/Look and the way in's EntryPoint.
## PENDING till the game has the tour (NeighbourTour).
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const NEIGHBOUR_LOOK := "res://art/neighbour_look.gd"
## run/structure 1: the tour starts a tier's run (qa_base pins the legacy 0 unless named).
const KNOBS := {&"event/tour": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}
const ROOMS := 10
const STAND_SEC := 4.0
const FOOT_BAND := 0.02
## [РЕШЕНИЕ] lead (10 Dec, 39.2): a relaxed free foot lifts its heel 2-3 cm, unread from above; the 4 cm and more
## the author saw as floating are over it.
const FREE_FOOT := 0.035
## A sole read every this many drawn poses (a bake of the skin each).
const SOLE_EVERY := 6
const SEATED: Array[StringName] = [ResidentEvents.OFF_SHIFT, ResidentEvents.RADIO]
## A sitter's pelvis (…Hips as drawn) over its seat's top, m (game-developer2's measure in test_neighbour_stance39,
## agreed: the rule names no number; his reads 9.9 and 11.6 cm).
const SEATED_HIPS := Vector2(0.04, 0.16)
const SEATED_READS := 6
const FLUSH := 0.5
const PUSH_FROM := 1.0
const PUSH_SEC := 1.5
## A push may go this share of the print's smaller side into it at most (the meshes' boxes are wider than the
## thing, a corner stands out), a hero's radius at most.
const SOLID_SHARE := 0.25
const HERO_RADIUS := 0.35
## No push starts this near a doorway's wall (in front of it), none goes on this near it.
const DOOR_KEEP := 1.5
const DOOR_STOP := 1.2
const DARK_V := 0.1
const THINGS_GROUP := &"neighbour_things"

## Skeleton3D -> {"ankles": [[left, right, hips]...], "soles": [Vector2...], "skins": [...], "bones": [...], "n": int}
var _reads: Dictionary = {}
## How far into a print the hero got in the last pushes (m).
var _depth := 0.0


func test_the_tour_s_ten_rooms_feet_things_and_doors() -> bool:
	await start_main(39001, KNOBS)
	no_hit_stop()
	await stage()
	if not _has_class(&"NeighbourTour"):
		pending("§8яр.1 the neighbours' tour - awaits NeighbourTour")
		await finish()
		return true
	var seen: Array[StringName] = []
	for n in ROOMS:
		var room := await _room_ready()
		seen.append(room)
		var taken := doors_taken.size()
		_check_doors(String(room), "at its start")
		await _check_feet(String(room))
		await _check_things(String(room))
		check_eq(doors_taken.size(), taken, "control: %s - no door taken while measured" % room)
		if doors_taken.size() != taken:
			break
		_check_doors(String(room), "leaving")
		if n == ROOMS - 1:
			break
		var way := _way_on()
		check(way != null, "control: %s has an open way on" % room)
		if way == null or not await walk_through(way.kind):
			break
	var stops: Array[StringName] = []
	for tier: int in [1, 2]:
		for id in NeighbourTour.STOPS[tier]:
			stops.append(id)
	check_eq(seen, stops, "control: the tour's ten rooms in order")
	await finish()
	return true


## The room's neighbour in place (2 s at most): its event's id.
func _room_ready() -> StringName:
	var until := clock.now + 2.0
	while (director.resident() == null or StringName(director.room_info().get("type", &"")) != &"event") and clock.now < until:
		await physics_frames(1)
	await game_seconds(0.5)
	return StringName(director.room_info().get("event", &""))


func _way_on() -> Door:
	for door in arena.get_doors():
		if door.is_open():
			return door
	return null


static func _has_class(name: StringName) -> bool:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return true
	return false


## 39.2: each standing figure's soles and ankles over STAND_SEC.
func _check_feet(room: String) -> void:
	if SEATED.has(StringName(room)):
		await _check_seated(room)
		return
	var floor_y := player.global_position.y
	var figures := _figures()
	if StringName(room) != ResidentEvents.STRAY_THING:
		check(not figures.is_empty(), "control: %s has its neighbour's figure" % room)
	var calls: Array = []
	_reads.clear()
	for figure in figures:
		var skeleton := _skeleton(figure)
		var bones := _foot_bones(skeleton)
		var skins := _foot_skins(figure, skeleton)
		check(bones.size() == 3 and not skins.is_empty(), "control: %s %s has …LeftFoot, …RightFoot, …Hips and its feet's skin" % [room, figure.name])
		if bones.size() != 3 or skins.is_empty():
			continue
		_reads[skeleton] = {"ankles": [], "soles": [], "skins": skins, "bones": bones, "n": 0}
		var call := _on_pose.bind(skeleton)
		skeleton.skeleton_updated.connect(call)
		calls.append([skeleton, call, figure])
	await game_seconds(STAND_SEC)
	for row: Array in calls:
		var skeleton := row[0] as Skeleton3D
		skeleton.skeleton_updated.disconnect(row[1])
		if (_reads[skeleton]["soles"] as Array).is_empty():
			_reads[skeleton]["n"] = 0
			_on_pose(skeleton)
		_judge_feet(room, row[2] as Node3D, _reads[skeleton], floor_y)


func _on_pose(skeleton: Skeleton3D) -> void:
	var read: Dictionary = _reads[skeleton]
	var row: Array[Vector3] = []
	for index: int in read["bones"]:
		row.append(skeleton.global_transform * skeleton.get_bone_global_pose(index).origin)
	(read["ankles"] as Array).append(row)
	if int(read["n"]) % SOLE_EVERY == 0:
		(read["soles"] as Array).append(_soles(read["skins"], skeleton))
	read["n"] = int(read["n"]) + 1


func _judge_feet(room: String, figure: Node3D, read: Dictionary, floor_y: float) -> void:
	var ankles: Array = read["ankles"]
	var soles: Array = read["soles"]
	var lower := Vector2(INF, -INF)
	for sole: Vector2 in soles:
		var y := minf(sole.x, sole.y) - floor_y
		lower = Vector2(minf(lower.x, y), maxf(lower.y, y))
	check(absf(lower.x) <= FOOT_BAND and absf(lower.y) <= FOOT_BAND,
			"§8яр.1 39.2 %s %s stands on the floor: its lower sole %.3f..%.3f m (±%.2f)" % [room, figure.name, lower.x, lower.y, FOOT_BAND])
	for side in 2:
		var high := -INF
		var low := INF
		for sole: Vector2 in soles:
			var y := (sole.x if side == 0 else sole.y) - floor_y
			high = maxf(high, y)
			low = minf(low, y)
		var mean := Vector2.ZERO
		for row: Array in ankles:
			mean += Vector2((row[side] as Vector3).x, (row[side] as Vector3).z) / float(ankles.size())
		var drift := 0.0
		for row: Array in ankles:
			drift = maxf(drift, Vector2((row[side] as Vector3).x, (row[side] as Vector3).z).distance_to(mean))
		var foot := "left" if side == 0 else "right"
		check(low >= -FOOT_BAND, "§8яр.1 39.2 %s %s: the %s sole not sunk - %.3f m at its lowest (≥ -%.2f)" % [room, figure.name, foot, low, FOOT_BAND])
		check(high <= FREE_FOOT, "§8яр.1 39.2 [РЕШЕНИЕ] lead %s %s: the %s sole %.3f m at its highest (≤ %.3f)" % [room, figure.name, foot, high, FREE_FOOT])
		check(drift <= FOOT_BAND, "§8яр.1 39.2 %s %s: the %s foot planted - its ankle %.3f m off its mean (≤ %.2f)" % [room, figure.name, foot, drift, FOOT_BAND])
	var hips := Vector2.ZERO
	for row: Array in ankles:
		hips += Vector2((row[2] as Vector3).x, (row[2] as Vector3).z) / float(ankles.size())
	var sway := 0.0
	for row: Array in ankles:
		sway = maxf(sway, Vector2((row[2] as Vector3).x, (row[2] as Vector3).z).distance_to(hips))
	var lows := Vector2(INF, INF)
	for sole: Vector2 in soles:
		lows = Vector2(minf(lows.x, sole.x - floor_y), minf(lows.y, sole.y - floor_y))
	print("NOTE 39.2 %s %s: the soles' lowest %.3f / %.3f; the hips %.3f m off their mean over %.0f s; %d poses, %d soles read" % [room, figure.name, lows.x, lows.y, sway, STAND_SEC, ankles.size(), soles.size()])


## 39.2, a sitter (the radio ham on his stool, the fixer on his crate): his pelvis SEATED_HIPS over his seat's
## top and both soles within the band of the floor, at each of SEATED_READS reads over a second and a half.
func _check_seated(room: String) -> void:
	var floor_y := player.global_position.y
	var figures := _figures()
	check(not figures.is_empty(), "control: %s has its neighbour's figure" % room)
	for figure in figures:
		var seat := figure.get(&"seat") as Node3D
		var skeleton := _skeleton(figure)
		var bones := _foot_bones(skeleton)
		var skins := _foot_skins(figure, skeleton)
		check(seat != null and bones.size() == 3 and not skins.is_empty(), "control: %s %s has its seat, its bones and its feet's skin" % [room, figure.name])
		if seat == null or bones.size() != 3 or skins.is_empty():
			continue
		var over := Vector2(INF, -INF)
		var soles := Vector2(INF, -INF)
		for n in SEATED_READS:
			await game_seconds(0.25)
			var hips := skeleton.global_transform * skeleton.get_bone_global_pose(int(bones[2])).origin
			var top := _seat_top(seat, hips)
			over = Vector2(minf(over.x, hips.y - top), maxf(over.y, hips.y - top))
			var now := _soles(skins, skeleton) - Vector2(floor_y, floor_y)
			soles = Vector2(minf(soles.x, minf(now.x, now.y)), maxf(soles.y, maxf(now.x, now.y)))
		check(over.x >= SEATED_HIPS.x and over.y <= SEATED_HIPS.y,
				"§8яр.1 39.2 %s %s sits on his seat: the pelvis %.3f..%.3f m over its top (%.2f..%.2f)" % [room, figure.name, over.x, over.y, SEATED_HIPS.x, SEATED_HIPS.y])
		check(soles.x >= -FOOT_BAND and soles.y <= FOOT_BAND,
				"§8яр.1 39.2 %s %s seated: both soles on the floor - %.3f..%.3f m (±%.2f)" % [room, figure.name, soles.x, soles.y, FOOT_BAND])


## The top of `seat` straight under `from`: the highest face its meshes have on a ray down (either winding); -INF
## when the ray misses it.
static func _seat_top(seat: Node3D, from: Vector3) -> float:
	var top := -INF
	var nodes: Array[Node] = [seat]
	nodes.append_array(seat.find_children("*", "MeshInstance3D", true, false))
	for node in nodes:
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var faces := mesh.mesh.get_faces()
		for i in range(0, faces.size() - 2, 3):
			var a := mesh.global_transform * faces[i]
			var b := mesh.global_transform * faces[i + 1]
			var c := mesh.global_transform * faces[i + 2]
			for hit: Variant in [Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, a, b, c), Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, a, c, b)]:
				if hit is Vector3:
					top = maxf(top, (hit as Vector3).y)
	return top


## The visible neighbours' figures of the room (NeighbourLook has no class_name; the radio ham's and the fixer's
## looks extend it).
func _figures() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in arena.get_parent().find_children("*", "Node3D", true, false):
		var script := node.get_script() as Script
		while script != null and script.resource_path != NEIGHBOUR_LOOK:
			script = script.get_base_script()
		if script != null and (node as Node3D).is_visible_in_tree():
			out.append(node as Node3D)
	return out


static func _skeleton(figure: Node3D) -> Skeleton3D:
	for node in figure.find_children("*", "Skeleton3D", true, false):
		return node as Skeleton3D
	return null


## [left foot, right foot, hips] bone indices, or fewer when missing.
static func _foot_bones(skeleton: Skeleton3D) -> Array:
	var out: Array = []
	if skeleton == null:
		return out
	for suffix in ["LeftFoot", "RightFoot", "Hips"]:
		for i in skeleton.get_bone_count():
			if skeleton.get_bone_name(i).ends_with(suffix):
				out.append(i)
				break
	return out


## The figure's skinned surfaces with their feet's vertices - those a …Foot, …Toe or lower …Leg bone leads (its
## largest weight; a Meshy rig hangs a shoe's sole on the shin at times - tools/anim_sheet.gd's choice): [mesh, its binds' bones, vertices, bones, weights, per vertex, left's, right's].
static func _foot_skins(figure: Node3D, skeleton: Skeleton3D) -> Array:
	var out: Array = []
	if skeleton == null:
		return out
	for node in figure.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.skin == null or not (mesh.mesh is ArrayMesh) or String(mesh.name).ends_with("Xray") or not mesh.is_visible_in_tree():
			continue
		var binds: Array[int] = []
		for b in mesh.skin.get_bind_count():
			var bone := mesh.skin.get_bind_bone(b)
			binds.append(bone if bone >= 0 else skeleton.find_bone(mesh.skin.get_bind_name(b)))
		var array_mesh := mesh.mesh as ArrayMesh
		for surface in array_mesh.get_surface_count():
			var arrays := array_mesh.surface_get_arrays(surface)
			if arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var bones := PackedInt32Array(arrays[Mesh.ARRAY_BONES])
			var per := int(weights.size() / maxi(count, 1))
			# Packed arrays are values: filled here, put in the row after.
			var left := PackedInt32Array()
			var right := PackedInt32Array()
			for v in count:
				var best := -1
				var most := 0.0
				for k in per:
					if weights[v * per + k] > most:
						most = weights[v * per + k]
						best = bones[v * per + k]
				if best < 0 or best >= binds.size() or binds[best] < 0:
					continue
				var lead := skeleton.get_bone_name(binds[best])
				if lead.contains("Foot") or lead.contains("Toe") or (lead.contains("Leg") and not lead.contains("UpLeg")):
					if lead.contains("Left"):
						left.append(v)
					elif lead.contains("Right"):
						right.append(v)
			if not left.is_empty() or not right.is_empty():
				out.append([mesh, binds, arrays[Mesh.ARRAY_VERTEX], bones, weights, per, left, right])
	return out


## Each foot's sole as drawn now (world y): Vector2(left, right), INF without - its vertices skinned by hand
## (the pose of each bone they hang on times its bind pose, by their weights; a bake of the skin is null
## headless), into the world by their mesh.
static func _soles(skins: Array, skeleton: Skeleton3D) -> Vector2:
	var soles := Vector2(INF, INF)
	for item: Array in skins:
		var mesh := item[0] as MeshInstance3D
		var binds: Array[int] = item[1]
		var vertices: PackedVector3Array = item[2]
		var bones: PackedInt32Array = item[3]
		var weights: PackedFloat32Array = item[4]
		var per: int = item[5]
		var moves: Dictionary = {}
		for side in 2:
			for v: int in (item[6] if side == 0 else item[7]):
				var at := Vector3.ZERO
				for k in per:
					var weight := weights[v * per + k]
					if weight <= 0.0:
						continue
					var bind := bones[v * per + k]
					if not moves.has(bind):
						moves[bind] = skeleton.get_bone_global_pose(binds[bind]) * mesh.skin.get_bind_pose(bind)
					at += (moves[bind] as Transform3D) * vertices[v] * weight
				var y := (mesh.global_transform * at).y
				if side == 0:
					soles.x = minf(soles.x, y)
				else:
					soles.y = minf(soles.y, y)
	return soles


## 39.4: the neighbour's things at a wall and solid.
func _check_things(room: String) -> void:
	var things := _things()
	check(not things.is_empty(), "control: %s has its neighbour's things" % room)
	var walls := _room_rect()
	for thing in things:
		if not is_instance_valid(thing):
			continue
		var label := "%s %s" % [thing.name, thing.scene_file_path.get_file()]
		var spot := _print(thing)
		if spot.size == Vector2.ZERO:
			check(false, "control: %s %s drawn" % [room, label])
			continue
		var gap := minf(minf(spot.position.x - walls.position.x, walls.end.x - spot.end.x), minf(spot.position.y - walls.position.y, walls.end.y - spot.end.y))
		check(gap <= FLUSH, "§8яр.1 39.4 %s %s at a wall: %.2f m off the nearest (≤ %.1f)" % [room, label, gap, FLUSH])
		_depth = 0.0
		check(_body_in(spot), "§8яр.1 39.4 %s %s solid: a body in its print's middle at a man's height %s" % [room, label, spot])
		var pushed: Array = await _push_at(spot)
		if not is_instance_valid(thing):
			return
		var slack := minf(HERO_RADIUS, SOLID_SHARE * minf(spot.size.x, spot.size.y))
		check(int(pushed[2]) > 0, "control: %s %s - the hero pushed at it from some side" % [room, label])
		check(_depth <= slack, "§8яр.1 39.4 %s %s solid: the hero pushed at it %.2f m into its print at most (≤ %.2f; %s)" % [room, label, _depth, slack, _heights(thing)])
		print("NOTE 39.4 %s %s: %d sides pushed, nearest %.2f m, %.2f m in" % [room, label, pushed[2], pushed[1], _depth])


## Whether a body of the world stands in the middle of `spot` (its inner half, from 0.5 to 1.3 m up) - the
## neighbour's own body and the hero aside.
func _body_in(spot: Rect2) -> bool:
	var shape := BoxShape3D.new()
	shape.size = Vector3(spot.size.x * 0.5, 0.8, spot.size.y * 0.5)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), Vector3(spot.get_center().x, player.global_position.y + 0.9, spot.get_center().y))
	query.collision_mask = Layers.WORLD
	var exclude: Array[RID] = [player.get_rid()]
	var resident := director.resident()
	if resident != null:
		for body in resident.find_children("*", "CollisionObject3D", true, false):
			exclude.append((body as CollisionObject3D).get_rid())
	query.exclude = exclude
	return not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _things() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(THINGS_GROUP):
		if node is Node3D and (node as Node3D).is_visible_in_tree() and not out.has(node):
			out.append(node as Node3D)
	var resident := director.resident()
	if resident != null:
		var thing := resident.thing_node()
		if thing != null and not out.has(thing):
			out.append(thing)
		var beside := resident.get_parent().get_node_or_null(^"Beside") as Node3D if resident.get_parent() != null else null
		if beside != null and not out.has(beside):
			out.append(beside)
	return out


## The room's floor between its walls' inner faces (world x, z).
func _room_rect() -> Rect2:
	var size: Vector2 = arena.layout.size
	return Rect2(Vector2(arena.global_position.x, arena.global_position.z) - size * 0.5, size)


## A thing's visible meshes: each one's name and its box's bottom..top (world y).
static func _heights(thing: Node3D) -> String:
	var out: Array[String] = []
	var nodes: Array[Node] = [thing]
	nodes.append_array(thing.find_children("*", "MeshInstance3D", true, false))
	for node in nodes:
		var mesh := node as MeshInstance3D
		if mesh != null and mesh.mesh != null and mesh.is_visible_in_tree():
			var box := mesh.global_transform * mesh.get_aabb()
			out.append("%s %.2f..%.2f" % [mesh.name, box.position.y, box.end.y])
	return ", ".join(out)


## A thing's floor print: its visible meshes' boxes (world x, z); zero when none.
static func _print(thing: Node3D) -> Rect2:
	var nodes: Array[Node] = [thing]
	nodes.append_array(thing.find_children("*", "MeshInstance3D", true, false))
	var box := AABB()
	var any := false
	for node in nodes:
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		box = world if not any else box.merge(world)
		any = true
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z) if any else Rect2()


## The hero put on open floor PUSH_FROM m off each side of `spot` and pushed at its middle for PUSH_SEC by
## the keys, never near a door: [ever inside it, the nearest he came, the sides tried].
func _push_at(spot: Rect2) -> Array:
	var inside := false
	var reach := INF
	var tried := 0
	var taken := doors_taken.size()
	var floor_rect := _room_rect().grow(-HERO_RADIUS - 0.1)
	var doors: Array[Node3D] = []
	for door in arena.get_doors():
		doors.append(door)
	for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var start := _start_by(spot, side, floor_rect, doors)
		if start == Vector2.INF:
			continue
		tried += 1
		place_player(Vector3(start.x, player.global_position.y, start.y))
		await physics_frames(2)
		var action := move_action(Vector3(-side.x, 0.0, -side.y))
		hold(action)
		var until := clock.now + PUSH_SEC
		while clock.now < until:
			await physics_frames(1)
			var at := Vector2(player.global_position.x, player.global_position.z)
			inside = inside or spot.grow(-0.05).has_point(at)
			if spot.has_point(at):
				_depth = maxf(_depth, minf(minf(at.x - spot.position.x, spot.end.x - at.x), minf(at.y - spot.position.y, spot.end.y - at.y)))
			reach = minf(reach, _distance(spot, at))
			# Through it is the answer; on, he might walk into a doorway behind it.
			if inside or _by_a_door(doors, at, DOOR_STOP):
				break
		release(action)
		await physics_frames(2)
		if doors_taken.size() != taken:
			break
	return [inside, reach, tried]


## A free start off `side` of `spot` - PUSH_FROM out first, nearer and farther, its middle first, then along its
## face - kept off the doorways; INF when none.
func _start_by(spot: Rect2, side: Vector2, floor_rect: Rect2, doors: Array[Node3D]) -> Vector2:
	var half := absf(side.x) * spot.size.x * 0.5 + absf(side.y) * spot.size.y * 0.5
	var across := Vector2(-side.y, side.x)
	var face := absf(across.x) * spot.size.x + absf(across.y) * spot.size.y
	for out: float in [PUSH_FROM, PUSH_FROM * 0.7, PUSH_FROM * 1.4, PUSH_FROM * 2.0]:
		for along: float in [0.0, -0.3, 0.3, -0.5, 0.5]:
			var start := spot.get_center() + side * (half + out) + across * face * along
			if floor_rect.has_point(start) and _free(start) and not _by_a_door(doors, start, DOOR_KEEP):
				return start
	return Vector2.INF


## Whether `at` (world x, z) stands in front of a door of `doors` - its own trigger's width (Door.WIDTH, whatever
## its look's door_size) - within `within` m of its wall.
static func _by_a_door(doors: Array[Node3D], at: Vector2, within: float) -> bool:
	for door in doors:
		var local := door.global_transform.affine_inverse() * Vector3(at.x, door.global_position.y, at.y)
		if absf(local.x) <= Door.WIDTH * 0.5 + HERO_RADIUS and local.z <= within:
			return true
	return false


func _free(at: Vector2) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = HERO_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), Vector3(at.x, player.global_position.y + 0.9, at.y))
	query.collision_mask = Layers.WORLD
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


static func _distance(rect: Rect2, at: Vector2) -> float:
	var dx := maxf(maxf(rect.position.x - at.x, 0.0), at.x - rect.end.x)
	var dy := maxf(maxf(rect.position.y - at.y, 0.0), at.y - rect.end.y)
	return Vector2(dx, dy).length()


## 39.5: two doors drawn, one look, no black in a doorway.
func _check_doors(room: String, moment: String) -> void:
	var looks: Array[Node] = []
	for node in arena.find_children("*", "", true, false):
		if node.has_meta(&"door_look"):
			looks.append(node)
	check_eq(looks.size(), 2, "§8яр.1 39.5 %s %s: two doors' looks (door_look) - the way in and the way on" % [room, moment])
	if looks.size() == 2:
		check_eq(String(looks[0].get_meta(&"door_look")), String(looks[1].get_meta(&"door_look")), "§8яр.1 39.5 %s %s: one look in and out" % [room, moment])
		check_eq(looks[0].get_meta(&"door_size", Vector2.ZERO), looks[1].get_meta(&"door_size", Vector2.ONE), "§8яр.1 39.5 %s %s: one doorway in and out" % [room, moment])
	var openings: Array = []
	for door in arena.get_doors():
		if door.is_visible_in_tree():
			openings.append([door, _size_of(door, Vector2(Door.WIDTH, Door.HEIGHT))])
	for node in tree.get_nodes_in_group(EntryPoint.GROUP):
		var way := node as EntryPoint
		if way != null and way.kind == EntryPoint.KIND_DOOR and way.is_visible_in_tree() and arena.get_parent().is_ancestor_of(way):
			openings.append([way, _size_of(way, EntryPoint.SIZES[EntryPoint.KIND_DOOR])])
	check_eq(openings.size(), 2, "§8яр.1 39.5 %s %s: two doors drawn, no third" % [room, moment])
	var dark := _dark_in(openings)
	check(dark.is_empty(), "§8яр.1 39.5 %s %s: no black in a doorway (v < %.1f): %s" % [room, moment, DARK_V, dark])


## A door's doorway: its look's door_size (on it or under it), else `otherwise`.
static func _size_of(door: Node, otherwise: Vector2) -> Vector2:
	if door.has_meta(&"door_size"):
		return door.get_meta(&"door_size")
	for node in door.find_children("*", "", true, false):
		if node.has_meta(&"door_size"):
			return node.get_meta(&"door_size")
	return otherwise


## The near-black colours of the visible meshes standing in `openings` ([door node, its doorway's size]: the
## doorway from the floor to its top, from the wall's inner face 1.2 m back to 0.4 m into the room).
func _dark_in(openings: Array) -> Array[String]:
	var out: Array[String] = []
	var reader: Object = COLORS.new()
	reader.set(&"main", main)
	for node in arena.get_parent().find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		if not geometry.is_visible_in_tree():
			continue
		var centre := (geometry.global_transform * geometry.get_aabb()).get_center()
		for pair: Array in openings:
			var size: Vector2 = pair[1]
			var local := (pair[0] as Node3D).global_transform.affine_inverse() * centre
			if absf(local.x) > size.x * 0.5 + 0.05 or local.y < 0.0 or local.y > size.y or local.z < -1.2 or local.z > 0.4:
				continue
			var found: Array[Array] = []
			reader.call(&"_material_colours", geometry, found)
			for each: Array in found:
				var colour: Color = each[1]
				if colour.a >= 0.5 and colour.v < DARK_V:
					out.append("%s %s" % [geometry.name, colour])
			break
	return out
