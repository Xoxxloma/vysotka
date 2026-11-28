## Weapon-side behaviour of the implant keys. Implants are Tuning modifiers, so
## every test adds its modifiers under the `test` source and removes them at the end.
extends TestCase

const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

const SOURCE := &"test"
const GUN_WAIT := 0.25
const MELEE_WAIT := 0.45
const SWING_FRAMES := 6
const SETTLE_FRAMES := 3
const OWNER_HP := 6.0
const AWAY := Vector3.RIGHT


## Stand-in for the player: aims, and has the Health the heal implant looks for.
class OwnerStub:
	extends Node3D

	var direction: Vector3 = Vector3.FORWARD
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = OWNER_HP
		add_child(health)

	func get_aim_direction() -> Vector3:
		return direction


var _owner: OwnerStub


func _make_loadout() -> Loadout:
	_owner = OwnerStub.new()
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	_owner.add_child(loadout)
	add_node(_owner)
	return loadout


## A dummy with `hp` hit points left; it is removed when killed.
func _make_dummy(at: Vector3, hp: float = 10.0) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	if hp < 10.0:
		dummy.health.apply_hit(HitInfo.make(10.0 - hp, HitInfo.KIND_CONTACT))
	return dummy


func _make_wall(at: Vector3, size: Vector3) -> void:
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


func _spend(gun: Gun, shots: int) -> void:
	var aimed := _owner.direction
	_owner.direction = AWAY
	for i in shots:
		gun.try_fire()
		await seconds(GUN_WAIT)
	_owner.direction = aimed


func _swing(loadout: Loadout) -> void:
	loadout.melee.try_swing()
	await seconds(MELEE_WAIT)


func _mod(key: StringName, op: Tuning.Op, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, op, value)


func _dash_hit(amount: float) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_DASH, _owner, Vector3.FORWARD, 0.0)


func test_implant_keys_are_off_by_default() -> bool:
	var loadout := _make_loadout()
	var weak := _make_dummy(Vector3(0.0, 0.0, -3.0), 1.0)
	var behind := _make_dummy(Vector3(0.0, 0.0, -6.0))
	await physics_frames(SETTLE_FRAMES)
	for key: StringName in [
		&"gun/ammo_per_gun_kill", &"gun/pierce", &"gun/last_round_mult", &"gun/empty_refill_mult",
		&"melee/multi_hit_bonus", &"melee/kills_per_heal",
	]:
		check(Tuning.has_key(key), "`%s` is registered at start" % key)
	check(loadout.gun.try_fire(), "shot fired")
	await frames(2)
	check(not is_instance_valid(weak), "the shot killed the weak dummy")
	check_eq(loadout.gun.ammo, 5, "a gun kill returns nothing without the implant")
	check_near(behind.health.hp, 10.0, "the round does not pierce without the implant")
	return true


func test_gun_kill_returns_ammo() -> bool:
	_mod(&"gun/ammo_per_gun_kill", Tuning.Op.ADD, 1.0)
	var loadout := _make_loadout()
	_make_dummy(Vector3(0.0, 0.0, -3.0), 1.0)
	var tough := _make_dummy(Vector3(0.0, 0.0, -6.0))
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 2)
	check(loadout.gun.try_fire(), "killing shot")
	check_eq(loadout.gun.ammo, 4, "the round spent on a kill comes back")
	await seconds(GUN_WAIT)
	check(loadout.gun.try_fire(), "wounding shot")
	check_near(tough.health.hp, 7.0, "the next dummy was only wounded")
	check_eq(loadout.gun.ammo, 3, "a shot that does not kill returns nothing")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_pierce_passes_through_one_enemy() -> bool:
	_mod(&"gun/pierce", Tuning.Op.ADD, 1.0)
	var loadout := _make_loadout()
	var first := _make_dummy(Vector3(0.0, 0.0, -3.0))
	var second := _make_dummy(Vector3(0.0, 0.0, -5.0))
	var third := _make_dummy(Vector3(0.0, 0.0, -7.0))
	await physics_frames(SETTLE_FRAMES)
	var ends: Array[Vector3] = []
	loadout.gun.fired.connect(func(_from: Vector3, to: Vector3) -> void: ends.append(to))
	check(loadout.gun.try_fire(), "shot fired")
	check_near(first.health.hp, 7.0, "the first enemy is hit")
	check_near(second.health.hp, 7.0, "the round pierces into the second enemy")
	check_near(third.health.hp, 10.0, "pierce 1 stops at the second enemy")
	check_eq(loadout.gun.ammo, 5, "piercing costs one round")
	check_eq(ends.size(), 1, "fired once")
	if ends.size() == 1:
		check_near(ends[0].z, -4.6, "the tracer ends at the last enemy hit", 0.05)
	Tuning.remove_modifiers(SOURCE)
	return true


func test_pierce_runs_to_the_end_and_stops_at_walls() -> bool:
	_mod(&"gun/pierce", Tuning.Op.ADD, 1.0)
	var loadout := _make_loadout()
	var alone := _make_dummy(Vector3(0.0, 0.0, -3.0))
	var near_wall := _make_dummy(Vector3(-3.0, 0.0, 0.0))
	var covered := _make_dummy(Vector3(-7.0, 0.0, 0.0))
	_make_wall(Vector3(-5.0, 1.0, 0.0), Vector3(0.5, 3.0, 4.0))
	await physics_frames(SETTLE_FRAMES)
	var ends: Array[Vector3] = []
	loadout.gun.fired.connect(func(_from: Vector3, to: Vector3) -> void: ends.append(to))

	loadout.gun.try_fire()
	check_near(alone.health.hp, 7.0, "the only enemy on the line is hit")
	await seconds(GUN_WAIT)
	_owner.direction = Vector3.LEFT
	loadout.gun.try_fire()
	check_near(near_wall.health.hp, 7.0, "the enemy before the wall is hit")
	check_near(covered.health.hp, 10.0, "a piercing round still stops at the wall")
	check_eq(ends.size(), 2, "two shots")
	if ends.size() == 2:
		check_near(ends[0].z, -30.0, "past a single enemy the tracer runs to the end of the range", 0.05)
		check_near(ends[1].x, -4.75, "the tracer ends at the wall", 0.05)
	Tuning.remove_modifiers(SOURCE)
	return true


func test_last_round_deals_multiplied_damage() -> bool:
	_mod(&"gun/last_round_mult", Tuning.Op.SET, 3.0)
	var loadout := _make_loadout()
	var early := _make_dummy(Vector3(-5.0, 0.0, 0.0))
	var last := _make_dummy(Vector3(0.0, 0.0, -5.0))
	await physics_frames(SETTLE_FRAMES)
	_owner.direction = Vector3.LEFT
	loadout.gun.try_fire()
	check_near(early.health.hp, 7.0, "a round that leaves ammo in the magazine deals normal damage")
	await seconds(GUN_WAIT)
	_owner.direction = Vector3.FORWARD
	await _spend(loadout.gun, 4)
	check_eq(loadout.gun.ammo, 1, "one round left")
	loadout.gun.try_fire()
	check_eq(loadout.gun.ammo, 0, "magazine is empty after it")
	check_near(last.health.hp, 1.0, "the last round deals gun/damage x gun/last_round_mult")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_empty_magazine_doubles_melee_refill() -> bool:
	_mod(&"gun/empty_refill_mult", Tuning.Op.SET, 2.0)
	var loadout := _make_loadout()
	_make_dummy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 6)
	check_eq(loadout.gun.ammo, 0, "magazine is empty")
	await _swing(loadout)
	check_eq(loadout.gun.ammo, 2, "a hit with an empty magazine returns twice the rounds")
	await _swing(loadout)
	check_eq(loadout.gun.ammo, 3, "with rounds in the magazine the refill is normal again")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_wide_swing_gives_bonus_once() -> bool:
	_mod(&"melee/multi_hit_bonus", Tuning.Op.ADD, 1.0)
	var loadout := _make_loadout()
	_make_dummy(Vector3(-0.6, 0.0, -1.4))
	_make_dummy(Vector3(0.6, 0.0, -1.4))
	_make_dummy(Vector3(0.0, 0.0, 1.5))
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 5)
	check_eq(loadout.gun.ammo, 1, "5 rounds spent")
	await _swing(loadout)
	check_eq(loadout.gun.ammo, 4, "two enemies hit: 2 rounds plus the bonus, once")
	await _spend(loadout.gun, 2)
	_owner.direction = Vector3.BACK
	await _swing(loadout)
	check_eq(loadout.gun.ammo, 3, "one enemy hit: no bonus")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_every_third_melee_kill_heals_owner() -> bool:
	_mod(&"melee/kills_per_heal", Tuning.Op.SET, 3.0)
	var loadout := _make_loadout()
	_make_dummy(Vector3(-0.6, 0.0, -1.4), 1.0)
	_make_dummy(Vector3(0.6, 0.0, -1.4), 1.0)
	_make_dummy(Vector3(0.0, 0.0, 1.5), 1.0)
	_make_dummy(Vector3(1.5, 0.0, 0.0), 10.0)
	await physics_frames(SETTLE_FRAMES)
	_owner.health.apply_hit(HitInfo.make(3.0, HitInfo.KIND_CONTACT))
	await _swing(loadout)
	check_near(_owner.health.hp, 3.0, "two kills: no heal yet")
	_owner.direction = Vector3.RIGHT
	await _swing(loadout)
	check_near(_owner.health.hp, 3.0, "a hit that does not kill does not count")
	_owner.direction = Vector3.BACK
	await _swing(loadout)
	check_near(_owner.health.hp, 4.0, "the third kill heals 1 hp")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_heal_counter_runs_at_full_health() -> bool:
	_mod(&"melee/kills_per_heal", Tuning.Op.SET, 3.0)
	var loadout := _make_loadout()
	_make_dummy(Vector3(-0.9, 0.0, -1.3), 1.0)
	_make_dummy(Vector3(0.0, 0.0, -1.6), 1.0)
	_make_dummy(Vector3(0.9, 0.0, -1.3), 1.0)
	_make_dummy(Vector3(-0.6, 0.0, 1.4), 1.0)
	_make_dummy(Vector3(0.6, 0.0, 1.4), 1.0)
	await physics_frames(SETTLE_FRAMES)
	await _swing(loadout)
	check_near(_owner.health.hp, OWNER_HP, "three kills at full health: the heal is lost")
	_owner.health.apply_hit(HitInfo.make(2.0, HitInfo.KIND_CONTACT))
	_owner.direction = Vector3.BACK
	await _swing(loadout)
	check_near(_owner.health.hp, OWNER_HP - 2.0, "the count started over: two more kills do not heal")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_dash_hit_refills_like_melee() -> bool:
	_mod(&"gun/empty_refill_mult", Tuning.Op.SET, 2.0)
	var loadout := _make_loadout()
	var tough := _make_dummy(Vector3(0.0, 0.0, -3.0))
	# Not on the +X line that _spend() empties the magazine along.
	var weak := _make_dummy(Vector3(-3.0, 0.0, 0.0), 2.0)
	await physics_frames(SETTLE_FRAMES)
	await _spend(loadout.gun, 6)
	tough.hurtbox.take_hit(_dash_hit(2.0))
	check_eq(loadout.gun.ammo, 2, "a dash hit on an empty magazine returns the doubled melee round")
	tough.hurtbox.take_hit(HitInfo.make(2.0, HitInfo.KIND_DASH, null, Vector3.FORWARD, 0.0))
	check_eq(loadout.gun.ammo, 2, "a dash hit from somebody else returns nothing")
	tough.hurtbox.take_hit(HitInfo.make(2.0, HitInfo.KIND_BULLET, _owner, Vector3.FORWARD, 0.0))
	check_eq(loadout.gun.ammo, 2, "a bullet is not a melee hit")
	weak.hurtbox.take_hit(_dash_hit(2.0))
	check_eq(loadout.gun.ammo, 4, "a dash kill returns the hit round plus the kill bonus")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_dash_kills_count_towards_heal() -> bool:
	_mod(&"melee/kills_per_heal", Tuning.Op.SET, 2.0)
	_make_loadout()
	var first := _make_dummy(Vector3(0.0, 0.0, -3.0), 1.0)
	var second := _make_dummy(Vector3(-3.0, 0.0, 0.0), 1.0)
	await physics_frames(SETTLE_FRAMES)
	_owner.health.apply_hit(HitInfo.make(3.0, HitInfo.KIND_CONTACT))
	first.hurtbox.take_hit(_dash_hit(2.0))
	check_near(_owner.health.hp, 3.0, "one dash kill: no heal yet")
	second.hurtbox.take_hit(_dash_hit(2.0))
	check_near(_owner.health.hp, 4.0, "the second dash kill heals")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_bigger_magazine_grows_without_adding_rounds() -> bool:
	var loadout := _make_loadout()
	await physics_frames(SETTLE_FRAMES)
	var gun := loadout.gun
	var seen: Array[Vector2i] = []
	gun.ammo_changed.connect(func(current: int, maximum: int) -> void: seen.append(Vector2i(current, maximum)))
	_mod(&"gun/ammo_max", Tuning.Op.ADD, 3.0)
	check_eq(gun.max_ammo(), 9, "the maximum grows at once")
	check_eq(gun.ammo, 6, "current rounds are not added")
	check_eq(seen, [Vector2i(6, 9)] as Array[Vector2i], "the HUD is told about the new maximum")
	check_eq(gun.add_ammo(5), 3, "the new room in the magazine can be filled")
	check_eq(gun.ammo, 9, "up to the new maximum")
	Tuning.remove_modifiers(SOURCE)
	check_eq(gun.max_ammo(), 6, "without the implant the maximum is back")
	check_eq(gun.ammo, 6, "and extra rounds are dropped")
	return true


func test_stat_implants_apply_through_tuning() -> bool:
	# "Heavy calibre" and "Long arm" are plain modifiers of keys the weapons already read.
	_mod(&"gun/damage", Tuning.Op.ADD, 2.0)
	_mod(&"gun/cooldown", Tuning.Op.MUL, 2.0)
	_mod(&"melee/range", Tuning.Op.MUL, 1.35)
	var loadout := _make_loadout()
	var shot_at := _make_dummy(Vector3(0.0, 0.0, -6.0))
	var far_swing := _make_dummy(Vector3(3.1, 0.0, 0.0))
	await physics_frames(SETTLE_FRAMES)
	check(loadout.gun.try_fire(), "shot fired")
	check_near(shot_at.health.hp, 5.0, "gun/damage modifier applies")
	await seconds(GUN_WAIT)
	check(not loadout.gun.try_fire(), "gun/cooldown modifier applies")
	_owner.direction = Vector3.RIGHT
	await _swing(loadout)
	check_near(far_swing.health.hp, 8.0, "melee/range modifier reaches a target 3.1 m away")
	Tuning.remove_modifiers(SOURCE)
	return true
