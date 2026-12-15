## Task 6, the arena of the boss (rules §7а.2): the kitchen-lobby made «place
## first» - the stoves and their gas cylinders along the walls, the doors of the
## flats on both sides (where the tenants come in), the switchboard, a free
## middle, the rubbish chute at the far wall (the finale); and the tier's pool
## by path (§8а.7) that game-developer's assembler takes rooms from.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")


func test_the_kitchen_lobby_is_made_as_the_rules_ask() -> bool:
	var layout := RoomTemplates.make(RoomTemplates.TIER_BOSS)
	var half := layout.size * 0.5
	check(not layout.has_shaft(), "§7а.2 no lift shaft: the chute is the way down")
	check_eq(layout.hatches.size(), 1, "§7а.2 the rubbish chute")
	check(layout.hatches[0].position.y <= -half.y + 0.01, "at the far wall: %s" % layout.hatches[0])
	var doors := 0
	for index in layout.entry_points.size():
		var at := layout.entry_points[index]
		if layout.entry_kinds[index] == EntryPoint.KIND_DOOR and absf(absf(at.x) - half.x) < 0.01:
			doors += 1
	check(doors >= 2, "§7а.2 the doors of the flats on both sides: %d" % doors)
	var sides := {}
	for at in layout.entry_points:
		sides[signf(at.x)] = true
	check(sides.has(-1.0) and sides.has(1.0), "on both sides")
	# Task 7 («Арена»): she touches nothing of the arena - the switchboard is no hazard.
	check_eq(layout.panels.size(), 0, "task 7: no switchboard of hers")
	check(layout.barrels.size() >= 2 and layout.barrels.size() <= 3, "task 7: 2-3 gas cylinders: %d" % layout.barrels.size())
	check_eq(layout.drops.size(), 1, "task 7: the drop, a hazard of the hero's")
	var columns := 0
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == RoomTemplates.PILLAR:
			columns += 1
			check(layout.obstacle_break(index) == RoomLayout.BREAK_BEARING, "task 7: a column stays (her charge crashes into it)")
	# (Task 27, §5, the lead: the three a grid of two pairs - a fourth.)
	check(columns >= 2 and columns <= 4, "task 7: 2-4 columns for her charge: %d" % columns)
	check_eq(doors, 4, "task 7: four doors to call the tenants through")
	var stoves := 0
	for kind in layout.obstacle_kinds:
		if String(kind).contains("family_corner"):
			stoves += 1
	check(stoves >= 3, "§7а.2 stoves along the walls: %d" % stoves)
	check(layout.is_free(Vector2(0.0, -1.0), 5.0), "§7а.2 a free middle")
	check(layout.is_free(layout.player_spawn, 0.7), "the way in is free")
	var nav := RoomNav.new(layout)
	var chute := layout.hatches[0].get_center()
	for spawn in layout.enemy_spawns:
		check(layout.is_free(spawn, 0.9), "her place %s is free" % spawn)
		var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
		check(not route.is_empty(), "from %s she reaches the hero" % spawn)
	check(chute.distance_to(Vector2(0.0, -1.0)) < half.length(), "control: the chute is in the room")
	check(not RoomTemplates.can_mirror(RoomTemplates.TIER_BOSS), "the boss's arena is one")
	return true


func test_the_pool_of_the_tier_by_path() -> bool:
	check_eq(RoomTemplates.tier_pool(RoomTemplates.PATH_FLATS), [&"kitchen_v2", &"pillar_hall_v2", &"corridor_kitchen"] as Array[StringName], "§8а.7 the flats")
	check(RoomTemplates.tier_pool(RoomTemplates.PATH_STAIRS).has(&"corridor_t") and RoomTemplates.tier_pool(RoomTemplates.PATH_STAIRS).has(&"gallery_v2"), "§8а.7 the stairs")
	# §8г.20 (R-57): the L corridor only on the stairs - its flats' doors are no ventilation.
	check(not RoomTemplates.tier_pool(RoomTemplates.PATH_VENT).has(&"corridor_l") and RoomTemplates.tier_pool(RoomTemplates.PATH_STAIRS).has(&"corridor_l"), "§8г.20 the L on the stairs only")
	for path in RoomTemplates.TIER_POOL:
		for id in RoomTemplates.tier_pool(path):
			check(RoomTemplates.can_mirror(id), "%s has its mirror" % id)
			check(RoomTemplates.make(id) != null, "%s is made" % id)
	return true


## Task 54: she dies where she stands; to task 53 she went down the arena's chute.
func test_at_0_she_stays_off_the_arena_s_chute() -> bool:
	Tuning.add_modifier(&"test_boss_arena", &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(RoomTemplates.TIER_BOSS)
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(arena.layout.player_spawn.x, 0.0, arena.layout.player_spawn.y)
	add_node(player)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(player, arena.nav)
	var start := arena.layout.enemy_spawns[0]
	boss.position = Vector3(start.x, 0.0, start.y)
	add_node(boss)
	var at := [Vector3.INF]
	boss.fell.connect(func() -> void: at[0] = boss.global_position)
	await physics_frames(10)
	boss.hurtbox.take_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE, player))
	var waited := 0.0
	while waited < 8.0 and at[0] == Vector3.INF:
		await physics_frames(1)
		waited += 1.0 / 60.0
		player.health.heal(1000.0)
	check(at[0] != Vector3.INF, "§7а.9 she went down")
	var chute := arena.layout.hatches[0].get_center()
	check(Vector2(at[0].x, at[0].z).distance_to(start) < 0.1, "task 54 down where she stood: %s" % at[0])
	check(Vector2(at[0].x, at[0].z).distance_to(chute) > 1.0, "control: her spot is not the chute: %s" % at[0])
	Tuning.remove_modifiers(&"test_boss_arena")
	return true
