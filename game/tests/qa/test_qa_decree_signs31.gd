## Acceptance, rules 8yam.2, 8yam.3, 8yam.5 (task 31, the decrees; game-developer-3's 3181178):
## 8yam.2 - at the fork, the door of a path shows its decree's sign (a vector, lines of one width, the
##   house manager's amber); «Разведка путей» names it by its room: «стычка · бой (Очередь) · элитка».
## 8yam.3 - as the hero comes in: a board's line in the house manager's voice (DECREE_<ID>_BOARD_<N>) and a
##   plate at the top of the screen for 3 s - its name and its rule in one line; while the fight goes on its
##   sign and name by the wave counter. Amber - no red.
## 8yam.5 - the playtest's record: the room's `decree` (its id or empty) and the decree's counters - in the
##   playtest record (playtest_*.json, PlaytestExport.summary of the run's log), which tools/decree_report.py
##   reads.
## The decrees' own scripts stood in by a stub (Decree.scripts: no decree written yet when this was);
## decree/enabled 1 or decree/force where a test says.
## By game-developer-3's names (strings where the code may not hold them): Door.get_decrees(), get_scout(); its
## signs Decree_<id>; RunOverlay.decree_hud's plate_text(), mark_text(), plate(), mark(); LedBoard.reaction_waiting();
## RunDirector.decree_id().
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const ALL: Array[StringName] = [&"capital", &"crowding", &"queue", &"flood", &"roulette", &"jog"]
const PLATE_SEC := 3.0
## Task 33.9 (docs/tasks/33_playtest_9dec.md, the author on build task-31: «постановление заметнее»): the plate
## 5 s, bigger (its sign 96 px, its name in the title's font, its rule in the heading's), centred at the top;
## the mark by the wave counter pulsing its first 2 s - the mark's own first 2 s, shown once the plate has gone
## (game-developer-3's reading, put to the lead). By the HUD's mark_pulsing() (the mark shown and pulsing),
## 8yam.3's 3 s plate before it.
const PLATE_SEC_33 := 5.0
const MARK_PULSE_SEC := 2.0
const PLATE_ICON_33 := 96.0
const PER_TIER := 2
const META := "decree_signs31"
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0,
}


func _stubs() -> void:
	var stub := GDScript.new()
	stub.source_code = "extends Decree\n"
	stub.reload()
	for id in ALL:
		Decree.scripts[id] = stub


## 8yam.3 and 5: «Уплотнение» forced (decree/force 2; the queue of before went with 8yap.1) in room 1 - the board's line, the plate 3 s, the mark by the
## wave counter while the fight goes on and none once cleared, no red; the room's record keeps it.
func test_a_decree_announces_itself_and_is_recorded() -> bool:
	_stubs()
	# The tier's plan (run/structure 1): a decree takes an ordinary fighting room of it.
	await start_main(31301, KNOBS.merged({&"decree/force": float(Decree.ORDER.find(&"crowding") + 1), &"run/structure": 1.0}, true))
	no_hit_stop()
	await physics_frames(3)
	var hud: Node = overlay.get(&"decree_hud")
	check(hud != null, "control: the overlay's decree plate")
	# The first room the decree takes (an ordinary fighting one): its first wave - the decree begins with it.
	for step in 5:
		if StringName(director.call(&"decree_id")) != &"":
			break
		await clear_room()
		await physics_frames(8)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
	var until := clock.now + 6.0
	while (hud == null or String(hud.call(&"plate_text")).is_empty()) and clock.now < until:
		await physics_frames(1)
	var began := clock.now
	check_eq(StringName(director.call(&"decree_id")), &"crowding", "control: «Уплотнение» in a fighting room (decree/force 2), room %d" % int(director.run.room))
	var name := ui_text(&"DECREE_CROWDING_NAME")
	var rule := ui_text(&"DECREE_CROWDING_RULE")
	if hud != null:
		var plate := String(hud.call(&"plate_text"))
		check(plate.contains(name) and plate.contains(rule), "§8ям.3 the plate: its name and rule: «%s»" % plate.replace("\n", " / "))
		_no_signal(hud.call(&"plate") as Node, "the plate")
	# The boards' line.
	var lines: Array[String] = []
	for n in range(1, 6):
		var key := "DECREE_CROWDING_BOARD_%d" % n
		if ui_text(StringName(key)) != key:
			lines.append(ui_text(StringName(key)))
	var boards := 0
	var said := 0
	for board in tree.get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and arena.is_ancestor_of(board):
			boards += 1
			# Waiting its turn or shown (the board's reactions in turn - game-developer-3).
			if lines.has(String((board as LedBoard).reaction_waiting())) or lines.has(String(board.get(&"shown"))):
				said += 1
	if boards > 0:
		check(said == boards, "§8ям.3 the room's boards say one of its lines: %d of %d" % [said, boards])
	else:
		print("NOTE §8ям.3 room 1 has no board")
	# 3 s (33.9: 5 s): the plate gone, the mark by the wave counter while the fight goes on.
	var plate_sec := await _plate_33(hud, began)
	await _wait_until(began + plate_sec + 0.3)
	if hud != null:
		check_eq(String(hud.call(&"plate_text")), "", "§8ям.3 the plate gone after %.0f s" % plate_sec)
		check(director.state == RunDirector.State.FIGHT, "control: the fight still on")
		check_eq(String(hud.call(&"mark_text")), name, "§8ям.3 its name by the wave counter while the fight goes on")
		_no_signal(hud.call(&"mark") as Node, "the mark")
	await clear_room()
	await physics_frames(10)
	if hud != null:
		check_eq(String(hud.call(&"mark_text")), "", "§8ям.3 the room cleared: no mark")
	# 8yam.5: the room's record - the run's log and the playtest's.
	var snapshot: Dictionary = (main.get(&"run_log") as RunLog).snapshot()
	var logged: Array = snapshot.get("rooms", [])
	check(not logged.is_empty(), "control: room 1 in the run's log")
	if not logged.is_empty():
		var last: Dictionary = logged[-1]
		check_eq(String(last.get("decree", "-")), "crowding", "§8ям.5 the run's log: the room's decree")
		check(last.get("decree_stats") is Dictionary, "§8ям.5 the run's log: its counters")
	# The playtest record's fields (playtest_export.gd - the lead: game-developer-3 puts them in with «Очередь»).
	var record: Dictionary = PlaytestExport.summary(snapshot)
	var rooms: Array = record.get("rooms", [])
	check(not rooms.is_empty(), "control: room 1 in the playtest record")
	if not rooms.is_empty():
		var room: Dictionary = rooms[-1]
		check_eq(String(room.get("decree", "-")), "crowding", "§8ям.5 the playtest record (playtest_*.json): the room's decree")
		check(room.get("decree_stats") is Dictionary, "§8ям.5 the playtest record: the decree's counters")
	Decree.scripts.clear()
	await finish()
	return true


## 8yam.2: tier 1 walked (the fight's door first) with the decrees laid and «Разведка путей» bought: every
## door's signs in amber, no red; at a fork the decrees of the rooms behind the door taken are its signs, the
## vents' door none; a single door ahead - the next room's; the scouting names them «(Name)»; per_tier met on
## a path off the vents.
## The plate's time: 8yam.3's 3 s; with 33.9 in the game (the HUD's mark_pulsing()) 5 s - its plate bigger,
## still up 3.5 s in (from `began`, the plate's coming), no pulse while it is up; once it has gone the mark
## pulsing (within 1 s), still at 1.5 s, not after 2.3 s.
func _plate_33(hud: Node, began: float) -> float:
	if hud == null or not hud.has_method(&"mark_pulsing"):
		return PLATE_SEC
	await physics_frames(10)
	_check_plate_33(hud)
	await _wait_until(began + PLATE_SEC + 0.5)
	check(not String(hud.call(&"plate_text")).is_empty(), "33.9 the plate still up 3.5 s in (5 s now)")
	check(not bool(hud.call(&"mark_pulsing")), "33.9 no pulse while the plate is up")
	await _wait_until(began + PLATE_SEC_33)
	var until := clock.now + 1.0
	while not bool(hud.call(&"mark_pulsing")) and clock.now < until and not tree.paused:
		await physics_frames(1)
	var from := clock.now
	check(bool(hud.call(&"mark_pulsing")), "33.9 the mark pulsing as it comes after the plate (%.2f s in)" % (from - began))
	await _wait_until(from + MARK_PULSE_SEC - 0.5)
	check(bool(hud.call(&"mark_pulsing")), "33.9 the mark still pulsing 1.5 s into its showing")
	await _wait_until(from + MARK_PULSE_SEC + 0.3)
	check(not bool(hud.call(&"mark_pulsing")), "33.9 the mark still after its first 2 s")
	return PLATE_SEC_33


## Till the game's clock reaches `at` (the HUD's plate kept on).
func _wait_until(at: float) -> void:
	await physics_frames(1)
	while clock.now < at and not tree.paused:
		await physics_frames(1)


## 33.9's plate: its sign at least 96 px, its name in the title's font (UiStyle.FONT_TITLE) over its rule in the
## heading's (FONT_HEADING), its middle at the middle of the screen's width, in its top quarter.
func _check_plate_33(hud: Node) -> void:
	var plate := hud.call(&"plate") as Control
	if plate == null:
		check(false, "control: 33.9 the plate's node")
		return
	var icon_h := 0.0
	var sizes: Array[int] = []
	for node in plate.find_children("*", "", true, false):
		if node is TextureRect and (node as TextureRect).is_visible_in_tree():
			icon_h = maxf(icon_h, (node as TextureRect).size.y)
		if node is Label and (node as Label).is_visible_in_tree() and not (node as Label).text.is_empty():
			sizes.append((node as Label).get_theme_font_size(&"font_size"))
	sizes.sort()
	check(icon_h >= PLATE_ICON_33 - 0.5, "33.9 the plate's sign 96 px: %.0f" % icon_h)
	check(sizes.has(UiStyle.FONT_TITLE) and sizes.has(UiStyle.FONT_HEADING), "33.9 the name in the title's font (%d), the rule in the heading's (%d): %s" % [UiStyle.FONT_TITLE, UiStyle.FONT_HEADING, sizes])
	var rect := plate.get_global_rect()
	var screen := plate.get_viewport_rect().size
	check(absf(rect.get_center().x - screen.x / 2.0) <= screen.x * 0.02 and rect.position.y <= screen.y * 0.25, "33.9 the plate centred at the top: %s on %s" % [rect, screen])


func test_the_doors_show_the_decrees_behind_them() -> bool:
	_stubs()
	MetaStore.path = qa_meta_path(META)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.set_steps(&"scouting", 1)
	await start_main(31302, KNOBS.merged({&"decree/enabled": 1.0, &"run/structure": 1.0, &"meta/perks": 1.0, &"meta/enabled": 1.0}, true))
	no_hit_stop()
	await physics_frames(5)
	var problems: Array[String] = []
	var met: Array[StringName] = []
	var expected: Array[StringName] = []
	var expecting := false
	var forks := 0
	var scouted := 0
	var next_room: Array = []
	for step in 14:
		await physics_frames(3)
		var here := StringName(director.call(&"decree_id"))
		if here != &"":
			met.append(here)
		if not next_room.is_empty():
			if [here] != next_room and not (here == &"" and (next_room[0] as StringName) == &""):
				problems.append("room %d: the single door showed %s, the room has %s" % [int(director.run.room), next_room, here])
			next_room = []
		if expecting:
			expected = expected.filter(func(d: StringName) -> bool: return d != here) if here != &"" and expected.has(here) else expected
		var info: Dictionary = director.room_info()
		if StringName(info.get("type", &"")) in [&"boss", &"rest_boss"]:
			break
		await clear_room()
		await physics_frames(8)
		var open: Array[Door] = []
		for door in arena.get_doors():
			if door.is_open():
				open.append(door)
		for door in open:
			var shown: Array = door.call(&"get_decrees")
			for id: StringName in shown:
				var sign := door.find_child("Decree_%s" % id, true, false)
				if sign == null:
					problems.append("room %d %s door: no sign Decree_%s drawn" % [int(director.run.room), door.kind, id])
				else:
					var tint: Color = (sign as Node3D).get(&"modulate") if (sign as Node3D).get(&"modulate") is Color else Color.WHITE
					if COLORS.signal_of(tint) in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET]:
						problems.append("room %d %s door: its sign in a signal's colour %s" % [int(director.run.room), door.kind, tint])
			if door.kind == Door.KIND_VENT and not shown.is_empty():
				problems.append("room %d: the vents' door shows %s" % [int(director.run.room), shown])
		if open.size() >= 2:
			# A fork: what was expected behind the last one is all met.
			if expecting and not expected.is_empty():
				problems.append("before room %d: the door's signs %s not met behind it" % [int(director.run.room), expected])
			forks += 1
			for door in open:
				var line := String(door.call(&"get_scout"))
				var shown: Array = door.call(&"get_decrees")
				if not line.is_empty():
					scouted += 1
					for id: StringName in shown:
						if not line.contains("(%s)" % Decree.name_of(id)):
							problems.append("room %d %s door: the scouting «%s» without «(%s)»" % [int(director.run.room), door.kind, line, Decree.name_of(id)])
		var take: Door = null
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST, Door.KIND_VENT]:
			for door in open:
				if take == null and door.kind == k:
					take = door
		if take == null:
			break
		var signs: Array = take.call(&"get_decrees")
		if open.size() >= 2:
			expected.assign(signs)
			expecting = true
		else:
			next_room = [signs[0] if not signs.is_empty() else &""]
		if not await walk_through(take.kind):
			break
	check(forks >= 1, "control: a fork met on tier 1")
	check(scouted >= 1, "control: «Разведка путей» bought - a scouting line at a fork")
	check(problems.is_empty(), "§8ям.2 the doors' signs and the scouting: %s" % [problems.slice(0, 10)])
	check_eq(met.size(), PER_TIER, "§8ям.1 per_tier decrees met on tier 1's path off the vents: %s" % [met])
	Decree.scripts.clear()
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	return true


## No red, teal or violet in `root`'s labels and its own tint (8yam.3: amber, no red).
func _no_signal(root: Node, what: String) -> void:
	if root == null:
		check(false, "control: %s's node" % what)
		return
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "Label", true, false))
	for node in nodes:
		var colours: Array[Color] = []
		if node is CanvasItem:
			colours.append((node as CanvasItem).modulate)
			colours.append((node as CanvasItem).self_modulate)
		if node is Label:
			colours.append((node as Label).get_theme_color(&"font_color"))
		for colour in colours:
			if COLORS.signal_of(colour) in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET]:
				check(false, "§8ям.3 %s: no signal colour - %s wears %s" % [what, node.name, colour])
				return
	check(true, "§8ям.3 %s: no red, teal or violet" % what)
