## Task 10 (rules §7, §8в.15; R-52): the jumper and the kamikaze as grey
## capsules, by the numbers of §7. The jumper hops 6-10 m off, leaps with a
## token every 3 s: its aim follows the hero 0.5 s and freezes 0.3 s before the
## landing, 15 in the circle of 2 m; nothing breaks the flight; stuck 1 s after,
## grabbed only then. The kamikaze: lit by the hero within 2.5 m, by any damage
## or by the grab; 1.2 s, then 30 and 14 m/s to the hero within 3.5 m (its own
## spared: task 110, `enemy/friendly_fire` 0);
## killed lit - at once; down a pit - for nothing; knocked - where the fuse ends.
## And the tier's late specials: 1-2 a fight or a horde in the second half.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const JUMPER_SCENE := preload("res://enemies/jumper.tscn")
const KAMIKAZE_SCENE := preload("res://enemies/kamikaze.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_specials"

var _player: Player
var _taken: Array[HitInfo] = []


func _begin(hero_at: Vector3 = Vector3.ZERO) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	AttackTokens.clear()
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero_at
	add_node(_player)
	_taken = []
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _taken.append(hit))


func _end() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()


func _enemy(scene: PackedScene, at: Vector3, target: Node3D = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _damage_taken() -> float:
	var total := 0.0
	for hit in _taken:
		total += hit.amount
	return total


func test_the_numbers_are_the_rules() -> bool:
	var jumper: Dictionary[StringName, float] = {
		&"jumper/hp": 35.0, &"jumper/speed": 6.0, &"jumper/keep_min": 6.0, &"jumper/keep_max": 10.0,
		&"jumper/leap_cooldown": 3.0, &"jumper/aim_follow": 0.5, &"jumper/aim_lock": 0.3,
		&"jumper/aim_radius": 2.0, &"jumper/damage": 15.0, &"jumper/stuck": 1.0,
	}
	for key: StringName in jumper:
		check_near(Jumper.TUNING[key], jumper[key], "§7 %s" % key)
	var kamikaze: Dictionary[StringName, float] = {
		&"kamikaze/hp": 40.0, &"kamikaze/speed": 3.5, &"kamikaze/trigger_range": 2.5, &"kamikaze/fuse": 1.2,
		&"kamikaze/blast_radius": 3.5, &"kamikaze/blast_damage": 30.0, &"kamikaze/blast_knockback": 14.0,
	}
	for key: StringName in kamikaze:
		check_near(Kamikaze.TUNING[key], kamikaze[key], "§7 %s" % key)
	check_near(AttackTokens.TUNING[&"ai/leap_tokens"], 1.0, "§7.3 one leap at once")
	return true


## §7: the leap - the aim follows 0.5 s and freezes; 15 in its circle; stuck 1 s.
func test_the_jumper_leaps_with_an_aim_that_follows_then_freezes() -> bool:
	_begin()
	var jumper := _enemy(JUMPER_SCENE, Vector3(0.0, 0.0, -7.0), _player) as Jumper
	var waited := 0.0
	while not jumper.is_leaping() and waited < 3.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
	check(jumper.is_leaping(), "§7 it leaps (%.2f s)" % waited)
	check(AttackTokens.holds(_player, AttackTokens.LEAP, jumper), "§7.3 with the leap token")
	_player.global_position = Vector3(1.0, 0.0, 0.0)
	await seconds(0.3)
	check(jumper.aim_follows(), "the aim follows the first 0.5 s")
	check_near(jumper.aim_point().x, 1.0, "the aim on the hero", 0.05)
	jumper.stun(2.0)
	jumper.apply_knockback(Vector3.BACK * 20.0)
	check(jumper.is_leaping() and not jumper.is_stunned(), "§7 nothing breaks the flight")
	await seconds(0.3)
	check(not jumper.aim_follows(), "then it froze")
	var landing := jumper.aim_point()
	_player.global_position = landing + Vector3(1.0, 0.0, 0.0)
	await seconds(0.3)
	check(jumper.is_stuck(), "§7 landed: stuck")
	check(Enemy.flat(jumper.global_position).distance_to(landing) < 0.3, "where the aim froze")
	check_near(_damage_taken(), 15.0, "§7 15 to the hero in the circle of 2 m")
	check(not AttackTokens.holds(_player, AttackTokens.LEAP, jumper), "the token back")
	Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 1.0)
	check(jumper.can_be_grabbed(), "§7 grabbed in the window")
	await seconds(1.1)
	check(not jumper.is_stuck(), "§7 stuck 1 s")
	check(not jumper.can_be_grabbed(), "out of the window: not")
	_end()
	return true


## §7: the hero out of the circle as it lands takes nothing; one leap at a time.
func test_one_jumper_leaps_at_a_time_and_a_dodge_is_clean() -> bool:
	_begin()
	var first := _enemy(JUMPER_SCENE, Vector3(-3.0, 0.0, -7.0), _player) as Jumper
	var second := _enemy(JUMPER_SCENE, Vector3(3.0, 0.0, -7.0), _player) as Jumper
	var both := false
	var any := false
	for i in 150:
		await physics_frames(1)
		any = any or first.is_leaping() or second.is_leaping()
		both = both or (first.is_leaping() and second.is_leaping())
		if first.is_leaping() or second.is_leaping():
			var leaper := first if first.is_leaping() else second
			if not leaper.aim_follows():
				# Out of the frozen circle.
				_player.global_position = leaper.aim_point() + Vector3(3.0, 0.0, 0.0)
	check(any, "control: a leap")
	check(not both, "§7.3 ai/leap_tokens 1: never two at once")
	check_eq(_damage_taken(), 0.0, "out of the frozen circle: nothing")
	_end()
	return true


## §7: the hero within 2.5 m lights it; 1.2 s; 30 and 14 m/s within 3.5 m; it is gone. Its
## own within 3.5 m untouched (task 110, the author: «убрать френдли файер у крипов»).
func test_the_kamikaze_blows_within_its_radius() -> bool:
	_begin()
	var kamikaze := _enemy(KAMIKAZE_SCENE, Vector3(0.0, 0.0, -2.0), _player) as Kamikaze
	# A brute: 30 would kill a creep (and free it).
	var near := _enemy(BRUTE_SCENE, Vector3(2.0, 0.0, -3.5))
	var far := _enemy(CREEP_SCENE, Vector3(-6.0, 0.0, -2.0))
	await physics_frames(3)
	check(kamikaze.is_lit(), "§7 the hero within 2.5 m: lit")
	var lit_at := kamikaze.global_position
	await seconds(1.0)
	check(is_instance_valid(kamikaze) and kamikaze.is_lit(), "1.0 s: still burning")
	if is_instance_valid(kamikaze):
		check(Enemy.flat(kamikaze.global_position).distance_to(Enemy.flat(lit_at)) < 0.15, "§8в.15 lit, it stands (its ring readable)")
	await seconds(0.3)
	check(not is_instance_valid(kamikaze) or kamikaze.health.is_dead(), "§7 1.2 s: the blast, it is gone")
	check_near(_damage_taken(), 30.0, "§7 30 to the hero")
	if not _taken.is_empty():
		check_near(_taken[0].knockback, 14.0, "pushed at 14 m/s")
	check_near(near.health.hp, near.health.max_hp, "task 110: its own within 3.5 m untouched", 0.01)
	check_eq(far.health.hp, far.health.max_hp, "nor further")
	_end()
	return true


## §7, §8в.15: any damage lights it (the strong strike too); knocked, it blows where
## the fuse runs out; killed lit, at once.
func test_any_damage_lights_it_and_a_knocked_one_blows_where_the_fuse_ends() -> bool:
	_begin(Vector3(0.0, 0.0, 6.0))
	var kamikaze := _enemy(KAMIKAZE_SCENE, Vector3(0.0, 0.0, 0.0)) as Kamikaze
	await physics_frames(2)
	check(not kamikaze.is_lit(), "control: far from the hero, not lit")
	kamikaze.hurtbox.take_hit(PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 16.0, Strike.TAG))
	check(kamikaze.is_lit(), "§8в.15 the strong strike lights it")
	await seconds(1.0)
	check(is_instance_valid(kamikaze) and kamikaze.global_position.z < -3.0, "§8в.15 knocked, it flies on lit (%.1f m)" % (-kamikaze.global_position.z if is_instance_valid(kamikaze) else 0.0))
	await seconds(0.3)
	check(not is_instance_valid(kamikaze) or kamikaze.health.is_dead(), "gone by the fuse")
	# The hero 2 m off (within its 3.5 m): the blast seen on him. Task 110: its neighbour
	# - an enemy in the blast, the one the hero killed it beside - is spared.
	var hero_before := _damage_taken()
	var other := _enemy(KAMIKAZE_SCENE, _player.global_position + Vector3(2.0, 0.0, 0.0)) as Kamikaze
	var neighbour := _enemy(BRUTE_SCENE, _player.global_position + Vector3(4.5, 0.0, 0.0))
	await physics_frames(2)
	other.hurtbox.take_hit(PlayerDamage.hit(5.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0))
	await seconds(0.2)
	check_near(_damage_taken(), hero_before, "control: lit, not blown yet", 0.01)
	other.hurtbox.take_hit(PlayerDamage.hit(100.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0))
	await physics_frames(2)
	check(not is_instance_valid(other) or other.health.is_dead(), "killed lit")
	check_near(_damage_taken() - hero_before, 30.0, "§7 the blast at once", 0.01)
	check_near(neighbour.health.hp, neighbour.health.max_hp, "task 110: its own in the blast untouched", 0.01)
	_end()
	return true


## §8в.15 (31fef61): lit from afar by a blow, it stands - it walks at the hero no more.
func test_lit_from_afar_it_stands() -> bool:
	_begin(Vector3(0.0, 0.0, 6.0))
	var kamikaze := _enemy(KAMIKAZE_SCENE, Vector3(0.0, 0.0, 0.0), _player) as Kamikaze
	await seconds(0.3)
	check(not kamikaze.is_lit() and kamikaze.global_position.z > 0.5, "control: it walks at the hero")
	kamikaze.hurtbox.take_hit(PlayerDamage.hit(5.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0))
	var lit_at := kamikaze.global_position
	await seconds(0.8)
	check(kamikaze.is_lit(), "lit by the blow")
	check(Enemy.flat(kamikaze.global_position).distance_to(Enemy.flat(lit_at)) < 0.15, "lit, it stands")
	await seconds(0.6)
	_end()
	return true


## §7: down the shaft (or a hatch, the edge) it blows for nothing.
func test_down_a_pit_for_nothing() -> bool:
	_begin(Vector3(0.0, 0.0, 6.0))
	var kamikaze := _enemy(KAMIKAZE_SCENE, Vector3(0.0, 0.0, 0.0)) as Kamikaze
	var neighbour := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	await physics_frames(2)
	kamikaze.call(&"_fall")
	await physics_frames(2)
	check(not is_instance_valid(kamikaze) or kamikaze.health.is_dead(), "fell")
	check_eq(neighbour.health.hp, neighbour.health.max_hp, "§7 for nothing")
	_end()
	return true


## R-52: the late specials - with the knob (task 32, T1: on by default, the
## author's balance), in the second half, a fight or a horde: 1-2, kamikazes or
## jumpers, never two kamikazes; none otherwise, the room's draws untouched; in
## the last wave.
func test_the_late_specials_of_the_tier() -> bool:
	Tuning.remove_modifiers(SOURCE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2146
	var state := rng.state
	check(not TierPlan.late_specials(TierPlan.FIGHT, true, rng).is_empty(), "T1: by default on")
	Tuning.add_modifier(SOURCE, &"tier/late_specials", Tuning.Op.SET, 0.0)
	state = rng.state
	check(TierPlan.late_specials(TierPlan.FIGHT, true, rng).is_empty(), "off: none")
	check_eq(rng.state, state, "and the draws untouched")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"tier/late_specials", Tuning.Op.SET, 1.0)
	check(TierPlan.late_specials(TierPlan.FIGHT, false, rng).is_empty(), "the first half: none")
	check(TierPlan.late_specials(TierPlan.SKIRMISH, true, rng).is_empty(), "a skirmish: none")
	check(TierPlan.late_specials(TierPlan.ELITE, true, rng).is_empty(), "an elite room: none")
	var counts := {1: 0, 2: 0}
	var roles := {LevelTable.JUMPER: 0, LevelTable.KAMIKAZE: 0}
	var two_kamikazes := 0
	for i in 400:
		var specials := TierPlan.late_specials(TierPlan.FIGHT if i % 2 == 0 else TierPlan.HORDE, true, rng)
		counts[specials.size()] = int(counts.get(specials.size(), 0)) + 1
		for role in specials:
			roles[role] += 1
		if specials.count(LevelTable.KAMIKAZE) > 1:
			two_kamikazes += 1
	check(counts.keys().all(func(n: int) -> bool: return n == 1 or n == 2) and counts[1] > 100 and counts[2] > 100, "R-52 1-2 a room: %s" % [counts])
	check(roles[LevelTable.JUMPER] > 100 and roles[LevelTable.KAMIKAZE] > 100, "both: %s" % [roles])
	check_eq(two_kamikazes, 0, "§7 never two kamikazes in a wave")
	var specials: Array[StringName] = [LevelTable.KAMIKAZE, LevelTable.JUMPER]
	var waves := TierPlan.waves_of(TierPlan.HORDE, true, true, TierPlan.FLATS, LevelTable.CREEP, specials)
	var last: Array = waves[-1]
	check(last.any(func(e: Dictionary) -> bool: return e["role"] == LevelTable.KAMIKAZE) and last.any(func(e: Dictionary) -> bool: return e["role"] == LevelTable.JUMPER), "in the last wave")
	check(not (waves[0] as Array).any(func(e: Dictionary) -> bool: return e["role"] == LevelTable.JUMPER), "not the first")
	Tuning.remove_modifiers(SOURCE)
	return true
