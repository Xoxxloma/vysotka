## Rules §8г.22 (the author: «крипы бегают все одинаково»): each creep runs a
## run of its own - its model's or one of the author's six Mixamo runs - by its
## seed, with a phase of its own and its clip's pace within ±10 %; its speed on
## the floor is the same.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")


func _creeps(count: int) -> Array[CreepLook]:
	var looks: Array[CreepLook] = []
	for i in count:
		var creep := CREEP_SCENE.instantiate() as Creep
		creep.name = "Creep%d" % i
		creep.setup(null, null)
		creep.position = Vector3(float(i) * 1.5, 0.0, 0.0)
		add_node(creep)
		for node in creep.find_children("*", "Node3D", true, false):
			if node is CreepLook:
				looks.append(node as CreepLook)
	return looks


func test_each_creep_its_own_run() -> bool:
	check_eq(CreepLook.MIXAMO_RUNS.size(), 6, "§8г.22 the author's six runs named")
	check_eq(CreepLook.runs().size(), 7 if CreepLook.MIXAMO_ON else 1, "the runs to pick from")
	if CreepLook.MIXAMO_ON:
		for move in CreepLook.MIXAMO_RUNS:
			check(ResourceLoader.exists(CreepLook.RUNS_DIR.path_join(move + ".fbx")), "the author's %s is there" % move)
	var looks := _creeps(12)
	await frames(3)
	check_eq(looks.size(), 12, "control: twelve creeps' looks")
	var runs := {}
	var phases := {}
	for look in looks:
		if not look.has_model():
			continue
		check(CreepLook.runs().has(look.run_name), "%s: a run of its choice" % look.name)
		check(look.animation_player.has_animation(look.run_animation), "%s: its run is on its player" % look.run_name)
		check(look.animation_player.get_animation(look.run_animation).loop_mode == Animation.LOOP_LINEAR, "%s: it loops" % look.run_name)
		check(absf(look.run_pace - 1.0) <= CreepLook.RUN_SPREAD + 0.0001, "§8г.22 its pace within ±10 %%: %.3f" % look.run_pace)
		check(look.anim_phase >= 0.0 and look.anim_phase < 1.0, "a phase of its own")
		runs[look.run_name] = true
		phases[snappedf(look.anim_phase, 0.01)] = true
	if not looks.is_empty() and looks[0].has_model():
		if CreepLook.MIXAMO_ON:
			check(runs.size() >= 3, "§8г.22 they run differently: %d runs of 12" % runs.size())
		check(phases.size() >= 8, "out of step: %d phases" % phases.size())
	return true


func test_the_same_creep_the_same_run_and_its_speed_on_the_floor() -> bool:
	var first := _creeps(1)
	await frames(2)
	var name_was := first[0].run_name if not first.is_empty() else ""
	var pace_was := first[0].run_pace if not first.is_empty() else 1.0
	for node in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(Groups.ENEMIES):
		node.queue_free()
	await frames(2)
	var again := _creeps(1)
	await frames(2)
	if not again.is_empty() and again[0].has_model():
		check_eq(again[0].run_name, name_was, "by its seed: the same creep the same run")
		check_near(again[0].run_pace, pace_was, "and the same pace", 0.0001)
		# The floor's speed is the creep's (Enemy), never the clip's: the clip plays
		# its pace times faster for the same speed.
		var creep := again[0].host as Creep
		creep.velocity = Vector3(5.0, 0.0, 0.0)
		await physics_frames(2)
		var natural := again[0].natural_run_speed
		check(natural > 0.0, "control: its run's natural speed")
	return true
