## The surroundings to throw enemies into (task 2, A2.2; rules §2.16-19):
## `env/count_min`–`env/count_max` of a switchboard, a chute hatch and a steam
## pipe at the walls of a fight room, none twice; `env/count_max` 0: none. place() lays them into a
## RoomLayout by the room's own seed — the same ones in every run — clear of the
## doors, the shaft, the obstacles, the spawn points and each other; build()
## makes them in an Arena: EnvTarget nodes for the panel and the pipe, and for a
## hatch a pit of `env/hatch_size` in the floor at the wall with a light rim and
## a body on the `rail` layer, as the shaft has (nobody walks in; a thrown or
## flung enemy falls: Enemy asks hatch_at()).
class_name EnvTargets
extends RefCounted

## The one place where the defaults of the env keys live.
const DEFAULTS: Dictionary[StringName, float] = {
	&"env/count_min": 2.0,
	&"env/count_max": 3.0,
	&"env/recharge": 5.0,
	&"env/hatch_size": 1.5,
}
const KINDS: Array[StringName] = [EnvTarget.KIND_PANEL, EnvTarget.KIND_PIPE, EnvTarget.KIND_HATCH]
## Candidate places along a wall: this step, and this far from its corners.
const STEP := 0.5
const CORNER := 2.0
## Kept clear: from the doors, the shaft, obstacles, the player's spawn, enemy
## spawn points, and between the objects.
const FROM_DOOR := 3.0
const FROM_SHAFT := 1.5
const FROM_OBSTACLE := 1.2
const FROM_PLAYER := 5.0
const FROM_SPAWN := 2.0
const BETWEEN := 4.0
const HATCH_NAME := "Hatch%d"
const HATCH_DEPTH := 3.0
const RIM_WIDTH := 0.12
const COLOR_PIT := Color(0.02, 0.02, 0.025)
const COLOR_RIM := Color(0.75, 0.77, 0.8)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, DEFAULTS[key])


## Lays the objects into `layout` (its hatches, panels and pipes) by its seed:
## its id, its size and where its shaft is.
static func place(layout: RoomLayout) -> void:
	layout.hatches = []
	layout.panels = PackedVector2Array()
	layout.pipes = PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(layout.id), layout.size, layout.shaft])
	# env/count_max 0: a room with none (the acceptance pushes enemies into bare walls).
	var high := roundi(tuned(&"env/count_max"))
	if high <= 0:
		return
	var low := clampi(roundi(tuned(&"env/count_min")), 0, high)
	var count := clampi(rng.randi_range(low, high), 0, KINDS.size())
	var kinds := KINDS.duplicate()
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: StringName = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = swap
	var spots := _candidates(layout)
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Array = spots[i]
		spots[i] = spots[j]
		spots[j] = swap
	var taken: Array[Vector2] = []
	var hatch := tuned(&"env/hatch_size")
	for kind: StringName in kinds.slice(0, count):
		for spot: Array in spots:
			var at: Vector2 = spot[0]
			var inward: Vector2 = spot[1]
			if not _far_from(at, taken, BETWEEN):
				continue
			if kind == EnvTarget.KIND_HATCH:
				var rect := _hatch_rect(at, inward, hatch)
				if not _hatch_fits(layout, rect):
					continue
				layout.hatches.append(rect)
			elif kind == EnvTarget.KIND_PANEL:
				layout.panels.append(at)
			else:
				layout.pipes.append(at)
			taken.append(at)
			break


## Builds the objects of `arena`'s layout under its geometry.
static func build(arena: Arena, geometry: Node3D) -> void:
	var layout := arena.layout
	for at in layout.panels:
		geometry.add_child(EnvTarget.new().setup(EnvTarget.KIND_PANEL, at, layout.inward_normal(at)))
	for at in layout.pipes:
		geometry.add_child(EnvTarget.new().setup(EnvTarget.KIND_PIPE, at, layout.inward_normal(at)))
	for index in layout.hatches.size():
		geometry.add_child(_hatch(layout.hatches[index], index))


## True when `world_point` is over a chute hatch of `arena`.
static func hatch_at(arena: Arena, world_point: Vector3) -> bool:
	if arena == null or arena.layout == null:
		return false
	var local := arena.to_local(world_point)
	for rect in arena.layout.hatches:
		if rect.has_point(Vector2(local.x, local.z)):
			return true
	return false


## The panels and pipes of the room `node` is in.
static func targets(node: Node) -> Array[EnvTarget]:
	var out: Array[EnvTarget] = []
	if node == null or not node.is_inside_tree():
		return out
	for found in node.get_tree().get_nodes_in_group(EnvTarget.GROUP):
		if found is EnvTarget and not found.is_queued_for_deletion():
			out.append(found as EnvTarget)
	return out


## Every place along the west, east and far walls, with the way into the room,
## that keeps clear of the doors, the shaft, the obstacles and the spawns.
static func _candidates(layout: RoomLayout) -> Array:
	var half := layout.size * 0.5
	var out: Array = []
	var walls := [
		[Vector2(-half.x, -half.y + CORNER), Vector2(-half.x, half.y - CORNER), Vector2(1.0, 0.0)],
		[Vector2(half.x, -half.y + CORNER), Vector2(half.x, half.y - CORNER), Vector2(-1.0, 0.0)],
		[Vector2(-half.x + CORNER, -half.y), Vector2(half.x - CORNER, -half.y), Vector2(0.0, 1.0)],
	]
	for wall: Array in walls:
		var a: Vector2 = wall[0]
		var b: Vector2 = wall[1]
		var inward: Vector2 = wall[2]
		var steps := floori(a.distance_to(b) / STEP)
		for i in steps + 1:
			var at := a.lerp(b, float(i) / maxf(steps, 1))
			if _clear(layout, at, inward):
				out.append([at, inward])
	return out


static func _clear(layout: RoomLayout, at: Vector2, inward: Vector2) -> bool:
	for door in layout.doors:
		if door.distance_to(at) < FROM_DOOR:
			return false
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).has_point(at + inward * 0.5):
		return false
	var front := at + inward * 1.0
	for obstacle in layout.obstacles:
		if obstacle.grow(FROM_OBSTACLE).has_point(front) or obstacle.grow(FROM_OBSTACLE).has_point(at):
			return false
	if layout.player_spawn.distance_to(at) < FROM_PLAYER:
		return false
	for spawn in layout.enemy_spawns:
		if spawn.distance_to(at) < FROM_SPAWN:
			return false
	return true


static func _far_from(at: Vector2, taken: Array[Vector2], distance: float) -> bool:
	for other in taken:
		if other.distance_to(at) < distance:
			return false
	return true


## The hatch of `size` with its middle on the wall at `at`, in the floor in front.
static func _hatch_rect(at: Vector2, inward: Vector2, size: float) -> Rect2:
	var centre := at + inward * size * 0.5
	return Rect2(centre - Vector2(size, size) * 0.5, Vector2(size, size))


## Inside the room, off the shaft, the obstacles and every spawn point.
static func _hatch_fits(layout: RoomLayout, rect: Rect2) -> bool:
	if not layout.bounds().grow(0.001).encloses(rect):
		return false
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).intersects(rect):
		return false
	for obstacle in layout.obstacles:
		if obstacle.grow(FROM_OBSTACLE).intersects(rect):
			return false
	for spawn in layout.enemy_spawns:
		if rect.grow(FROM_SPAWN).has_point(spawn):
			return false
	return not rect.grow(FROM_PLAYER).has_point(layout.player_spawn)


## A hatch: a dark pit with a light rim, and a body on the rail layer that keeps
## walkers out (the rule of the shaft).
static func _hatch(rect: Rect2, index: int) -> StaticBody3D:
	var centre := rect.get_center()
	var body := StaticBody3D.new()
	body.name = HATCH_NAME % index
	body.collision_layer = Layers.RAIL
	body.collision_mask = 0
	body.position = Vector3(centre.x, Arena.WALL_HEIGHT * 0.5, centre.y)
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, Arena.WALL_HEIGHT, rect.size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var pit := MeshInstance3D.new()
	pit.name = "Pit"
	var plane := PlaneMesh.new()
	plane.size = rect.size - Vector2(RIM_WIDTH, RIM_WIDTH) * 2.0
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_PIT
	plane.material = dark
	pit.mesh = plane
	pit.position = Vector3(0.0, -Arena.WALL_HEIGHT * 0.5 + 0.025, 0.0)
	pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(pit)
	var rim_material := StandardMaterial3D.new()
	rim_material.albedo_color = COLOR_RIM
	rim_material.roughness = 0.6
	for side: Vector3 in [Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0)]:
		var bar := BoxMesh.new()
		var along_x := side.z != 0.0
		bar.size = Vector3(rect.size.x if along_x else RIM_WIDTH, 0.05, RIM_WIDTH if along_x else rect.size.y)
		bar.material = rim_material
		var piece := MeshInstance3D.new()
		piece.mesh = bar
		piece.position = Vector3(side.x * (rect.size.x - RIM_WIDTH) * 0.5, -Arena.WALL_HEIGHT * 0.5 + 0.025, side.z * (rect.size.y - RIM_WIDTH) * 0.5)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(piece)
	return body
