## Rules §8яб (task 23), slice A: the chambers' own actions in the presets'
## drum. «Синтез» - its core thrown to the aim draws the enemies 1.5 s (a brute
## half, none of the bosses, the Brigade's workers, the fused, the antennas, the
## core), then blasts there; the cursed one - a discharge at every enemy in the
## camera's frame, none off it, no push; «Керогаз» - a canister on an arc, its
## pool at the aim (10 m at most, short of a wall); «Таран-привод» - a wide
## swing, its floor wet: a push over it slides half as far again; the aim - the
## mouse's point (10 m at most), the stick's nearest group in its cone or 7 m;
## the landing's outline while the throw is under the hammer; a setup's recharge
## half. The old drum (preset -1) as it was.
extends TestCase

const SOURCE := &"test_chambers23"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _trophies: Trophies


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming at -Z (the mouse's point 5 m ahead); the
## rewards' drum of preset 3 with `ids` in chambers 2, 3 ...; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_knob(&"drum/cooldown", 6.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	_trophies = rig.trophies
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


func _enemy(scene: PackedScene, at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _fire(chamber: int) -> void:
	_controller.drum.hammer = chamber
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "control: chamber %d fired" % (chamber + 1))


static func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


func test_synth_s_core_draws_then_blasts_at_the_aim() -> bool:
	_stage([&"heartburst"])
	# The core lands 5 m ahead (the mouse's point): a creep and a brute 3.5 m
	# beside it, one more by it, one far.
	var landing := Vector3(0.0, 0.0, -5.0)
	var creep := _enemy(CREEP_SCENE, landing + Vector3(3.5, 0.0, 0.0))
	var brute := _enemy(BRUTE_SCENE, landing + Vector3(-3.5, 0.0, 0.0))
	var near := _enemy(CREEP_SCENE, landing + Vector3(0.0, 0.0, -1.5))
	var far := _enemy(CREEP_SCENE, landing + Vector3(0.0, 0.0, -9.0))
	await physics_frames(3)
	var landed: Array = []
	_effects.throw_landed.connect(func(kind: StringName, at: Vector3) -> void: landed.append([kind, at]))
	_fire(1)
	await seconds(0.55)
	check(landed.size() == 1 and landed[0][0] == ModuleEffects.THROW_CORE, "§8яб.2 the core thrown")
	if landed.is_empty():
		return true
	check(_flat(landed[0][1]).distance_to(landing) < 0.3, "§8яб.2 at the aim's point: %s" % landed[0][1])
	check_eq(_effects.cores(), 1, "it draws")
	var creep_from := _flat(creep.global_position).distance_to(landing)
	var brute_from := _flat(brute.global_position).distance_to(landing)
	await seconds(0.6)
	var creep_drawn := creep_from - _flat(creep.global_position).distance_to(landing)
	var brute_drawn := brute_from - _flat(brute.global_position).distance_to(landing)
	check(creep_drawn > 1.0, "§8яб.2 drawn to the core: %.2f m in 0.6 s" % creep_drawn)
	check(brute_drawn > 0.1 and brute_drawn < creep_drawn * 0.75, "§8яб.2 the brute half: %.2f vs %.2f" % [brute_drawn, creep_drawn])
	check_near(creep.health.hp, 1000.0, "§8яб.2 the pull hurts nobody")
	await seconds(1.0)
	check_eq(_effects.cores(), 0, "§8яб.2 1.5 s, then the blast")
	for enemy: Enemy in [creep, near]:
		check_near(1000.0 - enemy.health.hp, 60.0, "§8яб.2 the blast: 60 within 5 m of the core", 0.01)
	check_near(far.health.hp, 1000.0, "none 9 m off")
	# §8яб.2: they no core draws.
	check(not ModuleEffects.drawn(Boss.new()), "not the boss")
	check(not ModuleEffects.drawn(BrigadeWorker.new()), "not the Brigade's workers")
	check(ModuleEffects.drawn(Creep.new()), "a creep")
	return true


func test_the_cursed_one_strikes_everyone_in_the_frame_none_off_it() -> bool:
	_stage([])
	var camera := Camera3D.new()
	camera.fov = 50.0
	add_node(camera)
	camera.look_at_from_position(Vector3(0.0, 14.0, 10.0), Vector3.ZERO)
	camera.current = true
	var seen := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, -2.0))
	var seen_far := _enemy(CREEP_SCENE, Vector3(-6.0, 0.0, 2.0))
	var off := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 60.0))
	await physics_frames(3)
	var discharged := [0]
	_effects.cursed_discharged.connect(func() -> void: discharged[0] += 1)
	_effects.cast_cursed(1.0)
	await physics_frames(1)
	check_eq(discharged[0], 1, "control: discharged")
	for enemy: Enemy in [seen, seen_far]:
		check_near(1000.0 - enemy.health.hp, 80.0, "§8яб.3 every enemy in the frame: 80", 0.01)
		check(enemy.knockback_velocity().length() < 0.01, "§8яб.3 no push: a discharge")
	check_near(off.health.hp, 1000.0, "§8яб.3 none off the frame")
	return true


func test_the_canister_s_pool_at_the_aim_short_of_a_wall() -> bool:
	_stage([&"arson"])
	var landing := Vector3(0.0, 0.0, -5.0)
	var inside := _enemy(CREEP_SCENE, landing + Vector3(1.2, 0.0, 0.0))
	var outside := _enemy(CREEP_SCENE, landing + Vector3(3.0, 0.0, 0.0))
	await physics_frames(3)
	_fire(1)
	await seconds(0.6)
	var pools := _effects.find_children("FirePool", "", true, false)
	check_eq(pools.size(), 1, "§8яб.4 the canister broke into its pool")
	if pools.is_empty():
		return true
	var pool := pools[0] as Node3D
	check(_flat(pool.global_position).distance_to(landing) < 0.3, "§8яб.4 at the aim's point: %s" % pool.global_position)
	check_near(float(pool.get(&"radius")), 2.0, "§8яб.4 4 m across")
	await seconds(1.0)
	check(inside.health.hp < 1000.0 - 10.0, "§8яб.4 one in it burns: %.0f" % (1000.0 - inside.health.hp))
	check_near(outside.health.hp, 1000.0, "one out of it not")
	return true


func test_the_throw_s_aim_mouse_ten_metres_stick_its_group_or_seven() -> bool:
	_stage([])
	await physics_frames(2)
	# The mouse's point, 5 m ahead (the override's reach).
	check(_flat(_effects.throw_point()).distance_to(Vector3(0.0, 0.0, -5.0)) < 0.05, "§8яб.6 the mouse: the point under it")
	_knob(&"mod/throw_reach", 3.0)
	check_near(_flat(_effects.throw_point()).length(), 3.0, "§8яб.6 no farther than the reach (its knob)", 0.05)
	Tuning.remove_modifiers(SOURCE)
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	# The stick: no enemy in its cone - 7 m along it.
	_player.set(&"_gamepad", true)
	check(_flat(_effects.throw_point()).distance_to(Vector3(0.0, 0.0, -7.0)) < 0.05, "§8яб.7а the stick, no enemies: 7 m")
	# A group in its cone: its middle; one aside of the cone counts nothing.
	_enemy(CREEP_SCENE, Vector3(-1.0, 0.0, -9.0))
	_enemy(CREEP_SCENE, Vector3(1.0, 0.0, -9.0))
	_enemy(CREEP_SCENE, Vector3(6.0, 0.0, -3.0))
	await physics_frames(3)
	check(_flat(_effects.throw_point()).distance_to(Vector3(0.0, 0.0, -9.0)) < 0.1, "§8яб.7а the nearest group in the cone: its middle (%s)" % _effects.throw_point())
	return true


func test_the_landing_s_outline_while_the_throw_is_under_the_hammer() -> bool:
	_stage([&"arson", &"kinetic"])
	await physics_frames(2)
	_controller.drum.hammer = 1
	_controller.advance(_controller.cooldown_left() + 0.01)
	await physics_frames(2)
	check(_effects.is_marker_shown(), "§8яб.6 the canister under the hammer, charged: its outline")
	check(_effects.marker_point().distance_to(_flat(_effects.throw_point())) < 0.05, "at the landing")
	_controller.combat_active = false
	await physics_frames(2)
	check(not _effects.is_marker_shown(), "no enemies to fight: none")
	_controller.combat_active = true
	_controller.drum.hammer = 2
	await physics_frames(2)
	check(not _effects.is_marker_shown(), "a passive under the hammer: none")
	return true


func test_ram_drive_s_swing_and_its_wet_floor() -> bool:
	_stage([&"ram_drive"])
	var struck := _enemy(CREEP_SCENE, Vector3(0.6, 0.0, -2.5))
	var behind := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 3.0))
	await physics_frames(3)
	_fire(1)
	await physics_frames(1)
	check_near(1000.0 - struck.health.hp, 30.0, "§8яб.5 the swing: 30", 0.01)
	check(struck.knockback_velocity().length() > 3.0, "and a push")
	check_near(behind.health.hp, 1000.0, "none behind the hero")
	var wets := tree.get_nodes_in_group(WetFloor.GROUP)
	check_eq(wets.size(), 1, "§8яб.5 its floor wet")
	if wets.is_empty():
		return true
	var wet := wets[0] as WetFloor
	check(wet.covers(Vector3(0.0, 0.0, -3.0)) and not wet.covers(Vector3(0.0, 0.0, 3.0)), "the swing's sector")
	# The same push on the wet floor and off it: half as far again.
	var on := _enemy(CREEP_SCENE, Vector3(-1.0, 0.0, -1.0))
	var dry := _enemy(CREEP_SCENE, Vector3(-1.0, 0.0, 6.0))
	await physics_frames(3)
	var from_on := on.global_position
	var from_dry := dry.global_position
	on.apply_knockback(Vector3(0.0, 0.0, -1.0) * 10.0)
	dry.apply_knockback(Vector3(0.0, 0.0, 1.0) * 10.0)
	await seconds(1.0)
	var slid := _flat(on.global_position - from_on).length()
	var walked := _flat(dry.global_position - from_dry).length()
	check(walked > 0.5 and slid / walked > 1.3 and slid / walked < 1.7, "§8яб.5 slides half as far again: %.2f vs %.2f m" % [slid, walked])
	await seconds(4.2)
	check(tree.get_nodes_in_group(WetFloor.GROUP).is_empty(), "§8яб.5 dry after 5 s")
	return true


func test_a_setup_s_recharge_is_half() -> bool:
	_stage([&"stun"])
	await physics_frames(2)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	_fire(1)
	check_near(_controller.cooldown_left(), 3.0, "§8яб.7а after a setup («Помеха»): half the cooldown", 0.05)
	_fire(0)
	check_near(_controller.cooldown_left(), 6.0, "after the wave: the whole", 0.05)
	check(is_instance_valid(creep), "control")
	return true


func test_the_old_drum_keeps_the_old_ones() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", -1.0)
	DrumController.numbers_of = -99
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	rig.drum.setup(rng)
	var near := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	await physics_frames(2)
	_effects.cast(&"heartburst")
	check(1000.0 - near.health.hp >= 59.9, "the old drum's «Синтез»: the blast round the hero at once")
	check_eq(_effects.cores(), 0, "no core thrown")
	return true
