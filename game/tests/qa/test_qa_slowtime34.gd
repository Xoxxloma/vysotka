## Acceptance, rules 8yao.2 (task 34.2, D-082; game-developer-3's 77988616) and its «done when» (34_plan.md):
##   «Четвёртое измерение» (slowtime, an active): for slowtime/sec 3 s everything round is slowtime/slow 95 %
##   slower - the enemies, the shots, the beams, the hazards, the lifts; the hero, his blows and shots as ever;
##   a boss by the same 95 % but slowtime/boss_sec 1.5 s, its retinue as any enemy 3 s (task 64.8: with a boss in the room all of it 1.5 s); the world goes grey, the
##   sound muffled, the hero in his colour; no violet (the psychosis's).
## Done when (34.2): an enemy, a shot x0.05 for 3 s; the hero x1; a boss 1.5 s. Measured by what moves: a creep
## chasing the hero, a shooter's rivet in flight, the hero's run, the Trio's walk (before 1.5 s and after); the
## effect's node (group slowtime) shown() {grey, ...}, the sound by AudioBuses.slowtime_muffled(); 3 s on all as
## before. The beams, hazards and lifts go through the same world clock (game-developer-3's WorldTime) -
## game-developer-3's test_slowtime34 has each. By the game's way: the drum's loop, «Четвёртое измерение» in
## chamber 1 under the hammer, F (§8ящ). PENDING till the game has the chamber.
## Task 67.3б (levels.csv): those 3 s at 95 % are the chamber's level 3; its level 1 (the knobs' defaults) is
## 2 s at 80 % - the clock measured at level 3's numbers (KNOBS), the defaults checked as level 1's.
extends "res://tests/qa/qa_base.gd"

const SEC := 3.0
const SLOW := 0.95
## Task 70.2 (the author 17.12: «срезать точно 50%»): level 1 1 s (was 2); with a boss half of
## slowtime/sec (slowtime/boss_share 0.5, was slowtime/boss_sec 1.5 s) - here SEC 3 s pinned: 1.5 s.
const SEC_L1 := 1.0
const SLOW_L1 := 0.8
const BOSS_SHARE := 0.5
const SHARE := 0.05
const RUN := 7.0
const KNOBS := {
	&"drum/preset": 7.0, &"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0,
	&"player/max_hp": 100000.0, &"creep/hp": 100000.0, &"shooter/hp": 100000.0, &"creep/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"run/structure": 1.0,
	&"boss/switch_sec_1": 1000.0, &"slowtime/sec": SEC, &"slowtime/slow": SLOW,
}


## The knobs; a creep chasing the hero x0.05 for the 3 s, as before after them; the world grey, the sound
## muffled while it lasts - not after.
func test_an_enemy_x0_05_for_3_s_and_the_world_grey() -> bool:
	if not await _setup(34201):
		return true
	# Far off (10 m): on its full run all the while, never near the strong strike - a creep the strike hits flies
	# back by its knock-back (the world's motion, x0.05 too: game-developer-3), no walk to measure.
	var creep := await _enemy(&"creep", player.global_position + _inward() * 10.0)
	await game_seconds(0.3)
	var before := await _speed_of(creep, 0.5)
	check(before > 1.0, "control: the creep walks at the hero (%.2f m/s)" % before)
	if not await _cast():
		await finish()
		return true
	var cast_at := clock.now
	for row: Array in [[&"slowtime/sec", SEC_L1], [&"slowtime/slow", SLOW_L1], [&"slowtime/boss_share", BOSS_SHARE]]:
		check_near(Tuning.default_of(row[0]), float(row[1]), "67.3б %s %s (level 1) in the game" % row, 0.001)
	await physics_frames(10)
	check_near(WorldTime.of(creep), SHARE, "control: the world's clock has the creep at x0.05", 0.001)
	var from := creep.global_position
	await physics_frames(30)
	var during := flat_distance(creep.global_position, from) / 0.5
	check(absf(during / maxf(before, 0.01) - SHARE) <= 0.03, "§8яо.2 the creep x0.05 while it lasts (30 frames): %.3f of %.2f m/s" % [during, before])
	var effect := tree.get_first_node_in_group(&"slowtime")
	var shown: Dictionary = effect.call(&"shown") if effect != null and effect.has_method(&"shown") else {}
	check(bool(shown.get("grey", false)), "§8яо.2 the world grey while it lasts: %s" % [shown])
	check(bool(AudioBuses.slowtime_muffled()), "§8яо.2 the sound muffled while it lasts")
	await game_seconds(SEC + 0.4 - (clock.now - cast_at))
	check(not WorldTime.active(), "§8яо.2 3 s on it is over (%.2f s after the cast)" % (clock.now - cast_at))
	# After it: the world's clock x1 for the creep and its walk well past the slowed one (its speed itself picks up
	# again and slows near the hero - no measure of «as before» to the metre).
	check_near(WorldTime.of(creep), 1.0, "§8яо.2 then the creep on the world's own time again", 0.001)
	var after := await _speed_of(creep, 0.5)
	check(after >= during * 4.0, "§8яо.2 then the creep walks again: %.2f m/s against %.3f while slowed" % [after, during])
	check(not bool(AudioBuses.slowtime_muffled()), "§8яо.2 the sound as before after it")
	await finish()
	return true


## A rivet in flight x0.05; the hero's run as ever (7 m/s) while the world is slow.
func test_a_shot_slow_the_hero_not() -> bool:
	if not await _setup(34202):
		return true
	var shooter := await _enemy(&"shooter", player.global_position + _inward() * 8.0)
	var rivet: Node3D = null
	var until := clock.now + 8.0
	while rivet == null and clock.now < until:
		await physics_frames(1)
		var flying := tree.get_nodes_in_group(Rivet.GROUP)
		if not flying.is_empty():
			rivet = flying[0] as Node3D
	check(rivet != null, "control: a rivet in flight")
	if not await _cast():
		await finish()
		return true
	if rivet != null and is_instance_valid(rivet):
		var from := rivet.global_position
		await game_seconds(0.5)
		if is_instance_valid(rivet):
			var speed := flat_distance(rivet.global_position, from) / 0.5
			check(speed <= 14.0 * SHARE * 1.5, "§8яо.2 a rivet in flight x0.05: %.2f m/s (14 as ever)" % speed)
	kill(shooter)
	var start := player.global_position
	hold(&"move_right")
	await game_seconds(0.8)
	release(&"move_right")
	var run := flat_distance(player.global_position, start) / 0.8
	check(WorldTime.active(), "control: still slow while he ran")
	check(run >= RUN * 0.8, "§8яо.2 the hero runs as ever while the world is slow: %.2f m/s" % run)
	await finish()
	return true


## The Trio slowed only her first 1.5 s: x0.05 at 1 s, as ever at 2 s; task 64.8 (the author: «в боссах
## все должно быть половиной»): the world's slow over with hers - its grey and muffle too.
func test_a_boss_slowed_1_5_s() -> bool:
	if not await _setup(34203):
		return true
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = player.global_position + _inward() * 8.0
	waves.add_child(boss)
	waves.call(&"_track", boss)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	if not await _cast():
		await finish()
		return true
	await game_seconds(0.8)
	check_near(WorldTime.of(boss), SHARE, "§8яо.2 the boss x0.05 her first 1.5 s", 0.001)
	await game_seconds(1.2)
	check(not WorldTime.active() and not AudioBuses.slowtime_muffled(), "64.8 with a boss the world's slow over 2 s in, the sound back")
	check_near(WorldTime.of(boss), 1.0, "§8яо.2 the boss as ever after 1.5 s", 0.001)
	kill(boss)
	await finish()
	return true


## How fast `enemy` goes over `seconds` (m/s on the floor).
func _speed_of(enemy: Node3D, seconds: float) -> float:
	var from := enemy.global_position
	await game_seconds(seconds)
	return flat_distance(enemy.global_position, from) / seconds


## F (§8ящ, task 65: the loop's shot) with «Четвёртое измерение» under the hammer: true once the world is slow.
func _cast() -> bool:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	var until := clock.now + 1.0
	while not WorldTime.active() and clock.now < until:
		await physics_frames(1)
	check(WorldTime.active(), "control: «Четвёртое измерение» cast by F")
	return WorldTime.active()


## The drum's loop, «Четвёртое измерение» in chamber 1 under the hammer, a creep far off (the drum in its
## fight); false (and PENDING) while the game has no slowtime/sec.
func _setup(run_seed: int) -> bool:
	await start_main(run_seed, KNOBS)
	no_hit_stop()
	await stage()
	# The chamber in the game (its knobs are read once it is cast - default_of() is 0 before that).
	if not ModuleDb.AUGMENT_ACTIVES.has(&"slowtime"):
		pending("§8яо.2 «Четвёртое измерение» - awaits slowtime/sec in the game")
		await finish()
		return false
	spawn(&"creep", player.global_position + _inward() * -9.0)
	drum.install(1, &"slowtime")
	drum.drum.hammer = 1
	await physics_frames(5)
	return true


## Into the room from where the hero stands.
func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at, true)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	return enemy
