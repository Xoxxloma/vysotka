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
const CREEP_BLOW := 8.0
## The hook out to 7 m and its catch pulled back.
const WHOLE_PULL := 0.7
## 1 and 3: the levels a number of the rules is checked at.
const LEVELS: Array[int] = [1, 2, 3]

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
		var blow := Rig.at_level(level, 25.0, 35.0, 45.0)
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


## «Дублёр»'s repeat in between: F throws whom the player's own shot brought, and the repeat's.
func test_the_sling_is_open_through_a_repeat() -> bool:
	await _stage(&"harpoon_sling")
	_rig.run.upgrades[&"doubler"] = 1
	for empty in 3:
		await _fire()
		await _rig.wait(WHOLE_PULL)
	var hooked := _enemy(Vector3(0.0, 0.0, -5.0))
	var other := _enemy(Vector3(9.0, 0.0, 0.0))
	await _fire()
	await _rig.wait(0.9)
	check(not _rig.blows(other, HARPOON).is_empty(), "control: the repeat of the fourth shot hooked another")
	check(_rig.rig.drum.fire(), "F again")
	check_eq(_rig.blows(hooked, &"harpoon_sling"), [25.0] as Array[float], "the player's own is thrown")
	await _rig.wait(0.5)
	check_eq(_rig.blows(other, &"harpoon_sling"), [12.5] as Array[float], "the repeat's too, at its half")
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


# --- «Поводок» --------------------------------------------------------------------------

func test_the_leash_yanks_after_his_own_dash() -> bool:
	for level in LEVELS:
		await _stage(&"harpoon_leash", level)
		var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
		await _hook(hooked)
		check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes")
		await _rig.wait(0.6)
		check_eq(_rig.blows(hooked, &"harpoon_leash"), [Rig.at_level(level, 18.0, 25.0, 32.0)] as Array[float], "level %d: the yank" % level)
		check(hooked.global_position.x > 1.0, "and it goes after him: %.1f m" % hooked.global_position.x)
		await _rig.wait(1.0)
		check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes again")
		await _rig.wait(0.5)
		check_eq(_rig.blows(hooked, &"harpoon_leash").size(), 1, "one charge a hook")
		hooked.queue_free()
		await physics_frames(2)
	return true


## Neither a chamber's flight nor a dash with nobody near spends it.
func test_the_leash_waits() -> bool:
	await _stage(&"harpoon_leash")
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	_rig.hero.launch(Vector3.RIGHT, 2.0, 0.1, Hero.Flight.AS_DASH)
	await _rig.wait(0.4)
	check(_rig.blows(hooked, &"harpoon_leash").is_empty(), "a flight does not spend it")
	_rig.hero.teleport(Vector3(20.0, 0.0, 0.0))
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes far away")
	await _rig.wait(1.0)
	check(_rig.blows(hooked, &"harpoon_leash").is_empty(), "over 8 m: nothing")
	_rig.hero.teleport(hooked.global_position + Vector3(3.0, 0.0, 0.0))
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: and near")
	await _rig.wait(0.5)
	check_eq(_rig.blows(hooked, &"harpoon_leash").size(), 1, "the charge was kept")
	return true


## The dash right after the bite, the cable still pulling: the yank comes with the hooked one, once - a charge left of the
## shot before is no other.
func test_a_dash_while_the_cable_pulls_yanks_as_he_comes() -> bool:
	for charged: bool in [false, true]:
		await _stage(&"harpoon_leash")
		var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
		if charged:
			await _hook(hooked)
		hooked.global_position = Vector3(0.0, 0.0, -7.0)
		_rig.hits.clear()
		await _fire()
		for step in 60:
			if not _rig.blows(hooked, HARPOON).is_empty():
				break
			await physics_frames(1)
		check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes as it bites")
		check(_rig.blows(hooked, &"harpoon_leash").is_empty(), "control: it is on its way")
		await _rig.wait(1.2)
		check_eq(_rig.blows(hooked, &"harpoon_leash"), [18.0] as Array[float], "the yank, charged before: %s" % charged)
		check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes again")
		await _rig.wait(0.5)
		check_eq(_rig.blows(hooked, &"harpoon_leash").size(), 1, "spent by the first dash")
		hooked.queue_free()
	return true


func test_the_leash_strikes_a_boss_in_place() -> bool:
	await _stage(&"harpoon_leash")
	var boss := _enemy(Vector3(0.0, 0.0, -7.0), BOSS_SCENE)
	await _hook(boss)
	check(_rig.blows(boss, &"harpoon_leash").is_empty(), "the pull to her spends nothing")
	check(_rig.hero.dash_toward(Vector3.BACK), "control: he dashes")
	await _rig.wait(0.5)
	check_eq(_rig.blows(boss, &"harpoon_leash"), [18.0] as Array[float], "struck")
	return true


# --- «Второй заход» ---------------------------------------------------------------------

## The hook's own blows on `enemy`, one a shot.
func _bites(enemy: Enemy, shots: int) -> Array[float]:
	for shot in shots:
		enemy.global_position = Vector3(0.0, 0.0, -5.0)
		_rig.hits.clear()
		await _fire()
		await _rig.wait(WHOLE_PULL)
	return _rig.blows(enemy, HARPOON)


func test_each_next_hook_bites_harder() -> bool:
	for level in LEVELS:
		var share := Rig.at_level(level, 0.25, 0.3, 0.35)
		await _stage(&"harpoon_again", level)
		var enemy := _enemy(Vector3(0.0, 0.0, -5.0))
		check_near((await _bites(enemy, 1))[0], HOOK, "level %d: the first as ever" % level)
		await _rig.wait(5.1)
		check_near((await _bites(enemy, 1))[0], HOOK * (1.0 + share), "level %d: the second" % level, 0.01)
		check_near((await _bites(enemy, 3))[0], HOOK * (1.0 + share * 3.0), "level %d: three times at most" % level, 0.01)
		await _rig.wait(10.2)
		check_near((await _bites(enemy, 1))[0], HOOK, "level %d: 10 s and the count is lost" % level)
		enemy.queue_free()
	return true


## The word WEAK from elsewhere: a slow no chamber laid.
func test_a_weakened_one_counts_as_the_second() -> bool:
	await _stage(&"harpoon_again")
	var enemy := _enemy(Vector3(0.0, 0.0, -5.0))
	enemy.slow(3.0, 0.5)
	check_near((await _bites(enemy, 1))[0], HOOK * 1.25, "slowed before the shot", 0.01)
	check_near((await _bites(enemy, 1))[0], HOOK * 1.5, "the next one is the third", 0.01)
	return true


# --- «Живой щит» ------------------------------------------------------------------------

func test_the_shield_gives_the_blow_to_the_hooked_one() -> bool:
	for level in LEVELS:
		var rest := Rig.at_level(level, 6.0, 5.0, 4.0)
		await _stage(&"harpoon_shield", level)
		var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
		await _hook(hooked)
		check_near(_struck_for(9.0), 0.0, "level %d: the first blow is not his" % level)
		check_eq(_rig.blows(hooked, &"harpoon_shield"), [9.0] as Array[float], "it is the hooked one's")
		check(_struck_for(9.0) > 0.0, "the second is his")
		_rig.hero.health.reset()
		await _rig.wait(rest - 1.5)
		await _fire()
		await _rig.wait(0.5)
		check(_struck_for(1.0) > 0.0, "level %d: not again in %.0f s" % [level, rest])
		await _rig.wait(1.5)
		check_near(_struck_for(9.0), 0.0, "level %d: and after them it holds" % level)
		hooked.queue_free()
		_rig.hero.health.reset()
	return true


## The game's own creep strikes at him: its first blow is the hooked one's, its next is his.
func test_the_shield_under_a_creep_s_own_blow() -> bool:
	await _stage(&"harpoon_shield")
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	hooked.stun(30.0)
	var had := _rig.hero.health.hp
	var attacker := CREEP_SCENE.instantiate() as Enemy
	attacker.setup(_rig.hero, null)
	attacker.position = Vector3(1.3, 0.0, 0.0)
	add_node(attacker)
	for step in 170:
		if not _rig.blows(hooked, &"harpoon_shield").is_empty():
			break
		await physics_frames(1)
	check_eq(_rig.blows(hooked, &"harpoon_shield"), [CREEP_BLOW] as Array[float], "the creep's blow goes to the hooked one")
	check_near(_rig.hero.health.hp, had, "none of it to him")
	for step in 600:
		if _rig.hero.health.hp < had:
			break
		await physics_frames(1)
	check_near(_rig.hero.health.hp, had - CREEP_BLOW, "the next one is his")
	check_eq(_rig.blows(hooked, &"harpoon_shield").size(), 1, "one blow a hook")
	return true


func test_the_shield_lasts_3_s_and_a_boss_is_not_hurt_by_it() -> bool:
	await _stage(&"harpoon_shield")
	var boss := _enemy(Vector3(0.0, 0.0, -7.0), BOSS_SCENE)
	await _hook(boss)
	check_near(_struck_for(9.0), 0.0, "stopped")
	check(_rig.blows(boss, &"harpoon_shield").is_empty(), "the boss takes nothing by it")
	boss.queue_free()
	_rig.hold(HARPOON, [])
	await _stage(&"harpoon_shield")
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	await _rig.wait(2.6)
	check(_struck_for(9.0) > 0.0, "3 s after the hook it is over")
	return true


# --- «Всплеск», «Улов» ------------------------------------------------------------------

func test_the_splash_is_wider_and_strikes_the_hooked_one() -> bool:
	for level in LEVELS:
		await _stage(&"harpoon_splash", level)
		var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
		# The hooked one stops 1.5 m ahead: its middle 3.3 m off the inner one's, 3.8 m off the outer one's.
		var inner := _enemy(Vector3(3.3, 0.0, -1.5))
		var outer := _enemy(Vector3(-3.9, 0.0, -1.5))
		await _hook(hooked)
		check_eq(_rig.blows(hooked, &"harpoon_splash"), [Rig.at_level(level, 12.0, 16.0, 20.0)] as Array[float], "level %d: the hooked one too" % level)
		check_near(Rig.lost(inner), 40.0, "level %d: 3.3 m off" % level)
		check_near(Rig.lost(outer), Rig.at_level(level, 0.0, 0.0, 40.0), "level %d: 3.9 m off" % level)
		for enemy: Enemy in [hooked, inner, outer]:
			enemy.queue_free()
	return true


## The hero flies to a boss: he is the hooked one.
func test_the_splash_strikes_a_boss_he_flew_to() -> bool:
	for level in LEVELS:
		await _stage(&"harpoon_splash", level)
		var boss := _enemy(Vector3(0.0, 0.0, -7.0), BOSS_SCENE)
		await _hook(boss)
		check_eq(_rig.blows(boss, &"harpoon_splash"), [Rig.at_level(level, 12.0, 16.0, 20.0)] as Array[float], "level %d: once" % level)
		boss.queue_free()
	return true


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
		var every := Rig.at_level(level, 8.0, 7.0, 6.0)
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
