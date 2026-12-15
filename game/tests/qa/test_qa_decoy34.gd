## Acceptance, rules 8yao.1 (task 34.1, D-082; game-developer's b5b97bb8) and its «done when» (docs/tasks/34_plan.md):
##   «Манекен» (decoy, an aimed active): aimed as the throws (the first right press a circle, the second places);
##   at the aim a grey copy of the hero - an illusion: all grey, no teal, no red, no violet; decoy/sec 4 s every
##   enemy within decoy/radius 8 m strikes the copy, not the hero (the shooters and welders aim at it), no health
##   - it holds the whole 4 s and crumbles; never the bosses (a boss does not see it).
## Done when (34.1): the enemies within 8 m pick the copy, past 8 m the hero; a boss the hero; 4 s later the
## hero again. By the game's way (game-developer's test_decoy34): the drum's loop, «Манекен» in chamber 1 under
## the hammer, the strong strike's key twice (its aim, then placed); the copy in the group decoys; an enemy's
## choice its `target`; the copy's meshes' shader colour. PENDING till the game has the chamber.
extends "res://tests/qa/qa_base.gd"

const SEC := 4.0
const RADIUS := 8.0
const DECOY := &"decoy"
const KNOBS := {
	&"drum/preset": 7.0, &"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0,
	&"player/max_hp": 100000.0, &"creep/hp": 100000.0, &"shooter/hp": 100000.0, &"wave/spawn_telegraph": 0.0,
	&"run/structure": 1.0,
}


## Placed by the keys: a copy of the hero in the group decoys, grey through (its meshes' colour of no
## saturation - none a signal: teal, red, violet); the knobs 4 s and 8 m.
func test_the_copy_is_placed_grey() -> bool:
	var decoy := await _place(34101)
	if decoy == null:
		return true
	check_near(Tuning.default_of(&"decoy/sec"), SEC, "§8яо.1 decoy/sec 4 in the game", 0.001)
	check_near(Tuning.default_of(&"decoy/radius"), RADIUS, "§8яо.1 decoy/radius 8 in the game", 0.001)
	var colours: Array = []
	for mesh: Node in decoy.find_children("*", "MeshInstance3D", true, false):
		var paint := (mesh as MeshInstance3D).material_override
		if paint is ShaderMaterial:
			colours.append((paint as ShaderMaterial).get_shader_parameter(&"color"))
		elif paint is StandardMaterial3D:
			colours.append((paint as StandardMaterial3D).albedo_color)
	check(not colours.is_empty(), "control: the copy's meshes painted")
	for colour: Variant in colours:
		check(colour is Color and (colour as Color).s <= 0.12, "§8яо.1 the copy all grey (an illusion): %s" % [colour])
	await finish()
	return true


## The enemies within 8 m of the copy pick it (a creep, a shooter), past 8 m the hero; a boss within 8 m the
## hero; 4 s after (and its fade) the copy gone and the near ones on the hero again; the hero struck by none of
## the near ones while it stands.
func test_the_near_ones_pick_the_copy_for_4_s() -> bool:
	var decoy := await _place(34102)
	if decoy == null:
		return true
	var at := decoy.global_position
	var away := (at - player.global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
	var near := await _enemy(&"creep", at + away.rotated(Vector3.UP, PI / 2.0) * 3.0)
	var shooter := await _enemy(&"shooter", at + away.rotated(Vector3.UP, -PI / 2.0) * 5.0)
	var far := await _enemy(&"creep", at + away * (RADIUS + 3.0))
	var boss := await _boss(at + away.rotated(Vector3.UP, PI / 2.0) * -4.0)
	await physics_frames(10)
	check(flat_distance(far.global_position, at) > RADIUS, "control: the far creep past 8 m of the copy")
	check(near.target == decoy, "§8яо.1 a creep 3 m from the copy picks it: %s" % [near.target])
	check(shooter.target == decoy, "§8яо.1 a shooter 5 m from the copy aims at it: %s" % [shooter.target])
	check(far.target == player, "§8яо.1 a creep past 8 m the hero: %s" % [far.target])
	if boss != null:
		check(boss.target == player, "§8яо.1 a boss never sees the copy: the hero (%s)" % [boss.target])
		kill(boss)
	var placed := clock.now
	var struck_by_near := 0
	var seen := player_hits.size()
	while clock.now < placed + SEC - 0.3 and is_instance_valid(decoy):
		await physics_frames(1)
		while seen < player_hits.size():
			if player_hits[seen].source == near or player_hits[seen].source == shooter:
				struck_by_near += 1
			seen += 1
	check(is_instance_valid(decoy) and decoy.is_inside_tree(), "§8яо.1 the copy holds the whole 4 s (no health)")
	check_eq(struck_by_near, 0, "§8яо.1 the near ones strike the copy, not the hero, while it stands")
	await game_seconds(0.3 + 0.4 + 0.3)
	check(tree.get_nodes_in_group(&"decoys").is_empty(), "§8яо.1 4 s on it is gone")
	check(near.target == player and shooter.target == player, "§8яо.1 then the near ones on the hero again: %s, %s" % [near.target, shooter.target])
	await finish()
	return true


## The drum's loop, «Манекен» in chamber 1 under the hammer, enemies alive (the drum in its fight), the hero
## aiming ahead into open floor; the strong strike's key twice - the copy placed; null (and PENDING) while the
## game has no decoy/sec.
func _place(run_seed: int) -> Node3D:
	await start_main(run_seed, KNOBS)
	no_hit_stop()
	await stage()
	# The chamber in the game (its knobs are read once a copy stands - default_of() is 0 before that).
	if not ModuleDb.AUGMENT_ACTIVES.has(DECOY):
		pending("§8яо.1 «Манекен» - awaits decoy/sec in the game")
		await finish()
		return null
	spawn(&"creep", player.global_position + _inward() * -9.0)
	drum.install(1, DECOY)
	drum.drum.hammer = 1
	await physics_frames(5)
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	aim_at(player.global_position + _inward() * 4.0)
	await tap(&"grab")
	await physics_frames(6)
	await tap(&"grab")
	var until := clock.now + 1.5
	while tree.get_nodes_in_group(&"decoys").is_empty() and clock.now < until:
		await physics_frames(1)
	var copies := tree.get_nodes_in_group(&"decoys")
	check(not copies.is_empty(), "control: «Манекен» placed by the strong strike's key twice (its aim, then placed)")
	if copies.is_empty():
		await finish()
		return null
	return copies[0] as Node3D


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


## The Trio at `at`, hunting the hero, counted as the room's enemy (test_qa_boss's way).
func _boss(at: Vector3) -> Enemy:
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(boss)
	waves.call(&"_track", boss)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	return boss
