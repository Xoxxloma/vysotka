## Tier 2's «modernising» overlays (docs/levels/tier2.md §5, H1-H12): the
## state's AI bolted onto the old iron. The same models go onto many props in
## Godot; the props' own models are never redrawn.
##
## The lead's plan (slice B): only on tier 2 for now (its t2_* places, the
## Brigade's hall, the checkpoint). On about `overlays/share` (60 %) of a
## room's things from TABLE; the rest stay old iron, and that contrast is the
## point. Each takes 1 to `overlays/most` (3) overlays, all chosen by the
## room's seed.
##
## Each overlay goes "in its place": a ray onto the prop's own mesh from the
## side its row names. FRONT is the face toward the hall (the kit's +Z; a big
## module, H7). SIDES are ±X. TOP is for the sensor H9 and the relay H10, so
## the game's camera reads them. Never the back against a wall. Each sits at its
## row's share of the model's height (a moving thing on its fixed part only:
## the press's base, the ladle's traverse), flat on the surface it hit and
## sized as its kind.
##
## Each overlay is a child of the prop's model node: it breaks and hides with
## it. No body. Its colours lifted as every prop's (PropLight). Its textures
## went through tools/models/props/ochre_to_yellow.py.
class_name Overlays
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"overlays/on": 1.0,
	&"overlays/share": 0.6,
	&"overlays/most": 3.0,
	&"overlays/scale": 1.3,
}
const NODE_PREFIX := "Overlay_"
## Where on its prop an overlay goes: the face to the hall, the sides, the top.
const FRONT := &"front"
const SIDES := &"sides"
const TOP := &"top"
## How it sits: its back on a wall-like face, or its foot on a floor-like one.
const ON_WALL := &"wall"
const ON_FOOT := &"foot"
## The overlays: [their largest size (m), how they sit].
const KINDS: Dictionary[String, Array] = {
	"worker_port": [0.5, ON_WALL],
	"pass_reader": [0.22, ON_WALL],
	"clamp_bracket": [0.3, ON_WALL],
	"servo": [0.7, ON_WALL],
	"ai_module_broken": [0.5, ON_WALL],
	"battery_pack": [0.45, ON_WALL],
	"ai_module_big": [0.6, ON_WALL],
	"ai_module_small": [0.32, ON_WALL],
	"sensor_head": [0.38, ON_FOOT],
	"relay_antenna": [0.8, ON_FOOT],
	"cooling_block": [0.45, ON_WALL],
	"junction_box": [0.34, ON_WALL],
}
## The lead after the first frames («the epoch seen from above»): all 1.3 times
## (overlays/scale), the big module and the sensor 1.4 - these over the rest.
const BIGGER: Dictionary[String, float] = {"ai_module_big": 1.4 / 1.3, "sensor_head": 1.4 / 1.3}
## Per prop, what may go on it - [overlay, where, its height's band (shares of
## the model's height, low and high)]. A prop's first row comes first; the rest
## are drawn by the seed.
const TABLE: Dictionary[String, Array] = {
	"cnc_lathe": [["ai_module_big", FRONT, 0.35, 0.8], ["clamp_bracket", SIDES, 0.3, 0.7], ["junction_box", SIDES, 0.2, 0.6], ["sensor_head", TOP, 0.0, 1.0], ["cooling_block", SIDES, 0.3, 0.8]],
	"control_cabinet": [["cooling_block", SIDES, 0.4, 0.85], ["relay_antenna", TOP, 0.0, 1.0], ["junction_box", FRONT, 0.2, 0.5], ["ai_module_big", FRONT, 0.45, 0.85]],
	"server_cabinet": [["cooling_block", SIDES, 0.4, 0.85], ["relay_antenna", TOP, 0.0, 1.0], ["junction_box", FRONT, 0.2, 0.5], ["ai_module_big", FRONT, 0.45, 0.85]],
	"electrical_panel": [["junction_box", FRONT, 0.2, 0.7], ["ai_module_small", FRONT, 0.4, 0.9]],
	# Moving things: on their fixed base only.
	"robot_arm": [["ai_module_small", SIDES, 0.05, 0.3], ["battery_pack", SIDES, 0.05, 0.3], ["cooling_block", SIDES, 0.05, 0.3]],
	"manipulator_arm": [["ai_module_small", SIDES, 0.05, 0.3], ["battery_pack", SIDES, 0.05, 0.3], ["cooling_block", SIDES, 0.05, 0.3]],
	"pouring_robot": [["battery_pack", SIDES, 0.05, 0.3], ["cooling_block", SIDES, 0.05, 0.3], ["ai_module_small", SIDES, 0.05, 0.3]],
	"assembly_line": [["ai_module_small", SIDES, 0.3, 0.8], ["sensor_head", TOP, 0.0, 1.0], ["junction_box", SIDES, 0.2, 0.7]],
	"conveyor_end": [["ai_module_small", SIDES, 0.3, 0.8], ["sensor_head", TOP, 0.0, 1.0], ["junction_box", SIDES, 0.2, 0.7]],
	"cupola": [["sensor_head", TOP, 0.0, 1.0], ["junction_box", SIDES, 0.1, 0.35]],
	# The ladle: its servo on the traverse over its bowl, never the bowl.
	"ladle_hoist": [["servo", SIDES, 0.86, 1.0]],
	"factory_gates": [["servo", FRONT, 0.75, 0.95], ["pass_reader", FRONT, 0.4, 0.6]],
	"sewing_row": [["ai_module_small", FRONT, 0.4, 0.9]],
	"fabric_arm": [["ai_module_small", SIDES, 0.05, 0.4]],
	"battery_rack": [["junction_box", FRONT, 0.4, 0.8], ["battery_pack", SIDES, 0.2, 0.6]],
	"battery_bank": [["junction_box", FRONT, 0.4, 0.8], ["battery_pack", SIDES, 0.2, 0.6]],
	"charge_station": [["battery_pack", SIDES, 0.2, 0.6], ["junction_box", FRONT, 0.3, 0.7]],
	"engine_generator": [["cooling_block", SIDES, 0.3, 0.8], ["junction_box", FRONT, 0.3, 0.7]],
	"mould_row": [["sensor_head", TOP, 0.0, 1.0]],
	"cutting_table": [["ai_module_small", SIDES, 0.4, 0.9]],
	"guard_booth": [["sensor_head", TOP, 0.0, 1.0], ["relay_antenna", TOP, 0.0, 1.0]],
	"punch_clock": [["pass_reader", FRONT, 0.4, 0.7]],
	"soda_machine": [["pass_reader", FRONT, 0.4, 0.6]],
}
## The press's frame (its posts at the plate's sides): its servo and module.
const PRESS: Array = [["servo", SIDES, 0.15, 0.6], ["ai_module_big", SIDES, 0.15, 0.6]]
## Rays start this far outside a model's box; an inner margin of its face; tries.
const RAY_OUT := 0.6
const INNER := 0.15
const TRIES := 8
## Two overlays of one prop this far apart at least.
const APART := 0.45
## A hit counts when the surface faces the ray this squarely at least.
const SQUARE := 0.55
## A top's spot this flat at least (its normal's up).
const FLAT := 0.85

static var _shapes: Dictionary = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## True for the places that take overlays now (the lead: tier 2 first).
static func room_takes(layout: RoomLayout) -> bool:
	var id := String(layout.id)
	return id.begins_with(RoomTemplates.T2_PREFIX) or layout.id == AssemblyHall.ID or layout.id == Stairway.ID


## Dresses every kit of the room's `look` (its obstacles' and its decor's).
## Returns how many overlays went on.
static func dress_room(layout: RoomLayout, look: Node3D) -> int:
	if tuned(&"overlays/on") < 0.5 or not room_takes(layout):
		return 0
	var placed := 0
	for node in look.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null or not TABLE.has(item.prop) or item.get_child_count() == 0:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([layout.dress_seed, String(layout.id), String(look.get_path_to(item))])
		if rng.randf() >= tuned(&"overlays/share"):
			continue
		placed += dress_item(item, rng)
	return placed


## 1 to `overlays/most` overlays on the model of `item` by `rng`, each on its
## mesh. Returns how many.
static func dress_item(item: KitItem, rng: RandomNumberGenerator) -> int:
	return _dress_model(item, _model_of(item), TABLE.get(item.prop, []), rng, int(tuned(&"overlays/most")))


## The lead after db655f6: the press on its model (MachinePress) - its servo
## (H4) and big module (H7) on its frame, never its head: the frame is its
## model node once the head and the ram have left it. Always one or two.
static func dress_press(press: Node3D, frame: Node3D) -> int:
	if tuned(&"overlays/on") < 0.5:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["press", press.get(&"rect")])
	return _dress_model(press, frame, PRESS, rng, 2)


## 1 to `most` overlays from `rows` on `model`'s meshes (in `space`), by `rng`.
static func _dress_model(space: Node3D, model: Node3D, rows: Array, rng: RandomNumberGenerator, most: int) -> int:
	if model == null or rows.is_empty():
		return 0
	var item := space
	var meshes := _meshes(model, item)
	if meshes.is_empty():
		return 0
	var box := _box(meshes)
	var order: Array = rows.duplicate()
	var first: Array = order.pop_front()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: Variant = order[i]
		order[i] = order[j]
		order[j] = keep
	order.push_front(first)
	var count := rng.randi_range(1, clampi(most, 1, order.size()))
	var spots: Array[Vector3] = []
	var placed := 0
	for row: Array in order:
		if placed >= count:
			break
		var hit := _find(meshes, box, row, rng, spots)
		if hit.is_empty():
			continue
		var overlay := make(String(row[0]))
		if overlay == null:
			continue
		_seat(overlay, String(row[0]), hit["at"], hit["normal"], rng)
		# Under the prop's model node: it breaks and hides with it.
		var holder := Node3D.new()
		holder.name = NODE_PREFIX + String(row[0])
		holder.transform = _relative(model, item).affine_inverse() * overlay.transform
		overlay.transform = Transform3D.IDENTITY
		holder.add_child(overlay)
		model.add_child(holder)
		spots.append(hit["at"])
		placed += 1
	return placed


## The overlay `name`'s model brought to its size, lifted; null without it.
static func make(name: String) -> Node3D:
	var scene := ObstacleLook.scene_of(name)
	if scene == null:
		return null
	var box := ObstacleLook.bounds_of(name)
	var size := float(KINDS.get(name, [0.4])[0]) * tuned(&"overlays/scale") * float(BIGGER.get(name, 1.0))
	var scale := size / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 0.001))
	var model := scene.instantiate() as Node3D
	PropLight.lift(model)
	model.scale = Vector3.ONE * scale
	var root := Node3D.new()
	root.add_child(model)
	# Its back (-Z) or its foot (-Y) at the root, its middle over it.
	if String(KINDS.get(name, [0.0, ON_WALL])[1]) == ON_FOOT:
		model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	else:
		model.position = Vector3(-box.get_center().x, -box.get_center().y, -box.position.z) * scale
	return root


## A spot on the meshes for `row`: a ray from its side, inside its band.
## {at, normal} in the item's space; empty when every try missed.
static func _find(meshes: Array, box: AABB, row: Array, rng: RandomNumberGenerator, taken: Array[Vector3]) -> Dictionary:
	var side := StringName(row[1])
	var low := box.position.y + box.size.y * float(row[2])
	var high := box.position.y + box.size.y * float(row[3])
	for attempt in TRIES:
		var from := Vector3.ZERO
		var way := Vector3.ZERO
		var x := rng.randf_range(box.position.x + box.size.x * INNER, box.end.x - box.size.x * INNER)
		var z := rng.randf_range(box.position.z + box.size.z * INNER, box.end.z - box.size.z * INNER)
		var y := rng.randf_range(low, high)
		match side:
			FRONT:
				from = Vector3(x, y, box.end.z + RAY_OUT)
				way = Vector3.FORWARD
			SIDES:
				var right := rng.randf() < 0.5
				from = Vector3(box.end.x + RAY_OUT if right else box.position.x - RAY_OUT, y, z)
				way = Vector3.LEFT if right else Vector3.RIGHT
			_:
				from = Vector3(x, box.end.y + RAY_OUT, z)
				way = Vector3.DOWN
		var hit := _ray(meshes, from, way)
		if hit.is_empty():
			continue
		var at: Vector3 = hit["at"]
		var normal: Vector3 = hit["normal"]
		if normal.dot(-way) < SQUARE:
			continue
		# On top: a flat place to stand on, not a slope.
		if side == TOP and normal.y < FLAT:
			continue
		if side != TOP and (at.y < low - 0.05 or at.y > high + 0.05):
			continue
		if taken.any(func(other: Vector3) -> bool: return other.distance_to(at) < APART):
			continue
		return hit
	return {}


## The nearest hit of a ray (item space) on `meshes` ([mesh, its transform in
## the item's space]): {at, normal}.
static func _ray(meshes: Array, from: Vector3, way: Vector3) -> Dictionary:
	var best := {}
	var best_distance := INF
	for pair: Array in meshes:
		var shape := _shape((pair[0] as MeshInstance3D).mesh)
		if shape == null:
			continue
		var to_mesh := (pair[1] as Transform3D).affine_inverse()
		var local_from := to_mesh * from
		var local_way := (to_mesh.basis * way).normalized()
		var result: Dictionary = shape.intersect_ray(local_from, local_way)
		if result.is_empty():
			continue
		var at: Vector3 = (pair[1] as Transform3D) * (result["position"] as Vector3)
		var distance := from.distance_to(at)
		if distance < best_distance:
			best_distance = distance
			var normal: Vector3 = ((pair[1] as Transform3D).basis * (result["normal"] as Vector3)).normalized()
			# The face's side the ray came from (meshes drawn both ways).
			if normal.dot(way) > 0.0:
				normal = -normal
			best = {"at": at, "normal": normal}
	return best


## The overlay's transform in the item's space: at `at`, its back (or foot) on
## the surface of `normal`, turned at random about it.
static func _seat(overlay: Node3D, name: String, at: Vector3, normal: Vector3, rng: RandomNumberGenerator) -> void:
	var foot := String(KINDS.get(name, [0.0, ON_WALL])[1]) == ON_FOOT
	var basis := Basis()
	if foot:
		var up := normal
		var spin := rng.randf_range(0.0, TAU)
		var ahead := Vector3(sin(spin), 0.0, cos(spin))
		if absf(ahead.dot(up)) > 0.9:
			ahead = Vector3.RIGHT
		var right := up.cross(ahead).normalized()
		basis = Basis(right, up, right.cross(up).normalized())
	else:
		var out := normal
		var up := Vector3.UP if absf(out.dot(Vector3.UP)) < 0.9 else Vector3.BACK
		var right := up.cross(out).normalized()
		basis = Basis(right, out.cross(right).normalized(), out)
		# A quarter turn now and then: not all alike.
		if rng.randf() < 0.25:
			basis = basis * Basis(Vector3.BACK, PI * 0.5)
	overlay.transform = Transform3D(basis, at + normal * 0.005)


## The prop's model node of `item` (KitItem's drawn child).
static func _model_of(item: KitItem) -> Node3D:
	for child in item.get_children():
		if child is Node3D and child.has_meta(&"prop"):
			return child
	return null


## Its meshes with their transforms in the item's space.
static func _meshes(model: Node3D, item: Node3D) -> Array:
	var out: Array = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or String(mesh.name).ends_with("Xray") or String(mesh.get_parent().name).begins_with(NODE_PREFIX):
			continue
		out.append([mesh, _relative(mesh, item)])
	return out


static func _box(meshes: Array) -> AABB:
	var out := AABB()
	var first := true
	for pair: Array in meshes:
		var box := (pair[1] as Transform3D) * (pair[0] as MeshInstance3D).mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


## `node`'s transform in `ancestor`'s space (without the tree's globals).
static func _relative(node: Node3D, ancestor: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var walk: Node = node
	while walk != null and walk != ancestor:
		if walk is Node3D:
			out = (walk as Node3D).transform * out
		walk = walk.get_parent()
	return out


## A mesh's triangles for rays, made once for each mesh.
static func _shape(mesh: Mesh) -> TriangleMesh:
	if mesh == null:
		return null
	if not _shapes.has(mesh):
		_shapes[mesh] = mesh.generate_triangle_mesh()
	return _shapes[mesh]
