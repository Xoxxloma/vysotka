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


func test_the_drag_knocks_aside_those_before_the_aimed_one() -> bool:
	for level in LEVELS:
		await _drag(level, 24.0 if level == 1 else 40.0)
	return true


func _drag(level: int, knock: float) -> void:
	_stage([&"harpoon_drag"], level)
	var near := _enemy(Vector3(0.1, 0.0, -3.0))
	var aimed := _enemy(Vector3(-0.1, 0.0, -6.0))
	var far := _enemy(Vector3(0.0, 0.0, -9.0))
	await _fire()
	await seconds(WHOLE_PULL)
	check(_off(aimed) < 2.2, "the one at his aim's point, 5 m, is hooked: %.2f m off" % _off(aimed))
	check(aimed.is_stunned(), "and stunned before him")
	check(_lost(near) >= knock, "level %d, the one it came by: %.0f (%.1f)" % [level, knock, _lost(near)])
	check(absf(near.global_position.x) > 1.0, "and thrown aside: %.2f m" % near.global_position.x)
	check_near(_lost(far), 0.0, "the one behind the hooked: nothing")
	for enemy: Enemy in [near, aimed, far]:
		enemy.queue_free()


func test_the_drag_goes_on_when_the_bite_kills() -> bool:
	_stage([&"harpoon_drag"])
	var near := _enemy(Vector3(0.0, 0.0, -3.0))
	_enemy(Vector3(0.0, 0.0, -6.0), 5.0)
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
	await _current(1, 8.0, 1.2)
	await _current(3, 16.0, 1.6)
	return true


## `blow` and `stun` s on each round the hooked one, an elite too.
func _current(level: int, blow: float, stun: float) -> void:
	_stage([&"harpoon_current"], level)
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	var beside := _enemy(Vector3(3.4, 0.0, -1.5))
	var splashed := _enemy(Vector3(1.9, 0.0, -1.5))
	var away := _enemy(Vector3(6.5, 0.0, -1.5))
	var elite := _enemy(Vector3(-3.0, 0.0, -1.5))
	elite.is_elite = true
	await _fire()
	await seconds(0.6)
	check(beside.is_stunned(), "3.5 m off the hooked: it stands")
	check(not away.is_stunned(), "out of the current's reach: it does not")
	check_near(_lost(beside), blow, "level %d: and it is struck" % level)
	check_near(_lost(away), 0.0, "the one out of reach is not")
	check_near(_lost(elite), blow, "level %d: an elite as anyone" % level)
	await seconds(stun - 0.5)
	check(beside.is_stunned(), "level %d: it stands %.1f s" % [level, stun])
	check(splashed.is_stunned(), "level %d: one the hook's own splash stunned stands as long" % level)
	await seconds(0.6)
	check(not beside.is_stunned(), "and it is over")
	for enemy: Enemy in [hooked, beside, splashed, away, elite]:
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


## Level 3's two hooks are one catch; «Дублёр»'s repeat (its every fourth shot) between them is another.
func test_the_catch_once_a_shot_with_a_repeat_between_its_hooks() -> bool:
	_run.upgrades = {ShooterEffects.DOUBLER: 1}
	_stage([&"harpoon_reload"])
	for step in 2:
		check(_rig.drum.drum.raise_level(&"harpoon", 3), "control: level %d" % (step + 2))
	Events.drum_changed.emit()
	# Neither dies of the bites: the repeat finds a third.
	var places: Array[Vector3] = [Vector3(0.0, 0.0, -5.0), Vector3(0.0, 0.0, -10.0), Vector3(5.0, 0.0, 0.0)]
	var bodies: Array[Enemy] = []
	for at in places:
		bodies.append(_enemy(at))
	for shot in 4:
		for index in bodies.size():
			bodies[index].clear_knockback()
			bodies[index].global_position = places[index]
			bodies[index].health.reset()
		await _fire()
		await seconds(WHOLE_PULL)
		check(_lost(bodies[0]) >= 30.0 and _lost(bodies[1]) >= 30.0, "control: shot %d hooked two" % (shot + 1))
		var back := _rig.drum.cooldown_total() - _rig.drum.cooldown_left() - WHOLE_PULL
		check_near(back, 1.6 if shot == 3 else 0.8, "shot %d" % (shot + 1), 0.05)
		_rig.drum.cut_cooldown(INF)
		await seconds(0.3)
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
	check_near(_lost(boss), 30.0 + 15.0 + 18.0 + 8.0 + 30.0, "the bite, both slams, the current, the whole wound", 0.1)
	return true


# --- the hook that calls for the fists: «Лебёдка», «С мясом» -------------------------------

## The strong strike's reach (rules §8в), to the body's edge: where the crowd is to stand by the third swing.
const STRIKE_REACH := 2.4
## Past `fists/combo_window`: each swing is the first of its series.
const APART := 0.75
## In the arc of the fists, off the hook's line.
const BY_HIM := Vector3(1.2, 0.0, -1.2)


func _swing(pause: float = 0.3) -> void:
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	while not fists.try_swing():
		await physics_frames(1)
	await seconds(pause)


func _hook_out() -> void:
	_rig.drum.cut_cooldown(INF)
	await _fire()
	await seconds(WHOLE_PULL)


## What `target`, put back in reach before each, loses to each of `count` lone punches, the plain one's share.
func _punches(target: Enemy, count: int) -> Array[float]:
	var out: Array[float] = []
	for index in count:
		target.clear_knockback()
		target.global_position = _player.global_position + BY_HIM
		await physics_frames(2)
		var before := _lost(target)
		await _swing(APART)
		out.append(snappedf((_lost(target) - before) / (Fists.blow() * PlayerDamage.scale()), 0.01))
	return out


func _turned(degrees: float, metres: float) -> Vector3:
	return AHEAD.rotated(Vector3.UP, deg_to_rad(degrees)) * metres


## Six round him out to the winch's reach: each of three swings that hit brings each by 1.5 m, none nearer than 1.2.
func test_three_swings_after_the_hook_gather_the_crowd() -> bool:
	for level in LEVELS:
		var reach := 5.0 if level == 1 else 7.0
		_stage([&"harpoon_winch"], level)
		var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
		var crowd: Array[Enemy] = []
		for index in 5:
			crowd.append(_enemy(_turned(60.0 + 60.0 * index, reach - 0.1 - 0.4 * index)))
		var beyond := _enemy(_turned(30.0, reach + 1.2))
		await _hook_out()
		var lost := crowd.map(_lost)
		for swing in 3:
			var was := crowd.map(_off)
			await _swing()
			for index in crowd.size():
				check_near(_off(crowd[index]), maxf((was[index] as float) - 1.5, 1.2), "level %d, swing %d, one %.1f m off" % [level, swing + 1, was[index]], 0.2)
		for enemy: Enemy in crowd + ([hooked] as Array[Enemy]):
			check(_off(enemy) <= STRIKE_REACH + enemy.body_radius, "level %d: in the strong strike's reach: %.2f m" % [level, _off(enemy)])
		check_eq(crowd.map(_lost), lost, "level %d: the winch strikes nobody" % level)
		check(not crowd.any(func(enemy: Enemy) -> bool: return enemy.is_stunned()), "level %d: nor stuns" % level)
		check_near(_off(beyond), reach + 1.2, "level %d: past its reach he stands" % level, 0.05)
		crowd[0].global_position = _turned(90.0, 3.5)
		await _swing()
		check_near(_off(crowd[0]), 3.5, "level %d: the fourth swing pulls no more" % level, 0.05)
		_clear()
	return true


func _clear() -> void:
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()


## «Тяжёлая рука»'s push of the third punch, far over the plain one's, does not send the crowd off.
func test_the_swing_s_own_push_does_not_undo_the_pull() -> bool:
	_stage([&"harpoon_winch"])
	Upgrades.apply({&"heavy_hand": 1})
	check(Fists.finisher_push() > Tuning.f(&"fists/finisher_knockback", Fists.TUNING[&"fists/finisher_knockback"]), "control: the card's push")
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	var beside := _enemy(_turned(-40.0, 2.1))
	await _hook_out()
	for swing in 3:
		await _swing()
	check(_lost(beside) > 40.0, "control: the punches reach him")
	check_near(_off(hooked), 1.2, "the hooked one", 0.2)
	check_near(_off(beside), 1.2, "one beside him", 0.2)
	Upgrades.clear()
	return true


func test_a_miss_and_time_spend_none_and_a_shot_makes_them_three_again() -> bool:
	_stage([&"harpoon_winch", &"harpoon_flesh"])
	var target := _enemy(Vector3(0.0, 0.0, -7.0))
	var far := _enemy(_turned(90.0, 3.5))
	await _hook_out()
	target.global_position = Vector3(0.0, 0.0, 9.0)
	await physics_frames(2)
	for swing in 2:
		await _swing(APART)
	await seconds(5.0)
	check_near(_off(far), 3.5, "a miss pulls nobody", 0.05)
	check_eq(await _punches(target, 2), [2.0, 1.0] as Array[float], "«С мясом»: it waited for the blow that hit")
	check(_off(far) < 1.5, "«Лебёдка» too: %.2f m" % _off(far))
	target.global_position = Vector3(0.0, 0.0, -7.0)
	await _hook_out()
	var pulls := 0
	for swing in 5:
		far.global_position = _turned(90.0, 3.5)
		await _punches(target, 1)
		pulls += int(_off(far) < 3.0)
	check_eq(pulls, 3, "one left and three laid: three")
	return true


## The brute half of the way; the fused, a boss's body where they stand.
func test_whom_the_winch_moves() -> bool:
	_stage([&"harpoon_winch"])
	_enemy(Vector3(0.0, 0.0, -7.0))
	var brute := _enemy(_turned(90.0, 3.8), 1000.0, BRUTE_SCENE)
	var fused := _enemy(_turned(180.0, 3.5), 1000.0, FUSED_SCENE)
	var boss := _enemy(_turned(270.0, 3.8))
	boss.traits.append(Traits.BOSS_BODY)
	await _hook_out()
	var from := _off(brute)
	await _swing()
	check_near(_off(brute), from - 0.75, "the brute", 0.15)
	check_near(_off(fused), 3.5, "the fused", 0.05)
	check_near(_off(boss), 3.8, "a boss", 0.05)
	return true


func test_winched_over_a_pit_they_fall() -> bool:
	var layout := RoomLayout.new()
	layout.id = &"pit_room"
	layout.size = Vector2(20.0, 20.0)
	layout.shaft = Rect2(1.6, -1.0, 1.6, 2.0)
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	_stage([&"harpoon_winch"])
	_enemy(Vector3(0.0, 0.0, -7.0))
	var enemy := _enemy(Vector3(3.8, 0.0, 0.0))
	await _hook_out()
	check(is_instance_valid(enemy) and not enemy.health.is_dead(), "control: he stands behind the pit")
	await _swing()
	check(not is_instance_valid(enemy) or enemy.health.is_dead(), "a pit on his way takes him")
	return true


## «Растолкал»: whom the strong strike sent off flies on, a swing after it takes none back.
func test_the_strong_strike_s_push_is_not_taken_back() -> bool:
	_stage([&"harpoon_winch"])
	var hooked := _enemy(Vector3(0.0, 0.0, -7.0))
	await _hook_out()
	var strike := _player.get_node(^"WeaponMount/Strike") as Strike
	check(strike.try_strike(), "control: the strong strike")
	while not hooked.is_knocked():
		await physics_frames(1)
	var beside := _enemy(BY_HIM)
	var before := _lost(hooked)
	await _swing(0.6)
	check(_lost(hooked) > before and _lost(beside) > 0.0, "control: a swing right after hits him and another")
	check(_off(hooked) > 3.0, "he flies on: %.2f m" % _off(hooked))
	check(_off(beside) < 1.5, "control: the swing pulled: %.2f m" % _off(beside))
	return true


## No blow: one winched into a shield does not break it, and with «Чапаев» he knocks nobody down.
func test_the_winched_knock_into_nobody() -> bool:
	_stage([&"harpoon_winch"])
	_enemy(Vector3(0.0, 0.0, -7.0))
	var holder := _enemy(_turned(120.0, 2.9))
	var behind := _enemy(_turned(120.0, 3.8))
	var shield := EliteShield.give(holder)
	await _hook_out()
	check(shield.is_intact(), "control: the hook left the shield")
	for swing in 2:
		await _swing()
	check(_off(behind) < 2.6, "control: the swings pulled: %.2f m" % _off(behind))
	check(shield.is_intact(), "one winched into it breaks no shield")
	_clear()
	_run.upgrades[&"chapaev"] = 1
	Upgrades.apply({&"chapaev": 1})
	_stage([&"harpoon_winch"])
	_enemy(Vector3(0.0, 0.0, -7.0))
	var beside: Array[Enemy] = [_enemy(_turned(120.0, 2.9)), _enemy(_turned(120.0, 3.8))]
	await _hook_out()
	# «Чапаев» is of those the hero has pushed.
	for enemy in beside:
		enemy.apply_knockback(Vector3.RIGHT * 0.1, _player)
	await _swing()
	check(_off(beside[1]) < 2.6, "control: the swing pulled: %.2f m" % _off(beside[1]))
	check_eq(beside.map(_lost), [0.0, 0.0], "«Чапаев»: nobody hurt")
	check(not beside.any(func(enemy: Enemy) -> bool: return enemy.is_stunned()), "nor knocked down")
	Upgrades.clear()
	return true


## The hook killed: three swings that hit, 100 or 150 % harder; it did not: one.
func test_the_flesh_charges_three_for_a_kill_and_one_else() -> bool:
	for level in LEVELS:
		var harder := 2.0 if level == 1 else 2.5
		_stage([&"harpoon_flesh"], level)
		var target := _enemy(BY_HIM)
		check_eq(await _punches(target, 1), [1.0] as Array[float], "control: a plain punch")
		var hooked := _enemy(Vector3(0.0, 0.0, -6.0), 10.0)
		await _hook_out()
		check(not is_instance_valid(hooked) or hooked.health.is_dead(), "control: the bite killed")
		check_eq(await _punches(target, 4), [harder, harder, harder, 1.0] as Array[float], "level %d: a kill" % level)
		_enemy(Vector3(0.0, 0.0, -6.0))
		await _hook_out()
		check_eq(await _punches(target, 2), [harder, 1.0] as Array[float], "level %d: no kill" % level)
		_clear()
	return true


## More left than the new hook gives: it stays; a hook at nobody gives none.
func test_the_flesh_keeps_the_larger_charge() -> bool:
	_stage([&"harpoon_flesh"])
	var target := _enemy(BY_HIM)
	await _hook_out()
	check_eq(await _punches(target, 1), [1.0] as Array[float], "nobody hooked: none")
	_enemy(Vector3(0.0, 0.0, -6.0), 10.0)
	await _hook_out()
	check_eq(await _punches(target, 1), [2.0] as Array[float], "control: one of three")
	_enemy(Vector3(0.0, 0.0, -6.0))
	await _hook_out()
	check_eq(await _punches(target, 3), [2.0, 2.0, 1.0] as Array[float], "two left, not three, not one")
	return true


func test_a_strong_strike_neither_takes_nor_spends_it() -> bool:
	_stage([&"harpoon_flesh"])
	var target := _enemy(BY_HIM)
	var strike := _player.get_node(^"WeaponMount/Strike") as Strike
	var struck: Array[float] = []
	for charged: bool in [false, true]:
		if charged:
			_enemy(Vector3(0.0, 0.0, -6.0), 10.0)
			await _hook_out()
		target.clear_knockback()
		target.global_position = BY_HIM
		await physics_frames(2)
		var before := _lost(target)
		check(strike.try_strike(), "control: the strong strike")
		await seconds(1.5)
		struck.append(_lost(target) - before)
	check(struck[0] > 0.0, "control: it lands")
	check_near(struck[1], struck[0], "as hard as ever")
	check_eq(await _punches(target, 4), [2.0, 2.0, 2.0, 1.0] as Array[float], "all three are there yet")
	return true


## The chamber's level 3 throws two hooks: either's kill makes it three.
func test_a_kill_of_either_hook_charges_three() -> bool:
	for frail in 2:
		_stage([&"harpoon_flesh"])
		for step in 2:
			check(_rig.drum.drum.raise_level(&"harpoon", 3), "control: level %d" % (step + 2))
		Events.drum_changed.emit()
		var target := _enemy(BY_HIM)
		for index in 2:
			_enemy(Vector3(0.0, 0.0, -5.0 - 3.0 * index), 10.0 if index == frail else 1000.0)
		await _hook_out()
		check_eq(await _punches(target, 4), [2.0, 2.0, 2.0, 1.0] as Array[float], "the kill of hook %d" % (frail + 1))
		_clear()
	return true


func test_the_flesh_of_a_boss_is_one_blow() -> bool:
	_stage([&"harpoon_flesh"])
	var boss := _enemy(Vector3(0.0, 0.0, -7.0), 5000.0, BOSS_SCENE)
	await _hook_out()
	check(_lost(boss) >= 30.0, "control: hooked")
	boss.queue_free()
	check_eq(await _punches(_enemy(BY_HIM), 2), [2.0, 1.0] as Array[float], "one a shot")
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
	var near := _enemy(Vector3(0.2, 0.0, -3.0))
	var far := _enemy(Vector3(0.0, 0.0, -6.0))
	var beside := _enemy(Vector3(3.2, 0.0, -1.5))
	await _fire()
	await seconds(WHOLE_PULL)
	check(_lost(near) >= 24.0, "the drag")
	check(_lost(beside) >= 40.0, "the wide splash")
	check(beside.is_stunned(), "the current")
	if ids.has(&"harpoon_barbs"):
		check(_lost(far) > 30.0, "the wound")
	if ids.has(&"harpoon_reload"):
		check_near(_rig.drum.cooldown_total() - _rig.drum.cooldown_left() - WHOLE_PULL, 0.8, "the catch", 0.05)
	var before := far.health.hp
	far.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(before - far.health.hp, FIST * 1.25, "the mark")
