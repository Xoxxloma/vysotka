## Rules §8яяг.17-19: what «Гарпун»'s own passives give and take - the second pull, the leash, the second hook, the live shield,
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


# --- «Подсечка» -------------------------------------------------------------------------

const TUG := &"harpoon_sling"
## Past a hooked one's stop, 1.5 m, by 1 m and more.
const OFF := 4.0


func _strong_strike() -> void:
	var strike := _rig.hero.get_node(^"WeaponMount/Strike") as Strike
	check(strike.try_strike(), "control: the strong strike")
	await _rig.wait(strike.windup() + 0.3)


## What a strong strike sent off F brings back: its blow to him and to one in the way, nothing of the chamber's splash.
func test_f_pulls_back_the_one_a_strong_strike_sent_off() -> bool:
	for level in LEVELS:
		var blow: Array[float] = [Rig.at_level(level, 25.0, 32.0, 40.0)]
		await _stage(TUG, level)
		var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
		await _hook(hooked)
		await _strong_strike()
		check(_off(hooked) > OFF, "control: he is off: %.1f m" % _off(hooked))
		var in_the_way := _enemy(Vector3(0.4, 0.0, -3.0))
		var by_the_hero := _enemy(Vector3(0.0, 0.0, 1.5))
		await physics_frames(2)
		check(_rig.rig.drum.fire(), "level %d: F again" % level)
		await _rig.wait(0.5)
		check(_off(hooked) < 2.2, "level %d: he is by the hero: %.1f m" % [level, _off(hooked)])
		check_eq(_rig.blows(hooked, TUG), blow, "level %d: the blow to him" % level)
		check_eq(_rig.blows(in_the_way, TUG), blow, "level %d: as much to one on the way, once" % level)
		check(absf(in_the_way.global_position.x) > 1.0, "and aside he goes: %.1f m" % in_the_way.global_position.x)
		check_near(Rig.lost(by_the_hero), 0.0, "no second splash")
		hooked.global_position = Vector3(0.0, 0.0, -5.0)
		_rig.rig.drum.fire()
		check_eq(_rig.blows(hooked, TUG).size(), 1, "once a shot")
		for enemy: Enemy in [hooked, in_the_way, by_the_hero]:
			enemy.queue_free()
	return true


func test_and_the_one_he_dashed_from() -> bool:
	await _stage(TUG)
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes aside")
	await _rig.wait(0.3)
	check(_rig.rig.drum.fire(), "F again")
	await _rig.wait(0.4)
	check(hooked.global_position.x > 1.0 and _off(hooked) < 2.2, "he comes to where the hero is now: %.1f m off" % _off(hooked))
	return true


## With nobody to bring F is the drum's: a charged one fires.
func test_one_by_the_hero_leaves_f_to_the_drum() -> bool:
	await _stage(TUG)
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	check(_off(hooked) < 2.0, "control: he is by the hero")
	check(not _rig.rig.drum.fire(), "an uncharged drum: a press for nothing, no pull")
	_rig.rig.drum.cut_cooldown(100.0)
	await _rig.wait(0.3)
	_rig.hits.clear()
	check(_rig.rig.drum.fire(), "a charged one")
	await _rig.wait(0.2)
	check(_rig.blows(hooked, TUG).is_empty(), "no second pull")
	check_eq(_rig.blows(hooked, HARPOON), [HOOK] as Array[float], "the hook of a new shot")
	return true


func test_f_pulls_for_a_second_after_he_came() -> bool:
	await _stage(TUG)
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	await _rig.wait(1.0)
	hooked.global_position = Vector3(0.0, 0.0, -5.0)
	check(not _rig.rig.drum.fire(), "over")
	check(_rig.blows(hooked, TUG).is_empty(), "no pull")
	return true


## The chamber at level 3 holds two: one F for both, and neither is struck again by coming past the other.
func test_f_pulls_both_hooked_each_struck_once() -> bool:
	await _stage(TUG)
	while _rig.rig.drum.drum.raise_level(HARPOON, 3):
		pass
	Events.drum_changed.emit()
	var stood: Array[Enemy] = [_enemy(Vector3(0.0, 0.0, -5.0)), _enemy(Vector3(0.0, 0.0, -7.0))]
	await _hook(stood[0])
	stood[0].global_position = Vector3(0.0, 0.0, -4.0)
	stood[1].global_position = Vector3(0.0, 0.0, -6.0)
	await physics_frames(2)
	check(_rig.rig.drum.fire(), "F again")
	await _rig.wait(0.5)
	for enemy in stood:
		check_eq(_rig.blows(enemy, TUG), [37.5] as Array[float], "25 at the chamber's level 3, once")
		check(_off(enemy) < 2.5, "by the hero: %.1f m" % _off(enemy))
	return true


## Dead by the pull's own blow: the cable comes back with nobody, a new shot is as ever.
func test_one_the_second_pull_kills() -> bool:
	await _stage(TUG)
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0), CREEP_SCENE, HOOK + 20.0)
	await _hook(hooked)
	hooked.global_position = Vector3(0.0, 0.0, -5.0)
	check(_rig.rig.drum.fire(), "F again")
	await _rig.wait(0.6)
	check(not is_instance_valid(hooked) or hooked.health.is_dead(), "dead of it")
	check(not _rig.rig.drum.fire(), "nobody left to pull")
	return true


## «Дублёр»'s repeat in between: F pulls whom the player's own shot brought, and the repeat's.
func test_the_second_pull_is_open_through_a_repeat() -> bool:
	await _stage(TUG)
	_rig.run.upgrades[&"doubler"] = 1
	for empty in 3:
		await _fire()
		await _rig.wait(WHOLE_PULL)
	var hooked := _enemy(Vector3(0.0, 0.0, -5.0))
	var other := _enemy(Vector3(0.0, 0.0, 9.0))
	await _fire()
	await _rig.wait(1.2)
	check(not _rig.blows(other, HARPOON).is_empty(), "control: the repeat of the fourth shot hooked another")
	# Between them, so that neither is on the other's way.
	_rig.hero.teleport(Vector3(2.4, 0.0, 0.0))
	await physics_frames(1)
	check(_rig.rig.drum.fire(), "F again")
	await _rig.wait(0.5)
	check_eq(_rig.blows(hooked, TUG), [25.0] as Array[float], "the player's own is pulled")
	check(_rig.blows(other, TUG).has(12.5), "the repeat's too, at its half: %s" % [_rig.blows(other, TUG)])
	return true


## To one no pull moves the hero flies again, and that is a dash.
func test_the_hero_flies_to_a_boss_again() -> bool:
	await _stage(TUG)
	var boss := _enemy(Vector3(0.0, 0.0, -7.0), BOSS_SCENE)
	await _hook(boss)
	var near := _off(boss)
	check(_rig.hero.dash_toward(Vector3.BACK), "control: he dashes off her")
	await _rig.wait(0.4)
	check(_off(boss) > near + 2.0, "control: off her: %.1f m" % _off(boss))
	var dashes: Array[bool] = []
	var heard := func() -> void: dashes.append(_rig.hero.flying_as_dash)
	Events.player_dashed.connect(heard)
	check(_rig.rig.drum.fire(), "F again")
	await _rig.wait(0.5)
	Events.player_dashed.disconnect(heard)
	check_eq(_rig.blows(boss, TUG), [25.0] as Array[float], "the boss takes the same")
	check_eq(_rig.blows(boss, HARPOON).size(), 2, "the bite and the slam of the first flight, no more")
	check_near(_off(boss), near, "he is by her again", 0.4)
	check_eq(dashes, [true] as Array[bool], "a flight that counts as a dash")
	return true


## «Подсечка» with «Поводок»: one pull at a time.
func test_f_in_a_dash_takes_him_from_the_leash() -> bool:
	await _stage(TUG)
	_rig.hold(HARPOON, [TUG, &"harpoon_leash"])
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes")
	await _rig.wait(0.15)
	check(_rig.rig.drum.fire(), "F in the dash")
	await _rig.wait(0.5)
	check_eq(_rig.blows(hooked, TUG).size(), 1, "F pulls")
	check(_rig.blows(hooked, &"harpoon_leash").is_empty(), "the dash does not")
	await _rig.wait(0.6)
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: the next dash")
	await _rig.wait(0.4)
	check_eq(_rig.blows(hooked, &"harpoon_leash").size(), 1, "the leash kept its charge")
	return true


func test_one_the_leash_brings_is_not_pulled_again() -> bool:
	await _stage(TUG)
	_rig.hold(HARPOON, [TUG, &"harpoon_leash"])
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes")
	for step in 60:
		if not _rig.blows(hooked, &"harpoon_leash").is_empty():
			break
		await physics_frames(1)
	check(not _rig.rig.drum.fire(), "he flies to the hero already: F has nobody to pull")
	check(_rig.blows(hooked, TUG).is_empty(), "one blow of the two")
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


## Weakened by something else he is no nearer to it: only the hooks count.
func test_a_weakened_one_counts_as_any_other() -> bool:
	await _stage(&"harpoon_again")
	var enemy := _enemy(Vector3(0.0, 0.0, -5.0))
	enemy.slow(3.0, 0.5)
	check_near((await _bites(enemy, 1))[0], HOOK, "slowed before the shot: the first as ever", 0.01)
	check_near((await _bites(enemy, 1))[0], HOOK * 1.25, "the next one is the second", 0.01)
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


## What is left of the recharge when the hook is through with `scene`'s one (null - nobody on its line).
func _left_after(id: StringName, level: int, scene: PackedScene = null, elite: bool = false, hp: float = Rig.TOUGH) -> float:
	await _stage(id, level)
	var enemy: Enemy = null
	if scene != null:
		enemy = _enemy(Vector3(0.0, 0.0, -7.0), scene, hp)
		enemy.is_elite = elite
	await _fire()
	await _rig.wait(WHOLE_PULL)
	var left := _rig.rig.drum.cooldown_left()
	if is_instance_valid(enemy):
		enemy.queue_free()
	await physics_frames(2)
	return left


func test_the_catch_cuts_the_recharge_whoever_is_hooked() -> bool:
	for level in LEVELS:
		var cut := Rig.at_level(level, 0.8, 1.0, 1.2)
		for scene: PackedScene in [CREEP_SCENE, BOSS_SCENE]:
			var plain := await _left_after(&"harpoon_weak", level, scene)
			check_near(plain - await _left_after(&"harpoon_reload", level, scene), cut, "level %d: %s" % [level, scene.resource_path], 0.05)
		var plain_elite := await _left_after(&"harpoon_weak", level, CREEP_SCENE, true)
		check_near(plain_elite - await _left_after(&"harpoon_reload", level, CREEP_SCENE, true), cut, "level %d: an elite" % level, 0.05)
	return true


func test_one_dead_of_the_hook_is_a_catch_too() -> bool:
	var plain := await _left_after(&"harpoon_weak", 1, CREEP_SCENE, false, HOOK * 0.5)
	check_near(plain - await _left_after(&"harpoon_reload", 1, CREEP_SCENE, false, HOOK * 0.5), 0.8, "it fell of the bite", 0.05)
	return true


func test_a_hook_past_everyone_is_no_catch() -> bool:
	check_near(await _left_after(&"harpoon_weak", 3) - await _left_after(&"harpoon_reload", 3), 0.0, "nobody hooked", 0.05)
	return true


## No time of its own: each shot pays, one right after another; a death of the hooked one pays nothing.
func test_every_shot_s_catch_pays_and_a_death_does_not() -> bool:
	await _stage(&"harpoon_reload")
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	var drum := _rig.rig.drum
	for shot in 3:
		await _hook(hooked)
		check_near(drum.cooldown_total() - drum.cooldown_left() - WHOLE_PULL, 0.8, "shot %d" % (shot + 1), 0.05)
	var before := drum.cooldown_left()
	hooked.hurtbox.take_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE, _rig.hero))
	check_near(before - drum.cooldown_left(), 0.0, "he is finished off")
	return true


## Rules §8яяг.18: what others give back of the same recharge counts with it, 70 % at most together.
func test_the_catch_is_under_the_common_limit() -> bool:
	await _stage(&"harpoon_reload", 3)
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook(hooked)
	var drum := _rig.rig.drum
	var gave := _rig.rig.passives.acting(&"harpoon_reload").port.refund(1.0)
	check_near(gave, drum.cooldown_total() * 0.7 - 1.2, "the rest of the 70 %, no more", 0.05)
	return true
