## Task 31.10, the decrees on the screen (rules §8ям.2-3, 5): the six signs
## (vector lines, the Housekeeper's amber, no red) on a door's sign - a fork's
## way: its stretch's decrees as the path makes it, the one door on: the next
## room's; «Разведка путей» names a room's decree («бой (Уплотнение)»); as one
## begins, the room's boards say its line (DECREE_<ID>_BOARD_<N>) and a plate
## at the top shows its name and rule for 5 s (33.9), then its sign and name by the
## wave counter while the fight lasts - all inside 1600x900; the playtest
## record keeps its id and counters. A test decree stands for each of the six.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const PROBE := preload("res://tests/stubs/decree_probe.gd")
const DECREE_HUD := preload("res://ui/decree_hud.gd")
## A decree's name, sign and amber (§8ям.2-3).
const DECREE_LOOK := preload("res://rooms/decree_look.gd")
const SOURCE := &"test_decree_ui31"
const SCREEN := Vector2i(1600, 900)

var _scene: Node
var _director: RunDirector
var _was_size: Vector2i


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Decree.scripts.clear()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if _was_size != Vector2i.ZERO and tree != null:
		tree.root.size = _was_size
		_was_size = Vector2i.ZERO
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _all_six() -> void:
	for id in Decree.ORDER:
		Decree.scripts[id] = PROBE


func _run(seed: int = 31800) -> void:
	_all_six()
	_knob(&"run/tiers", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)


func test_the_six_signs_amber_no_red() -> bool:
	check_eq(DECREE_LOOK.AMBER, NeonLook.AMBER, "§8ям.2 the Housekeeper's amber")
	check(DECREE_LOOK.AMBER.r > DECREE_LOOK.AMBER.g and DECREE_LOOK.AMBER.g > DECREE_LOOK.AMBER.b and DECREE_LOOK.AMBER.g >= 0.5, "amber, not red: %s" % DECREE_LOOK.AMBER)
	for id in Decree.ORDER:
		var big := DECREE_LOOK.icon(id)
		var small := DECREE_LOOK.icon(id, true)
		check(big != null and big.get_width() == 128, "§8ям.2 %s's sign" % id)
		check(small != null and small.get_width() == 48, "%s's small sign" % id)
		if big == null:
			continue
		# White lines on clear: the colour comes from the amber tint.
		var image := big.get_image()
		if image.is_compressed():
			image.decompress()
		var lit := 0
		var tinted := 0
		for y in range(0, image.get_height(), 2):
			for x in range(0, image.get_width(), 2):
				var pixel := image.get_pixel(x, y)
				if pixel.a > 0.5:
					lit += 1
					if absf(pixel.r - pixel.g) > 0.08 or absf(pixel.g - pixel.b) > 0.08:
						tinted += 1
		check(lit > 120, "%s: its lines drawn (%d)" % [id, lit])
		check_eq(tinted, 0, "%s: white lines, tinted by the game" % id)
	check(DECREE_LOOK.icon(&"") == null and DECREE_LOOK.icon(&"bogus") == null, "none for no decree")
	return true


func test_the_door_sign() -> bool:
	var door := (load("res://rooms/door.tscn") as PackedScene).instantiate() as Door
	add_node(door)
	await physics_frames(1)
	door.open(Door.KIND_STAIRS, "лестница")
	door.set_decrees([Decree.CROWDING, Decree.FLOOD] as Array[StringName])
	await frames(2)
	check_eq(door.get_decrees(), [Decree.CROWDING, Decree.FLOOD] as Array[StringName], "§8ям.2 two decrees behind it")
	# Rules §8б.19 (47.4): painted on the door's sign on the floor (DoorStencil).
	var signs := door.find_children("Decree_*", "MeshInstance3D", true, false)
	check_eq(signs.size(), 2, "their signs")
	for node in signs:
		var plate := node as MeshInstance3D
		var paint := plate.material_override as StandardMaterial3D
		check(plate.is_visible_in_tree(), "%s shown" % plate.name)
		check(paint.albedo_color.r == DECREE_LOOK.AMBER.r and paint.albedo_color.g == DECREE_LOOK.AMBER.g, "%s amber" % plate.name)
		check(paint.albedo_texture != null, "%s its sign" % plate.name)
	door.open(Door.KIND_NEXT, "дальше")
	await frames(1)
	check(door.get_decrees().is_empty(), "opened again: none till told")
	door.set_decrees([Decree.JOG] as Array[StringName])
	door.close()
	await frames(1)
	check(door.get_decrees().is_empty(), "closed: none")
	door.set_scout([Tiers.SKIRMISH, Tiers.FIGHT, Tiers.ELITE], [&"", Decree.CROWDING, &""])
	door.open(Door.KIND_STAIRS, "лестница")
	door.set_scout([Tiers.SKIRMISH, Tiers.FIGHT, Tiers.ELITE], [&"", Decree.CROWDING, &""])
	var words := door.get_scout()
	check_eq(words, "%s · %s (%s) · %s" % [Tiers.title_of(Tiers.SKIRMISH), Tiers.title_of(Tiers.FIGHT), DECREE_LOOK.name_of(Decree.CROWDING), Tiers.title_of(Tiers.ELITE)], "§8ям.2 «стычка · бой (Уплотнение) · элитка»")
	door.set_scout([Tiers.SKIRMISH, Tiers.FIGHT])
	check_eq(door.get_scout(), "%s · %s" % [Tiers.title_of(Tiers.SKIRMISH), Tiers.title_of(Tiers.FIGHT)], "no decrees: as before")
	return true


## The plate for 5 s (33.9; 3 before), then the mark while the fight lasts,
## its sign pulsing its first 2 s (33.9); every decree's plate inside 1600x900
## at the top's middle, under the room's line, its sign 96 px (33.9; 64 before).
func test_the_plate_and_the_mark() -> bool:
	_was_size = tree.root.size
	tree.root.size = SCREEN
	var layer := CanvasLayer.new()
	add_node(layer)
	var hud := Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var plate_hud: Control = DECREE_HUD.new()
	hud.add_child(plate_hud)
	await frames(2)
	check_eq(plate_hud.call(&"plate_text"), "", "nothing before a decree")
	for id in Decree.ORDER:
		plate_hud.call(&"begin", id)
		await frames(2)
		var text: String = plate_hud.call(&"plate_text")
		check(text.contains(DECREE_LOOK.name_of(id)) and text.contains(Decree.rule_of(id)), "§8ям.3 %s: its name and rule on the plate" % id)
		var rect := (plate_hud.call(&"plate") as Control).get_global_rect()
		check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(rect), "%s: the plate inside 1600x900: %s" % [id, rect])
		check(rect.position.y >= 50.0, "%s: under the room's line: %.0f" % [id, rect.position.y])
		check(absf(rect.get_center().x - float(SCREEN.x) * 0.5) <= 2.0, "33.9 %s: the plate at the top's middle: %s" % [id, rect])
		check(rect.size.y >= DECREE_HUD.ICON and DECREE_HUD.ICON >= 96.0, "33.9 %s: the plate larger - its sign %.0f px, the plate %.0f high" % [id, DECREE_HUD.ICON, rect.size.y])
		check_eq(plate_hud.call(&"mark_text"), "", "%s: no mark while the plate shows" % id)
	check_near(DECREE_HUD.PLATE_SEC, 5.0, "33.9 the plate 5 s")
	plate_hud.call(&"begin", Decree.CROWDING)
	await seconds(3.5)
	check(plate_hud.call(&"plate_text") != "", "33.9 the plate still up at 3.5 s")
	await seconds(DECREE_HUD.PLATE_SEC - 3.5 + 0.3)
	check_eq(plate_hud.call(&"plate_text"), "", "§8ям.3 the plate gone after 5 s")
	check_eq(plate_hud.call(&"mark_text"), DECREE_LOOK.name_of(Decree.CROWDING), "its sign and name by the wave counter")
	# 33.9: its sign pulses its first 2 s - larger than itself some of them - then still.
	check(bool(plate_hud.call(&"mark_pulsing")), "33.9 the mark's sign pulsing as it first shows")
	var mark_sign := (plate_hud.call(&"mark") as Control).get_child(0) as Control
	var most := 1.0
	for i in 30:
		await frames(2)
		most = maxf(most, mark_sign.scale.x)
	check(most >= 1.3, "33.9 the sign swells as it pulses: x%.2f at most" % most)
	await seconds(DECREE_HUD.MARK_PULSE_SEC)
	check(not bool(plate_hud.call(&"mark_pulsing")), "33.9 still after 2 s")
	check_near(mark_sign.scale.x, 1.0, "its own size after the pulse", 0.01)
	var mark := (plate_hud.call(&"mark") as Control).get_global_rect()
	check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(mark), "the mark inside the screen: %s" % mark)
	plate_hud.call(&"set_fighting", false)
	check_eq(plate_hud.call(&"mark_text"), "", "the fight over: no mark")
	plate_hud.call(&"set_fighting", true)
	plate_hud.call(&"end")
	check_eq(plate_hud.call(&"mark_text"), "", "the decree ended: nothing")
	return true


## In the game: forced in a fight - the room's boards say its line, the
## overlay's plate shows it; the room cleared - no mark; the record keeps it.
func test_in_the_game() -> bool:
	await _run()
	var room := 0
	for index in _director.plan().size():
		if room == 0 and Decree.fits(_director.plan().type_of(index + 1)) and index > 0:
			room = index + 1
	_knob(&"decree/force", float(Decree.ORDER.find(Decree.CROWDING) + 1))
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)
	check_eq(_director.decree_id(), Decree.CROWDING, "control: the crowding forced")
	var lines: Array[String] = []
	for key in Decree.board_keys(Decree.CROWDING):
		lines.append(Strings.of(key))
	var said := 0
	var boards := 0
	for board in _scene.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and (_scene.get(&"arena") as Node).is_ancestor_of(board):
			boards += 1
			if lines.has((board as LedBoard).reaction_waiting()):
				said += 1
	if boards > 0:
		check_eq(said, boards, "§8ям.3 the room's boards say one of its lines (%d boards)" % boards)
	var overlay: RunOverlay = _scene.get(&"overlay")
	check(overlay.decree_hud != null, "the overlay's decree plate")
	check(String(overlay.decree_hud.call(&"plate_text")).contains(DECREE_LOOK.name_of(Decree.CROWDING)), "§8ям.3 its plate as it begins")
	var run_log: RunLog = _scene.get(&"run_log")
	var record: Dictionary = run_log.room_record(false)
	check_eq(record.get("decree", "-"), "crowding", "§8ям.5 the record's decree")
	check_eq((record.get("decree_stats", {}) as Dictionary).get("begun", -1.0), 1.0, "its counters")
	# QA's find on 3181178: the playtest file's room keeps them (tools/decree_report.py).
	var exported := PlaytestExport.room_summary(record)
	check_eq(exported.get("decree", "-"), "crowding", "§8ям.5 the playtest file's decree")
	check_eq((exported.get("decree_stats", {}) as Dictionary).get("begun", -1.0), 1.0, "and its counters")
	_director.call(&"end_room")
	await frames(2)
	check_eq(overlay.decree_hud.call(&"mark_text"), "", "the room cleared: no mark")
	Tuning.remove_modifiers(SOURCE)
	_all_six()
	_director.start_room()
	await physics_frames(3)
	var plain: Dictionary = run_log.room_record(false)
	check_eq(plain.get("decree", "-"), "", "a room with none: \"\"")
	check_eq(plain.get("decree_stats", {"x": 1}), {}, "no counters")
	return true


## The doors: the one door on - the next room's decree; a fork's - its stretch's.
func test_the_doors_say_what_is_behind() -> bool:
	await _run(31801)
	_knob(&"decree/enabled", 1.0)
	var tier: TierPlan = _director.plan()
	tier.lay_decrees(31801, _director.run.path)
	var forks := tier.forks()
	var fork := forks[0] if not forks.is_empty() else 0
	check(fork > 0, "control: a fork")
	# A room with one door on: its next room's decree.
	var before := 0
	for index in tier.size():
		if before == 0 and index + 1 < fork and Decree.fits(tier.type_of(index + 2)):
			before = index + 1
	if before > 0:
		tier.rooms[before]["decree"] = Decree.CROWDING
		_director.run.room = before
		_director.start_room()
		await physics_frames(2)
		_director.call(&"end_room")
		await physics_frames(2)
		var shown: Array[StringName] = []
		for door in (_scene.get(&"arena") as Arena).get_doors():
			shown.append_array(door.get_decrees())
		check(shown.has(Decree.CROWDING), "§8ям.2 the one door on: the next room's decree (%s)" % [shown])
	# The fork: each way's door its stretch's decrees, as the director says.
	_director.run.room = fork
	_director.start_room()
	await physics_frames(2)
	_director.call(&"end_room")
	await physics_frames(2)
	var doors := (_scene.get(&"arena") as Arena).get_doors()
	var paths := 0
	for door in doors:
		if not door.is_path():
			continue
		paths += 1
		check_eq(door.get_decrees(), _director.door_decrees(door.kind), "§8ям.2 the %s door: its stretch's decrees" % door.kind)
		if door.kind == Tiers.VENT:
			check(door.get_decrees().is_empty(), "§8ям.1 the vents' door: none")
	check(paths >= 2, "control: the fork's ways: %d" % paths)
	return true


## The lead on the GIFs of «Капремонт»: the decree's plate first - a first
## hint's card up as it begins goes away for its 3 s and comes after; in no
## frame do the two lie on each other.
func test_the_plate_before_a_hint() -> bool:
	await _run(31802)
	Settings.set_hints(true)
	FirstHints.reset_seen()
	var hints := _scene.find_child("FirstHints", true, false) as FirstHints
	check(hints != null, "control: the game's first hints")
	if hints == null:
		return true
	var room := 0
	for index in _director.plan().size():
		if room == 0 and Decree.fits(_director.plan().type_of(index + 1)) and index > 0:
			room = index + 1
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)
	check(hints.notice(FirstHints.MISFIRE), "control: a hint met")
	await frames(3)
	check_eq(hints.current, FirstHints.MISFIRE, "control: its card up")
	var overlay: RunOverlay = _scene.get(&"overlay")
	_knob(&"decree/force", float(Decree.ORDER.find(Decree.CROWDING) + 1))
	await frames(2)
	check(String(overlay.decree_hud.call(&"plate_text")) != "", "control: the plate up")
	var overlaps := 0
	var hidden := true
	for i in 200:
		await frames(1)
		var plate := overlay.decree_hud.call(&"plate") as Control
		if hints.card.visible and plate.visible and hints.card.get_global_rect().intersects(plate.get_global_rect()):
			overlaps += 1
		if plate.visible and hints.card.visible:
			hidden = false
	check_eq(overlaps, 0, "§8ям.3 the plate and the card never on each other")
	check(hidden, "the card away while the plate is up")
	# The plate PLATE_SEC (5 s since 33.9) - the 200 frames above a part of it.
	await seconds(DECREE_HUD.PLATE_SEC - 2.0)
	check_eq(hints.current, FirstHints.MISFIRE, "the card again after the plate, whole")
	Settings.set_hints(true)
	return true


## Task 31.10b (the critic: the rule is on the plate 3 s only): the pause in a
## room with a decree shows its sign, name and rule in amber, in 1600x900; in a
## room with none, nothing of it.
func test_the_pause_shows_the_decree_rule() -> bool:
	_was_size = tree.root.size
	tree.root.size = SCREEN
	await _run()
	var room := 0
	for index in _director.plan().size():
		if room == 0 and Decree.fits(_director.plan().type_of(index + 1)) and index > 0:
			room = index + 1
	_knob(&"decree/force", float(Decree.ORDER.find(Decree.CROWDING) + 1))
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)
	check_eq(_director.decree_id(), Decree.CROWDING, "control: the crowding forced")
	var pause := _scene.get_node(^"PauseOverlay") as PauseOverlay
	pause.set_paused(true)
	await frames(2)
	var text := pause.get_decree_text()
	check(text.contains(DECREE_LOOK.name_of(Decree.CROWDING)), "31.10b the pause: the decree's name (%s)" % text)
	check(text.contains(Decree.rule_of(Decree.CROWDING)), "31.10b the pause: its rule DECREE_CROWDING_RULE (%s)" % text)
	var panel := pause.find_child("Decree", true, false) as Control
	check(panel != null and panel.is_visible_in_tree(), "31.10b its panel shown")
	if panel != null:
		var icon := panel.find_child("Icon", true, false) as TextureRect
		check(icon != null and icon.texture != null, "31.10b its sign")
		for node_name in ["Name", "Rule"]:
			var label := panel.find_child(node_name, true, false) as Label
			check(label != null and label.get_theme_color(&"font_color").is_equal_approx(DECREE_LOOK.AMBER), "31.10b its %s in amber" % node_name)
		var screen := Rect2(Vector2.ZERO, Vector2(SCREEN))
		check(screen.encloses(panel.get_global_rect()), "31.10b it fits 1600x900: %s" % panel.get_global_rect())
	var menu := pause.find_child("Menu", true, false) as Control
	check(menu != null and Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(menu.get_global_rect()), "31.10b the menu with it fits 1600x900: %s" % (menu.get_global_rect() if menu != null else Rect2()))
	pause.set_paused(false)
	await frames(1)
	# A room with none.
	Tuning.remove_modifiers(SOURCE)
	_knob(&"run/tiers", 1.0)
	_knob(&"decree/enabled", 0.0)
	_director.start_room()
	await physics_frames(3)
	check_eq(_director.decree_id(), &"", "control: a room with none")
	pause.set_paused(true)
	await frames(2)
	check_eq(pause.get_decree_text(), "", "31.10b no decree: none in the pause")
	if panel != null:
		check(not panel.is_visible_in_tree(), "31.10b its panel hidden")
	pause.set_paused(false)
	return true
