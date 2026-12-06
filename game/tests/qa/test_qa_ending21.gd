## Acceptance, rules 8kh with the critic's 8kh.10 (task 21, idea 7, D-064; game-developer2's
## 3ed5cc8, e85fd9e and slice C): the breakthroughs 2-4 and the end.
## 5: after «очнуться» the game is done - the menu has no «Продолжить», «Пройдено» under the title;
##    a new game only.
## Mutations (the lead): after «очнуться» the menu still offers «Продолжить» (the pass with counter 4
## showing a scene, the choice taken by a tap of E - with slice C).
## The code by name: MetaStore.set_ending / ending (story/ending: wake, stay), Boot (boot.tscn,
## menu: buttons(), can_continue()).
extends "res://tests/qa/qa_base.gd"

const MARK := "const ENDING_WAKE"
const BOOT := "res://boot.tscn"
const DONE_WORD := "Пройдено"

var _boot: Node
## The story's scenes started since the core's fall (their ids).
var _started: Array[StringName] = []


func _fresh() -> void:
	MetaStore.path = qa_meta_path("ending21")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	# A game begun: a return and a pass in the save.
	MetaStore.add_story_return()


func _done() -> void:
	if is_instance_valid(_boot):
		_boot.queue_free()
		await frames(2)
	_boot = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _start_boot() -> Node:
	var node := (load(BOOT) as PackedScene).instantiate()
	var script := node.get_script() as GDScript
	script.set(&"menu_in_headless", true)
	script.set(&"leaves", false)
	tree.root.add_child(node)
	await frames(3)
	_boot = node
	return node


## The menu's buttons shown (MainMenu.buttons() gives the visible ones, in order).
func _menu_names(boot: Node) -> Array:
	var menu: Node = boot.get(&"menu")
	var out: Array = []
	for button: Node in menu.call(&"buttons"):
		out.append(String(button.name))
	return out


const ON_THE_ROOF := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/roof": 1.0, &"run/start_tier": 3.0,
	&"roof/intro": 0.0, &"run/end_screen": 0.0, &"story/intro": 1.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
}


func _story() -> Node:
	return director.call(&"story") if director.has_method(&"story") else null


func _choice() -> Node:
	var story := _story()
	return story.get(&"roof_choice") if story != null else null


## The scene playing now (the story director's, or any of the group cutscenes): its name, &"".
func _cutscene_running() -> StringName:
	var story := _story()
	var playing: Variant = story.get(&"cutscene") if story != null else null
	if playing is Node and is_instance_valid(playing) and (not (playing as Node).has_method(&"is_running") or bool((playing as Node).call(&"is_running"))):
		return StringName(str((playing as Node).name))
	for node in tree.get_nodes_in_group(&"cutscenes"):
		if bool(node.call(&"is_running")):
			return StringName(str(node.name))
	return &""


## Up to `seconds` for a scene or the choice to come after the core's fall.
func _what_the_pass_brings(seconds: float) -> String:
	var until := clock.now + seconds
	while clock.now < until:
		if not _started.is_empty() or _cutscene_running() != &"":
			return "scene"
		var choice := _choice()
		if choice != null and bool(choice.call(&"is_open")):
			return "choice"
		await physics_frames(1)
	return ""


## Up the roof's stairs (E), its antennas and core down: the core fallen.
func _the_core_falls(run_seed: int, breakthroughs: int) -> bool:
	_fresh()
	MetaStore.reach_tier(3)
	MetaStore.set_breakthroughs(breakthroughs)
	await start_main(run_seed, ON_THE_ROOF)
	no_hit_stop()
	catch_restarts()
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
	# The story's scenes as they start (cutscene19's way).
	_started = []
	var story := _story()
	if story != null and story.has_signal(&"scene_started"):
		story.connect(&"scene_started", func(id: Variant) -> void: _started.append(StringName(id)))
	# Its fall told by the game's event (the core itself is freed after it).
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
	await game_seconds(0.5)
	return fell[0]


## 1: a pass after the fourth breakthrough brings the choice on the roof, not a scene; after
## the first, a scene (the control) (K4).
func test_the_fifth_pass_brings_the_choice_not_a_scene() -> bool:
	if not awaits_text("class_name RoofChoice", "rules 8kh.1: the choice"):
		return true
	check(await _the_core_falls(22101, 1), "control: the core fell (breakthroughs 1)")
	check_eq(await _what_the_pass_brings(8.0), "scene", "control: breakthroughs 1 - a pass brings a breakthrough's scene")
	await finish()
	await _done()
	check(await _the_core_falls(22102, 4), "control: the core fell (breakthroughs 4)")
	var brought := await _what_the_pass_brings(8.0)
	check_eq(brought, "choice", "§8х.1 (K4) breakthroughs 4: the pass brings the choice on the roof, not a scene")
	await finish()
	await _done()
	return true


## 4 with 10: the way chosen by E held 1.5 s at its spot - a tap only lights its path (K5).
func test_the_choice_is_held_not_tapped() -> bool:
	if not awaits_text("class_name RoofChoice", "rules 8kh.4: the choice held"):
		return true
	check(await _the_core_falls(22103, 4), "control: the core fell (breakthroughs 4)")
	await game_seconds(1.0)
	var choice := _choice()
	check(choice != null and bool(choice.call(&"is_open")), "control: the choice open")
	if choice == null or not bool(choice.call(&"is_open")):
		await finish()
		await _done()
		return true
	var lit := [0]
	var decided := [0]
	choice.connect(&"path_lit", func(_end: StringName) -> void: lit[0] += 1)
	choice.connect(&"decided", func(_end: StringName) -> void: decided[0] += 1)
	var spots: Dictionary = choice.get(&"spots")
	var light: Vector3 = spots.get(&"wake", Vector3.ZERO)
	place_player(Vector3(light.x, 0.0, light.z))
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(2.0)
	check(lit[0] >= 1, "§8х.4 a tap of E lights the way's path")
	check(bool(choice.call(&"is_open")) and decided[0] == 0 and MetaStore.ending().is_empty(), "§8х.10 (K5) a tap does not choose")
	hold(&"interact")
	await game_seconds(1.7)
	release(&"interact")
	await game_seconds(1.5)
	check_eq(MetaStore.ending(), "wake", "§8х.4 E held 1.5 s at the light chooses «очнуться»")
	await finish()
	await _done()
	return true


## The menu straight away: a settings file of this test's own, the flash warning seen (boot19's).
func _settings_seen() -> void:
	var settings := tree.root.get_node_or_null(^"Settings")
	settings.set(&"path", "user://qa_settings_ending21_%d.cfg" % OS.get_process_id())
	settings.call(&"reload")
	settings.call(&"set_flash_seen", true)


func _settings_back() -> void:
	var settings := tree.root.get_node_or_null(^"Settings")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(String(settings.get(&"path"))))
	settings.set(&"path", "")
	settings.call(&"reload")


## 5: «очнуться» - the menu without «Продолжить», «Пройдено» shown; «остаться» - «Продолжить» on (M6).
func test_after_waking_the_menu_has_no_continue() -> bool:
	if not awaits_text(MARK, "rules 8kh.5: the end in the menu"):
		return true
	_settings_seen()
	_fresh()
	MetaStore.add_scrap(40)
	MetaStore.set_ending("stay")
	var boot := await _start_boot()
	check(_menu_names(boot).has("Continue"), "control: «остаться» - «Продолжить» there: %s" % [_menu_names(boot)])
	await _done()
	_fresh()
	MetaStore.add_scrap(40)
	MetaStore.set_ending("wake")
	boot = await _start_boot()
	var names := _menu_names(boot)
	check(not names.has("Continue"), "§8х.5 (M6) after «очнуться» no «Продолжить»: %s" % [names])
	check(not bool((boot.get(&"menu") as Node).call(&"can_continue")), "§8х.5 (M6) after «очнуться» nothing to continue")
	check(names.has("NewGame"), "§8х.5 a new game there: %s" % [names])
	check(bool((boot.get(&"menu") as Node).call(&"is_done_shown")), "§8х.5 «Пройдено» under the title")
	await _done()
	_settings_back()
	return true
