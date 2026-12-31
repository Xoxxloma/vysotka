## §8н.7-9, 15а-б, a new game's story: story/intro 1, a clean meta - an empty shelter, the hall's board, the way on
## open at once, then room 1; a death or quit_run() - static, a return, the shelter with the three and the summary
## (progress from before §8н counts as a return). story/intro 0: the three at once, no hall.
extends TestCase

const SOURCE := &"test_story"
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")

var _scene: Node
var _restarts: Array[int] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	StoryDirector.pending_summary = null
	StoryDirector.slice_build = OS.has_feature("slice")
	StoryDirector.menu_scene = Scenes.MENU
	Input.action_release(&"interact")
	if tree != null:
		tree.paused = false
	super()


func _main(intro: bool, fast_board: bool = true) -> RunDirector:
	Tuning.add_modifier(SOURCE, &"run/basement", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"story/intro", Tuning.Op.SET, 1.0 if intro else 0.0)
	if fast_board:
		# The hall's line fast: some 1.5 s.
		Tuning.add_modifier(SOURCE, HallBoard.SPEED_KEY, Tuning.Op.SET, 60.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 1907)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	var director: RunDirector = _scene.get(&"director")
	_restarts = []
	director.restart_requested.disconnect(_scene.restart)
	director.restart_requested.connect(func(run_seed: int) -> void: _restarts.append(run_seed))
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(director)
	return director


## The scene again, as a restart reloads it.
func _reload() -> RunDirector:
	_scene.queue_free()
	await physics_frames(1)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	return _scene.get(&"director")


## §8н.7, 15б: the hall's board (HallBoard) in the room; null outside the hall.
func _hall_board(director: RunDirector) -> HallBoard:
	if director.state != RunDirector.State.HALL or director.ctx.arena == null:
		return null
	for node: Node in director.ctx.arena.find_children("HallBoard", "", true, false):
		if node is HallBoard and not node.is_queued_for_deletion():
			return node as HallBoard
	return null


func test_a_new_game_empty_shelter_then_the_hall() -> bool:
	var director := await _main(true)
	check(director.in_basement(), "control: the run opens in the shelter")
	# §8н.8: he comes to seated in the doctor's chair.
	var player: Player = _scene.get(&"player")
	check(player.is_seated(), "§8н.8 he comes to seated in the doctor's chair")
	var stand := (_scene.get(&"arena") as Arena).to_global(Vector3(Basement.HERO_STAND.x, 0.0, Basement.HERO_STAND.y))
	check(Vector2(player.global_position.x - stand.x, player.global_position.z - stand.z).length() < 0.05, "his body before the chair")
	Input.action_press(&"move_down")
	await physics_frames(3)
	Input.action_release(&"move_down")
	await physics_frames(2)
	check(not player.is_seated(), "§8н.8 the first move gets him up")
	check(player.global_position.z > stand.z + 0.01, "and the step comes at once")
	check(not MetaStore.has_returned(), "control: a clean meta file - a new game")
	check(director.get_allies().is_empty(), "§8н.7 the shelter empty: no three")
	check(director.basement_exit() != null, "its way out by E as ever")
	check(director.hall_due(), "§8н.7 this run goes through the hall")
	director.services.talks.on_exit_asked()
	await RunSteps.room_built(director)
	await RunSteps.past_the_class(director)
	check_eq(director.state, RunDirector.State.HALL, "§8н.7 past the class into the hall")
	check(director.is_mid_run(), "§8н.3 the hall is part of the run")
	check_eq(director.room_info().template, RoomTemplates.LOBBY, "the hall's template")
	var board := _hall_board(director)
	check(board != null, "§8н.7 the hall's board")
	if board == null:
		return true
	# Its empty start (LedBoard.START_EMPTY), then the first line.
	for i in 120:
		if not board.shown.is_empty():
			break
		await physics_frames(1)
	check_eq(board.shown, HallBoard.goal(), "§8н.15б the goal line first")
	# The way on open from the start, the board's line runs as before.
	check(director.hall_open(), "64.1 the way on open before the line has passed")
	var overlay: RunOverlay = _scene.get(&"overlay")
	check(not overlay.hud.visible or overlay.hud.get_room_text() == "Холл" or overlay.hud.get_room_text().contains("Холл"), "§8н.7 «Холл» on the room's line")
	await seconds(board.goal_seconds() + 0.6)
	check(board.passes >= 1, "control: the line passed once")
	check(director.hall_open(), "the way on open after it too")
	check_eq(board.shown, HallBoard.goal(), "§8н.15б the goal line again, nothing else")
	RunSteps.answer_finds(director)
	for door in (_scene.get(&"arena") as Arena).get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			break
	await RunSteps.room_built(director)
	check_eq(director.state, RunDirector.State.FIGHT, "§8н.7 from the hall into room 1")
	check_eq(director.run.room, 1, "room 1")
	return true


## A new game, the hall's board at its own speed (led/hall_speed 5): from the class's last door to the hall's way on
## open, and from the hall's start, in game seconds - it does not wait the board's line.
func test_the_hall_s_way_on_open_at_once_64() -> bool:
	var director := await _main(true, false)
	var step := 1.0 / float(Engine.physics_ticks_per_second)
	var since_out := 0.0
	director.services.talks.on_exit_asked()
	await RunSteps.room_built(director)
	director.services.lessons.skip()
	while director.state != RunDirector.State.HALL and since_out < 5.0:
		await physics_frames(1)
		since_out += step
	check_eq(director.state, RunDirector.State.HALL, "control: out of the class into the hall")
	var in_hall := 0.0
	while not director.hall_open() and in_hall < 20.0:
		await physics_frames(1)
		in_hall += step
	var board := _hall_board(director)
	print("test_story 64.1: out of the class -> the hall %.2f s, the hall -> its way on open %.2f s (the board's line %.2f s)" % [since_out, in_hall, board.goal_seconds() if board != null else -1.0])
	check(director.hall_open(), "64.1 the hall's way on opens")
	check(in_hall <= 0.1, "64.1 the hall's way on open as the hall starts: %.2f s after it (the board's line %.2f s)" % [in_hall, board.goal_seconds() if board != null else -1.0])
	return true


func test_a_death_noise_then_the_three_and_the_summary() -> bool:
	var director := await _main(true)
	director.services.talks.on_exit_asked()
	await RunSteps.room_built(director)
	await RunSteps.past_the_class(director)
	# Straight to the fight: the hall's way on at once.
	director.services.talks.open_hall()
	for door in (_scene.get(&"arena") as Arena).get_doors():
		door.entered.emit(Door.KIND_NEXT)
		break
	await RunSteps.room_built(director)
	check_eq(director.state, RunDirector.State.FIGHT, "control: room 1")
	director.add_scrap(5)
	var player: Player = _scene.get(&"player")
	player.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	check_eq(director.state, RunDirector.State.DEAD, "control: dead")
	var story := StoryDirector.of(tree)
	check(story.noise.is_playing(), "§8н.8 the noise of static")
	await seconds(DeathNoise.NOISE_SEC + 0.3)
	check_eq(_restarts.size(), 1, "§8н.8 then back to the shelter (a new run)")
	check_eq(MetaStore.story_returns(), 1, "§8н.9 a return counted")
	var summary := StoryDirector.pending_summary
	check_eq(summary.rooms_done if summary != null else -1, 0, "R-85 a death in room 1: 0 rooms done")
	check_eq(summary.scrap if summary != null else -1, 5, "the run's scrap")
	director = await _reload()
	check(director.in_basement(), "§8н.8 the shelter")
	check_eq(director.get_allies().size(), 3, "§8н.9 the three there after the first return")
	check(not director.hall_due(), "§8н.7 no hall after it")
	var plate := StoryDirector.of(tree).plate
	check(plate.is_open(), "§8н.8 the summary over the shelter")
	check_eq(plate.text(), "Ярус 1 · Ячейки · комнат 0 · лом +5 · психоз %d" % roundi(summary.psychosis if summary != null else 0.0), "§8н.8 its line")
	check(not plate.text().to_lower().contains("смерть"), "no word «смерть»")
	# Rules §8яж (A6, changes §8н.8): the run's results under it - it waits for E.
	check(plate.is_held() and not plate.stats_text().is_empty(), "§8яж the results under it")
	await seconds(SummaryPlate.SHOW_SEC + 0.3)
	check(plate.is_open(), "§8яж.4 with them it no longer goes by itself after 6 s")
	Input.action_press(&"interact")
	await frames(2)
	Input.action_release(&"interact")
	await frames(1)
	check(not plate.is_open(), "§8яж.4 E shuts it")
	return true


func test_quitting_mid_run_is_a_return() -> bool:
	var director := await _main(true)
	director.services.talks.on_exit_asked()
	await RunSteps.room_built(director)
	check(director.quit_run(), "control: quit before room 1")
	check_eq(MetaStore.story_returns(), 1, "§8н.9 quitting for the menu is a return")
	check(StoryDirector.pending_summary == null, "R-87 no summary after a quit")
	return true


func test_progress_from_before_counts_as_come_back() -> bool:
	MetaStore.add_scrap(30)
	var director := await _main(true)
	check(MetaStore.has_returned(), "R-88 scrap from before: come back")
	check_eq(director.get_allies().size(), 3, "R-88 the three there")
	check(not director.hall_due(), "R-88 no hall")
	return true


func test_no_story_the_three_from_the_start() -> bool:
	var director := await _main(false)
	check_eq(director.get_allies().size(), 3, "§8н.9 story/intro 0: the three from the first start")
	check(not director.hall_due(), "story/intro 0: no hall")
	return true


## Rules §8н.11: an assembly «after breakthrough N» is a candidate only once the
## breakthroughs reach N; every assembly now 0 - from the start.
func test_an_assembly_after_a_breakthrough() -> bool:
	var layout := RoomForms.make(&"kitchen_v2", false)
	layout.themes.assign(PlaceRooms.passport(&"kitchen_v2").get("themes", []))
	var found := ""
	var index := -1
	for i in layout.places.size():
		var names := Assemblies.candidates(layout, layout.id, i)
		if not names.is_empty():
			found = names[0]
			index = i
			break
	check(found != "", "control: a place with a candidate")
	if found == "":
		return true
	var record := Assemblies.info(found)
	check_eq(int(record.get("after_breakthrough", -1)), 0, "§8н.11 every assembly now: from the start")
	record["after_breakthrough"] = 1
	check(not Assemblies.candidates(layout, layout.id, index).has(found), "§8н.11 after breakthrough 1: not with none")
	MetaStore.set_breakthroughs(1)
	check(Assemblies.candidates(layout, layout.id, index).has(found), "§8н.11 after breakthrough 1: there with one")
	record["after_breakthrough"] = 0
	check_eq(MetaStore.breakthroughs(), 1, "§8н.11 the counter in the save")
	MetaStore.set_breakthroughs(9)
	check_eq(MetaStore.breakthroughs(), MetaStore.BREAKTHROUGHS_MAX, "§8н.11 0-4")
	return true


## §8яг.2: a breakthrough is a pass of the whole game - a victory over a boss is none: the noise, back to the
## shelter with the summary, the counter as it was (a one-tier run with no roof: her win the run's end).
func test_a_victory_over_a_boss_is_no_breakthrough() -> bool:
	var director := await _main(true)
	Tuning.add_modifier(SOURCE, &"run/start_at_boss", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/roof", Tuning.Op.SET, 0.0)
	director.begin(1908)
	await physics_frames(3)
	check_eq(director.room_type(), Tiers.BOSS, "control: the boss's room")
	var started: Array[StringName] = []
	StoryDirector.of(tree).scene_started.connect(func(id: StringName) -> void: started.append(id))
	director.services.bosses.win_tier()
	await seconds(DeathNoise.NOISE_SEC + 0.5)
	check(started.is_empty(), "§8яг.2 no scene after a boss")
	check_eq(MetaStore.breakthroughs(), 0, "§8яг.2 no breakthrough")
	check_eq(_restarts.size(), 1, "back to the shelter")
	check(StoryDirector.pending_summary != null and StoryDirector.pending_summary.victory, "with the run's summary")
	return true


## Rules §8яг.3 with §8н.10, §8н.12: the first pass (F1 «засчитать прохождение»:
## the core's fall without a run) - the scene «Перед делом» (a Cutscene, the
## game's interface gone, the fight standing; held E 1 s skips it), the counter
## 1, back to the shelter; the hero's own toon untouched by his figure in it.
func test_the_first_pass_the_scene_before_the_job() -> bool:
	# The engine's scene (Cutscene, §8н.10-12) plays with the comics off (story/comics 0): it is under test here;
	# its comic «Перед делом» is test_comics26's.
	Tuning.add_modifier(SOURCE, &"story/comics", Tuning.Op.SET, 0.0)
	var director := await _main(true)
	Tuning.add_modifier(SOURCE, &"run/start_at_boss", Tuning.Op.SET, 1.0)
	director.begin(1908)
	await physics_frames(3)
	var started: Array[StringName] = []
	var inks := _hero_inks(_scene.get(&"player") as Node)
	check(not inks.is_empty(), "control: the hero's toon with its ink")
	StoryDirector.of(tree).scene_started.connect(func(id: StringName) -> void: started.append(id))
	StoryDirector.of(tree).count_pass_now()
	await seconds(0.6)
	check_eq(started, [BeforeTheJob.ID] as Array[StringName], "§8яг.3 «Перед делом» on the first pass")
	check_eq(_hero_inks(_scene.get(&"player") as Node), inks, "the hero's own toon and ink untouched by the scene's figure of him")
	var cutscene := StoryDirector.of(tree).cutscene
	check(cutscene != null and cutscene.is_running(), "§8н.10 a Cutscene plays it")
	if cutscene == null:
		return true
	check(get_tree_paused(), "§8н.10 the fight stands")
	check(StoryDirector.of(tree).scene_set.actors.size() == 4, "§8н.12 the three and the hero in the car: %d" % StoryDirector.of(tree).scene_set.actors.size())
	# Held E under a second skips nothing; a second does.
	Input.action_press(&"interact")
	await seconds(0.5)
	Input.action_release(&"interact")
	await seconds(0.2)
	check(cutscene.is_running() and not cutscene.skipped, "§8н.10 held under 1 s: no skip")
	Input.action_press(&"interact")
	await seconds(1.2)
	Input.action_release(&"interact")
	await seconds(0.3)
	check(cutscene.skipped and not cutscene.is_running(), "§8н.10 held 1 s: skipped")
	check_eq(MetaStore.breakthroughs(), 1, "§8яг.1 breakthrough 1")
	check_eq(_restarts.size(), 1, "§8яг.3 then back to the basement")
	return true


## Rules §8н.15б with §8яг.5: in the slice build after the first pass's scene its
## end card «Продолжение следует», then the menu.
func test_the_slice_build_ends_with_its_card() -> bool:
	StoryDirector.slice_build = true
	StoryDirector.menu_scene = ""
	var director := await _main(true)
	Tuning.add_modifier(SOURCE, &"run/start_at_boss", Tuning.Op.SET, 1.0)
	director.begin(1910)
	await physics_frames(3)
	director.core_fell.emit(0, 0, Vector3.ZERO, Vector3.ZERO)
	await seconds(0.6)
	var story := StoryDirector.of(tree)
	Input.action_press(&"interact")
	await seconds(1.2)
	Input.action_release(&"interact")
	await seconds(0.3)
	check(story.end_card != null and story.end_card.is_open(), "§8яг.5 the slice: «Продолжение следует» after the first pass")
	if story.end_card != null:
		check_eq(story.end_card.label.text, "Продолжение следует", "its words")
	check_eq(MetaStore.breakthroughs(), 1, "breakthrough 1")
	check_eq(_restarts.size(), 0, "no shelter after it: the menu")
	StoryDirector.slice_build = OS.has_feature("slice")
	StoryDirector.menu_scene = Scenes.MENU
	return true


func get_tree_paused() -> bool:
	return _scene.get_tree().paused


## The hero's toon materials: [material, its next pass (the ink), its key and ink rim].
static func _hero_inks(player: Node) -> Array:
	var out: Array = []
	if player == null:
		return out
	for mesh: MeshInstance3D in player.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				out.append([toon, toon.next_pass, toon.get_shader_parameter(&"keep_hue"), toon.get_shader_parameter(&"ink_rim")])
	return out
