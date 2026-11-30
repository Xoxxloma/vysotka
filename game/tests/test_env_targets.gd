## Task 2, step 2 (rules §2.10, §2.16-19, d93adaf): a thrown enemy knocks down
## everyone it hits; a switchboard, a steam pipe and a chute hatch at the walls
## take a thrown or hard-flung enemy out (the hatch as the shaft does), the panel
## and the pipe then rest 5 s; the brute is too heavy for them. Numbers are the
## rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_env_targets"
## A 20 x 20 m room: a panel on the west wall at z 0, a pipe on the east wall at
## z 0, a hatch of 1.5 m at the middle of the far wall.
const PANEL := Vector2(-10.0, 0.0)
const PIPE := Vector2(10.0, 0.0)
const HATCH := Rect2(-0.75, -10.0, 1.5, 1.5)

var _arena: Arena
var _player: Player
var _took: Array[StringName] = []
var _deaths: Array[HitInfo] = []


func _begin() -> void:
	Tuning.remove_modifiers(SOURCE)
	var layout := RoomLayout.new()
	layout.id = &"env_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.panels = PackedVector2Array([PANEL])
	layout.pipes = PackedVector2Array([PIPE])
	layout.hatches = [HATCH] as Array[Rect2]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 8.0)
	add_node(_player)
	_took = []
	_deaths = []
	Events.env_took.connect(_on_took)
	Events.enemy_died.connect(_on_died)


func _end() -> void:
	Events.env_took.disconnect(_on_took)
	Events.enemy_died.disconnect(_on_died)
	Tuning.remove_modifiers(SOURCE)
	for action: StringName in [&"move_up", &"dash"]:
		Input.action_release(action)


func _on_took(_enemy: Node3D, what: StringName) -> void:
	_took.append(what)


func _on_died(_enemy: Node3D, hit: HitInfo) -> void:
	_deaths.append(hit)


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _target(kind: StringName) -> EnvTarget:
	for target in EnvTargets.targets(_arena):
		if target.kind == kind:
			return target
	return null


## A creep thrown by the player from `at` along `direction`.
func _throw(at: Vector3, direction: Vector3) -> Enemy:
	var creep := _enemy(CREEP_SCENE, at)
	creep.target = _player
	await physics_frames(2)
	creep.throw_along(direction)
	return creep


func test_the_numbers_are_the_rules() -> bool:
	check_near(EnvTargets.DEFAULTS[&"env/count_min"], 2.0, "env/count_min")
	check_near(EnvTargets.DEFAULTS[&"env/count_max"], 3.0, "env/count_max")
	check_near(EnvTargets.DEFAULTS[&"env/recharge"], 5.0, "env/recharge")
	check_near(EnvTargets.DEFAULTS[&"env/hatch_size"], 1.5, "env/hatch_size")
	check_near(Enemy.BASE_TUNING[&"throw/hit_knockdown"], 1.0, "throw/hit_knockdown")
	return true


func test_every_fight_room_has_two_or_three_by_its_seed() -> bool:
	Tuning.remove_modifiers(SOURCE)
	for id in RoomTemplates.FIGHT_IDS:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var count := layout.panels.size() + layout.pipes.size() + layout.hatches.size()
			check(count >= 2 and count <= 3, "%s: §2.16 two or three objects: %d" % [label, count])
			check(layout.panels.size() <= 1 and layout.pipes.size() <= 1 and layout.hatches.size() <= 1, "%s: none twice" % label)
			var again := RoomTemplates.make(id, mirrored)
			check(again.panels == layout.panels and again.pipes == layout.pipes and again.hatches == layout.hatches, "%s: the same in every run" % label)
			var places: Array[Vector2] = []
			for at in layout.panels + layout.pipes:
				check(layout.inward_normal(at) != Vector2.ZERO, "%s: %s is on a wall" % [label, at])
				check(layout.inward_normal(at) != Vector2(0.0, -1.0), "%s: not the near wall" % label)
				places.append(at)
			for rect in layout.hatches:
				check(layout.bounds().grow(0.01).encloses(rect), "%s: the hatch is in the room" % label)
				check_near(rect.size.x, 1.5, "%s: 1.5 m" % label)
				check(not layout.has_shaft() or not layout.shaft.intersects(rect), "%s: off the shaft" % label)
				for obstacle in layout.obstacles:
					check(not obstacle.intersects(rect), "%s: off the obstacles" % label)
				for spawn in layout.enemy_spawns:
					check(not rect.has_point(spawn), "%s: off the spawn points" % label)
				places.append(rect.get_center())
			for at in places:
				for door in layout.doors:
					check(at.distance_to(door) >= 2.5, "%s: clear of the doors" % label)
			# Routes keep off a hatch: every spawn still reaches the player.
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the player" % [label, spawn])
				for point in route:
					for rect in layout.hatches:
						check(not rect.has_point(Vector2(point.x, point.z)), "%s: no route over the hatch" % label)
	return true


func test_none_when_count_max_is_zero() -> bool:
	Tuning.add_modifier(SOURCE, &"env/count_max", Tuning.Op.SET, 0.0)
	var layout := RoomTemplates.make(&"open", false)
	check(layout.panels.is_empty() and layout.pipes.is_empty() and layout.hatches.is_empty(), "env/count_max 0: a room with none")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_a_creep_thrown_into_the_panel_is_out_and_the_panel_rests() -> bool:
	_begin()
	await physics_frames(2)
	var panel := _target(EnvTarget.KIND_PANEL)
	check(panel != null and panel.is_ready(), "control: a ready panel on the west wall")
	await _throw(Vector3(-6.0, 0.0, 0.0), Vector3.LEFT)
	await seconds(0.5)
	check_eq(_took, [EnvTarget.KIND_PANEL] as Array[StringName], "§2.17 the panel takes it: Events.env_took")
	check_eq(_deaths.size(), 1, "it is out")
	if _deaths.size() == 1:
		check_eq(_deaths[0].tag, EnvTarget.TAGS[EnvTarget.KIND_PANEL], "§2.18 tagged with the panel")
		check(EnvTarget.is_env_tag(_deaths[0].tag), "a kill by the surroundings")
		check_eq(_deaths[0].kind, HitInfo.KIND_THROW, "of the kind of the throw")
		check(_deaths[0].source == _player, "blamed on the player")
	check(not panel.is_ready(), "§2.18 spent")
	check_near(panel.spent_left(), 5.0 - 0.4, "for 5 s", 0.2)
	# Spent, it lets the next one hit the wall and live.
	var second := await _throw(Vector3(-6.0, 0.0, 0.0), Vector3.LEFT)
	await seconds(0.5)
	check(is_instance_valid(second) and not second.health.is_dead(), "spent, it takes nobody")
	await seconds(4.5)
	check(panel.is_ready(), "ready again after 5 s")
	_end()
	return true


func test_a_creep_flung_into_the_pipe_is_out_a_slow_one_is_not() -> bool:
	_begin()
	await physics_frames(2)
	var fast := _enemy(CREEP_SCENE, Vector3(8.5, 0.0, 0.0))
	await physics_frames(2)
	fast.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 12.0))
	await seconds(0.4)
	check_eq(_took, [EnvTarget.KIND_PIPE] as Array[StringName], "§2.17 flung at 12 m/s into the pipe: out")
	_end()
	_begin()
	await physics_frames(2)
	var slow := _enemy(CREEP_SCENE, Vector3(9.0, 0.0, 0.0))
	await physics_frames(2)
	slow.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 5.0))
	await seconds(0.4)
	check(_took.is_empty(), "pushed at 5 m/s, under the 6 of the shaft: not taken")
	check(is_instance_valid(slow) and not slow.health.is_dead(), "and alive")
	_end()
	return true


func test_the_brute_is_too_heavy_for_any() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, &"brute/hp", Tuning.Op.SET, 5000.0)
	await physics_frames(2)
	var brute := _enemy(BRUTE_SCENE, Vector3(-8.5, 0.0, 0.0))
	var over_hatch := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -10.0 + 1.5 + 0.7))
	await physics_frames(2)
	brute.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 60.0))
	over_hatch.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 60.0))
	await seconds(0.6)
	check(_took.is_empty(), "§2.17 no object takes a brute, flung at 15 m/s")
	check(not brute.health.is_dead() and not over_hatch.health.is_dead(), "both alive")
	_end()
	return true


func test_the_hatch_is_a_wall_to_walkers_and_a_fall_to_the_thrown() -> bool:
	_begin()
	await physics_frames(2)
	var hatch := _arena.get_node(^"Geometry/Hatch0") as StaticBody3D
	check(hatch != null and hatch.collision_layer == Layers.RAIL, "control: the hatch is on the rail layer, as the shaft")
	_player.teleport(Vector3(0.0, 0.0, -10.0 + 1.5 + 1.0))
	_player.set_aim_override(Vector3.FORWARD)
	await physics_frames(2)
	Input.action_press(&"move_up")
	await seconds(0.6)
	Input.action_release(&"move_up")
	check(not EnvTargets.hatch_at(_arena, _player.global_position), "§2.16 the player cannot walk into the hatch")
	_player.teleport(Vector3(0.0, 0.0, 8.0))
	await physics_frames(2)
	await _throw(Vector3(0.0, 0.0, -5.0), Vector3.FORWARD)
	await seconds(0.5)
	check_eq(_took, [EnvTarget.KIND_HATCH] as Array[StringName], "§2.17 a creep thrown over the hatch falls")
	if _deaths.size() == 1:
		check_eq(_deaths[0].tag, EnvTarget.TAGS[EnvTarget.KIND_HATCH], "tagged with the hatch")
	_end()
	return true


func test_a_thrown_enemy_knocks_down_everyone_it_hits() -> bool:
	_begin()
	await physics_frames(2)
	var first := _enemy(CREEP_SCENE, Vector3(-3.0, 0.0, 4.0))
	var second := _enemy(CREEP_SCENE, Vector3(-1.0, 0.0, 4.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(3.0, 0.0, 4.0))
	await _throw(Vector3(-5.0, 0.0, 4.0), Vector3.RIGHT)
	await seconds(0.15)
	check(first.is_stunned(), "§2.10 the first one on the way is knocked down")
	await seconds(0.15)
	check(second.is_stunned(), "and the second")
	check(not brute.is_stunned(), "not the brute it stops at")
	await seconds(0.7)
	check(first.is_stunned(), "§2.10 it lies 1 s")
	await seconds(0.3)
	check(not first.is_stunned(), "and gets up")
	_end()
	return true
