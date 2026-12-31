## Rules §8яс.11, §8яс.11а: the heavyweight's cards and the neutral two (run/cards/heavy.gd, neutral.gd),
## each at power 1.5 and 1 - «Торсион», «Молот», «Ответка», «Неваляшка», «Тяжёлая рука» (§8ящ.3),
## «Разгон», «Старьёвщик».
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_heavy_cards44"
const Tumbler := preload("res://player/tumbler.gd")
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"dash", &"punch", &"grab"]
## The numbers their lines say: [at power 1.5 (the game), at power 1].
const NUMBERS: Dictionary[StringName, Array] = {
	&"torsion": [["2,5", "80", "1,5"], ["2,5", "53", "1,33"]],
	&"hammer": [["70"], ["47"]],
	&"payback": [["4", "100"], ["4", "67"]],
	&"tumbler": [["0,5", "20", "3", "20"], ["0,5", "13", "3", "13"]],
	&"scavenger": [["20"], ["13"]],
}
const SAID := preload("res://tests/stubs/said.gd")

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
	Tuning.add_modifier(SOURCE, CardMarks.STEP_KEY, Tuning.Op.SET, 2.0)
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
		Tuning.add_modifier(SOURCE, CardMarks.POWER, Tuning.Op.SET, power)
		for id: StringName in NUMBERS:
			check_eq(SAID.numbers(Upgrades.line(id)), NUMBERS[id][0 if power > 1.0 else 1], "§8яс.11 «%s» at power %s: its numbers" % [StyleCards.title(id), power])
		Tuning.remove_modifiers(SOURCE)
	check(StyleCards.is_rung(&"heavy_hand") and StyleCards.style_of(&"heavy_hand") == Styles.HEAVY, "«Тяжёлая рука» the heavyweight's rung")
	for id: StringName in [&"torsion", &"hammer", &"payback", &"tumbler"]:
		check_eq(StyleCards.style_of(id), Styles.HEAVY, "«%s» the heavyweight's" % StyleCards.title(id))
		check(Upgrades.LEVELS.has_levels(id), "task 67 «%s»: three levels (the «Раз» gone)" % StyleCards.title(id))
	return true


func test_torsion_the_strike_heavier_by_the_time() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, CardMarks.POWER, Tuning.Op.SET, 1.5)
	var creep := _enemy(Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	Upgrades.apply({&"torsion": 1})
	# §8ящ.3: the loop's strike is the solo blow, 30.
	var blow := Strike.TUNING[&"strike/solo_damage"]
	check(_strike.try_strike(), "the first")
	await seconds(_strike.windup() + 0.05)
	check_near(_lost(creep), blow * 1.8, "«Торсион» level 1: no strong strike before it - +80 % (30 -> 54)", 0.01)
	check(not _strike.try_strike(), "«Довесок» gone: no second strike in its pause")
	# As soon as the pause (1 s, §8ящ.3) lets him, the windup 0.25 s on: 1.5 s of 2.5 since the blow.
	await seconds(1.2)
	var before := _lost(creep)
	check(_strike.try_strike(), "the second after the pause")
	await seconds(_strike.windup() + 0.05)
	check_near(_lost(creep) - before, blow * (1.0 + 0.8 * 1.5 / 2.5), "the next as soon as it may: +48 % (44)", 0.8)
	return true


func test_hammer_strikes_the_ring_round_him() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	var front := _enemy(Vector3(0.0, 0.0, -1.5))
	var behind := _enemy(Vector3(0.0, 0.0, 2.0))
	var far := _enemy(Vector3(4.0, 0.0, 3.6))
	await physics_frames(3)
	Upgrades.apply({&"hammer": 1})
	var spot := behind.global_position
	check(_strike.try_strike(), "the strike")
	await seconds(_strike.windup() + 0.1)
	var blow := Strike.TUNING[&"strike/solo_damage"]
	check_near(_lost(front), blow, "§8яс.11 the arc's: the blow alone (30, §8ящ.3)", 0.01)
	check_near(_lost(behind), blow * Upgrades.powered_at(&"upgrade/hammer", 1), "«Молот»: 2 m behind him its share of it", 0.01)
	check_eq(_lost(far), 0.0, "past 4.5 m: none")
	check(Flat.of(behind.global_position).distance_to(Flat.of(spot)) < 0.05, "no push")
	return true


## Rules §8яс.11: 70 / 80 / 90 % of the blow within 4.5 / 5 / 5.5 m (to a body's edge).
func test_hammer_s_ring_by_its_levels() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	var blow := Strike.TUNING[&"strike/solo_damage"]
	for level: int in [1, 2, 3]:
		var share: float = [0.7, 0.8, 0.9][level - 1]
		Upgrades.apply({&"hammer": level})
		var by_level: Array[Enemy] = [_enemy(Vector3(0.0, 0.0, 4.7)), _enemy(Vector3(5.2, 0.0, 0.0)), _enemy(Vector3(-5.7, 0.0, 0.0))]
		var far := _enemy(Vector3(-4.6, 0.0, 4.6))
		await physics_frames(3)
		check(_strike.try_strike(), "level %d: the strike" % level)
		await seconds(_strike.windup() + 0.05)
		for i in by_level.size():
			check_near(_lost(by_level[i]), blow * share if level > i else 0.0, "level %d: %.1f m off - from level %d" % [level, 4.7 + 0.5 * i, i + 1], 0.01)
		check_near(_lost(far), 0.0, "level %d: 6.5 m off none" % level)
		for enemy: Enemy in by_level + [far]:
			enemy.free()
		await seconds(1.2)
	return true


func test_payback_the_next_four_swings() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	var creep := _enemy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(3)
	Upgrades.apply({&"payback": 1})
	var share := Upgrades.powered_at(&"upgrade/payback", 1)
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
	var tumbler := _player.get_node(^"Tumbler") as Tumbler
	await seconds(0.3)
	check(not tumbler.is_standing(), "not before 0.5 s")
	await seconds(0.3)
	check(tumbler.is_standing(), "§8яс.11 still 0.5 s: he stands")
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), Upgrades.powered_at(&"upgrade/tumbler_taken", 1), "the damage he takes by the card")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.0, "81.3: the fists' as ever (its share gone)")
	_player.velocity = Vector3.ZERO
	_player.apply_knockback(Vector3(8.0, 0.0, 0.0))
	check(_player.velocity.length() < 0.01, "no push moves him")
	check(_strike.try_strike(), "a strike's windup")
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 8.0))
	check(_strike.is_winding_up(), "a push of 8 m/s breaks it off no more")
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 0.0, HitInfo.TAG_MOP))
	check(not _strike.is_winding_up(), "the mop still does (BREAK_TAGS)")
	Input.action_press(&"move_right")
	await physics_frames(2)
	check(not tumbler.is_standing(), "moving: no stand")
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
	check_near(_fists.tune(&"player/dash_strike_knockback"), Fists.TUNING[&"player/dash_strike_knockback"], "the strike out of a dash keeps its own push")
	return true


## The amount of the series' third punch by the cards `taken`, on `creep`.
func _third(taken: Dictionary, creep: Enemy) -> float:
	Upgrades.apply(taken)
	await seconds(1.5)
	var before := 0.0
	for i in 3:
		creep.global_position = Vector3(0.0, 0.0, -1.2)
		before = _lost(creep)
		await _swing()
		await seconds(0.32)
	return _lost(creep) - before


## The third punch +50 / +75 / +100 %, over «Тяжёлая рука»'s ×2 whichever came first.
func test_razgon_the_third_punch_heavier() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	var creep := _enemy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(3)
	var third := await _third({}, creep)
	check_near(third, 15.0, "control: without it 15", 0.01)
	for level: int in [1, 2, 3]:
		var more: float = [1.5, 1.75, 2.0][level - 1]
		check_near(await _third({&"windup": level}, creep), third * more, "level %d: the third" % level, 0.01)
	check_near(await _third({&"windup": 3, &"heavy_hand": 1}, creep), third * 4.0, "with «Тяжёлая рука»", 0.01)
	check_near(await _third({&"heavy_hand": 1, &"windup": 3}, creep), third * 4.0, "the other way round", 0.01)
	return true


## The slam an enemy's flight ends in +60 / +80 / +100 % of the hero's push, a stranger's as ever.
func test_hydraulics_the_slams_of_his_pushes() -> bool:
	_begin()
	for level: int in [0, 1, 2, 3]:
		Upgrades.apply({&"hydraulics": level} if level > 0 else {})
		for by: Node in [_player, null]:
			var flyer := _enemy(Vector3(3.0, 0.0, 0.0))
			var victim := _enemy(Vector3(4.2, 0.0, 0.0))
			await physics_frames(2)
			flyer.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE if by != null else HitInfo.KIND_AREA, by, Vector3.RIGHT, 12.0))
			await physics_frames(20)
			var slam := _lost(victim)
			check(slam >= 30.0, "control: a slam of 30 and over")
			if by == null:
				check(slam <= 45.0, "level %d: no push of his - the wall's own (%.1f)" % [level, slam])
			else:
				var more: float = [1.0, 1.6, 1.8, 2.0][level]
				check(slam >= 30.0 * more and slam <= 45.0 * more, "level %d: ×%.1f (%.1f)" % [level, more, slam])
			for enemy: Enemy in [flyer, victim]:
				enemy.free()
	return true


func test_razgon_the_third_punch_s_recovery() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, CardMarks.POWER, Tuning.Op.SET, 1.5)
	Upgrades.apply({&"windup": 1})
	check_near(Fists.recovery(), 0.45 * 0.45, "§8яс «Разгон»: 0.45 -> 0.20 s (−55 %)", 0.001)
	Upgrades.apply({&"windup": 2})
	check_near(Fists.recovery(), 0.45 * 0.3, "task 67 ур. 2: −70 % (0.135 s)", 0.001)
	Tuning.add_modifier(SOURCE, &"fists/finisher_recovery", Tuning.Op.SET, 0.01)
	check_near(Fists.recovery(), Fists.MIN_RECOVERY, "never under 0.05 s (the lead: a floor of the code)")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, CardMarks.POWER, Tuning.Op.SET, 1.5)
	Upgrades.apply({&"windup": 2})
	check_near(_strike.windup(), Strike.TUNING[&"strike/windup"], "the strike's windup untouched")
	return true


func test_scavenger_more_scrap() -> bool:
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4406)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director := _scene.get(&"director") as RunDirector
	Tuning.add_modifier(SOURCE, CardMarks.POWER, Tuning.Op.SET, 1.5)
	Upgrades.apply({&"scavenger": 1})
	var before := director.run.scrap
	director.add_scrap(10)
	check_eq(director.run.scrap - before, 12, "§8яс.11 «Старьёвщик»: 10 -> 12")
	before = director.run.scrap
	for i in 5:
		director.add_scrap(1)
	check_eq(director.run.scrap - before, 6, "five ones: +1 more, the fractions carried on")
	Upgrades.clear()
	before = director.run.scrap
	director.add_scrap(10)
	check_eq(director.run.scrap - before, 10, "without it: as ever")
	return true


## «Заявка» gone with no card in its place, and «Модернизация» gone from the choice - neither a card
## nor in any pool.
func test_no_request_and_no_refine() -> bool:
	Tuning.add_modifier(SOURCE, CardMarks.STEP_KEY, Tuning.Op.SET, 2.0)
	for id: StringName in [&"request", &"refine"]:
		check(not StyleCards.has(id), "task 67: no «%s» card" % id)
		check(not Upgrades.pool().has(id) and not Upgrades.candidates({}).has(id), "task 67: «%s» in no choice" % id)
	check(Upgrades.pool().has(&"servo"), "control: the neutral «Сервошарнир» in the pool")
	return true
