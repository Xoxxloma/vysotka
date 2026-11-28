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
## Body radius of the player: as close to a wall as its centre, and its muzzle, gets.
const PLAYER_RADIUS := 0.4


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
	check_eq(speaker.hurtbox.collision_layer, 0, "a quiet speaker is on no layer: bullets do not see it")
	check_eq(speaker.hurtbox.collision_mask, 0, "hurtbox scans nothing")
	check_near(speaker.hurtbox.position.y, WeaponBase.ATTACK_HEIGHT, "hurtbox centre at the attack height")
	check_near(speaker.hurtbox.position.x, 0.0, "hurtbox centred across the speaker")
	var slab := Vector3.ZERO
	for child in speaker.hurtbox.get_children():
		var collider := child as CollisionShape3D
		if collider != null and collider.shape is BoxShape3D:
			slab = (collider.shape as BoxShape3D).size
	check(slab.x >= 0.9, "hurtbox at least 0.45 to each side of the axis, got %s" % slab)
	var front := -speaker.hurtbox.position.z + slab.z * 0.5
	var back := -speaker.hurtbox.position.z - slab.z * 0.5
	check_near(back, 0.0, "the hurtbox starts at the wall", 0.01)
	# The player's body radius is 0.4: its muzzle must never be inside the hurtbox.
	check(front >= 0.25 and front <= PLAYER_RADIUS - 0.03, "the hurtbox is thinner than the player's body, got %s" % front)

	# Nothing but the hurtbox takes part in physics: no body on `world`, nothing to walk into.
	var colliders := speaker.find_children("*", "CollisionObject3D", true, false)
	check_eq(colliders.size(), 1, "the hurtbox is the only collision object")

	speaker.start_call(LONG_CALL_SEC)
	check_eq(speaker.hurtbox.collision_layer, Layers.ENEMY_HURTBOX, "a calling speaker is on the enemy hurtbox layer")
	await physics_frames(2)
	for child in speaker.get_children():
		var part := child as MeshInstance3D
		if part == null or not part.visible:
			continue
		var box := part.transform * part.get_aabb()
		check(box.position.z >= -Loudspeaker.REACH - 0.001, "%s stays within reach of the wall, got %s" % [part.name, box])
		check(box.end.z <= 0.001, "%s does not go into the wall, got %s" % [part.name, box])
	speaker.cancel_call()
	check_eq(speaker.hurtbox.collision_layer, 0, "off the layer again after a cancel")
	speaker.start_call(LONG_CALL_SEC)
	speaker.hurtbox.take_hit(_hit(HitInfo.KIND_BULLET))
	check_eq(speaker.hurtbox.collision_layer, 0, "off the layer again after an interruption")
	speaker.start_call(0.0)
	await physics_frames(2)
	check_eq(speaker.hurtbox.collision_layer, 0, "off the layer again after the call ran out")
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


func _make_dummy(at: Vector3) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	return dummy


func test_real_gun_silences_a_calling_speaker_on_a_wall() -> bool:
	var speaker := _make_speaker()
	_make_wall_behind(Vector3.ZERO)
	var heard := Listener.new(speaker)
	var loadout := _make_loadout(Vector3(0.0, 0.0, -6.0), Vector3.BACK)
	await physics_frames(SETTLE_FRAMES)
	var gun := loadout.gun
	var ends: Array[Vector3] = []
	gun.fired.connect(func(_from: Vector3, to: Vector3) -> void: ends.append(to))

	speaker.start_call(LONG_CALL_SEC)
	check(gun.try_fire(), "shot at the speaker in the very tick its call starts")
	check_eq(heard.interrupted, 1, "the ray finds the speaker and silences it")
	check(not speaker.is_calling(), "the call is over")
	check_eq(gun.ammo, 5, "one round spent, none returned")
	check_eq(ends.size(), 1, "fired emitted")
	if ends.size() == 1:
		check_near(ends[0].z, -Loudspeaker.HURT_DEPTH, "the round stops on the speaker, before the wall", 0.01)
	await seconds(GUN_WAIT)

	# From the side, aimed at the speaker on the wall.
	_aim.position = Vector3(-4.0, 0.0, -1.5)
	_aim.direction = speaker.hurtbox.global_position - _aim.position
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	check(gun.try_fire(), "shot from the side")
	check_eq(heard.interrupted, 2, "a shot from the side silences it too")
	await seconds(GUN_WAIT)

	# Point blank: the player's back cannot be closer, the muzzle is right at the speaker.
	_aim.position = Vector3(0.0, 0.0, -PLAYER_RADIUS)
	_aim.direction = Vector3.BACK
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	check(gun.try_fire(), "point-blank shot at the speaker")
	check_eq(heard.interrupted, 3, "a point-blank shot silences it too")
	check_eq(heard.finished, 0, "no call ran out")
	return true


## QA Q6-1, case A: the player stands with the back to the wall under a silent
## speaker and shoots into the room.
func test_silent_speaker_does_not_swallow_shots_of_a_player_under_it() -> bool:
	var speaker := _make_speaker()
	_make_wall_behind(Vector3.ZERO)
	var heard := Listener.new(speaker)
	var dummy := _make_dummy(Vector3(0.0, 0.0, -6.5))
	var loadout := _make_loadout(Vector3(0.0, 0.0, -0.5), Vector3.FORWARD)
	await physics_frames(SETTLE_FRAMES)
	var flights: Array[float] = []
	loadout.gun.fired.connect(func(from: Vector3, to: Vector3) -> void: flights.append(from.distance_to(to)))
	# Every place the report names: 0.4-0.6 m from the wall, up to 0.3 m off the axis.
	var shots := 0
	for from_wall: float in [PLAYER_RADIUS, 0.5, 0.6]:
		for aside: float in [-0.3, 0.0, 0.3]:
			_aim.position = Vector3(aside, 0.0, -from_wall)
			_aim.direction = dummy.global_position - _aim.position
			loadout.gun.add_ammo(1)
			var hp := dummy.health.hp
			check(loadout.gun.try_fire(), "shot fired %s m from the wall, %s m aside" % [from_wall, aside])
			shots += 1
			check(dummy.health.hp < hp or dummy.health.is_dead(), "the shot reaches the enemy from %s m, %s m aside" % [from_wall, aside])
			dummy.health.reset()
			await seconds(GUN_WAIT)
	check_eq(flights.size(), shots, "every shot left the gun")
	for flight in flights:
		check(flight > 5.0, "the bullet flies into the room, it flew %s m" % flight)
	check_eq(heard.interrupted, 0, "a silent speaker has nothing to interrupt")

	# Into the wall through the silent speaker: the round reaches the wall.
	var ends: Array[Vector3] = []
	loadout.gun.fired.connect(func(_from: Vector3, to: Vector3) -> void: ends.append(to))
	_aim.position = Vector3(0.0, 0.0, -4.0)
	_aim.direction = Vector3.BACK
	loadout.gun.add_ammo(1)
	check(loadout.gun.try_fire(), "shot into the silent speaker")
	if ends.size() == 1:
		check_near(ends[0].z, 0.0, "the round passes the silent speaker and stops on the wall", 0.01)
	return true


## QA Q6-1, case B: an enemy at the wall beyond a silent speaker, the player
## shoots at it along the wall.
func test_silent_speaker_does_not_shield_an_enemy_at_the_wall() -> bool:
	_make_speaker()
	_make_wall_behind(Vector3.ZERO)
	var loadout := _make_loadout(Vector3(-4.0, 0.0, -0.5), Vector3.RIGHT)
	await physics_frames(SETTLE_FRAMES)
	for from_wall: float in [0.45, 0.6]:
		var dummy := _make_dummy(Vector3(1.2, 0.0, -from_wall))
		await physics_frames(SETTLE_FRAMES)
		_aim.direction = dummy.global_position - _aim.position
		loadout.gun.add_ammo(1)
		check(loadout.gun.try_fire(), "shot along the wall")
		check(dummy.health.hp < 10.0, "the shot reaches the enemy %s m from the wall" % from_wall)
		dummy.queue_free()
		await seconds(GUN_WAIT)
	return true


## QA Q6-1, case C: the player stands under the calling speaker and shoots away
## from it. The muzzle is outside the hurtbox, so the shot is an ordinary one.
func test_shot_fired_away_from_a_calling_speaker_does_not_stop_it() -> bool:
	var speaker := _make_speaker()
	_make_wall_behind(Vector3.ZERO)
	var heard := Listener.new(speaker)
	var dummy := _make_dummy(Vector3(0.0, 0.0, -6.5))
	var loadout := _make_loadout(Vector3(0.0, 0.0, -0.5), Vector3.FORWARD)
	await physics_frames(SETTLE_FRAMES)
	speaker.start_call(LONG_CALL_SEC)
	await physics_frames(3)
	for from_wall: float in [PLAYER_RADIUS, 0.5, 0.6]:
		for aside: float in [-0.3, 0.0, 0.3]:
			_aim.position = Vector3(aside, 0.0, -from_wall)
			_aim.direction = dummy.global_position - _aim.position
			loadout.gun.add_ammo(1)
			var hp := dummy.health.hp
			check(loadout.gun.try_fire(), "shot fired %s m from the wall, %s m aside" % [from_wall, aside])
			check(dummy.health.hp < hp or dummy.health.is_dead(), "the shot reaches the enemy from %s m, %s m aside" % [from_wall, aside])
			dummy.health.reset()
			await seconds(GUN_WAIT)
	# Along the wall, past the speaker, at an enemy on its other side.
	var beyond := _make_dummy(Vector3(1.2, 0.0, -0.5))
	await physics_frames(SETTLE_FRAMES)
	_aim.position = Vector3(-4.0, 0.0, -0.5)
	_aim.direction = Vector3.RIGHT
	loadout.gun.add_ammo(1)
	check(loadout.gun.try_fire(), "shot along the wall past the calling speaker")
	check(beyond.health.hp < 10.0, "it reaches the enemy beyond the speaker")
	check(speaker.is_calling(), "the call goes on: nobody shot at the speaker")
	check_eq(heard.interrupted, 0, "no interruption")
	return true


func test_bullet_does_not_pass_through_the_speaker() -> bool:
	var speaker := _make_speaker()
	var dummy := _make_dummy(Vector3(0.0, 0.0, 3.0))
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
