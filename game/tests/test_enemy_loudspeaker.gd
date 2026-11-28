extends TestCase

const SPEAKER_SCENE := preload("res://enemies/loudspeaker.tscn")
const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

const SETTLE_FRAMES := 3
## Longer than gun/cooldown (0.18) and melee/cooldown (0.35) defaults.
const GUN_WAIT := 0.25
const MELEE_WAIT := 0.45
## Longer than melee/windup: the swing has landed.
const SWING_FRAMES := 6
## 30 physics ticks at 60 per second.
const CALL_SEC := 0.5
const CALL_TICKS := 30
const LONG_CALL_SEC := 60.0


class AimStub:
	extends Node3D

	var direction: Vector3 = Vector3.FORWARD

	func get_aim_direction() -> Vector3:
		return direction


## Counts both signals of one speaker.
class Listener:
	extends RefCounted

	var interrupted: int = 0
	var finished: int = 0

	func _init(speaker: Loudspeaker) -> void:
		speaker.call_interrupted.connect(func() -> void: interrupted += 1)
		speaker.call_finished.connect(func() -> void: finished += 1)


var _aim: AimStub


## The speaker stands at `at` like on a wall whose inner face is the plane z = at.z:
## the room is on the -Z side.
func _make_speaker(at: Vector3 = Vector3.ZERO) -> Loudspeaker:
	var speaker := SPEAKER_SCENE.instantiate() as Loudspeaker
	speaker.position = at
	add_node(speaker)
	return speaker


func _make_wall_behind(speaker_at: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(12.0, 3.0, 1.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = speaker_at + Vector3(0.0, 1.5, 0.5)
	add_node(wall)
	return wall


func _make_loadout(at: Vector3, aim: Vector3) -> Loadout:
	_aim = AimStub.new()
	_aim.position = at
	_aim.direction = aim
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	_aim.add_child(loadout)
	add_node(_aim)
	return loadout


func _hit(kind: StringName) -> HitInfo:
	return HitInfo.make(3.0, kind, null, Vector3.BACK, 2.0)


func test_contract_and_placement() -> bool:
	var speaker := _make_speaker()
	await physics_frames(SETTLE_FRAMES)
	check(not speaker.is_in_group(&"enemies"), "a speaker is not an enemy")
	check(not speaker.is_calling(), "quiet at the start")
	check_near(speaker.call_progress(), 0.0, "no progress outside a call")
	check(speaker.hurtbox != null, "has a hurtbox")
	if speaker.hurtbox == null:
		return true
	check_eq(speaker.hurtbox.collision_layer, Layers.ENEMY_HURTBOX, "hurtbox layer")
	check_eq(speaker.hurtbox.collision_mask, 0, "hurtbox scans nothing")
	check_near(speaker.hurtbox.position.y, WeaponBase.ATTACK_HEIGHT, "hurtbox centre at the attack height")
	check_near(speaker.hurtbox.position.x, 0.0, "hurtbox centred across the speaker")
	var forward := -speaker.hurtbox.position.z
	check(forward >= 0.3 and forward <= 0.45, "hurtbox centre is in front of the wall, got %s" % forward)
	var radius := 0.0
	for child in speaker.hurtbox.get_children():
		var collider := child as CollisionShape3D
		if collider != null and collider.shape is SphereShape3D:
			radius = (collider.shape as SphereShape3D).radius
	check(radius >= 0.45, "hurtbox radius at least 0.45, got %s" % radius)
	check(forward + radius <= Loudspeaker.REACH + 0.001, "hurtbox stays within reach of the wall")

	# Nothing but the hurtbox takes part in physics: no body on `world`, nothing to walk into.
	var colliders := speaker.find_children("*", "CollisionObject3D", true, false)
	check_eq(colliders.size(), 1, "the hurtbox is the only collision object")

	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(2)
	for child in speaker.get_children():
		var part := child as MeshInstance3D
		if part == null or not part.visible:
			continue
		var box := part.transform * part.get_aabb()
		check(box.position.z >= -Loudspeaker.REACH - 0.001, "%s stays within reach of the wall, got %s" % [part.name, box])
		check(box.end.z <= 0.001, "%s does not go into the wall, got %s" % [part.name, box])
	return true


func test_bullet_during_call_interrupts_it_once() -> bool:
	var speaker := _make_speaker()
	var heard := Listener.new(speaker)
	await physics_frames(SETTLE_FRAMES)
	speaker.start_call(CALL_SEC)
	check(speaker.is_calling(), "the call is running")
	await physics_frames(5)
	check(speaker.hurtbox.take_hit(_hit(HitInfo.KIND_BULLET)), "a bullet during the call lands")
	check_eq(heard.interrupted, 1, "call_interrupted emitted")
	check(not speaker.is_calling(), "the call is over")
	check_near(speaker.call_progress(), 0.0, "no progress after the interruption")
	check(not speaker.hurtbox.take_hit(_hit(HitInfo.KIND_BULLET)), "a second bullet finds nothing to interrupt")
	await physics_frames(CALL_TICKS + 5)
	check_eq(heard.interrupted, 1, "call_interrupted exactly once")
	check_eq(heard.finished, 0, "an interrupted call never finishes")
	return true


func test_only_bullets_during_a_call_land() -> bool:
	var speaker := _make_speaker()
	var heard := Listener.new(speaker)
	var reported := [0]
	var on_enemy_hit := func(_enemy: Node3D, _hit_info: HitInfo) -> void: reported[0] += 1
	Events.enemy_hit.connect(on_enemy_hit)
	await physics_frames(SETTLE_FRAMES)

	check(not speaker.hurtbox.take_hit(_hit(HitInfo.KIND_BULLET)), "a bullet outside a call is refused")
	check(not speaker.hurtbox.take_hit(_hit(HitInfo.KIND_MELEE)), "a melee hit outside a call is refused")
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	for kind: StringName in [HitInfo.KIND_MELEE, HitInfo.KIND_DASH, HitInfo.KIND_AREA, HitInfo.KIND_CONTACT]:
		check(not speaker.hurtbox.take_hit(_hit(kind)), "a %s hit during the call is refused" % kind)
	check(speaker.is_calling(), "the call goes on after those hits")
	check_eq(heard.interrupted, 0, "nothing but a bullet interrupts")
	check(speaker.hurtbox.take_hit(_hit(HitInfo.KIND_BULLET)), "the bullet still lands afterwards")
	check_eq(reported[0], 0, "a speaker never reports to Events.enemy_hit")
	Events.enemy_hit.disconnect(on_enemy_hit)
	return true


func test_countdown_finishes_once_on_time() -> bool:
	var speaker := _make_speaker()
	var heard := Listener.new(speaker)
	await physics_frames(SETTLE_FRAMES)
	speaker.start_call(CALL_SEC)
	check_near(speaker.call_progress(), 0.0, "progress starts at 0")
	await physics_frames(CALL_TICKS / 2)
	check_near(speaker.call_progress(), 0.5, "half way after half the ticks", 0.01)
	await physics_frames(CALL_TICKS / 2 - 1)
	check(speaker.is_calling(), "still calling one tick before the end")
	check_eq(heard.finished, 0, "not finished one tick before the end")
	check(speaker.call_progress() > 0.95, "progress is close to 1, got %s" % speaker.call_progress())
	await physics_frames(1)
	check_eq(heard.finished, 1, "call_finished after exactly %d ticks" % CALL_TICKS)
	check(not speaker.is_calling(), "the call is over")
	check_near(speaker.call_progress(), 0.0, "no progress after the end")
	check(not speaker.hurtbox.take_hit(_hit(HitInfo.KIND_BULLET)), "too late: a bullet after the end is refused")
	await physics_frames(CALL_TICKS + 5)
	check_eq(heard.finished, 1, "call_finished exactly once")
	check_eq(heard.interrupted, 0, "never interrupted")
	return true


func test_cancel_is_silent() -> bool:
	var speaker := _make_speaker()
	var heard := Listener.new(speaker)
	await physics_frames(SETTLE_FRAMES)
	speaker.cancel_call()
	check(not speaker.is_calling(), "cancelling a quiet speaker does nothing")
	speaker.start_call(CALL_SEC)
	await physics_frames(10)
	speaker.cancel_call()
	check(not speaker.is_calling(), "the call is cancelled")
	check_near(speaker.call_progress(), 0.0, "no progress after the cancel")
	check(not speaker.hurtbox.take_hit(_hit(HitInfo.KIND_BULLET)), "a bullet after the cancel is refused")
	await physics_frames(CALL_TICKS + 5)
	check_eq(heard.finished, 0, "a cancelled call never finishes")
	check_eq(heard.interrupted, 0, "a cancelled call is not reported as interrupted")
	return true


func test_speaker_can_call_again() -> bool:
	var speaker := _make_speaker()
	var heard := Listener.new(speaker)
	await physics_frames(SETTLE_FRAMES)
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	speaker.hurtbox.take_hit(_hit(HitInfo.KIND_BULLET))
	speaker.start_call(CALL_SEC)
	check(speaker.is_calling(), "a silenced speaker can call again")
	await physics_frames(10)
	# Starting over during a call: the countdown begins again, without signals.
	speaker.start_call(CALL_SEC)
	check_near(speaker.call_progress(), 0.0, "a new start resets the countdown")
	await physics_frames(CALL_TICKS - 1)
	check_eq(heard.finished, 0, "the restarted call runs its full time")
	await physics_frames(1)
	check_eq(heard.finished, 1, "the restarted call finishes once")
	check_eq(heard.interrupted, 1, "only the first call was interrupted")

	speaker.start_call(0.0)
	check_eq(heard.finished, 1, "a zero-length call does not finish inside start_call")
	await physics_frames(1)
	check_eq(heard.finished, 2, "a zero-length call finishes on the next tick")
	return true


func test_pause_stops_the_countdown() -> bool:
	var speaker := _make_speaker()
	var heard := Listener.new(speaker)
	await physics_frames(SETTLE_FRAMES)
	speaker.start_call(CALL_SEC)
	await physics_frames(10)
	var before := speaker.call_progress()
	tree.paused = true
	await physics_frames(CALL_TICKS)
	var during := speaker.call_progress()
	var finished_in_pause := heard.finished
	tree.paused = false
	check_near(during, before, "the countdown stands still while the tree is paused")
	check_eq(finished_in_pause, 0, "nothing finishes during the pause")
	await physics_frames(CALL_TICKS - 10)
	check_eq(heard.finished, 1, "the call ends after the rest of its time")
	return true


func test_real_gun_silences_a_speaker_on_a_wall() -> bool:
	var speaker := _make_speaker()
	_make_wall_behind(Vector3.ZERO)
	var heard := Listener.new(speaker)
	var loadout := _make_loadout(Vector3(0.0, 0.0, -6.0), Vector3.BACK)
	await physics_frames(SETTLE_FRAMES)
	var gun := loadout.gun
	var ends: Array[Vector3] = []
	gun.fired.connect(func(_from: Vector3, to: Vector3) -> void: ends.append(to))

	# Quiet speaker: the round is spent and stops on it, nothing else happens.
	check(gun.try_fire(), "shot at the quiet speaker")
	check_eq(heard.interrupted, 0, "a quiet speaker ignores the bullet")
	check_eq(ends.size(), 1, "fired emitted")
	if ends.size() == 1:
		check(ends[0].z < -0.5, "the round stops on the speaker, before the wall, got %s" % ends[0])
	await seconds(GUN_WAIT)

	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	check(gun.try_fire(), "shot at the calling speaker")
	check_eq(heard.interrupted, 1, "the ray finds the speaker and silences it")
	check(not speaker.is_calling(), "the call is over")
	check_eq(gun.ammo, 4, "two rounds spent, none returned")
	await seconds(GUN_WAIT)

	# Along the wall, from a player hugging it.
	_aim.position = Vector3(-4.0, 0.0, -0.4)
	_aim.direction = Vector3.RIGHT
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	check(gun.try_fire(), "shot along the wall")
	check_eq(heard.interrupted, 2, "a shot along the wall silences it too")
	await seconds(GUN_WAIT)

	# Standing inside the speaker's own space: the muzzle is within the hurtbox.
	_aim.position = Vector3(0.0, 0.0, -0.4)
	_aim.direction = Vector3.BACK
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	check(gun.try_fire(), "point-blank shot")
	check_eq(heard.interrupted, 3, "a point-blank shot silences it too")
	check_eq(heard.finished, 0, "no call ran out")
	return true


func test_bullet_does_not_pass_through_the_speaker() -> bool:
	var speaker := _make_speaker()
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = Vector3(0.0, 0.0, 3.0)
	add_node(dummy)
	var loadout := _make_loadout(Vector3(0.0, 0.0, -6.0), Vector3.BACK)
	await physics_frames(SETTLE_FRAMES)
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	check(loadout.gun.try_fire(), "shot fired")
	check(not speaker.is_calling(), "the speaker is silenced")
	check_near(dummy.health.hp, 10.0, "the round stopped on the speaker")
	return true


func test_real_melee_gets_no_hits_from_a_speaker() -> bool:
	var speaker := _make_speaker()
	var heard := Listener.new(speaker)
	# One metre from the hurtbox centre, facing it: well inside melee/range.
	var loadout := _make_loadout(Vector3(0.0, 0.0, -1.4), Vector3.BACK)
	await physics_frames(SETTLE_FRAMES)
	var gun := loadout.gun
	_aim.direction = Vector3.FORWARD
	for i in 3:
		gun.try_fire()
		await seconds(GUN_WAIT)
	_aim.direction = Vector3.BACK
	check_eq(gun.ammo, 3, "three rounds spent into the room")
	var results: Array[Vector2i] = []
	var landed := [0]
	loadout.melee.swing_resolved.connect(func(hits: int, kills: int) -> void: results.append(Vector2i(hits, kills)))
	loadout.melee.hit_landed.connect(func(_hurtbox: Hurtbox, _hit_info: HitInfo) -> void: landed[0] += 1)

	check(loadout.melee.try_swing(), "swing at the quiet speaker")
	await physics_frames(SWING_FRAMES)
	await seconds(MELEE_WAIT)
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	check(loadout.melee.try_swing(), "swing at the calling speaker")
	await physics_frames(SWING_FRAMES)

	check_eq(results, [Vector2i.ZERO, Vector2i.ZERO] as Array[Vector2i], "both swings resolve with no hits")
	check_eq(landed[0], 0, "hit_landed never fires for a speaker")
	check_eq(gun.ammo, 3, "the speaker feeds no ammo")
	check(speaker.is_calling(), "a swing does not interrupt the call")
	check_eq(heard.interrupted, 0, "no interruption from melee")
	return true
