## Every window on the street, on every tier, in every kind of its rooms, has the night city in its glass
## (docs/art-bible.md; NIGHT_CITY), never a flat colour; the windows of one row show different pieces of it.
extends TestCase

const NIGHT_CITY := preload("res://art/night_city.gd")
const ZONE_ROOM := preload("res://rooms/zone_room.gd")
const NIGHT_ROOM := preload("res://rooms/night_room.gd")
const SIDE_CORRIDOR := preload("res://rooms/side_corridor.gd")
const SEEDS: Array[int] = [1, 7]
## The kits named windows that are windows of a room: the queue's hatch, the Institution's counter. Any other «window»
## kit is one on the street.
const INNER_WINDOWS: Array[String] = ["nb_issue_window", "office_window"]
## The windows of a row nearer than this (m) are neighbours; their pieces of the picture this share of it apart.
const ROW_STEP := 6.0
const APART := 0.1


## The places tier `tier` can build: its paths' pools and small rooms, its rest, its boss's, its residents'.
func _places(tier: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var def := Tiers.def(tier)
	for path in Tiers.PATHS:
		out.append_array(RoomTemplates.tier_pool(path, tier))
		out.append_array(RoomTemplates.SmallRooms.places(path, tier))
	out.append(StringName(def.prefix + String(PlaceKit.TIER_REST)))
	out.append(def.boss.arena)
	for id in EventRoom.ids():
		if PlaceKit.prefix_of(id) == def.prefix:
			out.append(id)
	return out


## Every layout of `tier` at SEEDS, plain and mirrored.
func _layouts(tier: int) -> Array[RoomLayout]:
	var out: Array[RoomLayout] = []
	for id in _places(tier):
		for room_seed in SEEDS:
			for mirrored: bool in [false, true]:
				out.append(RoomTemplates.make(id, mirrored, AssemblyPicks.new(), room_seed))
	return out


## The rooms of no tier's pool: the shelter, the hall, the stairs, the roof, the studio, the capital repairs, the
## easters.
func _other_layouts() -> Array[RoomLayout]:
	var out: Array[RoomLayout] = []
	for id: StringName in [Basement.ID, Lobby.ID, Stairway.ID, RoofRoom.ID, StudioRoom.ID, AssemblyHall.ID] + ClassRooms.IDS + CapitalRooms.TIER_1 + CapitalRooms.TIER_2:
		out.append(RoomTemplates.make(id, false, AssemblyPicks.new(), 1))
	out.append_array([ZONE_ROOM.make_zone(1), ZONE_ROOM.make_room(), NIGHT_ROOM.make(), SIDE_CORRIDOR.make()] as Array[RoomLayout])
	return out


## The windows `layout` asks for: its walls' and its street kits.
func _asked(layout: RoomLayout) -> int:
	var out := ClassicHall.upper_windows(layout).size()
	for middles: Array in ClassicHall.windows_of(layout).values():
		out += middles.size()
	for item: Dictionary in layout.decor:
		var kit: String = item.get("kit", "")
		out += 1 if _on_street(kit) else 0
	return out


func _on_street(kit: String) -> bool:
	return kit.contains("window") and not INNER_WINDOWS.has(kit)


## True when `mesh` has the city's picture on it.
func _has_city(mesh: MeshInstance3D) -> bool:
	var quad := mesh.mesh as QuadMesh
	if quad == null:
		return false
	var glass := quad.material as StandardMaterial3D
	return glass != null and glass.albedo_texture == NIGHT_CITY.city()


## The glass of `arena`'s wall windows: each window's holder and its pane.
func _wall_panes(arena: Arena) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for holder in arena.find_children("Window*", "Node3D", true, false):
		for node in holder.find_children("*", "MeshInstance3D", false, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh is QuadMesh:
				out.append(mesh)
	return out


## The panes of `arena`'s street kits: a kit's thin pieces of no prop (its frame's bars are thicker, an open sash is
## glass seen through).
func _kit_panes(arena: Arena) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in arena.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null or not item.prop.is_empty() or item.glass or item.size.z > 0.025:
			continue
		var kit := item.get_parent() as Kit
		if kit == null or not _on_street(kit.scene_file_path.get_file().get_basename()):
			continue
		for drawn in item.find_children("*", "MeshInstance3D", true, false):
			out.append(drawn as MeshInstance3D)
	return out


## Neighbours of a row (one wall, one height) with different pieces of the city.
func _check_row(label: String, panes: Array[MeshInstance3D]) -> int:
	var pairs := 0
	for a in panes.size():
		for b in range(a + 1, panes.size()):
			var from := panes[a].global_transform
			var to := panes[b].global_transform
			if not from.basis.is_equal_approx(to.basis) or absf(from.origin.y - to.origin.y) > 0.1 or from.origin.distance_to(to.origin) > ROW_STEP:
				continue
			var step := absf(_piece(panes[a]) - _piece(panes[b]))
			check(minf(step, 1.0 - step) >= APART, "%s: the windows at %.1f m show one piece of the city (%.2f apart)" % [label, from.origin.distance_to(to.origin), step])
			pairs += 1
	return pairs


func _piece(pane: MeshInstance3D) -> float:
	var glass := (pane.mesh as QuadMesh).material as StandardMaterial3D
	return glass.uv1_offset.x if glass != null else 0.0


## `layouts` drawn: every window with the city. Returns [the windows seen, the pairs of neighbours].
func _check_drawn(layouts: Array[RoomLayout]) -> Vector2i:
	var seen := Vector2i.ZERO
	for layout in layouts:
		var asked := _asked(layout)
		if asked == 0:
			continue
		var arena := Arena.new()
		arena.layout = layout
		add_node(arena)
		await physics_frames(1)
		var walls := _wall_panes(arena)
		var kits := _kit_panes(arena)
		for pane: MeshInstance3D in walls + kits:
			check(_has_city(pane), "%s: the city in the glass of %s" % [layout.id, pane.get_parent().name])
		check(walls.size() + kits.size() >= asked, "%s: its windows drawn: %d of %d" % [layout.id, walls.size() + kits.size(), asked])
		seen += Vector2i(walls.size() + kits.size(), _check_row(String(layout.id), walls))
		arena.queue_free()
		await physics_frames(1)
	return seen


func _check_tier(tier: int) -> void:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return
	var seen := await _check_drawn(_layouts(tier))
	check(seen.x > 0 and seen.y > 0, "control: tier %d's windows seen: %d, neighbours in a row: %d" % [tier, seen.x, seen.y])


func test_the_city_in_every_window_of_tier_1() -> bool:
	await _check_tier(1)
	return true


func test_the_city_in_every_window_of_tier_2() -> bool:
	await _check_tier(2)
	return true


func test_the_city_in_every_window_of_tier_3() -> bool:
	await _check_tier(3)
	return true


func test_the_city_in_every_window_of_tier_4() -> bool:
	await _check_tier(4)
	return true


func test_the_city_in_every_window_of_the_other_rooms() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var seen := await _check_drawn(_other_layouts())
	check(seen.x > 0, "control: windows seen: %d" % seen.x)
	return true
