## Task 71 S11 (docs/levels/tier3.md §1-2, §4; the critic's plan, S11 and §2): tier
## 3's places «t3_<form>» - the department's hall, the archive, the reception, the
## meeting hall (OfficeRooms) and tier 1's T and L corridors and its rest, set as
## the institution of old props and grey stand-ins (Offices). Each a fight room as
## the rules ask (its shaft, its doors, its ways in, its spawns free and reaching
## the hero, the same every time), no machines, no tier 1-2 assemblies or junk; the
## critic's layout: a narrow way (1.8-2.2 m) against the threes and otherwise flush
## or a full way (R-55), the courier's ring round the head's office, cover near
## everywhere (the typist's long lines broken), open floor from 10 x 8 m for the
## nomenklatura's pinball where it is met; §8яи (70.1): the wide come by two ways at
## least, the T corridor by three. Its surroundings are tier 1's with the
## institution's look and the same rules: the server cabinet a switchboard, the
## cooler a steam pipe, the pile of paper a barrel; a glass partition breaks as a
## cover when an enemy is thrown into it.
extends TestCase

const HEAVIES := preload("res://tests/test_corridor_heavies70.gd")
const BRUTE := preload("res://enemies/brute.tscn")
const LOADER := preload("res://enemies/loader.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_office_rooms71"
## The machines and the junk of tiers 1-2 (their kits) - none on tier 3.
const NOT_HERE: Array[String] = ["kit:junk", "kit:collapse", "kit:cnc_lathe", "kit:machine_stub", "kit:assembly_line", "kit:shop_machine_row", "kit:sewing_row"]
## The critic: cover within this of every free floor point (the typist's lines of
## more than 9 m broken) - in the rooms that are no pinball's (the meeting hall).
const COVER_NEAR := 5.5
const COVER_ROOMS: Array[StringName] = [&"t3_dept_hall", &"t3_archive", &"t3_reception"]
## The rooms with a narrow way against the threes.
const NARROW_ROOMS: Array[StringName] = [&"t3_dept_hall", &"t3_archive", &"t3_reception"]
## The courier's ring: free floor this wide round the head's office (tier3.md 1.1: 4-5 m).
const RING := 4.0
## S8: «Начальник отдела» - a nomenklatura (body 0.8 m) times 1.35.
const CHIEF_RADIUS := 1.08
## A gap this small is flush (R-55); sides overlapping by more than this face each other.
const FLUSH := 0.5
const FACING := 0.01

var _arena: Arena
var _player: Player
var _took: Array[StringName] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.env_took.is_connected(_on_took):
		Events.env_took.disconnect(_on_took)
	super()


func _places() -> Array[StringName]:
	var out: Array[StringName] = []
	for path: StringName in RoomTemplates.TIER3_POOL:
		for id: StringName in RoomTemplates.tier_pool(path, 3):
			if String(id).begins_with(RoomTemplates.T3_PREFIX):
				out.append(id)
	return out


func test_the_pool_of_tier_three_is_its_own() -> bool:
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_FLATS, RoomTemplates.PATH_VENT]:
		check(not RoomTemplates.tier_pool(path, 3).is_empty(), "%s: tier 3 has a pool" % path)
		check_eq(str(RoomTemplates.tier_pool(path, 2)), str(RoomTemplates.TIER2_POOL[path]), "%s: tier 2's pool as it was" % path)
	for id in _places():
		check(not TierPlan.pool(RoomTemplates.PATH_STAIRS, 3).is_empty(), "control: TierPlan reads it")
		check(RoomTemplates.is_fight_id(id), "%s: a fight room" % id)
	check(TierPlan.pool(RoomTemplates.PATH_STAIRS, 3).has(RoomTemplates.T3_CHIEF_ROOM), "S8: the chief's meeting hall is in «Отдел»'s pool")
	for old: String in Offices.JUNK_SWAPS:
		check(Kit.block_of(old) == Kit.block_of(Offices.JUNK_SWAPS[old]), "%s's place takes %s: the same block" % [old, Offices.JUNK_SWAPS[old]])
	for form: StringName in OfficeRooms.IDS:
		check(_places().has(StringName(RoomTemplates.T3_PREFIX + String(form))), "the critic: %s is a place of tier 3" % form)
	return true


func test_every_place_of_tier_three_is_a_fight_room_of_the_institution() -> bool:
	var ids := _places()
	ids.append(StringName(RoomTemplates.T3_PREFIX + String(RoomTemplates.TIER_REST)))
	for id in ids:
		var rest := RoomTemplates.form_of(id) == RoomTemplates.TIER_REST
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), hash([id, mirrored]))
			check(Offices.on(layout), "%s: a place of tier 3: %s" % [label, layout.id])
			check(layout.themes.is_empty() and layout.assemblies.is_empty(), "%s: no tier 1-2 assemblies" % label)
			for index in layout.obstacles.size():
				check(not NOT_HERE.has(String(layout.obstacle_kind(index))), "%s: no machine or junk of tiers 1-2: %s" % [label, layout.obstacle_kind(index)])
			check(layout.floor_patches.size() == 1 and bool(layout.floor_patches[0].get("whole", false)), "%s: tier3.md §4 its floor wall to wall" % label)
			var lamps := 0
			for item: Dictionary in layout.decor:
				if String(item.get("kind", "")) == "lamp":
					lamps += 1
					check_eq(String(item.get("color", "")), Offices.LAMP_COLOR, "%s: §4 the institution's light" % label)
			check(lamps >= 1, "%s: lit" % label)
			check(Workshops.lay(layout, 1, 7, true).values().all(func(laid: bool) -> bool: return not laid), "%s: the critic - no machines on tier 3" % label)
			check(layout.belts.is_empty() and layout.presses.is_empty(), "%s: no belt, no press" % label)
			if rest:
				continue
			check(layout.has_shaft(), "%s: the lift shaft" % label)
			check(layout.doors.size() >= 2, "%s: its doors: %d" % [label, layout.doors.size()])
			check(layout.entry_points.size() >= 3, "%s: 3 ways in or more: %d" % [label, layout.entry_points.size()])
			check(layout.is_free(layout.player_spawn, 0.7), "%s: the hero's way in free" % label)
			check(layout.panels.size() + layout.pipes.size() + layout.barrels.size() + layout.hatches.size() >= 2, "%s: §2.16 its surroundings" % label)
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				check(layout.is_free(spawn, 0.7), "%s: the spawn %s is free" % [label, spawn])
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
			var again := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), hash([id, mirrored]))
			check(again.obstacles == layout.obstacles and again.entry_points == layout.entry_points, "%s: the same in every run" % label)
	return true


## §8яи (70.1): the widest heavies (an elite brute, an elite loader) come by two ways
## in at least, the T corridor by three (test_corridor_heavies70's measure).
func test_the_wide_come_by_two_ways_the_t_corridor_by_three() -> bool:
	var director := WaveDirector.new()
	var radii: Array[float] = [
		director._body_width(BRUTE), director._body_width(BRUTE, true),
		director._body_width(LOADER), director._body_width(LOADER, true),
	]
	director.free()
	for id in _places():
		for mirrored: bool in [false, true]:
			for seed: int in [0, 1]:
				var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), seed)
				var least := 1000
				for radius in radii:
					least = mini(least, HEAVIES._wide_ways(layout, radius))
				var want := 3 if RoomTemplates.form_of(id) == PlaceRooms.CORRIDOR_T else 2
				if least < want:
					for at in layout.entry_points:
						print("      %s: way %s reach %.2f of %.2f (r %.2f)" % [id, at, EntryPoints.clear_reach(layout, at, layout.inward_normal(at), radii.max()), EntryPoints.line_end(), radii.max()])
				check(least >= want, "§8яи %s%s seed %d: %d ways hold the widest heavy (want %d)" % [id, " mirrored" if mirrored else "", seed, least, want])
				if id == RoomTemplates.T3_CHIEF_ROOM:
					var chief := HEAVIES._wide_ways(layout, CHIEF_RADIUS)
					check(chief >= 2, "S8 %s%s: the chief (r %.2f) comes by %d ways (want 2)" % [id, " mirrored" if mirrored else "", CHIEF_RADIUS, chief])
	return true


## The facing gaps of `layout`'s things between each other and to its walls.
static func _gaps(layout: RoomLayout) -> Array[float]:
	var out: Array[float] = []
	var rects: Array[Rect2] = layout.obstacles.duplicate()
	var half := layout.size * 0.5
	for i in rects.size():
		var a := rects[i]
		for gap: float in [a.position.x + half.x, half.x - a.end.x, a.position.y + half.y, half.y - a.end.y]:
			if gap > 0.001:
				out.append(gap)
		for j in range(i + 1, rects.size()):
			var b := rects[j]
			var over_x := minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
			var over_z := minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
			if over_x > FACING and over_z < 0.0:
				out.append(-over_z)
			elif over_z > FACING and over_x < 0.0:
				out.append(-over_x)
	return out


func test_flush_a_narrow_way_or_a_full_way() -> bool:
	for form: StringName in OfficeRooms.IDS:
		var id := StringName(RoomTemplates.T3_PREFIX + String(form))
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var narrow := 0
			for gap in _gaps(layout):
				var fine := gap < FLUSH or gap >= OfficeRooms.WAY - 0.001 or (gap >= OfficeRooms.NARROW.x - 0.001 and gap <= OfficeRooms.NARROW.y + 0.001)
				check(fine, "R-55 %s%s: a gap of %.2f m - flush, a narrow way of 1.8-2.2 or a way of 2.5" % [id, " mirrored" if mirrored else "", gap])
				if gap >= OfficeRooms.NARROW.x - 0.001 and gap <= OfficeRooms.NARROW.y + 0.001:
					narrow += 1
			if NARROW_ROOMS.has(id):
				check(narrow >= 1, "the critic %s: a narrow way against the threes" % id)
	return true


func test_the_courier_s_ring_round_the_head_s_office() -> bool:
	var layout := RoomTemplates.make(&"t3_dept_hall")
	var office := -1
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)) == "kit:office_cabin":
			office = index
	check(office >= 0, "tier3.md 1.1: the head's glass office in the middle")
	if office < 0:
		return true
	var ring := layout.obstacles[office].grow(RING)
	check(layout.bounds().encloses(ring), "the ring inside the hall")
	for index in layout.obstacles.size():
		if index != office:
			check(not layout.obstacles[index].intersects(ring), "the ring of %.0f m free: %s" % [RING, layout.obstacle_kind(index)])
	return true


func test_cover_near_every_free_point() -> bool:
	for id in COVER_ROOMS:
		var layout := RoomTemplates.make(id)
		var half := layout.size * 0.5
		var far := 0.0
		var at_far := Vector2.ZERO
		for x in range(int(-half.x) + 1, int(half.x)):
			for z in range(int(-half.y) + 1, int(half.y)):
				var at := Vector2(x, z)
				# (The doors' band by the far wall: their fronts are kept free; the
				# pinball's open floor: open by the critic's other ask.)
				var pinball: Rect2 = OfficeRooms.PINBALL_FLOOR.get(RoomTemplates.form_of(id), Rect2())
				if at.y < -half.y + 3.0 or pinball.has_point(at) or not layout.is_free(at, 0.3):
					continue
				var nearest := INF
				for rect in layout.obstacles:
					nearest = minf(nearest, Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.y, rect.position.y, rect.end.y)).distance_to(at))
				if nearest > far:
					far = nearest
					at_far = at
		check(far <= COVER_NEAR, "the critic %s: cover within %.1f m everywhere: %.1f m at %s" % [id, COVER_NEAR, far, at_far])
	return true


func test_open_floor_for_the_pinball() -> bool:
	for form: StringName in OfficeRooms.PINBALL_FLOOR:
		var floor_rect: Rect2 = OfficeRooms.PINBALL_FLOOR[form]
		check(floor_rect.size.x >= OfficeRooms.PINBALL.x and floor_rect.size.y >= OfficeRooms.PINBALL.y, "the critic %s: from 10 x 8 m: %s" % [form, floor_rect.size])
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(StringName(RoomTemplates.T3_PREFIX + String(form)), mirrored)
			var rect := Rect2(-floor_rect.end.x, floor_rect.position.y, floor_rect.size.x, floor_rect.size.y) if mirrored else floor_rect
			check(layout.bounds().encloses(rect), "%s: inside the room" % form)
			check(not layout.shaft.intersects(rect), "%s: off the shaft" % form)
			for index in layout.obstacles.size():
				check(not layout.obstacles[index].intersects(rect), "%s%s: the pinball's floor free of %s" % [form, " mirrored" if mirrored else "", layout.obstacle_kind(index)])
	check(not OfficeRooms.PINBALL_FLOOR.has(OfficeRooms.RECEPTION), "§8ях.3: no nomenklatura in the reception")
	# S8 (the lead): the chief's long table not in the middle of his room.
	var hall := RoomTemplates.make(RoomTemplates.T3_CHIEF_ROOM)
	var table := Rect2()
	for index in hall.obstacles.size():
		if String(hall.obstacle_kind(index)) == "kit:office_table":
			table = hall.obstacles[index] if table == Rect2() else table.merge(hall.obstacles[index])
	check(table != Rect2() and absf(table.get_center().x) >= 3.0, "S8: the long table off the middle: %s" % table)
	return true


# --- the surroundings ------------------------------------------------------------

func _on_took(_enemy: Node3D, what: StringName) -> void:
	_took.append(what)


func _begin(layout: RoomLayout) -> void:
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
	add_node(_player)
	_took = []
	Events.env_took.connect(_on_took)


func _target(kind: StringName) -> EnvTarget:
	for target in EnvTargets.targets(_arena):
		if target.kind == kind:
			return target
	return null


## A creep at `at` thrown by the player along `direction`.
func _throw(at: Vector3, direction: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, _arena.nav)
	creep.position = at
	creep.target = _player
	add_node(creep)
	await physics_frames(2)
	creep.throw_along(direction)
	return creep


## A room of tier 3 with tier 1's three hazards: the server cabinet on its west
## wall, the cooler on its east one, the paper on its floor.
func _env_room() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = &"t3_env_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.panels = PackedVector2Array([Vector2(-10.0, 0.0)])
	layout.pipes = PackedVector2Array([Vector2(10.0, 0.0)])
	layout.barrels = PackedVector2Array([Vector2(0.0, -4.0)])
	return layout


func test_the_surroundings_wear_the_institution_and_work_as_ever() -> bool:
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	_begin(_env_room())
	await physics_frames(2)
	var panel := _target(EnvTarget.KIND_PANEL)
	var pipe := _target(EnvTarget.KIND_PIPE)
	var barrel := _target(EnvTarget.KIND_BARREL)
	check(panel != null and pipe != null and barrel != null, "control: the three")
	if panel == null or pipe == null or barrel == null:
		return true
	check_eq(panel.model_override, "server_cabinet", "S11: the switchboard is a server cabinet")
	check_eq(pipe.model_override, "office_cooler", "S11: the pipe is a water cooler")
	check_eq(barrel.model_override, "cardboard_stack", "S11: the barrel is a pile of paper")
	check(pipe.get_node_or_null(^"OfficeStandIn") != null, "the cooler a stand-in of its own (no model yet)")
	# The server cabinet: a creep thrown into it is out (§2.17).
	var first := await _throw(Vector3(-6.0, 0.0, 0.0), Vector3.LEFT)
	await seconds(0.5)
	check(_took.has(EnvTarget.KIND_PANEL), "§2.17 the server cabinet takes it as a switchboard")
	check(not is_instance_valid(first) or first.health.is_dead(), "it is out")
	check(not panel.is_ready(), "the cabinet rests")
	# The cooler: 30 and a stun (§2.17).
	pipe.set_jet_clock(3.0)
	_took.clear()
	var second := await _throw(Vector3(6.0, 0.0, 0.0), Vector3.RIGHT)
	await seconds(0.4)
	check(_took.has(EnvTarget.KIND_PIPE), "§2.17 the cooler takes it as a pipe")
	check_near(second.health.max_hp - second.health.hp, 30.0, "§2.17 30", 0.01)
	check(second.is_stunned(), "and stunned")
	# The paper: the barrel's blast, once (§2.17).
	_took.clear()
	var third := await _throw(Vector3(-3.0, 0.0, -4.0), Vector3.RIGHT)
	await seconds(0.3)
	check(_took.has(EnvTarget.KIND_BARREL), "§2.17 the paper goes up as a barrel")
	check_near(third.health.max_hp - third.health.hp, 40.0, "§2.17 40 to the thrown one", 0.01)
	check(not barrel.is_ready(), "gone")
	return true


func test_tier_one_and_two_keep_their_hazards() -> bool:
	var layout := _env_room()
	layout.id = &"env_room"
	_begin(layout)
	await physics_frames(2)
	for target in EnvTargets.targets(_arena):
		check_eq(target.model_override, "", "%s: its own model off tier 3" % target.kind)
	return true


func test_a_glass_partition_breaks_as_a_cover_under_a_thrown_enemy() -> bool:
	check_eq(Kit.break_class_of("office_glass"), RoomLayout.BREAK_COVER, "S11: the glass partition is a cover that breaks")
	var layout := RoomTemplates.make(&"t3_dept_hall")
	var glass := -1
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)) == "kit:office_glass" and layout.obstacles[index].get_center().x < 0.0:
			glass = index
	check(glass >= 0, "control: the west glass partition")
	if glass < 0:
		return true
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	_begin(layout)
	await physics_frames(2)
	var rect := layout.obstacles[glass]
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, _arena.nav)
	creep.position = Vector3(rect.get_center().x + 0.5, 0.0, rect.position.y - 1.6)
	add_node(creep)
	for i in 120:
		await physics_frames(1)
		if creep.is_active():
			break
	creep.stun(30.0)
	var hp := creep.health.hp
	creep.throw_along(Vector3.BACK)
	for i in 60:
		await physics_frames(1)
		if not creep.is_thrown():
			break
	var broken := false
	for thing in Breakables.of(_arena):
		if thing.index == glass:
			broken = thing.is_broken()
	check(broken, "§2а.3 the glass breaks")
	check(hp - creep.health.hp > 25.0, "§2а.3 the throw's blow and more (the wall's as 64.10): %.1f" % (hp - creep.health.hp))
	check(creep.global_position.z < rect.end.y + 0.3, "its flight ends at the glass: z %.2f" % creep.global_position.z)
	return true


## The share of `texture`'s pixels (every 4th) of the screens' amber (hue 15-55°,
## saturated, lit).
static func _amber(texture: Texture2D) -> float:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var amber := 0
	var all := 0
	for y in range(0, image.get_height(), 4):
		for x in range(0, image.get_width(), 4):
			var colour := image.get_pixel(x, y)
			all += 1
			if colour.h * 360.0 > 15.0 and colour.h * 360.0 < 55.0 and colour.s > 0.35 and colour.v > 0.4:
				amber += 1
	return float(amber) / maxf(float(all), 1.0)


## tier3.md §4: the institution's own screens cold white - its terminals' amber
## in their game copy's picture (assets/ untouched), tier 1-2's as they were.
func test_the_institution_s_screens_are_cold_white() -> bool:
	var kit := Kit.make("office_servers", 3)
	var cold: Array[Texture2D] = []
	for node in kit.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and material.albedo_texture != null and material.albedo_texture.resource_path.contains(KitItem.COLD_SUFFIX):
				cold.append(material.albedo_texture)
	kit.free()
	check(not cold.is_empty(), "S11: the archive's terminals wear their cold picture")
	# The holo projector's lens and lights (the head's office): the clearest amber.
	var original := load("res://art/props/holo_projector/model_0.jpg") as Texture2D
	var copy := load("res://art/props/holo_projector/model_0%s.jpg" % KitItem.COLD_SUFFIX) as Texture2D
	check(_amber(original) > 0.002, "control: the projector's own picture has its amber: %.4f" % _amber(original))
	check(copy != null and _amber(copy) < _amber(original) * 0.25, "its cold copy next to none: %.4f" % (_amber(copy) if copy != null else -1.0))
	# Tier 2's lathe stands by its control cabinet (cnc_lathe), tier 1's hall its mail.
	var plain := Kit.make("cnc_lathe", 3)
	for node in plain.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and material.albedo_texture != null:
				check(not material.albedo_texture.resource_path.contains(KitItem.COLD_SUFFIX), "tiers 1-2 keep their amber: %s" % material.albedo_texture.resource_path)
	plain.free()
	return true
