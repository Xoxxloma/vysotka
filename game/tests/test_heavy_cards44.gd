## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## catalog's step-2 table, the lead's answers): the heavyweight's cards and the
## neutral two (run/cards/heavy.gd, neutral.gd - dev1's) - each by its line:
##   the cards' lines at power 1.5 and 1 (the catalog's two columns);
##   «Торсион» (§8яс.11а, task 51: in «Довесок»'s place; its rule whole - test_torsion51): the
##     uncharged strike heavier by the time since the last one, no second one in the pause;
##   «Молот»: everyone within 3 m round him but the arc's takes its share of the blow, no push;
##   «Ответка»: a hit on him - the next 4 swings (landed or not) +its share; a new hit 4 again; his own not;
##   «Неваляшка»: still 0.5 s - no push moves him or breaks his windup (the heavy tags do),
##     the damage he takes by the card (task 81.3: the fists' share gone - the enemies
##     near slowed, test_shared_mechanics81); moving - as before;
##   «Тяжёлая рука»: the third punch ×2 and 17 m/s (task 66: the loop's strike, §8ящ.3), its tag the fists' (the dash's push its own);
##   «Разгон» (both steps): the third punch's recovery −55 % in the game, never under 0.05 s;
##   «Старьёвщик»: the run's scrap +20 % in the game, its fractions carried on;
##   «Заявка»: two places of the leading style in the next two choices.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_heavy_cards44"
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"dash", &"punch", &"grab"]
## The catalog's lines: [at power 1.5 (the game), at power 1].
const LINES: Dictionary[StringName, Array] = {
	&"torsion": ["Сильный удар копит урон, пока им не бьют: за 4 с — до +60%. По оглушённому — ×1,5.", "Сильный удар копит урон, пока им не бьют: за 4 с — до +40%. По оглушённому — ×1,33."],
	&"hammer": ["Сильный удар задевает и всех в 3 м вокруг: 25% урона, без отброса.", "Сильный удар задевает и всех в 3 м вокруг: 17% урона, без отброса."],
	&"payback": ["После удара по герою 4 следующих взмаха кулаком — урон +100%.", "После удара по герою 4 следующих взмаха кулаком — урон +67%."],
	&"tumbler": ["Герой простоял 0,5 с: его не сдвинуть, входящий урон −20%, враги в 3 м замедлены на 30%.", "Герой простоял 0,5 с: его не сдвинуть, входящий урон −13%, враги в 3 м замедлены на 20%."],
	&"heavy_hand": ["Третий удар серии бьёт вдвое и отбрасывает, как сильный удар: 17 м/с.", "Третий удар серии бьёт вдвое и отбрасывает, как сильный удар: 17 м/с."],
	&"scavenger": ["Весь лом за забег +20%.", "Весь лом за забег +13%."],
}

var _player: Player
var _strike: Strike
var _fists: Fists
var _scene: Node


func cleanup() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	super()


## The hero with the strong strike in the loop (no drum: every strike uncharged).
func _begin() -> void:
	Tuning.add_modifier(SOURCE, Styles.STEP_KEY, Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET))
	# Every hit on him lands (no i-frames between the test's hits).
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3.FORWARD)
	_strike = _player.weapon_mount.get_node(^"Strike") as Strike
	_fists = _player.weapon_mount.get_node(^"Fists") as Fists


## A creep that stands where it is put, `hp` of health.
func _enemy(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


## A swing of the fists and its blow (its windup and a tick).
func _swing() -> void:
	check(_fists.try_swing(), "a swing starts")
	await seconds(_fists.tune(&"fists/windup") + 0.04)


func test_the_cards_lines_at_both_powers() -> bool:
	for power: float in [1.5, 1.0]:
		Tuning.add_modifier(SOURCE, Upgrades.POWER, Tuning.Op.SET, power)
		for id: StringName in LINES:
			var expected: String = LINES[id][0 if power > 1.0 else 1]
			check_eq(Upgrades.line(id), expected, "§8яс.11 «%s» at power %s: the catalog's line" % [StyleCards.title(id), power])
			if power > 1.0:
				check_eq(Upgrades.line(id), str(StyleCards.row(id).get("text", "")), "and its row's text")
		Tuning.remove_modifiers(SOURCE)
	check(StyleCards.is_rung(&"heavy_hand") and StyleCards.style_of(&"heavy_hand") == Styles.HEAVY, "«Тяжёлая рука» the heavyweight's rung")
	for id: StringName in [&"torsion", &"hammer", &"payback", &"tumbler"]:
		check_eq(StyleCards.style_of(id), Styles.HEAVY, "«%s» the heavyweight's" % StyleCards.title(id))
		check(Upgrades.LEVELS.has_levels(id), "task 67 «%s»: three levels (the «Раз» gone)" % StyleCards.title(id))
	return true


func test_torsion_the_strike_heavier_by_the_time() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, Upgrades.POWER, Tuning.Op.SET, 1.5)
	var creep := _enemy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	Upgrades.apply({&"torsion": 1})
	# §8ящ.3: the loop's strike is the solo blow, 30.
	var blow := Strike.TUNING[&"strike/solo_damage"]
	check(_strike.try_strike(), "the first")
	await seconds(_strike.windup() + 0.05)
	check_near(_lost(creep), blow * 1.6, "task 67 «Торсион» ур. 1: no strong strike before it - +60 % (30 -> 48)", 0.01)
	check(not _strike.try_strike(), "«Довесок» gone: no second strike in its pause")
	# As soon as the pause (1 s, §8ящ.3) lets him, the windup 0.25 s on: 1.5 s of 4 since the blow.
	await seconds(1.2)
	var before := _lost(creep)
	check(_strike.try_strike(), "the second after the pause")
	await seconds(_strike.windup() + 0.05)
	check_near(_lost(creep) - before, blow * (1.0 + 0.6 * 1.5 / 4.0), "the next as soon as it may: +23 % (37)", 0.8)
	return true


func test_hammer_strikes_the_ring_round_him() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	var front := _enemy(Vector3(0.0, 0.0, -1.5))
	var behind := _enemy(Vector3(0.0, 0.0, 2.0))
	var far := _enemy(Vector3(3.0, 0.0, 2.6))
	await physics_frames(3)
	Upgrades.apply({&"hammer": 1})
	var spot := behind.global_position
	check(_strike.try_strike(), "the strike")
	await seconds(_strike.windup() + 0.1)
	var blow := Strike.TUNING[&"strike/solo_damage"]
	check_near(_lost(front), blow, "§8яс.11 the arc's: the blow alone (30, §8ящ.3)", 0.01)
	check_near(_lost(behind), blow * Upgrades.powered(&"upgrade/hammer"), "«Молот»: 2 m behind him its share of it", 0.01)
	check_eq(_lost(far), 0.0, "past 3 m: none")
	check(Enemy.flat(behind.global_position).distance_to(Enemy.flat(spot)) < 0.05, "no push")
	return true


func test_payback_the_next_four_swings() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	var creep := _enemy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(3)
	Upgrades.apply({&"payback": 1})
	var share := Upgrades.powered(&"upgrade/payback")
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, creep))
	check_eq(_fists.payback_left, 4, "§8яс.11 a hit on him: 4 swings")
	var dealt: Array[float] = []
	for i in 5:
		var before := _lost(creep)
		await _swing()
		dealt.append(_lost(creep) - before)
		# Past the third punch's recovery (0.45 s), within the series' window (0.6 s).
		await seconds(0.4)
	check_near(dealt[0], 10.0 * (1.0 + share), "the first swing +its share", 0.01)
	check_near(dealt[2], 15.0 * (1.0 + share), "the third punch too", 0.01)
	check_near(dealt[3], 10.0 * (1.0 + share), "the fourth", 0.01)
	check_near(dealt[4], 10.0, "the fifth as ever", 0.01)
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, creep))
	_player.set_aim_override(Vector3.BACK)
	await _swing()
	check_eq(_fists.payback_left, 3, "a swing at the air spends one too")
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, creep))
	check_eq(_fists.payback_left, 4, "a new hit: 4 again")
	_fists.payback_left = 0
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	check_eq(_fists.payback_left, 0, "his own (a glitch's) not")
	return true


func test_tumbler_stands_still() -> bool:
	_begin()
	Upgrades.apply({&"tumbler": 1})
	var tumbler := _player.get_node(^"Tumbler")
	await seconds(0.3)
	check(not tumbler.call(&"is_standing"), "not before 0.5 s")
	await seconds(0.3)
	check(tumbler.call(&"is_standing"), "§8яс.11 still 0.5 s: he stands")
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), Upgrades.powered(&"upgrade/tumbler_taken"), "the damage he takes by the card")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.0, "81.3: the fists' as ever (its share gone)")
	_player.velocity = Vector3.ZERO
	_player.apply_knockback(Vector3(8.0, 0.0, 0.0))
	check(_player.velocity.length() < 0.01, "no push moves him")
	check(_strike.try_strike(), "a strike's windup")
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 8.0))
	check(_strike.is_winding_up(), "a push of 8 m/s breaks it off no more")
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 0.0, Boss.MOP_TAG))
	check(not _strike.is_winding_up(), "the mop still does (BREAK_TAGS)")
	Input.action_press(&"move_right")
	await physics_frames(2)
	check(not tumbler.call(&"is_standing"), "moving: no stand")
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), 1.0, "its modifiers gone")
	Input.action_release(&"move_right")
	_player.velocity = Vector3.ZERO
	_player.apply_knockback(Vector3(8.0, 0.0, 0.0))
	check(_player.velocity.length() > 7.0, "pushed again")
	return true


func test_heavy_hand_the_third_punch() -> bool:
	_begin()
	var creep := _enemy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(3)
	Upgrades.apply({&"heavy_hand": 1})
	var hits: Array[HitInfo] = []
	var heard := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == creep:
			hits.append(hit)
	Events.enemy_hit.connect(heard)
	for i in 3:
		creep.global_position = Vector3(0.0, 0.0, -1.2)
		await _swing()
		await seconds(0.32)
	Events.enemy_hit.disconnect(heard)
	check_eq(hits.size(), 3, "control: the series landed")
	if hits.size() == 3:
		check_near(hits[0].amount, 10.0, "the first as ever", 0.01)
		check_near(hits[2].amount, 30.0, "§8яс.11 the third ×2 (15 -> 30)", 0.01)
		check_near(hits[2].knockback, 17.0, "task 66: pushed 17 m/s, as the loop's strong strike (§8ящ.3)", 0.01)
		check_eq(hits[2].tag, Fists.FINISHER_TAG, "its tag the fists' (armour: one blow)")
	check_near(_fists.tune(&"fists/finisher_knockback"), 12.0, "the strike out of a dash keeps its own push")
	return true


func test_razgon_the_third_punch_s_recovery() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, Upgrades.POWER, Tuning.Op.SET, 1.5)
	Upgrades.apply({Upgrades.WINDUP: 1})
	check_near(_fists.call(&"_recovery"), 0.45 * 0.45, "§8яс «Разгон»: 0.45 -> 0.20 s (−55 %)", 0.001)
	Upgrades.apply({Upgrades.WINDUP: 2})
	check_near(_fists.call(&"_recovery"), 0.45 * 0.3, "task 67 ур. 2: −70 % (0.135 s)", 0.001)
	Tuning.add_modifier(SOURCE, &"fists/finisher_recovery", Tuning.Op.SET, 0.01)
	check_near(_fists.call(&"_recovery"), Fists.MIN_RECOVERY, "never under 0.05 s (the lead: a floor of the code)")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, Upgrades.POWER, Tuning.Op.SET, 1.5)
	Upgrades.apply({Upgrades.WINDUP: 2})
	check_near(_strike.windup(), Strike.TUNING[&"strike/windup"], "the strike's windup untouched")
	return true


func test_scavenger_more_scrap() -> bool:
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4406)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director := _scene.get(&"director") as RunDirector
	Tuning.add_modifier(SOURCE, Upgrades.POWER, Tuning.Op.SET, 1.5)
	Upgrades.apply({&"scavenger": 1})
	var before := director.run.scrap
	director._add_scrap(10)
	check_eq(director.run.scrap - before, 12, "§8яс.11 «Старьёвщик»: 10 -> 12")
	before = director.run.scrap
	for i in 5:
		director._add_scrap(1)
	check_eq(director.run.scrap - before, 6, "five ones: +1 more, the fractions carried on")
	Upgrades.clear()
	before = director.run.scrap
	director._add_scrap(10)
	check_eq(director.run.scrap - before, 10, "without it: as ever")
	return true


## Task 67 (67.2, the author: «ок»): «Заявка» gone with no card in its place, and
## «Модернизация» gone from the choice - neither a card nor in any pool.
func test_no_request_and_no_refine() -> bool:
	Tuning.add_modifier(SOURCE, Styles.STEP_KEY, Tuning.Op.SET, 2.0)
	for id: StringName in [&"request", &"refine"]:
		check(not StyleCards.has(id), "task 67: no «%s» card" % id)
		check(not Upgrades.pool().has(id) and not Upgrades.candidates({}).has(id), "task 67: «%s» in no choice" % id)
	check(Upgrades.pool().has(&"scavenger"), "control: the neutral «Старьёвщик» in the pool")
	return true
