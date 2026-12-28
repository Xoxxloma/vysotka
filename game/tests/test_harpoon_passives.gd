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


func _stage(ids: Array[StringName]) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player)
	var drum: Array[StringName] = [&"harpoon"]
	LoopDrum.start(_rig.drum, 5, drum + ids)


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


func test_the_drag_bites_the_farthest_and_knocks_the_rest_aside() -> bool:
	_stage([&"harpoon_drag"])
	var near := _enemy(Vector3(0.1, 0.0, -3.0))
	var middle := _enemy(Vector3(-0.1, 0.0, -6.0))
	var far := _enemy(Vector3(0.0, 0.0, -9.0))
	await _fire()
	await seconds(WHOLE_PULL)
	check(_off(far) < 2.2, "the third on the line is hooked: %.2f m off" % _off(far))
	check(far.is_stunned(), "and stunned before him")
	for passed: Enemy in [near, middle]:
		check(_lost(passed) >= 30.0, "the one it came by: 30 (%.1f)" % _lost(passed))
		check(absf(passed.global_position.x) > 1.0, "and thrown aside: %.2f m" % passed.global_position.x)
	return true


func test_the_drag_goes_on_when_the_bite_kills() -> bool:
	_stage([&"harpoon_drag"])
	var near := _enemy(Vector3(0.0, 0.0, -4.0))
	_enemy(Vector3(0.0, 0.0, -9.0), 5.0)
	await _fire()
	await seconds(WHOLE_PULL)
	check_near(_lost(near), 30.0, "the hook alone comes back through the one before it")
	return true


func test_the_drawn_hero_slams() -> bool:
	_stage([&"harpoon_drag"])
	var fused := _enemy(Vector3(0.0, 0.0, -7.0), 1000.0, FUSED_SCENE)
	await _fire()
	await seconds(WHOLE_PULL)
	check(_off(fused) < 2.5, "control: he is drawn to it")
	check_near(_lost(fused), 30.0 + 18.0, "the bite and the slam")
	return true


func test_the_barbs_wound() -> bool:
	_stage([&"harpoon_barbs"])
	var enemy := _enemy(Vector3(0.0, 0.0, -5.0))
	await _fire()
	await seconds(6.0)
	check_near(_lost(enemy), 30.0 + 30.0, "the bite, then 6 a second for 5", 0.1)
	return true


func test_the_current_stuns_those_round_the_hooked() -> bool:
	_stage([&"harpoon_current"])
	_enemy(Vector3(0.0, 0.0, -7.0))
	var beside := _enemy(Vector3(3.4, 0.0, -1.5))
	var away := _enemy(Vector3(6.5, 0.0, -1.5))
	var rooted := _enemy(Vector3(-3.0, 0.0, -1.5), 1000.0, FUSED_SCENE)
	await _fire()
	await seconds(0.6)
	check(beside.is_stunned(), "3.5 m off the hooked: it stands")
	check(not away.is_stunned(), "out of the current's reach: it does not")
	check(rooted.is_stunned() or is_equal_approx(_lost(rooted), 12.0), "stunned, or 12 for one nothing stuns")
	await seconds(1.3)
	check(not beside.is_stunned(), "1.2 s and it is over")
	return true


## Level 3's two hooks bring theirs at different times, «Дублёр»'s repeat (its every fourth shot) between them.
func test_the_current_once_a_shot_with_a_repeat_between_its_hooks() -> bool:
	_stage([&"harpoon_current", &"doubler"])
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
	check_near(await _splash_at_3m([]), 0.0, "control: 3 m off the hooked, the plain splash does not reach")
	check_near(await _splash_at_3m([&"harpoon_splash"]), 40.0, "the wide one does")
	return true


func test_the_wide_splash_where_the_bite_killed() -> bool:
	check_near(await _splash_at_3m([&"harpoon_splash"], 5.0), 40.0, "it goes off where the hooked one fell")
	return true


func test_the_weakened_takes_a_quarter_more() -> bool:
	_stage([&"harpoon_weak"])
	var enemy := _enemy(Vector3(0.0, 0.0, -5.0))
	await _fire()
	await seconds(0.5)
	check_near(_lost(enemy), 30.0, "the bite itself as ever")
	enemy.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(_lost(enemy), 30.0 + FIST * 1.25, "a punch of 10: 12.5")
	await seconds(4.0)
	enemy.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(_lost(enemy), 30.0 + FIST * 2.25, "in 4 s it is over")
	return true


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
	check_near(_lost(boss), 30.0 + 18.0 + 12.0 + 30.0, "the bite, the slam, the current, the whole wound", 0.1)
	return true


func test_the_reload_on_a_death_once_in_five_seconds() -> bool:
	_stage([&"harpoon_reload"])
	var first := _enemy(Vector3(0.0, 0.0, -5.0))
	await _fire()
	await seconds(1.2)
	check(_rig.drum.cooldown_left() > 0.5, "control: it lives - the recharge runs")
	first.hurtbox.take_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE, _player))
	check_near(_rig.drum.cooldown_left(), 0.0, "it died in 3 s: charged")
	_enemy(Vector3(0.0, 0.0, -5.0), 5.0)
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
	check(_lost(near) >= 30.0, "the drag")
	check(_lost(beside) >= 40.0, "the wide splash")
	check(beside.is_stunned(), "the current")
	if ids.has(&"harpoon_barbs"):
		check(_lost(far) > 30.0, "the wound")
	var before := far.health.hp
	far.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(before - far.health.hp, FIST * 1.25, "the mark")
	far.hurtbox.take_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE, _player))
	await seconds(0.3)
	if ids.has(&"harpoon_reload"):
		check_near(_rig.drum.cooldown_left(), 0.0, "the reload")
