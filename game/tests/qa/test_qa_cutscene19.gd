## Acceptance, rules 8н.10-12, 15б, 16 (task 19, D-056; 1d44c76, e0adc9d, c8c625e, 2a7219b;
## the author's tasks/19_menu.md 6): the scenes and the slice's end.
## 10: a scene on the engine - the camera, a fade, the black bars, a line of subtitles at
##     most, skipped by holding E or Esc 1 s (a ring by «удерживай E — пропустить»); no HUD
##     of the game, the fight stopped.
## 11: the breakthroughs' counter 0-4 in the save; an assembly's «after breakthrough N»
##     (0 by default) in the generator.
## 12 (e0adc9d, 2a7219b): the first win over the Trio - the scene «Перед делом» 12-15 s at
##     night by the doctor's van (van_half model_v4, its roof cut), the three and the hero
##     inside, no lines; none of the house's signals (the boards, the eye, posters,
##     holograms); then the counter 1 and the shelter with the summary. Only at the counter
##     0: a second win - the shelter and the summary, the counter as it was (M5). In the
##     slice's build «Продолжение следует» and the menu - not in --headless.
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
const AT_BOSS := {
	&"story/intro": 1.0, &"run/end_screen": 0.0, &"run/structure": 1.0, &"run/start_at_boss": 1.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"env/count_max": 0.0,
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


func _story() -> Object:
	return director.call(&"story") if director.has_method(&"story") else null


## A run at the Trio, her fight on; the story's scenes listened to.
func _at_the_boss(run_seed: int) -> void:
	_started = []
	_finished = 0
	await start_main(run_seed, AT_BOSS)
	no_hit_stop()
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


func _cutscene() -> Node:
	for node in tree.get_nodes_in_group(&"cutscenes"):
		if bool(node.call(&"is_running")):
			return node
	return null


## 12, 10: the first win - «Перед делом» 12-15 s, no HUD, no lines, the fight still; then
## the counter 1, the shelter, the summary. A second win - no scene, the counter 1. M5.
func test_the_first_win_plays_before_the_job_once() -> bool:
	if not awaits_text(MARK, "rules 8n.12: the first breakthrough"):
		return true
	if not awaits_text(SCENE_MARK, "rules 8n.12: the first breakthrough - the scene in the code"):
		return true
	_fresh_meta(0)
	await _at_the_boss(19301)
	check_eq(int(director.state), int(RunDirector.State.FIGHT), "control: the Trio's fight on")
	await _win()
	check_eq(_started, [SCENE_ID] as Array[StringName], "§8н.12 the first win: «Перед делом»")
	var scene := _cutscene()
	check(scene != null, "§8н.10 a scene running")
	var began := clock.now
	var hud_seen := false
	var lines: PackedStringArray = []
	while scene != null and bool(scene.call(&"is_running")) and clock.now - began < 30.0:
		await physics_frames(1)
		if overlay.hud.is_visible_in_tree():
			hud_seen = true
		for text in visible_texts(scene):
			if not text.strip_edges().is_empty() and text != SKIP_WORDS and not lines.has(text):
				lines.append(text)
	var lasted := clock.now - began
	check(lasted >= 12.0 - 0.1 and lasted <= 15.0 + 0.1, "§8н.12 12-15 s: %.1f" % lasted)
	check(not hud_seen, "§8н.10 no HUD of the game during it")
	check(lines.is_empty(), "§8н.12 no lines, no subtitles: %s" % [lines])
	check_eq(_finished, 1, "§8н.12 the scene finished")
	await physics_frames(10)
	check_eq(int(_meta().call(&"breakthroughs")), 1, "§8н.12 the counter 1")
	check(bool(director.call(&"in_basement")), "§8н.12 then the shelter")
	var plate: Object = _story().get(&"plate") if _story() != null else null
	check(plate != null and bool(plate.call(&"is_open")), "§8н.8 the summary after the scene")
	await _done()
	# The second win: no scene, the counter stays.
	MetaStore.path = qa_meta_path("cutscene19")
	_meta().call(&"add_story_return")
	_meta().call(&"set_breakthroughs", 1)
	await _at_the_boss(19302)
	await _win()
	var back_by := clock.now + 8.0
	while not bool(director.call(&"in_basement")) and clock.now < back_by:
		await physics_frames(1)
	check(_started.is_empty(), "§8н.12 (M5) a second win: no scene: %s" % [_started])
	check_eq(int(_meta().call(&"breakthroughs")), 1, "§8н.12 (M5) a second win: the counter as it was")
	check(bool(director.call(&"in_basement")), "§8н.12 a second win: the shelter")
	await _done()
	return true


## 10: skipped by holding E 1 s (half a second does not), its ring filling; the caption.
func test_holding_e_one_second_skips_the_scene() -> bool:
	if not awaits_text(MARK, "rules 8n.10: skipping a scene"):
		return true
	if not awaits_text(SCENE_MARK, "rules 8n.10: skipping a scene - the scene in the code"):
		return true
	_fresh_meta(0)
	await _at_the_boss(19303)
	await _win()
	var scene := _cutscene()
	check(scene != null, "control: the scene running")
	if scene == null:
		await _done()
		return true
	check(" ".join(visible_texts(scene)).contains(SKIP_WORDS) or " ".join(visible_texts(main)).contains(SKIP_WORDS), "§8н.10 «%s» shown" % SKIP_WORDS)
	hold(&"interact")
	await game_seconds(0.5)
	var share := float(scene.call(&"hold_share"))
	release(&"interact")
	await physics_frames(3)
	check(share >= 0.35 and share <= 0.65, "§8н.10 the ring half full after 0.5 s: %.2f" % share)
	check(bool(scene.call(&"is_running")) and not bool(scene.get(&"skipped")), "§8н.10 half a second does not skip it")
	hold(&"interact")
	await game_seconds(1.1)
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
	await _at_the_boss(19304)
	await _win()
	await game_seconds(2.0)
	var scene := _cutscene()
	check(scene != null, "control: the scene running")
	if scene != null:
		var root: Node = scene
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
