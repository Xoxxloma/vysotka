## Task 105.8 (docs/tasks/84_tier4_palace.md 84.1: «Балерина - пируэт с красной полосой
## пути не меньше 0.6 с, режет и врагов. Врезалась в стену - падает на 2 с»; the critic's
## plan .logs/critic/t105/plan.md §2.2: 45 health, the pirouette 22, the strip 0.7 s, her run
## 12 m at 12 m/s 1 m wide, 3 s between, a leap token - one pirouette at once).
## - her strip lies on the floor at least 0.6 s before she runs, and the run is along it;
## - the hero on it is cut once a run; an enemy on it never (task 110, the author: «убрать
##   френдли файер у крипов»);
## - a wall at the strip's end lays her down 2 s; the open floor does not;
## - two ballerinas never pirouette at once;
## - a punch in her aim breaks it; never an elite.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BALLERINA_SCENE := preload("res://enemies/ballerina.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const SOURCE := &"test_ballerina105"
const STEP := 1.0 / 60.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## She stays where she is put (her ring walk off): she aims from there.
func _still() -> void:
	_knob(&"ballerina/speed", 0.0)


func _begin(hero: Vector3, size: Vector2) -> void:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"player/hurt_invuln", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"ballerina_room"
	layout.size = size
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_player.control_enabled = false
	_player.set_aim_override(Vector3(0.0, 0.0, -1.0))


func _ballerina(at: Vector3) -> Ballerina:
	var ballerina := BALLERINA_SCENE.instantiate() as Ballerina
	ballerina.setup(_player, _arena.nav)
	ballerina.position = at
	_arena.add_child(ballerina)
	return ballerina


## Frames till `done` is true, `limit` seconds at most; true when it came.
func _until(done: Callable, limit: float) -> bool:
	var waited := 0.0
	while not done.call() and waited < limit:
		await physics_frames(1)
		waited += STEP
	return done.call()


func test_the_numbers() -> bool:
	var numbers := {
		&"ballerina/hp": 45.0, &"ballerina/damage": 22.0, &"ballerina/aim": 0.7,
		&"ballerina/run_speed": 12.0, &"ballerina/run_m": 12.0, &"ballerina/width": 1.0,
		&"ballerina/gap": 3.0, &"ballerina/speed": 6.0, &"ballerina/fall": 2.0,
	}
	for key: StringName in numbers:
		check_near(Ballerina.TUNING[key], float(numbers[key]), "105.1 §2.2 %s" % key)
	check(Ballerina.TUNING[&"ballerina/aim"] >= 0.6, "84.1: the strip at least 0.6 s")
	return true


func test_her_strip_lies_0_6_s_at_least_and_she_runs_along_it() -> bool:
	_still()
	_begin(Vector3.ZERO, Vector2(40.0, 40.0))
	var ballerina := _ballerina(Vector3(0.0, 0.0, 6.0))
	check(await _until(func() -> bool: return ballerina.state == Ballerina.State.AIM, 6.0), "she aims")
	var from := ballerina.strip_from()
	var way := ballerina.strip_way()
	check(way.dot((Enemy.flat(_player.global_position) - from).normalized()) > 0.99, "the strip at the hero")
	check(ballerina.strip_length() > from.distance_to(Enemy.flat(_player.global_position)), "on past him")
	var shown := 0.0
	var moved := false
	while ballerina.state == Ballerina.State.AIM and shown < 3.0:
		check(ballerina.telegraph.visible, "the strip shown in her aim")
		moved = moved or ballerina.strip_from() != from or ballerina.strip_way() != way
		await physics_frames(1)
		shown += STEP
	check(shown >= 0.6 - STEP * 0.5, "the strip lay %.2f s before her run (84.1: 0.6 at least)" % shown)
	check(not moved, "the strip she runs is the one shown")
	check_eq(ballerina.state, Ballerina.State.RUN, "then the run")
	var off_line := 0.0
	while ballerina.state == Ballerina.State.RUN:
		var offset := Enemy.flat(ballerina.global_position) - from
		off_line = maxf(off_line, absf(offset.dot(way.cross(Vector3.UP))))
		await physics_frames(1)
	check(off_line < 0.1, "her run along the strip (off it %.2f m)" % off_line)
	return true


func test_the_hero_on_her_way_is_cut_once_her_own_never() -> bool:
	_still()
	_begin(Vector3.ZERO, Vector2(40.0, 40.0))
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.setup(_player, _arena.nav)
	dummy.position = Vector3(0.0, 0.0, 3.0)
	_arena.add_child(dummy)
	var ballerina := _ballerina(Vector3(0.0, 0.0, 7.0))
	var hero_hp := _player.health.hp
	var dummy_hp := dummy.health.hp
	check(await _until(func() -> bool: return ballerina.state == Ballerina.State.RUN, 6.0), "she runs")
	check(await _until(func() -> bool: return ballerina.state != Ballerina.State.RUN, 3.0), "her run ends")
	check_eq(ballerina.heroes_cut, 1, "the hero cut once")
	check_near(hero_hp - _player.health.hp, 22.0, "the pirouette's 22", 0.01)
	check_eq(ballerina.own_cut, 0, "task 110: the dummy on her way not cut")
	check_near(dummy.health.hp, dummy_hp, "task 110: her own untouched", 0.01)
	return true


func test_a_wall_at_her_strip_lays_her_down_2_s() -> bool:
	_still()
	# Room 20 x 16: its north wall at z = -8; the hero 3 m before it, she 8 m behind him.
	_begin(Vector3(0.0, 0.0, -5.0), Vector2(20.0, 16.0))
	var ballerina := _ballerina(Vector3(0.0, 0.0, 3.0))
	check(await _until(func() -> bool: return ballerina.state == Ballerina.State.AIM, 6.0), "she aims")
	check(ballerina.strip_length() < 12.0 - 0.3, "the strip ends at the wall: %.1f m" % ballerina.strip_length())
	check(await _until(func() -> bool: return ballerina.falls > 0, 3.0), "she runs into it")
	check(ballerina.is_stunned(), "down")
	await seconds(1.7)
	check(ballerina.is_stunned(), "down about 2 s")
	await seconds(0.5)
	check(not ballerina.is_stunned(), "then up")
	return true


func test_her_run_out_on_the_open_floor_is_no_fall() -> bool:
	_still()
	_begin(Vector3.ZERO, Vector2(40.0, 40.0))
	var ballerina := _ballerina(Vector3(0.0, 0.0, 6.0))
	check(await _until(func() -> bool: return ballerina.state == Ballerina.State.RUN, 6.0), "she runs")
	check(await _until(func() -> bool: return ballerina.state != Ballerina.State.RUN, 3.0), "her run ends")
	check_eq(ballerina.falls, 0, "no wall, no fall")
	check_eq(ballerina.sways, 1, "she sways")
	check(not ballerina.is_stunned(), "not down")
	return true


func test_two_never_pirouette_at_once() -> bool:
	_knob(&"ballerina/gap", 0.5)
	# Her strip may cross the other one: uncut, so both live to have theirs.
	_knob(&"ballerina/damage", 0.0)
	_begin(Vector3.ZERO, Vector2(40.0, 40.0))
	var one := _ballerina(Vector3(-3.0, 0.0, 6.0))
	var two := _ballerina(Vector3(3.0, 0.0, 6.0))
	var most := 0
	var waited := 0.0
	while waited < 8.0:
		var now := (1 if one.is_pirouetting() else 0) + (1 if two.is_pirouetting() else 0)
		most = maxi(most, now)
		await physics_frames(1)
		waited += STEP
	check_eq(most, 1, "one pirouette at a time (ai/leap_tokens 1)")
	check(one.pirouettes >= 1 and two.pirouettes >= 1, "both had theirs: %d, %d" % [one.pirouettes, two.pirouettes])
	return true


func test_a_punch_in_her_aim_breaks_it() -> bool:
	_still()
	_begin(Vector3.ZERO, Vector2(40.0, 40.0))
	var ballerina := _ballerina(Vector3(0.0, 0.0, 6.0))
	check(await _until(func() -> bool: return ballerina.state == Ballerina.State.AIM, 6.0), "she aims")
	check(AttackTokens.holds(_player, AttackTokens.LEAP, ballerina), "with the leap token")
	ballerina.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	check(ballerina.is_stunned(), "staggered")
	check(not ballerina.is_pirouetting(), "her aim broken")
	check(not AttackTokens.holds(_player, AttackTokens.LEAP, ballerina), "the token given back")
	await seconds(1.2)
	check_eq(ballerina.heroes_cut, 0, "no run after it")
	return true


func test_never_an_elite() -> bool:
	_begin(Vector3.ZERO, Vector2(20.0, 20.0))
	var ballerina := BALLERINA_SCENE.instantiate() as Ballerina
	ballerina.make_elite()
	check(not ballerina.is_elite, "never an elite")
	ballerina.free()
	return true
