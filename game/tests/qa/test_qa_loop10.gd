## Acceptance, rules 8c.2 and 8c.5-10 (task 10, D-045; 823cab3, 58b3cbc, 3ab9ddb,
## df8b51d): the drum's loop at preset 7.
## 5: a swing of the fists that hit anyone takes 0.4 s off the recharge (a swing,
##    not an enemy; a strike out of a dash too; the strong strike not); the base 6 s;
##    the 4 s floor only on the base («Циатим»), «Рекуператор» 0.3 more a swing.
## 6-7: RMB with the drum charged - the strike and the chamber under the hammer fired
##    at the blow; the hammer on to the next loaded one; the empties skipped.
## 2, 8: not charged - 12 and 9.6 m/s and 1.2 s before the next; a passive chamber's
##    misfire «ОСЕЧКА · «Имя»» is an uncharged strike and spends the charge; a strike
##    broken off in its windup, or with nobody alive, spends nothing.
## 9 as §8яу.12-16 (task 50) changed it: Q only charged and with somebody alive - the drum
##    spins and fires a loaded chamber drawn at random (one loaded - that one), no strong
##    blow, for the charge (6 s, the fists charge it), the pause 0.35 s, the hammer past
##    the drawn one; a passive's misfire the whole charge, half with «Храповик»
##    (`drum/ratchet` 1, `drum/q_misfire_cost` 0.5). The old step (q_cost_mode,
##    q_recharge, passive_skip_cost) is gone.
## 10: the fists glow - teal charged, violet with an overclocked one under the hammer
##    (§8яу.6; it was the cursed one); with rules 8ya-d.1 (task 25) the next chamber's
##    family's colour (amber the technics'), a passive next never lit (it was grey steel),
##    dim while it charges (it was nothing).
##
## The code (game-developer2's slice 10.2): DrumController strike_shot(),
## charge_by_fists(), cooldown_left(), install(); Drum shot_chamber(); DrumLoop
## glows(). Until the code holds `drum/charge_per_hit`, PENDING; the tests that
## fire by RMB wait for the strike too (`strike/windup`, game-developer's 10.1).
## The others start the recharge by Q (its shot spends the charge, §8яу.12).
extends "res://tests/qa/qa_base.gd"

## task-10.cfg's drum: the loop, the rewards' drum, no grab, no psychosis bonus.
const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## Rules 8c.5, 8c.1-2, 8c.9, 3a.3.
const BASE := 6.0
const CHARGE := 0.4
const WINDUP := 0.25
const UNCHARGED_COOLDOWN := 1.2
## «Циатим-46» a card at the power 1 (§8яс, on both steps; 0.8 before).
const TSIATIM := 0.867
## The floor of 8b.15 raised for its test: two «Циатим» of 0.867 make 6 x 0.75 = 4.51, over the game's 4 s.
const FLOOR_RAISED := 5.0
const SKIP_LOCK := 0.35
## Rules 3a, the wave of the presets: 25 to everyone within 5 m.
const WAVE_DAMAGE := 25.0

var _centre := Vector3.ZERO


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = Vector3.INF
	for clear: float in [4.5, 3.5, 2.5, 2.0]:
		_centre = _open_spot(clear)
		if _centre.is_finite():
			break
	check(_centre.is_finite(), "control: open floor in the room")
	if not _centre.is_finite():
		_centre = arena.to_global(Vector3.ZERO)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## The point nearest the room's centre with `clear` m of floor round it: free in
## the layout and no body of the world there (the layout alone missed an obstacle
## standing on the centre of the tier's first room).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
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


func _ahead(distance: float, degrees: float = 0.0) -> Vector3:
	return _centre + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## Puts `enemy` back at `at`, standing, and the hero at the centre aiming +X.
func _reset(enemy: Enemy, at: Vector3) -> void:
	enemy.global_position = at
	enemy.clear_knockback()
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(1)


func _hammer() -> int:
	return drum.drum.shot_chamber(true)


func _strike_hits(enemy: Node3D, from: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hit in hits_on(enemy, from):
		if hit["tag"] == &"strike":
			out.append(hit)
	return out


func _strike_node() -> Node:
	for node in player.find_children("*", "", true, false):
		if node.has_method(&"is_winding_up"):
			return node
	return null


## Q with the drum charged: a loaded chamber fires and the recharge begins (§8яу.12: the
## charge spent as by the strike). The time it was taken.
func _q() -> float:
	await _ready_drum()
	var at := clock.now
	await tap(&"drum_click")
	await game_seconds(0.4)
	return at + TICK


## RMB once and the time the windup and the blow took.
func _rmb() -> void:
	await tap(&"grab")
	await game_seconds(WINDUP + 0.15)


## The recharge left now, less what time takes: how much `act` took off it.
func _taken_by(act: Callable) -> float:
	var left := float(drum.cooldown_left())
	var t0 := clock.now
	await act.call()
	return left - float(drum.cooldown_left()) - (clock.now - t0)


## 6, 7, 2: the charged strike fires the chamber at the blow - the strike 20 and
## the wave 25 - the hammer back on the wave (the empties skipped), the recharge
## 6 s; the next RMB at once is an uncharged strike of 12.
func test_a_charged_strike_fires_the_chamber_at_the_blow_then_strikes_uncharged() -> bool:
	await _setup(10201)
	var bag := await _enemy(&"creep", _ahead(1.5))
	var side := await _enemy(&"creep", _ahead(3.5, 100.0))
	await _ready_drum()
	check_eq(_hammer(), 0, "§8b.2 the wave (chamber 1) under the hammer")
	var shots := fired.size()
	var pressed := clock.now
	Input.action_press(&"grab")
	var shot_at := -1.0
	for tick in 40:
		await physics_frames(1)
		if tick == 1:
			Input.action_release(&"grab")
		if shot_at < 0.0 and fired.size() > shots:
			shot_at = clock.now
		if not _strike_hits(bag).is_empty() and shot_at > 0.0:
			break
	check_eq(fired.size() - shots, 1, "§8c.6 the charged RMB fires once")
	if fired.size() > shots:
		check_eq(fired[shots].get("module"), &"wave", "§8c.6 the chamber under the hammer: the wave")
	var hits := _strike_hits(bag)
	check_eq(hits.size(), 1, "§8c.6 and strikes")
	if not hits.is_empty():
		check_near(float(hits[0]["amount"]), 20.0, "§8c.1 the charged strike deals 20", 0.001)
		check_near(float(hits[0]["knockback"]), 16.0, "§8c.1 and pushes 16 m/s", 0.001)
		check(shot_at >= pressed + WINDUP - TICK, "§8c.6 the chamber fires at the blow, not at the press (%.3f s after)" % (shot_at - pressed))
		check_near(shot_at, float(hits[0]["t"]), "§8c.6 the shot and the blow together", 2.0 * TICK)
	var by_wave := hits_on(side).filter(func(h: Dictionary) -> bool: return h["kind"] == HitInfo.KIND_DRUM and h["tag"] == &"wave")
	check(by_wave.size() == 1 and is_equal_approx(float(by_wave[0]["amount"]), WAVE_DAMAGE), "§8c.6 the wave hit the creep at the side for 25: %s" % [by_wave.map(func(h: Dictionary) -> float: return h["amount"])])
	check(not drum.is_ready(), "§8c.6 the drum recharges")
	if shot_at > 0.0:
		check_near(float(drum.cooldown_left()), BASE - (clock.now - shot_at), "§8c.5 the recharge 6 s", 2.0 * TICK)
	check_eq(_hammer(), 0, "§8c.7 on to the next loaded one: the wave again (the empties skipped)")
	# At once: uncharged, 12 and 9.6 m/s, nothing fired.
	await _reset(bag, _ahead(1.5))
	var from := enemy_hits.size()
	shots = fired.size()
	await _rmb()
	var next := _strike_hits(bag, from)
	check_eq(next.size(), 1, "§8c.2 the charged strike has no pause of its own: the next RMB strikes at once")
	if not next.is_empty():
		check_near(float(next[0]["amount"]), 12.0, "§8c.2 uncharged: 20 x 0.6 = 12", 0.001)
		check_near(float(next[0]["knockback"]), 9.6, "§8c.2 uncharged: 16 x 0.6 = 9.6 m/s", 0.001)
	check_eq(fired.size(), shots, "§8c.2 the uncharged strike fires nothing")
	# Charged again: the wave once more.
	await game_seconds(UNCHARGED_COOLDOWN)
	await _reset(bag, _ahead(1.5))
	await _ready_drum()
	shots = fired.size()
	await _rmb()
	check(fired.size() == shots + 1 and fired[-1].get("module") == &"wave", "§8c.7 every charged strike with the wave alone is the wave")
	await finish()
	return true


## 5: 6 s with no swings; a punch that hit three - 0.4, not 1.2; a miss - 0; the
## strong strike - 0 (58b3cbc); a strike out of a dash - 0.4.
func test_the_fists_charge_0_4_a_swing_that_hit() -> bool:
	await _setup(10202)
	var three: Array[Enemy] = []
	for degrees: float in [-35.0, 0.0, 35.0]:
		three.append(await _enemy(&"creep", _ahead(1.5, degrees)))
	drum.install(2, &"chain")
	await physics_frames(2)
	var shot_at := await _q()
	# No swings: ready 6 s after.
	while not drum.is_ready() and clock.now - shot_at < 8.0:
		await physics_frames(1)
	check_near(clock.now - shot_at, BASE, "§8c.5/§8c.9 with no swings the drum is ready in 6 s", 3.0 * TICK)
	# The recharge again, then the swings one by one.
	await _q()
	for i in three.size():
		await _reset(three[i], _ahead(1.5, [-35.0, 0.0, 35.0][i]))
	var from := enemy_hits.size()
	var taken := await _taken_by(func() -> void:
		await tap(&"punch")
		await game_seconds(0.2))
	var struck := 0
	for enemy in three:
		struck += hits_on(enemy, from).size()
	check_eq(struck, 3, "control: the punch hit all three")
	check_near(taken, CHARGE, "§8c.5 a swing that hit three takes 0.4 s, not 1.2", 2.0 * TICK)
	await game_seconds(0.5)
	aim(Vector3.LEFT)
	taken = await _taken_by(func() -> void:
		await tap(&"punch")
		await game_seconds(0.2))
	check_near(taken, 0.0, "§8c.5 a swing that hit nobody takes nothing", 2.0 * TICK)
	await game_seconds(0.5)
	for i in three.size():
		await _reset(three[i], _ahead(1.5, [-35.0, 0.0, 35.0][i]))
	from = enemy_hits.size()
	taken = await _taken_by(func() -> void:
		await _rmb())
	check(not _strike_hits(three[1], from).is_empty(), "control: the uncharged strike landed")
	check_near(taken, 0.0, "§8c.5 (58b3cbc) the strong strike does not charge the drum", 2.0 * TICK)
	await game_seconds(UNCHARGED_COOLDOWN)
	# A strike out of a dash: the hero 5 m behind the creep, dashing at it.
	for enemy in three:
		enemy.global_position = _ahead(30.0) if enemy != three[1] else _ahead(2.0)
		enemy.clear_knockback()
	place_player(_ahead(-3.5))
	aim(Vector3.RIGHT)
	await physics_frames(2)
	from = enemy_hits.size()
	var left := float(drum.cooldown_left())
	var t0 := clock.now
	Input.action_press(&"dash")
	var punched := false
	for i in 40:
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
		if player.is_dashing() and not punched:
			await tap(&"punch")
			punched = true
		if not hits_on(three[1], from).is_empty():
			break
	Input.action_release(&"dash")
	await physics_frames(2)
	check(not hits_on(three[1], from).is_empty(), "control: the strike out of the dash landed")
	if not drum.is_ready():
		check_near(left - float(drum.cooldown_left()) - (clock.now - t0), CHARGE, "§8c.5 a strike out of a dash is a swing: 0.4", 2.0 * TICK)
	await finish()
	return true


## 5 (8b.15): two «Циатим» - the base floored (reward/drum_cooldown_min raised to 5 s: two «Циатим» of 0.867
## make 4.51, over the game's 4 - §8яс; 3.84 floored at 4.0 before); the fists go under it (one swing: 4.6);
## «Рекуператор» 0.3 more a swing (0.7).
func test_the_4_s_floor_holds_the_base_only_and_the_recuperator_adds_0_3() -> bool:
	var up := global_script(&"Upgrades")
	await _setup(10203, {&"reward/drum_cooldown_min": FLOOR_RAISED})
	up.call(&"apply", {&"tsiatim": 2})
	var bag := await _enemy(&"creep", _ahead(1.5))
	drum.install(2, &"chain")
	await physics_frames(2)
	var shot_at := await _q()
	check_near(float(drum.cooldown_left()) + (clock.now - shot_at), FLOOR_RAISED, "§8b.15/§8c.5 two «Циатим»: 6 x 0.75 = 4.51, floored at the floor 5.0", 3.0 * TICK)
	await _reset(bag, _ahead(1.5))
	var taken := await _taken_by(func() -> void:
		await tap(&"punch")
		await game_seconds(0.2))
	check_near(taken, CHARGE, "§8c.5 the fists go under the floor: 5.0 - 0.4 = 4.6", 2.0 * TICK)
	up.call(&"clear")
	up.call(&"apply", {&"recuperator": 1})
	director.run.upgrades[&"recuperator"] = 1
	await physics_frames(2)
	await _q()
	await _reset(bag, _ahead(1.5))
	taken = await _taken_by(func() -> void:
		await tap(&"punch")
		await game_seconds(0.2))
	check(not drum.is_ready(), "control: the drum still recharging for «Рекуператор»")
	check_near(taken, CHARGE + 0.3, "§8c.5 «Рекуператор»: 0.4 + 0.3 = 0.7 a swing, past the floor", 2.0 * TICK)
	up.call(&"clear")
	await finish()
	return true


## 8, R-48: a passive chamber - «ОСЕЧКА · «Кинетик»», the strike uncharged (12),
## nothing fired, the hammer on, the recharge 6 s again; then 1.2 s before a strike.
func test_a_passive_chamber_misfires_strikes_uncharged_and_spends_the_charge() -> bool:
	await _setup(10204)
	drum.install(1, &"kinetic")
	var bag := await _enemy(&"creep", _ahead(1.5))
	await _ready_drum()
	await _rmb()
	check_eq(_hammer(), 1, "control: after the wave the kinetic chamber (2) is under the hammer")
	await game_seconds(UNCHARGED_COOLDOWN)
	await _reset(bag, _ahead(1.5))
	await _ready_drum()
	var from := enemy_hits.size()
	var heard := captions.size()
	var strike := _strike_node()
	await tap(&"grab")
	var blow_at := -1.0
	for tick in 30:
		await physics_frames(1)
		if not _strike_hits(bag, from).is_empty():
			blow_at = float(_strike_hits(bag, from)[0]["t"])
			break
	var hits := _strike_hits(bag, from)
	check_eq(hits.size(), 1, "§8c.8 the misfire is a strike")
	if not hits.is_empty():
		check_near(float(hits[0]["amount"]), 12.0, "§8c.8 uncharged: 12", 0.001)
	var said := false
	for i in range(heard, captions.size()):
		said = said or captions[i].begins_with("ОСЕЧКА · «Кинетик»")
	check(said, "§8c.8 «ОСЕЧКА · «Кинетик»»: %s" % [captions.slice(heard)])
	check_eq(_hammer(), 0, "§8c.8 the hammer on: the wave")
	check(not drum.is_ready(), "§8c.8 the charge is spent")
	if blow_at > 0.0:
		check_near(float(drum.cooldown_left()) + (clock.now - blow_at), BASE, "§8c.8 the recharge 6 s again", 2.0 * TICK)
	# R-48: the misfire's strike waits 1.2 s too.
	var began := -1.0
	while blow_at > 0.0 and clock.now - blow_at < 2.0 and began < 0.0:
		Input.action_press(&"grab")
		await physics_frames(1)
		if bool(strike.call(&"is_winding_up")):
			began = clock.now
		Input.action_release(&"grab")
		await physics_frames(1)
		if began < 0.0 and bool(strike.call(&"is_winding_up")):
			began = clock.now
	if began > 0.0:
		check(began - blow_at >= UNCHARGED_COOLDOWN - TICK, "§8c.8 (R-48) after the misfire 1.2 s before the next strike (%.3f)" % (began - blow_at))
	await finish()
	return true


## 8 (3ab9ddb): the charged strike broken off in its windup - nothing fired, the
## drum still charged, the hammer where it was; RMB with nobody alive - the same.
func test_a_strike_broken_off_or_with_nobody_alive_spends_nothing() -> bool:
	await _setup(10205)
	var bag := await _enemy(&"creep", _ahead(1.5))
	await _ready_drum()
	var shots := fired.size()
	await tap(&"grab")
	await game_seconds(0.08)
	# Task 25 §1, 8ya-d.5b: a blow that pushes the hero 6 m/s or more breaks the windup (a light
	# one no longer does).
	player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, bag, Vector3.LEFT, 8.0))
	await game_seconds(WINDUP + 0.2)
	check(_strike_hits(bag).is_empty(), "control: the strike was broken off")
	check_eq(fired.size(), shots, "§8c.8 broken off: nothing fired")
	check(drum.is_ready(), "§8c.8 broken off: the drum still charged")
	check_eq(_hammer(), 0, "§8c.8 broken off: the hammer where it was")
	kill(bag)
	await game_seconds(0.5)
	check(waves.get_enemies().filter(func(e: Node) -> bool: return is_instance_valid(e) and not (e as Enemy).health.is_dead()).is_empty(), "control: nobody alive")
	await _rmb()
	check_eq(fired.size(), shots, "§8c.8 nobody alive: nothing fired")
	check(drum.is_ready(), "§8c.8 nobody alive: the drum still charged")
	await finish()
	return true


## The tick the game took Q in _q_and_stand.
var _q_at := 0.0


## The hero standing at the centre presses Q, then holds a move: how long after
## Q he set off (the pause of §8яу.12). Waits the pause out before returning.
func _q_and_stand() -> float:
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var start := player.global_position
	# The game takes a press on the second tick (tap()).
	Input.action_press(&"drum_click")
	await physics_frames(2)
	_q_at = clock.now
	Input.action_release(&"drum_click")
	hold(&"move_up")
	var moved_at := -1.0
	for tick in 60:
		await physics_frames(1)
		if flat_distance(player.global_position, start) > 0.01:
			moved_at = clock.now
			break
	release(&"move_up")
	await game_seconds(SKIP_LOCK + 0.1)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(1)
	return moved_at - _q_at if moved_at > 0.0 else 1.0


## §8яу.12-14 (task 50): Q of the loop. Uncharged - nothing, no pause. One loaded chamber (the wave) -
## Q fires it: no strong blow, the recharge 6 s the fists charge, the pause 0.35 s. Nobody alive - nothing.
func test_q_fires_a_loaded_chamber_for_the_charge() -> bool:
	await _setup(10206)
	var bag := await _enemy(&"creep", _ahead(1.5))
	check_near(Tuning.default_of(&"drum/q_misfire_cost"), 0.5, "§8яу.16 drum/q_misfire_cost 0.5")
	await _ready_drum()
	# The wave alone: Q fires it.
	var shots := fired.size()
	var from := enemy_hits.size()
	var stood := await _q_and_stand()
	var pressed := _q_at
	check_eq(fired.size() - shots, 1, "§8яу.12 one loaded chamber: Q fires it")
	if fired.size() > shots:
		check_eq(fired[shots].get("module"), &"wave", "§8яу.12 the wave")
		check_eq(fired[shots].get("via"), &"q", "§8яу.33 its record says Q")
	check(_strike_hits(bag, from).is_empty(), "§8яу.12 no strong blow with Q's shot")
	check_near(float(drum.cooldown_left()) + (clock.now - pressed), BASE, "§8яу.12 Q spends the charge: the recharge 6 s", 3.0 * TICK)
	check_near(stood, SKIP_LOCK, "§8яу.12 the pause 0.35 s (drum/skip_lock)", 3.0 * TICK)
	# Q while it recharges: nothing, no pause.
	shots = fired.size()
	stood = await _q_and_stand()
	check_eq(fired.size(), shots, "§8яу.12 Q only charged: nothing while it recharges")
	check(stood < 3.0 * TICK, "§8яу.12 uncharged: no pause (set off %.3f s after Q)" % stood)
	await _reset(bag, _ahead(1.5))
	from = enemy_hits.size()
	var taken := await _taken_by(func() -> void:
		await tap(&"punch")
		await game_seconds(0.2))
	check_eq(hits_on(bag, from).size(), 1, "control: the punch landed")
	check_near(taken, CHARGE, "§8c.5 the fists charge Q's recharge", 2.0 * TICK)
	# Nobody alive: Q does nothing.
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and not (enemy as Enemy).health.is_dead():
			kill(enemy)
	await game_seconds(0.5)
	await _ready_drum()
	shots = fired.size()
	await tap(&"drum_click")
	await physics_frames(2)
	check_eq(fired.size(), shots, "§8яу.12 (§3.2) nobody alive: Q does nothing")
	await finish()
	return true


## §8яу.12, 16: three loaded (the wave, «Кинетик», «Разрядник») - Q fires one of them drawn at random, the
## hammer past it; a passive's misfire the whole charge, with «Храповик» (`drum/ratchet` 1) half of it.
func test_q_draws_among_the_loaded_and_the_ratchet_halves_a_misfire() -> bool:
	await _setup(10210)
	await _enemy(&"creep", _ahead(6.0))
	var shots := 0
	drum.install(1, &"kinetic")
	drum.install(2, &"chain")
	await physics_frames(2)
	var seen: Dictionary = {}
	var past := true
	var passive_whole := true
	for i in 40:
		await _ready_drum()
		shots = fired.size()
		drum.dry_click()
		if fired.size() == shots:
			failures.append("control: Q of a charged drum fired nothing")
			break
		var chamber := int(fired[shots].get("chamber", -1))
		seen[chamber] = int(seen.get(chamber, 0)) + 1
		past = past and _hammer() == (chamber + 1) % 3
		if chamber == 1:
			passive_whole = passive_whole and is_equal_approx(float(drum.cooldown_left()), BASE)
		await game_seconds(SKIP_LOCK + 0.05)
	check(seen.has(0) and seen.has(1) and seen.has(2) and seen.size() == 3, "§8яу.12 Q draws among the loaded chambers: %s" % [seen])
	check(past, "§8яу.12 after Q the hammer stands past the drawn chamber")
	check(passive_whole, "§8яу.12, 16 a passive's misfire through Q: the whole charge without «Храповик»")
	# «Храповик»: a misfire through Q half the charge, a shot the whole.
	knob(&"drum/ratchet", 1.0)
	var half := false
	var whole := false
	for i in 40:
		await _ready_drum()
		shots = fired.size()
		drum.dry_click()
		if fired.size() == shots:
			break
		var left := float(drum.cooldown_left())
		if int(fired[shots].get("chamber", -1)) == 1:
			half = is_equal_approx(left, BASE * 0.5)
			if not half:
				failures.append("§8яу.16 «Храповик»: a misfire through Q costs half the charge (3 s): %.2f" % left)
				break
		elif is_equal_approx(left, BASE):
			whole = true
		await game_seconds(SKIP_LOCK + 0.05)
		if half and whole:
			break
	check(half and whole, "§8яу.16 «Храповик»: Q's misfire 3 s, Q's shot 6 s (half %s, whole %s)" % [half, whole])
	unknob(&"drum/ratchet")
	await finish()
	return true


## §8яу.15 (task 50): «Пулемётная лента» - Q (and the strike) draw among the firing chambers only: a
## passive never comes up, an overclocked one does; the recharge x0.9 (belt/reload).
func test_the_belt_draws_the_firing_ones_and_reloads_x0_9() -> bool:
	var up := global_script(&"Upgrades")
	await _setup(10209)
	await _enemy(&"creep", _ahead(6.0))
	drum.install(1, &"kinetic")
	drum.install(2, &"chain", true)
	await physics_frames(2)
	await _ready_drum()
	var shots := fired.size()
	drum.dry_click()
	var plain := float(drum.cooldown_total())
	check(fired.size() > shots and plain > 0.0, "control: a Q before «Лента»: %.2f s" % plain)
	up.call(&"apply", {&"belt": 1})
	# The overclocked one's +10 a shot would bring a breakdown, and the drum silent in it (§8яу.9): not this test's.
	knob(&"psychosis/overclock_shot", 0.0)
	await game_seconds(1.0)
	var seen := {}
	var reload := -1.0
	for i in 30:
		await _ready_drum()
		shots = fired.size()
		drum.dry_click()
		if fired.size() == shots:
			failures.append("control: Q of a charged drum fired nothing")
			break
		var id := StringName(fired[shots].get("module", &""))
		seen[id] = int(seen.get(id, 0)) + 1
		if id == &"wave":
			reload = float(drum.cooldown_total())
		await game_seconds(SKIP_LOCK + 0.05)
	check(not seen.has(&"kinetic"), "§8яу.15 «Лента»: a passive never comes up: %s" % [seen])
	check(seen.has(&"chain") and seen.has(&"wave"), "§8яу.15 «Лента»: the firing ones, the overclocked among them: %s" % [seen])
	check_near(reload, plain * 0.9, "§8яу.15 «Лента»: the recharge x0.9 (%.2f of %.2f)" % [reload, plain], 0.01)
	unknob(&"psychosis/overclock_shot")
	up.call(&"clear")
	await finish()
	return true


## The fists' glow: its nodes, whether they show, and their colour.
func _glow() -> Dictionary:
	var loop: Node = null
	for node in main.find_children("*", "", true, false):
		if node.has_method(&"glows") and node.has_method(&"shown"):
			loop = node
			break
	if loop == null:
		return {"found": false}
	var nodes: Array = loop.call(&"glows")
	var shown := false
	var color := Color(0, 0, 0, 0)
	var energy := 0.0
	for glow: Node3D in nodes:
		if glow.is_visible_in_tree():
			shown = true
			for child in glow.find_children("*", "MeshInstance3D", true, false):
				var material := (child as MeshInstance3D).get_active_material(0) as StandardMaterial3D
				if material != null:
					color = material.emission if material.emission_enabled else material.albedo_color
					energy = material.emission_energy_multiplier if material.emission_enabled else material.albedo_color.a
					break
	return {"found": true, "count": nodes.size(), "shown": shown, "color": color, "energy": energy}


static func _close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.06 and absf(a.g - b.g) < 0.06 and absf(a.b - b.b) < 0.06


## 10 (3ab9ddb) as rules 8ya-d.1 changed it (task 25 §2-3, game-developer's 3f95581): teal with
## an active of the teal family next and the drum charged, violet with an overclocked one (§8яу.6;
## it was the cursed one); a passive next never lights them (a misfire ahead - it was grey steel);
## recharging dim in the next chamber's colour (it was dark). The hammer moved by RMB (Q draws at
## random since §8яу.12).
func test_the_fists_glow_by_the_charge_and_the_chamber() -> bool:
	await _setup(10208)
	await _enemy(&"creep", _ahead(6.0))
	drum.install(1, &"kinetic")
	drum.install(2, &"chain")
	await physics_frames(2)
	await _ready_drum()
	await physics_frames(3)
	var glow := _glow()
	check(bool(glow.get("found", false)) and int(glow.get("count", 0)) >= 1, "§8c.10 the fists have a glow")
	check(bool(glow.get("shown", false)) and _close(glow.get("color", Color()), Palette.HERO), "§8c.10 charged, an active under the hammer: the hero's teal %s" % [glow.get("color")])
	var bright := float(glow.get("energy", 0.0))
	await _rmb()
	await game_seconds(0.2)
	glow = _glow()
	check(not drum.is_ready(), "control: the drum recharges after the strike")
	check_eq(_hammer(), 1, "control: the passive (2) under the hammer")
	check(not bool(glow.get("shown", true)), "§8яд.1 a passive next, recharging: not lit")
	await _ready_drum()
	await physics_frames(3)
	glow = _glow()
	check(not bool(glow.get("shown", true)), "§8яд.1 (it was grey steel) charged, a passive under the hammer: never lit - %s" % [glow.get("color")])
	# «Разрядник» (the chain, the amber family) next, recharging: dim in its colour (§8яд.1; it
	# was dark).
	await game_seconds(UNCHARGED_COOLDOWN)
	await _rmb()
	await game_seconds(0.2)
	check(not drum.is_ready(), "control: the drum recharges after the misfire")
	check_eq(_hammer(), 2, "control: the chain (3) under the hammer")
	glow = _glow()
	var amber: Color = glow.get("color", Color())
	check(bool(glow.get("shown", false)) and amber.h >= 0.05 and amber.h <= 0.11 and amber.s >= 0.5, "§8яд.1 recharging, «Разрядник» next: the technics' amber %s" % [amber])
	check(float(glow.get("energy", 0.0)) < bright * 0.7, "§8яд.1 recharging: dim (%.2f against charged %.2f)" % [float(glow.get("energy", 0.0)), bright])
	# Charged, the plain «Разрядник» next: its amber, not violet.
	await _ready_drum()
	await physics_frames(3)
	glow = _glow()
	var plain: Color = glow.get("color", Color())
	check(bool(glow.get("shown", false)) and plain.h >= 0.05 and plain.h <= 0.11 and not _close(plain, Palette.GLITCH), "control: charged, the plain «Разрядник» next - amber %s" % [plain])
	# §8яу.6: the same chamber overclocked - the glitch's (task 57: its white, the ball static).
	check(drum.drum.overclock(&"chain"), "control: «Разрядник» overclocked")
	await physics_frames(3)
	check_eq(_hammer(), 2, "control: the overclocked «Разрядник» (3) under the hammer")
	glow = _glow()
	check(bool(glow.get("shown", false)) and _close(glow.get("color", Color()), Palette.GLITCH), "§8яу.6 charged, an overclocked one under the hammer: the glitch's %s" % [glow.get("color")])
	await finish()
	return true
