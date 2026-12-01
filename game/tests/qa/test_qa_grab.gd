## Acceptance, rules section 2.5-2.11: the grab and the throw.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const START_PSYCHOSIS := 9.0
## The hold point: a held enemy hangs about this far in front of the hero (not a rule, a probe).
const HOLD_NEAR := 1.6

var grab: Grab
var _refused: Array[Node3D] = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	grab = player.weapon_mount.get_node(^"Grab") as Grab
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


static func _ahead(distance: float, degrees: float) -> Vector3:
	return HERO + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


func _on_refused(enemy: Node3D) -> void:
	_refused.append(enemy)


func _grab() -> void:
	await tap(&"grab")
	await physics_frames(1)


## Grabs `enemy` standing in front of the hero; false when the grab did not take it.
func _take(enemy: Enemy) -> bool:
	await _grab()
	return grab.is_holding() and grab.held_enemy() == enemy


func test_grab_takes_the_nearest_enemy_within_2_2_m_in_a_160_deg_arc() -> bool:
	await _setup(1301)
	var near := spawn(&"creep", _ahead(1.6, 0.0))
	var far := spawn(&"creep", _ahead(2.0, 30.0))
	await physics_frames(2)
	await _grab()
	check(grab.is_holding(), "§2.5 RMB grabs an enemy in reach")
	check(grab.held_enemy() == near, "§2.5 the nearest one")
	check(near.is_held() and not far.is_held(), "§2.5 only that one")
	# Died in the hands: the hands are free.
	kill(near)
	await physics_frames(2)
	check(not grab.is_holding(), "§2.7 an enemy that dies in the hands frees them")
	check(grab_ends.has("died"), "§2.7 the hold ends because the enemy died")
	check_near(player.speed_scale, 1.0, "§2.8 the hero walks at full speed again")
	kill(far)
	await physics_frames(2)
	# Distance to the centre, degrees off the aim, expected grab.
	var cases: Array[Array] = [
		[2.1, 0.0, true], [2.1, 75.0, true], [2.1, -75.0, true],
		[2.35, 0.0, false], [1.5, 85.0, false], [1.5, -85.0, false], [1.5, 180.0, false],
	]
	for row: Array in cases:
		var probe := spawn(&"creep", _ahead(row[0], row[1]))
		await physics_frames(2)
		var taken := await _take(probe)
		check_eq(taken, row[2], "§2.5 a creep %.2f m away %+.0f deg off the aim is %s" % [row[0], row[1], "grabbed" if row[2] else "out of reach"])
		kill(probe)
		# A miss locks the grab for 0.4 s.
		await game_seconds(0.5)
	await finish()
	return true


func test_a_miss_locks_the_grab_for_0_4_s() -> bool:
	await _setup(1302)
	await _grab()
	check(not grab.is_holding(), "control: nobody in reach, a miss")
	var missed_at := clock.now
	var creep := spawn(&"creep", _ahead(1.5, 0.0))
	await game_seconds(0.2)
	# A press 0.25 s after the miss (its 0.1 s buffer runs out before 0.4 s).
	await _grab()
	check(not grab.is_holding(), "§2.5 0.25 s after a miss the grab takes nobody")
	await game_seconds(0.45 - (clock.now - missed_at))
	await _grab()
	check(grab.is_holding() and grab.held_enemy() == creep, "§2.5 0.45 s after a miss the grab works again")
	await finish()
	return true


func test_brute_and_an_enemy_under_its_spawn_mark_cannot_be_grabbed() -> bool:
	await _setup(1303)
	_refused = []
	Events.grab_refused.connect(_on_refused)
	var brute := spawn(&"brute", _ahead(1.6, 0.0))
	await physics_frames(2)
	await _grab()
	check(not grab.is_holding(), "§2.6 the brute cannot be grabbed")
	check(_refused.has(brute), "§2.6 the grab is refused (the refusal sound is played on this signal)")
	var label: Label3D = null
	for node in brute.find_children("*", "Label3D", true, false):
		if (node as Label3D).text == "НЕ ВЗЯТЬ":
			label = node
	check(label != null and label.visible, "§2.6 «НЕ ВЗЯТЬ» shows over the brute")
	Events.grab_refused.disconnect(_on_refused)
	kill(brute)
	await game_seconds(0.5)
	# Section 7: an enemy appears under a mark for 0.7 s.
	var fresh := spawn(&"creep", _ahead(1.5, 0.0))
	fresh.spawn_in(0.7)
	await physics_frames(2)
	await _grab()
	check(not grab.is_holding(), "§2.6 an enemy under its spawn mark cannot be grabbed")
	await game_seconds(0.8)
	await _grab()
	check(grab.is_holding() and grab.held_enemy() == fresh, "§2.6 once the mark is gone it can")
	await finish()
	return true


func test_held_enemy_does_nothing_is_not_healed_pushed_or_stunned_but_is_hurt() -> bool:
	# The creeps must outlive a wound and a module: their health is raised for this test only.
	await _setup(1304, {&"creep/hp": 200.0})
	# The healer's beam (rules 7, D-039) reaches 8 m: everyone is within it.
	var support := spawn(&"support", _ahead(2.0, 90.0))
	await game_seconds(1.0)
	var held := spawn(&"creep", _ahead(1.5, 0.0), true)
	var other := spawn(&"creep", _ahead(2.5, -90.0))
	await physics_frames(1)
	var taken := await _take(held)
	check(taken, "control: the chasing creep is grabbed")
	held.health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, player))
	other.health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, player))
	var held_hp := held.health.hp
	var other_hp := other.health.hp
	var hp := player.health.hp
	# The hold lasts 3 s from the grab: the beam has 2 s on the free one.
	await game_seconds(2.0)
	check(grab.is_holding(), "control: still held")
	check(is_instance_valid(support), "control: the healer is there")
	check(other.health.hp > other_hp + 5.0, "§7 the healer's beam heals the free wounded creep: +%.1f" % (other.health.hp - other_hp))
	check_near(held.health.hp, held_hp, "§2.7 the held creep is not healed by the support")
	check_near(player.health.hp, hp, "§2.7 the held creep does not attack")
	check_eq(held.state, Creep.State.IDLE, "§2.7 the held creep does nothing")
	# Hits go through; no push, no stun.
	var before := held.health.hp
	effects.cast(&"wave")
	await physics_frames(1)
	check(held.health.hp < before, "§2.7 damage on a held enemy goes through")
	check(held.knockback_velocity().is_zero_approx(), "§2.7 the held enemy is not pushed")
	check(grab.is_holding(), "§2.7 and stays in the hands")
	effects.cast(&"uppercut")
	await physics_frames(1)
	check(not held.is_stunned(), "§2.7 the held enemy is not stunned")
	check(grab.is_holding(), "§2.7 and stays in the hands after a stun")
	await finish()
	return true


func test_holding_slows_to_0_7_stops_the_fists_and_keeps_dash_drum_and_pickup() -> bool:
	await _setup(1305, {&"loot/module_chance": 1.0})
	var held := spawn(&"creep", _ahead(1.5, 0.0))
	await physics_frames(2)
	check(await _take(held), "control: grabbed")
	# 0.7 of 7 m/s.
	hold(&"move_down")
	await game_seconds(0.3)
	var from := player.global_position
	var start := clock.now
	await game_seconds(0.4)
	var speed := flat_distance(player.global_position, from) / (clock.now - start)
	release(&"move_down")
	check_near(speed, 4.9, "§2.8 holding an enemy the hero walks at 0.7 x 7 = 4.9 m/s", 0.1)
	await physics_frames(10)
	# No punch.
	var swung := swings.size()
	await tap(&"punch")
	await physics_frames(6)
	check_eq(swings.size(), swung, "§2.8 the fists do not punch while an enemy is held")
	check(grab.is_holding(), "§2.8 a punch press does not let go")
	# The dash works and the enemy rides along.
	aim(Vector3.RIGHT)
	var dash_from := player.global_position
	await tap(&"dash")
	await game_seconds(0.3)
	check(flat_distance(player.global_position, dash_from) > 3.0, "§2.8 the dash works while holding")
	check(grab.is_holding(), "§2.8 the enemy is still held after the dash")
	check(flat_distance(held.global_position, player.global_position) < HOLD_NEAR, "§2.8 the enemy rides along with the dash")
	# The drum works.
	var shots := fired.size()
	await tap(&"drum_fire")
	await physics_frames(1)
	check_eq(fired.size(), shots + 1, "§2.8 the drum fires while an enemy is held")
	# A hit on the hero does not break the hold.
	await game_seconds(0.7)
	player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_CONTACT))
	await physics_frames(2)
	check(grab.is_holding(), "§2.8 a hit on the hero does not break the hold")
	# The pickup works: an elite dies beside the hero and drops its module.
	var elite := spawn(&"support", player.global_position + Vector3(0.0, 0.0, -1.0), false, true)
	await physics_frames(1)
	kill(elite)
	await physics_frames(2)
	check_eq(director.get_pickups().size(), 1, "control: the elite dropped a module (chance set to 1)")
	await tap(&"interact")
	await physics_frames(1)
	check_eq(director.state, RunDirector.State.INSTALL, "§2.8 E picks the module up while an enemy is held")
	director.leave()
	await physics_frames(2)
	check(grab.is_holding(), "§2.8 the enemy is still held after the install screen")
	await finish()
	return true


## Rules 2.9 (D-040): the hold lasts 2.5 s, a bar over the held enemy running
## down; then it breaks free and shoves the hero at 6 m/s, the hero open 0.4 s
## (no dash, no punch); the grab recharges 3 s.
func test_hold_runs_out_after_2_5_s_breaks_free_with_a_shove_and_the_grab_recharges_3_s() -> bool:
	await _setup(1306)
	var held := spawn(&"creep", _ahead(1.5, 0.0), true)
	await physics_frames(2)
	check(await _take(held), "control: grabbed")
	var taken_at := clock.now
	var released_at := -1.0
	var hang := held.global_position
	var bar_full := -1.0
	var bar_late := -1.0
	while clock.now - taken_at < 4.0:
		hang = held.global_position
		var fill := _hold_bar_share(held)
		if bar_full < 0.0:
			bar_full = fill
		if clock.now - taken_at > 2.0:
			bar_late = fill if bar_late < 0.0 else bar_late
		await physics_frames(1)
		if not grab.is_holding():
			released_at = clock.now
			break
	check(released_at > 0.0, "§2.9 the hold breaks by itself")
	check_near(released_at - taken_at, 2.5, "§2.9 after 2.5 s of holding", 3.0 * TICK)
	check(grab_ends.has("timeout"), "§2.9 because the time ran out")
	check(bar_full > 0.9 and bar_late >= 0.0 and bar_late < 0.3, "§2.9 a bar over the held enemy runs down: %.2f at the grab, %.2f after 2 s" % [bar_full, bar_late])
	check(flat_distance(held.global_position, hang) < 0.1, "§2.9 the enemy stands where it hung")
	check(not held.is_stunned() and not held.is_held(), "§2.9 and acts at once")
	# The shove: 6 m/s away from the enemy.
	var hero_from := player.global_position
	await physics_frames(1)
	var pushed := flat(player.global_position - hero_from) / TICK
	check(pushed.length() > 4.5, "§2.9 it shoves the hero at 6 m/s: %.1f m/s" % pushed.length())
	check(pushed.normalized().dot(flat(hero_from - held.global_position).normalized()) > 0.8, "§2.9 away from it")
	# Open 0.4 s: no dash, no punch.
	var swung := swings.size()
	Input.action_press(&"punch")
	Input.action_press(&"dash")
	await game_seconds(0.3 - (clock.now - released_at))
	check(not player.is_dashing() and swings.size() == swung, "§2.9 0.3 s after, the hero cannot dash or punch (open 0.4 s)")
	Input.action_release(&"punch")
	Input.action_release(&"dash")
	await game_seconds(0.5 - (clock.now - released_at))
	await tap(&"punch")
	await physics_frames(2)
	check(swings.size() > swung, "§2.9 0.5 s after, he punches again")
	# The recharge: 3 s after the break.
	held.global_position = player.global_position + Vector3.RIGHT * 1.4
	held.setup(null, arena.nav)
	aim(Vector3.RIGHT)
	await game_seconds(2.8 - (clock.now - released_at))
	held.global_position = player.global_position + Vector3.RIGHT * 1.4
	await _grab()
	check(not grab.is_holding(), "§2.9 a grab 2.8 s after the break takes nobody")
	await game_seconds(3.1 - (clock.now - released_at))
	held.global_position = player.global_position + Vector3.RIGHT * 1.4
	await _grab()
	check(grab.is_holding(), "§2.9 3 s after the break the grab takes again")
	await finish()
	return true


## The share of the hold bar over `enemy` that is full (the widest shown quad
## over it), or -1 without a bar.
func _hold_bar_share(enemy: Node3D) -> float:
	var widest := -1.0
	var full := 0.0
	for found in grab.find_children("*", "MeshInstance3D", true, false):
		var quad := found as MeshInstance3D
		if not quad.is_visible_in_tree() or quad.mesh is not QuadMesh:
			continue
		if flat_distance(quad.global_position, enemy.global_position) > 0.6:
			continue
		var width := (quad.mesh as QuadMesh).size.x
		full = maxf(full, width)
		widest = width if widest < 0.0 else minf(widest, width)
	return widest / full if full > 0.0 else -1.0


## Rules 2.9 (D-040): after a throw the grab recharges 3 s, a miss 0.4 s; the HUD
## shows the line «ЗАХВАТ».
func test_after_a_throw_the_grab_recharges_3_s_after_a_miss_0_4_s() -> bool:
	await _setup(1314)
	var thrown := spawn(&"creep", _ahead(1.5, 0.0))
	await physics_frames(2)
	check(await _take(thrown), "control: grabbed")
	await tap(&"grab")
	var thrown_at := clock.now
	await game_seconds(1.0)
	var line := overlay.hud.find_child("Grab", true, false) as Control
	check(line != null and line.is_visible_in_tree(), "§2.9 the HUD shows the line «ЗАХВАТ»")
	var other := spawn(&"creep", player.global_position + Vector3.RIGHT * 1.4)
	aim(Vector3.RIGHT)
	await game_seconds(2.8 - (clock.now - thrown_at))
	other.global_position = player.global_position + Vector3.RIGHT * 1.4
	await _grab()
	check(not grab.is_holding(), "§2.9 a grab 2.8 s after a throw takes nobody")
	await game_seconds(3.1 - (clock.now - thrown_at))
	other.global_position = player.global_position + Vector3.RIGHT * 1.4
	await _grab()
	check(grab.is_holding(), "§2.9 3 s after the throw the grab takes again")
	await finish()
	# A miss: 0.4 s.
	await _setup(1315)
	aim(Vector3.LEFT)
	await _grab()
	var missed_at := clock.now
	var target := spawn(&"creep", player.global_position + Vector3.RIGHT * 1.4)
	aim(Vector3.RIGHT)
	# 0.2 s: before the 0.4 s and out of the press buffer (grab/buffer 0.1), which
	# would carry a press at 0.3 s on to 0.4 s.
	await game_seconds(0.2 - (clock.now - missed_at))
	await _grab()
	check(not grab.is_holding(), "§2.9 0.2 s after a miss the grab takes nobody")
	await game_seconds(0.5 - (clock.now - missed_at))
	target.global_position = player.global_position + Vector3.RIGHT * 1.4
	await _grab()
	check(grab.is_holding(), "§2.9 0.5 s after a miss it takes")
	await finish()
	return true


## Grabs a fresh creep, runs `breaker` and reports whether the hold survived.
func _hold_then(run_seed: int, breaker: Callable, knobs: Dictionary = {}) -> Dictionary:
	await _setup(run_seed, knobs)
	var held := spawn(&"creep", _ahead(1.5, 0.0), true)
	spawn(&"creep", Vector3(-9.0, 0.0, 5.0))
	await physics_frames(2)
	var ok := await _take(held)
	var hang := held.global_position
	await breaker.call()
	await physics_frames(2)
	var out := {
		"grabbed": ok, "holding": grab.is_holding(), "held": is_instance_valid(held) and held.is_held(),
		"stunned": is_instance_valid(held) and held.is_stunned(), "ends": grab_ends.duplicate(),
		"moved": flat_distance(held.global_position, hang) if is_instance_valid(held) else 0.0,
	}
	await finish()
	return out


func _shock() -> void:
	drum.drum.load_glitch()
	drum.drum.hammer = Drum.BLACK
	await tap(&"drum_fire")


func _blind() -> void:
	await _shock()


func _ram() -> void:
	effects.cast(&"ram")


func _rewind() -> void:
	effects.cast(&"rewind")


func _die() -> void:
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_AREA))


func test_hold_breaks_on_a_shock_glitch_a_ram_a_rewind_and_death() -> bool:
	# Psychosis 9 + 31 = 40: a glitch is a shock that stuns the hero (section 6).
	var shock := await _hold_then(1307, _shock, {&"drum/mode": 1.0, &"psychosis/start_accumulated": 31.0})
	check(shock["grabbed"], "control: grabbed before the shock")
	check(not shock["holding"] and not shock["held"], "§2.9 a shock glitch (the hero is stunned) breaks the hold")
	check(not shock["stunned"], "§2.9 the enemy acts at once")
	check(shock["ends"].has("broken"), "§2.9 the hold is broken")
	# Psychosis 9: the glitch is blindness, no stun, the hold stays.
	var blind := await _hold_then(1308, _blind, {&"drum/mode": 1.0})
	check(blind["holding"], "§2.9 a blindness glitch (no stun) does not break the hold")
	var ram := await _hold_then(1309, _ram)
	check(ram["grabbed"] and not ram["holding"] and not ram["held"], "§2.9 the ram breaks the hold")
	var rewind := await _hold_then(1310, _rewind)
	check(rewind["grabbed"] and not rewind["holding"] and not rewind["held"], "§2.9 the rewind breaks the hold")
	var death := await _hold_then(1311, _die)
	check(death["grabbed"] and not death["holding"] and not death["held"], "§2.9 the hero's death breaks the hold")
	check(death["moved"] < 0.1, "§2.9 the enemy stays where it hung")
	return true


## Rules 2.9: only a hold that ran out locks the grab for 1 s. After a break by a
## shock, the ram or the rewind the next grab works as soon as the hero can act;
## the enemy let go stands where it hung and acts at once.
func test_a_break_other_than_the_time_leaves_the_grab_free_and_the_enemy_acting() -> bool:
	var breakers: Dictionary[String, Dictionary] = {
		"the ram": {"cast": &"ram", "knobs": {}},
		"the rewind": {"cast": &"rewind", "knobs": {}},
		"a shock": {"cast": &"", "knobs": {&"drum/mode": 1.0, &"psychosis/start_accumulated": 31.0}},
	}
	for name: String in breakers:
		var row: Dictionary = breakers[name]
		var knobs: Dictionary = row["knobs"]
		await _setup(1317, knobs.merged({&"creep/hp": 500.0, &"creep/damage": 0.0}))
		var held := spawn(&"creep", _ahead(1.5, 0.0), true)
		spawn(&"creep", Vector3(-9.0, 0.0, 5.0))
		await physics_frames(2)
		check(await _take(held), "control: %s: grabbed" % name)
		await game_seconds(0.5)
		var hang := held.global_position
		if row["cast"] == &"":
			await _shock()
		else:
			effects.cast(row["cast"])
		await physics_frames(1)
		var broken_at := clock.now
		check(not grab.is_holding(), "control: %s breaks the hold" % name)
		if name == "the rewind":
			check(flat_distance(held.global_position, hang) < 0.1, "§2.9 %s: the enemy let go stands where it hung" % name)
		check(not held.is_stunned() and not held.is_held(), "§2.9 %s: and acts at once, not stunned" % name)
		# The hero acts again: the ram has landed, the shock's stun is over.
		while (player.is_launching() or player.is_stunned()) and clock.now - broken_at < 2.0:
			await physics_frames(1)
		await physics_frames(2)
		var fresh := spawn(&"creep", player.global_position + Vector3.RIGHT * 1.5)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		await _grab()
		var after := clock.now - broken_at
		check(after < 0.9, "control: %s: the next grab is tried %.2f s after the break, inside the 1 s of a timeout" % [name, after])
		# After a shock the enemy let go stands right in front of the hero: it may be the nearest.
		var taken := "the fresh one" if grab.held_enemy() == fresh else ("the one let go" if grab.held_enemy() == held else "nobody")
		check(grab.is_holding(), "§2.9 %s: the next grab works at once (%.2f s after the break, took %s); only a hold that ran out waits 1 s" % [name, after, taken])
		if name == "the rewind":
			check(held.state == Creep.State.CHASE or held.state == Creep.State.WINDUP or held.state == Creep.State.LUNGE,
				"§2.9 %s: the enemy let go goes for the hero: %s" % [name, Creep.State.find_key(held.state)])
		await finish()
	return true


func test_throw_flies_6_m_at_18_mps_lands_for_25_and_lies_1_s() -> bool:
	# grab/cooldown 0: the lying enemy is grabbed within its 1 s; the recharge of
	# 3 s after a throw (rules 2.9) has a test of its own.
	await _setup(1312, {&"grab/cooldown": 0.0})
	var thrown := spawn(&"creep", _ahead(1.5, 0.0))
	await physics_frames(2)
	check(await _take(thrown), "control: grabbed")
	var hp := thrown.health.hp
	var from := thrown.global_position
	var thrown_at := -1.0
	var landed_at := -1.0
	Input.action_press(&"grab")
	for i in 90:
		var before := clock.now
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"grab")
		if thrown.is_thrown() and thrown_at < 0.0:
			thrown_at = before
		elif thrown_at >= 0.0 and not thrown.is_thrown():
			landed_at = clock.now
			break
	Input.action_release(&"grab")
	check(thrown_at >= 0.0 and landed_at >= 0.0, "§2.10 the second RMB throws, the flight ends")
	check_near(landed_at - thrown_at, 6.0 / 18.0, "§2.10 6 m at 18 m/s take a third of a second", 2.0 * TICK)
	var flight := flat(thrown.global_position - from)
	check_near(flight.length(), 6.0, "§2.10 the enemy flies 6 m", 0.2)
	check(flight.normalized().dot(Vector3.RIGHT) > 0.99, "§2.10 along the aim")
	check_near(hp - thrown.health.hp, 25.0 * (1.0 + rules_bonus(START_PSYCHOSIS)), "§2.11 at the end of the flight it takes 25 (x bonus)", 0.01)
	check(thrown.is_stunned(), "§2.11 and lies")
	var lies := clock.now
	# It can be grabbed while it lies.
	place_player(thrown.global_position - Vector3.RIGHT * 1.4)
	aim(Vector3.RIGHT)
	await game_seconds(0.3)
	check(thrown.is_stunned(), "control: still lying 0.3 s later")
	await _grab()
	check(grab.is_holding() and grab.held_enemy() == thrown, "§2.11 a lying enemy can be grabbed")
	await finish()
	await _setup(1313)
	var lying := spawn(&"creep", _ahead(1.5, 0.0), true)
	await physics_frames(2)
	await _take(lying)
	aim(Vector3.LEFT)
	await tap(&"grab")
	while lying.is_thrown():
		await physics_frames(1)
	lies = clock.now
	var hp_hero := player.health.hp
	while lying.is_stunned() and clock.now - lies < 2.0:
		await physics_frames(1)
	check_near(clock.now - lies, 1.0, "§2.11 a thrown enemy lies 1 s", 3.0 * TICK)
	check_near(player.health.hp, hp_hero, "§2.11 and does nothing meanwhile")
	await finish()
	return true


func test_thrown_enemy_passes_through_others_hitting_each_once_for_25() -> bool:
	await _setup(1314)
	var thrown := spawn(&"creep", _ahead(1.5, 0.0))
	var first := spawn(&"creep", _ahead(3.6, 4.0))
	var second := spawn(&"creep", _ahead(5.6, -3.0))
	await physics_frames(2)
	check(await _take(thrown), "control: grabbed")
	await tap(&"grab")
	var stood: Dictionary = {first: first.global_position, second: second.global_position}
	while thrown.is_thrown():
		await physics_frames(1)
	await game_seconds(0.6)
	var scale := 1.0 + rules_bonus(START_PSYCHOSIS)
	# Numbers: enemy/knockback_friction 30: a push of 8 m/s slides 8² / 60 = 1.07 m.
	# The first one only: the second slides into the thrown body landing in front of it.
	check_near(flat_distance(first.global_position, stood[first]), 8.0 * 8.0 / 60.0, "§2.10 a creep hit by the thrown one slides as a push of 8 m/s does (1.07 m)", 0.15)
	for victim: Enemy in [first, second]:
		var hits := hits_on(victim)
		check_eq(hits.size(), 1, "§2.10 each enemy on the way is hit once")
		if hits.size() == 1:
			check_near(hits[0]["amount"], 25.0 * scale, "§2.10 for 25 (x bonus)", 0.01)
			check_eq(hits[0]["kind"], HitInfo.KIND_THROW, "§2.10 a throw hit")
			check_near(hits[0]["knockback"], 8.0, "§2.10 and pushed at 8 m/s")
	check_eq(throw_hits.size(), 2, "§2.10 two enemies hit by the thrown one")
	check(flat_distance(thrown.global_position, _ahead(1.5, 0.0)) > 5.0, "§2.10 the thrown enemy flies on through them")
	await finish()
	return true


## Rules 2.10 (R-15, decided): «on the way» is an enemy whose body comes within
## 0.25 m of the body of the flying one - for two creeps, centres closer than 1.05 m.
func test_the_way_of_a_throw_is_its_body_and_0_25_m() -> bool:
	await _setup(1318, {&"creep/hp": 500.0})
	var thrown := spawn(&"creep", _ahead(1.5, 0.0))
	var near := spawn(&"creep", HERO + Vector3(3.5, 0.0, 0.9))
	var off := spawn(&"creep", HERO + Vector3(4.5, 0.0, -1.25))
	await physics_frames(2)
	check(await _take(thrown), "control: grabbed")
	await tap(&"grab")
	while thrown.is_thrown():
		await physics_frames(1)
	check(flat_distance(thrown.global_position, _ahead(1.5, 0.0)) > 5.0, "control: the thrown creep flew its 6 m along the aim")
	check_eq(hits_on(near).size(), 1, "§2.10 a creep 0.9 m beside the line of the flight (centres closer than 1.05 m) is hit")
	check(hits_on(off).is_empty(), "§2.10 a creep 1.25 m beside it (centres farther than 1.05 m) is not")
	await finish()
	return true


func test_thrown_enemy_stops_at_a_brute_who_takes_25() -> bool:
	await _setup(1315)
	var thrown := spawn(&"creep", _ahead(1.5, 0.0))
	var brute := spawn(&"brute", _ahead(4.5, 0.0))
	await physics_frames(2)
	check(await _take(thrown), "control: grabbed")
	var start := thrown.global_position
	await tap(&"grab")
	while thrown.is_thrown():
		await physics_frames(1)
	var scale := 1.0 + rules_bonus(START_PSYCHOSIS)
	check_near(damage_on(brute), 25.0 * scale, "§2.10 the brute takes 25 (x bonus)", 0.01)
	check(flat_distance(thrown.global_position, start) < 3.5, "§2.10 the flight stops at the brute: %.2f m" % flat_distance(thrown.global_position, start))
	check_near(damage_on(thrown), 25.0 * scale, "§2.11 the thrown one takes 25 at the end of its flight", 0.01)
	check(thrown.is_stunned(), "§2.11 and lies")
	await finish()
	return true


func test_thrown_enemy_stops_at_a_wall() -> bool:
	await _setup(1316)
	# The west wall of room 1·1 is at x = -12.
	place_player(Vector3(-8.5, 0.0, 2.0))
	aim(Vector3.LEFT)
	var thrown := spawn(&"creep", Vector3(-10.0, 0.0, 2.0))
	await physics_frames(2)
	await _grab()
	check(grab.held_enemy() == thrown, "control: grabbed")
	await tap(&"grab")
	var ticks := 0
	while thrown.is_thrown() and ticks < 60:
		await physics_frames(1)
		ticks += 1
	check(not thrown.is_thrown(), "§2.10 the flight ends")
	check(ticks < 15, "§2.10 at the wall, well before 6 m: %d ticks" % ticks)
	check(thrown.global_position.x > -12.0, "§2.10 the enemy stays in the room")
	check_near(damage_on(thrown), 25.0 * (1.0 + rules_bonus(START_PSYCHOSIS)), "§2.11 and takes 25 at the end", 0.01)
	await finish()
	return true
