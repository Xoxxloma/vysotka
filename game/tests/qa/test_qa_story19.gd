## Acceptance, rules 8н.7-9, 15а-б (task 19, D-056; 1d44c76, e5bf65e, 81f96e9 R-85..R-88,
## e0adc9d, c8c625e, 2a7219b; the author's tasks/19_menu.md 5): a new game's start and the
## death.
## 7: a new game's first start - the empty basement (the same things and light, none of
##    the three, no talks, no buys); its heavy door - the hall: a template with no fight,
##    about 10 x 8 m, the board on its north wall over the way to room 1 with «ВЫХОДЫ ИЗ
##    ЗДАНИЯ ЗАКРЫТЫ · ЭВАКУАЦИЯ — ЧЕРЕЗ КРЫШУ» - first and over again as one enters
##    (15б), led/hall_speed 5 signs a second, the way on open after one pass of it; the
##    Housekeeper's eye; the camera and the HUD as the shelter's, «Холл». The hall only
##    in a new game's first run; story/hall_always 1 - every run.
## 8: the death - violet noise about 1.5 s, the basement, the hero at the shelter's start;
##    no «вы погибли»; the summary «Ярус 1 · комнат N · лом +N · психоз N» over the shelter
##    about 6 s (R-85: the rooms cleared, the psychosis at the run's end); 15б: no input
##    shuts it in its first second, moving never, E / the punch / Esc after it; the
##    glitches off - the noise a plain fade.
## 9: the three after the first return (story/returns); R-88: a save with progress and no
##    story/returns counts as returned; story/intro 0 - as before 8н.
##
## The code (game-developer, his names of 5 December): MetaStore.story_returns(),
## has_returned(), breakthroughs(); RunDirector.State.HALL, hall_board() (HallBoard: shown,
## passes, goal(), goal_passed), hall_open(), three_in_shelter(), story() (StoryDirector:
## noise - DeathNoise is_playing(), faded_only; plate - SummaryPlate is_open(), text()),
## summary() (rooms_done, psychosis); RoomTemplates.LOBBY. By name only: PENDING till
## `static func story_returns(` is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "static func story_returns("
const META := "res://run/meta_store.gd"
const GOAL := "ВЫХОДЫ ИЗ ЗДАНИЯ ЗАКРЫТЫ · ЭВАКУАЦИЯ — ЧЕРЕЗ КРЫШУ"
## A new game's first start: the story on, the run opening in the shelter.
const NEW_GAME := {&"story/intro": 1.0, &"run/end_screen": 0.0, &"run/basement": 1.0, &"run/structure": 1.0}
const SUMMARY := "^Ярус 1 · комнат (\\d+) · лом \\+(\\d+) · психоз (\\d+)$"
## Rules 8ya-zh (A6): game-developer-3's results on the shelter's plate (his announced name).
const RESULTS_26 := "func stats_text"


func _meta() -> GDScript:
	return load(META) as GDScript


## A clean meta.cfg of this test's own (a new game), or with `scrap` in it.
func _fresh_meta(scrap: int = 0) -> void:
	MetaStore.path = qa_meta_path("story19")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	if scrap > 0:
		MetaStore.add_scrap(scrap)


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	# A run that ended here with no shelter after it leaves its summary for the next
	# scene (StoryDirector.pending_summary, static - game-developer): not past this test.
	if ResourceLoader.exists("res://story/story_director.gd"):
		(load("res://story/story_director.gd") as GDScript).set(&"pending_summary", {})


func _in_basement() -> bool:
	return bool(director.call(&"in_basement"))


func _story() -> Object:
	return director.call(&"story") if director.has_method(&"story") else null


func _plate() -> Object:
	var story := _story()
	return story.get(&"plate") if story != null else null


func _noise() -> Object:
	var story := _story()
	return story.get(&"noise") if story != null else null


func _door_up() -> Door:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			return door
	return null


## Through the shelter's heavy door by E: true when out of the shelter.
func _out_of_the_shelter() -> bool:
	var door := _door_up()
	if door == null:
		return false
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while _in_basement() and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return not _in_basement()


func _in_hall() -> bool:
	return int(director.state) == int(RunDirector.State.get("HALL", -100))


## The allies' figures in the shelter shown now.
func _allies_shown() -> Array:
	var out: Array = []
	for group: StringName in [&"basement_allies", &"allies"]:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node is Node3D and (node as Node3D).is_visible_in_tree():
				out.append(node)
	return out


## 7, 9: a new game - the empty basement: the same things as the shelter with the three
## (its kits), none of them, no talk by E where they sit.
func test_a_new_game_opens_in_the_empty_basement() -> bool:
	if not awaits_text(MARK, "rules 8n.7: the empty basement"):
		return true
	_fresh_meta()
	await start_main(19201, NEW_GAME)
	await physics_frames(5)
	check(_in_basement(), "control: the run opens in the shelter")
	check(not bool(_meta().call(&"has_returned")), "control: a new game - no return")
	# §8н.8 (82c55c8): the first start too - in the doctor's chair, the same in the empty basement.
	await _the_hero_wakes_in_the_doctor_s_chair("at a new game's first start")
	check(not bool(director.call(&"three_in_shelter")), "§8н.7 a new game: none of the three")
	check(_allies_shown().is_empty(), "§8н.7 no figure of the three: %s" % [_allies_shown().map(func(n: Node) -> String: return String(n.name))])
	var kinds := Array(arena.layout.obstacle_kinds).duplicate()
	kinds.sort()
	# E at every talk point: no talk, no buy.
	var places: Array = []
	for node in tree.get_nodes_in_group(&"basement_allies"):
		if main.is_ancestor_of(node) and node.has_method(&"talk_from"):
			places.append(node)
	for place: Node in places:
		place_player(place.call(&"talk_from"))
		await physics_frames(5)
		await tap(&"interact")
		await game_seconds(0.5)
		check(director.call(&"talking_ally") == null, "§8н.7 no talk where %s sits" % place.get(&"who"))
	await _done()
	# The same things with the three there (story/intro 0).
	_fresh_meta()
	var with_three := NEW_GAME.duplicate()
	with_three[&"story/intro"] = 0.0
	await start_main(19201, with_three)
	await physics_frames(5)
	var kinds_three := Array(arena.layout.obstacle_kinds).duplicate()
	kinds_three.sort()
	check_eq(kinds, kinds_three, "§8н.7 the empty basement: the same things")
	check(bool(director.call(&"three_in_shelter")) and not _allies_shown().is_empty(), "control: story/intro 0 - the three there from the first start")
	await _done()
	return true


## 7, 15б: the hall after the empty basement - no fight, about 10 x 8 m, the board north
## over the way on with the goal first and again, 5 signs a second, the way on open after
## one pass; the eye; «Холл»; the way on to room 1.
func test_the_hall_its_board_and_its_way_on() -> bool:
	if not awaits_text(MARK, "rules 8n.7: the hall"):
		return true
	_fresh_meta()
	await start_main(19202, NEW_GAME)
	await physics_frames(5)
	check(await _out_of_the_shelter(), "control: out of the shelter's door")
	check(_in_hall(), "§8н.7 the shelter's door leads into the hall (state %s)" % RunDirector.State.find_key(director.state))
	check_eq(arena.layout.id, StringName((RoomTemplates as Script).get_script_constant_map().get("LOBBY", &"lobby")), "§8н.7 the hall's template")
	var size := arena.layout.size
	check(size.x >= 8.0 and size.x <= 12.0 and size.y >= 6.5 and size.y <= 9.5, "§8н.7 about 10 x 8 m: %s" % size)
	check(" ".join(visible_texts(overlay)).contains("Холл"), "§8н.7 «Холл» on the screen")
	var eye := arena.find_children("*", "", true, false).filter(func(node: Node) -> bool: return String(node.name).to_lower().contains("upravdom_eye") or String(node.get_meta(&"kit", "")) == "upravdom_eye")
	check(not eye.is_empty(), "§8н.7 the Housekeeper's eye in the hall")
	check_near(Tuning.default_of(&"led/hall_speed"), 5.0, "§8н.15б led/hall_speed 5", 0.001)
	var board: Object = director.call(&"hall_board")
	check(board != null, "§8н.7 the hall's board")
	if board == null:
		await _done()
		return true
	check_eq(String(board.call(&"goal")), GOAL, "§8н.7 (e0adc9d) the goal's line")
	# North over the way on.
	var board_at := arena.to_local((board as Node3D).global_position)
	var way := _door_up()
	check(board_at.z <= -size.y * 0.5 + 1.0, "§8н.7 the board on the north wall: z %.2f" % board_at.z)
	if way != null:
		var way_at := arena.to_local(way.global_position)
		check(absf(board_at.x - way_at.x) <= 2.0 and way_at.z <= -size.y * 0.5 + 1.0, "§8н.7 over the way to room 1: the board x %.1f, the way x %.1f" % [board_at.x, way_at.x])
	# The goal first and over again; the way shut till one pass.
	var only_goal := true
	var opened_at := -1.0
	var started := clock.now
	var enemies := 0
	while clock.now - started < 20.0:
		await physics_frames(1)
		var shown := String(board.get(&"shown")).strip_edges()
		if not shown.is_empty() and shown != GOAL and not bool(board.get(&"goal_passed")):
			only_goal = false
		if opened_at < 0.0 and bool(director.call(&"hall_open")):
			opened_at = clock.now - started
		enemies = maxi(enemies, waves.get_enemies().size())
	check(only_goal, "§8н.15б the goal's line first and over again, no other till it passed")
	check(opened_at >= 10.0 and opened_at <= 16.0, "§8н.15б the way on open after one pass (~13 s at 5 signs a second): %.1f s" % opened_at)
	check_eq(enemies, 0, "§8н.7 no fight in the hall")
	# The way on: room 1 of the tier.
	if way != null:
		var moved: bool = await walk_through(Door.KIND_NEXT)
		check(moved and int(director.run.room) == 1 and not _in_hall(), "§8н.7 from the hall - the tier's room 1 (room %d)" % int(director.run.room))
	await _done()
	return true


## 7: the hall only in a new game's first run - after a return the door leads to room 1;
## story/hall_always 1 - the hall every run, its way open at once (one pass a game).
func test_the_hall_only_in_the_first_run() -> bool:
	if not awaits_text(MARK, "rules 8n.7: the hall once"):
		return true
	_fresh_meta()
	_meta().call(&"add_story_return")
	await start_main(19203, NEW_GAME)
	await physics_frames(5)
	check(await _out_of_the_shelter(), "control: out of the shelter's door")
	check(not _in_hall() and int(director.run.room) == 1, "§8н.7 after a return: the door leads to room 1, no hall")
	await _done()
	_fresh_meta()
	_meta().call(&"add_story_return")
	var always := NEW_GAME.duplicate()
	always[&"story/hall_always"] = 1.0
	await start_main(19203, always)
	await physics_frames(5)
	check(await _out_of_the_shelter(), "control: out of the shelter's door")
	check(_in_hall(), "§8н.7 story/hall_always 1: the hall every run")
	await physics_frames(5)
	check(bool(director.call(&"hall_open")), "§8н.15б the goal's pass once a game: the way on open at once the second time")
	await _done()
	return true


## §8н.8 (82c55c8, the author): the hero comes to in the doctor's chair (car_seat_bench) at
## every return and the first start - seated (player.is_seated(), game-developer), his body
## by the chair (Basement.HERO_SEAT); he stays seated with no input; the first move stands
## him up and he walks. Only where the code has is_seated (till then a NOTE).
func _the_hero_wakes_in_the_doctor_s_chair(when: String, stand_up: bool = true) -> void:
	if not player.has_method(&"is_seated"):
		print("NOTE §8н.8 the doctor's chair (%s) - awaits player.is_seated() in the code" % when)
		return
	check(bool(player.call(&"is_seated")), "§8н.8 (82c55c8) %s the hero comes to in the doctor's chair" % when)
	# His body by the chair (Basement.HERO_STAND), his look on its seat (HERO_SEAT).
	var stand: Variant = (Basement as Script).get_script_constant_map().get("HERO_STAND")
	if stand is Vector2:
		var world := arena.to_global(Vector3((stand as Vector2).x, 0.0, (stand as Vector2).y))
		check(flat_distance(player.global_position, world) <= 0.5, "§8н.8 %s by the chair: %.2f m off its standing point" % [when, flat_distance(player.global_position, world)])
	else:
		check(false, "control: Basement.HERO_STAND - the hero's body by the chair: %s" % [stand])
	# Standing up wants time and a move: not under the summary's first second (15б).
	if not stand_up:
		return
	await physics_frames(60)
	check(bool(player.call(&"is_seated")), "§8н.8 %s no input - he stays seated" % when)
	var from := player.global_position
	hold(&"move_right")
	await physics_frames(30)
	release(&"move_right")
	check(not bool(player.call(&"is_seated")), "§8н.8 %s the first move stands him up" % when)
	check(flat_distance(player.global_position, from) > 0.3, "§8н.8 %s and he walks at once: %.2f m in 0.5 s" % [when, flat_distance(player.global_position, from)])
	check(director.call(&"talking_ally") == null, "§8н.8 no talk opens by itself")


## On to the next fight: through the first open door of the way on (the next room's, a
## fight's, a fork's path); false when none.
func _walk_on() -> bool:
	for kind: StringName in [Door.KIND_NEXT, Door.KIND_FIGHT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT]:
		if door_of(kind) != null:
			return await walk_through(kind)
	return false


## After a run's end: the game asks for its scene again (StoryDirector's request_restart -
## the shelter, the summary carried over) - in a test the scene is not the tree's current
## one, so the test builds it again as main.restart() would, with `knobs`. {noise:
## [from, to] (s after the end), asked: s, back: true when the shelter and its summary came}.
func _back_to_the_shelter(knobs: Dictionary, ended: float) -> Dictionary:
	var noise := _noise()
	var out := {"noise": [-1.0, -1.0], "asked": -1.0, "back": false, "end_screen": false}
	while clock.now - ended < 10.0 and restarts.is_empty():
		await physics_frames(1)
		if noise != null and is_instance_valid(noise) and bool(noise.call(&"is_playing")):
			if float(out["noise"][0]) < 0.0:
				out["noise"][0] = clock.now - ended
			out["noise"][1] = clock.now - ended
		if overlay.get(&"end_screen") != null and bool(overlay.end_screen.call(&"is_open")):
			out["end_screen"] = true
	if restarts.is_empty():
		return out
	out["asked"] = clock.now - ended
	await reload(restarts[restarts.size() - 1], knobs)
	catch_restarts()
	var until := clock.now + 5.0
	while clock.now < until and not (_in_basement() and _plate() != null and bool(_plate().call(&"is_open"))):
		await physics_frames(1)
	out["back"] = _in_basement() and _plate() != null and bool(_plate().call(&"is_open"))
	return out


## The hero killed now (his health to 0 by a hit of the room's).
func _kill_the_hero() -> void:
	knob(&"player/hurt_invuln", 0.0)
	var hit := HitInfo.new()
	hit.amount = player.health.hp + 1000.0
	player.health.apply_hit(hit)
	await physics_frames(2)


## 8, R-85, 15б: the death - violet noise about 1.5 s, no end screen, no «погибли»; the
## shelter, the hero at its start; the summary of the cleared rooms and the psychosis at
## the end; not shut by input in its first second, never by moving; E shuts it after;
## a return counted - the three there.
func test_the_death_noise_the_shelter_and_the_summary() -> bool:
	if not awaits_text(MARK, "rules 8n.8: the death"):
		return true
	# The story on (the doctor's chair is its, 82c55c8) with a return in the save: no hall.
	_fresh_meta()
	_meta().call(&"add_story_return")
	var knobs := NEW_GAME.duplicate()
	knobs[&"wave/spawn_telegraph"] = 0.0
	await start_main(19204, knobs)
	no_hit_stop()
	await physics_frames(5)
	check(await _out_of_the_shelter(), "control: out of the shelter")
	var returns := int(_meta().call(&"story_returns"))
	for room in 2:
		await clear_room()
		await _walk_on()
	check_eq(int(director.run.room), 3, "control: in room 3, two cleared")
	drum.call(&"set_psychosis_total", 33.0)
	catch_restarts()
	await _kill_the_hero()
	var got := await _back_to_the_shelter(knobs, clock.now)
	var noise_span: Array = got["noise"]
	print("NOTE §8н.8 the death: the noise %.2f-%.2f s, the shelter asked at %.2f s" % [noise_span[0], noise_span[1], got["asked"]])
	check(float(noise_span[0]) >= 0.0 and float(noise_span[1]) - float(noise_span[0]) >= 1.2 and float(noise_span[1]) - float(noise_span[0]) <= 2.0, "§8н.8 the violet noise about 1.5 s: %.2f s" % (float(noise_span[1]) - float(noise_span[0])))
	check(float(got["asked"]) >= float(noise_span[1]), "§8н.8 the shelter after the noise")
	check(not bool(got["end_screen"]), "§8н.8 no end screen")
	check(bool(got["back"]), "§8н.8 back in the shelter, the summary over it")
	await _the_hero_wakes_in_the_doctor_s_chair("after the death", false)
	var plate := _plate()
	check(plate != null and bool(plate.call(&"is_open")), "§8н.8 the summary over the shelter")
	if plate != null:
		var text := String(plate.call(&"text"))
		var found := RegEx.create_from_string(SUMMARY).search(text)
		check(found != null, "§8н.8 «Ярус 1 · комнат N · лом +N · психоз N»: «%s»" % text)
		if found != null:
			check_eq(int(found.get_string(1)), 2, "§8н.15а (R-85) the rooms cleared: death in the 3rd - 2")
			check_eq(int(found.get_string(3)), 33, "§8н.15а (R-85) the psychosis at the run's end")
		check(not text.to_lower().contains("смерть") and not text.to_lower().contains("погиб"), "§8н.8 no word of death: «%s»" % text)
	var shown := " ".join(visible_texts(main)).to_lower()
	check(not shown.contains("погибли"), "§8н.8 no «вы погибли» on the screen")
	check_eq(int(_meta().call(&"story_returns")), returns + 1, "§8н.9 a return counted")
	check(bool(director.call(&"three_in_shelter")), "§8н.9 after the first return the three are there")
	# 15б: no input in its first second shuts it, moving never; E after it does.
	var opened := clock.now
	await tap(&"punch")
	check(plate != null and bool(plate.call(&"is_open")), "§8н.15б the punch in the summary's first second does not shut it")
	await game_seconds(maxf(1.1 - (clock.now - opened), 0.0))
	hold(&"move_right")
	await game_seconds(1.0)
	release(&"move_right")
	check(plate != null and bool(plate.call(&"is_open")), "§8н.15б moving never shuts it")
	if player.has_method(&"is_seated"):
		check(not bool(player.call(&"is_seated")), "§8н.8 (82c55c8) the move stood him up from the chair")
	await tap(&"interact")
	await physics_frames(3)
	check(plate != null and not bool(plate.call(&"is_open")), "§8н.15б E after its first second shuts it")
	await _done()
	return true


## 8: the summary goes by itself in about 6 s. Rules 8ya-zh.4 (the author's plan 26, A6; changes
## 8n.8): with the run's results under it the plate no longer goes by itself - still open after
## 6 s, «{interact} — дальше» at its bottom, E shuts it (its first second's guard and «moving never
## shuts it» stay: test_the_hero_comes_to_after_a_death). From game-developer-3's results
## (RESULTS_26 in the code) on.
func test_the_summary_goes_by_itself() -> bool:
	if not awaits_text(MARK, "rules 8n.8: the summary's time"):
		return true
	_fresh_meta()
	var knobs := NEW_GAME.duplicate()
	knobs[&"story/intro"] = 0.0
	await start_main(19205, knobs)
	await physics_frames(5)
	check(await _out_of_the_shelter(), "control: out of the shelter")
	catch_restarts()
	await _kill_the_hero()
	var got := await _back_to_the_shelter(knobs, clock.now)
	check(bool(got["back"]), "control: the shelter and its summary")
	var opened := clock.now
	if code_holds(RESULTS_26):
		await game_seconds(7.0)
		var plate := _plate()
		check(plate != null and bool(plate.call(&"is_open")), "§8яж.4 the summary with the results not gone by itself after 6 s")
		var shown := " ".join(visible_texts(main))
		check(shown.contains("— дальше"), "§8яж.4 «{interact} — дальше» at its bottom: «%s»" % shown.right(200))
		await tap(&"interact")
		await physics_frames(3)
		check(plate != null and not bool(plate.call(&"is_open")), "§8яж.4 E shuts it")
		await _done()
		return true
	while _plate() != null and bool(_plate().call(&"is_open")) and clock.now - opened < 10.0:
		await physics_frames(1)
	check_near(clock.now - opened, 6.0, "§8н.8 the summary about 6 s", 0.6)
	await _done()
	return true


## 15б: the glitches off - the death's noise a plain fade.
func test_the_glitches_off_make_the_noise_a_fade() -> bool:
	if not awaits_text(MARK, "rules 8n.15b: the noise off"):
		return true
	var settings := tree.root.get_node_or_null(^"Settings")
	var path := "user://qa_settings_story19_%d.cfg" % OS.get_process_id()
	settings.set(&"path", path)
	settings.call(&"reload")
	settings.call(&"set_glitches", (settings.get_script() as GDScript).get_script_constant_map().get("GLITCH_OFF"))
	_fresh_meta()
	var knobs := NEW_GAME.duplicate()
	knobs[&"story/intro"] = 0.0
	await start_main(19206, knobs)
	await physics_frames(5)
	check(await _out_of_the_shelter(), "control: out of the shelter")
	await _kill_the_hero()
	await physics_frames(10)
	var noise := _noise()
	check(noise != null and bool(noise.get(&"faded_only")), "§8н.15б the glitches off: the death a plain fade")
	await _done()
	settings.set(&"path", "")
	settings.call(&"reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true


## 9 (R-88): a save from before 8н (scrap, no story/returns) counts as returned - the three
## there, no hall; story/intro 0 - as before 8н with a clean save.
func test_an_old_save_and_story_intro_0() -> bool:
	if not awaits_text(MARK, "rules 8n.9: R-88"):
		return true
	_fresh_meta(50)
	await start_main(19207, NEW_GAME)
	await physics_frames(5)
	check(bool(_meta().call(&"has_returned")), "§8н.15а (R-88) scrap and no story/returns: returned")
	check(bool(director.call(&"three_in_shelter")), "§8н.15а (R-88) the three there")
	check(await _out_of_the_shelter(), "control: out of the shelter")
	check(not _in_hall() and int(director.run.room) == 1, "§8н.15а (R-88) no hall")
	await _done()
	_fresh_meta()
	var before := NEW_GAME.duplicate()
	before[&"story/intro"] = 0.0
	await start_main(19208, before)
	await physics_frames(5)
	check(bool(director.call(&"three_in_shelter")), "§8н.9 story/intro 0: the three from the first start")
	check(await _out_of_the_shelter(), "control: out of the shelter")
	check(not _in_hall() and int(director.run.room) == 1, "§8н.9 story/intro 0: no hall")
	await _done()
	return true
