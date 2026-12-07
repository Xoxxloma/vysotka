## The surroundings to throw enemies into (task 2, A2.2; task 3; rules §2.16-19):
## `env/count_min`–`env/count_max` of a switchboard, a chute hatch and a steam
## pipe at the walls of a fight room and a barrel out on its floor, none twice
## but the gas cylinders a room asks for (RoomLayout.gas); `env/count_max` 0:
## none. What each does: EnvTarget. place() lays them into a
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
	&"env/count_max": 4.0,
	&"env/recharge": 5.0,
	&"env/hatch_size": 1.5,
	&"env/panel_stun_radius": 2.0,
	&"env/panel_stun": 1.5,
	&"env/panel_hero_reach": 0.8,
	&"env/panel_hero_damage": 10.0,
	&"env/pipe_damage": 30.0,
	&"env/pipe_stun": 1.5,
	&"env/pipe_period": 6.0,
	&"env/pipe_hiss": 1.0,
	&"env/pipe_jet_sec": 1.5,
	&"env/pipe_jet_damage": 10.0,
	&"env/pipe_jet_length": 3.0,
	&"env/barrel_radius": 3.0,
	&"env/barrel_damage": 40.0,
	&"env/barrel_knockback": 10.0,
}
const KINDS: Array[StringName] = [
	EnvTarget.KIND_PANEL, EnvTarget.KIND_PIPE, EnvTarget.KIND_HATCH, EnvTarget.KIND_BARREL,
]
## Candidate places along a wall: this step, and this far from its corners.
const STEP := 0.5
const CORNER := 2.0
## Kept clear: from the doors, the shaft, obstacles, the player's spawn, enemy
## spawn points, and between the objects.
const FROM_DOOR := 3.0
const FROM_SHAFT := 1.5
## Plan 26 (R-55, the lead): a hole's gap to a wall or a thing is a touch or this at least.
const POCKET_WAY := 1.6
const FROM_OBSTACLE := 1.2
const FROM_PLAYER := 5.0
const FROM_SPAWN := 2.0
const BETWEEN := 4.0
## A barrel stands out in the room (rules §2.16: not only at the walls): this
## far from the walls, off the open middle, on a grid of this step.
const BARREL_FROM_WALL := 2.0
const BARREL_FROM_MIDDLE := 3.0
const BARREL_STEP := 1.0
const HATCH_NAME := "Hatch%d"
## Task 4: the rim of broken floor round a drop: slabs this long, wide and high.
const RIM_STEP := 0.55
const RIM_WIDTH := 0.22
const RIM_HEIGHT := 0.06
const COLOR_RIM := Color(0.3, 0.31, 0.34)
## Task 4: the hatch is the model trash_chute_hatch sunk in the floor to its
## frame (whose top is HATCH_FRAME_TOP of the model's height), a black quad in
## its opening (HATCH_OPENING of the frame); the kitchen's gas, the cylinder.
const HATCH_MODEL := "trash_chute_hatch"
const HATCH_FRAME_TOP := 0.54
const HATCH_OPENING := 0.6
const HATCH_OVER_FLOOR := 0.04
const GAS_MODEL := "gas_cylinder"
const DROP_NAME := "Drop%d"
## The hatch's edge: the shaft's white and black, bars this wide and high.
const HATCH_EDGE := 0.16
const HATCH_EDGE_HEIGHT := 0.08
const COLOR_PIT := Color(0.02, 0.02, 0.025)
## Its lid, hinged at the wall and left ajar: grey iron, no signal colour.
const COLOR_LID := Color(0.58, 0.6, 0.63)
const LID_OPEN_DEG := 35.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, DEFAULTS[key])


## Lays the objects into `layout` (its hatches, panels and pipes) by its seed:
## its id, its size and where its shaft is.
static func place(layout: RoomLayout) -> void:
	layout.hatches = []
	layout.panels = PackedVector2Array()
	layout.pipes = PackedVector2Array()
	layout.barrels = PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(layout.id), layout.size, layout.shaft])
	# env/count_max 0: a room with none (the acceptance pushes enemies into bare walls).
	var high := roundi(tuned(&"env/count_max"))
	if high <= 0:
		return
	var low := clampi(roundi(tuned(&"env/count_min")), 0, high)
	var count := rng.randi_range(low, high)
	var taken: Array[Vector2] = []
	# The room's own gas cylinders first, and one other hazard at least beside them.
	for at in layout.gas:
		if layout.barrels.size() < high:
			layout.barrels.append(at)
			taken.append(at)
	var kinds := KINDS.duplicate()
	if not layout.barrels.is_empty():
		kinds.erase(EnvTarget.KIND_BARREL)
		count = clampi(maxi(count, layout.barrels.size() + 1), 0, high)
	# The room's own drops (the gallery's edge and pits) are hazards of it too.
	if not layout.drops.is_empty():
		count = clampi(maxi(count, layout.drops.size() + layout.barrels.size()), 0, high)
	count = clampi(count - layout.barrels.size() - layout.drops.size(), 0, kinds.size())
	_shuffle(kinds, rng)
	var spots := _candidates(layout)
	_shuffle(spots, rng)
	var floor_spots := _floor_candidates(layout)
	_shuffle(floor_spots, rng)
	var hatch := tuned(&"env/hatch_size")
	for kind: StringName in kinds.slice(0, count):
		if kind == EnvTarget.KIND_BARREL:
			for at: Vector2 in floor_spots:
				if _far_from(at, taken, BETWEEN):
					layout.barrels.append(at)
					taken.append(at)
					break
			continue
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
	for index in layout.drops.size():
		geometry.add_child(_drop(layout.drops[index], index))
	for at in layout.barrels:
		# Its front to the player's way in.
		var facing := (layout.player_spawn - at).normalized() if layout.player_spawn != at else Vector2(0.0, 1.0)
		var barrel := EnvTarget.new().setup(EnvTarget.KIND_BARREL, at, facing)
		if layout.gas.has(at):
			# The kitchen's gas cylinder (task 4): the model of the cylinder, taller.
			barrel.model_override = GAS_MODEL
		geometry.add_child(barrel)
	for index in layout.hatches.size():
		geometry.add_child(_hatch(layout.hatches[index], index, _wall_side(layout, layout.hatches[index])))
	# Rules §8с.5 (task 21): the workshops' machines (Workshops) - the belts, the
	# presses on their own timers, each from its own moment of the period.
	for belt: Dictionary in layout.belts:
		geometry.add_child(Conveyor.new().setup(belt["rect"], belt["along"]))
	for press in layout.presses:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([press, &"press"])
		geometry.add_child(MachinePress.new().setup(press, rng.randf_range(0.0, MachinePress.period() - MachinePress.warn_sec())))


## True when `world_point` is over a chute hatch of `arena`.
static func hatch_at(arena: Arena, world_point: Vector3) -> bool:
	if arena == null or arena.layout == null:
		return false
	var local := arena.to_local(world_point)
	for rect in arena.layout.hatches:
		if rect.has_point(Vector2(local.x, local.z)):
			return true
	return false


## The panels, pipes and barrels of the room `node` is in.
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


## Every place on the floor out in the room (BARREL_FROM_WALL off the walls,
## off the open middle) that keeps clear of the doors, the shaft, the obstacles
## and the spawns.
static func _floor_candidates(layout: RoomLayout) -> Array[Vector2]:
	var half := layout.size * 0.5 - Vector2(BARREL_FROM_WALL, BARREL_FROM_WALL)
	var out: Array[Vector2] = []
	var x := -half.x
	while x <= half.x + 0.001:
		var y := -half.y
		while y <= half.y + 0.001:
			var at := Vector2(x, y)
			if at.length() >= BARREL_FROM_MIDDLE and _floor_clear(layout, at):
				out.append(at)
			y += BARREL_STEP
		x += BARREL_STEP
	return out


static func _floor_clear(layout: RoomLayout, at: Vector2) -> bool:
	for door in layout.doors:
		if door.distance_to(at) < FROM_DOOR:
			return false
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).has_point(at):
		return false
	for drop in layout.drops:
		if drop.grow(FROM_SHAFT).has_point(at):
			return false
	for obstacle in layout.obstacles:
		if obstacle.grow(FROM_OBSTACLE).has_point(at):
			return false
	if layout.player_spawn.distance_to(at) < FROM_PLAYER:
		return false
	for spawn in layout.enemy_spawns:
		if spawn.distance_to(at) < FROM_SPAWN:
			return false
	return true


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap


static func _clear(layout: RoomLayout, at: Vector2, inward: Vector2) -> bool:
	for door in layout.doors:
		if door.distance_to(at) < FROM_DOOR:
			return false
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).has_point(at + inward * 0.5):
		return false
	for drop in layout.drops:
		if drop.grow(FROM_SHAFT).has_point(at + inward * 0.5):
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


## Inside the room, off the shaft, the obstacles and every spawn point; no
## pocket by it (plan 26: a wall or a thing across from it stands against it
## or a way off it - POCKET_WAY; a corner's nook too; corner to corner, or with
## a mass between them, is none).
static func _hatch_fits(layout: RoomLayout, rect: Rect2) -> bool:
	if not layout.bounds().grow(0.001).encloses(rect):
		return false
	var near: Array[Rect2] = Assemblies.walls_of(layout)
	near.append_array(layout.obstacles)
	near.append_array(layout.blocks)
	near.append_array(layout.drops)
	if layout.has_shaft():
		near.append(layout.shaft)
	for solid in near:
		var gap := Assemblies.facing_gap(rect, solid)
		if gap >= Assemblies.HOLE_TOUCH and gap < POCKET_WAY and not Assemblies.shielded(rect, solid, near):
			return false
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).intersects(rect):
		return false
	for drop in layout.drops:
		if drop.grow(FROM_SHAFT).intersects(rect):
			return false
	for obstacle in layout.obstacles:
		if obstacle.grow(FROM_OBSTACLE).intersects(rect):
			return false
	for spawn in layout.enemy_spawns:
		if rect.grow(FROM_SPAWN).has_point(spawn):
			return false
	return not rect.grow(FROM_PLAYER).has_point(layout.player_spawn)


## The way into the room from the wall `rect` lies against.
static func _wall_side(layout: RoomLayout, rect: Rect2) -> Vector2:
	var half := layout.size * 0.5
	if absf(rect.position.x + half.x) < 0.01:
		return Vector2(1.0, 0.0)
	if absf(rect.end.x - half.x) < 0.01:
		return Vector2(-1.0, 0.0)
	if absf(rect.end.y - half.y) < 0.01:
		return Vector2(0.0, -1.0)
	# At the face of a wall inside the room (the corridor's): the way out of that wall.
	for edge in [Vector2(rect.end.x, rect.get_center().y), Vector2(rect.position.x, rect.get_center().y)]:
		var inward := layout.inward_normal(edge)
		if inward != Vector2.ZERO:
			return inward
	return Vector2(0.0, 1.0)


## A frame of white and black stripes round a rectangle of `size` (the shaft's
## edge, rules §2.19), its bars `bar` wide and `depth` thick, in the node's XY
## plane, centred on it.
static func striped_frame(size: Vector2, bar: float, depth: float) -> Node3D:
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Arena.COLOR_RAIL_WHITE
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Arena.COLOR_RAIL_BLACK
	var frame := Node3D.new()
	var outer := size + Vector2(bar, bar) * 2.0
	# Top and bottom run the whole width; the sides fill between them.
	var sides := [
		[Vector2(0.0, (outer.y - bar) * 0.5), outer.x, true],
		[Vector2(0.0, -(outer.y - bar) * 0.5), outer.x, true],
		[Vector2(-(outer.x - bar) * 0.5, 0.0), size.y, false],
		[Vector2((outer.x - bar) * 0.5, 0.0), size.y, false],
	]
	for side: Array in sides:
		var centre: Vector2 = side[0]
		var length: float = side[1]
		var along_x: bool = side[2]
		var count := maxi(roundi(length / (Arena.RAIL_STRIPE * 0.5)), 1)
		var piece_length := length / count
		for i in count:
			var stripe := BoxMesh.new()
			stripe.size = Vector3(piece_length if along_x else bar, bar if along_x else piece_length, depth)
			stripe.material = white if i % 2 == 0 else black
			var piece := MeshInstance3D.new()
			piece.mesh = stripe
			var offset := -length * 0.5 + (float(i) + 0.5) * piece_length
			piece.position = Vector3(centre.x + (offset if along_x else 0.0), centre.y + (0.0 if along_x else offset), 0.0)
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			frame.add_child(piece)
	return frame


## A hatch: a dark pit with the shaft's striped edge, its lid hinged at the
## wall (`inward` points away from it) and left ajar, and a body on the rail
## layer that keeps walkers out (the rule of the shaft).
## The model of the hatch sunk in the floor to its frame, its lid to the wall,
## and the black of the chute in its opening: false without the art.
static func _hatch_model(body: Node3D, rect: Rect2, inward: Vector2, floor_y: float) -> bool:
	var scene := ObstacleLook.scene_of(HATCH_MODEL)
	if scene == null:
		return false
	var box := ObstacleLook.bounds_of(HATCH_MODEL)
	var scale := minf(rect.size.x / maxf(box.size.x, 0.001), rect.size.y / maxf(box.size.z, 0.001))
	var model := scene.instantiate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * scale
	var holder := Node3D.new()
	holder.name = "HatchModel"
	# Its lid stands at the wall side.
	holder.rotation.y = atan2(-inward.x, -inward.y)
	var top := box.position.y + box.size.y * HATCH_FRAME_TOP
	model.position = Vector3(-box.get_center().x, -top, -box.get_center().z) * scale
	holder.position = Vector3(0.0, floor_y + HATCH_OVER_FLOOR, 0.0)
	holder.add_child(model)
	body.add_child(holder)
	var hole := MeshInstance3D.new()
	hole.name = "Chute"
	var plane := PlaneMesh.new()
	plane.size = Vector2(box.size.x, box.size.z) * scale * HATCH_OPENING
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_PIT
	plane.material = dark
	hole.mesh = plane
	hole.position = Vector3(0.0, floor_y + HATCH_OVER_FLOOR + 0.005, 0.0)
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(hole)
	return true


## A drop of the room (the gallery's edge, a pit): a body on the `rail` layer
## over it, the void black, the shaft's striped edge on the floor round it.
static func _drop(rect: Rect2, index: int) -> StaticBody3D:
	var centre := rect.get_center()
	var body := StaticBody3D.new()
	body.name = DROP_NAME % index
	body.collision_layer = Layers.RAIL
	body.collision_mask = 0
	body.position = Vector3(centre.x, Arena.WALL_HEIGHT * 0.5, centre.y)
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, Arena.WALL_HEIGHT, rect.size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var floor_y := -Arena.WALL_HEIGHT * 0.5
	var void_mesh := MeshInstance3D.new()
	void_mesh.name = "Void"
	var plane := PlaneMesh.new()
	plane.size = rect.size
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_PIT
	plane.material = dark
	void_mesh.mesh = plane
	void_mesh.position = Vector3(0.0, floor_y + 0.025, 0.0)
	void_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(void_mesh)
	# Task 4: no striped frame - the broken floor's rim round the void.
	body.add_child(_rim(rect, floor_y))
	return body


## The broken rim of the floor round a drop: slabs of concrete, uneven, tilted,
## along every side of it (the wall's side has the wall). Rim, a Node3D.
static func _rim(rect: Rect2, floor_y: float) -> Node3D:
	var rim := Node3D.new()
	rim.name = "Rim"
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = COLOR_RIM
	concrete.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect)
	var half := rect.size * 0.5
	for side: Vector2 in [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]:
		var along := Vector2(absf(side.y), absf(side.x))
		var length := rect.size.x if side.y != 0.0 else rect.size.y
		var count := maxi(2, roundi(length / RIM_STEP))
		for i in count:
			var slab := BoxMesh.new()
			slab.size = Vector3(RIM_STEP * rng.randf_range(0.7, 1.1), RIM_HEIGHT, RIM_WIDTH * rng.randf_range(0.6, 1.2))
			slab.material = concrete
			var piece := MeshInstance3D.new()
			piece.mesh = slab
			var t := -length * 0.5 + (float(i) + 0.5) * length / count
			var at := side * Vector2(half.x, half.y) + along * t
			piece.position = Vector3(at.x, floor_y + RIM_HEIGHT * 0.5, at.y)
			piece.rotation = Vector3(rng.randf_range(-0.12, 0.12), atan2(along.x, along.y) + PI * 0.5 + rng.randf_range(-0.15, 0.15), rng.randf_range(-0.1, 0.1))
			rim.add_child(piece)
	return rim


static func _hatch(rect: Rect2, index: int, inward: Vector2) -> StaticBody3D:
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
	var floor_y := -Arena.WALL_HEIGHT * 0.5
	var pit := MeshInstance3D.new()
	pit.name = "Pit"
	var plane := PlaneMesh.new()
	plane.size = rect.size
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_PIT
	plane.material = dark
	pit.mesh = plane
	pit.position = Vector3(0.0, floor_y + 0.025, 0.0)
	pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(pit)
	if _hatch_model(body, rect, inward, floor_y):
		return body
	# The striped edge, lying on the floor round the pit.
	var edge := striped_frame(rect.size - Vector2(HATCH_EDGE, HATCH_EDGE) * 2.0, HATCH_EDGE, HATCH_EDGE_HEIGHT)
	edge.name = "Edge"
	edge.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	edge.position = Vector3(0.0, floor_y + HATCH_EDGE_HEIGHT * 0.5, 0.0)
	body.add_child(edge)
	# The lid: hinged at the wall edge, lifted LID_OPEN_DEG off the floor.
	var hinge := Node3D.new()
	hinge.name = "Lid"
	var wall_edge := -inward * (rect.size.x * 0.5)
	hinge.position = Vector3(wall_edge.x, floor_y + HATCH_EDGE_HEIGHT, wall_edge.y)
	hinge.rotation.y = atan2(inward.x, inward.y)
	body.add_child(hinge)
	var plate := BoxMesh.new()
	plate.size = Vector3(rect.size.x - HATCH_EDGE, 0.05, rect.size.y - HATCH_EDGE)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = COLOR_LID
	iron.roughness = 0.5
	iron.metallic = 0.4
	plate.material = iron
	var lid := MeshInstance3D.new()
	lid.mesh = plate
	# In the hinge's space +Z points into the room: the plate lies along it and tilts up.
	var tilt := Node3D.new()
	tilt.rotation.x = -deg_to_rad(LID_OPEN_DEG)
	hinge.add_child(tilt)
	lid.position = Vector3(0.0, 0.0, plate.size.z * 0.5)
	tilt.add_child(lid)
	return body
