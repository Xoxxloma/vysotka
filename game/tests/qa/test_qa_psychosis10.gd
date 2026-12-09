## Acceptance, rules 8c.11-12 and 8c.17 (task 10, D-045; e4492c4, 3ab9ddb, df8b51d
## R-51, c52b3f3, 699355e): the cursed chamber and psychosis in the drum's loop.
## 11: the cursed shot - a blast round the hero, 8 m to the enemy's centre, 80 and a
##     push of 18 m/s (the brute x0.25), x `drum/cursed_power` on damage and push,
##     not the radius; the hero unhurt; then +12 psychosis and the blindness 1 s at
##     any psychosis - no shock, no rage; «СБОЙ · слепота».
## 12: phantoms by psychosis as a wave comes - none below 40, 1-2 at 40-69, 3-4 at
##     70+ (at most one a shooter, half the waves), during a breakdown as at 70+; a
##     phantom a real enemy, counted in the wave, glowing violet; the screen's
##     glitches none, light, stronger; the breakdown at 100 - 5 s of a violet fill at
##     half over the world, under the HUD, the phantoms unlit, then 70; no bonus of
##     psychosis with the config; a rest in the middle halves what is piled up, the
##     one before the boss keeps it, her death clears it; the scrap of a room cleared
##     at 40+ x1.5 and 70+ x2, rounded half up, «ЛОМ ×2: +20».
## 17: the record - swings that hit, shots, cursed shots and skips, the phantoms
##     killed, the breakdowns, psychosis every 5 s, health at the tier's exit.
##
## The code (game-developer2's 63f504c): PsychosisLoop, Phantom, DrumController
## set_psychosis_total(), psychosis_total(), RunLog. Until the code holds
## `psychosis/phantoms_40_min`, PENDING.
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"drum/cursed_unseal": 2.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"brute/hp": 100000.0,
	&"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0,
}

var _centre := Vector3.ZERO


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _setup(run_seed: int, knobs: Dictionary = {}, staged: bool = true) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	if staged:
		await stage()
	_centre = Vector3.INF
	for clear: float in [4.5, 3.5, 2.5, 2.0]:
		_centre = _open_spot(clear)
		if _centre.is_finite():
			break
	if not _centre.is_finite():
		_centre = arena.to_global(Vector3.ZERO)
	if staged:
		place_player(_centre)
		aim(Vector3.RIGHT)
	await physics_frames(2)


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


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


func _loop() -> Node:
	return tree.get_first_node_in_group(&"psychosis_loop")


func _phantom(enemy: Node) -> bool:
	return enemy != null and enemy.has_meta(&"phantom")


## The Phantom node of a phantom enemy (its glow and rims).
func _phantom_node(enemy: Node) -> Node:
	for node in enemy.find_children("*", "", true, false):
		if node.has_method(&"is_glowing"):
			return node
	return null


func _live() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in waves.get_enemies():
		if is_instance_valid(node) and node is Enemy and not (node as Enemy).health.is_dead():
			out.append(node as Enemy)
	return out


## Waits until wave `index` began and its enemies came in (no new one for 1 s).
func _wave_in(index: int, limit: float = 60.0) -> void:
	var until := clock.now + limit
	while clock.now < until and int(waves.get(&"wave_index")) < index:
		await physics_frames(1)
	var count := -1
	var steady := clock.now
	var settle := clock.now + 6.0
	while clock.now < settle:
		await physics_frames(1)
		var live := _live()
		if live.size() != count:
			count = live.size()
			steady = clock.now
		elif count > 0 and clock.now - steady >= 1.0 and live.all(func(e: Enemy) -> bool: return e.is_active()):
			break


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(1)


## The hammer to the chamber `chamber` (0-based) by Q, the drum charged after.
func _to_chamber(chamber: int) -> bool:
	for k in 8:
		await _ready_drum()
		if drum.drum.shot_chamber(true) == chamber:
			return true
		await tap(&"drum_click")
		await game_seconds(0.45)
	return false


## Whether the camera's frame shows a body standing at `at` (its middle, ~1 m up).
func _in_frame(at: Vector3) -> bool:
	var camera := tree.root.get_viewport().get_camera_3d()
	return camera != null and camera.is_position_in_frustum(at + Vector3(0.0, 1.0, 0.0))


## A floor point of the room the camera's frame does not show (the farthest such), else INF.
func _out_of_frame() -> Vector3:
	var bounds := arena.get_bounds()
	var best := Vector3.INF
	var best_length := 0.0
	var z := bounds.position.y + 1.0
	while z < bounds.end.y - 1.0:
		var x := bounds.position.x + 1.0
		while x < bounds.end.x - 1.0:
			var at := Vector3(x, 0.0, z)
			if not _in_frame(at) and flat_distance(at, _centre) > best_length:
				best = at
				best_length = flat_distance(at, _centre)
			x += 1.0
		z += 1.0
	return best


## 11 as rules 8ya-b.3 changed it (task 23, game-developer2's 4e28155): the cursed chamber -
## every enemy in the camera's frame struck by a discharge, 80 (x power), no push (a discharge,
## not a blast); one out of the frame untouched; the brute 80 too; the hero unhurt; +12; the
## blindness 1 s and no shock and no rage at psychosis 10, 50 and 80; «СБОЙ · слепота»; power 2 -
## 160. (8c.11's blast - 80 within 8 m, a push of 18 - is gone from the loop.)
func test_the_cursed_blast_80_within_8_m_then_12_and_the_blindness() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.11: the cursed blast"):
		return true
	if not awaits_text("func on_screen", "rules 8ya-b.3: the cursed chamber's discharge"):
		return true
	for row: Array in [[10.0, 1.0], [50.0, 1.0], [80.0, 2.0]]:
		await _setup(10501, {&"drum/cursed_power": row[1]})
		var near := await _enemy(&"creep", _centre + Vector3.BACK * 7.8)
		var far := await _enemy(&"creep", _centre + Vector3.FORWARD * 8.3)
		var brute := await _enemy(&"brute", _centre + Vector3.LEFT * 5.0)
		var hidden_at := _out_of_frame()
		var hidden: Enemy = null
		if hidden_at.is_finite():
			hidden = await _enemy(&"creep", hidden_at)
		drum.install(1, &"kinetic")
		await physics_frames(2)
		# The wave and «Кинетик» are 2: the cursed chamber unsealed (R-53).
		check(await _to_chamber(6), "control: the cursed chamber (7) under the hammer")
		var places := {near: _centre + Vector3.BACK * 7.8, far: _centre + Vector3.FORWARD * 8.3, brute: _centre + Vector3.LEFT * 5.0}
		if hidden != null:
			places[hidden] = hidden_at
		for enemy: Enemy in places:
			enemy.clear_knockback()
			enemy.global_position = places[enemy]
		drum.call(&"set_psychosis_total", float(row[0]))
		await _ready_drum()
		place_player(_centre)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		for enemy: Enemy in [near, far, brute]:
			check(_in_frame(enemy.global_position), "control: %s in the frame" % enemy.name)
		if hidden != null:
			check(not _in_frame(hidden.global_position), "control: a creep out of the frame at %s" % hidden.global_position)
		var before := float(drum.call(&"psychosis_total"))
		var hp := player.health.hp
		var heard := captions.size()
		var blind_from := blinds.size()
		var near_from := near.global_position
		await tap(&"grab")
		await game_seconds(0.4)
		var power: float = row[1]
		for enemy: Enemy in [near, far, brute]:
			var struck := hits_on(enemy).filter(func(h: Dictionary) -> bool: return h["kind"] == HitInfo.KIND_DRUM)
			check(not struck.is_empty() and is_equal_approx(float(struck[0]["amount"]), 80.0 * power), "§8яб.3 %s on the screen takes %.0f: %s" % [enemy.name, 80.0 * power, struck.map(func(h: Dictionary) -> float: return h["amount"])])
			if not struck.is_empty():
				check_near(float(struck[0]["knockback"]), 0.0, "§8яб.3 a discharge, no push", 0.001)
		if hidden != null:
			check(hits_on(hidden).filter(func(h: Dictionary) -> bool: return h["kind"] == HitInfo.KIND_DRUM).is_empty(), "§8яб.3 a creep out of the frame untouched")
		else:
			print("NOTE §8яб.3 the whole room in the frame: none out of it to check")
		check(flat_distance(near.global_position, near_from) < 0.3, "§8яб.3 the creep not flung: %.2f m" % flat_distance(near.global_position, near_from))
		check_near(player.health.hp, hp, "§8c.11 the hero is not hurt by his blast, nor shocked (psychosis %.0f)" % row[0], 0.001)
		check_near(float(drum.call(&"psychosis_total")) - before, 12.0, "§8c.11 +12 psychosis (psychosis/per_glitch)", 0.001)
		check_eq(blinds.size() - blind_from, 1, "§8c.11 the blindness at psychosis %.0f" % row[0])
		if blinds.size() > blind_from:
			check_near(blinds[blind_from], 1.0, "§8c.11 for 1 s", 0.001)
		var said := false
		for i in range(heard, captions.size()):
			said = said or captions[i].begins_with("СБОЙ · слепота")
		check(said, "§8c.11/§10.5 «СБОЙ · слепота»: %s" % [captions.slice(heard)])
		var raged := false
		for enemy in [near, far, brute]:
			raged = raged or (enemy.has_method(&"is_enraged") and bool(enemy.call(&"is_enraged")))
		check(not raged, "§8c.11 no rage of the enemies at psychosis %.0f" % row[0])
		await finish()
	return true


## 12: the phantoms as wave 2 comes - by psychosis set between the waves: 30 none,
## 45 one or two, 75 three or four. Twelve fights each.
func test_the_phantoms_of_a_wave_by_psychosis_as_it_comes() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.12: the phantoms"):
		return true
	for row: Array in [[30.0, 0, 0], [45.0, 1, 2], [75.0, 3, 4]]:
		var counts: Dictionary = {}
		var runs := 0
		for run_seed in range(10510, 10540):
			if runs >= 4:
				break
			await _setup(run_seed, {&"tier/wave_timeout": 1000.0}, false)
			var info: Dictionary = director.call(&"room_info")
			if info.get("type") != &"fight":
				await finish()
				continue
			runs += 1
			await _wave_in(0)
			var first := _live()
			check(first.all(func(e: Enemy) -> bool: return not _phantom(e)), "§8c.12 below 40 at the room's start: no phantom in wave 1")
			drum.call(&"set_psychosis_total", float(row[0]))
			for enemy in first:
				kill(enemy)
			await _wave_in(1, 10.0)
			var phantoms := _live().filter(func(e: Enemy) -> bool: return _phantom(e))
			counts[phantoms.size()] = int(counts.get(phantoms.size(), 0)) + 1
			var shooters := phantoms.filter(func(e: Enemy) -> bool: return e.get_script().get_global_name() == &"Shooter")
			check(shooters.size() <= 1, "§8c.12 at most one phantom shooter: %d" % shooters.size())
			if float(row[0]) < 70.0:
				check(shooters.is_empty(), "§8c.12 no phantom shooter below 70")
			await finish()
		check(runs >= 3, "control: fights met (%d)" % runs)
		var allowed := range(int(row[1]), int(row[2]) + 1)
		for count: int in counts:
			check(allowed.has(count), "§8c.12 psychosis %.0f: %d-%d phantoms a wave, seen %d (%s)" % [row[0], row[1], row[2], count, counts])
		# Both counts of a level (1 and 2, 3 and 4): by 600 draws in the test below - here
		# the waves' phantoms in a real room, in range (the gate's time, game-developer2).
	return true


## 12, R-51: the draw of a wave's phantoms (PsychosisLoop.phantom_scenes, the
## wave's call) - 600 draws: 40+ one or two (both seen), no shooter; 70+ three or four, a
## shooter in about half the waves, never two; 100 (the breakdown) as 70+.
func test_the_phantom_draws_70_up_half_with_one_shooter() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.12: the shooter's share"):
		return true
	await _setup(10541)
	var loop := _loop()
	check(loop != null, "control: the loop's psychosis is there")
	if loop == null:
		await finish()
		return true
	var shooter_scene := load("res://enemies/phantom_shooter.tscn")
	for total: float in [45.0, 75.0, 100.0]:
		drum.call(&"set_psychosis_total", total)
		await physics_frames(1)
		var with_shooter := 0
		var sizes := {}
		for i in 600:
			var scenes: Array = loop.call(&"phantom_scenes")
			sizes[scenes.size()] = true
			var shooters := scenes.filter(func(s: PackedScene) -> bool: return s == shooter_scene).size()
			check(shooters <= 1, "§8c.12 never two phantom shooters")
			with_shooter += 1 if shooters == 1 else 0
		if total < 70.0:
			check(sizes.keys().all(func(n: int) -> bool: return n == 1 or n == 2) and sizes.size() == 2, "§8c.12 psychosis %.0f: 1 or 2 a wave, both seen (%s)" % [total, sizes.keys()])
			check_eq(with_shooter, 0, "§8c.12 psychosis %.0f: no phantom shooter below 70" % total)
			continue
		check(sizes.keys().all(func(n: int) -> bool: return n == 3 or n == 4) and sizes.size() == 2, "§8c.12/R-51 psychosis %.0f: 3 or 4 a wave (%s)" % [total, sizes.keys()])
		# 3.3 sigma of 600 draws: +-0.067.
		check(absf(float(with_shooter) / 600.0 - 0.5) <= 0.07, "§8c.12 psychosis %.0f: a shooter in half the waves (%d of 600)" % [total, with_shooter])
		if total >= 100.0:
			break
	await finish()
	return true


## 12: a phantom is a real enemy - it strikes the hero, takes his blows, dies, and
## the room is not cleared while it lives; it glows violet, red rims; during a
## breakdown it glows no more.
func test_a_phantom_is_a_real_enemy_counted_in_its_wave() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.12: a phantom is an enemy"):
		return true
	var found := false
	for run_seed in range(10550, 10570):
		# The whole wave before the next (tier/wave_next_share 1; 0.6 the default since task 32 T1 would bring the
		# next one while the phantom lives - the phantom counted in its wave is the case here).
		await _setup(run_seed, {&"tier/wave_timeout": 1000.0, &"tier/wave_next_share": 1.0, &"creep/damage": 8.0}, false)
		if (director.call(&"room_info") as Dictionary).get("type") != &"fight":
			await finish()
			continue
		found = true
		await _wave_in(0)
		drum.call(&"set_psychosis_total", 75.0)
		for enemy in _live():
			kill(enemy)
		await _wave_in(1, 10.0)
		var phantoms: Array = _live().filter(func(e: Enemy) -> bool: return _phantom(e) and e.get_script().get_global_name() == &"Creep")
		check(not phantoms.is_empty(), "control: a phantom creep in the wave")
		if phantoms.is_empty():
			await finish()
			break
		var phantom: Enemy = phantoms[0]
		var ghost := _phantom_node(phantom)
		check(ghost != null and bool(ghost.call(&"is_glowing")), "§8c.12 the phantom's body glows violet")
		check(ghost != null and not (ghost.call(&"rims") as Array).is_empty(), "§8c.12 red rims as an enemy's")
		# It strikes: the hero by it, nothing else near.
		for enemy in _live():
			if enemy != phantom:
				kill(enemy)
		var hp := player.health.hp
		var until := clock.now + 8.0
		while clock.now < until and player.health.hp >= hp:
			place_player(phantom.global_position + Vector3.RIGHT * 1.6)
			await physics_frames(1)
		check(player.health.hp < hp, "§8c.12 the phantom strikes the hero (8 of a creep)")
		check(director.state == RunDirector.State.FIGHT, "§8c.12 the room is still fought while the phantom lives")
		var its_hp := hp_of(phantom)
		place_player(phantom.global_position + Vector3.RIGHT * 1.6)
		aim_at(phantom.global_position)
		await tap(&"punch")
		await game_seconds(0.3)
		check(hp_of(phantom) < its_hp, "§8c.12 it takes the hero's punch")
		# A breakdown: it glows no more, then again.
		drum.call(&"set_psychosis_total", 100.0)
		await physics_frames(3)
		var loop := _loop()
		check(loop != null and bool(loop.call(&"is_breaking")), "§8c.12 psychosis 100: the breakdown")
		check(ghost != null and not bool(ghost.call(&"is_glowing")), "§8c.12 in the breakdown the phantom glows no more")
		kill(phantom)
		await game_seconds(1.0)
		check(director.state != RunDirector.State.FIGHT or _live().is_empty(), "§8c.12 the phantom killed - the wave is done")
		await finish()
		break
	check(found, "control: a tier whose first room is a fight")
	return true


## 12: the breakdown at 100 by a cursed shot at 95 - 5 s of a violet fill at half
## over the world and under the HUD, then psychosis 70.
func test_the_breakdown_at_100_five_seconds_then_70() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.12: the breakdown"):
		return true
	await _setup(10571)
	await _enemy(&"creep", _centre + Vector3.LEFT * 6.0)
	drum.install(1, &"kinetic")
	await physics_frames(2)
	check(await _to_chamber(6), "control: the cursed chamber under the hammer")
	drum.call(&"set_psychosis_total", 95.0)
	await _ready_drum()
	var loop := _loop()
	var began := -1.0
	place_player(_centre)
	await tap(&"grab")
	for tick in 60:
		await physics_frames(1)
		if loop != null and bool(loop.call(&"is_breaking")):
			began = clock.now
			break
	check(began > 0.0, "§8c.12 the cursed shot at 95 brings psychosis to 100: the breakdown")
	if began > 0.0:
		var fill: ColorRect = loop.call(&"get_fill")
		check(fill != null and fill.is_visible_in_tree(), "§8c.12 the violet fill is on")
		if fill != null:
			check_near(fill.color.a, 0.5, "§8c.12 (df8b51d) a fill at half over the world", 0.02)
			check(fill.color.b > fill.color.g and fill.color.r > fill.color.g, "§8c.12 the fill is violet: %s" % fill.color)
			var layer := fill.get_parent() as CanvasLayer
			var hud_layer: int = int(overlay.get(&"layer")) if overlay is CanvasLayer else 50
			check(layer != null and layer.layer < int(hud_layer), "§8c.12 the HUD over the fill (%s under %s)" % [layer.layer if layer != null else -1, hud_layer])
		while bool(loop.call(&"is_breaking")) and clock.now - began < 7.0:
			await physics_frames(1)
		check_near(clock.now - began, 5.0, "§8c.12 the breakdown lasts 5 s", 2.0 * TICK)
		check_near(float(drum.call(&"psychosis_total")), 70.0, "§8c.12 after it psychosis 70", 0.001)
		check(not fill.is_visible_in_tree(), "§8c.12 the fill is gone")
	await finish()
	return true


## 12: the screen's glitches - none below 40, bursts of 2-3 stripes at 40-69, of
## 4-6 with the HUD shaken farther at 70+.
func test_the_screen_glitches_none_light_stronger() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.12: the screen's glitches"):
		return true
	await _setup(10572)
	await _enemy(&"creep", _centre + Vector3.LEFT * 6.0)
	var loop := _loop()
	var seen := {}
	for total: float in [30.0, 45.0, 75.0]:
		drum.call(&"set_psychosis_total", total)
		var most := 0
		var shake := 0.0
		var until := clock.now + 6.0
		while clock.now < until:
			await physics_frames(1)
			most = maxi(most, int(loop.call(&"stripes_shown")))
			var shift: Variant = loop.call(&"hud_shift") if loop.has_method(&"hud_shift") else Vector2.ZERO
			shake = maxf(shake, (shift as Vector2).length() if shift is Vector2 else 0.0)
		seen[total] = [most, shake]
	check_eq(int(seen[30.0][0]), 0, "§8c.12 below 40 the screen is honest: no stripes")
	check(int(seen[45.0][0]) >= 1, "§8c.12 at 40-69 light glitches: stripes %s" % [seen[45.0]])
	check(int(seen[75.0][0]) > int(seen[45.0][0]), "§8c.12 at 70+ stronger: more stripes (%s vs %s)" % [seen[75.0], seen[45.0]])
	check(float(seen[75.0][1]) > float(seen[45.0][1]), "§8c.12 at 70+ the HUD trembles more (%s vs %s)" % [seen[75.0], seen[45.0]])
	await finish()
	return true


## 12 (df8b51d, task-10.cfg): with the bonus off a punch is 10 at psychosis 80.
func test_no_bonus_of_psychosis_with_the_config() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.12: no bonus"):
		return true
	await _setup(10573)
	var bag := await _enemy(&"creep", _centre + Vector3.RIGHT * 1.5)
	drum.call(&"set_psychosis_total", 80.0)
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.3)
	var hits := hits_on(bag)
	check(not hits.is_empty() and is_equal_approx(float(hits[0]["amount"]), 10.0), "§8c.12 psychosis 80, bonus 0: a punch is 10: %s" % [hits.map(func(h: Dictionary) -> float: return h["amount"])])
	await finish()
	return true


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## The accumulated part of psychosis (the total less the modules' base).
func _accumulated() -> float:
	return float(drum.psychosis.accumulated)


## 12, R-51, 17: a walk of the tier - the scrap of a fight cleared at 45 is x1.5
## («ЛОМ ×1,5: +15»), at 75 x2 («ЛОМ ×2: +20»), a skirmish x1.5 is 8; the rest in
## the middle halves what is piled up, the base kept; the rest before the boss
## keeps it; the record of the tier writes psychosis every 5 s.
func test_the_scrap_by_psychosis_and_the_rests_on_a_walk() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.12: the scrap and the rests"):
		return true
	await _setup(10574, {}, false)
	var levels: Array[float] = [45.0, 75.0]
	var fights := 0
	var skirmish_seen := false
	var rest_seen := false
	var rest_boss_seen := false
	for room in 14:
		await physics_frames(3)
		var info: Dictionary = director.call(&"room_info")
		var type: StringName = info.get("type", &"")
		if director.state == RunDirector.State.FIGHT:
			var level := levels[fights % 2] if type == &"fight" else 45.0
			var scrap: int = director.run.scrap
			var heard := captions.size()
			# Everything killed but the last, then the psychosis of the clearing set.
			var until := clock.now + 120.0
			while clock.now < until and director.state == RunDirector.State.FIGHT:
				drum.call(&"set_psychosis_total", level)
				for enemy in _live():
					if enemy.is_active():
						kill(enemy)
				await physics_frames(1)
			var base := {&"skirmish": 5, &"fight": 10, &"horde": 15, &"elite": 20}
			if base.has(type):
				var factor := 1.5 if level < 70.0 else 2.0
				var wanted := int(floor(float(base[type]) * factor + 0.5))
				await physics_frames(3)
				check_eq(director.run.scrap - scrap, wanted, "§8c.12 (R-51) a %s cleared at psychosis %.0f: %d x %s = %d" % [type, level, base[type], factor, wanted])
				var said := ""
				for i in range(heard, captions.size()):
					if captions[i].begins_with("ЛОМ"):
						said = captions[i].get_slice("|", 0)
				var factor_text := "1,5" if factor < 2.0 else "2"
				check_eq(said, "ЛОМ ×%s: +%d" % [factor_text, wanted], "§8c.12 (3ab9ddb) the caption of the clearing")
				if type == &"fight":
					fights += 1
				if type == &"skirmish":
					skirmish_seen = true
		await physics_frames(5)
		if type == &"rest_boss":
			break
		# Into the next room with 40 piled up: a rest in the middle halves it.
		var base_now := float(drum.call(&"psychosis_total")) - _accumulated()
		drum.call(&"set_psychosis_total", base_now + 40.0)
		var piled := _accumulated()
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(5)
		var next: Dictionary = director.call(&"room_info")
		if next.get("type") == &"rest":
			rest_seen = true
			check_near(_accumulated(), piled * 0.5, "§8c.12 a rest in the middle halves what is piled up (%.1f -> %.1f)" % [piled, _accumulated()], 0.01)
			check_near(float(drum.call(&"psychosis_total")) - _accumulated(), base_now, "§8c.12 the base of the modules stays", 0.01)
		elif next.get("type") == &"rest_boss":
			rest_boss_seen = true
			check_near(_accumulated(), piled, "§8c.12 the rest before the boss keeps psychosis", 0.01)
	check(fights >= 2, "control: two fights cleared (%d)" % fights)
	check(rest_seen and rest_boss_seen, "control: both rests met")
	var curve: Array = (main.get(&"run_log") as RunLog).tier_snapshot().get("psychosis_curve", [])
	check(curve.size() >= 3, "§8c.17 the tier's psychosis curve: %d points" % curve.size())
	for i in range(1, curve.size()):
		check_near(float(curve[i][0]) - float(curve[i - 1][0]), 5.0, "§8c.17 psychosis written every 5 s", 0.1)
	await finish()
	return true


## 12, R-51: her fall (her death) clears what is piled up; the base stays; health at
## the tier's exit is written.
func test_her_death_clears_psychosis_and_the_record_takes_the_exit() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.12: nought after the boss"):
		return true
	await _setup(10575, {&"run/start_at_boss": 1.0, &"boss/hp": 1500.0}, false)
	await game_seconds(1.0)
	var boss: Enemy = null
	for node in waves.get_enemies():
		if node is Enemy and node.get_script().get_global_name() == &"Boss":
			boss = node
	check(boss != null, "control: she is there")
	drum.call(&"set_psychosis_total", 60.0)
	var base := float(drum.call(&"psychosis_total")) - _accumulated()
	if boss != null:
		# She falls down the chute at the end of her fight (Boss: Events.boss_fell; her
		# whole fight to the fall is test_qa_boss_log's): the fall itself here.
		Events.boss_fell.emit(boss)
		await game_seconds(0.5)
		check_near(_accumulated(), 0.0, "§8c.12 (R-51) her death: what was piled up is gone", 0.001)
		check_near(float(drum.call(&"psychosis_total")), base, "§8c.12 (R-51) the base of the modules stays", 0.001)
		var hp_exit: Variant = (main.get(&"run_log") as RunLog).tier_snapshot().get("hp_exit", -1)
		check_near(float(hp_exit), player.health.hp, "§8c.17 health at the tier's exit written", 0.5)
	await finish()
	return true


## 17: the room's record - 3 swings that hit (a miss not), 2 shots of the loop, a
## cursed shot, a phantom killed, a breakdown; the tier's loop counts, the cursed
## skipped by Q counted.
func test_the_record_of_the_loop() -> bool:
	if not awaits("psychosis/phantoms_40_min", "rules 8c.17: the record"):
		return true
	await _setup(10576)
	var log := main.get(&"run_log") as RunLog
	var bag := await _enemy(&"creep", _centre + Vector3.RIGHT * 1.5)
	for i in 3:
		bag.global_position = _centre + Vector3.RIGHT * 1.5
		bag.clear_knockback()
		place_player(_centre)
		aim(Vector3.RIGHT)
		await physics_frames(1)
		await tap(&"punch")
		await game_seconds(0.4)
	aim(Vector3.LEFT)
	await tap(&"punch")
	await game_seconds(0.6)
	aim(Vector3.RIGHT)
	for i in 2:
		await _ready_drum()
		await tap(&"grab")
		await game_seconds(1.4)
	drum.install(1, &"kinetic")
	await physics_frames(2)
	check(await _to_chamber(6), "control: the cursed chamber under the hammer")
	await tap(&"drum_click")
	await game_seconds(0.5)
	check(await _to_chamber(6), "control: the cursed chamber under the hammer again")
	drum.call(&"set_psychosis_total", 95.0)
	await tap(&"grab")
	await game_seconds(6.0)
	var phantom: Enemy = null
	var scenes: Array = _loop().call(&"phantom_scenes") if _loop() != null else []
	drum.call(&"set_psychosis_total", 45.0)
	await physics_frames(1)
	scenes = _loop().call(&"phantom_scenes")
	if not scenes.is_empty():
		phantom = (scenes[0] as PackedScene).instantiate() as Enemy
		phantom.setup(null, arena.nav)
		phantom.position = _centre + Vector3.BACK * 3.0
		waves.add_child(phantom)
		waves.call(&"_track", phantom)
		await physics_frames(3)
		kill(phantom)
		await physics_frames(3)
	var rooms: Array = log.snapshot().get("rooms", [])
	var room: Dictionary = rooms[-1] if not rooms.is_empty() else {}
	check_eq(int(room.get("swings_hit", -1)), 3, "§8c.17 swings that hit: 3 (the miss not, the strikes not)")
	check_eq(int(room.get("loop_shots", -1)), 3, "§8c.17 the loop's shots: the two waves and the cursed")
	check_eq(int(room.get("cursed_shots", -1)), 1, "§8c.17 cursed shots: 1")
	check_eq(int(room.get("breakdowns", -1)), 1, "§8c.17 breakdowns: 1")
	if phantom != null:
		check_eq(int(room.get("phantoms_killed", -1)), 1, "§8c.17 phantoms killed: 1")
	var tier: Dictionary = log.tier_snapshot().get("loop", {})
	check_eq(int(tier.get("cursed_skips", -1)), 1, "§8c.17 the cursed skipped by Q: 1")
	check_eq(int(tier.get("cursed_shots", -1)), 1, "§8c.17 the tier's cursed shots: 1")
	check_eq(int(tier.get("swings_hit", -1)), 3, "§8c.17 the tier's swings that hit: 3")
	await finish()
	return true


var META_PATH: String = qa_meta_path("psychosis10")


func _use_test_meta(scrap: int) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	global_script(&"MetaStore").set(&"path", META_PATH)
	global_script(&"MetaStore").call(&"add_scrap", scrap)


func _drop_test_meta() -> void:
	global_script(&"MetaStore").set(&"path", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


## 11 (c52b3f3, R-53): the module bought before the climb counts towards the unseal
## only with `drum/unseal_bought` 1 (the default, 8b.3): the wave and it are 2 -
## unsealed at once; with 0 (task-10.cfg) - still sealed, the first augment opens it.
func test_the_bought_module_unseals_only_with_unseal_bought() -> bool:
	if not awaits("drum/unseal_bought", "rules 8c.11: the bought module and the seal"):
		return true
	for counts: float in [1.0, 0.0]:
		_use_test_meta(100)
		await start_main(10577, LOOP.merged({&"meta/shop": 1.0, &"drum/unseal_bought": counts}, true))
		no_hit_stop()
		await physics_frames(3)
		check(bool(director.call(&"buy_module")), "control: a module bought before the climb")
		await physics_frames(3)
		if overlay.chambers.is_open():
			await press_key(KEY_2)
			await physics_frames(3)
		check_eq(drum.drum.module_ids().size(), 2, "control: the wave and the bought module in the drum")
		if counts > 0.5:
			check(not bool(drum.drum.sealed), "§8b.3/§8c.11 unseal_bought 1: the wave and the bought one are 2 - unsealed")
		else:
			check(bool(drum.drum.sealed), "§8c.11 (c52b3f3) unseal_bought 0: the bought one does not count - sealed")
			drum.install(2, &"kinetic")
			await physics_frames(1)
			check(not bool(drum.drum.sealed), "§8c.11 the first augment opens it (the wave and it are 2)")
			check_eq(overlay.hud.shot_caption.shown_text(), "КАМОРА ВСКРЫТА", "§8b.3 «КАМОРА ВСКРЫТА»")
		await finish()
		_drop_test_meta()
	return true


## 16v (c52b3f3, 6c96df8): `meta/purchases` 2 - before the climb both things, the
## module at `meta/module_price` 60 and the health at `meta/hp_price` 40, 100 of scrap
## spent; a second module not; the default 1 - one thing only.
func test_both_things_before_the_climb_with_two_purchases() -> bool:
	if not awaits("meta/purchases", "rules 8c.16v: two purchases before the climb"):
		return true
	var store := global_script(&"MetaStore")
	for purchases: float in [2.0, 1.0]:
		# 200: after both (100) still enough for another module (60) - only the rule stops it.
		_use_test_meta(200)
		await start_main(10578, LOOP.merged({&"meta/shop": 1.0, &"meta/purchases": purchases, &"meta/module_price": 60.0, &"meta/hp_price": 40.0}, true))
		no_hit_stop()
		await physics_frames(3)
		var scrap := int(store.call(&"scrap"))
		check(bool(director.call(&"buy_module")), "control: a module bought")
		await physics_frames(3)
		if overlay.chambers.is_open():
			await press_key(KEY_2)
			await physics_frames(3)
		check_eq(scrap - int(store.call(&"scrap")), 60, "§8c.16v the module for 60")
		if purchases > 1.5:
			# A purchase left and the scrap for it: a second module still not - each thing once.
			check(not bool(director.call(&"buy_module")), "§8c.16v each thing once: no second module")
			await physics_frames(3)
			if overlay.chambers.is_open():
				await press_key(KEY_3)
				await physics_frames(3)
			check_eq(scrap - int(store.call(&"scrap")), 60, "§8c.16v nothing spent on a second module")
		# The bought health is an ADD on `player/max_hp`, which this suite SETs: the
		# answer and the scrap spent show the purchase.
		var second: bool = director.call(&"buy_hp")
		await physics_frames(3)
		if purchases > 1.5:
			check(second, "§8c.16v meta/purchases 2: the health too")
			check_eq(scrap - int(store.call(&"scrap")), 100, "§8c.16v the health for 40: 100 spent")
		else:
			check(not second, "§8a.14a meta/purchases 1: one thing only")
			check_eq(scrap - int(store.call(&"scrap")), 60, "§8a.14a nothing more spent")
		await finish()
		_drop_test_meta()
	return true
