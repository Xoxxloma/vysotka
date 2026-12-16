## Task 65.10 (the author: «стриж — это недоудар … стрижу дать просто взрыв полосой»;
## the lead: the hero cuts the lane himself, «Гиперболоид» has the lane from a stand):
## «Стриж» (`lunge`) - the hero flies 9 m along the aim (module/lunge/lane) at 32 m/s,
## untouchable, a wall stops him as a dash; the lane he passed, 2 m wide
## (module/lunge/width), blows up behind him: 30 to each in it (module/lunge/lane_damage),
## thrown aside off the axis; where he lands a blast 2.5 m round, 30 (splash_radius,
## splash_damage). An overclocked one ×1.5 damage, ×1.25 metres (§8яу.3). Its echo on
## the floor (task 64.4): the lane's strip, its width, and the blast's ring at its end.
## The loop's drum (Stage.add_drum), Q fires chamber 1.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const SOURCE := &"test_swift65"
const AHEAD := Vector3(0.0, 0.0, -1.0)
## The task's numbers.
const LANE := 9.0
const SPEED := 32.0
const WIDTH := 2.0
const LANE_DAMAGE := 30.0
const BLAST_RADIUS := 2.5
const BLAST_DAMAGE := 30.0
const OVERCLOCK_DAMAGE := 1.5
const OVERCLOCK_AREA := 1.25

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


## A floor, the hero at the origin aiming `aim`, the loop's drum with «Стриж» in
## chamber 1 under the hammer, charged; no psychosis bonus on damage.
func _stage(aim: Vector3 = AHEAD) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"psychosis/bonus_max", Tuning.Op.SET, 0.0)
	_box(Vector3(0.0, -0.5, 0.0), Vector3(60.0, 1.0, 60.0))
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.global_position = Vector3.ZERO
	_player.set_aim_override(aim)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 6510
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.install(1, &"lunge")
	_controller.drum.hammer = 1
	_controller.draw = func(_drum: Drum, _rng: RandomNumberGenerator) -> int: return 1


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_node(body)
	body.global_position = at
	return body


func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	return enemy


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


## Frames till he lands (60 at most); the frames it took.
func _land() -> int:
	for frame in 60:
		if not _effects.is_lunging():
			return frame
		await physics_frames(1)
	return 60


func test_he_flies_9_m_along_the_aim_at_32_mps() -> bool:
	var aim := Vector3(1.0, 0.0, -1.0).normalized()
	_stage(aim)
	await physics_frames(3)
	check(_controller.dry_click(), "control: Q fires «Стриж»")
	check(_effects.is_lunging() and _player.is_launching(), "65.10 he flies")
	var frames := await _land()
	var went := Enemy.flat(_player.global_position)
	check_near(went.length(), LANE, "65.10 a flight of 9 m: %.2f" % went.length(), 0.3)
	check(went.normalized().dot(aim) > 0.99, "65.10 along the aim, not to a target: %s" % went)
	check_near(frames / 60.0, LANE / SPEED, "65.10 at 32 m/s: %.2f s" % (frames / 60.0), 0.06)
	return true


func test_the_lane_blows_up_behind_him_and_a_blast_where_he_lands() -> bool:
	_stage()
	var on_axis := _creep(Vector3(0.0, 0.0, -3.0))
	var inside := _creep(Vector3(0.8, 0.0, -5.0))
	# Out of the way of the one thrown right (§8яш, 64.10: a body thrown into a body hurts both).
	var outside := _creep(Vector3(1.6, 0.0, -6.5))
	var behind := _creep(Vector3(0.0, 0.0, 2.0))
	var by_landing := _creep(Vector3(1.8, 0.0, -9.0))
	var both := _creep(Vector3(0.3, 0.0, -8.0))
	var beyond := _creep(Vector3(0.0, 0.0, -13.0))
	await physics_frames(3)
	check(_controller.dry_click(), "control: Q fires «Стриж»")
	await _land()
	await physics_frames(1)
	check_near(Enemy.flat(_player.global_position).z, -LANE, "control: he landed 9 m ahead", 0.3)
	check_near(_lost(on_axis), LANE_DAMAGE, "65.10 one on the lane's axis: 30", 0.01)
	check_near(_lost(inside), LANE_DAMAGE, "65.10 one 0.8 m off the axis (the lane 2 m wide): 30", 0.01)
	check_near(_lost(outside), 0.0, "65.10 one 1.6 m off it: nothing")
	check_near(_lost(behind), 0.0, "65.10 one behind where he began: nothing")
	check_near(_lost(by_landing), BLAST_DAMAGE, "65.10 one 1.8 m from his landing, off the lane: the blast's 30", 0.01)
	check_near(_lost(both), LANE_DAMAGE + BLAST_DAMAGE, "65.10 one in the lane by his landing: the lane's 30 and the blast's 30", 0.01)
	check_near(_lost(beyond), 0.0, "65.10 one 4 m past his landing: nothing")
	await physics_frames(4)
	check(on_axis.global_position.x < -0.2, "65.10 the lane throws aside off its axis (one on it to the left): x %.2f" % on_axis.global_position.x)
	check(inside.global_position.x > 1.0, "65.10 one right of the axis thrown right: x %.2f" % inside.global_position.x)
	return true


func test_a_wall_stops_him_as_a_dash() -> bool:
	_stage()
	_box(Vector3(0.0, 1.5, -4.0), Vector3(6.0, 3.0, 0.4))
	var before := _creep(Vector3(0.0, 0.0, -1.5))
	var past := _creep(Vector3(0.0, 0.0, -7.5))
	await physics_frames(3)
	check(_controller.dry_click(), "control: Q fires «Стриж»")
	await _land()
	var moved := Enemy.flat(_player.global_position).length()
	check(moved > 2.5 and moved < 3.8, "65.10 he stops before the wall 3.8 m ahead: %.2f m" % moved)
	check(_lost(before) >= LANE_DAMAGE - 0.01, "65.10 the lane up to the wall blows up: %.1f" % _lost(before))
	check_near(_lost(past), 0.0, "65.10 one past the wall: nothing")
	return true


func test_he_is_untouchable_in_the_air() -> bool:
	_stage()
	await physics_frames(3)
	var hp := _player.health.hp
	check(_controller.dry_click(), "control: Q fires «Стриж»")
	await physics_frames(2)
	check(_effects.is_lunging(), "control: in the air")
	_player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_near(_player.health.hp, hp, "65.10 untouchable in the air")
	await _land()
	await seconds(0.5)
	_player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check(_player.health.hp < hp, "control: landed, a blow takes him again")
	return true


func test_an_overclocked_one_15_times_the_damage_and_125_the_metres() -> bool:
	_stage()
	var on_axis := _creep(Vector3(0.0, 0.0, -3.0))
	var wide := _creep(Vector3(1.15, 0.0, -5.0))
	await physics_frames(3)
	_controller.casting_overclocked = true
	_effects.cast(&"lunge")
	_controller.casting_overclocked = false
	await _land()
	check_near(Enemy.flat(_player.global_position).length(), LANE * OVERCLOCK_AREA, "§8яу.3 its flight ×1.25: 11.25 m", 0.3)
	check_near(_lost(on_axis), LANE_DAMAGE * OVERCLOCK_DAMAGE, "§8яу.3 its lane ×1.5: 45", 0.01)
	check_near(_lost(wide), LANE_DAMAGE * OVERCLOCK_DAMAGE, "§8яу.3 its lane 2.5 m wide: 1.15 m off the axis struck", 0.01)
	return true


## Task 64.4: Q fires with no aim before - the shot's shape left a moment where it went.
func test_its_echo_is_the_lane_and_the_blast_s_ring() -> bool:
	_stage()
	await physics_frames(3)
	check(_controller.dry_click(), "control: Q fires «Стриж»")
	await physics_frames(1)
	var node := _effects.get_node_or_null(AIM_SHAPE.MARKS_NAME)
	var marks: Array[Dictionary] = node.call(&"marks") if node != null else [] as Array[Dictionary]
	var strips := marks.filter(func(mark: Dictionary) -> bool: return mark.get("kind", &"") == AIM_SHAPE.STRIP and mark.get("module", &"") == &"lunge")
	check_eq(strips.size(), 1, "65.10 its echo: the lane's strip")
	if strips.is_empty():
		return true
	var strip: Dictionary = strips[0]
	check((strip["aim"] as Vector3).dot(AHEAD) > 0.99, "along his aim")
	check_near(float(strip["length"]), LANE, "as long as his flight", 0.3)
	check_near(float(strip["width"]), WIDTH, "2 m wide", 0.01)
	check_near(float(strip.get("ring", 0.0)), BLAST_RADIUS, "the blast's ring at its end", 0.01)
	return true


## One struck by the lane and freed before he lands: the landing breaks nothing.
func test_one_freed_in_the_air_breaks_nothing() -> bool:
	_stage()
	var gone := _creep(Vector3(0.0, 0.0, -2.0))
	var by_landing := _creep(Vector3(1.5, 0.0, -9.0))
	await physics_frames(3)
	check(_controller.dry_click(), "control: Q fires «Стриж»")
	await physics_frames(5)
	check(_lost(gone) > 0.0, "control: the lane struck it")
	gone.free()
	await _land()
	check(not _effects.is_lunging(), "he lands")
	check_near(_lost(by_landing), BLAST_DAMAGE, "the blast still lands", 0.01)
	return true
