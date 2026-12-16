## Acceptance, rules 8ya-a with the critic's 8ya-a.8a (task 22, D-073; game-developer's 770d294,
## 9220b00, c639dd1): the psychosis with its floor, the knock in place of the throw.
## 3: the ampoule (C pressed - task 25 §4; it was held 0.3 s) - psychosis to the floor, the floor
##    +5; at the floor not spent.
## 4: the breakdown at 100 - 5 s, then psychosis to the floor and the floor +10.
## 3: a phantom killed - psychosis -3, not under the floor; task 44 (e2adc21b, the author): it takes none
##    (psychosis/phantom_kill 0), the knob at 3 as before.
## 8, 8a: the fused - an enemy knocked into him by the strong strike slams him for the wall's blow
##    x2 (15 x 2); a push of the series (no strike's) none.
## Mutations (the lead): (a) the ampoule not lifting the floor; (b) the breakdown not lifting it;
## (c) a phantom taking psychosis under the floor; (d) a series' push counting for the fused.
## The loop's drum (preset 7), the floor's model named (psychosis/floor_mode 1, the base 0) - not
## the old acceptance's LEGACY_22. The code by name: DrumController (psychosis_floor, psychosis_total,
## set_psychosis_total, raise_floor_to, ampoules_left, _start_cooldown), the action `ampoule`,
## Phantom.SCENE_CREEP, fused.tscn.
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"psychosis/floor_mode": 1.0,
	&"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
	&"fused/damage": 0.0,
}
## Rules 8ya-a.3-4, 2.15.
const AMPOULE_FLOOR := 5.0
const BREAKDOWN_FLOOR := 10.0
const BREAKDOWN_SEC := 5.0
## §8в as task 44 has it (e2adc21b): a phantom killed takes none; the knob's old 3, still live, for the floor.
const PHANTOM_KILL := 0.0
const PHANTOM_KILL_KNOB := 3.0
const WALL_SLAM := 30.0
const WALL_SLAM_MAX := 45.0
const FUSED := "res://enemies/fused.tscn"

var _centre := Vector3.ZERO


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = arena.to_global(Vector3.ZERO)
	for clear: float in [4.0, 3.0, 2.0]:
		var spot := _open_spot(clear)
		if spot.is_finite():
			_centre = spot
			break
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## The point nearest the room's centre with `clear` m of floor round it (loop10's).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _spawn_path(path: String, at: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(player, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	if waves.has_method(&"_track"):
		waves.call(&"_track", enemy)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


func _floor() -> float:
	return float(drum.call(&"psychosis_floor"))


func _total() -> float:
	return float(drum.call(&"psychosis_total"))


## Floor `level`, psychosis `total` (both through the drum, as the game moves them).
func _psy(level: float, total: float) -> void:
	drum.call(&"raise_floor_to", level)
	drum.call(&"set_psychosis_total", total)
	await physics_frames(2)


## C pressed - task 25 §4 (the author): a plain press, no hold (it was 0.3 s held, 8ya-a.8a).
func _prick() -> void:
	await tap(&"ampoule")
	await physics_frames(3)


## (a) 3: the ampoule - psychosis to the floor, the floor +5; with psychosis at the floor it is
## not spent.
func test_the_ampoule_to_the_floor_and_the_floor_plus_5() -> bool:
	await _setup(22201, {&"psychosis/ampoules": 2.0})
	var _bag := spawn(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	await game_seconds(0.4)
	await _psy(10.0, 50.0)
	check_near(_floor(), 10.0, "control: the floor 10", 0.001)
	check_near(_total(), 50.0, "control: psychosis 50", 0.001)
	var left := int(drum.call(&"ampoules_left"))
	await _prick()
	check_near(_floor(), 10.0 + AMPOULE_FLOOR, "§8яа.3 (a) the ampoule lifts the floor +5: 15", 0.001)
	check_near(_total(), 10.0 + AMPOULE_FLOOR, "§8яа.3 psychosis to the floor (15)", 0.001)
	check_eq(int(drum.call(&"ampoules_left")), left - 1, "§8яа.3 an ampoule spent")
	# At the floor: not spent.
	await game_seconds(0.4)
	await _prick()
	check_eq(int(drum.call(&"ampoules_left")), left - 1, "§8яа.3 with psychosis at the floor the ampoule is not spent")
	check_near(_floor(), 10.0 + AMPOULE_FLOOR, "§8яа.3 nor the floor lifted", 0.001)
	await finish()
	return true


## (b) 4: the breakdown at 100 - 5 s, then psychosis to the floor and the floor +10.
func test_the_breakdown_to_the_floor_and_the_floor_plus_10() -> bool:
	await _setup(22202)
	var _bag := spawn(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	await game_seconds(0.4)
	await _psy(10.0, 60.0)
	drum.call(&"set_psychosis_total", 100.0)
	var from := clock.now
	await physics_frames(2)
	await game_seconds(BREAKDOWN_SEC - 0.5)
	check(_floor() < 10.0 + BREAKDOWN_FLOOR - 0.001, "control: still in the breakdown at 4.5 s: the floor %.1f" % _floor())
	await game_seconds(1.2)
	check(clock.now - from >= BREAKDOWN_SEC, "control: past the breakdown's 5 s")
	check_near(_floor(), 10.0 + BREAKDOWN_FLOOR, "§8яа.4 (b) the breakdown lifts the floor +10: 20", 0.001)
	check_near(_total(), 10.0 + BREAKDOWN_FLOOR, "§8яа.4 psychosis to the floor (20)", 0.001)
	await finish()
	return true


## §8яу.8 (task 50, the author: «давай для теста оставим 50»; task 60.10, 765d7dc2: «дно психоза 60»): the
## floor's cap psychosis/floor_max 60 - the breakdown's +10 from a floor of 55 stops at 60; the ampoule's +5
## from 58 stops at 60; from 60 nothing more. (50 before task 60.10; §8яу.43's «always under 60» cancelled.)
func test_the_floor_never_over_60() -> bool:
	await _setup(22205, {&"psychosis/ampoules": 3.0})
	var _bag := spawn(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	await game_seconds(0.4)
	check_near(Tuning.default_of(&"psychosis/floor_max"), 60.0, "§8яу.8 (60.10) psychosis/floor_max 60", 0.0001)
	await _psy(55.0, 100.0)
	await game_seconds(BREAKDOWN_SEC + 0.7)
	check_near(_floor(), 60.0, "§8яу.8 the breakdown from a floor of 55: 60, not 65", 0.001)
	check_near(_total(), 60.0, "§8яа.4 psychosis to the floor (60)", 0.001)
	await finish()
	await _setup(22206, {&"psychosis/ampoules": 3.0})
	_bag = spawn(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	await game_seconds(0.4)
	await _psy(58.0, 80.0)
	await _prick()
	check_near(_floor(), 60.0, "§8яу.8 the ampoule from a floor of 58: 60, not 63", 0.001)
	await game_seconds(0.8)
	drum.call(&"set_psychosis_total", 80.0)
	await physics_frames(2)
	await _prick()
	check_near(_floor(), 60.0, "§8яу.8 from 60 the ampoule lifts it no more", 0.001)
	await finish()
	return true


## §8яу.9 (task 50, the author: «ок»): psychosis/break_silent 1 - in the breakdown's 5 s the drum is
## silent: F charged fires nothing, RMB is its solo blow as ever (§8ящ); Q does nothing; the recharge stands (by
## the time and by the fists). After it the drum works again.
func test_the_drum_silent_in_a_breakdown() -> bool:
	await _setup(22207)
	var bag := spawn(&"creep", _centre + Vector3(1.6, 0.0, 0.0))
	await game_seconds(0.4)
	check_near(Tuning.default_of(&"psychosis/break_silent"), 1.0, "§8яу.9 psychosis/break_silent 1", 0.0001)
	# Charged, then the breakdown.
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	drum.call(&"set_psychosis_total", 100.0)
	await physics_frames(3)
	var loop := tree.get_first_node_in_group(&"psychosis_loop")
	check(loop != null and bool(loop.call(&"is_breaking")), "control: the breakdown")
	var shots := fired.size()
	bag.global_position = _centre + Vector3(1.6, 0.0, 0.0)
	bag.clear_knockback()
	place_player(_centre)
	aim(Vector3.RIGHT)
	var from := enemy_hits.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	check_eq(fired.size(), shots, "§8яу.9 in the breakdown the charged F fires nothing (§8ящ.2)")
	await tap(&"grab")
	await game_seconds(0.5)
	check_eq(fired.size(), shots, "§8яу.9 nor RMB")
	var blows := hits_on(bag, from).filter(func(h: Dictionary) -> bool: return h["tag"] == &"strike")
	check(blows.size() == 1 and is_equal_approx(float(blows[0]["amount"]), 30.0), "§8ящ.3 its strike the solo blow as ever: 30 - %s" % [blows.map(func(h: Dictionary) -> float: return h["amount"])])
	await game_seconds(1.3)
	await tap(&"drum_click")
	await physics_frames(2)
	check_eq(fired.size(), shots, "§8яу.9 Q does nothing in the breakdown")
	# The recharge stands: a long one begun, the time and a punch that hits take nothing off it.
	drum.call(&"_start_cooldown", 6.0)
	var left := float(drum.cooldown_left())
	bag.global_position = _centre + Vector3(1.6, 0.0, 0.0)
	bag.clear_knockback()
	place_player(_centre)
	await tap(&"punch")
	await game_seconds(1.0)
	check(loop != null and bool(loop.call(&"is_breaking")), "control: still in the breakdown")
	check_near(float(drum.cooldown_left()), left, "§8яу.9 the charge does not grow in the breakdown (time nor fists)", 0.001)
	# After it: the recharge runs again.
	while loop != null and bool(loop.call(&"is_breaking")):
		await physics_frames(1)
	var after := float(drum.cooldown_left())
	await game_seconds(1.0)
	check(float(drum.cooldown_left()) < after - 0.9, "§8яу.9 after the breakdown the drum recharges again: %.2f -> %.2f" % [after, float(drum.cooldown_left())])
	await finish()
	return true


## (c) 3 with task 44 (e2adc21b, the author: «психоз не чувствовался: фантомы гасили его сами»): a phantom
## killed takes no psychosis off - 30 stays 30. The knob psychosis/phantom_kill lives on: at its old 3, 21 over a
## floor of 20 goes to 20, not 18.
func test_a_phantom_killed_takes_none_and_the_knob_never_under_the_floor() -> bool:
	await _setup(22203)
	await _psy(20.0, 30.0)
	var phantom := await _spawn_path(Phantom.SCENE_CREEP, _centre + Vector3(4.0, 0.0, 0.0))
	check(Phantom.is_phantom(phantom), "control: a phantom")
	kill(phantom)
	await physics_frames(4)
	check_near(_total(), 30.0 - PHANTOM_KILL, "§8в (task 44) a phantom killed takes none: 30 stays 30", 0.001)
	knob(&"psychosis/phantom_kill", PHANTOM_KILL_KNOB)
	drum.call(&"set_psychosis_total", 21.0)
	await physics_frames(2)
	var second := await _spawn_path(Phantom.SCENE_CREEP, _centre + Vector3(4.0, 0.0, 2.0))
	kill(second)
	await physics_frames(4)
	check_near(_total(), 20.0, "§8яа.3 (c) at psychosis/phantom_kill 3, not under the floor: 21 -> 20, not 18", 0.001)
	check_near(_floor(), 20.0, "§8яа.3 the floor as it was", 0.001)
	await finish()
	return true


## (d) 8, 8a: a creep knocked by the strong strike into the fused slams him for the wall's blow x 2
## (§8яш.1, task 64.10: the wall's blow 30 + the m/s over 6, 45 at most - was 15); a push of the
## series (12 m/s, no strike's) into him - nothing.
func test_the_fused_takes_double_only_from_the_strong_strike_s_knock() -> bool:
	await _setup(22204)
	var fused := await _spawn_path(FUSED, _centre + Vector3(3.0, 0.0, 0.0))
	var creep := spawn(&"creep", _centre + Vector3(1.3, 0.0, 0.0))
	var until := clock.now + 1.5
	while not creep.is_active() and clock.now < until:
		await physics_frames(1)
	creep.global_position = _centre + Vector3(1.3, 0.0, 0.0)
	creep.clear_knockback()
	# The strike uncharged (the drum recharging): the strong strike's own blow.
	if drum.has_method(&"_start_cooldown"):
		drum.call(&"_start_cooldown", 60.0)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var from := enemy_hits.size()
	await tap(&"grab")
	await game_seconds(0.8)
	var slams := hits_on(fused, from).filter(func(h: Dictionary) -> bool: return h["kind"] == HitInfo.KIND_THROW)
	var slammed := 0.0
	for hit: Dictionary in slams:
		slammed += float(hit["amount"])
	check(not hits_on(creep, from).is_empty(), "control: the strong strike hit the creep")
	check(slammed >= WALL_SLAM * 2.0 - 0.01 and slammed <= WALL_SLAM_MAX * 2.0 + 0.01, "§8яа.8/§8яш.1 a creep knocked into the fused by the strong strike: the wall's blow x 2, 60 to 90: %s" % [slams.map(func(h: Dictionary) -> float: return h["amount"])])
	# A series' push: 12 m/s, the fists' blow (no strike's tag), the same way into him.
	creep.global_position = _centre + Vector3(1.3, 0.0, 0.0)
	creep.clear_knockback()
	await game_seconds(1.0)
	from = enemy_hits.size()
	(creep.get(&"hurtbox") as Hurtbox).take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 12.0))
	await game_seconds(0.6)
	var after := hits_on(fused, from).filter(func(h: Dictionary) -> bool: return h["kind"] == HitInfo.KIND_THROW)
	check(after.is_empty(), "§8яа.8а (d) a series' push (12 m/s) into the fused counts nothing: %s" % [after.map(func(h: Dictionary) -> float: return h["amount"])])
	await finish()
	return true


## §8яч.1-2 (task 62.3, ecc78b0d, cd8864f8; the author: «что такое дно нигде не рассказывается»): the floor is
## «кобальт» to the player, captions at the moment - the ampoule «УКОЛ · кобальт +5», at the cap «УКОЛ · кобальт
## на пределе»; a breakdown begins «СРЫВ · барабан молчит 5 с» (the drum silent, §8яу.9) and ends «СРЫВ ·
## кобальт +10»; no «дно» in any of them.
func test_the_floor_is_cobalt_in_the_captions() -> bool:
	await _setup(22209, {&"psychosis/ampoules": 3.0})
	var _bag := spawn(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	await game_seconds(0.4)
	var from := captions.size()
	await _psy(10.0, 40.0)
	await _prick()
	await physics_frames(3)
	var said := Array(captions.slice(from))
	check(said.any(func(c: String) -> bool: return c.begins_with("УКОЛ · кобальт +%d" % int(AMPOULE_FLOOR))), "§8яч.1 the ampoule: «УКОЛ · кобальт +5»: %s" % [said])
	await game_seconds(0.8)
	from = captions.size()
	await _psy(60.0, 80.0)
	await _prick()
	await physics_frames(3)
	said = Array(captions.slice(from))
	check(said.any(func(c: String) -> bool: return c.begins_with("УКОЛ · кобальт на пределе")), "§8яч.2 the ampoule at the cap (60): «УКОЛ · кобальт на пределе»: %s" % [said])
	await finish()
	await _setup(22210)
	_bag = spawn(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	await game_seconds(0.4)
	from = captions.size()
	# The breakdown's caption is a timed one (Events.caption_requested_for).
	var timed: Array[String] = []
	var on_timed := func(text: String, _kind: StringName, _seconds: float) -> void: timed.append(text)
	Events.caption_requested_for.connect(on_timed)
	await _psy(20.0, 100.0)
	await physics_frames(3)
	Events.caption_requested_for.disconnect(on_timed)
	check(timed.any(func(c: String) -> bool: return c.begins_with("СРЫВ · барабан молчит %d с" % int(BREAKDOWN_SEC))), "§8яч.2 a breakdown begins: «СРЫВ · барабан молчит 5 с»: %s" % [timed])
	await game_seconds(BREAKDOWN_SEC + 0.7)
	said = Array(captions.slice(from))
	check(said.any(func(c: String) -> bool: return c.begins_with("СРЫВ · кобальт +%d" % int(BREAKDOWN_FLOOR))), "§8яч.1 a breakdown ends: «СРЫВ · кобальт +10»: %s" % [said])
	check(not (said + timed).any(_says_floor), "§8яч.1 no «дно» to the player: %s %s" % [said, timed])
	await finish()
	return true


## The word «дно» in any of its forms in `text` (a whole word: «одна» is not it).
static func _says_floor(text: String) -> bool:
	var words := RegEx.create_from_string("[а-яё]+")
	for found in words.search_all(text.to_lower()):
		if found.get_string() in ["дно", "дна", "дну", "дном", "дне"]:
			return true
	return false
