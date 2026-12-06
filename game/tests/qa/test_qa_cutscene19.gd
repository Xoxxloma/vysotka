## Acceptance, rules 8н.10-12, 15б, 16 (task 19, D-056; 1d44c76, e0adc9d, c8c625e, 2a7219b;
## the author's tasks/19_menu.md 6): the scenes and the slice's end.
## 10: a scene on the engine - the camera, a fade, the black bars, a line of subtitles at
##     most, skipped by holding E or Esc 1 s (a ring by «удерживай E — пропустить»); no HUD
##     of the game, the fight stopped.
## 11: the breakthroughs' counter 0-4 in the save; an assembly's «after breakthrough N»
##     (0 by default) in the generator.
## 12 (e0adc9d, 2a7219b) as 8ya-g.1-3 moved it (5fef78b; the author: a breakthrough is a pass of
##     the whole game): the first pass - the core's fall on the roof - the scene «Перед делом»
##     12-15 s at night by the doctor's van (van_half model_v4, its roof cut), the three and the
##     hero inside, no lines; none of the house's signals (the boards, the eye, posters,
##     holograms); then the counter 1 and the shelter with the summary. A win over the Trio -
##     no scene, the counter as it was (M). In the slice's build «Продолжение следует» after the
##     first pass and the menu - not in --headless. (It was: after the first win over the Trio.)
##
## The code (game-developer, his names of 5 December): the win as the game has it - a run
## at the boss (run/start_at_boss 1), Events.boss_fell; StoryDirector (director.story())
## scene_started(id), scene_finished; Cutscene (the group &"cutscenes": step_index,
## is_running(), skipped, hold_share()); MetaStore.breakthroughs(), set_breakthroughs();
## Assemblies.info(name)["after_breakthrough"], Assemblies.available(record). By name only:
## PENDING till `class_name Cutscene` is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name Cutscene"
const META := "res://run/meta_store.gd"
const SCENE_ID := &"before_the_job"
## game-developer's scene, its id in the code (b0429f0 had the system, not the scene).
const SCENE_MARK := "before_the_job"
const SKIP_WORDS := "удерживай E — пропустить"
## story/comics 0 (game-developer2, plan 26 A2): the scenes of task 19 under test here, not
## the breakthroughs' comics (ComicPlayer) that take their place at 1.
const AT_BOSS := {
	&"story/intro": 1.0, &"run/end_screen": 0.0, &"run/structure": 1.0, &"run/start_at_boss": 1.0, &"run/basement": 1.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"env/count_max": 0.0, &"story/comics": 0.0,
}

var _started: Array[StringName] = []
var _finished: int = 0


func _meta() -> GDScript:
	return load(META) as GDScript


func _fresh_meta(breakthroughs: int) -> void:
	MetaStore.path = qa_meta_path("cutscene19")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	# A game begun: one return (the three there).
	_meta().call(&"add_story_return")
	_meta().call(&"set_breakthroughs", breakthroughs)


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	# A run that ended here with no shelter after it leaves its summary for the next
	# scene (StoryDirector.pending_summary, static - game-developer): not past this test.
	if ResourceLoader.exists("res://story/story_director.gd"):
		(load("res://story/story_director.gd") as GDScript).set(&"pending_summary", {})


func _story() -> Object:
	return director.call(&"story") if director.has_method(&"story") else null


## A run at the Trio, her fight on; the story's scenes listened to.
func _at_the_boss(run_seed: int) -> void:
	_started = []
	_finished = 0
	await start_main(run_seed, AT_BOSS)
	no_hit_stop()
	# A run's end asks for the scene again (main.restart: reload_current_scene); in a test
	# the scene is not the tree's current one - caught here, built again where needed.
	catch_restarts()
	var story := _story()
	if story != null:
		story.connect(&"scene_started", func(id: Variant) -> void: _started.append(StringName(id)))
		story.connect(&"scene_finished", func(_a: Variant = null) -> void: _finished += 1)
	var until := clock.now + 5.0
	while int(director.state) != int(RunDirector.State.FIGHT) and clock.now < until:
		await physics_frames(1)


## The Trio falls (as the game's Events.boss_fell).
func _win() -> void:
	var boss := Node3D.new()
	arena.add_child(boss)
	Events.boss_fell.emit(boss)
	await physics_frames(3)


## Rules 8ya-g.1: a pass - the run on the roof's stairs, E up, its antennas and core down (as
## test_qa_ending21). True when the core fell; the story's scenes listened to.
const ON_THE_ROOF := {
	&"story/intro": 1.0, &"run/end_screen": 0.0, &"run/structure": 1.0, &"run/basement": 1.0,
	&"run/tiers": 2.0, &"run/roof": 1.0, &"run/start_tier": 3.0, &"roof/intro": 0.0,
	&"wave/spawn_telegraph": 0.0, &"player/max_hp": 100000.0, &"creep/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"env/count_max": 0.0, &"story/comics": 0.0,
}


func _pass_on_the_roof(run_seed: int) -> bool:
	_started = []
	_finished = 0
	MetaStore.reach_tier(3)
	await start_main(run_seed, ON_THE_ROOF)
	no_hit_stop()
	catch_restarts()
	var story := _story()
	if story != null:
		story.connect(&"scene_started", func(id: Variant) -> void: _started.append(StringName(id)))
		story.connect(&"scene_finished", func(_a: Variant = null) -> void: _finished += 1)
	await physics_frames(5)
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := nearest.get_entry_point() + nearest.global_basis.z * 0.8 if nearest != null else exit.global_position
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	await game_seconds(1.0)
	player.health.invulnerable = true
	var core: Node = director.call(&"house_core")
	if core == null:
		return false
	var fell := [false]
	var on_fell := func(_info: Dictionary) -> void: fell[0] = true
	Events.roof_core_fell.connect(on_fell)
	for antenna: Node in core.call(&"standing"):
		kill(antenna)
		await physics_frames(2)
	await physics_frames(3)
	if is_instance_valid(core):
		kill(core)
	var until := clock.now + 6.0
	while not fell[0] and clock.now < until:
		await physics_frames(1)
	Events.roof_core_fell.disconnect(on_fell)
	# The scene comes as the pass is counted (it stops the game's clock: frames counted here).
	var frames_left := 180
	while _started.is_empty() and frames_left > 0:
		await physics_frames(1)
		frames_left -= 1
	return fell[0]


func _cutscene() -> Node:
	for node in tree.get_nodes_in_group(&"cutscenes"):
		if bool(node.call(&"is_running")):
			return node
	return null


## The scene pauses the tree (8н.10: the fight still) and the game clock with it: time is
## counted in physics steps (--fixed-fps 60), each 1/60 s (game-developer).
const STEP := 1.0 / 60.0


func _steps(seconds: float) -> void:
	await physics_frames(roundi(seconds / STEP))


## After a run's end the game asks for its scene again (StoryDirector's request_restart);
## in a test the scene is not the tree's current one, so it is built again here as
## main.restart() would - not at the boss now: the new run opens in the shelter. True when
## the shelter and its summary came.
func _back_to_the_shelter() -> bool:
	var steps := 0
	while restarts.is_empty() and steps < 60 * 30:
		await physics_frames(1)
		steps += 1
	if restarts.is_empty():
		return false
	var knobs := AT_BOSS.duplicate()
	knobs[&"run/start_at_boss"] = 0.0
	# After a pass on the roof (ON_THE_ROOF's start_tier 3): the new run from tier 1's shelter.
	knobs[&"run/start_tier"] = 1.0
	await reload(restarts[restarts.size() - 1], knobs)
	catch_restarts()
	steps = 0
	var plate: Object = null
	while steps < 60 * 5:
		var story := _story()
		plate = story.get(&"plate") if story != null else null
		if bool(director.call(&"in_basement")) and plate != null and bool(plate.call(&"is_open")):
			return true
		await physics_frames(1)
		steps += 1
	return false


## 12, 10 with 8ya-g.1-3: the first pass (the core's fall) - «Перед делом» 12-15 s, no HUD, no
## lines, the fight still; then the counter 1, the shelter, the summary. A win over the Trio - no
## scene, the counter as it was (M).
func test_the_first_win_plays_before_the_job_once() -> bool:
	if not awaits_text(MARK, "rules 8n.12: the first breakthrough"):
		return true
	if not awaits_text(SCENE_MARK, "rules 8n.12: the first breakthrough - the scene in the code"):
		return true
	_fresh_meta(0)
	check(await _pass_on_the_roof(19301), "control: the core fell")
	check_eq(_started, [SCENE_ID] as Array[StringName], "§8яг.3 the first pass: «Перед делом»")
	var scene := _cutscene()
	check(scene != null, "§8н.10 a scene running")
	var steps := 0
	var hud_seen := false
	var lines: PackedStringArray = []
	while scene != null and is_instance_valid(scene) and bool(scene.call(&"is_running")) and steps < 60 * 30:
		await physics_frames(1)
		steps += 1
		if overlay.hud.is_visible_in_tree():
			hud_seen = true
		for text in visible_texts(scene):
			if not text.strip_edges().is_empty() and text != SKIP_WORDS and not lines.has(text):
				lines.append(text)
	var lasted := steps * STEP
	check(lasted >= 12.0 - 0.1 and lasted <= 15.0 + 0.1, "§8н.12 12-15 s: %.1f" % lasted)
	check(not hud_seen, "§8н.10 no HUD of the game during it")
	check(lines.is_empty(), "§8н.12 no lines, no subtitles: %s" % [lines])
	check_eq(_finished, 1, "§8н.12 the scene finished")
	check_eq(int(_meta().call(&"breakthroughs")), 1, "§8яг.1 the first pass: the counter 1")
	check(await _back_to_the_shelter(), "§8н.12 then the shelter, the summary over it (8н.8)")
	await _done()
	# A win over the Trio, the counter 0: no scene, the counter stays (8ya-g.2).
	_fresh_meta(0)
	await _at_the_boss(19302)
	await _win()
	await physics_frames(60)
	check(_started.is_empty(), "§8яг.2 (M) a win over the Trio: no scene: %s" % [_started])
	check_eq(int(_meta().call(&"breakthroughs")), 0, "§8яг.2 (M) a win over the Trio: the counter as it was")
	await _done()
	return true


## 10: skipped by holding E 1 s (half a second does not), its ring filling; the caption.
func test_holding_e_one_second_skips_the_scene() -> bool:
	if not awaits_text(MARK, "rules 8n.10: skipping a scene"):
		return true
	if not awaits_text(SCENE_MARK, "rules 8n.10: skipping a scene - the scene in the code"):
		return true
	_fresh_meta(0)
	check(await _pass_on_the_roof(19303), "control: the core fell")
	var scene := _cutscene()
	check(scene != null, "control: the scene running")
	if scene == null:
		await _done()
		return true
	check(" ".join(visible_texts(scene)).contains(SKIP_WORDS) or " ".join(visible_texts(main)).contains(SKIP_WORDS), "§8н.10 «%s» shown" % SKIP_WORDS)
	hold(&"interact")
	await _steps(0.5)
	var share := float(scene.call(&"hold_share"))
	release(&"interact")
	await physics_frames(3)
	check(share >= 0.35 and share <= 0.65, "§8н.10 the ring half full after 0.5 s: %.2f" % share)
	check(bool(scene.call(&"is_running")) and not bool(scene.get(&"skipped")), "§8н.10 half a second does not skip it")
	hold(&"interact")
	await _steps(1.1)
	release(&"interact")
	await physics_frames(3)
	check(bool(scene.get(&"skipped")) and not bool(scene.call(&"is_running")), "§8н.10 holding E 1 s skips it")
	check_eq(int(_meta().call(&"breakthroughs")), 1, "§8н.12 skipped - the counter 1 all the same")
	await _done()
	return true


## 12 (2a7219b, e0adc9d): what the scene shows - the doctor's van (van_half model_v4), none
## of the house's signals (the LED boards, the eye, the posters, the holograms).
func test_the_scene_s_van_and_no_house_signals() -> bool:
	if not awaits_text(MARK, "rules 8n.12: the scene's look"):
		return true
	if not awaits_text(SCENE_MARK, "rules 8n.12: the scene's look - the scene in the code"):
		return true
	_fresh_meta(0)
	check(await _pass_on_the_roof(19304), "control: the core fell")
	await _steps(2.0)
	var scene := _cutscene()
	check(scene != null, "control: the scene running")
	if scene != null:
		# The scene's set (story().scene_set, game-developer: van, camera, actors).
		var set_root: Variant = _story().get(&"scene_set") if _story() != null else null
		var root: Node = set_root if set_root is Node else scene
		var van := root.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node.scene_file_path.contains("van_half") or String(node.name).to_lower().contains("van"))
		check(not van.is_empty(), "§8н.12 (2a7219b) the doctor's van in the scene")
		var signals: Array[String] = []
		for node in tree.root.find_children("*", "", true, false):
			if not (node is Node3D) or not (node as Node3D).is_visible_in_tree():
				continue
			var script := node.get_script() as Script
			var path := script.resource_path if script != null else ""
			if node.is_in_group(LedBoard.GROUP) or String(node.name).to_lower().contains("upravdom_eye") or path in ["res://art/light_poster.gd", "res://art/hologram.gd"] or String(node.name).begins_with("PaperPoster"):
				signals.append(String(node.name))
		check(signals.is_empty(), "§8н.12 none of the house's signals seen in the scene: %s" % [signals.slice(0, 6)])
	await _done()
	return true


## 12, 15б with 8ya-g.5: the slice's build (game-developer's StoryDirector.slice_build, what
## OS.has_feature("slice") sets; menu_scene "" - the scene stays for the test): after the
## first pass's scene «Продолжение следует» (story().end_card), then the menu - not the
## shelter; the counter 1.
func test_the_slice_ends_on_to_be_continued() -> bool:
	if not awaits_text(MARK, "rules 8n.12: the slice's end"):
		return true
	if not awaits_text("slice_build", "rules 8n.12: the slice's end - its switch in the code"):
		return true
	_fresh_meta(0)
	# Static vars of StoryDirector (game-developer): set on its script, put back after.
	var story_script := load("res://story/story_director.gd") as GDScript
	var was_slice: Variant = story_script.get(&"slice_build")
	var was_menu: Variant = story_script.get(&"menu_scene")
	story_script.set(&"slice_build", true)
	story_script.set(&"menu_scene", "")
	check(await _pass_on_the_roof(19305), "control: the core fell")
	var story := _story()
	var scene := _cutscene()
	if scene != null:
		# Past the scene: skipped by holding E.
		hold(&"interact")
		await _steps(1.2)
		release(&"interact")
	# The card may be made when it shows: read it anew each step.
	var card: Object = null
	var steps := 0
	while steps < 60 * 6 and not (card != null and bool(card.call(&"is_open"))):
		await physics_frames(1)
		steps += 1
		card = story.get(&"end_card")
	check(card != null and bool(card.call(&"is_open")), "§8н.12 the slice: «Продолжение следует» after the scene")
	if card != null:
		check(" ".join(visible_texts(card as Node)).contains("Продолжение следует"), "§8н.12 its words «Продолжение следует»: %s" % " ".join(visible_texts(card as Node)))
	check(not bool(director.call(&"in_basement")), "§8н.12 the slice: not the shelter")
	check_eq(int(_meta().call(&"breakthroughs")), 1, "§8н.12 the slice: the counter 1")
	await _done()
	story_script.set(&"slice_build", was_slice)
	story_script.set(&"menu_scene", was_menu)
	return true


## 11: the breakthroughs' counter in the save; the assemblies' «after breakthrough N» - 0
## for all of today's; one of N 1 not available at 0, available at 1.
func test_the_counter_and_the_assemblies_after_a_breakthrough() -> bool:
	if not awaits_text("after_breakthrough", "rules 8n.11: the assemblies after a breakthrough"):
		return true
	MetaStore.path = qa_meta_path("cutscene19")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	check_eq(int(_meta().call(&"breakthroughs")), 0, "§8н.11 a new save: 0 breakthroughs")
	_meta().call(&"set_breakthroughs", 2)
	check_eq(int(_meta().call(&"breakthroughs")), 2, "§8н.11 the counter kept in the save")
	var assemblies := load("res://rooms/kits/assemblies.gd") as GDScript
	var later: Array[String] = []
	var sample: Dictionary = {}
	for name: String in assemblies.get_script_constant_map().get("NAMES", []):
		var info: Dictionary = assemblies.call(&"info", name)
		if int(info.get("after_breakthrough", 0)) != 0:
			later.append(name)
		if sample.is_empty():
			sample = info.duplicate()
	check(later.is_empty(), "§8н.11 today's assemblies all after breakthrough 0: %s" % [later])
	check(not sample.is_empty(), "control: an assembly's record")
	if not sample.is_empty():
		sample["after_breakthrough"] = 1
		_meta().call(&"set_breakthroughs", 0)
		check(not bool(assemblies.call(&"available", sample)), "§8н.11 an assembly after breakthrough 1 not available at 0")
		_meta().call(&"set_breakthroughs", 1)
		check(bool(assemblies.call(&"available", sample)), "§8н.11 an assembly after breakthrough 1 available at 1")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	return true
