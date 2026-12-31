## Rules §8яяг.17-18, 23: what «Разрядник»'s own passives take from the rest of a build - the rod, the touch, the ground,
## the heir - each alone in the drum with it, on the game's defaults; each word from a source that is not the chamber's.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const CHAIN := &"chain"
const BOLT := 23.0
const FIRM := 1.25
const SOURCE := &"test_chain_build"
## 1 and 3: the levels a number of the rules is checked at.
const LEVELS: Array[int] = [1, 2, 3]

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super()


## The drum anew with `id` alone at `level`, the bodies of before gone, the hero at the origin.
func _stage(id: StringName, level: int = 1) -> void:
	if _rig == null:
		_rig = Rig.new(self, CHAIN, [])
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()
	_rig.hold(CHAIN, [])
	_rig.hold(CHAIN, [id], level)
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hits.clear()
	await physics_frames(3)


func _boss(at: Vector3) -> Dummy:
	var out := _rig.dummy(at)
	out.traits.append(Traits.DAZE_PROOF)
	out.traits.append(Traits.BOSS_BODY)
	return out


## The strong strike landed on `enemy`, as the game tells of it.
func _strike(enemy: Enemy) -> void:
	Events.enemy_hit.emit(enemy, HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.ZERO, 0.0, HitInfo.TAG_STRIKE))


func _wall(enemy: Enemy) -> void:
	Events.wall_slammed.emit(enemy, HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.ZERO, 0.0, Enemy.WALL_TAG))


## `enemy` dead by a fist of the hero's.
func _kill(enemy: Enemy) -> void:
	enemy.hurtbox.take_hit(PlayerDamage.hit(5000.0, HitInfo.KIND_MELEE, _rig.hero, Rig.AHEAD, 0.0))


# --- «Громоотвод» -----------------------------------------------------------------------

func test_the_bolt_starts_with_the_marked() -> bool:
	for level in LEVELS:
		await _stage(&"chain_rod", level)
		var near := _rig.dummy(Vector3(0.0, 0.0, -3.0))
		var marked := _rig.dummy(Vector3(9.0, 0.0, -3.0))
		await physics_frames(2)
		_strike(marked)
		_rig.fire(CHAIN)
		check_near(Rig.lost(marked), BOLT * Rig.at_level(level, 1.8, 2.05, 2.3), "level %d: 9.5 m off, he is the first" % level, 0.01)
		check_near(Rig.lost(near), 0.0, "level %d: the nearest is 9 m from him, past a jump" % level)
		_rig.fire(CHAIN)
		check_near(Rig.lost(near), BOLT, "level %d: the mark spent, the bolt starts with the nearest" % level)
	return true


func test_one_mark_by_the_strong_strike_for_six_seconds() -> bool:
	await _stage(&"chain_rod")
	var first := _rig.dummy(Vector3(0.0, 0.0, -1.3))
	var second := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	await _rig.punch()
	_rig.fire(CHAIN)
	check_near(_rig.blows(first, CHAIN)[0], BOLT, "a fist marks nobody", 0.01)
	_strike(first)
	_strike(second)
	_rig.fire(CHAIN)
	check_near(_rig.blows(first, CHAIN)[1], BOLT, "the mark went over to the second", 0.01)
	check_near(_rig.blows(second, CHAIN)[1], BOLT * 1.8, "the second marked", 0.01)
	_strike(second)
	await _rig.wait(6.1)
	_rig.fire(CHAIN)
	check_near(_rig.blows(second, CHAIN)[2], BOLT, "over in 6 s", 0.01)
	return true


func test_a_marked_one_out_of_reach_keeps_his_mark() -> bool:
	await _stage(&"chain_rod")
	var marked := _rig.dummy(Vector3(0.0, 0.0, -11.0))
	await physics_frames(2)
	_strike(marked)
	_rig.fire(CHAIN)
	check_near(Rig.lost(marked), 0.0, "past 10 m nothing")
	marked.global_position = Vector3(0.0, 0.0, -9.0)
	await physics_frames(2)
	_rig.fire(CHAIN)
	check_near(Rig.lost(marked), BOLT * 1.8, "come nearer, he takes it", 0.01)
	return true


func test_a_marked_boss_takes_both_shares() -> bool:
	await _stage(&"chain_rod")
	var boss := _boss(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	_strike(boss)
	_rig.fire(CHAIN)
	check_near(Rig.lost(boss), BOLT * (0.8 + FIRM), "added up", 0.01)
	return true


# --- «Контакт» --------------------------------------------------------------------------

func test_a_dash_by_an_enemy_lets_the_bolt_off_again() -> bool:
	for level in LEVELS:
		var jumps := 1 + level
		await _stage(&"chain_touch", level)
		_rig.fire(CHAIN)
		var row: Array[Dummy] = []
		for index in 5:
			row.append(_rig.dummy(Vector3(1.0 + 2.0 * index, 0.0, -2.0)))
		await physics_frames(2)
		check(_rig.hero.dash_toward(Rig.AHEAD), "control: he dashes")
		await _rig.wait(0.5)
		for index in 5:
			check_near(Rig.lost(row[index]), BOLT * 0.5 if index < jumps else 0.0, "level %d: body %d" % [level, index], 0.01)
		check(not row[0].is_stunned(), "level %d: no stun" % level)
		await _rig.wait(1.2)
		_rig.hero.teleport(Vector3.ZERO)
		check(_rig.hero.dash_toward(Rig.AHEAD), "control: and again")
		await _rig.wait(0.5)
		check_near(Rig.lost(row[0]), BOLT * 0.5, "level %d: one charge" % level, 0.01)
		await _rig.wait(1.2)
	return true


func test_a_dash_by_nobody_leaves_the_charge() -> bool:
	await _stage(&"chain_touch")
	_rig.fire(CHAIN)
	_rig.fire(CHAIN)
	_rig.hero.dash_toward(Rig.AHEAD)
	await _rig.wait(1.7)
	var boss := _boss(_rig.hero.global_position + Vector3(0.5, 0.0, -2.0))
	await physics_frames(2)
	_rig.hero.dash_toward(Rig.AHEAD)
	await _rig.wait(0.5)
	check_near(Rig.lost(boss), BOLT * 0.5 * FIRM, "the next dash, by a boss: one charge of two shots", 0.01)
	return true


## One the house has grounded (§8ц.3) carries no bolt: the charge is not spent on him.
func test_a_dash_by_a_grounded_one_leaves_the_charge() -> bool:
	await _stage(&"chain_touch")
	_rig.fire(CHAIN)
	var grounded := _rig.dummy(Vector3(0.6, 0.0, -1.6))
	HouseGuard.put(grounded, CHAIN)
	await physics_frames(2)
	check(_rig.hero.dash_toward(Rig.AHEAD), "control: he dashes by him")
	await _rig.wait(1.7)
	grounded.free()
	_rig.hero.teleport(Vector3.ZERO)
	var open := _rig.dummy(Vector3(0.6, 0.0, -1.6))
	await physics_frames(2)
	check(_rig.hero.dash_toward(Rig.AHEAD), "control: and by another")
	await _rig.wait(0.5)
	check_near(Rig.lost(open), BOLT * 0.5, "the bolt goes now", 0.01)
	return true


## The chamber's flight is no dash of the player's: the charge waits.
func test_a_flight_spends_no_charge() -> bool:
	await _stage(&"chain_touch")
	_rig.fire(CHAIN)
	var enemy := _rig.dummy(Vector3(1.0, 0.0, -3.0))
	await physics_frames(2)
	_rig.fire(&"lunge")
	await _rig.wait(0.7)
	check(_rig.blows(enemy, &"chain_touch").is_empty(), "«Стриж» flies by")
	return true


# --- «Заземление» -----------------------------------------------------------------------

func test_one_sent_into_a_wall_earths_a_discharge() -> bool:
	for level in LEVELS:
		var damage := Rig.at_level(level, 14.0, 18.0, 23.0)
		await _stage(&"chain_ground", level)
		var struck := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var beside := _rig.dummy(Vector3(2.8, 0.0, -4.0))
		var far := _rig.dummy(Vector3(3.6, 0.0, -4.0))
		await physics_frames(2)
		_wall(struck)
		_wall(beside)
		check_near(Rig.lost(struck), damage, "level %d: himself, once in half a second" % level)
		check_near(Rig.lost(beside), damage, "level %d: one 2.8 m from him" % level)
		check_near(Rig.lost(far), 0.0, "level %d: one 3.6 m from him nothing" % level)
		check_near(beside.knockback_velocity().length(), 0.0, "level %d: no push" % level)
		await _rig.wait(0.6)
		_wall(struck)
		check_near(Rig.lost(struck), damage * 2.0, "level %d: and again" % level)
	return true


func test_the_strong_strike_earths_a_boss_alone() -> bool:
	await _stage(&"chain_ground")
	var plain := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	var boss := _boss(Vector3(8.0, 0.0, 0.0))
	await physics_frames(2)
	_strike(plain)
	check_near(Rig.lost(plain), 0.0, "one that flies: the strike alone earths nothing")
	_strike(boss)
	check_near(Rig.lost(boss), 14.0, "a boss")
	return true


# --- «Наследство» -----------------------------------------------------------------------

func test_a_weakened_one_s_death_strikes_the_two_nearest() -> bool:
	for level in LEVELS:
		var damage := Rig.at_level(level, 14.0, 18.0, 23.0)
		await _stage(&"chain_heir", level)
		var dead := _rig.dummy(Vector3(0.0, 0.0, -3.0))
		var third := _rig.dummy(Vector3(-4.5, 0.0, -3.0))
		var second := _rig.dummy(Vector3(-4.0, 0.0, -3.0))
		var first := _rig.dummy(Vector3(3.0, 0.0, -3.0))
		await physics_frames(2)
		dead.slow(5.0, 0.5)
		_kill(dead)
		for heir: Dummy in [first, second]:
			check_near(Rig.lost(heir), damage, "level %d: each of the two the whole of it" % level)
			check(heir.is_stunned(), "level %d: and stunned" % level)
		check_near(Rig.lost(third), 0.0, "level %d: the third nothing" % level)
		check(not third.is_stunned(), "level %d: nor a stun" % level)
		await _rig.wait(1.1)
		check(not first.is_stunned() and not second.is_stunned(), "level %d: 1 s" % level)
	return true


## One there is takes one blow, whoever stands past 6 m.
func test_the_only_one_near_is_struck_once() -> bool:
	await _stage(&"chain_heir")
	var dead := _rig.dummy(Vector3(0.0, 0.0, -3.0))
	var near := _rig.dummy(Vector3(5.8, 0.0, -3.0))
	var far := _rig.dummy(Vector3(-6.2, 0.0, -3.0))
	await physics_frames(2)
	dead.slow(5.0, 0.5)
	_kill(dead)
	check_eq(_rig.blows(near, &"chain_heir").size(), 1, "5.8 m off: one blow")
	check_near(Rig.lost(near), 14.0, "of the usual damage")
	check_near(Rig.lost(far), 0.0, "6.2 m off: nothing")
	check(not far.is_stunned(), "nor a stun")
	return true


## A room full of weakened ones, all about to die: one death takes two of them, no wave of stuns over the room, one sound.
func test_a_crowd_loses_two_a_death() -> bool:
	for hp: float in [Rig.TOUGH, 10.0]:
		await _stage(&"chain_heir")
		var middle := Vector3(0.0, 0.0, -10.0)
		var dead := _rig.dummy(middle)
		var crowd: Array[Dummy] = []
		for index in 14:
			crowd.append(_rig.dummy(middle + Vector3(1.5 + 0.9 * index, 0.0, 0.0).rotated(Vector3.UP, 2.4 * index), hp))
		await physics_frames(2)
		dead.slow(5.0, 0.5)
		for body in crowd:
			body.slow(5.0, 0.5)
		var sounds: Array[StringName] = []
		var heard := func(event: StringName, _at: Vector3) -> void: sounds.append(event)
		Events.sfx.connect(heard)
		_kill(dead)
		Events.sfx.disconnect(heard)
		for index in crowd.size():
			var body := crowd[index]
			check_eq(_rig.blows(body, &"chain_heir").size(), 1 if index < 2 else 0, "hp %d: body %d" % [hp, index])
			check_eq(body.is_stunned() and not body.health.is_dead(), index < 2 and hp > 15.0, "hp %d: body %d stunned" % [hp, index])
		check_eq(sounds.count(&"shock_hit"), 1, "hp %d: one sound for both" % hp)
	return true


func test_a_whole_one_and_one_far_off_leave_nothing() -> bool:
	await _stage(&"chain_heir")
	var whole := _rig.dummy(Vector3(0.0, 0.0, -3.0))
	var other := _rig.dummy(Vector3(2.0, 0.0, -3.0))
	await physics_frames(2)
	_kill(whole)
	check_near(Rig.lost(other), 0.0, "not weakened: nothing")
	var far := _rig.dummy(Vector3(0.0, 0.0, -9.5))
	await physics_frames(2)
	far.slow(5.0, 0.5)
	_kill(far)
	check_near(Rig.lost(other), 0.0, "6.8 m off: nothing")
	return true


## Its own blow calls it on no further; a boss takes the damage too.
func test_the_dead_of_the_charge_leave_none() -> bool:
	await _stage(&"chain_heir")
	var first := _rig.dummy(Vector3(0.0, 0.0, -3.0))
	var second := _rig.dummy(Vector3(1.0, 0.0, -3.0), 10.0)
	var boss := _boss(Vector3(2.0, 0.0, -3.0))
	var fourth := _rig.dummy(Vector3(3.0, 0.0, -3.0))
	await physics_frames(2)
	first.slow(5.0, 0.5)
	second.slow(5.0, 0.5)
	_kill(first)
	check(second.health.is_dead(), "control: the nearest died of it")
	check_near(Rig.lost(boss), 14.0, "the second, a boss: his own blow alone")
	await _rig.wait(0.6)
	check_near(Rig.lost(fourth), 0.0, "the nearest's death leaves nothing")
	return true


func test_two_deaths_at_once_are_one_charge() -> bool:
	await _stage(&"chain_heir")
	var heir := _rig.dummy(Vector3(0.0, 0.0, -5.0))
	var dying: Array[Dummy] = []
	for index in 3:
		dying.append(_rig.dummy(Vector3(1.0 + index, 0.0, -3.0)))
	await physics_frames(2)
	for body in dying:
		body.slow(5.0, 0.5)
	_kill(dying[0])
	var after := Rig.lost(heir)
	_kill(dying[1])
	check_near(Rig.lost(heir), after, "the second death within half a second: nothing")
	await _rig.wait(0.6)
	_kill(dying[2])
	check_near(Rig.lost(heir), after + 14.0, "half a second later: again")
	return true


## The hero's bolt kills one weakened of two in its way, the first or the second; the other, his heir, stands `sec` s
## since: the longer of the shot's stuns, whichever came first.
func _bolt_leaves(dying_first: bool, held: Array[StringName], sec: float) -> void:
	await _stage(&"chain_heir")
	_rig.hold(CHAIN, held)
	var near := _rig.dummy(Vector3(0.0, 0.0, -3.0), 5.0 if dying_first else Rig.TOUGH)
	var far := _rig.dummy(Vector3(0.0, 0.0, -6.0), Rig.TOUGH if dying_first else 5.0)
	var dying := near if dying_first else far
	var heir := far if dying_first else near
	await physics_frames(2)
	dying.slow(5.0, 0.5)
	_rig.fire(CHAIN)
	var said := "%s, the dead %s" % [held, "first" if dying_first else "second"]
	check(dying.health.is_dead(), "control: the bolt's own dead (%s)" % said)
	check_eq([_rig.blows(heir, CHAIN).size(), _rig.blows(heir, &"chain_heir").size()], [1, 1], "control: the bolt and the charge (%s)" % said)
	await _rig.wait(sec - 0.2)
	check(heir.is_stunned(), "%s s of the longer stun hold him (%s)" % [sec, said])
	await _rig.wait(0.4)
	check(not heir.is_stunned(), "and no longer (%s)" % said)


## Rules §8яяг.18: the bolt and the stun of its own dead's heirs are one shot, in either order - with «Судорога» its 2.5 s
## hold, not the charge's 1 s.
func test_the_bolt_and_its_dead_s_charge_are_one_shot() -> bool:
	for dying_first: bool in [true, false]:
		await _bolt_leaves(dying_first, [&"chain_heir"], 1.0)
		await _bolt_leaves(dying_first, [&"chain_heir", &"chain_hold"], 2.5)
		# The charge the longer of the two: it too holds whichever came first.
		Tuning.add_modifier(SOURCE, &"chain_heir/stun", Tuning.Op.SET, 2.6)
		await _bolt_leaves(dying_first, [&"chain_heir"], 2.6)
		Tuning.remove_modifiers(SOURCE)
	return true


## A death by a fist a moment after the bolt is no blow of its shot: the common limit keeps the heir's stun as it was.
func test_a_fist_s_dead_is_not_of_the_bolt() -> bool:
	await _stage(&"chain_heir")
	var dying := _rig.dummy(Vector3(0.0, 0.0, -3.0))
	var heir := _rig.dummy(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_rig.fire(CHAIN)
	check(heir.is_stunned(), "control: the bolt held him")
	await _rig.wait(0.7)
	check(dying.is_weakened(), "control: weakened by the bolt still")
	_kill(dying)
	check_eq(_rig.blows(heir, &"chain_heir").size(), 1, "control: the charge")
	await _rig.wait(0.5)
	check(not heir.is_stunned(), "the bolt's 1 s alone")
	return true


## Rules §8яяг.18: the passives stun one body no oftener than every 3 s; the damage has no such limit.
func test_the_heirs_keep_the_common_limit_of_stuns() -> bool:
	await _stage(&"chain_heir")
	var heirs: Array[Dummy] = [_rig.dummy(Vector3(1.0, 0.0, -5.0)), _rig.dummy(Vector3(-1.0, 0.0, -5.0))]
	var stunned: Array[bool] = [true, false, true]
	for turn in stunned.size():
		var dead := _rig.dummy(Vector3(0.0, 0.0, -3.0))
		await physics_frames(2)
		dead.slow(5.0, 0.5)
		_kill(dead)
		for heir in heirs:
			check_near(Rig.lost(heir), 14.0 * (turn + 1), "death %d: the damage" % (turn + 1))
			check_eq(heir.is_stunned(), stunned[turn], "death %d: stunned" % (turn + 1))
		await _rig.wait(1.5 if turn == 0 else 2.7)
	return true
