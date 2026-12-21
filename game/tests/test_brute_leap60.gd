## Task 60.9 (the author on 60.1: «не говорил переделывать громилу 1 в 1 как погрузчик …
## неплохо бы громиле на первом этаже сделать какие нибудь свои уникальные атаки … атаку
## по кругу, резкое сближение и атака рукой»; rules «Громила задания 60.9»): its own set
## by where the hero is - up close in front the grab (task 4), up close behind or at its
## side the slam round itself (25 in 3.2 m, D-038), from 3 to 6 m «Наскок»: a red strip
## 0.6 s that follows him 0.3 s and stands, a jump of 4 m at most in 0.28 s, its hand at
## the end - 20 and a push of 10 to whoever is in the strip, then 0.8 s open; no piston.
## Its own untouched by any of them.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LEAP := preload("res://enemies/brute_leap.gd")
const SOURCE := &"test_brute_leap60"
const FRAME := 1.0 / 60.0

var _arena: Arena
var _player: Player
var _hits: Array[HitInfo] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin(hero: Vector3) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, 1.0)
	# No charge in these tests (they are of what is nearer than 6 m).
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"brute_leap60_room"
	layout.size = Vector2(24.0, 30.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_hits.clear()
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _hits.append(hit))


func _brute(at: Vector3) -> Brute:
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(_player, _arena.nav)
	brute.position = at
	add_node(brute)
	return brute


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return condition.call()


func _tagged(tag: StringName) -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for hit in _hits:
		if hit.tag == tag:
			out.append(hit)
	return out


func test_the_knobs() -> bool:
	var want := {
		&"brute/leap_from": 3.0, &"brute/leap_windup": 0.6, &"brute/leap_aim_track": 0.3, &"brute/leap_length": 4.0,
		&"brute/leap_sec": 0.28, &"brute/leap_damage": 20.0, &"brute/leap_knockback": 10.0, &"brute/leap_recovery": 0.8,
	}
	for key: StringName in want:
		check_near(float(LEAP.TUNING.get(key, -1.0)), float(want[key]), "task 60.9 `%s`" % key)
	check_near(Brute.TUNING[&"brute/slam_close"], 1.0, "task 60.9: the slam round itself on")
	check_near(Brute.TUNING[&"brute/grab_range"], 1.6, "task 60.9: its grab as in task 4")
	return true


## At 4.5 m: «Наскок» - 0.6 s of a red strip at him, then he is struck for 20, pushed.
func test_at_4_5_m_the_leap_and_its_hand() -> bool:
	_begin(Vector3(0.0, 0.0, -4.5))
	var brute := _brute(Vector3.ZERO)
	check(await _until(func() -> bool: return brute.state == Brute.State.LEAP_WINDUP, 0.3), "task 60.9: at 4.5 m «Наскок», no piston")
	check(brute.telegraph.visible, "a red strip on the floor")
	var began := 0.0
	while brute.state == Brute.State.LEAP_WINDUP and began < 1.0:
		await physics_frames(1)
		began += FRAME
	check_near(began, 0.6, "its windup 0.6 s", 0.05)
	var from := Enemy.flat(brute.global_position)
	var flew := 0.0
	while brute.state == Brute.State.LEAP and flew < 1.0:
		await physics_frames(1)
		flew += FRAME
	check(flew <= 0.4, "a quick jump: %.2f s" % flew)
	var jump := Enemy.flat_distance(brute.global_position, from)
	check(jump > 2.0 and jump <= 4.05, "a jump short of him, 4 m at most: %.2f m" % jump)
	var struck := _tagged(LEAP.TAG)
	check_eq(struck.size(), 1, "its hand struck him once")
	if struck.size() == 1:
		check_near(struck[0].amount, 20.0, "for 20")
		check_near(struck[0].knockback, 10.0, "pushed at 10 m/s")
	check_eq(brute.state, Brute.State.JAMMED, "then it stands open")
	await seconds(0.7)
	check_eq(brute.state, Brute.State.JAMMED, "open at 0.7 s")
	await seconds(0.15)
	check(brute.state != Brute.State.JAMMED, "free after 0.8 s")
	return true


## The strip follows him the first 0.3 s, then stands: a step aside after it gets away.
func test_its_aim_follows_then_stands_a_step_aside_gets_away() -> bool:
	_begin(Vector3(0.0, 0.0, -4.5))
	var brute := _brute(Vector3.ZERO)
	check(await _until(func() -> bool: return brute.state == Brute.State.LEAP_WINDUP, 0.3), "control: «Наскок»")
	_player.teleport(Vector3(1.5, 0.0, -4.5))
	await physics_frames(3)
	check(brute.facing.x > 0.2, "early in the windup it turns after him: %s" % brute.facing)
	await seconds(0.3)
	var stood := brute.facing
	_player.teleport(Vector3(-2.5, 0.0, -4.0))
	check(await _until(func() -> bool: return brute.state == Brute.State.JAMMED, 1.0), "control: it landed")
	check(brute.facing.angle_to(stood) < deg_to_rad(1.0), "its way stood still")
	check(_tagged(LEAP.TAG).is_empty(), "task 60.9: stepped aside - unhurt")
	return true


## Up close behind it: the slam round itself - 25 within 3.2 m (grown with it).
func test_up_close_behind_it_slams() -> bool:
	_begin(Vector3(0.0, 0.0, 2.0))
	var brute := _brute(Vector3.ZERO)
	brute.face(Vector3.FORWARD)
	check(await _until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 0.3), "task 60.9: behind it, the slam (not the grab)")
	check(await _until(func() -> bool: return not _tagged(&"").is_empty() or brute.state == Brute.State.RECOVERY, 1.2), "control: the slam landed")
	var hits := _hits.filter(func(hit: HitInfo) -> bool: return hit.source == brute and hit.tag == &"")
	check_eq(hits.size(), 1, "it struck him once")
	if hits.size() == 1:
		check_near((hits[0] as HitInfo).amount, 25.0, "for 25 (D-038)")
	return true


## Up close in front: the grab of task 4, not the slam.
func test_up_close_in_front_it_grabs() -> bool:
	_begin(Vector3(0.0, 0.0, -1.3))
	var brute := _brute(Vector3.ZERO)
	brute.face(Vector3.FORWARD)
	check(await _until(func() -> bool: return brute.state == Brute.State.GRAB_WINDUP, 0.3), "task 60.9: in front the grab")
	return true


## Waits up to `limit` for `want`; false when the slam's windup came first.
func _no_slam_until(brute: Brute, want: Brute.State, limit: float) -> bool:
	var slammed := [false]
	var reached := await _until(func() -> bool:
		slammed[0] = slammed[0] or brute.state == Brute.State.TELEGRAPH
		return brute.state == want or slammed[0], limit)
	return reached and not slammed[0]


## Task 60.12 (QA's R-103: head on at 2.4 m he got the slam): in front past its hands
## (1.6 m x 1.2) and nearer than 3 m it steps in and grabs - no slam.
func test_head_on_at_2_4_m_it_steps_in_and_grabs() -> bool:
	_begin(Vector3(0.0, 0.0, -2.4))
	var brute := _brute(Vector3.ZERO)
	brute.face(Vector3.FORWARD)
	check(await _no_slam_until(brute, Brute.State.GRAB_WINDUP, 1.0), "task 60.12: head on at 2.4 m the grab, not the slam (state %d)" % brute.state)
	check(Enemy.flat_distance(brute.global_position, _player.global_position) <= 1.6 * 1.2 + 0.05, "it stepped in to its hands' reach")
	return true


## At its side at 2 m: the slam (60.9 stays).
func test_at_its_side_at_2_m_it_slams() -> bool:
	_begin(Vector3(2.0, 0.0, 0.0))
	var brute := _brute(Vector3.ZERO)
	brute.face(Vector3.FORWARD)
	check(await _until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 0.3), "task 60.12: at its side, the slam")
	return true


## Head on at 3.3 m (within the slam's 3 m x 1.2, past leap_from 3 m): «Наскок», not the slam.
func test_head_on_at_3_3_m_it_leaps() -> bool:
	_begin(Vector3(0.0, 0.0, -3.3))
	var brute := _brute(Vector3.ZERO)
	brute.face(Vector3.FORWARD)
	check(await _no_slam_until(brute, Brute.State.LEAP_WINDUP, 0.3), "task 60.12: head on from 3 m the leap (state %d)" % brute.state)
	return true


## Its leap passes its own unhurt (60.2; task 110: with brute/friendly_fire 1 too while
## enemy/friendly_fire is 0, the default); with both knobs at 1 they are struck.
func _leap_by_a_creep(knob: float, enemy_knob: float = 0.0) -> Creep:
	_begin(Vector3(0.0, 0.0, -4.5))
	Tuning.add_modifier(SOURCE, &"brute/friendly_fire", Tuning.Op.SET, knob)
	if enemy_knob > 0.0:
		Tuning.add_modifier(SOURCE, &"enemy/friendly_fire", Tuning.Op.SET, enemy_knob)
	var creep := CREEP_SCENE.instantiate() as Creep
	creep.setup(null, null)
	creep.position = Vector3(0.3, 0.0, -3.2)
	add_node(creep)
	var brute := _brute(Vector3.ZERO)
	check(await _until(func() -> bool: return brute.state == Brute.State.JAMMED, 1.5), "control: it landed")
	return creep


func test_its_leap_spares_its_own() -> bool:
	var creep := await _leap_by_a_creep(0.0)
	check_near(creep.health.hp, creep.health.max_hp, "task 60.2: its own untouched", 0.01)
	return true


func test_with_its_knob_on_alone_its_leap_still_spares_its_own() -> bool:
	var creep := await _leap_by_a_creep(1.0)
	check_near(creep.health.hp, creep.health.max_hp, "task 110: enemy/friendly_fire 0 - its own untouched", 0.01)
	return true


func test_with_both_knobs_on_its_leap_strikes_its_own() -> bool:
	var creep := await _leap_by_a_creep(1.0, 1.0)
	check(creep.health.hp < creep.health.max_hp, "both knobs at 1 (the old way): its own struck")
	return true
