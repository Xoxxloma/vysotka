## Stage 1 acceptance: the dummy, live tuning through the debug HUD, restart and
## clicks on the debug panel, in the real playground scene.
extends "res://tests/qa/stage1_case.gd"


## Types a value into the HUD row of a Tuning key, the way the author does.
func _tune_in_hud(key: StringName, value: float) -> bool:
	var spin := hud.get_spin_box(key)
	if spin == null:
		failures.append("the debug HUD has no row for `%s`" % key)
		return false
	spin.value = value
	return true


func _shoot() -> void:
	await tap(&"shoot")
	await physics_frames(ticks_for(tuned(&"gun/cooldown")) + 1)


func _swing() -> void:
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/cooldown")) + 1)


func _stand_in_front_of(dummy: Dummy) -> bool:
	await place_player(dummy.global_position.x, dummy.global_position.z + 1.5)
	return await aim_at(dummy.global_position)


# --- dummy -------------------------------------------------------------------

func test_dummy_dies_once_and_comes_back_whole() -> bool:
	if not await start_game():
		return true
	var target := dummies[1]
	var spawn := target.global_position
	var label := target.get_node(^"HpLabel") as Label3D
	if not await aim_at(spawn):
		return true
	var died := [0]
	listen(Events.enemy_died, func(enemy: Node3D, _hit: HitInfo) -> void:
		if enemy == target:
			died[0] += 1)
	await _shoot()
	check_eq(label.text, "%d/%d" % [ceili(target.health.hp), ceili(target.health.max_hp)], "the label shows the dummy's hp")
	for i in ceili(tuned(&"dummy/hp") / tuned(&"gun/damage")) - 1:
		await _shoot()
	check(target.health.is_dead(), "the dummy is dead")
	check_eq(died[0], 1, "enemy_died was emitted once")
	check(not target.visible, "a dead dummy is hidden")
	check_eq(target.collision_layer, 0, "a dead dummy does not block bodies")
	check_eq(target.hurtbox.collision_layer, 0, "a dead dummy cannot be hit")

	# The next round flies through the empty place.
	var ammo := gun.ammo
	await _shoot()
	check_eq(gun.ammo, ammo - 1, "control: the shot through the dead dummy was fired")
	check(target.health.is_dead(), "the dead dummy stays dead when shot")
	check_eq(died[0], 1, "and does not die twice")

	await physics_frames(ticks_for(tuned(&"dummy/respawn_sec")) + 3)
	check(not target.health.is_dead(), "the dummy came back after dummy/respawn_sec")
	check_near(target.health.hp, tuned(&"dummy/hp"), "with full hp")
	check(target.visible, "visible")
	check_eq(target.collision_layer, Layers.ENEMY_BODY, "on the enemy body layer")
	check_eq(target.hurtbox.collision_layer, Layers.ENEMY_HURTBOX, "with its hurtbox on the enemy hurtbox layer")
	check(flat(target.global_position).distance_to(flat(spawn)) < 0.01, "at its spawn point, wherever it was pushed")
	check_eq(label.text, "%d/%d" % [ceili(target.health.max_hp), ceili(target.health.max_hp)], "the label shows full hp again")
	check_eq(dummies.size(), tree.get_nodes_in_group(&"enemies").size(), "no dummy was added or lost")
	return true


## Edge case: a swing around the moment a dummy comes back. The dummy is made to
## die from one hit and return quickly, and the player swings non-stop, so the
## swings drift across every phase of the respawn.
func test_swings_around_the_respawn_never_hit_a_dummy_that_was_dead() -> bool:
	if not await start_game():
		return true
	var target := dummies[1]
	if not await _stand_in_front_of(target):
		return true
	# No knockback, so the dummy stays in reach; one hit kills once it has come back once.
	if not _tune_in_hud(&"dummy/hp", 2.0) or not _tune_in_hud(&"dummy/respawn_sec", 0.4):
		return true
	if not _tune_in_hud(&"melee/knockback", 0.0):
		return true
	var first_life_hits := ceili(target.health.hp / tuned(&"melee/damage")) - 1
	var was_dead := [false]
	var landed := [0]
	var landed_on_dead := [0]
	var kills := [0]
	listen(melee.hit_landed, func(hurtbox: Hurtbox, _hit: HitInfo) -> void:
		landed[0] += 1
		if was_dead[0]:
			landed_on_dead[0] += 1
		if hurtbox.health.is_dead():
			kills[0] += 1)
	var hp_at_return_ok := true
	var returns := 0
	var maximum := roundi(tuned(&"gun/ammo_max"))
	var ammo_ok := true
	for tick in 1500:
		was_dead[0] = target.health.is_dead()
		if tick % 4 == 0:
			press(&"melee")
		if tick % 4 == 2:
			release(&"melee")
		await physics_frames(1)
		if was_dead[0] and not target.health.is_dead():
			returns += 1
			# It came back during this tick: it must be whole.
			if not is_equal_approx(target.health.hp, target.health.max_hp):
				hp_at_return_ok = false
		if gun.ammo < 0 or gun.ammo > maximum:
			ammo_ok = false
	release_all()
	check(returns >= 10 and kills[0] >= 10, "control: the dummy died and came back many times (%d kills, %d returns)" % [kills[0], returns])
	check_eq(landed_on_dead[0], 0, "edge case: no swing lands on a dummy in the tick it comes back")
	check(hp_at_return_ok, "edge case: the dummy is whole in the tick it comes back")
	check_eq(landed[0], kills[0] + first_life_hits, "control: after the first life every landed swing was a kill")
	check(ammo_ok, "the magazine stayed within 0..max the whole time")
	return true


# --- live tuning ---------------------------------------------------------------

func test_ammo_max_changes_apply_at_once() -> bool:
	if not await start_game():
		return true
	var reported: Array[Vector2i] = []
	listen(Events.ammo_changed, func(current: int, maximum: int) -> void: reported.append(Vector2i(current, maximum)))
	if not _tune_in_hud(&"gun/ammo_max", 3.0):
		return true
	check_eq(gun.ammo, 3, "lowering gun/ammo_max cuts the magazine to the new maximum")
	check(not reported.is_empty() and reported.back() == Vector2i(3, 3), "the change is announced as 3/3, got %s" % [reported])
	await frames(2)
	var status := hud.get_node(^"Status") as Label
	check(status.text.contains("AMMO 3/3"), "the HUD shows 3/3, got `%s`" % status.text)

	var target := dummies[1]
	if not await _stand_in_front_of(target):
		return true
	await _swing()
	check_near(target.health.hp, tuned(&"dummy/hp") - tuned(&"melee/damage"), "control: the swing landed")
	check_eq(gun.ammo, 3, "a melee hit does not go above the lowered maximum")

	_tune_in_hud(&"gun/ammo_max", 8.0)
	check_eq(gun.ammo, 3, "raising gun/ammo_max does not hand out rounds")
	await _swing()
	check_eq(gun.ammo, 4, "but hits can now fill the bigger magazine")
	check(reported.back() == Vector2i(4, 8), "and it is announced as 4/8, got %s" % [reported.back()])
	return true


func test_speed_damage_and_reach_changes_apply_at_once() -> bool:
	if not await start_game():
		return true
	await place_player(-6.0, 3.0)
	if not _tune_in_hud(&"player/speed", 3.0):
		return true
	press(&"move_right")
	await physics_frames(30)
	check_near(player.velocity.length(), 3.0, "player/speed 3: the player runs at 3 m/s", 0.01)
	_tune_in_hud(&"player/speed", 12.0)
	await physics_frames(30)
	check_near(player.velocity.length(), 12.0, "player/speed 12 while the key is held: 12 m/s, no restart", 0.01)
	release_all()
	await physics_frames(30)

	var target := dummies[1]
	if not await aim_at(target.global_position):
		return true
	_tune_in_hud(&"gun/damage", 5.0)
	await _shoot()
	check_near(target.health.hp, tuned(&"dummy/hp") - 5.0, "gun/damage 5: the next shot deals 5")

	if not await _stand_in_front_of(target):
		return true
	_tune_in_hud(&"melee/range", 0.5)
	var hp := target.health.hp
	await _swing()
	check_near(target.health.hp, hp, "melee/range 0.5: a swing from 1.5 m no longer reaches")
	_tune_in_hud(&"melee/range", 2.2)
	await _swing()
	check(target.health.hp < hp, "melee/range back to 2.2: the swing reaches again")
	return true


func test_reset_button_restores_defaults() -> bool:
	if not await start_game():
		return true
	_tune_in_hud(&"player/speed", 3.0)
	_tune_in_hud(&"gun/ammo_max", 2.0)
	check_eq(gun.ammo, 2, "control: the magazine was cut")
	Tuning.reset_all()
	check_near(tuned(&"player/speed"), Tuning.default_of(&"player/speed"), "reset restores player/speed")
	check_near(hud.get_spin_box(&"player/speed").value, Tuning.default_of(&"player/speed"), "and the HUD row shows it")
	check_eq(gun.max_ammo(), roundi(Tuning.default_of(&"gun/ammo_max")), "reset restores gun/ammo_max")
	check_eq(gun.ammo, 2, "reset does not hand out rounds")
	return true


## Nonsense typed into the debug HUD must not break the game.
func test_extreme_tuning_values_do_not_break_the_game() -> bool:
	if not await start_game():
		return true
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var moves: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"dash", &"melee", &"shoot"]
	for value: float in [0.0, -1.0, 1000.0]:
		for key in Tuning.keys():
			var spin := hud.get_spin_box(key)
			if spin != null:
				spin.value = value
		var problem := ""
		for tick in 180:
			if tick % 6 == 0:
				for action in moves:
					if rng.randf() < 0.5:
						press(action)
					else:
						release(action)
				move_mouse(Vector2(rng.randf_range(0.0, 1600.0), rng.randf_range(0.0, 900.0)))
			await frames(1)
			if problem == "":
				if not player.global_position.is_finite():
					problem = "frame %d: player position is %s" % [tick, player.global_position]
				elif not is_inside_room(player.global_position):
					problem = "frame %d: the player left the room at %s" % [tick, player.global_position]
		release_all()
		print("QA extreme tuning %s: %s" % [value, problem if problem != "" else "ok"])
		check(problem == "", "every Tuning key set to %s: %s" % [value, problem])
		Tuning.reset_all()
		await frames(30)
		check_near(Engine.time_scale, 1.0, "time runs at normal speed after the reset from %s" % value)
		await place_player(0.0, 3.0)
	return true


# --- restart -------------------------------------------------------------------

func test_restart_rebuilds_the_scene_and_keeps_tuning() -> bool:
	if not await start_game():
		return true
	_tune_in_hud(&"player/speed", 3.0)
	_tune_in_hud(&"gun/ammo_max", 4.0)
	var target := dummies[1]
	if not await aim_at(target.global_position):
		return true
	await _shoot()
	await _shoot()
	press(&"move_left")
	await physics_frames(40)
	release_all()
	check_eq(gun.ammo, 2, "control: two rounds were spent")
	check(target.health.hp < tuned(&"dummy/hp"), "control: the dummy was damaged")
	var old_scene := main
	var old_player := player
	var root_children := tree.root.get_child_count()

	await tap(&"restart")
	await frames(3)
	check(not is_instance_valid(old_scene), "restart removed the old scene")
	check(not is_instance_valid(old_player), "and the old player")
	if not bind():
		return true
	check(main != null and main.scene_file_path == MAIN_SCENE, "the same scene was loaded again")
	check_eq(tree.root.get_child_count(), root_children, "nothing was left behind under the root")
	check_eq(tree.get_nodes_in_group(&"player").size(), 1, "there is one player")
	check_eq(dummies.size(), 3, "there are three dummies")
	check(flat(player.global_position).distance_to(flat(arena.get_player_spawn())) < 0.3, "the player is back at the spawn point")
	check_near(player.health.hp, player.health.max_hp, "the player is at full hp")
	for dummy in dummies:
		check_near(dummy.health.hp, tuned(&"dummy/hp"), "every dummy is at full hp")
	check_near(tuned(&"player/speed"), 3.0, "tuned player/speed survived the restart")
	check_eq(gun.max_ammo(), 4, "tuned gun/ammo_max survived the restart")
	check_eq(gun.ammo, 4, "the new run starts with a full magazine of the tuned size")
	check_near(Engine.time_scale, 1.0, "time runs at normal speed after the restart")

	# The rebuilt scene plays: input still reaches the new player and the new gun.
	press(&"move_right")
	await physics_frames(30)
	check_near(player.velocity.length(), 3.0, "the new player moves at the tuned speed", 0.01)
	release_all()
	if not await aim_at(dummies[1].global_position):
		return true
	await _shoot()
	check_eq(gun.ammo, 3, "the new gun fires")
	check_near(dummies[1].health.hp, tuned(&"dummy/hp") - tuned(&"gun/damage"), "and hits")
	return true


func test_restart_in_the_middle_of_a_dash_and_twice_in_a_row() -> bool:
	if not await start_game():
		return true
	press(&"move_left")
	await tap(&"dash")
	await tap(&"restart", 1)
	await tap(&"restart", 1)
	await frames(4)
	release_all()
	if not bind():
		return true
	await physics_frames(5)
	check_eq(tree.get_nodes_in_group(&"player").size(), 1, "there is one player after a double restart")
	check(not player.is_dashing(), "the new player is not dashing")
	check(not player.health.invulnerable, "the new player is not invulnerable")
	check(player_hit(1.0), "and can be hit")
	return true


# --- debug panel ---------------------------------------------------------------

func test_clicks_on_the_open_debug_panel_do_not_attack() -> bool:
	if not await start_game():
		return true
	var target := dummies[1]
	if not await _stand_in_front_of(target):
		return true
	var aim_screen := mouse_position()
	var swings := [0]
	var shots := [0]
	listen(melee.swing_started, func() -> void: swings[0] += 1)
	listen(gun.fired, func(_from: Vector3, _to: Vector3) -> void: shots[0] += 1)

	check(not hud.is_panel_visible(), "the panel is closed at start")
	await tap(&"debug_toggle")
	check(hud.is_panel_visible(), "F1 opens the panel")
	var panel := hud.get_node(^"Panel") as Control
	var on_panel := panel.get_global_rect().get_center()
	check(not panel.get_global_rect().has_point(aim_screen), "control: the dummy is not under the panel")

	move_mouse(on_panel)
	await frames(2)
	check(hud.is_pointer_over(), "control: the cursor is over the panel")
	await tap(&"melee")
	await tap(&"shoot")
	await physics_frames(20)
	check_eq(swings[0], 0, "edge case: a left click on the panel does not swing")
	check_eq(shots[0], 0, "edge case: a right click on the panel does not shoot")
	check_eq(gun.ammo, roundi(tuned(&"gun/ammo_max")), "no round was spent")

	# Off the panel the same clicks attack again, with the panel still open.
	move_mouse(aim_screen)
	await frames(2)
	await tap(&"shoot")
	await physics_frames(20)
	check_eq(shots[0], 1, "off the panel the gun fires with the panel open")

	# A closed panel never eats clicks, wherever the cursor is.
	await tap(&"debug_toggle")
	check(not hud.is_panel_visible(), "F1 closes the panel")
	move_mouse(on_panel)
	await frames(2)
	await tap(&"shoot")
	await physics_frames(20)
	check_eq(shots[0], 2, "with the panel closed a click in the same place fires")
	return true


func test_debug_panel_gives_the_keyboard_back() -> bool:
	if not await start_game():
		return true
	await place_player(2.0, 3.0)
	await tap(&"debug_toggle")
	await frames(2)
	# The first row is always on screen; rows further down may be scrolled away.
	var spin := hud.get_spin_box(Tuning.keys()[0])
	if spin == null:
		failures.append("no HUD row for the first Tuning key")
		return true
	var line := spin.get_line_edit()
	var swings := [0]
	listen(melee.swing_started, func() -> void: swings[0] += 1)
	move_mouse(line.get_global_rect().get_center())
	await frames(2)
	# A real left click into the number field.
	await tap(&"melee")
	await frames(2)
	check(tree.root.gui_get_focus_owner() == line, "control: a click gives the number field the keyboard")
	check_eq(swings[0], 0, "and that click does not swing")
	move_mouse(Vector2(1200.0, 450.0))
	await frames(2)
	check(tree.root.gui_get_focus_owner() == null, "leaving the panel gives the keyboard back to the game")
	press(&"move_right")
	await physics_frames(20)
	check(player.velocity.x > 1.0, "and the move keys work")
	release_all()
	return true


func test_hud_lists_every_tuning_key_the_game_uses() -> bool:
	if not await start_game():
		return true
	await frames(2)
	var missing: Array[StringName] = []
	for key in Tuning.keys():
		if hud.get_spin_box(key) == null:
			missing.append(key)
	check(missing.is_empty(), "every Tuning key has a row in the HUD, missing: %s" % [missing])
	for key: StringName in [
		&"player/speed", &"player/dash_speed", &"player/dash_duration", &"player/dash_cooldown",
		&"melee/damage", &"melee/range", &"melee/arc_deg", &"melee/cooldown",
		&"gun/damage", &"gun/cooldown", &"gun/ammo_max", &"gun/ammo_per_melee_hit", &"gun/ammo_per_melee_kill",
		&"dummy/hp", &"dummy/respawn_sec",
	]:
		check(hud.get_spin_box(key) != null, "`%s` is tunable from the first frame" % key)
	return true


## The playground has the same pause screen as the run.
func test_pause_and_restart_from_the_pause_in_the_playground() -> bool:
	if not await start_game():
		return true
	var old_scene := main
	await place_player(2.0, 3.0)
	await tap(&"pause", 1)
	await frames(2)
	check(tree.paused, "Esc pauses the playground")
	var frozen_at := player.global_position
	press(&"move_right")
	await frames(20)
	release_all()
	check(player.global_position.distance_to(frozen_at) < 0.001, "the player does not move while paused")
	await tap(&"restart")
	await frames(6)
	check(not is_instance_valid(old_scene), "R on the pause screen reloads the playground")
	check(not tree.paused, "and does not leave it paused")
	if not bind():
		return true
	press(&"move_right")
	await physics_frames(20)
	release_all()
	check(player.velocity.x > 1.0 or player.global_position.x > arena.get_player_spawn().x + 0.5, "the reloaded playground is not frozen")
	return true
