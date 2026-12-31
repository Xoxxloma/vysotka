## A stunned enemy stands and sways on the dizzy clip all its stun, its own idle back after; knocked down it
## falls as ever and rises in time to stand by its stun's end, its pose never thrown back on the floor. The creep and its kin (the
## shock worker, «Отдел»), the shooter, the healer, the jumper, the kamikaze, the welder.
extends TestCase

const STUN_SWAY := preload("res://art/stun_sway.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
## A body on its feet: its hips no lower than this share of their height in its stand.
const ON_FEET := 0.85
## One frame's step of the hips (m): down past the first or either way past the second is a jerk.
const FALLS_BACK := 0.05
const JUMPS := 0.2
## How far one not on its feet yet may go over the floor (m).
const SLIDE := 0.05
const KIN: Array[String] = [
	"res://enemies/shock.tscn", "res://enemies/department.tscn", "res://enemies/shooter.tscn",
	"res://enemies/support.tscn", "res://enemies/jumper.tscn", "res://enemies/kamikaze.tscn",
	"res://enemies/welder.tscn",
]

var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


func _spawn(scene: PackedScene, at: Vector3, target: Hero = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


func _look(character: Node) -> CharacterVisual:
	var look := character.get_node_or_null(^"Visual/Look") as CharacterVisual
	return look if look != null else character.get_node_or_null(^"Look") as CharacterVisual


func _sway(look: CharacterVisual) -> STUN_SWAY:
	return look.get(&"sway") as STUN_SWAY if look != null else null


func test_a_stunned_creep_stands_and_sways_then_its_idle_back() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO)
	await physics_frames(3)
	var look := _look(creep)
	var sway := _sway(look)
	check(look != null and look.has_model() and sway != null, "control: the creep on its model, its sway")
	if sway == null or not look.has_model():
		return true
	check(sway.ready_clip(), "the dizzy clip on its skeleton")
	var idle_was := look.idle_animation
	creep.stun(1.2)
	await physics_frames(3)
	check(sway.swaying, "a stun alone: it sways")
	check_eq(look.current_action(), "", "no fall played")
	check_eq(look.idle_animation, STUN_SWAY.NAME, "the dizzy clip its idle")
	await seconds(0.4)
	check_eq(String(look.animation_player.current_animation), STUN_SWAY.NAME, "the dizzy clip plays")
	check(look.animation_player.get_animation(STUN_SWAY.NAME).loop_mode == Animation.LOOP_LINEAR, "looped all the stun")
	await seconds(1.0)
	check(not creep.is_stunned(), "control: the stun over")
	check(not sway.swaying, "no sway after it")
	check_eq(look.idle_animation, idle_was, "its own idle back")
	return true


func test_knocked_down_it_falls_then_rises_and_sways_if_still_stunned() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO)
	await physics_frames(3)
	var look := _look(creep)
	var sway := _sway(look)
	if sway == null or not look.has_model():
		check(false, "control: the creep on its model")
		return true
	creep.apply_knockback(Vector3(8.0, 0.0, 0.0))
	creep.stun(STUN_SWAY.DOWN_SEC + 1.0)
	await physics_frames(2)
	check_eq(look.current_action(), CreepLook.HIT, "knocked down: it falls (BeHit_FlyUp)")
	check(sway.is_down() and not sway.swaying, "on the floor, no sway yet")
	await seconds(STUN_SWAY.DOWN_SEC - 0.3)
	check_eq(look.current_action(), CreepLook.HIT, "still lying")
	await seconds(0.5)
	check(creep.is_stunned(), "control: still stunned")
	check(sway.swaying and look.current_action() == "", "up again and swaying the rest")
	return true


## A strong strike cuts its windup (too short a stun to fall and rise) and flings it into a wall, whose stun is long:
## it falls there, and its own idle is back after.
func test_one_cut_and_flung_into_a_wall_falls() -> bool:
	_begin()
	for path: String in ["res://enemies/creep.tscn", "res://enemies/shock.tscn", "res://enemies/department.tscn"]:
		var enemy := _spawn(load(path) as PackedScene, Vector3.ZERO)
		await physics_frames(3)
		var look := _look(enemy)
		var sway := _sway(look)
		var idle_was := look.idle_animation
		enemy.apply_knockback(Vector3(12.0, 0.0, 0.0))
		enemy.stun(0.3)
		await physics_frames(3)
		check(sway.swaying, "%s: too short a stun: on its feet" % path.get_file())
		enemy.stun(1.0)
		await physics_frames(2)
		check(sway.is_down() and not look.current_action().is_empty(), "%s: the wall's stun: it falls" % path.get_file())
		await seconds(0.9)
		check(enemy.is_stunned() and sway.swaying, "%s: up before the stun is over" % path.get_file())
		await seconds(0.3)
		check(not enemy.is_stunned() and look.idle_animation == idle_was, "%s: its own idle back" % path.get_file())
		enemy.free()
	return true


## A stun on one swaying keeps it swaying.
func test_a_stun_on_one_swaying_keeps_it_swaying() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO)
	await physics_frames(3)
	var look := _look(creep)
	var sway := _sway(look)
	if sway == null or not look.has_model():
		check(false, "control: the creep on its model")
		return true
	creep.stun(0.6)
	await physics_frames(2)
	creep.stun(0.8)
	await physics_frames(2)
	check(sway.swaying and look.current_action() == "", "stunned again while swaying: swaying")
	return true


func test_the_kin_sway_too() -> bool:
	_begin()
	var x := -6.0
	for path in KIN:
		var enemy := _spawn(load(path) as PackedScene, Vector3(x, 0.0, 0.0))
		x += 2.0
		await physics_frames(3)
		var look := _look(enemy)
		var sway := _sway(look)
		check(look != null and look.has_model() and sway != null, "%s: on its model, its sway" % path.get_file())
		if sway == null or not look.has_model():
			continue
		check(sway.ready_clip(), "%s: the dizzy clip on its skeleton" % path.get_file())
		enemy.stun(1.0)
		await physics_frames(3)
		check(sway.swaying, "%s: stunned - sways" % path.get_file())
		check_eq(look.current_action(), "", "%s: no fall" % path.get_file())
		enemy.queue_free()
		await physics_frames(1)
	return true


## Its hips' height over the floor (m).
func _hips(look: CharacterVisual) -> float:
	return (look.skeleton.global_transform * look.skeleton.get_bone_global_pose(look.skeleton.find_bone(MixamoClip.HIPS))).origin.y


## `enemy` felled where it stands by a stun of `first` seconds, stunned for `again` more after `later` (0: no more),
## watched till it has moved off after its stun: on the floor (or on its feet all along: not `falls`), up by the stun's
## end, its hips never thrown back down nor up between two frames, no way over the floor while it is not on its feet.
func _watch_it_rise(told: String, enemy: Enemy, first: float, again: float = 0.0, later: float = 0.0, falls: bool = true) -> void:
	var look := _look(enemy)
	var stand := _hips(look)
	enemy.stun(first)
	enemy.felled = true
	var time := 0.0
	var lowest := stand
	var rising := false
	var up_at_end := -1.0
	var before := stand
	var most_down := 0.0
	var most := 0.0
	var slid := 0.0
	var spot := enemy.global_position
	while time < first + again + later + 0.6:
		await frames(1)
		time += tree.root.get_process_delta_time()
		if again > 0.0 and time >= later:
			enemy.stun(again)
			again = 0.0
		var now := _hips(look)
		lowest = minf(lowest, now)
		rising = rising or (time > 0.25 and now > before + 0.002)
		if rising or not falls:
			most_down = maxf(most_down, before - now)
			most = maxf(most, absf(now - before))
		if now < stand * ON_FEET:
			slid = maxf(slid, Flat.distance(enemy.global_position, spot))
		if up_at_end < 0.0 and not enemy.is_stunned():
			up_at_end = now
		before = now
	check((lowest < stand * 0.5) == falls, "%s: %s: hips at %.2f of %.2f m" % [told, "it lay" if falls else "it kept its feet", lowest, stand])
	check(up_at_end >= stand * ON_FEET, "%s: on its feet by the stun's end: hips at %.2f of %.2f m" % [told, up_at_end, stand])
	check(most_down < FALLS_BACK, "%s: never back down: %.2f m in a frame" % [told, most_down])
	check(most < JUMPS, "%s: no jump up: %.2f m in a frame" % [told, most])
	check(slid < SLIDE, "%s: no way over the floor before it stands: %.2f m" % [told, slid])


## A hero to blow at and one to run to: its next clip comes the moment the stun ends. The rows: the stun, the second
## one and when it comes, whether it falls (too short to fall and rise: no).
func test_a_felled_one_stands_by_the_end_of_its_stun() -> bool:
	_begin()
	for off: float in [1.6, 9.0]:
		var hero := HeroStub.new(100000.0)
		_world.add_child(hero)
		for row: Array in [[0.5], [0.6], [0.8], [1.0], [1.2], [1.5], [1.0, 1.2, 0.5], [1.0, 1.2, 0.8], [0.4, 0.0, 0.0, false]]:
			var creep := _spawn(CREEP_SCENE, Vector3(off, 0.0, 0.0), hero)
			creep.health.set_max_hp(1000.0)
			creep.set_physics_process(false)
			await frames(30)
			creep.set_physics_process(true)
			var told := "hero %.1f m off, stun %s" % [off, row]
			if row.size() == 1:
				await _watch_it_rise(told, creep, row[0] as float)
			else:
				await _watch_it_rise(told, creep, row[0] as float, row[1] as float, row[2] as float, row.size() < 4)
			creep.free()
		hero.free()
	return true


## Its neighbour shoves a stunned one aside: it sways on, its run would throw one rising back on the floor.
func test_one_shoved_by_its_neighbour_sways_on() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO)
	var beside := _spawn(CREEP_SCENE, Vector3(0.7, 0.0, 0.0))
	var look := _look(creep)
	creep.stun(1.0)
	beside.stun(1.0)
	await frames(3)
	var others: Array[String] = []
	while creep.is_stunned():
		var playing := String(look.animation_player.current_animation)
		if playing != STUN_SWAY.NAME and not others.has(playing):
			others.append(playing)
		await frames(1)
	check(Flat.distance(creep.global_position, Vector3.ZERO) > 0.1, "control: shoved")
	check(others.is_empty(), "the dizzy clip all its stun: %s too" % [others])
	return true


## Slowed, its clips run slow, its stun does not.
func test_a_slowed_one_stands_by_the_end_of_its_stun_too() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO)
	await frames(30)
	creep.slow(5.0, 0.7)
	await _watch_it_rise("slowed", creep, 1.2)
	return true
