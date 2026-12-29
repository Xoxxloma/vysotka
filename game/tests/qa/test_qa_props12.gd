## Acceptance, rules 8g.1: the props bigger by `props/scale` and per category (`props/scale_furniture`,
## `_appliance`, `_junk`); not the hero, the enemies, the walls (columns and inner walls too), the doors or the small
## litter; hazards and covers grow with their bodies; the knobs act from the next room, ways kept open.
extends "res://tests/qa/qa_base.gd"

## Kinds of obstacles that are no props (walls, columns, ducts, mains, scaffolding,
## the stage) or litter (shards, the pit's rebar): words of their kind.
const NOT_PROPS: Array[String] = ["pillar", "duct", "wall", "mains", "scaffold", "stage", "shards", "rebar"]


static func _is_prop(kind: StringName) -> bool:
	var text := String(kind).to_lower()
	if not (text.begins_with("kit:") or text.begins_with("props:")):
		return false
	return not NOT_PROPS.any(func(word: String) -> bool: return text.contains(word))


const CATALOG := "res://rooms/kits/assemblies.gd"


func _assembly_names() -> Array:
	if not ResourceLoader.exists(CATALOG):
		return []
	return (load(CATALOG) as GDScript).get_script_constant_map().get("NAMES", [])


## The obstacles of the template itself (not an assembly, not a pile of junk set by
## need when the generator is in), in their order: [index].
func _template_obstacles(layout: RoomLayout) -> Array[int]:
	var out: Array[int] = []
	var names := _assembly_names()
	for i in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(i))
		if (kind == "kit:junk" or names.has(kind.trim_prefix("kit:"))):
			continue
		out.append(i)
	return out


func _footprint(name: String) -> Rect2:
	return Assemblies.footprint(name)


func _layouts(knobs: Dictionary) -> Dictionary:
	for key: StringName in [&"props/scale", &"props/scale_furniture", &"props/scale_appliance", &"props/scale_junk"]:
		knob(key, float(knobs.get(key, 1.0)))
	var out: Dictionary = {}
	for id: StringName in PlaceRooms.IDS:
		out[id] = RoomTemplates.make(id, false)
	return out


## 1: at props/scale 1.3 every prop's footprint is 1.3 times the one at 1.0, each
## side; the walls, columns, ducts, doors, the room and the litter (decals, floor
## patches) the same. The floor's wear of tier 1's tiled places (RoomTemplates.HOUSE_DRESS.FLOOR_WEAR)
## RoomTemplates.HOUSE_DRESS.FLOOR_WEAR) lies on the open floor, which moves as the props grow:
## its patches by its bounds at both scales - none grown (_check_patches).
func test_the_props_grow_1_3_and_nothing_else() -> bool:
	await start_main(12101)
	await stage()
	var base := _layouts({})
	var grown := _layouts({&"props/scale": 1.3})
	var props := 0
	var others := 0
	var worn := 0
	var sensitive := false
	for id: StringName in base:
		var a: RoomLayout = base[id]
		var b: RoomLayout = grown[id]
		check_eq(b.size, a.size, "§8g.1 %s: the room the same" % id)
		check_eq(b.doors, a.doors, "§8g.1 %s: the doors the same" % id)
		var own_a := _template_obstacles(a)
		var own_b := _template_obstacles(b)
		check_eq(own_b.size(), own_a.size(), "control: %s, the same obstacles of the template" % id)
		for n in mini(own_a.size(), own_b.size()):
			var kind := a.obstacle_kind(own_a[n])
			var ratio := b.obstacles[own_b[n]].size / a.obstacles[own_a[n]].size
			if _is_prop(kind):
				props += 1
				check(absf(ratio.x - 1.3) < 0.01 and absf(ratio.y - 1.3) < 0.01, "§8g.1 %s: the prop %s grows 1.3: %s" % [id, kind, ratio])
			else:
				others += 1
				check(ratio.is_equal_approx(Vector2.ONE), "§8g.1 %s: %s is no prop and keeps its size: %s" % [id, kind, ratio])
		var decals_a: Array = a.get(&"decals") if a.get(&"decals") != null else []
		var decals_b: Array = b.get(&"decals") if b.get(&"decals") != null else []
		check_eq(decals_b, decals_a, "§8g.1 %s: the stains (decals) keep their size" % id)
		if RoomTemplates.HOUSE_DRESS.FLOOR_WEAR.applies(a, id):
			worn += 1
			sensitive = _check_patches(id, a, b) or sensitive
		else:
			check_eq(b.floor_patches, a.floor_patches, "§8g.1 %s: the floor's patches the same" % id)
	check(worn > 0 and sensitive, "control: places with the floor's wear %d, a patch at 1.0 over its bound / 1.3 (x1.3 would break it)" % worn)
	# §8д.1: an assembly's sizes after the props' scale - its footprint 1.3 times.
	for name: String in _assembly_names():
		knob(&"props/scale", 1.0)
		var small := _footprint(name)
		knob(&"props/scale", 1.3)
		var big := _footprint(name)
		props += 1
		var ratio := big.size / small.size
		check(absf(ratio.x - 1.3) < 0.01 and absf(ratio.y - 1.3) < 0.01, "§8д.1 (§8g.1) the assembly %s grows 1.3: %s" % [name, ratio])
	unknob(&"props/scale")
	check(props >= 30, "control: props compared: %d" % props)
	check(others >= 10, "control: walls and columns compared: %d" % others)
	await finish()
	return true


## The floor's wear of place `id` at 1.0 (`a`) and 1.3 (`b`): at both, no more than its PATCHES_MAX patches, each
## within its PATCH_SIZE_MAX and of a surface the place's passport names - none grown x1.3 with the props; true
## when a patch at 1.0 is over PATCH_SIZE_MAX / 1.3 on a side (a growth would show).
func _check_patches(id: StringName, a: RoomLayout, b: RoomLayout) -> bool:
	var wear: Script = RoomTemplates.HOUSE_DRESS.FLOOR_WEAR
	var most: int = wear.PATCHES_MAX
	var size_max: Vector2 = wear.PATCH_SIZE_MAX
	var surfaces: Array = PlaceRooms.passport(id).get("patches", [])
	var sensitive := false
	for row: Array in [[a, "1.0"], [b, "1.3"]]:
		var patches: Array[Dictionary] = (row[0] as RoomLayout).floor_patches
		check(patches.size() <= most, "§8g.1 %s at %s: %d floor patches, at most %d" % [id, row[1], patches.size(), most])
		for patch: Dictionary in patches:
			var size: Vector2 = (patch.get("rect", Rect2()) as Rect2).size
			check(size.x <= size_max.x + 0.01 and size.y <= size_max.y + 0.01, "§8g.1 %s at %s: a floor patch within %s, not grown: %s" % [id, row[1], size_max, size])
			check(surfaces.has(String(patch.get("surface", ""))), "§8g.1 %s: the patch's surface %s of its passport %s" % [id, patch.get("surface", ""), surfaces])
			if row[1] == "1.0" and (size.x > size_max.x / 1.3 or size.y > size_max.y / 1.3):
				sensitive = true
	return sensitive


## 1: the hero and the enemies keep their bodies at 1.3.
func test_the_hero_and_the_enemies_do_not_grow() -> bool:
	var radii: Array = []
	for scale: float in [1.0, 1.3]:
		await start_main(12102, {&"props/scale": scale})
		await stage()
		var creep := spawn(&"creep", Vector3(4.0, 0.0, 3.0))
		var brute := spawn(&"brute", Vector3(-4.0, 0.0, 3.0))
		await physics_frames(2)
		var row: Array = []
		for body: Node in [player, creep, brute]:
			for shape: Node in body.find_children("*", "CollisionShape3D", false, false):
				var capsule := (shape as CollisionShape3D).shape as CapsuleShape3D
				if capsule != null:
					row.append(snappedf(capsule.radius * (shape as Node3D).global_basis.get_scale().x, 0.001))
		radii.append(row)
		await finish()
	check(not (radii[0] as Array).is_empty(), "control: bodies measured")
	check_eq(radii[1], radii[0], "§8g.1 the hero's and the enemies' bodies the same at 1.3")
	return true


## 1: each category's knob grows its own props only: the three never share one, and
## together they are all props/scale grows. The stoves are appliances, the tables
## furniture, the junk junk.
func test_each_category_knob_grows_its_own_props() -> bool:
	await start_main(12103)
	await stage()
	await _each_category_by_the_assemblies()
	await finish()
	return true


## §8g.1 with the generator (§8д.1): each assembly grows by one category's knob, and by
## props/scale; the stove row the appliances', the dinner the furniture's, the crates
## the junk's. The template's own props as before, by their order.
func _each_category_by_the_assemblies() -> void:
	var keys: Array[StringName] = [&"props/scale", &"props/scale_furniture", &"props/scale_appliance", &"props/scale_junk"]
	var categories := {}
	for name: String in _assembly_names():
		for key in keys:
			knob(key, 1.0)
		var base := _footprint(name).size
		knob(&"props/scale", 1.5)
		check(_footprint(name).size.x > base.x * 1.01, "§8g.1 (§8д.1) the assembly %s grows with props/scale" % name)
		knob(&"props/scale", 1.0)
		var grown_by: Array[String] = []
		for category: String in ["furniture", "appliance", "junk"]:
			knob(StringName("props/scale_" + category), 1.5)
			if _footprint(name).size.x > base.x * 1.01:
				grown_by.append(category)
			knob(StringName("props/scale_" + category), 1.0)
		check_eq(grown_by.size(), 1, "§8g.1 the assembly %s grows by one category's knob: %s" % [name, grown_by])
		if grown_by.size() == 1:
			categories[name] = grown_by[0]
	for key in keys:
		unknob(key)
	check_eq(categories.get("kitchen_stove_row", ""), "appliance", "§8g.1 the stoves are appliances (kitchen_stove_row)")
	check_eq(categories.get("kitchen_dinner", ""), "furniture", "§8g.1 the tables are furniture (kitchen_dinner)")
	check_eq(categories.get("junk_crates", ""), "junk", "§8g.1 the junk is junk (junk_crates)")


## {"<id>#<index>": kind} of the obstacles that grew (size over 1.01 x the base's).
func _grown(layouts: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: StringName in [&"props/scale", &"props/scale_furniture", &"props/scale_appliance", &"props/scale_junk"]:
		knob(key, 1.0)
	for id: StringName in layouts:
		var a := RoomTemplates.make(id, false)
		var b: RoomLayout = layouts[id]
		for i in mini(a.obstacles.size(), b.obstacles.size()):
			if b.obstacles[i].size.x > a.obstacles[i].size.x * 1.01:
				out["%s#%d" % [id, i]] = String(a.obstacle_kind(i))
	return out


## {path under the arena: own size} of the meshes of the room built now - the mesh's
## box times its global scale, whatever way it lies (a kit's litter is turned anew in
## each build, its world box with it).
func _mesh_sizes() -> Dictionary:
	var out: Dictionary = {}
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.is_queued_for_deletion() or not mesh.is_visible_in_tree():
			continue
		out[String(arena.get_path_to(mesh))] = mesh.get_aabb().size * mesh.global_basis.get_scale().abs()
	return out


## 1: the small litter (papers, shards) is the floor's texture and keeps its size: a
## flat small thing of the kits (0.05 m or flatter, 0.5 m or narrower at 1.0) is the
## same at 1.3, while the kits' big things grow.
func test_the_litter_keeps_its_size() -> bool:
	await start_main(12106)
	await stage()
	var litter := 0
	var grown := 0
	for id: StringName in [PlaceRooms.KITCHEN, PlaceRooms.HALL, PlaceRooms.GALLERY]:
		var sizes: Array[Dictionary] = []
		for scale: float in [1.0, 1.3]:
			knob(&"props/scale", scale)
			arena.build(RoomTemplates.make(id, false))
			await physics_frames(2)
			sizes.append(_mesh_sizes())
		for key: String in sizes[0]:
			if not sizes[1].has(key) or not key.to_lower().contains("kit"):
				continue
			var a: Vector3 = sizes[0][key]
			var b: Vector3 = sizes[1][key]
			if a.y <= 0.05 and maxf(a.x, a.z) <= 0.5 and maxf(a.x, a.z) > 0.01:
				litter += 1
				check(absf(maxf(b.x, b.z) / maxf(a.x, a.z) - 1.0) < 0.02, "§8g.1 %s: the litter %s keeps its size: %s -> %s" % [id, key, a, b])
			elif a.y > 0.3 and absf(maxf(b.x, b.z) / maxf(a.x, a.z) - 1.3) < 0.02:
				grown += 1
	check(litter >= 3, "control: litter compared: %d" % litter)
	check(grown >= 10, "control: the kits' big things grew (built at 1.3): %d" % grown)
	await finish()
	return true


## The flat size of the body under `node`: the widest floor extent of its meshes
## together (a hazard is a model; its touch is reckoned from its size, no physics body).
static func _body_width(node: Node) -> float:
	var box := AABB()
	var first := true
	for mesh_node: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return 0.0 if first else maxf(box.size.x, box.size.z)


## The room's hazards: {"<kind> at <point>": body width} - its model (not its steam
## and the zone of its jet: what it does, not its body; the rules grow the body).
func _hazard_bodies() -> Dictionary:
	var out: Dictionary = {}
	for node in arena.find_children("*", "", true, false):
		# The room built before leaves its hazards till they are freed.
		if node is EnvTarget and not node.is_queued_for_deletion():
			var hazard := node as EnvTarget
			var body: Node = hazard.get_node_or_null(^"Model")
			out["%s at %s" % [hazard.kind, hazard.point]] = _body_width(body if body != null else hazard)
	return out


## 1: the hazards are props - at 1.3 a hazard's body is 1.3 times the one at 1.0, in the same room.
func test_the_hazards_grow_with_their_bodies() -> bool:
	await start_main(12105, {&"env/count_min": 4.0, &"env/count_max": 4.0})
	await stage()
	var compared := 0
	for id: StringName in [PlaceRooms.KITCHEN, PlaceRooms.HALL, PlaceRooms.GALLERY]:
		var bodies: Array[Dictionary] = []
		for scale: float in [1.0, 1.3]:
			knob(&"props/scale", scale)
			arena.build(RoomTemplates.make(id, false))
			await physics_frames(2)
			bodies.append(_hazard_bodies())
		for key: String in bodies[0]:
			if not bodies[1].has(key) or float(bodies[0][key]) <= 0.0:
				continue
			compared += 1
			check_near(float(bodies[1][key]) / float(bodies[0][key]), 1.3, "§8g.1 %s: the hazard %s grows with its body" % [id, key], 0.02)
	check(compared >= 3, "control: hazards compared: %d" % compared)
	await finish()
	return true


## 1: the knob acts from the next room. Set in a fight (as the F1 panel does), the room
## the hero is in stays; the next room's props are grown, their bodies where their
## footprints are, the ways to its doors and from its enemies' ways in open.
func test_the_knob_acts_from_the_next_room() -> bool:
	await start_main(12104, {&"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await physics_frames(3)
	var before: Array[Rect2] = arena.layout.obstacles.duplicate()
	edit_base(&"props/scale", 1.6)
	await physics_frames(5)
	check_eq(arena.layout.obstacles, before, "§8g.1 the room he is in keeps its props")
	if director.state == RunDirector.State.FIGHT:
		await clear_room(150.0)
	await physics_frames(5)
	var kind := &""
	RunSteps.answer_finds(director)
	for door_kind: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_FLATS", "KIND_VENT"]:
		var map := (Door as Script).get_script_constant_map()
		if map.has(door_kind) and door_of(map[door_kind]) != null:
			kind = map[door_kind]
			break
	check(kind != &"" and await walk_through(kind), "control: into the next room")
	await physics_frames(5)
	var layout := arena.layout
	var props := 0
	var names := _assembly_names()
	for i in layout.obstacles.size():
		if not _is_prop(layout.obstacle_kind(i)):
			continue
		props += 1
		var kind_text := String(layout.obstacle_kind(i)).trim_prefix("kit:")
		if names.has(kind_text):
			# An assembly: its spot its catalogue's footprint at the knob (either way round).
			var foot := _footprint(kind_text).size
			var size := layout.obstacles[i].size
			check(size.is_equal_approx(foot) or size.is_equal_approx(Vector2(foot.y, foot.x)), "§8д.1 (§8g.1) the next room's assembly %s at its footprint at the knob: %s, the catalogue %s" % [kind_text, size, foot])
		else:
			check_near(layout.obstacle_scale(i), 1.6, "§8g.1 the next room's prop %s grown by the knob" % layout.obstacle_kind(i), 0.001)
		# Its body where its footprint is: a point inside the footprint near its edge is solid.
		var rect := layout.obstacles[i]
		var inside := rect.get_center() + (rect.size * 0.5 - Vector2(0.15, 0.15)) * Vector2(1.0, 0.0)
		var at := arena.to_global(Vector3(inside.x, 0.5, inside.y))
		var query := PhysicsPointQueryParameters3D.new()
		query.position = at
		query.collision_mask = Layers.WORLD
		check(not player.get_world_3d().direct_space_state.intersect_point(query, 1).is_empty(), "§8g.1 the prop %s's body reaches its grown footprint" % layout.obstacle_kind(i))
	check(props > 0, "control: props in the next room: %d" % props)
	for door in arena.get_doors():
		var path: PackedVector3Array = arena.nav.find_path(player.global_position, door.global_position)
		check(not path.is_empty(), "§8g.1/R-55 at 1.6 a way to the door %s" % door.kind)
	for entry: EntryPoint in EntryPoint.all_of(arena):
		var path: PackedVector3Array = arena.nav.find_path(entry.global_position, player.global_position)
		check(not path.is_empty(), "§8g.1/R-55 at 1.6 a way from the enemies' way in at %s" % entry.global_position)
	await finish()
	return true


## The free stretch of `layout`'s wall at its wall kit `kit` (a decor item): between the nearest ends of the
## wall's mounts (neon, posters, signs) either side of it; -1 when the kit is not on a wall or not bounded.
static func _free_at_kit(layout: RoomLayout, kit: String) -> float:
	for item: Dictionary in layout.decor:
		var kind: String = item.get("kind", "")
		var kit_name: String = item.get("kit", "")
		if kind != "kit" or kit_name != kit:
			continue
		var at: Vector2 = item["at"]
		var low := -INF
		var high := INF
		for mount: Dictionary in layout.mounts:
			var inward: Vector2 = mount["inward"]
			var along := Vector2(absf(inward.y), absf(inward.x))
			var centre: Vector2 = mount["at"]
			# The mount's wall the kit's: the kit hangs on it, within 0.1 m.
			if absf((centre - at).dot(inward)) > 0.1:
				continue
			var width: float = mount["width"]
			var half := width * 0.5
			var t := (centre - at).dot(along)
			if t < 0.0:
				low = maxf(low, t + half)
			else:
				high = minf(high, t - half)
		if is_finite(low) and is_finite(high):
			return high - low
	return -1.0


## 1: the knobs act from the next room - the wall's things too. The stretch of a wall the neon and the posters
## leave to a wall kit (the shaft room's electrical cabinet) follows its size at the knob: narrower at
## props/scale 1.0 than at the default 1.3, by about the kit's own 0.3 of its width, and the default's again after,
## whatever was built before (Q-46 in docs/qa/acceptance.md: a width kept from the first room's knob).
func test_the_wall_things_follow_the_knob_from_the_next_room() -> bool:
	var room := &"t2_shaft_room"
	var kit := "electrical"
	var before := _free_at_kit(RoomTemplates.make(room, false, AssemblyPicks.new(), 0), kit)
	knob(&"props/scale", 1.0)
	var small := _free_at_kit(RoomTemplates.make(room, false, AssemblyPicks.new(), 0), kit)
	unknob(&"props/scale")
	var after := _free_at_kit(RoomTemplates.make(room, false, AssemblyPicks.new(), 0), kit)
	check(before > 0.0 and small > 0.0, "control: the %s's stretch bounded by mounts in %s: %.2f, %.2f" % [kit, room, before, small])
	# At 1.3 the kit is 1.3 times its width at 1.0: the stretch shorter by 0.3 / 1.3 of it at 1.3 at least.
	check(small < before - 0.5, "§8g.1 at props/scale 1.0 the %s's stretch of its wall narrower than at 1.3: %.2f, %.2f" % [kit, small, before])
	check_near(after, before, "§8g.1 back at the default the %s's stretch as before (no room's knob kept)" % kit, 0.001)
	return true
