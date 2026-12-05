## Acceptance, rules 8g.22 (task 12, 987bd8a; the author's clips a5f1d67): each creep
## takes one run of seven as it comes (six of Mixamo - limping, fast, staggering,
## hunched, heavy, pressing - and the old Lean_Forward_Sprint), its own phase and its
## clip's pace +-10 % - the crowd does not march in step. [РЕШЕНИЕ] The run is only a
## look: a creep's speed over the floor (rules 7: 6.6 m/s) is the same.
##
## The code (game-developer2): CreepLook.RUNS, the look's run_name, run_pace,
## anim_phase, run_animation. Until the code holds `const RUN_LIBRARY := "creep_runs"`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

const MARKER := "const RUN_LIBRARY := \"creep_runs\""
const CROWD := 14


func _look_of(enemy: Node) -> Node:
	for node in enemy.find_children("*", "", true, false):
		if node is CharacterVisual:
			return node
	return null


func _anim_of(look: Node) -> AnimationPlayer:
	var anim: Variant = look.get(&"animation_player")
	if anim is AnimationPlayer:
		return anim
	var found := look.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null


## A crowd of 14 creeps running at the hero: each its own run of the seven, the crowd
## out of step, the clip played its own; over the floor each at 6.6 m/s.
func test_each_creep_its_own_run_the_crowd_out_of_step() -> bool:
	if not awaits_text(MARKER, "rules 8g.22: the creeps' runs"):
		return true
	await start_main(12801, {&"creep/damage": 0.0, &"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await stage()
	place_player(Vector3(-12.0, 0.0, 0.0))
	var creeps: Array[Enemy] = []
	for i in CROWD:
		creeps.append(spawn(&"creep", Vector3(6.0 + float(i % 2) * 1.5, 0.0, -6.0 + float(i) * 0.9), true))
	var until := clock.now + 2.0
	while clock.now < until and not creeps.all(func(c: Enemy) -> bool: return c.is_active()):
		await physics_frames(1)
	var runs_known: Array = []
	var look_script: Variant = null
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == &"CreepLook":
			look_script = load(entry["path"])
	if look_script != null:
		runs_known = (look_script as GDScript).get_script_constant_map().get("RUNS", [])
	check_eq(runs_known.size(), 7, "§8g.22 seven runs to take: %s" % [runs_known])
	check(runs_known.has("Lean_Forward_Sprint"), "§8g.22 the old Lean_Forward_Sprint among them")
	await game_seconds(0.35)
	var names: Dictionary = {}
	var paces: Dictionary = {}
	var phases: Dictionary = {}
	var played := 0
	for k in creeps.size():
		var c := creeps[k]
		var look := _look_of(c)
		if look == null:
			continue
		var run := String(look.get(&"run_name"))
		var pace := float(look.get(&"run_pace"))
		var phase := float(look.get(&"anim_phase"))
		names[run] = true
		paces[snappedf(pace, 0.001)] = true
		phases[snappedf(phase, 0.001)] = true
		check(runs_known.has(run), "§8g.22 creep %d runs one of the seven: %s" % [k, run])
		check(pace >= 0.9 - 0.001 and pace <= 1.1 + 0.001, "§8g.22 creep %d: its clip's pace within 10 %%: %.3f" % [k, pace])
		check(phase >= 0.0 and phase < 1.0, "§8g.22 creep %d: its phase 0-1: %.3f" % [k, phase])
		var anim := _anim_of(look)
		# The clip it plays is its run's own (the old sprint only for that run).
		if anim != null and String(anim.current_animation).get_file() == run:
			played += 1
	check(names.size() >= 3, "§8g.22 the crowd runs differently: %d runs of %d creeps: %s" % [names.size(), CROWD, names.keys()])
	check(paces.size() >= CROWD / 2 and phases.size() >= CROWD / 2, "§8g.22 out of step: %d paces, %d phases among %d" % [paces.size(), phases.size(), CROWD])
	check(played >= CROWD - 2, "§8g.22 each plays its own run's clip: %d of %d" % [played, CROWD])
	await finish()
	return true


## The run is only a look: a creep alone on an open lane runs at the rules' 6.6 m/s
## whatever run and pace it took (in a crowd they steer round each other and circle
## for a token - no measure of the run).
func test_the_run_is_only_a_look_the_speed_the_same() -> bool:
	if not awaits_text(MARKER, "rules 8g.22: the run only a look"):
		return true
	var seen: Array = []
	for i in 10:
		await start_main(12802 + i, {&"creep/damage": 0.0, &"player/max_hp": 100000.0})
		no_hit_stop()
		await stage()
		place_player(Vector3(-6.0, 0.0, 2.0))
		# A creep's run is chosen by its node's name: i still creeps off the lane first,
		# so the measured one has another name, another run.
		for j in i:
			spawn(&"creep", Vector3(8.0, 0.0, -6.0 + float(j)))
		var creep := spawn(&"creep", Vector3(4.0, 0.0, 2.0), true)
		var until := clock.now + 2.0
		while clock.now < until and not creep.is_active():
			await physics_frames(1)
		await game_seconds(0.3)
		var at := creep.global_position
		await game_seconds(0.3)
		var look := _look_of(creep)
		var speed := flat_distance(creep.global_position, at) / 0.3
		seen.append([String(look.get(&"run_name")) if look != null else "?", float(look.get(&"run_pace")) if look != null else 0.0, speed])
		check_near(speed, RULES[&"creep/speed"], "§8g.22 a creep running %s at x%.2f: over the floor at 6.6 m/s" % [seen[-1][0], seen[-1][1]], 0.3)
		await finish()
	var runs: Dictionary = {}
	for row: Array in seen:
		runs[row[0]] = true
	check(runs.size() >= 2, "control: different runs measured: %s" % [runs.keys()])
	return true
