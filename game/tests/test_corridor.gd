## The long corridor with doors (rules §8 «Комнаты», task 3): narrow and long,
## doors of the flats on both sides of it, a hall at its end with the shaft and
## the way out; 2-4 hazards, 3-6 covers, a narrow way, 3 or more ways in, and
## enemies let in by no more than 2 ways at once, so it is no mincer.
extends TestCase

const ID := CorridorTemplate.ID
## The corridor's run: from the near wall to the hall.
const CORRIDOR_Z := Vector2(-9.0, 21.0)
const NARROW_MIN := 1.2
const NARROW_MAX := 3.0
const DT := 1.0 / 60.0


func cleanup() -> void:
	Tuning.remove_modifiers(&"test_corridor")
	super.cleanup()


func _in_corridor(point: Vector2) -> bool:
	return point.y > CORRIDOR_Z.x and point.y < CORRIDOR_Z.y and absf(point.x) < CorridorTemplate.CORRIDOR_WIDTH * 0.5 + 0.01


func test_it_is_a_fight_room_narrow_long_with_a_hall_at_its_end() -> bool:
	check(RoomTemplates.FIGHT_IDS.has(ID) and RoomTemplates.IDS.has(ID), "a fight room of the pool")
	for mirrored: bool in [false, true]:
		var label := "mirrored" if mirrored else "as drawn"
		var layout := RoomTemplates.make(ID, mirrored)
		var nav := RoomNav.new(layout).with_radius(0.05)
		check(layout.has_shaft(), "%s: a lift shaft" % label)
		check(layout.shaft.position.y <= -layout.size.y * 0.5 + 0.01, "%s: the shaft in the hall, at the far wall" % label)
		# The corridor: 10 m across at every step of its 30 m, walls beyond.
		for z in range(-8, 21, 2):
			var across := 0
			for x in range(-7, 8):
				if nav.is_walkable_line(Vector3(x, 0.0, z), Vector3(x, 0.0, z)):
					across += 1
			check(across <= 11, "%s: at z %d the corridor is no wider than 10 m (%d of 15 m free)" % [label, z, across])
		check_near(-CORRIDOR_Z.x + CORRIDOR_Z.y, 30.0, "%s: 30 m long" % label)
		# The hall: 14 m across, 12 deep.
		for x in [-6.5, 6.5]:
			check(nav.is_walkable_line(Vector3(x, 0.0, -10.0), Vector3(x, 0.0, -17.0)), "%s: the hall reaches x %.1f" % [label, x])
		for wall in layout.obstacles.size():
			if layout.obstacle_kind(wall) == CorridorTemplate.WALL:
				check(absf(layout.obstacles[wall].get_center().x) > 5.0, "%s: the walls stand outside the corridor" % label)
		check(layout.player_spawn.y > 15.0, "%s: the hero comes in at the corridor's start" % label)
		for door in layout.doors:
			check(door.y <= -layout.size.y * 0.5 + 0.01, "%s: the way out in the hall's far wall" % label)
		# The run from the hero's way in to the way out goes through all of it.
		var route := RoomNav.new(layout).find_path(Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y), Vector3(layout.doors[0].x, 0.0, layout.doors[0].y + 1.0))
		check(not route.is_empty(), "%s: the way out can be reached" % label)
	return true


func test_covers_a_narrow_way_and_hazards_as_the_rules_ask() -> bool:
	for mirrored: bool in [false, true]:
		var label := "mirrored" if mirrored else "as drawn"
		var layout := RoomTemplates.make(ID, mirrored)
		var covers := CorridorTemplate.niches(layout).size()
		var cabinets: Array[Rect2] = []
		for index in layout.obstacles.size():
			var kind := layout.obstacle_kind(index)
			if kind != CorridorTemplate.WALL:
				covers += 1
			if kind == CorridorTemplate.CABINET:
				cabinets.append(layout.obstacles[index])
		check(covers >= 3 and covers <= 6, "%s: §8 3-6 covers (niches, wardrobes, a column): %d" % [label, covers])
		for niche in CorridorTemplate.niches(layout):
			check(layout.is_free(niche.get_center(), 0.5), "%s: the niche at %s is free floor to step in" % [label, niche.get_center()])
			check(absf(niche.get_center().x) > 5.0, "%s: and lies in the wall" % label)
		check_eq(cabinets.size(), 2, "%s: two wardrobes across the corridor" % label)
		if cabinets.size() == 2:
			var gap := maxf(cabinets[1].position.x - cabinets[0].end.x, cabinets[0].position.x - cabinets[1].end.x)
			check(gap >= NARROW_MIN and gap <= NARROW_MAX, "%s: §8 a narrow way between them: %.1f m" % [label, gap])
		var hazards := layout.hatches.size() + layout.panels.size() + layout.pipes.size() + layout.barrels.size()
		check(hazards >= 2 and hazards <= 4, "%s: §8 2-4 hazards: %d" % [label, hazards])
		check_eq(layout.hatches.size(), 1, "%s: a chute hatch" % label)
		if layout.hatches.size() == 1:
			check(_in_corridor(layout.hatches[0].get_center()), "%s: in the corridor's floor" % label)
		for at in layout.panels:
			check(layout.inward_normal(at) != Vector2.ZERO and at.y < CORRIDOR_Z.x, "%s: the switchboard on a wall of the hall" % label)
		for at in layout.barrels:
			check(at.y < CORRIDOR_Z.x, "%s: the barrel in the hall" % label)
	Tuning.add_modifier(&"test_corridor", &"env/count_max", Tuning.Op.SET, 0.0)
	var bare := RoomTemplates.make(ID, false)
	check_eq(bare.hatches.size() + bare.panels.size() + bare.barrels.size(), 0, "env/count_max 0: no hazards, as in every room")
	return true


func test_the_doors_of_the_flats_on_both_sides_are_its_ways_in() -> bool:
	for mirrored: bool in [false, true]:
		var label := "mirrored" if mirrored else "as drawn"
		var layout := RoomTemplates.make(ID, mirrored)
		var nav := RoomNav.new(layout).with_radius(0.45)
		check(layout.entry_points.size() >= 3, "%s: §8 3 ways in or more: %d" % [label, layout.entry_points.size()])
		var west := 0
		var east := 0
		for index in layout.entry_points.size():
			var at := layout.entry_points[index]
			var inward := layout.inward_normal(at)
			check(inward != Vector2.ZERO, "%s: the way in at %s is in a wall" % [label, at])
			var floor_at := at + inward * EntryPoint.DEPTH
			check(nav.is_walkable_line(Vector3(floor_at.x, 0.0, floor_at.y), Vector3(floor_at.x, 0.0, floor_at.y)), "%s: an enemy steps out onto the floor at %s" % [label, floor_at])
			check(not nav.find_path(Vector3(floor_at.x, 0.0, floor_at.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)).is_empty(), "%s: and gets to the hero from %s" % [label, at])
			if _in_corridor(floor_at):
				if at.x < 0.0:
					west += 1
				else:
					east += 1
		check(west >= 2 and east >= 2, "%s: doors on both sides of the corridor: %d west, %d east" % [label, west, east])
		check_eq(layout.ways_at_once, 2, "%s: no more than 2 ways at once" % label)
	# Built: the doors face into the corridor.
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(ID, false)
	add_node(arena)
	for entry in arena.entry_points():
		var at: Vector3 = entry["at"]
		var inward: Vector3 = entry["inward"]
		check(not inward.is_zero_approx(), "the built way in at %s faces the room" % at)
		check(arena.nav.is_walkable_line(at, at), "and stands on its floor: %s" % at)
	check(EnvTargets.hatch_at(arena, Vector3(CorridorTemplate.HATCH.get_center().x, 0.0, CorridorTemplate.HATCH.get_center().y)), "the hatch is a pit in the corridor's floor")
	return true


## Mirrored, every way in, hazard and niche is on the other side; the hatch's lid
## hangs from the wall it stands at.
func test_mirrored_everything_laid_here_flips_too() -> bool:
	var drawn := RoomTemplates.make(ID, false)
	var mirrored := RoomTemplates.make(ID, true)
	check_eq(mirrored.entry_points.size(), drawn.entry_points.size(), "as many ways in")
	for index in drawn.entry_points.size():
		check(mirrored.entry_points[index].is_equal_approx(Vector2(-drawn.entry_points[index].x, drawn.entry_points[index].y)), "the way in %d flips" % index)
	for pair: Array in [[drawn.panels, mirrored.panels], [drawn.barrels, mirrored.barrels]]:
		for index in (pair[0] as PackedVector2Array).size():
			var a: Vector2 = pair[0][index]
			var b: Vector2 = pair[1][index]
			check(b.is_equal_approx(Vector2(-a.x, a.y)), "the hazard at %s flips to %s" % [a, b])
	check(mirrored.hatches[0].get_center().is_equal_approx(Vector2(-drawn.hatches[0].get_center().x, drawn.hatches[0].get_center().y)), "the hatch flips")
	var niches := CorridorTemplate.niches(drawn)
	var flipped := CorridorTemplate.niches(mirrored)
	for index in niches.size():
		check(flipped[index].get_center().is_equal_approx(Vector2(-niches[index].get_center().x, niches[index].get_center().y)), "the niche %d flips" % index)
		check(mirrored.is_free(flipped[index].get_center(), 0.5), "and is free floor there")
	for layout in [drawn, mirrored]:
		var hatch: Rect2 = layout.hatches[0]
		var wall_x := hatch.end.x if hatch.get_center().x > 0.0 else hatch.position.x
		check_eq(EnvTargets._wall_side(layout, hatch), Vector2(-signf(hatch.get_center().x), 0.0), "%s: the hatch's lid hangs from the corridor's wall at x %.1f" % [layout.id, wall_x])
	return true


## The waves of the stream come in by no more than 2 ways at once here; the same
## wave in a room with no such rule uses more.
func test_no_more_than_two_ways_let_enemies_in_at_once() -> bool:
	var most := _most_ways_at_once(ID, Vector3(0.0, 0.0, 16.0))
	check(most >= 1 and most <= 2, "the corridor: at most 2 ways in use at any moment: %d" % most)
	var hall := _most_ways_at_once(&"pillar_hall", Vector3(0.0, 0.0, 6.0))
	check(hall > 2, "control: the hall of pillars lets them in by more: %d" % hall)
	return true


func _most_ways_at_once(id: StringName, hero_at: Vector3) -> int:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, false)
	add_node(arena)
	var target := Node3D.new()
	add_node(target)
	target.global_position = hero_at
	var director := WaveDirector.new()
	add_node(director)
	var creep := _stub_scene()
	var waves: Array[WaveDef] = []
	for size in [8, 10]:
		var wave := WaveDef.new().add(creep, size)
		wave.from_world = true
		wave.next_share = 0.9
		waves.append(wave)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	director.start(waves, arena, target, rng)
	var most := 0
	for i in roundi(8.0 / DT):
		director.advance(DT)
		var in_use := {}
		for pending: Dictionary in director.get(&"_pending"):
			if pending.has("way"):
				in_use[pending["way"]["index"]] = true
		most = maxi(most, in_use.size())
		# Kill the first ones out, so the second wave comes while the first still files in.
		if i >= 66 and i <= 90:
			for enemy in director.get_enemies():
				enemy.get_node(^"Health").apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	check_eq(director.wave_index, 1, "control: %s: the second wave came" % id)
	director.stop()
	arena.queue_free()
	return most


static func _stub_scene() -> PackedScene:
	var root := Node3D.new()
	root.name = "Stub"
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	root.add_child(health)
	health.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene
