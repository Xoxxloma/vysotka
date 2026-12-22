## Acceptance: the shelter has no enemies, so no health bar in it, not for a frame - not on the warm-up's enemies
## (EnemyWarmup builds each kind under the floor with its bar), not after a death in a fight. Headless the shelter's
## warm_idle does not run: the test warms with EnemyWarmup.warm. PENDING till `func is_warmup`.
extends "res://tests/qa/qa_base.gd"

## The shelter's run (as test_qa_shelter16): the basement first, no damage.
const IN := {&"run/basement": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}
const KINDS: Array[String] = ["res://enemies/creep.tscn", "res://enemies/brute.tscn", "res://enemies/loader.tscn", "res://enemies/shooter.tscn", "res://enemies/shock.tscn"]
## Frames watched after a warm-up (EnemyWarmup.WARM_FRAMES is 2) and after the shelter comes.
const WATCH := 12


## Every health bar seen now: the bars' group shown in the tree, and any bar under a warmed one.
func _bars_seen() -> Array[String]:
	var out: Array[String] = []
	for bar: Node in tree.get_nodes_in_group(EnemyHealthBar.GROUP):
		var shown := bar.is_inside_tree() and (not bar.has_method(&"is_visible_in_tree") or bool(bar.call(&"is_visible_in_tree")))
		if shown:
			out.append(str(bar.get_path()))
	for warm: Node in tree.root.find_children("Warmup_*", "", true, false):
		for bar: Node in warm.find_children("*", "", true, false):
			if bar is EnemyHealthBar or bar.is_in_group(EnemyHealthBar.GROUP):
				out.append(str(bar.get_path()))
	return out


func _kinds() -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for path in KINDS:
		var scene := load(path) as PackedScene
		if scene != null:
			out.append(scene)
	return out


## In the shelter the warm-up builds its kinds: no bar on them, none seen, frame by frame.
func test_no_health_bar_in_the_shelter_while_it_warms() -> bool:
	await start_main(27801, IN)
	check(bool(director.call(&"in_basement")), "control: the run opens in the shelter")
	var kept: Dictionary = EnemyWarmup._warmed.duplicate()
	EnemyWarmup._warmed.clear()
	var made := EnemyWarmup.warm(director, _kinds(), player.global_position)
	check(made >= 3, "control: the warm-up built %d kinds in the shelter" % made)
	var warm_seen := 0
	for f in WATCH:
		await frames(1)
		warm_seen = maxi(warm_seen, tree.root.find_children("Warmup_*", "", true, false).size())
		var seen := _bars_seen()
		check(seen.is_empty(), "§8 the shelter, frame %d of the warm-up: no health bar - %s" % [f + 1, seen])
	check(warm_seen >= 1, "control: warmed ones there in a frame: %d" % warm_seen)
	EnemyWarmup._warmed.merge(kept, true)
	await finish()
	return true


## A death in a fight with bars up: from the death through the shelter's first frames (and its
## warm-up), no bar seen.
func test_no_health_bar_in_the_shelter_after_a_death() -> bool:
	await start_main(27802, {&"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0})
	catch_restarts()
	var hurt := spawn(&"creep", player.global_position + Vector3(2.5, 0.0, 0.0))
	(hurt.get_node(^"Health") as Health).apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player))
	await physics_frames(3)
	check(not _bars_seen().is_empty(), "control: a bar up in the fight before the death")
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(10000.0, HitInfo.KIND_AREA))
	var waited := 0
	while restarts.is_empty() and waited < 600:
		await physics_frames(1)
		waited += 1
	check(not restarts.is_empty(), "control: the death restarts the run (%d frames)" % waited)
	if restarts.is_empty():
		await finish()
		return true
	await reload(restarts[0], IN)
	check(bool(director.call(&"in_basement")), "control: after the death the shelter")
	var kept: Dictionary = EnemyWarmup._warmed.duplicate()
	EnemyWarmup._warmed.clear()
	EnemyWarmup.warm(director, _kinds(), player.global_position)
	for f in WATCH:
		var seen := _bars_seen()
		check(seen.is_empty(), "§8 the shelter after a death, frame %d: no health bar - %s" % [f, seen])
		await frames(1)
	EnemyWarmup._warmed.merge(kept, true)
	await finish()
	return true
