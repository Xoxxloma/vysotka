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
##
## Rules §8я (task 21, idea 15; D-072): a theme a flat - its furniture, its floor,
## its lamp: on tier 1 a kitchen, a room, a bedroom, a communal flat (the one or
## two largest), an abandoned one; on tier 2 the workshops' back rooms - a utility
## room, a locker room, a store, a workers' rest room, an abandoned one. Only the
## kits there are (THEME_KITS: each kit one theme's, so two themes share none); a
## flat never takes its neighbour's theme while another is free, and never the
## same kits (each has one thing the other has not); a stove at most once a flat
## (STOVE_KITS), none on tier 2 (§8с.13).
##
## Task 31.9 (rules 8yal.9; the author on tier 2: «больше порядка, меньше
## разрушений»; the lead: the store's corridors «без трещин и проломов яруса 1»):
## `classic` (ClassicHall.on) - the bays kept: their walls the hall's clean plaster,
## whole (no wall knocked down, no piece fallen out), no abandoned bay, no junk,
## pile, shards or puddle among their kits (CLASSIC_SKIP: rather none).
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
## Rules §8я.1, 5: the themes of tier 1's flats and tier 2's back rooms.
const KITCHEN := &"kitchen"
const ROOM := &"room"
const BEDROOM := &"bedroom"
const COMMUNAL := &"communal"
const ABANDONED := &"abandoned"
const UTILITY := &"utility"
const LOCKERS := &"lockers"
const STORE := &"store"
const REST := &"rest"
## The themes drawn for a flat (the communal one and tier 2's large store by size).
const THEMES: Array[StringName] = [KITCHEN, ROOM, BEDROOM, ABANDONED]
const T2_THEMES: Array[StringName] = [UTILITY, LOCKERS, STORE, REST, ABANDONED]
## A theme's kits: [the main ones (one by the far wall), the side ones (one by
## the side wall)], only the kits there are; a kit one theme's a tier. Tier 2's
## abandoned is T2_ABANDONED.
const THEME_KITS: Dictionary[StringName, Array] = {
	KITCHEN: [["kitchen_pots", "family_corner_tv"], ["kitchen_sink", "sink", "kitchen_dinner", "wall_kitchen"]],
	ROOM: [["basement_desk", "honor_small", "basement_cabinet"], ["flat_coats", "scattered_chairs"]],
	BEDROOM: [["basement_bed", "flat_kids"], ["hangers", "flat_bundles"]],
	COMMUNAL: [["kitchen_commons", "family_corner"], ["basement_table", "threshold"]],
	ABANDONED: [["collapse", "flat_barricade", "junk"], ["chair_row", "fled", "shards"]],
	UTILITY: [["tech_valves", "tech_cabinets", "boiler_valves"], ["junk_tyres", "basement_water", "wall_pipes"]],
	LOCKERS: [["hall_bench", "basement_seat"], ["flat_coats", "hangers"]],
	STORE: [["store_rack", "store_crates"], ["junk_crates", "basement_crates", "basement_pile"]],
	REST: [["kitchen_dinner", "basement_table"], ["basement_heater", "scattered_chairs"]],
}
const T2_ABANDONED: Array = [["scrap_pile", "scrap_bay", "junk_wrecks"], ["edge_debris", "shards"]]
## Task 71 S11 (tier3.md §2: «кабинеты за стеклом»): on tier 3 the cut is the
## offices - desks, cabinets, servers (Offices' kits), parquet, no kitchen.
const OFFICE := &"office"
const OFFICE_KITS: Array = [["office_desk_triple", "office_servers", "office_cabinets"], ["office_cabinets", "office_bench"]]
## tier4.md §1.0: on tier 4 the cut is the palace's salons - its kits, its dark
## parquet, its silk walls, a cold white lamp.
const SALON := &"salon"
const SALON_KITS: Array = [["palace_sofa", "palace_holo_fireplace", "palace_display_case"], ["palace_console_table", "palace_banquette"]]
## The cuts of one theme a block (build's `one_theme`): their kits; their lamp cold white.
const ONE_THEME_KITS: Dictionary[StringName, Array] = {OFFICE: OFFICE_KITS, SALON: SALON_KITS}
## The kits with a stove in them (§8я.3: at most one a flat - so only the ones of
## a single stove are used: stove_island has two, kitchen_stove_row three).
const STOVE_KITS: Array[String] = ["kitchen_pots", "family_corner", "family_corner_tv", "kitchen_commons"]
## A theme's floor; tier 2 all bare concrete.
const THEME_FLOORS: Dictionary[StringName, String] = {
	KITCHEN: "linoleum", ROOM: "parquet", BEDROOM: "parquet", COMMUNAL: "linoleum", ABANDONED: "concrete",
	OFFICE: "parquet", SALON: "palace_parquet",
}
## An abandoned flat's lamp, dimmer.
const ABANDONED_LAMP := 0.35
## Rules §8с.13 (task 21, the critic's play-review): on tier 2 the cut is the
## store's bays - the largest an aisle of racks; bare concrete, no stove nor kitchen.
const STORE_LARGE := "store_aisle"
const STORE_FLOOR := "concrete"
## A theme's kit set by its flat (the tests: the meta of a flat's floor and kits).
const META_THEME := &"flat_theme"
const META_FLAT := &"flat_index"
const META_KIT := &"flat_kit"
## Task 31.9: kits a classic bay never takes while another fits (by a part of their name).
const CLASSIC_SKIP: Array[String] = ["junk", "pile", "shards", "debris", "scrap", "collapse", "water", "wrecks", "barricade", "fled"]
## Task 31.9: the block being built is a classic one (build's `classic`; build is
## one call, start to end, so the flag lives as long as it).
static var _classic: bool = false
## The one theme of every flat of the block being built (build's `one_theme`: tier 3's
## offices, tier 4's salons; &"" - the flats' own).
static var _one_theme: StringName = &""


## Draws the flats of the block `rect` (room space) under `holder`; `room`
## is the room's inner rectangle (no wall of its own where the block meets it).
## Returns how many things were placed.
static func build(holder: Node3D, rect: Rect2, room: Rect2, seed: int, store: bool = false, classic: bool = false, one_theme: StringName = &"") -> int:
	_classic = classic
	_one_theme = one_theme
	var placed := _build(holder, rect, room, seed, store)
	_classic = false
	_one_theme = &""
	return placed


static func _build(holder: Node3D, rect: Rect2, room: Rect2, seed: int, store: bool) -> int:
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
	# §8я.4: tier 2's aisle of racks once a block (two side by side were the same).
	if store and communal.size() > 1:
		communal.resize(1)
	if _one_theme != &"":
		communal.clear()
	# §8я.1, 5: a theme a flat - never its neighbour's while another is free.
	var themes: Array[StringName] = []
	for index in flats.size():
		var taken: Array[StringName] = []
		for other in index:
			if touch(flats[index], flats[other]):
				taken.append(themes[other])
		themes.append(_theme(communal.has(flats[index]), store, taken, rng))
	var placed := 0
	var kits_of: Array = []
	for index in flats.size():
		var near: Array = []
		for other in index:
			if touch(flats[index], flats[other]):
				near.append(kits_of[other])
		var kits: Array[String] = []
		placed += _flat(holder, walls, flats[index], themes[index], communal.has(flats[index]), store, near, rng, index, kits)
		kits_of.append(kits)
	var face: StandardMaterial3D = ClassicHall.PALACE.silk() if _one_theme == SALON else ClassicHall.plaster()
	holder.add_child(_walls(walls, face if _classic and RoomLook.available() else RoomLook.wall_material(), "FlatWalls"))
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
	if roll < KNOCKED_SHARE and not _classic:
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


## True when the flats `a` and `b` share a piece of a wall (0.3 m at least).
static func touch(a: Rect2, b: Rect2) -> bool:
	var share_y := minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
	var share_x := minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
	if (absf(a.end.x - b.position.x) < 0.02 or absf(b.end.x - a.position.x) < 0.02) and share_y > 0.3:
		return true
	return (absf(a.end.y - b.position.y) < 0.02 or absf(b.end.y - a.position.y) < 0.02) and share_x > 0.3


## §8я.1, 5: a flat's theme - the communal one for the largest (tier 2: the
## store's aisle), else drawn among those its neighbours have not (`taken`).
static func _theme(communal: bool, store: bool, taken: Array[StringName], rng: RandomNumberGenerator) -> StringName:
	if _one_theme != &"":
		return _one_theme
	if communal:
		return STORE if store else COMMUNAL
	var pool: Array[StringName] = (T2_THEMES if store else THEMES).duplicate()
	if _classic:
		pool.erase(ABANDONED)
	var free := pool.filter(func(theme: StringName) -> bool: return not taken.has(theme))
	if not free.is_empty():
		pool.assign(free)
	return pool[rng.randi_range(0, pool.size() - 1)]


## A theme's [main kits, side kits] on its tier.
static func kits_of(theme: StringName, store: bool) -> Array:
	if store and theme == ABANDONED:
		return T2_ABANDONED
	if ONE_THEME_KITS.has(theme):
		return ONE_THEME_KITS[theme]
	return THEME_KITS.get(theme, [[], []])


## One flat: its floor, a wall across a big one, its theme's furniture, its lamp.
## `near`: the kit sets of its neighbours built before it; `kits` gets its own.
## `communal`: the block's largest (tier 1 the communal flat, tier 2 the store's aisle).
static func _flat(holder: Node3D, walls: Array[Transform3D], flat: Rect2, theme: StringName, communal: bool, store: bool, near: Array, rng: RandomNumberGenerator, index: int, kits: Array[String]) -> int:
	var floor_material := StandardMaterial3D.new()
	var surface: String = THEME_FLOORS.get(theme, "linoleum")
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
	floor_mesh.set_meta(META_THEME, theme)
	floor_mesh.set_meta(META_FLAT, flat)
	holder.add_child(floor_mesh)
	var placed := 0
	var inner := flat
	if store and communal:
		# The store's large bay: an aisle of racks in its middle.
		placed += _kit(holder, STORE_LARGE, Vector3(flat.get_center().x, 0.0, flat.get_center().y), 0.0, rng, index, kits)
	elif communal:
		# A communal flat: its kitchen by the far wall (one stove, §8я.3), the
		# families' things along a side wall, a table in the middle.
		var main := _pick(kits_of(COMMUNAL, false)[0], near, 0, Vector2(flat.size.x - 2.0 * WALL, flat.size.y * 0.5), rng)
		if main != "":
			placed += _kit(holder, main, Vector3(flat.get_center().x, 0.0, flat.position.y + WALL + Kit.block_of(main).y * 0.5 + 0.05), 0.0, rng, index, kits)
		var side := _pick(kits_of(COMMUNAL, false)[1], near, 1, Vector2(flat.size.y * 0.5, flat.size.x * 0.4), rng)
		if side != "":
			placed += _kit(holder, side, Vector3(flat.position.x + WALL + Kit.block_of(side).y * 0.5 + 0.05, 0.0, flat.end.y - flat.size.y * 0.3), 90.0, rng, index, kits)
		placed += _kit(holder, "dining_table", Vector3(flat.get_center().x + 0.6, 0.0, flat.get_center().y + 0.8), rng.randf_range(-15.0, 15.0), rng, index, kits)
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
		# §8я: its theme's main kit by the far wall, a side one by the side wall,
		# each one that fits; never all its neighbour's.
		var sets := kits_of(theme, store)
		var side := _pick(sets[1], near, 1, Vector2(inner.size.y - 2.0 * WALL - 0.2, inner.size.x * 0.4), rng)
		var side_depth := Kit.block_of(side).y + 0.15 if side != "" else 0.0
		var room_x := inner.size.x - 2.0 * WALL - side_depth - 0.1
		var main := _pick(sets[0], near, 0, Vector2(room_x, inner.size.y * 0.55), rng)
		if main == "" and side_depth > 0.0:
			# No room for the main one beside the side one: the main one alone, if it fits so.
			var alone := _pick(sets[0], near, 0, Vector2(inner.size.x - 2.0 * WALL - 0.1, inner.size.y * 0.55), rng)
			if alone != "":
				main = alone
				side = ""
				side_depth = 0.0
		if main != "":
			var block := Kit.block_of(main)
			var left := inner.position.x + WALL + side_depth + 0.05 + block.x * 0.5
			var right := inner.end.x - WALL - 0.05 - block.x * 0.5
			var x := rng.randf_range(left, right) if right > left else (left + right) * 0.5
			placed += _kit(holder, main, Vector3(x, 0.0, inner.position.y + WALL + block.y * 0.5 + 0.05), 0.0, rng, index, kits)
		if side != "":
			var block := Kit.block_of(side)
			var top := inner.position.y + WALL + 0.05 + block.x * 0.5
			var bottom := inner.end.y - WALL - 0.05 - block.x * 0.5
			var z := rng.randf_range(top, bottom) if bottom > top else (top + bottom) * 0.5
			placed += _kit(holder, side, Vector3(inner.position.x + WALL + block.y * 0.5 + 0.05, 0.0, z), 90.0, rng, index, kits)
	# Its dim warm lamp: the corridor stays the brightest (an abandoned one's dimmer).
	var lamp := OmniLight3D.new()
	lamp.name = "FlatLamp%d" % index
	lamp.light_color = PlaceLook.LAMP_COLORS[Offices.LAMP_COLOR] if _one_theme != &"" else COLOR_LAMP
	lamp.light_energy = LAMP_ENERGY * rng.randf_range(0.6, 1.1) * (ABANDONED_LAMP if theme == ABANDONED else 1.0)
	lamp.omni_range = maxf(flat.size.x, flat.size.y) * 0.6
	lamp.light_specular = 0.1
	lamp.position = Vector3(inner.get_center().x, 2.3, inner.get_center().y)
	holder.add_child(lamp)
	return placed + 2


## §8я: one of `names` that fits `room` (its block: x along the wall, z out of
## it) and is in none of the neighbours' sets (`near`) when one such fits - else
## any that fits; "" none fits. A kit with no block always fits.
static func _pick(names: Array, near: Array, _slot: int, room: Vector2, rng: RandomNumberGenerator) -> String:
	var fits: Array[String] = []
	for name: String in names:
		var block := Kit.block_of(name)
		if block.x <= room.x and block.y <= room.y:
			fits.append(name)
	if fits.is_empty():
		return ""
	if _classic:
		# A kept bay: no junk at all - nothing there rather than a pile.
		fits.assign(fits.filter(func(name: String) -> bool: return not CLASSIC_SKIP.any(func(part: String) -> bool: return name.contains(part))))
		if fits.is_empty():
			return ""
	var fresh := fits.filter(func(name: String) -> bool:
		for kits: Array in near:
			if kits.has(name):
				return false
		return true)
	var pool: Array = fresh if not fresh.is_empty() else fits
	return pool[rng.randi_range(0, pool.size() - 1)]


static func _kit(holder: Node3D, name: String, at: Vector3, yaw_deg: float, rng: RandomNumberGenerator, index: int = -1, kits: Array[String] = []) -> int:
	var kit := Kit.make(name, rng.randi())
	if kit == null:
		return 0
	kit.position = at
	kit.rotation.y = deg_to_rad(yaw_deg)
	kit.set_meta(META_FLAT, index)
	kit.set_meta(META_KIT, name)
	PropLight.dim(kit)
	holder.add_child(kit)
	kits.append(name)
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
	if rng.randf() < FALLEN_SHARE and length > 3.0 and not _classic:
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
