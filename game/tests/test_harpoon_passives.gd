## Rules §8яяг: «Гарпун»'s own passives, each alone in the drum with it, on the game's defaults - and as
## many at once as the drum holds.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const FIST := 10.0
## The hook out to 9 m and its catch pulled back.
const WHOLE_PULL := 0.9

var _player: Player
var _rig: Stage.DrumRig
var _run := RunState.new()


## `ids` beside the chamber, the first of them at `level`.
func _stage(ids: Array[StringName], level: int = 1) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player, func() -> RunState: return _run)
	var drum: Array[StringName] = [&"harpoon"]
	LoopDrum.start(_rig.drum, 5, drum + ids)
	for step in range(1, level):
		check(_rig.drum.drum.raise_level(ids[0], 3), "control: `%s` at level %d" % [ids[0], step + 1])
	Events.drum_changed.emit()


func _enemy(at: Vector3, hp: float = 1000.0, scene: PackedScene = CREEP_SCENE) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(hp)
	enemy.health.reset()
	return enemy


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


func _off(enemy: Enemy) -> float:
	return Shot.flat(enemy.global_position - _player.global_position).length()


func _fire() -> void:
	await physics_frames(2)
	check(_rig.drum.fire(), "control: the shot")


## 1 and 3: the levels a number of the rules is checked at.
const LEVELS: Array[int] = [1, 3]


func test_the_drag_bites_the_farthest_and_knocks_the_rest_aside() -> bool:
	for level in LEVELS:
		await _drag(level, 24.0 if level == 1 else 40.0)
	return true


func _drag(level: int, knock: float) -> void:
	_stage([&"harpoon_drag"], level)
	var near := _enemy(Vector3(0.1, 0.0, -3.0))
	var middle := _enemy(Vector3(-0.1, 0.0, -6.0))
	var far := _enemy(Vector3(0.0, 0.0, -9.0))
	await _fire()
	await seconds(WHOLE_PULL)
	check(_off(far) < 2.2, "the third on the line is hooked: %.2f m off" % _off(far))
	check(far.is_stunned(), "and stunned before him")
	for passed: Enemy in [near, middle]:
		check(_lost(passed) >= knock, "level %d, the one it came by: %.0f (%.1f)" % [level, knock, _lost(passed)])
		check(absf(passed.global_position.x) > 1.0, "and thrown aside: %.2f m" % passed.global_position.x)
	for enemy: Enemy in [near, middle, far]:
		enemy.queue_free()


func test_the_drag_goes_on_when_the_bite_kills() -> bool:
	_stage([&"harpoon_drag"])
	var near := _enemy(Vector3(0.0, 0.0, -4.0))
	_enemy(Vector3(0.0, 0.0, -9.0), 5.0)
	await _fire()
	await seconds(WHOLE_PULL)
	check_near(_lost(near), 24.0, "the hook alone comes back through the one before it")
	return true


## What one no pull moves lost of the bite and of the hero drawn to it.
func _drawn_to(ids: Array[StringName], level: int = 1) -> float:
	_stage(ids, level)
	var fused := _enemy(Vector3(0.0, 0.0, -7.0), 1000.0, FUSED_SCENE)
	await _fire()
	await seconds(WHOLE_PULL)
	check(_off(fused) < 2.5, "control: he is drawn to it")
	var lost := _lost(fused)
	fused.queue_free()
	return lost


func test_the_drawn_hero_slams() -> bool:
	check_near(await _drawn_to([]), 30.0 + 15.0, "the bite and the chamber's own slam")
	check_near(await _drawn_to([&"harpoon_drag"]), 45.0 + 18.0, "the drag's beside it")
	check_near(await _drawn_to([&"harpoon_drag"], 3), 45.0 + 30.0, "at level 3")
	return true


## The splash of the chamber itself: 2.6 m round the one brought.
func test_the_splash_reaches_2_6_m() -> bool:
	_stage([])
	_enemy(Vector3(0.0, 0.0, -7.0))
	var within := _enemy(Vector3(2.7, 0.0, -1.5))
	var past := _enemy(Vector3(-3.6, 0.0, -1.5))
	await _fire()
	await seconds(WHOLE_PULL)
	check_near(_lost(within), 40.0, "its middle 2.7 m off, its body within")
	check_near(_lost(past), 0.0, "3.6 m off: past it")
	return true


func test_the_barbs_wound() -> bool:
	for level in LEVELS:
		_stage([&"harpoon_barbs"], level)
		var enemy := _enemy(Vector3(0.0, 0.0, -5.0))
		await _fire()
		await seconds(6.0)
		check_near(_lost(enemy), 30.0 + (30.0 if level == 1 else 50.0), "level %d: the bite, then 6 or 10 a second for 5" % level, 0.1)
		enemy.queue_free()
	return true


func test_the_current_stuns_those_round_the_hooked() -> bool:
	await _current(1, 8.0, 12.0, 1.2)
	await _current(3, 16.0, 24.0, 1.6)
	return true


## `blow` and `stun` s on each round the hooked one, `heavy` on an elite.
func _current(level: int, blow: float, heavy: float, stun: float) -> void:
	_stage([&"harpoon_current"], level)
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	var beside := _enemy(Vector3(3.4, 0.0, -1.5))
	var away := _enemy(Vector3(6.5, 0.0, -1.5))
	var elite := _enemy(Vector3(-3.0, 0.0, -1.5))
	elite.is_elite = true
	await _fire()
	await seconds(0.6)
	check(beside.is_stunned(), "3.5 m off the hooked: it stands")
	check(not away.is_stunned(), "out of the current's reach: it does not")
	check_near(_lost(beside), blow, "level %d: and it is struck" % level)
	check_near(_lost(away), 0.0, "the one out of reach is not")
	check_near(_lost(elite), heavy, "level %d: an elite is struck harder" % level)
	await seconds(stun - 0.5)
	check(beside.is_stunned(), "level %d: it stands %.1f s" % [level, stun])
	await seconds(0.6)
	check(not beside.is_stunned(), "and it is over")
	for enemy: Enemy in [hooked, beside, away, elite]:
		enemy.queue_free()


## Level 3's two hooks bring theirs at different times, «Дублёр»'s repeat (its every fourth shot) between them.
func test_the_current_once_a_shot_with_a_repeat_between_its_hooks() -> bool:
	_run.upgrades = {ShooterEffects.DOUBLER: 1}
	_stage([&"harpoon_current"])
	for step in 2:
		check(_rig.drum.drum.raise_level(&"harpoon", 3), "control: level %d" % (step + 2))
	Events.drum_changed.emit()
	for shot in 3:
		await _fire()
		await seconds(1.2)
		_rig.drum.cut_cooldown(INF)
	var went := {"times": 0}
	var on_sfx := func(id: StringName, _at: Vector3) -> void:
		if id == &"bolt_shot":
			went["times"] += 1
	Events.sfx.connect(on_sfx)
	# The light one dies of the repeat's bite, the way to the hero free for the heavy one.
	var light := _enemy(Vector3(0.0, 0.0, -5.0), 60.0)
	var heavy := _enemy(Vector3(0.0, 0.0, -13.0), 1000.0, BRUTE_SCENE)
	await _fire()
	await seconds(2.5)
	Events.sfx.disconnect(on_sfx)
	check(not is_instance_valid(light) and _off(heavy) < 2.2, "control: one fell, the other is brought: %.1f m off" % _off(heavy))
	check_eq(went["times"], 2, "once a shot, once its repeat")
	return true


func _splash_at_3m(ids: Array[StringName], hooked_hp: float = 1000.0) -> float:
	_stage(ids)
	_enemy(Vector3(0.0, 0.0, -7.0), hooked_hp)
	var by_him := _enemy(Vector3(3.2, 0.0, -1.5))
	var by_it := _enemy(Vector3(3.2, 0.0, -7.0))
	await _fire()
	await seconds(WHOLE_PULL)
	return _lost(by_him) if hooked_hp > 100.0 else _lost(by_it)


func test_the_wide_splash() -> bool:
	check_near(await _splash_at_3m([]), 0.0, "control: 3.2 m off the hooked, the plain splash does not reach")
	check_near(await _splash_at_3m([&"harpoon_splash"]), 40.0, "the wide one does")
	return true


func test_the_wide_splash_where_the_bite_killed() -> bool:
	check_near(await _splash_at_3m([&"harpoon_splash"], 5.0), 40.0, "it goes off where the hooked one fell")
	return true


func test_the_weakened_takes_more_of_everything() -> bool:
	await _weakened(1, 0.25)
	await _weakened(3, 0.35)
	return true


func _weakened(level: int, more: float) -> void:
	_stage([&"harpoon_weak"], level)
	var enemy := _enemy(Vector3(0.0, 0.0, -5.0))
	await _fire()
	await seconds(0.5)
	check_near(_lost(enemy), 30.0, "the bite itself as ever")
	enemy.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(_lost(enemy), 30.0 + FIST * (1.0 + more), "level %d: a punch of 10" % level)
	await seconds(4.0)
	enemy.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(_lost(enemy), 30.0 + FIST * (2.0 + more), "in 4 s it is over")
	enemy.queue_free()


func test_a_boss_is_slammed_and_shocked_and_not_drawn() -> bool:
	_stage([&"harpoon_drag", &"harpoon_current", &"harpoon_barbs"])
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.position = Vector3(0.0, 0.0, -7.0)
	add_node(boss)
	boss.health.set_max_hp(5000.0)
	boss.health.reset()
	await _fire()
	await seconds(6.0)
	check(_off(boss) < 4.0, "control: he is drawn to it: %.2f" % _off(boss))
	check_near(_lost(boss), 30.0 + 15.0 + 18.0 + 12.0 + 30.0, "the bite, both slams, the current, the whole wound", 0.1)
	return true


func test_the_reload_on_a_death_once_in_five_seconds() -> bool:
	_stage([&"harpoon_reload"])
	var first := _enemy(Vector3(0.0, 0.0, -5.0))
	await _fire()
	await seconds(1.2)
	check(_rig.drum.cooldown_left() > 0.5, "control: it lives - the recharge runs")
	var before := _rig.drum.cooldown_left()
	first.hurtbox.take_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE, _player))
	check_near(before - _rig.drum.cooldown_left(), minf(before, _rig.drum.cooldown_total() * 0.7), "it died in 3 s: 70 % back")
	_enemy(Vector3(0.0, 0.0, -5.0), 5.0)
	await seconds(_rig.drum.cooldown_left() + 0.1)
	await _fire()
	await seconds(1.5)
	check(_rig.drum.cooldown_left() > 0.0, "a second death within 5 s: not again")
	return true


## The drum holds five beside the chamber: each of the six is left out in one of the two sets at most.
func test_five_at_once() -> bool:
	await _five([&"harpoon_drag", &"harpoon_barbs", &"harpoon_current", &"harpoon_splash", &"harpoon_weak"])
	return true


func test_another_five_at_once() -> bool:
	await _five([&"harpoon_reload", &"harpoon_drag", &"harpoon_current", &"harpoon_splash", &"harpoon_weak"])
	return true


func _five(ids: Array[StringName]) -> void:
	_stage(ids)
	var near := _enemy(Vector3(0.2, 0.0, -4.0))
	var far := _enemy(Vector3(0.0, 0.0, -9.0))
	var beside := _enemy(Vector3(3.2, 0.0, -1.5))
	await _fire()
	await seconds(WHOLE_PULL)
	check(_lost(near) >= 24.0, "the drag")
	check(_lost(beside) >= 40.0, "the wide splash")
	check(beside.is_stunned(), "the current")
	if ids.has(&"harpoon_barbs"):
		check(_lost(far) > 30.0, "the wound")
	var before := far.health.hp
	far.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(before - far.health.hp, FIST * 1.25, "the mark")
	var left := _rig.drum.cooldown_left()
	far.hurtbox.take_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE, _player))
	if ids.has(&"harpoon_reload"):
		check(left - _rig.drum.cooldown_left() > 1.0, "the reload")
