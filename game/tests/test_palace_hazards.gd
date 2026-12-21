## Task 105.3 (docs/levels/tier4.md §1.0 «Опасности Дворца»): on a place of
## tier 4 the four shared hazards wear the palace's look (a gilt panel, a cooling
## grille, a crate of fireworks, the dumbwaiter's hatch - the prompter's on the
## stage) and keep their rules; the chandelier: the first of a room's falls 15 s
## after the fight begins, the next 12 s after it, only over open floor (2 m
## free round its spot); warned 1 s (its spot blinks, a red edge); 35 to every
## enemy in its circle, a brute's armour broken, the hero none (task 44); whoever
## stood in it set out; fallen, a cover and a switchboard on the floor (a flung
## enemy out, then env/recharge); at most 4 lying - the oldest goes dark. The
## numbers are tier4.md's.
extends TestCase

const SOURCE := &"test_palace_hazards"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PH := preload("res://rooms/palace/palace_hazards.gd")
const CHANDELIER := preload("res://rooms/palace/chandelier.gd")

var _arena: Arena
var _player: Player
var _took: Array[StringName] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.env_took.is_connected(_on_took):
		Events.env_took.disconnect(_on_took)
	super()


func _on_took(_enemy: Node3D, what: StringName) -> void:
	_took.append(what)


## A hall of tier 4, 24 x 16, a thing (2 x 2) at (8, -4); the hero at the south.
func _hall(id: StringName = &"t4_hall", hazards: bool = false) -> Arena:
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = Vector2(24.0, 16.0)
	layout.obstacles = [Rect2(7.0, -5.0, 2.0, 2.0)] as Array[Rect2]
	layout.player_spawn = Vector2(0.0, 6.5)
	if hazards:
		layout.panels = PackedVector2Array([Vector2(-12.0, -3.0)])
		layout.pipes = PackedVector2Array([Vector2(12.0, 3.0)])
		layout.hatches = [Rect2(-0.75, -8.0, 1.5, 1.5)] as Array[Rect2]
		layout.barrels = PackedVector2Array([Vector2(-6.0, 4.0)])
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 6.5)
	add_node(_player)
	if not Events.env_took.is_connected(_on_took):
		Events.env_took.connect(_on_took)
	_took = []
	return _arena


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _chandelier(at: Vector2, order: int = -1) -> Node3D:
	var chandelier := CHANDELIER.new().setup(at, order) as Node3D
	_arena.add_child(chandelier)
	return chandelier


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _target(kind: StringName) -> EnvTarget:
	for target in EnvTargets.targets(_arena):
		if target.kind == kind and not target.bare:
			return target
	return null


# --- the numbers ----------------------------------------------------------------

func test_the_numbers_are_tier4_md() -> bool:
	for pair: Array in [
		[&"t4/chandelier_first", 15.0], [&"t4/chandelier_gap", 12.0], [&"t4/chandelier_warn", 1.0],
		[&"t4/chandelier_damage", 35.0], [&"t4/chandelier_max", 4.0],
		[&"t4/batten_period", 8.0], [&"t4/batten_warn", 0.8], [&"t4/batten_damage", 30.0], [&"t4/batten_down", 1.5],
		[&"t4/trap_shut", 6.0], [&"t4/trap_warn", 0.6], [&"t4/trap_open", 3.0], [&"t4/trap_hold", 2.0],
	]:
		check_near(PH.tuned(pair[0]), pair[1], "tier4.md §1.0 %s" % pair[0])
	check_near(CHANDELIER.RADIUS * 2.0, 2.5, "the spot ∅ 2.5 m")
	return true


# --- the shared four in the palace's look ---------------------------------------------

func test_the_shared_hazards_wear_the_palace_and_keep_their_rules() -> bool:
	_hall(&"t4_banquet", true)
	await physics_frames(2)
	var looks := {EnvTarget.KIND_PANEL: "palace_panel_switch", EnvTarget.KIND_PIPE: "palace_cooling_grille", EnvTarget.KIND_BARREL: "palace_fireworks_crate"}
	for kind: StringName in looks:
		var target := _target(kind)
		check(target != null, "control: the %s is there" % kind)
		if target != null:
			check_eq(target.model_override, looks[kind], "tier4.md: the %s in the palace's look" % kind)
			check(target.get_node_or_null(^"Stand-in") == null, "the %s not the grey box with a striped frame" % kind)
	var crate := _target(EnvTarget.KIND_BARREL)
	var stencil := crate.find_child("Stencil", true, false) as Label3D if crate != null else null
	check(stencil != null and stencil.text.contains("ТОРЖЕСТВЕННОМУ"), "tier4.md: «К ТОРЖЕСТВЕННОМУ ВЕЧЕРУ» on the crate")
	var hatch := _arena.get_node_or_null(^"Geometry/Hatch0")
	check(hatch != null, "control: the hatch's pit")
	if hatch != null:
		check(hatch.get_node_or_null(^"Lid") == null, "no chute's iron lid in the palace")
		check(hatch.get_node_or_null(^"PalaceHatch") != null, "the dumbwaiter's hatch over its pit")
	# The rule as ever: a creep flung into the panel is out.
	var panel := _target(EnvTarget.KIND_PANEL)
	var creep := _enemy(CREEP_SCENE, Vector3(-9.0, 0.0, -3.0))
	await physics_frames(2)
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 14.0))
	await seconds(0.6)
	check(_took.has(EnvTarget.KIND_PANEL), "§2.17 the gilt panel takes a flung creep as the switchboard")
	check(panel != null and not panel.is_ready(), "and rests")
	return true


func test_the_stage_s_hatch_is_the_prompter_s() -> bool:
	_hall(&"t4_presidium", true)
	await physics_frames(2)
	var dress := _arena.get_node_or_null(^"Geometry/Hatch0/PalaceHatch")
	check(dress != null, "control: the hatch dressed")
	check_eq(PH.hatch_model(_arena.layout), PH.PROMPTER, "tier4.md: on the stage the prompter's box")
	return true


func test_below_tier_four_the_hazards_keep_their_own_look() -> bool:
	_hall(&"room_kitchen", true)
	await physics_frames(2)
	check_eq(_target(EnvTarget.KIND_PANEL).model_override, "", "tier 1's panel its own")
	check(_arena.get_node_or_null(^"Geometry/Hatch0/Lid") != null, "tier 1's hatch its lid")
	return true


# --- the chandelier: its fall ------------------------------------------------------------

func test_the_first_falls_15_s_into_the_fight_the_next_12_s_after() -> bool:
	_hall()
	_knob(&"t4/chandelier_first", 1.0)
	_knob(&"t4/chandelier_gap", 1.5)
	var a := _chandelier(Vector2(-5.0, 0.0), 0)
	var b := _chandelier(Vector2(4.0, 1.0), 1)
	await physics_frames(2)
	await seconds(2.0)
	check_eq(int(a.get(&"state")), CHANDELIER.State.HANGING, "nothing falls before the fight begins")
	Events.wave_started.emit(0, 1)
	var first_warn := -1.0
	var second_warn := -1.0
	var first_down := -1.0
	var time := 0.0
	while time < 5.0:
		await physics_frames(1)
		time += 1.0 / Engine.physics_ticks_per_second
		if first_warn < 0.0 and int(a.get(&"state")) == CHANDELIER.State.WARNING:
			first_warn = time
		if first_down < 0.0 and int(a.get(&"state")) == CHANDELIER.State.DOWN:
			first_down = time
		if second_warn < 0.0 and int(b.get(&"state")) == CHANDELIER.State.WARNING:
			second_warn = time
	check_near(first_warn, 1.0, "t4/chandelier_first after the fight's first wave the first starts to fall", 0.05)
	check_near(first_down - first_warn, 1.0, "warned t4/chandelier_warn 1 s", 0.05)
	check_near(second_warn - first_warn, 1.5, "the next t4/chandelier_gap after the last", 0.05)
	check(int(b.get(&"state")) == CHANDELIER.State.DOWN, "and falls")
	return true


func test_one_over_narrow_floor_only_lights() -> bool:
	_hall()
	_knob(&"t4/chandelier_first", 0.2)
	_knob(&"t4/chandelier_gap", 0.5)
	# 1.5 m from its spot's edge to the thing at (7..9, -5..-3): not 2 m.
	var narrow := _chandelier(Vector2(4.25, -4.0), 0)
	var open := _chandelier(Vector2(-4.0, 0.0), 1)
	var by_wall := _chandelier(Vector2(-10.0, 4.0), 2)
	await physics_frames(2)
	check(not narrow.call(&"may_fall"), "tier4.md: 1.5 m to a thing - it may not fall")
	check(not by_wall.call(&"may_fall"), "0.75 m to the wall - it may not fall")
	check(open.call(&"may_fall"), "control: over open floor it may")
	narrow.call(&"begin")
	open.call(&"begin")
	by_wall.call(&"begin")
	await seconds(3.0)
	check_eq(int(open.get(&"state")), CHANDELIER.State.DOWN, "the open one fell first, its order 1 after the narrow 0")
	check_eq(int(narrow.get(&"state")), CHANDELIER.State.HANGING, "the narrow one only lights")
	check_eq(int(by_wall.get(&"state")), CHANDELIER.State.HANGING, "the one by the wall only lights")
	return true


func test_its_blow_hurts_the_enemies_in_its_circle_not_the_hero_and_sets_them_out() -> bool:
	_hall()
	_knob(&"t4/chandelier_first", 0.0)
	_knob(&"brute/hp", 5000.0)
	var chandelier := _chandelier(Vector2(0.0, 0.0))
	var inside := _enemy(CREEP_SCENE, Vector3(0.5, 0.0, 0.2))
	var brute := _enemy(BRUTE_SCENE, Vector3(-0.4, 0.0, -0.6))
	var outside := _enemy(CREEP_SCENE, Vector3(3.5, 0.0, 0.0))
	_player.teleport(Vector3(-0.2, 0.0, 0.7))
	await physics_frames(3)
	for enemy in [inside, brute, outside]:
		(enemy as Enemy).set_physics_process(false)
	var hero_hp := _player.health.hp
	var creep_hp := inside.health.hp
	var armor: Variant = brute.call(&"armor")
	check(armor is BruteArmor and (armor as BruteArmor).is_intact(), "control: the brute's armour on")
	chandelier.call(&"begin")
	await seconds(0.5)
	check_eq(int(chandelier.get(&"state")), CHANDELIER.State.WARNING, "warned first")
	check_eq(inside.health.hp, creep_hp, "nobody hurt in the warning")
	await seconds(0.7)
	check_eq(int(chandelier.get(&"state")), CHANDELIER.State.DOWN, "then it falls")
	check(not is_instance_valid(inside) or inside.health.hp <= creep_hp - 35.0 + 0.01 or inside.health.is_dead(), "35 to the creep in its circle")
	check(armor is BruteArmor and not (armor as BruteArmor).is_intact(), "a brute's armour broken as by the press")
	check_near(_player.health.hp, hero_hp, "the hero in its circle not hurt (task 44)", 0.01)
	check_near(outside.health.hp, outside.health.max_hp, "outside its circle nobody")
	var centre := chandelier.global_position
	check(Enemy.flat(_player.global_position - centre).length() >= CHANDELIER.RADIUS + Player.BODY_RADIUS - 0.05, "the hero set out of its circle")
	check(Enemy.flat(brute.global_position - centre).length() >= CHANDELIER.RADIUS + brute.body_radius - 0.05, "the brute set out too")
	return true


func test_an_enemy_knocked_into_the_blinking_spot_lies_till_the_blow() -> bool:
	_hall()
	_knob(&"t4/chandelier_first", 0.0)
	_knob(&"t4/chandelier_warn", 1.0)
	var chandelier := _chandelier(Vector2(0.0, 0.0))
	var creep := _enemy(CREEP_SCENE, Vector3(3.2, 0.0, 0.0))
	await physics_frames(2)
	chandelier.call(&"begin")
	await physics_frames(3)
	check_eq(int(chandelier.get(&"state")), CHANDELIER.State.WARNING, "control: warned")
	creep.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 14.0, Strike.TAG))
	var held := false
	for frame in 40:
		await physics_frames(1)
		if chandelier.call(&"covers", creep.global_position) and creep.is_stunned():
			held = true
			break
	check(held, "tier4.md: knocked into the blinking spot it lies there")
	var max_hp := creep.health.max_hp
	while int(chandelier.get(&"state")) == CHANDELIER.State.WARNING:
		await physics_frames(1)
	check(not is_instance_valid(creep) or creep.health.is_dead() or creep.health.hp < max_hp, "the blow finds it")
	return true


# --- the chandelier lying ----------------------------------------------------------------

func test_fallen_it_is_a_cover_and_a_switchboard_on_the_floor() -> bool:
	_hall()
	_knob(&"t4/chandelier_first", 0.0)
	_knob(&"t4/chandelier_warn", 0.1)
	var chandelier := _chandelier(Vector2(0.0, 0.0))
	await physics_frames(2)
	var nav := _arena.nav
	var straight := nav.find_path(Vector3(-5.0, 0.0, 0.0), Vector3(5.0, 0.0, 0.0))
	check(straight.size() == 1, "control: a straight way across while it hangs")
	chandelier.call(&"begin")
	await seconds(0.4)
	check_eq(int(chandelier.get(&"state")), CHANDELIER.State.DOWN, "control: down")
	check(not _arena.layout.is_free(Vector2.ZERO, 0.4), "tier4.md: it lies in the way - the layout's block")
	var round := nav.find_path(Vector3(-5.0, 0.0, 0.0), Vector3(5.0, 0.0, 0.0))
	check(round.size() > 1, "the nav goes round it now")
	for point in round:
		check(Enemy.flat(point).length() > CHANDELIER.RADIUS, "no turn of the way inside it")
	var shock := chandelier.call(&"shock") as EnvTarget
	check(shock != null and shock.is_ready(), "a switchboard on the floor, ready")
	var creep := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 14.0))
	await seconds(0.6)
	check(_took.has(EnvTarget.KIND_PANEL), "§2.17 a creep flung into it is out")
	check(shock != null and not shock.is_ready(), "then it rests (env/recharge)")
	return true


func test_at_most_four_lie_the_oldest_goes_dark() -> bool:
	_hall()
	_knob(&"t4/chandelier_first", 0.0)
	_knob(&"t4/chandelier_gap", 0.3)
	_knob(&"t4/chandelier_warn", 0.05)
	_knob(&"t4/chandelier_max", 2.0)
	var all: Array[Node3D] = []
	for index in 3:
		all.append(_chandelier(Vector2(-6.0 + 6.0 * index, 3.0), index))
	await physics_frames(2)
	for chandelier in all:
		chandelier.call(&"begin")
	await seconds(1.5)
	check_eq(int(all[0].get(&"state")), CHANDELIER.State.DARK, "t4/chandelier_max: the oldest beyond goes dark")
	check(all[0].call(&"shock") == null, "its shock gone")
	check(not _arena.layout.is_free(Vector2(-6.0, 3.0), 0.4), "a cover still")
	check_eq(int(all[2].get(&"state")), CHANDELIER.State.DOWN, "the newest lies lit")
	return true
