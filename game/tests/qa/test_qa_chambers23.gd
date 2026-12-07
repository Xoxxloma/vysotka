## Acceptance, rules 8ya-b with the critic's 8ya-b.7a (task 23, D-074; game-developer2's 4e28155,
## b8c5e0d, 9d11f37, 09f0ebc, f12b176): the chambers' own actions.
## 2: «Синтез» - its core at the aim point draws 1.5 s (6 m round), then blasts 5 m, 60; the brute
##    drawn half as hard; bosses, the Brigade's workers, the fused, the antennas and the core never.
## 6: the throw's point - the mouse's, 10 m at most.
## 5: «Таран-привод»'s wet floor - a body pushed over it slides half as far again (x1/0.67).
## 7a: after a setup chamber (the coupling, the stun, the ram, the arson) the recharge is half.
## (3, the cursed chamber's discharge: test_qa_psychosis10; 4, the canister's pool:
## test_qa_modules_3a.)
## Mutations (the lead): (e) «Синтез» drawing a boss or a Brigade worker; (g) the canister landing
## beyond 10 m; (h) the wet floor not lengthening the push; (i) drum/setup_cooldown not applied.
## The code by name: ModuleEffects (cast, throw_landed, cores, drawn, ram_swing), Enemy
## (knockback_velocity, apply_knockback), DrumController (cooldown_total, install), boss.tscn,
## brigade_worker.tscn.
extends "res://tests/qa/qa_base.gd"

const MARK := "func throw_point"
## 8ya-d.5v: «Импульс»'s chips (game-developer2's ChamberFx.chips); a chip lower than this is under the floor.
const CHIPS_25 := "static func chips("
const FLOOR_SLACK := 0.05
const PRESETS := {
	&"drum/preset": 3.0, &"psychosis/bonus_max": 0.0, &"creep/hp": 100000.0, &"creep/damage": 0.0,
	&"brute/hp": 100000.0, &"brute/damage": 0.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/hp": 1000.0, &"shooter/first_shot": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"fused/damage": 0.0, &"fused/hp": 100000.0,
}
const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"drum/cursed_unseal": 9.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## Rules 8ya-b.2, 6, 5, 7a; 2.2 (the enemies' push fades at 30 m/s²); 8c.5 (the loop's 6 s).
const SYNTH_PULL_SEC := 1.5
const SYNTH_RADIUS := 5.0
const SYNTH_DAMAGE := 60.0
const THROW_REACH := 10.0
const WET := 1.0 / 0.67
const SETUP_SHARE := 0.5
const BASE := 6.0
const FUSED := "res://enemies/fused.tscn"
const CREEP := "res://enemies/creep.tscn"
const BRUTE := "res://enemies/brute.tscn"

var _centre := Vector3.ZERO


func _setup(run_seed: int, knobs: Dictionary, clear: float = 4.0) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	_centre = arena.to_global(Vector3.ZERO)
	for need: float in [clear, clear - 1.0, 2.0]:
		var spot := _open_spot(need)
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


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## An enemy of the scene `path` at `at` - hunting nobody (it stands: the draw and the slide are
## the only things moving it).
func _spawn_path(path: String, at: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(null, arena.nav)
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


## (e) 2: the core at the aim (5 m ahead) - 1.5 s a creep 4 m off is drawn to it, the brute
## half as far, the fused not at all; then 60 within 5 m. The rule's list: neither a boss nor a
## Brigade worker is ever drawn.
func test_synth_draws_1_5_s_then_blasts_never_a_boss_or_a_worker() -> bool:
	if not awaits_text(MARK, "rules 8ya-b.2: «Синтез»"):
		return true
	await _setup(23101, PRESETS)
	var core_at := _centre + Vector3(5.0, 0.0, 0.0)
	var creep := await _spawn_path(CREEP, core_at + Vector3(0.0, 0.0, 4.0))
	var brute := await _spawn_path(BRUTE, core_at + Vector3(0.0, 0.0, -4.0))
	var fused := await _spawn_path(FUSED, core_at + Vector3(4.0, 0.0, 0.0))
	var starts := {creep: creep.global_position, brute: brute.global_position, fused: fused.global_position}
	var landed := [Vector3.INF, -1.0]
	effects.throw_landed.connect(func(_kind: StringName, at: Vector3) -> void:
		landed[0] = at
		landed[1] = clock.now, CONNECT_ONE_SHOT)
	var cast_at := clock.now
	effects.cast(&"heartburst")
	while landed[1] < 0.0 and clock.now - cast_at < 2.0:
		await physics_frames(1)
	check(landed[1] > 0.0 and flat_distance(landed[0], core_at) <= 0.3, "control: the core at the aim point: %s" % [landed[0]])
	var from := enemy_hits.size()
	await game_seconds(SYNTH_PULL_SEC - 0.1)
	var drawn := {}
	for enemy: Enemy in starts:
		drawn[enemy] = flat_distance(starts[enemy], enemy.global_position)
	check(flat_distance(creep.global_position, core_at) < flat_distance(starts[creep], core_at) - 1.0, "§8яб.2 the creep 4 m off drawn to the core: %.2f m" % float(drawn[creep]))
	check(float(drawn[brute]) > 0.2 and float(drawn[brute]) < float(drawn[creep]) * 0.75, "§8яб.2 the brute drawn half as hard: %.2f against %.2f m" % [float(drawn[brute]), float(drawn[creep])])
	check(float(drawn[fused]) < 0.1, "§8яб.2 the fused never drawn: %.2f m" % float(drawn[fused]))
	check(hits_on(creep, from).is_empty(), "§8яб.2 no damage while it draws")
	await game_seconds(0.5)
	var blast := hits_on(creep, from).filter(func(h: Dictionary) -> bool: return h["kind"] == HitInfo.KIND_DRUM)
	check(not blast.is_empty() and is_equal_approx(float(blast[0]["amount"]), SYNTH_DAMAGE), "§8яб.2 then the blast: 60 within 5 m: %s" % [blast.map(func(h: Dictionary) -> float: return h["amount"])])
	await finish()
	# The rule's list by the game's own test of it, on the enemies a room never mixes with a core:
	# the Trio (a boss) and a Brigade worker.
	for path: String in ["res://enemies/boss.tscn", "res://enemies/brigade_worker.tscn"]:
		var node := (load(path) as PackedScene).instantiate()
		check(not bool(ModuleEffects.drawn(node)), "§8яб.2 (e) «Синтез» never draws %s" % path.get_file().get_basename())
		node.free()
	for node: Node in [Enemy.new()]:
		check(bool(ModuleEffects.drawn(node)), "control: an ordinary enemy is drawn")
		node.free()
	return true


## The start and the direction of `length` m of open floor from the room's centre outward.
func _open_way(length: float) -> Array:
	var space := player.get_world_3d().direct_space_state
	for degrees in range(0, 360, 15):
		var way := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(degrees)))
		var to := _centre + way * length
		var query := PhysicsRayQueryParameters3D.create(_centre + Vector3.UP * 0.6, to + Vector3.UP * 0.6, Layers.WORLD)
		query.exclude = [player.get_rid()]
		if space.intersect_ray(query).is_empty() and arena.layout.is_free(Vector2(arena.to_local(to).x, arena.to_local(to).z), 0.6):
			return [_centre, way]
	return []


## Puts the mouse over `target` (test_qa_controls' way): the player's aim point under it.
func _mouse_over(target: Vector3) -> void:
	var camera := main.get_viewport().get_camera_3d()
	var at := tree.root.get_final_transform() * camera.unproject_position(target)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await physics_frames(2)


## (g) 6: the mouse 6 m off - the canister there; the mouse 14 m off - 10 m at most.
func test_the_canister_lands_at_the_mouse_10_m_at_most() -> bool:
	if not awaits_text(MARK, "rules 8ya-b.6: the throw's point"):
		return true
	await _setup(23102, PRESETS, 6.0)
	var way := _open_way(THROW_REACH + 1.0)
	check(not way.is_empty(), "control: 11 m of open floor from the room's middle")
	if way.is_empty():
		await finish()
		return true
	var dir: Vector3 = way[1]
	var _bag := await _enemy(&"creep", _centre - dir * 4.0)
	player.clear_aim_override()
	for row: Array in [[6.0, 6.0], [14.0, THROW_REACH]]:
		await _mouse_over(_centre + dir * float(row[0]))
		var landed := [Vector3.INF]
		effects.throw_landed.connect(func(_kind: StringName, at: Vector3) -> void: landed[0] = at, CONNECT_ONE_SHOT)
		effects.cast(&"arson")
		await game_seconds(1.0)
		check(landed[0].is_finite(), "control: the canister landed (the mouse %.0f m off)" % float(row[0]))
		if landed[0].is_finite():
			var reached := flat_distance(landed[0], _centre)
			check_near(reached, float(row[1]), "§8яб.6 (g) the mouse %.0f m off: the canister at %.0f m (%.2f)" % [float(row[0]), float(row[1]), reached], 0.4)
		await game_seconds(4.5)
	await finish()
	return true


## How far `enemy` slides from a push of `speed` m/s along `dir` (till its push is spent).
func _slide(enemy: Enemy, dir: Vector3, speed: float) -> float:
	var from := enemy.global_position
	enemy.clear_knockback()
	enemy.apply_knockback(dir * speed)
	var far := 0.0
	var until := clock.now + 1.5
	await physics_frames(1)
	while clock.now < until:
		far = maxf(far, flat_distance(from, enemy.global_position))
		if enemy.knockback_velocity().length() < 0.01:
			break
		await physics_frames(1)
	return far


## (h) 5: «Таран-привод»'s swing (140°, 4 m) wets its sector 5 s: a creep pushed 8 m/s over it
## slides half as far again as one pushed on the dry floor behind the hero.
func test_the_wet_floor_lengthens_a_push_half_as_far_again() -> bool:
	if not awaits_text("class_name WetFloor", "rules 8ya-b.5: the wet floor"):
		return true
	await _setup(23103, PRESETS, 4.5)
	effects.call(&"ram_swing", 140.0, 4.0, 30.0, 12.0, 5.0)
	await physics_frames(2)
	var wet := await _spawn_path(CREEP, _centre + Vector3(0.8, 0.0, 0.0))
	var dry := await _spawn_path(CREEP, _centre + Vector3(-1.0, 0.0, 2.5))
	var on_wet := await _slide(wet, Vector3.RIGHT, 8.0)
	var on_dry := await _slide(dry, Vector3.LEFT, 8.0)
	check(on_dry > 0.5, "control: the dry push slid %.2f m" % on_dry)
	check_near(on_wet / maxf(on_dry, 0.01), WET, "§8яб.5 (h) on the wet floor half as far again: %.2f against %.2f m" % [on_wet, on_dry], 0.12)
	await finish()
	return true


## (i) 7a: in the loop, the wave's shot - the recharge 6 s; «Помеха» (a setup chamber) - 3 s.
func test_a_setup_chamber_halves_the_recharge() -> bool:
	if not awaits_text("&\"drum/setup_cooldown\":", "rules 8ya-b.7a: the setups"):
		return true
	await _setup(23104, LOOP)
	var _bag := await _enemy(&"creep", _centre + Vector3(1.5, 0.0, 0.0))
	drum.install(1, &"stun")
	await physics_frames(2)
	for row: Array in [[&"wave", BASE], [&"stun", BASE * SETUP_SHARE]]:
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await physics_frames(2)
		var under := drum.drum.module_at(int(drum.drum.shot_chamber(true)))
		check_eq(under, row[0], "control: %s under the hammer" % row[0])
		var shots := fired.size()
		await tap(&"grab")
		await game_seconds(0.6)
		check(fired.size() > shots, "control: the strike fired %s" % row[0])
		check_near(float(drum.cooldown_total()), float(row[1]), "§8яб.7а (i) after %s the recharge %.0f s" % [row[0], float(row[1])], 0.01)
	await finish()
	return true


## Rules 8ya-d.5v (the author: «более реалистичными»; the lead's «настоящая физика: обломки с весом,
## отскоком»): «Импульс»'s chips fly out and up, then lie on the floor - a second after the shot
## none is under it (the lead after the mutation E3 survived: chips through the floor, seen by a player).
func test_the_wave_s_chips_fly_and_lie_on_the_floor() -> bool:
	if not awaits_text(CHIPS_25, "rules 8ya-d.5v: «Импульс»'s chips (ChamberFx.chips)"):
		return true
	await _setup(2309, PRESETS)
	var _bag := spawn(&"creep", _centre + Vector3(2.5, 0.0, 0.0))
	await physics_frames(3)
	effects.cast(&"wave")
	var highest := -INF
	var until := clock.now + 1.0
	while clock.now < until:
		await physics_frames(1)
		for node in effects.find_children("*", "RigidBody3D", true, false):
			highest = maxf(highest, (node as Node3D).global_position.y)
	var chips: Array[Node3D] = []
	for node in effects.find_children("*", "RigidBody3D", true, false):
		chips.append(node as Node3D)
	check(not chips.is_empty(), "control: «Импульс»'s chips there a second after the shot")
	check(highest > 0.3, "§8яд.5в the chips fly up: %.2f m at most" % highest)
	var under: Array = chips.filter(func(chip: Node3D) -> bool: return chip.global_position.y < -FLOOR_SLACK)
	check(under.is_empty(), "§8яд.5в a second after the shot every chip on the floor (none under it): %d of %d under, the lowest %.2f m" % [under.size(), chips.size(), chips.map(func(c: Node3D) -> float: return c.global_position.y).min() if not chips.is_empty() else 0.0])
	await finish()
	return true
