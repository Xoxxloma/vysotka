## Task 71, S3 (rules §8ях.4) with task 94 (the author: «может просто тройку
## разобьем на одиночек ... и сделаем их сильнее крипов яруса 2 процентов на 20-30»,
## «можно прибавить процентов 10хп»; the critic's B1, .logs/critic/t94/report_b.md):
## a clerk of «Отдел» is a single creep of tier 3 - no squad; it seeks the hero
## itself: near him it takes a melee token and strikes, without one it circles; a
## blow early in its windup cuts its lunge for `dept/stagger` 0.6 s; it walks slower
## than the hero. Its numbers: health 62, blow 19, rest 0.28, walk 6.9, windup 0.42.
## Task 75.2 (the author on task-74: «отдел не делает вообще ничего, атаки если и есть
## то ультра медленные»): its windup follows the hero its first `dept/track` 0.25 s
## and leads him (`dept/lead` 0.5) - a hero who walks on is struck more than by the
## old aim (where he stood as it began).
extends TestCase

const WINDUP := 0.42
const STAGGER := 0.6

const PLAYER_SCENE := preload("res://player/player.tscn")
const DEPARTMENT_SCENE := preload("res://enemies/department.tscn")
const SOURCE := &"test_department71"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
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


func test_the_numbers() -> bool:
	var numbers := {
		&"dept/hp": 62.0, &"dept/damage": 19.0, &"dept/recovery": 0.28, &"dept/speed": 6.9,
		&"dept/windup": WINDUP, &"dept/stagger": STAGGER, &"dept/lead": 0.5, &"dept/track": 0.25,
	}
	for key: StringName in numbers:
		check_near(Department.TUNING_OWN[key], float(numbers[key]), "94 %s" % key)
	for gone: StringName in [&"dept/ring", &"dept/strike_from", &"dept/cooldown", &"dept/offset", &"dept/gather"]:
		check(not Department.TUNING_OWN.has(gone), "94: no squad, no %s" % gone)
	check(not Tiers.ONE_SERIES_HP.has(&"dept/hp"), "94: not a one-series role - ×t3/enemy_hp")
	var hero := _hero()
	var clerk := _clerks(1, 6.0, hero)[0]
	await physics_frames(1)
	check_near(clerk.health.max_hp, 62.0, "its health dept/hp")
	check(clerk.get(&"squad") == null, "no squad")
	return true


## §8т.3's rule for the mass: no clerk outwalks the hero.
func test_it_walks_slower_than_the_hero() -> bool:
	var hero := _hero()
	var clerk := _clerks(1, 6.0, hero)[0]
	await physics_frames(1)
	check(clerk.tune(&"creep/speed") < Tuning.f(&"player/speed", 7.0), "%.2f below the hero's %.2f" % [clerk.tune(&"creep/speed"), Tuning.f(&"player/speed", 7.0)])
	return true


## A single seeks him by itself: walks in, takes a near token, strikes.
func test_a_single_comes_takes_a_token_and_strikes() -> bool:
	var hero := _hero()
	var clerk := _clerks(1, 8.0, hero)[0]
	check(await _until(func() -> bool: return clerk.state == Creep.State.WINDUP, 3.0), "it comes and strikes")
	check(AttackTokens.holds(hero, AttackTokens.MELEE, clerk), "on a melee token")
	check_near(clerk.windup_left(), WINDUP, "its windup dept/windup 0.42", 0.05)
	return true


## Every melee token on the hero held: it circles him, no blow.
func test_without_a_token_it_circles() -> bool:
	var hero := _hero()
	for i in AttackTokens.limit(AttackTokens.MELEE):
		var holder := Node3D.new()
		add_node(holder)
		check(AttackTokens.take(hero, AttackTokens.MELEE, holder), "control: token %d held" % i)
	var clerk := _clerks(1, 6.0, hero)[0]
	check(await _until(func() -> bool: return clerk.is_waiting_for_token(), 3.0), "it circles")
	var struck := [false]
	for frame in 90:
		await physics_frames(1)
		if clerk.state == Creep.State.WINDUP or clerk.state == Creep.State.LUNGE:
			struck[0] = true
	check(not struck[0], "no blow without a token")
	return true


## A blow early in its windup cuts its lunge: stunned dept/stagger 0.6 s.
func test_a_blow_in_the_windup_cuts_it() -> bool:
	var hero := _hero()
	var clerk := _clerks(1, 2.4, hero)[0]
	check(await _until(func() -> bool: return clerk.state == Creep.State.WINDUP, 3.0), "control: a windup")
	clerk.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, hero))
	await physics_frames(1)
	check(clerk.state != Creep.State.WINDUP and clerk.is_stunned(), "cut and stunned")
	await seconds(STAGGER - 0.15)
	check(clerk.is_stunned(), "still stunned before dept/stagger")
	await seconds(0.3)
	check(not clerk.is_stunned(), "free after dept/stagger")
	return true


## Two clerks: no squad between them - each strikes when it has its token.
func test_two_strike_each_on_its_own() -> bool:
	var hero := _hero()
	var clerks := _clerks(2, 2.4, hero)
	var struck := {}
	for frame in 180:
		await physics_frames(1)
		for clerk in clerks:
			if clerk.state == Creep.State.WINDUP:
				struck[clerk] = true
	check_eq(struck.size(), 2, "both strike")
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
	Tuning.remove_modifiers(SOURCE)
	return out
