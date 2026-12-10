## Acceptance: where systems meet (rules sections 2-8 together).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const FAST := {&"wave/spawn_telegraph": 0.0}

var grab: Grab
## A node that runs before everything else in a physics tick (see _first_in_tick).
var _early: Node
var _early_call: Callable = Callable()


class EarlyTick:
	extends Node

	var job: Callable = Callable()

	func _physics_process(_delta: float) -> void:
		if job.is_valid():
			var run := job
			job = Callable()
			run.call()


func _setup(run_seed: int, knobs: Dictionary = {}, staged: bool = true) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	if staged:
		await stage()
	grab = player.weapon_mount.get_node(^"Grab") as Grab
	await physics_frames(1)


func test_the_last_enemy_dies_in_the_hands_the_room_clears_and_the_next_one_starts_clean() -> bool:
	await _setup(2001, FAST.merged({&"creep/hp": 1000.0}), false)
	# Kill all but one, wave after wave, and hold the last one.
	var last: Enemy = null
	for step in 20:
		var alive := waves.get_enemies()
		if waves.wave_index == waves.wave_count - 1 and alive.size() == 1:
			last = alive[0] as Enemy
			break
		for enemy in alive:
			if waves.wave_index < waves.wave_count - 1 or enemy != alive[alive.size() - 1]:
				kill(enemy)
		await physics_frames(2)
	check(last != null, "control: one enemy of the last wave is left")
	if last == null:
		await finish()
		return true
	place_player(last.global_position + Vector3(-1.4, 0.0, 0.0))
	aim(Vector3.RIGHT)
	last.setup(null, arena.nav)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == last, "control: the last enemy is held")
	check_near(player.speed_scale, 0.7, "control: the hero is slowed")
	effects.cast(&"chain")
	kill(last)
	await game_seconds(1.0)
	check(not grab.is_holding(), "§2.7 the enemy died in the hands: they are free")
	check_eq(director.state, RunDirector.State.CLEARED, "§8.3 with its last enemy dead the room is cleared")
	check(await walk_through(Door.KIND_NEXT), "§8.3 the hero walks out")
	check_eq(room_label(), "1·2", "control: in the next room")
	check_near(player.speed_scale, 1.0, "§2.8 he walks at full speed in the next room")
	await finish()
	return true


## Rules 2.13 with task 41 (90557e69, the lead's [РЕШЕНИЕ]): the ram carries the hero over a hole as a dash -
## its 7 m north from 0.6 m short of z 0 stop at the wall the shaft stands at, over the pit: he falls there at
## its end, 25 and back by the rim; never left standing in the shaft.
func test_ram_at_the_shaft_sends_the_enemy_down_and_the_hero_falls_where_it_ends() -> bool:
	# The creeps must live through the ram's 30 to be able to fall.
	await _setup(2002, {&"creep/hp": 200.0})
	spawn(&"creep", Vector3(-9.0, 0.0, 5.0))
	# Room 1·1: the shaft is x 7.5..10.5, z -7..-4. A creep stands at its rim, the hero 3 m south.
	place_player(Vector3(9.0, 0.0, -0.6))
	aim(Vector3.FORWARD)
	var creep := spawn(&"creep", Vector3(9.0, 0.0, -3.55))
	var held := spawn(&"creep", Vector3(9.0, 0.0, -1.9))
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == held, "control: an enemy in the hands")
	var hero_falls := [0]
	var on_fell := func(_at: Vector3) -> void: hero_falls[0] = int(hero_falls[0]) + 1
	Events.player_fell.connect(on_fell)
	var hp := player.health.hp
	effects.cast(&"ram")
	var over := 0
	for i in 40:
		await physics_frames(1)
		if arena.shaft_at(player.global_position) and not player.is_launching():
			over += 1
	Events.player_fell.disconnect(on_fell)
	check(not grab.is_holding(), "§2.9 the ram breaks the hold")
	check(fell.has(creep), "§2.14 the creep at the rim, rammed at 10 m/s, falls down the shaft")
	check_eq(hits_on(held).size(), 1, "§2.9/§4 the one that was held stands in the lane when let go and is rammed once")
	check_eq(over, 0, "§2.13 out of the ram the hero never stands in the shaft")
	check_eq(int(hero_falls[0]), 1, "§2.13 (task 41) the ram ends at the wall over the shaft: the hero falls")
	check_near(hp - player.health.hp, 25.0, "§2.13 for 25", 0.001)
	check(not player.health.is_dead(), "§2.13 and lives")
	var z := player.global_position.z
	check(z > -4.0 and z <= -4.0 + 1.6, "§2.13 back by the rim he went over: z %.2f" % z)
	await finish()
	return true


func test_a_held_enemy_never_hangs_over_the_shaft() -> bool:
	await _setup(2003)
	spawn(&"creep", Vector3(-9.0, 0.0, 5.0))
	place_player(Vector3(9.0, 0.0, -2.5))
	aim(Vector3.FORWARD)
	var held := spawn(&"creep", Vector3(9.0, 0.0, -1.0))
	aim(Vector3.BACK)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == held, "control: grabbed")
	aim(Vector3.FORWARD)
	hold(&"move_up")
	var over := 0
	for i in 60:
		await physics_frames(1)
		if arena.shaft_at(held.global_position):
			over += 1
	release(&"move_up")
	check_eq(over, 0, "§2.7/§2.13 the hero walks to the rim with an enemy in his hands: it is held over the floor, not the pit")
	check(not fell.has(held), "§2.14 and it does not fall")
	await finish()
	return true


func test_a_shot_in_the_tick_the_last_enemy_dies() -> bool:
	await _setup(2004, {&"drum/mode": 1.0})
	var early := EarlyTick.new()
	early.process_physics_priority = -1000
	add_node(early)
	place_player(HERO)
	var last := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	check(drum.combat_active, "control: the drum is live")
	# The enemy dies first in the tick F is read: the drum must not fire into an empty room.
	Input.action_press(&"drum_fire")
	await physics_frames(1)
	early.job = kill.bind(last)
	await physics_frames(2)
	Input.action_release(&"drum_fire")
	check(not is_instance_valid(last) or last.health.is_dead(), "control: the enemy died")
	check_eq(fired.size(), 0, "§3.2 F in the tick the last enemy dies does not fire")
	check(drum.is_ready(), "§3.2 the cooldown is not spent")
	check(not drum.combat_active, "§3.2 the drum stands")
	await finish()
	# The enemy dies at the very end of a tick, after the run director looked; F is
	# read in the next tick: the drum must not fire into the empty room either.
	await _setup(2009, {&"drum/mode": 1.0})
	var late := EarlyTick.new()
	late.process_physics_priority = 1000
	add_node(late)
	place_player(HERO)
	var lone := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	late.job = kill.bind(lone)
	await physics_frames(1)
	check(not is_instance_valid(lone) or lone.health.is_dead(), "control: the enemy died at the end of a tick")
	await tap(&"drum_fire")
	await physics_frames(1)
	check_eq(fired.size(), 0, "§3.2 F in the tick after the last enemy died does not fire")
	check(drum.is_ready(), "§3.2 the cooldown is not spent")
	await finish()
	# The shot kills the last enemy: it fires, the room has nobody left, nothing breaks.
	await _setup(2005, FAST.merged({&"drum/mode": 1.0}), false)
	for step in 20:
		var alive := waves.get_enemies()
		if waves.wave_index == waves.wave_count - 1 and alive.size() == 1:
			break
		for enemy in alive:
			if waves.wave_index < waves.wave_count - 1 or enemy != alive[alive.size() - 1]:
				kill(enemy)
		await physics_frames(2)
	var final := waves.get_enemies()
	check_eq(final.size(), 1, "control: one enemy left in the last wave")
	if final.size() == 1:
		var enemy := final[0] as Enemy
		enemy.health.apply_hit(HitInfo.make(enemy.health.hp - 1.0, HitInfo.KIND_MELEE, player))
		place_player(enemy.global_position + Vector3(-3.0, 0.0, 0.0))
		drum.drum.hammer = 0
		await tap(&"drum_fire")
		check_eq(fired.size(), 1, "§3.3 the shot goes off")
		await game_seconds(1.0)
		check(not is_instance_valid(enemy) or enemy.health.is_dead(), "§4 the wave killed the last enemy")
		check_eq(director.state, RunDirector.State.CLEARED, "§8.3 and the room is cleared")
		check(not drum.combat_active, "§3.2 the drum stands")
	await finish()
	return true


func test_death_with_esc_in_the_same_tick_and_in_a_hit_stop() -> bool:
	await _setup(2006)
	spawn(&"creep", Vector3(-9.0, 0.0, 5.0))
	knob(&"feel/hit_stop_scale", 0.05)
	var lethal := HitInfo.make(1000.0, HitInfo.KIND_AREA)
	player.health.invulnerable = false
	var press := InputEventAction.new()
	press.action = &"pause"
	press.pressed = true
	Input.parse_input_event(press)
	player.health.apply_hit(lethal)
	await frames(2)
	var let_go := InputEventAction.new()
	let_go.action = &"pause"
	let_go.pressed = false
	Input.parse_input_event(let_go)
	await frames(2)
	check_eq(director.state, RunDirector.State.DEAD, "§8.7 the run is over")
	var menu_open := PauseOverlay.is_menu_open(tree)
	check(menu_open, "control: the pause menu opened in the tick of the death")
	Input.parse_input_event(press)
	await frames(2)
	Input.parse_input_event(let_go)
	await frames(2)
	check(not PauseOverlay.is_menu_open(tree), "control: Esc closes the menu")
	check(not tree.paused, "§8.7 closing the menu over a death does not leave the game frozen")
	await game_seconds(0.5)
	check_near(Engine.time_scale, 1.0, "§11 the hit-stop of the killing blow ends")
	check_eq(director.state, RunDirector.State.DEAD, "§8.7 still dead")
	check(not player.control_enabled, "§8.7 no control")
	check(not drum.input_enabled, "§8.7 the drum does not listen to a dead hero")
	await finish()
	return true


func test_nothing_happens_while_the_install_screen_pauses_the_game() -> bool:
	await _setup(2007, {&"loot/module_chance": 1.0, &"creep/hp": 1000.0})
	place_player(HERO)
	aim(Vector3.RIGHT)
	var burning := spawn(&"brute", HERO + Vector3(2.5, 0.0, 0.0))
	var attacker := spawn(&"creep", HERO + Vector3(0.0, 0.0, -1.5), true)
	effects.cast(&"arson")
	var elite := spawn(&"support", HERO + Vector3(0.0, 0.0, 1.0), false, true)
	kill(elite)
	await physics_frames(1)
	await tap(&"interact")
	await physics_frames(1)
	check_eq(director.state, RunDirector.State.INSTALL, "control: the install screen is up")
	var hp := player.health.hp
	var burnt := burning.health.hp
	var at := attacker.global_position
	await frames(120)
	check_near(player.health.hp, hp, "§8.11 under the install screen nobody hurts the hero")
	check_near(burning.health.hp, burnt, "§8.11 the fire does not burn")
	check(flat_distance(attacker.global_position, at) < 0.01, "§8.11 enemies do not move")
	director.leave()
	await game_seconds(1.0)
	check(burning.health.hp < burnt, "control: after the screen the fire burns again")
	await finish()
	return true


func test_knobs_switched_in_the_middle_of_a_fight_take_effect() -> bool:
	# The way the F1 panel does it: the base value is edited during the fight.
	await _setup(2008, {&"brute/hp": 1000.0})
	place_player(HERO)
	aim(Vector3.RIGHT)
	var bag := spawn(&"brute", HERO + Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"punch")
	await physics_frames(6)
	check_near(damage_on(bag), 10.0 * 1.045, "control: a punch with the bonus of psychosis 9", 0.001)
	# The drum switched off mid-fight: no bonus, no keys, no widget.
	edit_base(&"drum/enabled", 0.0)
	await game_seconds(0.7)
	var from := enemy_hits.size()
	await tap(&"punch")
	await physics_frames(6)
	check_near(damage_on(bag, from), 10.0, "§3.8 switched off mid-fight: psychosis 0, the punch is exactly 10", 0.001)
	await tap(&"drum_fire")
	check_eq(fired.size(), 0, "§3.8 F does nothing")
	check(not overlay.hud.drum_widget.visible, "§3.8 the widget hides")
	# Back on: the run's psychosis is back.
	edit_base(&"drum/enabled", 1.0)
	await physics_frames(1)
	check_near(drum.psychosis_total(), 9.0, "§3.8 switched back on, psychosis is what it was")
	check(overlay.hud.drum_widget.visible, "§3.8 the widget is back")
	# The mode switched to the revolver mid-fight: Q works now.
	edit_base(&"drum/mode", 1.0)
	await tap(&"drum_click")
	check_eq(fired.size(), 1, "§3.12 after switching to the revolver Q works")
	# The bonus knob mid-fight changes the damage at once.
	edit_base(&"psychosis/bonus_max", 1.0)
	await game_seconds(0.7)
	from = enemy_hits.size()
	await tap(&"punch")
	await physics_frames(6)
	check_near(damage_on(bag, from), 10.0 * 1.09, "§5.4 psychosis/bonus_max 1 mid-fight: the bonus is 9 %% at once", 0.001)
	# The creep's speed mid-fight.
	var runner := spawn(&"creep", Vector3(10.0, 0.0, 5.0), true)
	await game_seconds(0.3)
	edit_base(&"creep/speed", 3.0)
	await game_seconds(0.1)
	var start := runner.global_position
	var t0 := clock.now
	await game_seconds(0.3)
	check_near(flat_distance(runner.global_position, start) / (clock.now - t0), 3.0, "§7 creep/speed changed mid-fight is the speed at once", 0.2)
	await finish()
	return true
