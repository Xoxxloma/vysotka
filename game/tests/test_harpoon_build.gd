## Rules §8яяг.17-19: what «Гарпун»'s own passives give and take - the sling, the leash, the second hook, the live shield,
## the catch - each alone in the drum with it, on the game's defaults.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const HARPOON := &"harpoon"
const HOOK := 30.0
const SLAM := 15.0
## The hook out to 7 m and its catch pulled back.
const WHOLE_PULL := 0.7
## 1 and 3: the levels a number of the rules is checked at.
const LEVELS: Array[int] = [1, 3]

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super()


func _stage(id: StringName, level: int = 1) -> void:
	if _rig == null:
		_rig = Rig.new(self, HARPOON, [])
	_rig.hold(HARPOON, [])
	_rig.hold(HARPOON, [id], level)
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hero.set_aim_override(Rig.AHEAD)
	await physics_frames(3)


func _enemy(at: Vector3, scene: PackedScene = CREEP_SCENE, hp: float = Rig.TOUGH) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(hp)
	enemy.health.reset()
	return enemy


## The drum's own shot, its recharge with it.
func _fire() -> void:
	_rig.rig.drum.cut_cooldown(100.0)
	await _rig.wait(0.4)
	check(_rig.rig.drum.fire(), "control: the shot")


func _hook(enemy: Enemy) -> void:
	await _fire()
	await _rig.wait(WHOLE_PULL)
	check(Rig.lost(enemy) >= HOOK, "control: it is hooked")


func _off(enemy: Enemy) -> float:
	return Shot.flat(enemy.global_position - _rig.hero.global_position).length()


## A blow of an enemy on the hero; how much of it he took.
func _struck_for(amount: float) -> float:
	var had := _rig.hero.health.hp
	_rig.hero.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE))
	return had - _rig.hero.health.hp


# --- «Праща» ----------------------------------------------------------------------------

func test_the_sling_throws_the_hooked_one_along_the_aim() -> bool:
	for level in LEVELS:
		var blow := 25.0 if level == 1 else 45.0
		await _stage(&"harpoon_sling", level)
		var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
		var in_the_way := _enemy(Vector3(-4.0, 0.0, -1.2))
		await _hook(hooked)
		_rig.hero.set_aim_override(Vector3.LEFT)
		await physics_frames(1)
		check(_rig.rig.drum.fire(), "level %d: F again" % level)
		check_eq(_rig.blows(hooked, &"harpoon_sling"), [blow] as Array[float], "level %d: the blow to the thrown one" % level)
		await _rig.wait(0.8)
		check(hooked.global_position.x < -3.0, "it flew along the aim: %.1f m" % hooked.global_position.x)
		check_eq(_rig.blows(in_the_way, &"harpoon_sling"), [blow] as Array[float], "level %d: as much to one it knocked, once" % level)
		_rig.rig.drum.fire()
		check_eq(_rig.blows(hooked, &"harpoon_sling").size(), 1, "one throw a hook")
		hooked.queue_free()
		in_the_way.queue_free()
	return true


func test_the_sling_s_time_and_an_early_press() -> bool:
	await _stage(&"harpoon_sling")
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	await _rig.wait(1.6)
	_rig.rig.drum.fire()
	check(_rig.blows(hooked, &"harpoon_sling").is_empty(), "1.5 s are over: no throw")
	hooked.queue_free()
	var next := _enemy(Vector3(0.0, 0.0, -9.0))
	await _fire()
	await _rig.wait(0.2)
	check(_rig.rig.drum.fire(), "F while the cable pulls")
	check(_rig.blows(next, &"harpoon_sling").is_empty(), "it waits for the hooked one")
	await _rig.wait(0.9)
	check_eq(_rig.blows(next, &"harpoon_sling").size(), 1, "and it is thrown as it comes")
	return true


## Off one no pull moves the hero flies, and that is a dash.
func test_the_sling_sends_the_hero_off_a_boss() -> bool:
	await _stage(&"harpoon_sling")
	var boss := _enemy(Vector3(0.0, 0.0, -7.0), BOSS_SCENE)
	await _hook(boss)
	var near := _off(boss)
	var dashes: Array[bool] = []
	var heard := func() -> void: dashes.append(_rig.hero.flying_as_dash)
	Events.player_dashed.connect(heard)
	check(_rig.rig.drum.fire(), "F again")
	await _rig.wait(0.5)
	Events.player_dashed.disconnect(heard)
	check_eq(_rig.blows(boss, &"harpoon_sling"), [25.0] as Array[float], "the boss takes the same")
	check_near(_off(boss) - near, 5.0, "he flies 5 m off", 0.4)
	check_eq(dashes, [true] as Array[bool], "a flight that counts as a dash")
	return true


# --- «Улов» ------------------------------------------------------------------

## What a death of the hooked one, of a blow of the fists, leaves of the recharge: a share of the whole.
func _left_after_the_death() -> float:
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	var before := _rig.rig.drum.cooldown_left()
	hooked.hurtbox.take_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE, _rig.hero))
	var gone := (before - _rig.rig.drum.cooldown_left()) / _rig.rig.drum.cooldown_total()
	hooked.queue_free()
	return gone


func test_the_catch_gives_the_recharge_back() -> bool:
	for level in LEVELS:
		var every := 8.0 if level == 1 else 6.0
		await _stage(&"harpoon_reload", level)
		check_near(await _left_after_the_death(), 0.7, "level %d: 70 %% of it" % level, 0.02)
		check_near(await _left_after_the_death(), 0.0, "level %d: not again so soon" % level, 0.02)
		await _rig.wait(every)
		check_near(await _left_after_the_death(), 0.7, "level %d: in %.0f s again" % [level, every], 0.02)
		_rig.hold(HARPOON, [])
	return true


func test_a_hooked_boss_takes_a_little_off_it() -> bool:
	var plain := await _left_with_a_boss(&"harpoon_weak", 1)
	check_near(plain - await _left_with_a_boss(&"harpoon_reload", 1), 0.5, "0.5 s", 0.05)
	check_near(plain - await _left_with_a_boss(&"harpoon_reload", 3), 0.8, "level 3: 0.8 s", 0.05)
	return true


func _left_with_a_boss(id: StringName, level: int) -> float:
	await _stage(id, level)
	var boss := _enemy(Vector3(0.0, 0.0, -7.0), BOSS_SCENE)
	await _hook(boss)
	var left := _rig.rig.drum.cooldown_left()
	boss.queue_free()
	await physics_frames(2)
	return left
