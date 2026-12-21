## Task 71, S3 (rules §8ях.4; the author's `tasks/tier3.md`: «служащие ходят
## тройками») with task 73.1 (the author after task 72: «тройки не работают потому
## что они дожидаются троих и бьют почему то все вместе и медленно - каждому
## раздать свою атаку и бить могут разрозненно»). Three clerks in a room make one
## squad and stand round the hero; each strikes on its own: its own windup 0.6 s,
## its own token, its own moment - the first comes without waiting for the others;
## a clerk struck in the windup does not strike, the others do; two dead - the
## third a creep; a pair is still a squad.
## Task 75.2 (the author on task-74: «отдел не делает вообще ничего, атаки если и есть
## то ультра медленные»): windup 0.42 s, recovery 0.55, cooldown 1.1, offset 0.7,
## blow 14, walk 7.4 m/s, strikes from 3.6 m, stands 2.0 m off; its windup follows
## the hero its first `dept/track` 0.25 s and leads him (`dept/lead` 0.5) - a hero
## who walks on is struck more than by the old aim (where he stood as it began).
extends TestCase

const WINDUP := 0.42
const RECOVERY := 0.55
const COOLDOWN := 0.7
const RING := 2.0

const PLAYER_SCENE := preload("res://player/player.tscn")
const DEPARTMENT_SCENE := preload("res://enemies/department.tscn")
const SOURCE := &"test_department71"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	DepartmentSquad.clear()
	super.cleanup()


func _hero() -> Player:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.control_enabled = false
	return player


## `count` clerks round the hero `radius` away, in this order.
func _clerks(count: int, radius: float, hero: Node3D) -> Array[Department]:
	var out: Array[Department] = []
	for i in count:
		var angle := 0.4 + PI * 0.5 * float(i) / float(maxi(count, 1))
		var clerk := DEPARTMENT_SCENE.instantiate() as Department
		clerk.setup(hero, null)
		clerk.position = Vector3(cos(angle), 0.0, sin(angle)) * radius
		add_node(clerk)
		out.append(clerk)
	return out


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


static func _in_windup(clerks: Array[Department]) -> int:
	var count := 0
	for clerk in clerks:
		if is_instance_valid(clerk) and clerk.state == Creep.State.WINDUP:
			count += 1
	return count


func test_the_numbers() -> bool:
	var numbers := {
		&"dept/windup": WINDUP, &"dept/hp": 60.0, &"dept/damage": 16.0, &"dept/ring": RING,
		&"dept/cooldown": COOLDOWN, &"dept/offset": 0.7, &"dept/recovery": RECOVERY,
		&"dept/speed": 7.4, &"dept/strike_from": 3.6, &"dept/lead": 0.5, &"dept/track": 0.25,
	}
	for key: StringName in numbers:
		check_near(Department.TUNING_OWN[key], float(numbers[key]), "75.2 %s" % key)
	check(not Department.TUNING_OWN.has(&"dept/gather"), "73.1: no gathering of the three (the shared windup dropped)")
	var hero := _hero()
	var clerk := _clerks(1, 6.0, hero)[0]
	await physics_frames(1)
	check_near(clerk.health.max_hp, 60.0, "its health dept/hp (task 92)")
	check_eq(clerk.squad_index(), 0, "the first of its squad")
	return true


func test_three_make_one_squad_round_the_hero() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 6.0, hero)
	await physics_frames(2)
	var squad := clerks[0].squad
	check(squad != null and clerks[1].squad == squad and clerks[2].squad == squad, "one squad of the three")
	check_eq([clerks[0].squad_index(), clerks[1].squad_index(), clerks[2].squad_index()], [0, 1, 2], "by the order they came")
	await physics_frames(1)
	var spots: Array[Vector3] = []
	for clerk in clerks:
		var spot := squad.spot_of(clerk)
		check_near(Enemy.flat_distance(spot, hero.global_position), RING, "a spot dept/ring 2.0 m from him", 0.05)
		spots.append(spot)
	check_near(Enemy.flat_distance(spots[0], spots[1]), RING * sqrt(3.0), "the spots 120 degrees apart", 0.1)
	return true


func test_six_make_two_squads() -> bool:
	var hero := _hero()
	var clerks := _clerks(6, 7.0, hero)
	await physics_frames(2)
	check(clerks[0].squad == clerks[2].squad and clerks[3].squad == clerks[5].squad, "threes")
	check(clerks[0].squad != clerks[3].squad, "two squads")
	return true


## 73.1: the one near him strikes while the other two are still far - no waiting for them.
func test_the_near_one_strikes_without_waiting() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 14.0, hero)
	clerks[0].position = Vector3(1.8, 0.0, 0.0)
	await physics_frames(2)
	check(clerks[0].in_squad() and clerks[0].squad == clerks[2].squad, "control: one squad")
	check(await _until(func() -> bool: return clerks[0].state == Creep.State.WINDUP, 2.0), "the near one strikes")
	check(Enemy.flat_distance(clerks[1].global_position, hero.global_position) > 5.0 and Enemy.flat_distance(clerks[2].global_position, hero.global_position) > 5.0, "the other two still far away")
	check(AttackTokens.holds(hero, AttackTokens.MELEE, clerks[0]), "on a token of its own")
	return true


## 73.1: their windups begin each at its own moment, each dept/windup long.
func test_each_its_own_moment_its_own_windup() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 2.4, hero)
	var began: Array[int] = [-1, -1, -1]
	var ended: Array[int] = [-1, -1, -1]
	for frame in 360:
		await physics_frames(1)
		for i in 3:
			var winding := clerks[i].state == Creep.State.WINDUP
			if winding and began[i] < 0:
				began[i] = frame
			elif not winding and began[i] >= 0 and ended[i] < 0:
				ended[i] = frame
	for i in 3:
		check(began[i] >= 0 and ended[i] > began[i], "clerk %d struck (%d..%d)" % [i, began[i], ended[i]])
		if ended[i] > began[i]:
			check_near(float(ended[i] - began[i]) / 60.0, WINDUP, "its windup dept/windup 0.42 s", 1.5 / 60.0)
	var moments := {}
	for frame in began:
		moments[frame] = true
	check(moments.size() >= 2, "not all in one frame: %s" % [began])
	return true


func test_one_cut_in_the_windup_does_not_strike_the_others_do() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 2.4, hero)
	check(await _until(func() -> bool: return _in_windup(clerks) > 0, 5.0), "control: a windup")
	var cut: Department = null
	for clerk in clerks:
		if clerk.state == Creep.State.WINDUP:
			cut = clerk
	cut.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, hero))
	await physics_frames(1)
	check(cut.state != Creep.State.WINDUP and cut.is_stunned(), "the one struck is cut")
	var others := clerks.filter(func(clerk: Department) -> bool: return clerk != cut)
	var struck := {}
	for frame in 300:
		await physics_frames(1)
		for clerk: Department in others:
			if clerk.state == Creep.State.LUNGE:
				struck[clerk] = true
	check_eq(struck.size(), 2, "the other two strike")
	return true


func test_two_dead_the_third_a_creep() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 6.0, hero)
	await physics_frames(2)
	clerks[0].health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	check(clerks[2].in_squad(), "one dead: the two still a squad")
	clerks[1].health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(3)
	check(not clerks[2].in_squad(), "two dead: the third alone")
	check(await _until(func() -> bool: return clerks[2].state == Creep.State.WINDUP, 5.0), "it strikes")
	check(AttackTokens.holds(hero, AttackTokens.MELEE, clerks[2]), "on a token of its own, as a creep")
	check_near(clerks[2].windup_left(), WINDUP, "its windup its own number", 0.05)
	return true


func test_a_pair_is_a_squad() -> bool:
	var hero := _hero()
	var clerks := _clerks(2, 6.0, hero)
	await physics_frames(2)
	check(clerks[0].in_squad() and clerks[0].squad == clerks[1].squad, "a pair is a squad")
	check(await _until(func() -> bool: return _in_windup(clerks) > 0, 5.0), "they strike")
	return true


## Its next blow not before dept/cooldown past the last's recovery.
func test_no_second_blow_before_the_cooldown() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 2.4, hero)
	check(await _until(func() -> bool: return _in_windup(clerks) > 0, 5.0), "control: a windup")
	var first: Department = null
	for clerk in clerks:
		if clerk.state == Creep.State.WINDUP:
			first = clerk
	var least := WINDUP + 0.2 + RECOVERY + COOLDOWN
	check(first.rest_left() >= least - 0.05, "its clock: windup, lunge, recovery and dept/cooldown 0.7 (%.2f)" % first.rest_left())
	await seconds(least - 0.3)
	check_eq(first.squad_windups, 1, "none sooner")
	check(await _until(func() -> bool: return first.squad_windups == 2, 3.5), "then the next")
	return true


## 75.2: a hero who walks on past a clerk, never turning, is struck - its windup
## follows and leads him; with `dept/track` 0 and `dept/lead` 0 (the old aim: where
## he stood as the windup began) the same walk goes by unhurt.
func test_it_strikes_a_hero_who_walks_on() -> bool:
	var led := await _hits_on_a_walk(-1.0, -1.0)
	var old := await _hits_on_a_walk(0.0, 0.0)
	check(led >= 1, "75.2: a hero walking past struck (%d)" % led)
	check_eq(old, 0, "control: the old aim misses him")
	return true


## The hero walks +x past a lone clerk 1.8 m off his way for 1.6 s; the hits he takes.
## `lead`, `track` < 0: the code's own.
func _hits_on_a_walk(lead: float, track: float) -> int:
	if lead >= 0.0:
		Tuning.add_modifier(SOURCE, &"dept/lead", Tuning.Op.SET, lead)
	if track >= 0.0:
		Tuning.add_modifier(SOURCE, &"dept/track", Tuning.Op.SET, track)
	var hero := _hero()
	hero.control_enabled = true
	hero.global_position = Vector3(-4.0, 0.0, 1.8)
	var clerk := _clerks(1, 0.0, hero)[0]
	clerk.position = Vector3.ZERO
	var hits := [0]
	hero.health.damaged.connect(func(_hit: HitInfo) -> void: hits[0] += 1)
	await physics_frames(1)
	Input.action_press(&"move_right")
	await physics_frames(96)
	Input.action_release(&"move_right")
	var out: int = hits[0]
	hero.queue_free()
	clerk.queue_free()
	await physics_frames(2)
	AttackTokens.clear()
	DepartmentSquad.clear()
	Tuning.remove_modifiers(SOURCE)
	return out
