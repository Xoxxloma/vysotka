## Task 5, the author's choice for the corridors: the flats next door in a cut
## instead of blind blocks. A block of the flats (a wall of the corridor's kind
## 3 m thick or more, CorridorTemplate.WALL) is drawn as the flats in it seen
## from above: their floors at the corridor's level, dark furniture of the kits
## inside with spills of small things, one dim warm lamp a flat - the fight in
## the corridor stays the brightest of the frame. The walls of the corridor (the
## block's own) stand to the height of the room's walls; the walls inside are
## cut low (INNER_HEIGHT), so the life in the flats shows over them (the lead).
## The dark of the cut is on top of each. The block's body is as it was: nobody
## goes in; the corridor's doors lead there only to the eye.
##
## The plan comes from the block's seed: the block split again and again into
## flats of FLAT_MIN-FLAT_MAX m; a wall between two is whole with a doorway, or
## only part of the way (the two make an L), or knocked down; the one or two
## largest are communal kitchens (families' corners round a dinner table); a
## wall across a big flat with a doorway; pieces of walls fallen; the floor's
## covering; the furniture. All the walls of a block are one MultiMesh, their
## cut another: two draws.
class_name FlatsLook
extends RefCounted

const FLAT_MIN := 4.0
const FLAT_MAX := 8.0
const WALL := 0.25
const PARTITION := 0.15
const INNER_HEIGHT := 1.6
const DOORWAY := 1.1
## A piece of a wall fell out (a flat in ruins) this often.
const FALLEN_SHARE := 0.25
## A wall between two flats knocked down, or only part of the way (an L).
const KNOCKED_SHARE := 0.12
const PARTIAL_SHARE := 0.25
## A flat this large at least may be a communal kitchen; one or two a block.
const COMMUNAL_AREA := 28.0
const FLOOR_DIM := Color(0.5, 0.5, 0.55)
const COLOR_LAMP := Color(1.0, 0.72, 0.42)
const LAMP_ENERGY := 0.9
## The furniture of a flat: the kits that stand by a wall (obstacle kits).
const FURNITURE: Array[String] = ["dining_table", "family_corner", "junk", "sink", "stove_island"]
const FLOORS: Array[String] = ["parquet", "linoleum", "linoleum", "concrete"]
## Rules §8с.13 (task 21, the critic's play-review): on tier 2 the cut is the
## store's bays - racks, crates, scrap on bare concrete, no stove nor kitchen;
## the largest bay an aisle of racks for the communal kitchen. A furniture list
## a tier (`store` in build()).
const STORE_FURNITURE: Array[String] = ["store_rack", "store_crates", "scrap_pile", "scrap_bay"]
const STORE_LARGE := "store_aisle"
const STORE_FLOOR := "concrete"


## Draws the flats of the block `rect` (room space) under `holder`; `room`
## is the room's inner rectangle (no wall of its own where the block meets it).
## Returns how many things were placed.
static func build(holder: Node3D, rect: Rect2, room: Rect2, seed: int, store: bool = false) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var walls: Array[Transform3D] = []
	# The block's own walls - the corridor's - where it does not meet the room's: high.
	var high := Arena.WALL_HEIGHT
	if rect.position.y > room.position.y + 0.01:
		_wall_run(walls, rect.position, Vector2(rect.end.x, rect.position.y), WALL, high, rng, false)
	if rect.end.y < room.end.y - 0.01:
		_wall_run(walls, Vector2(rect.position.x, rect.end.y), rect.end, WALL, high, rng, false)
	if rect.position.x > room.position.x + 0.01:
		_wall_run(walls, rect.position, Vector2(rect.position.x, rect.end.y), WALL, high, rng, false)
	if rect.end.x < room.end.x - 0.01:
		_wall_run(walls, Vector2(rect.end.x, rect.position.y), rect.end, WALL, high, rng, false)
	var flats: Array[Rect2] = []
	_split(rect, rng, walls, flats)
	# The largest one or two are communal kitchens.
	var by_area := flats.duplicate()
	by_area.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.get_area() > b.get_area())
	var communal: Array[Rect2] = []
	for flat: Rect2 in by_area.slice(0, rng.randi_range(1, 2)):
		if flat.get_area() >= COMMUNAL_AREA:
			communal.append(flat)
	var placed := 0
	for index in flats.size():
		placed += _flat(holder, walls, flats[index], communal.has(flats[index]), rng, index, store)
	holder.add_child(_walls(walls, RoomLook.wall_material(), "FlatWalls"))
	holder.add_child(_cuts(walls))
	return placed + 2


## Splits `rect` across its longer side until each part is a flat
## (FLAT_MIN-FLAT_MAX), the wall between each two parts as the seed says.
static func _split(rect: Rect2, rng: RandomNumberGenerator, walls: Array[Transform3D], flats: Array[Rect2]) -> void:
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	if length <= FLAT_MAX or length < FLAT_MIN * 2.0:
		flats.append(rect)
		return
	var cut := rng.randf_range(FLAT_MIN, length - FLAT_MIN)
	var first: Rect2
	var second: Rect2
	var a: Vector2
	var b: Vector2
	if along_x:
		first = Rect2(rect.position, Vector2(cut, rect.size.y))
		second = Rect2(rect.position + Vector2(cut, 0.0), Vector2(rect.size.x - cut, rect.size.y))
		a = rect.position + Vector2(cut, 0.0)
		b = a + Vector2(0.0, rect.size.y)
	else:
		first = Rect2(rect.position, Vector2(rect.size.x, cut))
		second = Rect2(rect.position + Vector2(0.0, cut), Vector2(rect.size.x, rect.size.y - cut))
		a = rect.position + Vector2(0.0, cut)
		b = a + Vector2(rect.size.x, 0.0)
	var roll := rng.randf()
	if roll < KNOCKED_SHARE:
		pass
	elif roll < KNOCKED_SHARE + PARTIAL_SHARE:
		# Only part of the way: the two flats make an L.
		var share := rng.randf_range(0.4, 0.65)
		if rng.randf() < 0.5:
			_wall_run(walls, a, a.lerp(b, share), PARTITION, INNER_HEIGHT, rng, false)
		else:
			_wall_run(walls, a.lerp(b, 1.0 - share), b, PARTITION, INNER_HEIGHT, rng, false)
	else:
		_wall_run(walls, a, b, PARTITION, INNER_HEIGHT, rng, true)
	_split(first, rng, walls, flats)
	_split(second, rng, walls, flats)


## One flat: its floor, a wall across a big one, its furniture, its lamp.
static func _flat(holder: Node3D, walls: Array[Transform3D], flat: Rect2, communal: bool, rng: RandomNumberGenerator, index: int, store: bool = false) -> int:
	var floor_material := StandardMaterial3D.new()
	var surface := "linoleum" if communal else FLOORS[rng.randi_range(0, FLOORS.size() - 1)]
	if store:
		surface = STORE_FLOOR
	var file: String = PlaceLook.SURFACES.get(surface, "")
	if file != "" and ResourceLoader.exists(PlaceLook.FLOOR_DIR + file):
		floor_material.albedo_texture = load(PlaceLook.FLOOR_DIR + file)
		floor_material.uv1_triplanar = true
		floor_material.uv1_world_triplanar = true
		floor_material.uv1_scale = Vector3.ONE / PlaceLook.PATCH_TILE
	floor_material.albedo_color = FLOOR_DIM
	floor_material.roughness = 0.9
	var plane := PlaneMesh.new()
	plane.size = flat.size
	plane.material = floor_material
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "FlatFloor%d" % index
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(flat.get_center().x, 0.01, flat.get_center().y)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(floor_mesh)
	var placed := 0
	var inner := flat
	if store and communal:
		# The store's large bay: an aisle of racks in its middle.
		placed += _kit(holder, STORE_LARGE, Vector3(flat.get_center().x, 0.0, flat.get_center().y), 0.0, rng)
	elif communal:
		# A communal kitchen: families' corners along its far wall, a table in the middle.
		var corners := clampi(floori(flat.size.x / 1.6), 2, 3)
		for i in corners:
			var x := flat.position.x + flat.size.x * (float(i) + 0.5) / corners
			placed += _kit(holder, "family_corner", Vector3(x, 0.0, flat.position.y + WALL + 0.4), 0.0, rng)
		placed += _kit(holder, "dining_table", Vector3(flat.get_center().x, 0.0, flat.get_center().y + 0.5), rng.randf_range(-15.0, 15.0), rng)
	else:
		# A wall across a big flat's longer side: a room and a kitchen, a doorway between.
		if maxf(flat.size.x, flat.size.y) >= 5.0:
			var at := rng.randf_range(0.4, 0.6)
			if flat.size.x >= flat.size.y:
				var x := flat.position.x + flat.size.x * at
				_wall_run(walls, Vector2(x, flat.position.y), Vector2(x, flat.end.y), PARTITION, INNER_HEIGHT, rng, true)
				inner = Rect2(flat.position, Vector2(flat.size.x * at, flat.size.y))
			else:
				var y := flat.position.y + flat.size.y * at
				_wall_run(walls, Vector2(flat.position.x, y), Vector2(flat.end.x, y), PARTITION, INNER_HEIGHT, rng, true)
				inner = Rect2(flat.position, Vector2(flat.size.x, flat.size.y * at))
		var count := rng.randi_range(1, 2)
		var furniture := STORE_FURNITURE if store else FURNITURE
		for i in count:
			var name := furniture[rng.randi_range(0, furniture.size() - 1)]
			var block := Kit.block_of(name)
			if i == 0:
				placed += _kit(holder, name, Vector3(inner.get_center().x + rng.randf_range(-0.3, 0.3) * inner.size.x, 0.0, inner.position.y + WALL + block.y * 0.5 + 0.05), 0.0, rng)
			else:
				placed += _kit(holder, name, Vector3(inner.position.x + WALL + block.y * 0.5 + 0.05, 0.0, inner.get_center().y + rng.randf_range(-0.2, 0.2) * inner.size.y), 90.0, rng)
	# Its dim warm lamp: the corridor stays the brightest.
	var lamp := OmniLight3D.new()
	lamp.name = "FlatLamp%d" % index
	lamp.light_color = COLOR_LAMP
	lamp.light_energy = LAMP_ENERGY * rng.randf_range(0.6, 1.1)
	lamp.omni_range = maxf(flat.size.x, flat.size.y) * 0.6
	lamp.light_specular = 0.1
	lamp.position = Vector3(inner.get_center().x, 2.3, inner.get_center().y)
	holder.add_child(lamp)
	return placed + 2


static func _kit(holder: Node3D, name: String, at: Vector3, yaw_deg: float, rng: RandomNumberGenerator) -> int:
	var kit := Kit.make(name, rng.randi())
	if kit == null:
		return 0
	kit.position = at
	kit.rotation.y = deg_to_rad(yaw_deg)
	PropLight.dim(kit)
	holder.add_child(kit)
	return 1


## A wall from `a` to `b` (axis-aligned), `thick` thick, `height` high: a doorway
## in it when `doorway`, a piece fallen out now and then.
static func _wall_run(walls: Array[Transform3D], a: Vector2, b: Vector2, thick: float, height: float, rng: RandomNumberGenerator, doorway: bool) -> void:
	var length := a.distance_to(b)
	var along := (b - a) / maxf(length, 0.001)
	var gaps: Array[Vector2] = []
	if doorway and length > DOORWAY * 2.0:
		var at := rng.randf_range(DOORWAY, length - DOORWAY)
		gaps.append(Vector2(at - DOORWAY * 0.5, at + DOORWAY * 0.5))
	if rng.randf() < FALLEN_SHARE and length > 3.0:
		var at := rng.randf_range(1.0, length - 1.0)
		gaps.append(Vector2(at - 0.6, at + 0.6))
	gaps.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	var from := 0.0
	for gap in gaps:
		if gap.x > from + 0.05:
			_piece(walls, a + along * from, a + along * gap.x, thick, height)
		from = maxf(from, gap.y)
	if length > from + 0.05:
		_piece(walls, a + along * from, b, thick, height)


static func _piece(walls: Array[Transform3D], a: Vector2, b: Vector2, thick: float, height: float) -> void:
	var middle := (a + b) * 0.5
	var size := Vector3(maxf(absf(b.x - a.x), thick), height, maxf(absf(b.y - a.y), thick))
	walls.append(Transform3D(Basis.IDENTITY.scaled(size), Vector3(middle.x, height * 0.5, middle.y)))


static func _walls(walls: Array[Transform3D], material: Material, node_name: String) -> MultiMeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	if material != null:
		box.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	many.instance_count = walls.size()
	for i in walls.size():
		many.set_instance_transform(i, walls[i])
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = many
	return node


## The dark cut on top of every wall, as on the room's.
static func _cuts(walls: Array[Transform3D]) -> MultiMeshInstance3D:
	var tops: Array[Transform3D] = []
	for wall in walls:
		var size := wall.basis.get_scale()
		tops.append(Transform3D(Basis.IDENTITY.scaled(Vector3(size.x, RoomLook.CUT_HEIGHT, size.z)), Vector3(wall.origin.x, size.y + RoomLook.CUT_HEIGHT * 0.5, wall.origin.z)))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = RoomLook.COLOR_CUT
	dark.roughness = 0.9
	var node := _walls(tops, dark, "FlatCuts")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
