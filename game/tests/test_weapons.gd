extends TestCase

const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

## Longer than gun/cooldown (0.18) and melee/cooldown (0.35) defaults.
const GUN_WAIT := 0.25
const MELEE_WAIT := 0.45
## Longer than melee/windup: the swing has landed.
const SWING_FRAMES := 6
const SETTLE_FRAMES := 3
const AWAY := Vector3.RIGHT


class AimStub:
	extends Node3D

	var direction: Vector3 = Vector3.FORWARD

	func get_aim_direction() -> Vector3:
		return direction


var _aim: AimStub


## Loadout under a stub player standing at the origin and aiming at -Z.
func _make_loadout() -> Loadout:
	_aim = AimStub.new()
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	_aim.add_child(loadout)
	add_node(_aim)
	return loadout


func _make_dummy(at: Vector3, respawn: bool = false) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = respawn
	dummy.position = at
	add_node(dummy)
	return dummy


func _make_wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = at
	add_node(wall)
	return wall


## Fires `shots` rounds into empty space and leaves the gun ready to fire again.
func _spend(gun: Gun, shots: int) -> void:
	var aimed := _aim.direction
	_aim.direction = AWAY
	for i in shots:
		gun.try_fire()
		await seconds(GUN_WAIT)
	_aim.direction = aimed


func test_loadout_takes_aim_from_parent() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	check(loadout.aimer == _aim, "nearest parent with get_aim_direction() becomes the aimer")
	_aim.direction = Vector3(3.0, 5.0, 0.0)
	check(loadout.gun.aim_direction().is_equal_approx(Vector3.RIGHT), "aim is flattened and normalized")
	check_near(loadout.gun.attack_origin().y, 1.0, "attacks start 1 m above the floor")
	return true


func test_loadout_without_aimer_uses_own_forward() -> bool:
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	loadout.rotation.y = PI * 0.5
	add_node(loadout)
	await physics_frames(SETTLE_FRAMES)
	var ends: Array[Vector3] = []
	loadout.gun.fired.connect(func(_from: Vector3, to: Vector3) -> void: ends.append(to))
	check(loadout.aimer == null, "no aimer found")
	check(loadout.gun.try_fire(), "fires without an aimer")
	check_eq(ends.size(), 1, "fired emitted")
	if ends.size() == 1:
		check_near(ends[0].x, -30.0, "shot goes along the loadout's own -Z", 0.01)
		check_near(ends[0].z, 0.0, "shot stays on the rotated axis", 0.01)
	return true


func test_shot_spends_ammo_and_damages_target_on_line() -> bool:
	var loadout := _make_loadout()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -5.0))
	await physics_frames(SETTLE_FRAMES)
	var gun := loadout.gun
	var ends: Array[Vector3] = []
	var bus: Array[Vector2i] = []
	var on_bus := func(current: int, maximum: int) -> void: bus.append(Vector2i(current, maximum))
	gun.fired.connect(func(_from: Vector3, to: Vector3) -> void: ends.append(to))
	Events.ammo_changed.connect(on_bus)

	check_eq(gun.ammo, 6, "gun starts full")
	check(gun.try_fire(), "shot fired")
	check_eq(gun.ammo, 5, "one round spent")
	check_near(dummy.health.hp, 7.0, "target on the line took gun/damage")
	check_eq(ends.size(), 1, "fired emitted once")
	if ends.size() == 1:
		check_near(ends[0].z, -4.6, "ray stops at the hurtbox surface", 0.05)
	check_eq(bus, [Vector2i(5, 6)] as Array[Vector2i], "Events.ammo_changed mirrors the gun")
	Events.ammo_changed.disconnect(on_bus)
	return true


func test_empty_gun_dry_fires_without_damage() -> bool:
	var loadout := _make_loadout()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -5.0))
	await physics_frames(SETTLE_FRAMES)
	var gun := loadout.gun
	var dry := [0]
	var shots := [0]
	gun.dry_fired.connect(func() -> void: dry[0] += 1)
	await _spend(gun, 6)
	gun.fired.connect(func(_from: Vector3, _to: Vector3) -> void: shots[0] += 1)

	check_eq(gun.ammo, 0, "magazine is empty after 6 shots")
	check_near(dummy.health.hp, 10.0, "shots fired away did not touch the target")
	check(not gun.try_fire(), "no shot with zero ammo")
	check_eq(dry[0], 1, "dry_fired emitted")
	check_eq(shots[0], 0, "fired not emitted")
	check_eq(gun.ammo, 0, "ammo stays at zero")
	check_near(dummy.health.hp, 10.0, "empty gun deals no damage")
	return true


func test_ammo_does_not_regenerate_over_time() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 4)
	check_eq(loadout.gun.ammo, 2, "4 rounds spent")
	await seconds(3.0)
	check_eq(loadout.gun.ammo, 2, "no passive regeneration")
	return true


func test_wall_blocks_shot() -> bool:
	var loadout := _make_loadout()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -5.0))
	_make_wall(Vector3(0.0, 1.0, -2.5), Vector3(4.0, 3.0, 0.5))
	await physics_frames(SETTLE_FRAMES)
	var ends: Array[Vector3] = []
	loadout.gun.fired.connect(func(_from: Vector3, to: Vector3) -> void: ends.append(to))

	check(loadout.gun.try_fire(), "shot fired at the wall")
	check_eq(loadout.gun.ammo, 5, "the round is still spent")
	check_near(dummy.health.hp, 10.0, "enemy behind the wall is not damaged")
	check_eq(ends.size(), 1, "fired emitted")
	if ends.size() == 1:
		check_near(ends[0].z, -2.25, "ray stops at the wall face", 0.05)
	return true


func test_melee_hits_only_inside_arc_and_range() -> bool:
	var loadout := _make_loadout()
	var front := _make_dummy(Vector3(0.0, 0.0, -1.5))
	var behind := _make_dummy(Vector3(0.0, 0.0, 1.5))
	var side := _make_dummy(Vector3(1.5, 0.0, 0.0))
	var far := _make_dummy(Vector3(0.0, 0.0, -6.0))
	await physics_frames(SETTLE_FRAMES)
	var landed: Array[Hurtbox] = []
	var kinds: Array[StringName] = []
	loadout.melee.hit_landed.connect(func(hurtbox: Hurtbox, hit: HitInfo) -> void:
		landed.append(hurtbox)
		kinds.append(hit.kind)
	)

	check(loadout.melee.try_swing(), "swing started")
	check_near(front.health.hp, 10.0, "nothing lands before the windup ends")
	await physics_frames(SWING_FRAMES)
	check_near(front.health.hp, 8.0, "target in the arc took melee/damage")
	check_near(behind.health.hp, 10.0, "target behind is not hit")
	check_near(side.health.hp, 10.0, "target at 90 degrees is outside the 110 degree arc")
	check_near(far.health.hp, 10.0, "target beyond melee/range is not hit")
	check_eq(landed, [front.hurtbox] as Array[Hurtbox], "hit_landed once, for the target in the arc")
	check_eq(kinds, [HitInfo.KIND_MELEE] as Array[StringName], "hit is a melee hit")
	return true


func test_melee_hits_each_target_once_per_swing() -> bool:
	var loadout := _make_loadout()
	var left := _make_dummy(Vector3(-0.6, 0.0, -1.4))
	var right := _make_dummy(Vector3(0.6, 0.0, -1.4))
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 4)

	loadout.melee.try_swing()
	await physics_frames(SWING_FRAMES)
	check_near(left.health.hp, 8.0, "left target hit once")
	check_near(right.health.hp, 8.0, "right target hit once")
	check_eq(loadout.gun.ammo, 4, "one round back per enemy hit")
	return true


func test_melee_hit_restores_ammo_up_to_max() -> bool:
	var loadout := _make_loadout()
	_make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	var gun := loadout.gun

	loadout.melee.try_swing()
	await seconds(MELEE_WAIT)
	check_eq(gun.ammo, 6, "a hit with a full magazine does not exceed the maximum")
	check_eq(gun.add_ammo(99), 0, "add_ammo is capped too")

	await _spend(gun, 3)
	check_eq(gun.ammo, 3, "3 rounds spent")
	loadout.melee.try_swing()
	await physics_frames(SWING_FRAMES)
	check_eq(gun.ammo, 4, "a landed melee hit returns gun/ammo_per_melee_hit")
	return true


func test_melee_miss_restores_nothing() -> bool:
	var loadout := _make_loadout()
	var behind := _make_dummy(Vector3(0.0, 0.0, 1.5))
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 3)

	loadout.melee.try_swing()
	await physics_frames(SWING_FRAMES)
	check_near(behind.health.hp, 10.0, "swing missed")
	check_eq(loadout.gun.ammo, 3, "a miss gives no ammo")
	return true


func test_melee_kill_gives_bonus_ammo() -> bool:
	var loadout := _make_loadout()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	dummy.health.apply_hit(HitInfo.make(9.0, HitInfo.KIND_CONTACT))
	await _spend(loadout.gun, 4)
	check_eq(loadout.gun.ammo, 2, "4 rounds spent")

	loadout.melee.try_swing()
	await physics_frames(SWING_FRAMES)
	check(not is_instance_valid(dummy) or dummy.health.is_dead(), "the swing killed the target")
	check_eq(loadout.gun.ammo, 4, "hit round plus gun/ammo_per_melee_kill bonus")
	return true


func test_invulnerable_target_gives_no_ammo() -> bool:
	var loadout := _make_loadout()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	dummy.health.invulnerable = true
	await _spend(loadout.gun, 2)

	loadout.melee.try_swing()
	await physics_frames(SWING_FRAMES)
	check_eq(loadout.gun.ammo, 4, "a blocked hit is not a landed hit")
	return true


func test_gun_cooldown() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	var gun := loadout.gun
	check(gun.try_fire(), "first shot")
	check(not gun.try_fire(), "second shot inside the cooldown is refused")
	await seconds(0.1)
	check(not gun.try_fire(), "still cooling down at 0.1 s")
	check_eq(gun.ammo, 5, "refused shots spend nothing")
	await seconds(0.15)
	check(gun.try_fire(), "fires again after gun/cooldown")
	check_eq(gun.ammo, 4, "second round spent")
	return true


func test_melee_cooldown() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	var swings := [0]
	loadout.melee.swing_started.connect(func() -> void: swings[0] += 1)
	check(loadout.melee.try_swing(), "first swing")
	check(not loadout.melee.try_swing(), "second swing inside the cooldown is refused")
	await seconds(0.2)
	check(not loadout.melee.try_swing(), "still cooling down at 0.2 s")
	await seconds(0.25)
	check(loadout.melee.try_swing(), "swings again after melee/cooldown")
	check_eq(swings[0], 2, "swing_started once per swing")
	return true


func test_melee_press_is_buffered_briefly() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	var melee := loadout.melee
	var swings := [0]
	melee.swing_started.connect(func() -> void: swings[0] += 1)

	melee.try_swing()
	await seconds(0.1)
	melee.press()
	await seconds(0.35)
	check_eq(swings[0], 1, "a press 0.25 s before the cooldown ends is dropped")

	check(melee.try_swing(), "second swing")
	await seconds(0.3)
	melee.press()
	await seconds(0.15)
	check_eq(swings[0], 3, "a press 0.05 s before the cooldown ends is kept and swings")
	return true


func test_disabled_loadout_ignores_input() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	var swings := [0]
	loadout.melee.swing_started.connect(func() -> void: swings[0] += 1)

	loadout.enabled = false
	Input.action_press(&"shoot")
	Input.action_press(&"melee")
	await physics_frames(SETTLE_FRAMES)
	Input.action_release(&"shoot")
	Input.action_release(&"melee")
	await physics_frames(SETTLE_FRAMES)
	check_eq(loadout.gun.ammo, 6, "disabled gun ignores the shoot action")
	check_eq(swings[0], 0, "disabled melee ignores the melee action")

	loadout.enabled = true
	Input.action_press(&"shoot")
	Input.action_press(&"melee")
	await physics_frames(SETTLE_FRAMES)
	Input.action_release(&"shoot")
	Input.action_release(&"melee")
	check_eq(loadout.gun.ammo, 5, "enabled gun fires on the shoot action")
	check_eq(swings[0], 1, "enabled melee swings on the melee action")
	return true


func test_melee_does_not_reach_through_walls() -> bool:
	var loadout := _make_loadout()
	var covered := _make_dummy(Vector3(0.0, 0.0, -1.8))
	var open := _make_dummy(Vector3(1.2, 0.0, -1.2))
	# Thin wall between the player and `covered` only.
	_make_wall(Vector3(-0.5, 1.0, -0.9), Vector3(1.6, 3.0, 0.2))
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 3)

	loadout.melee.try_swing()
	await physics_frames(SWING_FRAMES)
	check_near(covered.health.hp, 10.0, "target behind a wall is not hit")
	check_near(open.health.hp, 8.0, "target in the open is hit by the same swing")
	check_eq(loadout.gun.ammo, 4, "only the landed hit returns a round")
	return true


func test_shot_is_reported_to_events() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	var shots: Array[Vector3] = []
	var on_shot := func(from: Vector3, to: Vector3) -> void:
		shots.append(from)
		shots.append(to)
	Events.player_shot.connect(on_shot)
	loadout.gun.try_fire()
	check_eq(shots.size(), 2, "Events.player_shot emitted once per shot")
	if shots.size() == 2:
		check(shots[0].is_equal_approx(Vector3(0.0, 1.0, 0.0)), "from is the muzzle")
		check(shots[1].is_equal_approx(Vector3(0.0, 1.0, -30.0)), "to is the end of the ray")
	await seconds(GUN_WAIT)
	await _spend(loadout.gun, 5)
	check_eq(loadout.gun.ammo, 0, "magazine emptied")
	shots.clear()
	loadout.gun.try_fire()
	check_eq(shots.size(), 0, "a dry click is not a shot")
	Events.player_shot.disconnect(on_shot)
	return true


func test_tuning_keys_are_registered_at_start() -> bool:
	_make_loadout()
	await physics_frames(1)
	for key: StringName in MeleeWeapon.TUNING:
		check(Tuning.has_key(key), "melee key `%s` is registered before the first swing" % key)
	for key: StringName in Gun.TUNING:
		check(Tuning.has_key(key), "gun key `%s` is registered before the first shot" % key)
	return true


func test_swing_and_dry_click_are_reported_for_sound() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	var heard: Array[StringName] = []
	var on_swing := func() -> void: heard.append(&"swing")
	var on_dry := func() -> void: heard.append(&"dry")
	Events.player_swung.connect(on_swing)
	Events.player_dry_fired.connect(on_dry)
	loadout.melee.try_swing()
	loadout.melee.try_swing()
	check_eq(heard, [&"swing"] as Array[StringName], "Events.player_swung once per started swing")
	await _spend(loadout.gun, 6)
	loadout.gun.try_fire()
	check_eq(heard, [&"swing", &"dry"] as Array[StringName], "Events.player_dry_fired on an empty click")
	Events.player_swung.disconnect(on_swing)
	Events.player_dry_fired.disconnect(on_dry)
	return true


## Owner that can dash and die, like the player.
class DashingStub:
	extends AimStub

	var dashing: bool = false
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		add_child(health)

	func is_dashing() -> bool:
		return dashing


func _make_dashing_loadout() -> Loadout:
	var stub := DashingStub.new()
	_aim = stub
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	stub.add_child(loadout)
	add_node(stub)
	return loadout


func test_attacks_pressed_during_dash_come_out_after_it() -> bool:
	var loadout := _make_dashing_loadout()
	var stub := _aim as DashingStub
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	var swings := [0]
	loadout.melee.swing_started.connect(func() -> void: swings[0] += 1)

	stub.dashing = true
	loadout.melee.press()
	loadout.gun.press()
	check(not loadout.melee.try_swing(), "a direct swing is refused during the dash")
	check(not loadout.gun.try_fire(), "a direct shot is refused during the dash")
	# Longer than both buffers (0.1 s): the press must outlive the whole dash.
	await seconds(0.3)
	check_eq(swings[0], 0, "no swing while the dash is running")
	check_eq(loadout.gun.ammo, 6, "no shot while the dash is running")
	check_near(dummy.health.hp, 10.0, "no damage out of the dash")
	stub.dashing = false
	await physics_frames(2)
	check_eq(swings[0], 1, "the swing pressed during the dash starts right after it")
	check_eq(loadout.gun.ammo, 5, "the shot pressed during the dash comes out right after it")
	return true


func test_disabling_cancels_swing_in_windup() -> bool:
	var loadout := _make_loadout()
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 3)
	var resolved := [0]
	loadout.melee.swing_resolved.connect(func(_hits: int, _kills: int) -> void: resolved[0] += 1)
	check(loadout.melee.try_swing(), "swing started")
	await physics_frames(1)
	loadout.enabled = false
	await physics_frames(SWING_FRAMES)
	check_near(dummy.health.hp, 10.0, "a swing cancelled in its windup deals no damage")
	check_eq(loadout.gun.ammo, 3, "and returns no ammo")
	check_eq(resolved[0], 0, "it never lands")
	loadout.enabled = true
	check(not loadout.melee.try_swing(), "the cancelled swing still spent its cooldown")
	return true


func test_swing_of_dead_owner_deals_no_damage() -> bool:
	var loadout := _make_dashing_loadout()
	var stub := _aim as DashingStub
	var dummy := _make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	check(loadout.melee.try_swing(), "swing started")
	# Dies in the windup; nobody has disabled the loadout yet.
	stub.health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_CONTACT))
	await physics_frames(SWING_FRAMES)
	check_near(dummy.health.hp, 10.0, "the swing of an owner who died in the windup deals no damage")
	return true


func test_set_ammo_loads_an_exact_count() -> bool:
	var loadout := _make_loadout()
	_make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	var seen: Array[int] = []
	var listen := func(current: int, _maximum: int) -> void: seen.append(current)
	Events.ammo_changed.connect(listen)
	check_eq(loadout.gun.ammo, 6, "control: a full magazine at the start")
	loadout.set_ammo(2)
	check_eq(loadout.gun.ammo, 2, "set_ammo() leaves exactly that many rounds")
	check_eq(seen, [2] as Array[int], "and the change is announced once")
	loadout.melee.try_swing()
	await physics_frames(SWING_FRAMES)
	check_eq(loadout.gun.ammo, 3, "a melee hit then lights the next round")
	loadout.set_ammo(99)
	check_eq(loadout.gun.ammo, 6, "more than the magazine holds is a full magazine")
	loadout.set_ammo(-3)
	check_eq(loadout.gun.ammo, 0, "less than nothing is an empty one")
	check(not loadout.gun.try_fire(), "and an empty gun does not fire")
	Events.ammo_changed.disconnect(listen)
	return true
