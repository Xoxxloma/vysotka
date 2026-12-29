## §8яу.32 the long-range chambers: «Гиперболоид» (`rail`) - a beam 18 x 1.2 m through enemies and walls, 40 each,
## no push (overclocked 60, 22.5 m, 1.5 m); «Гарпун» (`harpoon`) - a hook to 14 m, one enemy 30, pulled and
## stunned, 15 and a push round; a wall stops it; undrawable ones not pulled. Both in the choice from tier 1.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_reach50"

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_controller = DrumController.new()
	add_node(_controller)
	_effects = ModuleEffects.new()
	add_node(_effects)
	_effects.setup(_controller, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true


func _enemy(at: Vector3, scene: PackedScene = CREEP_SCENE, hp: float = 1000.0) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = at
	return wall


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


func test_the_two_in_the_tables() -> bool:
	for id: StringName in [&"rail", &"harpoon"]:
		check(ModuleDb.augment_actives().has(id), "§8яу.32 `%s` an active augmentation" % id)
		check(ModuleDb.get_def(id).starts_open, "§8яу.32 `%s` in the choice from tier 1" % id)
		check(not ModuleDb.get_def(id).passive, "`%s` fires" % id)
	check_eq(ModuleDb.get_def(&"rail").title, "Гиперболоид", "the author's name (task 50, «Имена»)")
	check_eq(ModuleDb.get_def(&"harpoon").title, "Гарпун", "and the hook's")
	check_eq(Styles.style_of(&"rail"), Styles.SHOOTER, "§8яу.32 the beam the shooter's")
	check_eq(Styles.style_of(&"harpoon"), Styles.HEAVY, "the hook the heavyweight's")
	# The numbers: qa_base.RULES (test_qa_numbers checks them in the running game).
	var knobs: Array[StringName] = [&"module/rail/length", &"module/rail/width", &"module/rail/damage",
		&"module/harpoon/reach", &"module/harpoon/damage", &"module/harpoon/pull_speed",
		&"module/harpoon/stun", &"module/harpoon/splash", &"module/harpoon/splash_radius"]
	ModuleEffect.register_all()
	for key: StringName in knobs:
		check(Tuning.has_key(key), "§8яу.32 `%s` registered" % key)
	return true


func test_the_beam_through_all_and_the_walls() -> bool:
	_stage()
	var near := _enemy(Vector3(0.0, 0.0, -4.0))
	var behind_wall := _enemy(Vector3(0.3, 0.0, -10.0))
	var far := _enemy(Vector3(-0.4, 0.0, -17.0))
	var aside := _enemy(Vector3(2.5, 0.0, -8.0))
	var beyond := _enemy(Vector3(0.0, 0.0, -21.0))
	var back := _enemy(Vector3(0.0, 0.0, 4.0))
	_wall(Vector3(0.0, 1.0, -7.0), Vector3(6.0, 2.0, 0.5))
	await physics_frames(2)
	_effects.cast(&"rail")
	for enemy: Enemy in [near, behind_wall, far]:
		check_near(_lost(enemy), 40.0, "§8яу.32 40 to each on the line, the wall no shelter: %s" % enemy.position)
	for enemy: Enemy in [aside, beyond, back]:
		check_near(_lost(enemy), 0.0, "off the line, past 18 m or behind him: nothing (%s)" % enemy.position)
	await physics_frames(3)
	check(near.global_position.distance_to(Vector3(0.0, 0.0, -4.0)) < 0.2, "§8яу.32 no push")
	return true


func test_the_beam_overclocked() -> bool:
	_stage()
	var at_20 := _enemy(Vector3(0.0, 0.0, -20.0))
	var wide := _enemy(Vector3(1.05, 0.0, -6.0))
	await physics_frames(2)
	_controller.casting_overclocked = true
	_effects.cast(&"rail")
	_controller.casting_overclocked = false
	check_near(_lost(at_20), 60.0, "§8яу.32 overclocked: 60, and 22.5 m long")
	check_near(_lost(wide), 60.0, "1.5 m wide: one 1.05 m off the line in its band")
	_effects.cast(&"rail")
	check_near(_lost(at_20), 60.0, "plain: 18 m, it is past")
	check_near(_lost(wide), 60.0, "and 1.2 m wide: out of it")
	return true


func test_the_hook_pulls_one_on_its_line() -> bool:
	_stage()
	var first := _enemy(Vector3(0.0, 0.0, -9.0))
	var second := _enemy(Vector3(0.2, 0.0, -12.0))
	var by_him := _enemy(Vector3(1.0, 0.0, -2.6))
	await physics_frames(2)
	_effects.cast(&"harpoon")
	await seconds(0.25)
	check_near(_lost(first), 30.0, "§8яу.32 the one nearer to the aim's point, 5 m: 30 as the hook bites")
	check_near(_lost(second), 0.0, "the one behind it: nothing")
	await seconds(0.6)
	var off := Vector2(first.global_position.x, first.global_position.z).length()
	check(off <= 1.5 + 0.35, "§8яу.32 pulled to 1.5 m before him: %.2f m" % off)
	check(first.is_stunned(), "§8яу.32 stunned there")
	check_near(_lost(by_him), 40.0, "§8яу.32 one within 2 m of where it came: 40")
	await seconds(1.0)
	check(first.is_stunned(), "still stunned at ~1.4 s")
	return true


func test_a_wall_stops_the_hook_and_the_fused_stays() -> bool:
	_stage()
	var walled := _enemy(Vector3(0.0, 0.0, -9.0))
	_wall(Vector3(0.0, 1.0, -5.0), Vector3(6.0, 2.0, 0.5))
	await physics_frames(2)
	_effects.cast(&"harpoon")
	await seconds(0.6)
	check_near(_lost(walled), 0.0, "§8яу.32 a wall stops the hook")
	check(walled.global_position.distance_to(Vector3(0.0, 0.0, -9.0)) < 0.3, "nobody pulled")
	var fused := _enemy(Vector3(5.0, 0.0, -2.0), FUSED_SCENE)
	_player.set_aim_override(Vector3(5.0, 0.0, -2.0).normalized())
	await physics_frames(2)
	var from := fused.global_position
	_effects.cast(&"harpoon")
	await seconds(0.4)
	check_near(_lost(fused), 30.0 + 15.0, "§8яу.32 the fused takes the hook's 30 and the slam of the hero drawn to it, 15")
	check(fused.global_position.distance_to(from) < 0.3, "§8яу.32 and is not pulled")
	return true


## The hero's dashes told while a hook works on one no pull moves at `at`, if he was hurt on his way (1), and how far
## from it he came: (dashes, hurt, metres).
func _hook_the_fused(at: Vector3) -> Vector3:
	var told: Array[int] = []
	var hurt := 0.0
	var on_dash := func() -> void: told.append(1)
	Events.player_dashed.connect(on_dash)
	_effects.cast(&"harpoon")
	for frame in 60:
		await physics_frames(1)
		if _player.is_launching() and _player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA)):
			hurt = 1.0
	Events.player_dashed.disconnect(on_dash)
	return Vector3(told.size(), hurt, Vector2(at.x - _player.global_position.x, at.z - _player.global_position.z).length())


func test_to_one_no_pull_moves_the_hero_is_drawn() -> bool:
	_stage()
	var at := Vector3(0.0, 0.0, -9.0)
	var fused := _enemy(at, FUSED_SCENE)
	await physics_frames(2)
	var got := await _hook_the_fused(at)
	check_near(_lost(fused), 30.0 + 15.0, "§8яу.32 the hook's 30 and his slam into it, 15")
	check(fused.global_position.distance_to(at) < 0.3, "it stands")
	check_near(got.x, 1.0, "§8яу.32 his flight counts as a dash")
	check_near(got.y, 0.0, "§8яу.32 nothing hurts him on the way")
	var touching := fused.body_radius + Player.BODY_RADIUS
	check(got.z >= touching - 0.05 and got.z <= touching + 0.6, "§8яу.32 he stops at its body: %.2f m of %.2f" % [got.z, touching])
	# From right by it there is nowhere to fly.
	got = await _hook_the_fused(at)
	check_near(got.x, 0.0, "by its side already: no flight")
	return true


func test_the_hook_draws_him_over_no_pit() -> bool:
	_stage()
	var layout := RoomLayout.new()
	layout.id = &"reach50_pit"
	layout.size = Vector2(30.0, 30.0)
	layout.drops = [Rect2(-3.0, -6.0, 6.0, 2.0)] as Array[Rect2]
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	var at := Vector3(0.0, 0.0, -10.0)
	_enemy(at, FUSED_SCENE)
	await physics_frames(3)
	var hp := _player.health.hp
	var got := await _hook_the_fused(at)
	check_near(got.x, 1.0, "control: he flew")
	check(_player.global_position.z > -4.0 and not arena.over_pit(_player.global_position), "§8яу.32 short of the pit on the way: %s" % _player.global_position)
	check_near(_player.health.hp, hp, "and he did not fall")
	return true
