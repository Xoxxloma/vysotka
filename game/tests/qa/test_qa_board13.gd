## Acceptance, rules §8е.1-2, 5-6 (task 13б, D-049) and R-76 (5722f1c): the
## Housekeeper's LED board in the rooms, the old neon gone, the new light.
## 1: an LED board, one line of amber dots running right to left; the line 15-20 cm,
##    the board 1.5-3 m, a black case with a rim; 2-3 characters a second, an empty
##    run between messages; 1-2 boards a room, in the corridors always; at psychosis
##    40+ the line breaks up, violet dots.
## 2: the Housekeeper's notices; the reaction to the hero first in the room's queue, once
##    an entry: «ЗАФИКСИРОВАН ПОСТОРОННИЙ · ЭТАЖ <n> · КОМНАТА <n>».
## 5: each board a coloured pool on the floor, 3-5 m; the room's blue dimmed 30-40 %;
##    the arena's middle by plain lamps.
## 6, 6б (R-76): the notice screens, the CRT corner, the old signs and posters gone;
##    the eye stays in every room; no boards in the net of ducts and the vent chamber,
##    one on the tech floor; no red pool on the floor.
## Art bible §2: at the hero's glitch the room's screens ripple violet for a moment -
## the boards too (game-developer).
## The floor lighter than the characters in every room (R-76): by frames,
## frame_floor13.gd (a rendered run, not this suite).
##
## The code (game-developer): LedBoard (game/art/led_board.gd; nodes LedBoard<n> in
## the group led_boards, its Case, Screen and Pool; shown, queue, columns,
## is_glitching(), level_override; NOTICES, INTRUDER, GROUP), RoomLook.BLUE_DIM,
## CentreLamp<n>. Named by path and group only: the class is not in HEAD yet.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "class_name LedBoard"
const BOARD := "res://art/led_board.gd"
const GROUP := &"led_boards"
const FLATS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t"]
const CORRIDORS: Array[StringName] = [&"corridor_l", &"corridor_kitchen", &"corridor_t"]
const DUCTS: Array[StringName] = [&"vent_ducts", &"vent_box"]
const TECH := &"tech_floor"
## The author's notices (§8е.2), word for word.
const AUTHORS_NOTICES: Array[String] = [
	"ВНИМАНИЕ ЖИЛЬЦАМ · ЛИФТ НЕ РАБОТАЕТ · ГОРЯЧАЯ ВОДА ПО ГРАФИКУ",
	"О ПОСТОРОННИХ СООБЩАЙТЕ УПРАВДОМУ",
	"ТИШИНА ПОСЛЕ 23:00 · БЕРЕГИТЕ ОБЩЕЕ ИМУЩЕСТВО",
]
const INTRUDER_HEAD := "ЗАФИКСИРОВАН ПОСТОРОННИЙ · ЭТАЖ "
## Rules 8р.2 (task 21; game-developer2's line in game/art/led_board.gd): in room 1 of each
## tier the reaction names the attempt - «ПОСТОРОННИЙ · ПОПЫТКА №N», N story/returns + 1.
const INTRUDER_RUN_MARK := "const INTRUDER_RUN := &\"LED_INTRUDER_RUN\""
const RUN_LINE := "ПОСТОРОННИЙ · ПОПЫТКА №%d"
## What R-76 takes out: the kits of the old screens and tube, the decor's kinds.
const GONE_KITS: Array[String] = ["wall_notice", "upravdom_terminal", "wall_neon"]
const GONE_DECOR: Array[String] = ["sign", "poster"]
const GONE_NODES: Array[String] = ["NeonSign", "NeonPoster"]


static func _label(id: StringName, mirrored: bool) -> String:
	return "%s%s" % [id, " mirrored" if mirrored else ""]


func _boards() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(GROUP):
		if node is Node3D and arena.is_ancestor_of(node) and not node.is_queued_for_deletion():
			out.append(node)
	return out


func _build(id: StringName, mirrored: bool) -> RoomLayout:
	var layout := RoomTemplates.make(id, mirrored)
	arena.build(layout)
	await physics_frames(2)
	return layout


static func _screen_of(board: Node) -> MeshInstance3D:
	return board.get_node_or_null(^"Screen") as MeshInstance3D


static func _material_of(board: Node) -> ShaderMaterial:
	var screen := _screen_of(board)
	return screen.material_override as ShaderMaterial if screen != null else null


static func _glitching(board: Node) -> bool:
	if board.has_method(&"is_glitching"):
		return bool(board.call(&"is_glitching"))
	var material := _material_of(board)
	return material != null and float(material.get_shader_parameter(&"glitch")) > 0.5


## 1, 6б (R-76): 1-2 boards in each room of the flats and corridors and in the rest
## room, plain and mirrored; none in the net of ducts and the vent chamber; one on the
## tech floor. In every room no old sign, poster, notice screen or CRT corner, the eye.
func test_the_boards_room_by_room_and_the_old_neon_gone() -> bool:
	if not awaits_text(MARK, "rules 8e.1 (R-76): the boards in the rooms"):
		return true
	await start_main(13401)
	await stage()
	var rooms: Array[StringName] = FLATS.duplicate()
	rooms.append(RoomTemplates.TIER_REST)
	rooms.append_array(DUCTS)
	rooms.append(TECH)
	for id: StringName in rooms:
		for mirrored: bool in [false, true]:
			var label := _label(id, mirrored)
			var layout: RoomLayout = await _build(id, mirrored)
			var count := _boards().size()
			if DUCTS.has(id):
				check_eq(count, 0, "§8е.6б (R-76) %s: no board in the ducts" % label)
			elif id == TECH:
				check_eq(count, 1, "§8е.6б (R-76) %s: one board on the tech floor" % label)
			else:
				check(count >= 1 and count <= 2, "§8е.1 %s: 1-2 boards: %d%s" % [label, count, " (a corridor: always)" if CORRIDORS.has(id) else ""])
			for item: Dictionary in layout.decor:
				var kind := String(item.get("kind", ""))
				check(not GONE_DECOR.has(kind), "§8е.6б (R-76) %s: no old %s: %s" % [label, kind, item.get("text", "")])
				check(not GONE_KITS.has(String(item.get("kit", ""))), "§8е.6 (R-76) %s: no %s" % [label, item.get("kit", "")])
			var eyes := 0
			for node in arena.find_children("*", "", true, false):
				if node.is_queued_for_deletion():
					continue
				var name := String(node.name)
				check(not GONE_NODES.any(func(gone: String) -> bool: return name.begins_with(gone)), "§8е.6б (R-76) %s: no old %s" % [label, name])
				if name.begins_with("Kit"):
					var lower := name.to_lower()
					check(not GONE_KITS.any(func(gone: String) -> bool: return lower.contains(gone)), "§8е.6 (R-76) %s: no %s" % [label, name])
					if lower.contains("upravdom_eye"):
						eyes += 1
			check(eyes >= 1, "§8е.6 (R-67) %s: the Housekeeper's eye in the room" % label)
	await finish()
	return true


## 1, 5: each board of the flats' rooms - its face 1.5-3 m, its line of dots 15-20 cm,
## a black case with a rim round the face, amber; its pool on the floor amber, 3-5 m
## across from its middle, reaching the floor; the author's notices among its texts.
func test_a_board_its_size_its_case_its_pool() -> bool:
	if not awaits_text(MARK, "rules 8e.1, 8e.5: the board and its pool"):
		return true
	await start_main(13402)
	await stage()
	# Rules 8н.13: the notices may be keys of the table of strings - read as the screen
	# shows them (ui_text).
	var notices: Array = ((load(BOARD) as GDScript).get_script_constant_map().get("NOTICES", []) as Array).map(func(value: Variant) -> String: return ui_text(value))
	for text: String in AUTHORS_NOTICES:
		check(notices.has(text), "§8е.2 the author's notice on the boards: %s" % text)
	var seen := 0
	for id: StringName in FLATS:
		await _build(id, false)
		for board: Node3D in _boards():
			seen += 1
			var label := "%s %s" % [id, board.name]
			var screen := _screen_of(board)
			var material := _material_of(board)
			check(screen != null and screen.mesh is QuadMesh and material != null, "control: %s has its screen" % label)
			if screen == null or not screen.mesh is QuadMesh or material == null:
				continue
			var face: Vector2 = (screen.mesh as QuadMesh).size * Vector2(screen.global_basis.x.length(), screen.global_basis.y.length())
			check(face.x >= 1.5 - 0.01 and face.x <= 3.0 + 0.01, "§8е.1 %s: the board 1.5-3 m: %.2f" % [label, face.x])
			var rows := float(material.get_shader_parameter(&"rows"))
			var margin := float(material.get_shader_parameter(&"margin"))
			var line := face.y * (rows - 2.0 * margin) / maxf(rows, 1.0)
			check(line >= 0.15 - 0.001 and line <= 0.20 + 0.001, "§8е.1 %s: the line 15-20 cm: %.3f" % [label, line])
			var case := board.get_node_or_null(^"Case") as MeshInstance3D
			check(case != null and case.mesh is BoxMesh, "control: %s has its case" % label)
			if case != null and case.mesh is BoxMesh:
				var box := (case.mesh as BoxMesh).size
				check(box.x > face.x + 0.02 and box.y > face.y + 0.02, "§8е.1 %s: a rim round the face: case %s, face %s" % [label, box, face])
				var case_material := case.material_override as StandardMaterial3D
				check(case_material != null and case_material.albedo_color.get_luminance() < 0.08, "§8е.1 %s: the case black: %s" % [label, case_material.albedo_color if case_material != null else null])
			var amber: Variant = material.get_shader_parameter(&"amber")
			check(amber is Color and COLORS.signal_of(amber) == &"" and (amber as Color).h >= 0.03 and (amber as Color).h <= 0.15, "§8е.1 %s: the dots amber: %s" % [label, amber])
			var pool := board.get_node_or_null(^"Pool") as SpotLight3D
			check(pool != null and pool.light_energy > 0.0, "§8е.5 %s: a pool of light" % label)
			if pool != null:
				check(COLORS.signal_of(pool.light_color) == &"" and pool.light_color.h >= 0.03 and pool.light_color.h <= 0.15, "§8е.5, §8е.6 %s: the pool amber, no red: %s" % [label, pool.light_color])
				var radius := _pool_radius(pool)
				check(radius >= 3.0 and radius <= 5.0, "§8е.5 %s: the pool on the floor 3-5 m: %.2f" % [label, radius])
	check(seen >= 6, "control: boards seen: %d" % seen)
	await finish()
	return true


## The radius of the pool `light` lays on the arena's floor: the mean, over its cone's
## edge (24 ways round), of how far its edge's floor point lies from its axis's (a way
## past its reach ends where its reach meets the floor). 0 when it does not point down.
func _pool_radius(light: SpotLight3D) -> float:
	var origin := arena.to_local(light.global_position)
	var axis := (arena.global_basis.inverse() * -light.global_basis.z).normalized()
	if axis.y > -0.1 or origin.y <= 0.0:
		return 0.0
	var reach := light.spot_range
	var centre := origin + axis * (origin.y / -axis.y)
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.99 else Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	var angle := deg_to_rad(light.spot_angle)
	var foot := Vector2(origin.x, origin.z)
	var reach_on_floor := sqrt(maxf(reach * reach - origin.y * origin.y, 0.0))
	var sum := 0.0
	for i in 24:
		var phi := TAU * float(i) / 24.0
		var way := axis * cos(angle) + (u * cos(phi) + v * sin(phi)) * sin(angle)
		var at: Vector2
		var t := origin.y / -way.y if way.y < -0.001 else INF
		if t <= reach:
			var hit := origin + way * t
			at = Vector2(hit.x, hit.z)
		else:
			var flat := Vector2(way.x, way.z)
			at = foot + (flat.normalized() if flat.length() > 0.001 else Vector2.ZERO) * reach_on_floor
		sum += at.distance_to(Vector2(centre.x, centre.z))
	return sum / 24.0


## 1: 2-3 characters a second (its running line's columns over the columns of a
## character of its message), and an empty run between two messages (the time from one
## to the next past the time the first takes to cross the board).
func test_the_line_runs_2_to_3_characters_a_second_an_empty_run_between() -> bool:
	if not awaits_text(MARK, "rules 8e.1: the running line"):
		return true
	await start_main(13403)
	await stage()
	await _build(&"corridor_l", false)
	var boards := _boards()
	check(not boards.is_empty(), "control: corridor_l has a board")
	if boards.is_empty():
		await finish()
		return true
	var board := boards[0]
	var material := _material_of(board)
	await game_seconds(1.0)
	var text := String(board.get(&"shown"))
	var cols := float(material.get_shader_parameter(&"message_cols"))
	check(not text.is_empty() and cols > 0.0, "control: a message runs: %s" % text)
	if text.is_empty() or cols <= 0.0:
		await finish()
		return true
	var per_char := cols / float(text.length())
	var from := float(material.get_shader_parameter(&"scroll"))
	var time_from := clock.now
	await game_seconds(2.0)
	if String(board.get(&"shown")) == text:
		var speed := (float(material.get_shader_parameter(&"scroll")) - from) / per_char / (clock.now - time_from)
		check(speed >= 2.0 and speed <= 3.0, "§8е.1 2-3 characters a second: %.2f" % speed)
	# Two messages one after another: the gap past the first's crossing.
	var changes: Array[float] = []
	var crossing := 0.0
	var last := String(board.get(&"shown"))
	var until := clock.now + 90.0
	var speed_cols := 0.0
	var scroll_before := float(material.get_shader_parameter(&"scroll"))
	var time_before := clock.now
	while clock.now < until and changes.size() < 2:
		await physics_frames(1)
		var now := String(board.get(&"shown"))
		var scroll := float(material.get_shader_parameter(&"scroll"))
		if now == last and scroll > scroll_before and clock.now > time_before:
			speed_cols = (scroll - scroll_before) / (clock.now - time_before)
		if now != last:
			changes.append(clock.now)
			if changes.size() == 1:
				# The message beginning now: its time to cross the board.
				crossing = (float(material.get_shader_parameter(&"message_cols")) + float(material.get_shader_parameter(&"cols"))) / maxf(speed_cols, 0.001)
			last = now
		scroll_before = scroll
		time_before = clock.now
	check_eq(changes.size(), 2, "control: two messages began in 90 s")
	if changes.size() == 2:
		check(changes[1] - changes[0] > crossing + 0.3, "§8е.1 an empty run between messages: %.1f s from one to the next, %.1f s to cross" % [changes[1] - changes[0], crossing])
	await finish()
	return true


## 2: the hero comes into a room - its boards' first message the reaction with this
## room's number, once an entry; in the first two rooms of a run that have boards (the
## ducts have none, R-76). §8р.2 (task 21): in room 1 the attempt's line instead.
func test_the_intruder_first_once_an_entry() -> bool:
	if not awaits_text(MARK, "rules 8e.2: the reaction to the hero"):
		return true
	await start_main(13404, {&"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0})
	no_hit_stop()
	var by_attempt := code_holds(INTRUDER_RUN_MARK)
	var entry := 0
	for room in 8:
		await physics_frames(3)
		var boards := _boards()
		if boards.is_empty():
			if not await _next_room():
				break
			continue
		var run: Variant = director.get(&"run")
		var want := ""
		var head := INTRUDER_HEAD
		if run != null:
			want = ui_text((load(BOARD) as GDScript).get_script_constant_map().get("INTRUDER", "")) % [int(run.get(&"level")), int(run.get(&"room"))]
			if by_attempt and int(run.get(&"room")) == 1:
				head = RUN_LINE.get_slice("№", 0)
				want = RUN_LINE % (MetaStore.story_returns() + 1)
		check(want.begins_with(head), "control: the reaction's words: %s" % want)
		var rule := "§8е.2" if head == INTRUDER_HEAD else "§8р.2 (the attempt in room 1)"
		await game_seconds(1.0)
		var counts := {}
		for board: Node3D in boards:
			check_eq(String(board.get(&"shown")), want, "%s room %d, %s: the reaction first" % [rule, entry + 1, board.name])
			counts[board] = 0
		var last := {}
		# 35 s: the reaction (about 26 s) and the next message in - a second reaction would
		# show (the gate's time, game-developer2's measure).
		var until := clock.now + 35.0
		while clock.now < until:
			await physics_frames(5)
			for board: Node3D in boards:
				if not is_instance_valid(board):
					continue
				var shown := String(board.get(&"shown"))
				if shown != String(last.get(board, "")) and shown.begins_with(head):
					counts[board] = int(counts[board]) + 1
				last[board] = shown
		for board: Node3D in counts:
			check_eq(int(counts[board]), 1, "%s room %d: the reaction once an entry (%s)" % [rule, entry + 1, board.name if is_instance_valid(board) else "?"])
		entry += 1
		if entry >= 2 or not await _next_room():
			break
	check(entry >= 2, "control: two rooms with boards entered: %d" % entry)
	await finish()
	return true


## The room cleared, through a door on: false when no way on.
func _next_room() -> bool:
	if director.state == RunDirector.State.FIGHT:
		await clear_room(150.0)
	var kind := &""
	for door_kind: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_FLATS", "KIND_VENT"]:
		var map := (Door as Script).get_script_constant_map()
		if map.has(door_kind) and door_of(map[door_kind]) != null:
			kind = map[door_kind]
			break
	return kind != &"" and await walk_through(kind)


## 1: at psychosis 40+ the line of every board breaks up (violet dots: its glitch's
## colour violet); below 40 none. The psychosis of the loop (preset 7) set.
func test_psychosis_40_breaks_the_line() -> bool:
	if not awaits_text(MARK, "rules 8e.1: the boards at 40+"):
		return true
	for total: float in [30.0, 45.0, 75.0]:
		await start_main(13405, {&"drum/preset": 7.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0})
		await stage()
		await _build(&"corridor_t", false)
		drum.call(&"set_psychosis_total", total)
		var boards := _boards()
		check(not boards.is_empty(), "control: corridor_t has boards")
		await game_seconds(1.0)
		var broken := {}
		for t in 180:
			await physics_frames(1)
			for board: Node3D in boards:
				if _glitching(board):
					broken[board] = int(broken.get(board, 0)) + 1
		for board: Node3D in boards:
			if total < 40.0:
				check_eq(int(broken.get(board, 0)), 0, "§8е.1 psychosis %.0f: %s's line whole" % [total, board.name])
			else:
				check(int(broken.get(board, 0)) > 0, "§8е.1 psychosis %.0f: %s's line breaks up" % [total, board.name])
				var violet: Variant = _material_of(board).get_shader_parameter(&"violet") if _material_of(board) != null else null
				check(violet is Color and COLORS.signal_of(violet) == COLORS.VIOLET, "§8е.1 psychosis %.0f: %s's broken dots violet: %s" % [total, board.name, violet])
		await finish()
	return true


## Art bible §2 (the boards with the screens, game-developer): at the hero's glitch fired
## through F every board in the room breaks up violet for a moment; not before it, not at
## a shot that is no glitch; whole again within 1 s.
func test_the_heros_glitch_ripples_the_boards_for_a_moment() -> bool:
	if not awaits_text(MARK, "art bible §2: the boards at the hero's glitch"):
		return true
	await start_main(13406, {&"drum/mode": 1.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0})
	no_hit_stop()
	await stage()
	await _build(&"corridor_l", false)
	var boards := _boards()
	check(not boards.is_empty(), "control: corridor_l has boards")
	for board: Node3D in boards:
		check(not _glitching(board), "art bible §2: %s whole before the glitch" % board.name)
	var open: Vector2 = arena.nav.nearest_open(Vector2.ZERO)
	place_player(Vector3(open.x, 0.0, open.y))
	aim(Vector3.RIGHT)
	spawn(&"creep", Vector3(open.x + 4.0, 0.0, open.y))
	await physics_frames(2)
	drum.drum.hammer = 4
	await tap(&"drum_fire")
	await physics_frames(2)
	check(not fired.is_empty() and fired[fired.size() - 1].get("outcome", &"") != Drum.OUT_GLITCH, "control: a module shot")
	for board: Node3D in boards:
		check(not _glitching(board), "art bible §2: %s whole at a shot that is no glitch" % board.name)
	drum.advance(drum.cooldown_left() + 0.001)
	drum.drum.load_glitch()
	drum.drum.hammer = Drum.BLACK
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	await physics_frames(2)
	check(not drum.drum.glitch_loaded, "control: the glitch fired")
	for board: Node3D in boards:
		check(_glitching(board), "art bible §2: at the hero's glitch %s breaks up violet" % board.name)
	await game_seconds(1.0)
	for board: Node3D in boards:
		check(is_instance_valid(board) and not _glitching(board), "art bible §2: %s whole again within 1 s (a moment)" % board.name)
	await finish()
	return true


## 5: the room's blue light (its ambient and the moon) 60-70 % of what it was (dimmed
## 30-40 %); the arena's middle lit by plain lamps - not a signal's colour, not tinted,
## their light reaching the floor, each over open floor - in every room.
func test_the_blue_dimmed_the_middle_by_plain_lamps() -> bool:
	if not awaits_text(MARK, "rules 8e.5: the room's light"):
		return true
	await start_main(13407)
	await stage()
	var look := load("res://art/room_look.gd") as GDScript
	var constants := look.get_script_constant_map()
	var ambient_was := float(constants.get("AMBIENT_ENERGY", 0.0))
	var moon_was := float(constants.get("MOON_ENERGY", 0.0))
	# The gutted flat's light (RoomLook.add_lighting): its ambient and its moon (KeyLight).
	var envs := main.find_children("*", "WorldEnvironment", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(not envs.is_empty(), "control: a world environment")
	for env: WorldEnvironment in envs:
		var share := env.environment.ambient_light_energy / maxf(ambient_was, 0.001)
		check(share >= 0.6 - 0.001 and share <= 0.7 + 0.001, "§8е.5 the blue ambient dimmed 30-40 %%: %.2f of it" % share)
	var moons := main.find_children("KeyLight", "DirectionalLight3D", true, false)
	check(not moons.is_empty(), "control: the moon (KeyLight)")
	for moon: DirectionalLight3D in moons:
		var share := moon.light_energy / maxf(moon_was, 0.001)
		check(share >= 0.6 - 0.001 and share <= 0.7 + 0.001, "§8е.5 the moon dimmed 30-40 %%: %.2f of it" % share)
	var rooms: Array[StringName] = FLATS.duplicate()
	rooms.append(RoomTemplates.TIER_REST)
	rooms.append_array(DUCTS)
	rooms.append(TECH)
	for id: StringName in rooms:
		var layout: RoomLayout = await _build(id, false)
		var lamps := arena.find_children("CentreLamp*", "SpotLight3D", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
		check(not lamps.is_empty(), "§8е.5, R-76 %s: plain lamps over the arena's middle" % id)
		for lamp: SpotLight3D in lamps:
			var colour := lamp.light_color
			check(COLORS.signal_of(colour) == &"" and colour.s < 0.2, "§8е.5 %s: %s plain light: %s" % [id, lamp.name, colour])
			var at := arena.to_local(lamp.global_position)
			check(lamp.spot_range > at.y, "§8е.5 %s: %s reaches the floor: %.1f m at %.1f" % [id, lamp.name, lamp.spot_range, at.y])
			var over := Vector2(at.x, at.z)
			check(not layout.obstacles.any(func(rect: Rect2) -> bool: return rect.has_point(over)), "§8е.5 %s: %s over open floor at %s" % [id, lamp.name, over])
	await finish()
	return true
