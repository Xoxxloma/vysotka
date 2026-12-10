## Task 2, step 2 and task 3, C (rules §2.10, §2.16-19, D-040): a thrown enemy
## knocks down everyone it hits; 2-4 hazards a room, spread over it: a
## switchboard (out, the neighbours within 2 m stunned 1.5 s, the hero right by
## it hurt 10), a steam pipe (30 and a stun of 1.5 s; a jet of steam every 6 s,
## 1 s of hiss then 1.5 s of 10 every 0.5 s along 3 m, the hero too), a barrel
## out on the floor (40 and a push of 10 m/s to everyone within 3 m, the hero
## too; once) and a chute hatch (a fall, as the shaft); the panel and the pipe
## then rest 5 s; the brute is too heavy for all of them. Numbers are the
## rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_env_targets"
## A 20 x 20 m room: a panel on the west wall at z 0, a pipe on the east wall at
## z 0, a hatch of 1.5 m at the middle of the far wall, a barrel on the floor.
const PANEL := Vector2(-10.0, 0.0)
const PIPE := Vector2(10.0, 0.0)
const HATCH := Rect2(-0.75, -10.0, 1.5, 1.5)
const BARREL := Vector2(0.0, -4.0)

var _arena: Arena
var _player: Player
var _took: Array[StringName] = []
var _deaths: Array[HitInfo] = []


func _begin(drops: Array[Rect2] = []) -> void:
	Tuning.remove_modifiers(SOURCE)
	var layout := RoomLayout.new()
	layout.id = &"env_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.panels = PackedVector2Array([PANEL])
	layout.pipes = PackedVector2Array([PIPE])
	layout.hatches = [HATCH] as Array[Rect2]
	layout.barrels = PackedVector2Array([BARREL])
	layout.drops = drops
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
	check_near(EnvTargets.DEFAULTS[&"env/count_max"], 4.0, "env/count_max (D-040)")
	check_near(EnvTargets.DEFAULTS[&"env/recharge"], 5.0, "env/recharge")
	check_near(EnvTargets.DEFAULTS[&"env/hatch_size"], 1.5, "env/hatch_size")
	var numbers := {
		&"env/panel_stun_radius": 2.0, &"env/panel_stun": 1.5, &"env/panel_hero_reach": 0.8,
		&"env/panel_hero_damage": 10.0, &"env/pipe_damage": 30.0, &"env/pipe_stun": 1.5,
		&"env/pipe_period": 6.0, &"env/pipe_hiss": 1.0, &"env/pipe_jet_sec": 1.5,
		&"env/pipe_jet_damage": 10.0, &"env/pipe_jet_length": 3.0, &"env/barrel_radius": 3.0,
		&"env/barrel_damage": 40.0, &"env/barrel_knockback": 10.0,
	}
	for key: StringName in numbers:
		check_near(EnvTargets.DEFAULTS[key], float(numbers[key]), "%s (§2.17)" % key)
	check_near(Enemy.BASE_TUNING[&"throw/hit_knockdown"], 1.0, "throw/hit_knockdown")
	return true


func test_every_fight_room_has_two_to_four_by_its_seed() -> bool:
	Tuning.remove_modifiers(SOURCE)
	var kinds_seen := {}
	for id in RoomTemplates.FIGHT_IDS:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var count := layout.panels.size() + layout.pipes.size() + layout.hatches.size() + layout.barrels.size() + layout.drops.size()
			check(count >= 2 and count <= 4, "%s: §2.16 two to four hazards: %d" % [label, count])
			check(layout.panels.size() <= 1 and layout.pipes.size() <= 1 and layout.hatches.size() <= 1, "%s: none twice" % label)
			check(layout.barrels.size() <= maxi(1, layout.gas.size()), "%s: no second barrel but the room's gas" % label)
			for kind: String in ["panels", "pipes", "hatches", "barrels"]:
				if not (layout.get(kind) as Variant == null) and layout.get(kind).size() > 0:
					kinds_seen[kind] = true
			var half := layout.size * 0.5
			for at in layout.barrels:
				if layout.gas.has(at):
					continue
				check(absf(at.x) <= half.x - 2.0 and absf(at.y) <= half.y - 2.0, "%s: §2.16 the barrel %s stands out in the room" % [label, at])
				check(layout.is_free(at, 0.5), "%s: the barrel %s is off the obstacles" % [label, at])
			var again := RoomTemplates.make(id, mirrored)
			check(again.panels == layout.panels and again.pipes == layout.pipes and again.hatches == layout.hatches and again.barrels == layout.barrels, "%s: the same in every run" % label)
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
			for at in layout.barrels:
				for door in layout.doors:
					check(at.distance_to(door) >= 2.5, "%s: the barrel clear of the doors" % label)
			# Routes keep off a hatch: every spawn still reaches the player.
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the player" % [label, spawn])
				for point in route:
					for rect in layout.hatches:
						check(not rect.has_point(Vector2(point.x, point.z)), "%s: no route over the hatch" % label)
	check_eq(kinds_seen.size(), 4, "every kind of hazard stands in some room: %s" % [kinds_seen.keys()])
	return true


func test_the_kitchen_s_gas_stands_by_its_stoves() -> bool:
	Tuning.remove_modifiers(SOURCE)
	for mirrored: bool in [false, true]:
		var layout := RoomTemplates.make(&"kitchen", mirrored)
		check_eq(layout.gas.size(), 2, "control: the kitchen asks for two gas cylinders")
		for at in layout.gas:
			check(layout.barrels.has(at), "§8 the kitchen's gas cylinder %s is a hazard" % at)
			var by_row := false
			for index in layout.obstacles.size():
				if layout.obstacle_kind(index) == RoomTemplates.TABLE and layout.obstacles[index].grow(ObstacleLook.GAS_BY_ROW).has_point(at):
					by_row = true
			check(by_row, "§8 by a row of tables and stoves")
		var count := layout.panels.size() + layout.pipes.size() + layout.hatches.size() + layout.barrels.size()
		check(count >= 3 and count <= 4, "the gas and another hazard or two: %d" % count)
	return true


func test_none_when_count_max_is_zero() -> bool:
	Tuning.add_modifier(SOURCE, &"env/count_max", Tuning.Op.SET, 0.0)
	for id: StringName in [&"open", &"kitchen"]:
		var layout := RoomTemplates.make(id, false)
		check(layout.panels.is_empty() and layout.pipes.is_empty() and layout.hatches.is_empty() and layout.barrels.is_empty(), "env/count_max 0: %s with none" % id)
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


## Task 44 (§2.17, the author: «убрать урон от окружения по ГГ»): the hero right
## by it (0.8 m) not hurt - no hit at all (no i-frames, no casing spent).
func test_the_panel_shocks_its_neighbours_not_the_hero_right_by_it() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	await physics_frames(2)
	var near := _enemy(CREEP_SCENE, Vector3(-8.5, 0.0, 1.0))
	var far := _enemy(CREEP_SCENE, Vector3(-7.0, 0.0, -1.6))
	_player.teleport(Vector3(-9.3, 0.0, -0.3))
	await physics_frames(2)
	var hp := _player.health.hp
	var hits := _count_hero_hits()
	await _throw(Vector3(-6.0, 0.0, 0.0), Vector3.LEFT)
	await seconds(0.4)
	check_eq(_took, [EnvTarget.KIND_PANEL] as Array[StringName], "control: the panel takes the thrown one")
	check(near.is_stunned(), "§2.17 a neighbour within 2 m is stunned")
	check(not far.is_stunned(), "one 3.2 m off is not")
	check(not near.health.is_dead(), "and the neighbour lives")
	check_near(hp - _player.health.hp, 0.0, "§2.17 (task 44) the hero right by it (0.8 m) not hurt", 0.01)
	_hero_unhit(hits, "the panel")
	await seconds(1.0)
	check(near.is_stunned(), "§2.17 stunned 1.5 s")
	await seconds(0.3)
	check(not near.is_stunned(), "and no longer")
	_end()
	_begin()
	await physics_frames(2)
	_player.teleport(Vector3(-8.0, 0.0, 0.0))
	await physics_frames(2)
	hp = _player.health.hp
	await _throw(Vector3(-5.0, 0.0, 1.0), Vector3.LEFT)
	await seconds(0.4)
	check_eq(_took, [EnvTarget.KIND_PANEL] as Array[StringName], "control: taken again")
	check_near(_player.health.hp, hp, "the hero 2 m off it is not hurt", 0.01)
	_end()
	return true


## Task 44: counts the hits on the hero from now (Events.player_hit) - [count, its call].
func _count_hero_hits() -> Array:
	var seen := [0]
	var on_hit := func(_hit: HitInfo) -> void: seen[0] = int(seen[0]) + 1
	Events.player_hit.connect(on_hit)
	return [seen, on_hit]


## Task 44 (§2.17): no hit on the hero since `hits` began; `casing` his casing's
## charges he had (none spent on it).
func _hero_unhit(hits: Array, what: String, casing: int = 0) -> void:
	Events.player_hit.disconnect(hits[1] as Callable)
	check_eq(int((hits[0] as Array)[0]), 0, "§2.17 (task 44) %s: no hit on the hero at all" % what)
	check_eq(_player.get_casing(), casing, "§2.17 (task 44) %s: his casing's charges not spent" % what)


func test_a_creep_thrown_into_the_pipe_takes_30_and_a_stun() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	await physics_frames(2)
	var pipe := _target(EnvTarget.KIND_PIPE)
	# Its jet far off: this is the throw alone.
	pipe.set_jet_clock(3.0)
	var creep := await _throw(Vector3(6.0, 0.0, 0.0), Vector3.RIGHT)
	await seconds(0.4)
	check_eq(_took, [EnvTarget.KIND_PIPE] as Array[StringName], "§2.17 the pipe takes it")
	check_near(creep.health.max_hp - creep.health.hp, 30.0, "§2.17 30, no landing on top", 0.01)
	check(creep.is_stunned(), "and stunned")
	check(not pipe.is_ready(), "§2.18 the pipe rests")
	await seconds(1.0)
	check(creep.is_stunned(), "§2.17 for 1.5 s")
	await seconds(0.3)
	check(not creep.is_stunned(), "and no longer")
	_end()
	return true


func test_the_pipe_hisses_1_s_then_blows_its_jet_on_everyone_in_it() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	await physics_frames(2)
	var pipe := _target(EnvTarget.KIND_PIPE)
	# The jet runs from the pipe at x 10 west to x 7, 1.1 m wide.
	_player.teleport(Vector3(8.6, 0.0, 0.2))
	var in_jet := _enemy(CREEP_SCENE, Vector3(7.3, 0.0, -0.45))
	var past := _enemy(CREEP_SCENE, Vector3(6.0, 0.0, 1.5))
	await physics_frames(3)
	in_jet.stun(20.0)
	past.stun(20.0)
	var hp := _player.health.hp
	pipe.set_jet_clock(0.0)
	await physics_frames(1)
	check(pipe.is_hissing() and not pipe.is_jetting(), "§2.17 it hisses first")
	var mark := pipe.get_node(^"JetMark") as Telegraph
	check(mark.visible, "§2.19 its line shows on the floor while it hisses")
	await seconds(0.9)
	check_near(_player.health.hp, hp, "the hiss hurts nobody", 0.01)
	var hits := _count_hero_hits()
	await seconds(1.7)
	check(not pipe.is_jetting() and not mark.visible, "the jet is over after 1.5 s")
	check_near(hp - _player.health.hp, 0.0, "§2.17 (task 44) the hero in it not hurt", 0.01)
	_hero_unhit(hits, "the jet")
	check_near(in_jet.health.max_hp - in_jet.health.hp, 30.0, "and on an enemy in it", 0.01)
	check_near(past.health.hp, past.health.max_hp, "not one past its 3 m", 0.01)
	_player.teleport(Vector3(0.0, 0.0, 8.0))
	await physics_frames(2)
	pipe.set_jet_clock(0.0)
	await seconds(2.0)
	check_near(in_jet.health.max_hp - in_jet.health.hp, 60.0, "every 6 s again", 0.01)
	_end()
	return true


func test_a_creep_thrown_into_the_barrel_blows_it_up_once() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	await physics_frames(2)
	var barrel := _target(EnvTarget.KIND_BARREL)
	check(barrel != null and barrel.is_ready(), "control: a barrel on the floor")
	# The barrel at (0, -4): one 2.2 m off it, one 4 m off, the hero 2.5 m off.
	var near := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, -5.0))
	var far := _enemy(CREEP_SCENE, Vector3(-3.5, 0.0, -6.0))
	_player.teleport(Vector3(1.5, 0.0, -2.0))
	await physics_frames(3)
	var hp := _player.health.hp
	_player.set_casing(1)
	var hits := _count_hero_hits()
	var hero_was := Enemy.flat(_player.global_position - Vector3(BARREL.x, 0.0, BARREL.y)).length()
	var thrown := await _throw(Vector3(-3.0, 0.0, -4.0), Vector3.RIGHT)
	await seconds(0.3)
	check_eq(_took, [EnvTarget.KIND_BARREL] as Array[StringName], "§2.17 the thrown one sets it off")
	check_near(thrown.health.max_hp - thrown.health.hp, 40.0, "§2.17 40 to the thrown one, no landing on top", 0.01)
	check_near(near.health.max_hp - near.health.hp, 40.0, "to an enemy within 3 m", 0.01)
	check_near(far.health.hp, far.health.max_hp, "not to one 4 m off", 0.01)
	check_near(hp - _player.health.hp, 0.0, "§2.17 (task 44) not to the hero within 3 m", 0.01)
	_hero_unhit(hits, "the barrel", 1)
	var hero_now := Enemy.flat(_player.global_position - Vector3(BARREL.x, 0.0, BARREL.y)).length()
	check(hero_now > hero_was + 0.3, "§2.17 (task 44) its blast pushes him away as ever: %.2f m off it, %.2f before" % [hero_now, hero_was])
	var pushed := Enemy.flat(near.global_position - Vector3(BARREL.x, 0.0, BARREL.y))
	check(pushed.length() > 2.4, "§2.17 pushed away from it: %.2f m" % pushed.length())
	check(not barrel.is_ready(), "§2.17 the barrel is gone")
	_took.clear()
	var second := await _throw(Vector3(-3.0, 0.0, -4.0), Vector3.RIGHT)
	await seconds(0.8)
	check(_took.is_empty(), "once: the next one flies through")
	check_near(second.health.max_hp - second.health.hp, 25.0, "and lands as any throw", 0.01)
	_end()
	return true


func test_the_gallery_s_drop_takes_a_thrown_creep_and_a_flung_brute() -> bool:
	# A pit in the floor, east of the middle.
	var pit := Rect2(4.0, 3.0, 3.0, 2.5)
	_begin([pit] as Array[Rect2])
	Tuning.add_modifier(SOURCE, &"brute/hp", Tuning.Op.SET, 5000.0)
	await physics_frames(2)
	await _throw(Vector3(1.0, 0.0, 4.25), Vector3.RIGHT)
	await seconds(0.5)
	check_eq(_took, [EnvTarget.KIND_EDGE] as Array[StringName], "§2.17 thrown over the pit: it falls")
	if _deaths.size() == 1:
		check_eq(_deaths[0].tag, EnvTarget.TAGS[EnvTarget.KIND_EDGE], "tagged with the drop")
		check_eq(_deaths[0].source, _player as Node, "blamed on the player")
	_took.clear()
	var brute := _enemy(BRUTE_SCENE, Vector3(2.4, 0.0, 4.25))
	await physics_frames(2)
	brute.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 60.0))
	await seconds(0.6)
	check_eq(_took, [EnvTarget.KIND_EDGE] as Array[StringName], "§2.17 the drop takes the brute too")
	check(not is_instance_valid(brute) or brute.health.is_dead(), "and it is out")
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
	var at_barrel := _enemy(BRUTE_SCENE, Vector3(-2.0, 0.0, -4.0))
	await physics_frames(2)
	brute.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 60.0))
	over_hatch.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 60.0))
	at_barrel.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 60.0))
	await seconds(0.6)
	check(_took.is_empty(), "§2.17 no hazard takes a brute, flung at 15 m/s")
	check(not brute.health.is_dead() and not over_hatch.health.is_dead(), "both alive")
	check(_target(EnvTarget.KIND_BARREL).is_ready(), "the barrel it ran into stays")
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


## The critic's review of the run 1: the pipe's jet read as an interface (a red
## strip with white balls along it). The jet is steam now - translucent, its
## noise running, white-grey; red is only the edge of its zone on the floor, on
## the border of the zone it hurts in, nothing across the middle, and only in the
## warning before the jet (task 5: the author took it for a debug frame).
func test_the_pipe_s_jet_is_steam_with_a_red_edge_on_the_floor() -> bool:
	_begin()
	await physics_frames(2)
	var pipe := _target(EnvTarget.KIND_PIPE)
	var mark := pipe.get_node(^"JetMark") as Telegraph
	var steam := pipe.steam()
	check(steam != null, "control: the pipe's steam")
	if steam == null:
		_end()
		return true
	pipe.set_jet_clock(0.5)
	await frames(3)
	check(pipe.is_hissing() and steam.visible, "the hiss: steam leaks")
	check(steam.reach < 0.5, "only at the nozzle: %.2f of the jet" % steam.reach)
	var hiss_alpha := steam.alpha()
	pipe.set_jet_clock(1.2)
	await seconds(0.3)
	check(pipe.is_jetting() and steam.visible, "the jet: steam")
	check_near(steam.reach, 1.0, "all along the jet")
	check(steam.alpha() > hiss_alpha and steam.alpha() <= SteamJet.ALPHA + 0.001, "stronger than the hiss, translucent: %.2f" % steam.alpha())
	for material in steam.materials():
		check(material.albedo_texture != null, "its noise")
		check(material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED, "see-through")
		var colour := material.albedo_color
		check(colour.r > 0.85 and colour.g > 0.85 and colour.b > 0.85, "white-grey, no signal: %s" % colour)
	for index in EnvTarget.PUFFS:
		check(not (pipe.get_node(NodePath("Steam%d" % index)) as Node3D).visible, "no white balls along it")
	check(not mark.visible, "during the jet the steam alone: no red edge")
	# The red: the edge alone, in the warning.
	pipe.set_jet_clock(0.5)
	await physics_frames(2)
	check(pipe.is_hissing() and mark.visible, "§2.19 its zone shows on the floor in the warning")
	var length := EnvTarget.tuned(&"env/pipe_jet_length")
	var along := Enemy.flat(pipe.global_basis.z).normalized()
	var side := Vector3(-along.z, 0.0, along.x)
	var start := Enemy.flat(pipe.global_position)
	var middle := start + along * length * 0.5
	# Just inside its border, halfway along: on either side the edge is there.
	var borders: Array[Vector3] = [
		middle + side * (EnvTarget.JET_WIDTH - EnvTarget.JET_EDGE) * 0.5,
		middle - side * (EnvTarget.JET_WIDTH - EnvTarget.JET_EDGE) * 0.5,
	]
	var on_border: Array[bool] = [false, false]
	var area := 0.0
	var covers_middle := false
	var widest := 0.0
	var furthest := 0.0
	for surface in mark.mesh.get_surface_count():
		var points: PackedVector3Array = mark.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for i in range(0, points.size() - 2, 3):
			var a := Vector2(points[i].x, points[i].z)
			var b := Vector2(points[i + 1].x, points[i + 1].z)
			var c := Vector2(points[i + 2].x, points[i + 2].z)
			area += absf((b - a).cross(c - a)) * 0.5
			covers_middle = covers_middle or Geometry2D.point_is_inside_triangle(Vector2(middle.x, middle.z), a, b, c)
			for k in borders.size():
				on_border[k] = on_border[k] or Geometry2D.point_is_inside_triangle(Vector2(borders[k].x, borders[k].z), a, b, c)
		for point in points:
			var offset := Enemy.flat(point) - start
			widest = maxf(widest, absf(offset.dot(side)))
			furthest = maxf(furthest, offset.dot(along))
	var edge := (2.0 * length + EnvTarget.JET_WIDTH) * EnvTarget.JET_EDGE
	check(not covers_middle, "nothing red across its middle")
	check(area > edge * 0.7 and area < edge * 1.2, "the red is its edge: %.2f m2 (the edge %.2f, the zone %.2f)" % [area, edge, length * EnvTarget.JET_WIDTH])
	check_near(widest, EnvTarget.JET_WIDTH * 0.5, "on the border of the zone it hurts in: its sides", 0.01)
	check(on_border[0] and on_border[1], "both its sides red all along, on the border: %s" % [on_border])
	check_near(furthest, length, "and its far end", 0.01)
	pipe.set_jet_clock(2.6)
	await frames(3)
	check(not pipe.is_jetting() and not steam.visible and not mark.visible, "over: no steam, no mark")
	_end()
	return true
