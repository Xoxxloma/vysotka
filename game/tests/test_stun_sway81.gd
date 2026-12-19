## Task 81.5 (the author, 19 Dec 2026: «оглушен и сбитый крип это ж разные вещи»): a
## stunned enemy stands and sways on the dizzy clip all its stun, its own idle back
## after; knocked down (a hard push, a throw) it falls as ever, and still stunned after
## its time on the floor it rises and sways. The creep and its kin (the shock worker,
## «Отдел»), the shooter, the healer, the jumper, the kamikaze, the welder.
extends TestCase

const STUN_SWAY := preload("res://art/stun_sway.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const KIN: Array[String] = [
	"res://enemies/shock.tscn", "res://enemies/department.tscn", "res://enemies/shooter.tscn",
	"res://enemies/support.tscn", "res://enemies/jumper.tscn", "res://enemies/kamikaze.tscn",
	"res://enemies/welder.tscn",
]

var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


func _spawn(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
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


## A stun on one swaying keeps it swaying; a thrown one lands knocked down.
func test_thrown_lands_knocked_down() -> bool:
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
	await seconds(1.0)
	var holder := Node3D.new()
	_world.add_child(holder)
	creep.grab(holder)
	await physics_frames(2)
	creep.release()
	creep.stun(0.6)
	await physics_frames(2)
	check_eq(look.current_action(), CreepLook.HIT, "down from the hands: it falls")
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
