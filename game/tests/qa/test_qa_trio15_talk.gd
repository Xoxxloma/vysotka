## Acceptance, rules §8и: the talk with the three - E stops the work and turns them to the hero, walking
## away ends the talk, the buys in talking to the engineer and the doctor (their places in test_qa_trio15).
extends "res://tests/qa/qa_trio.gd"

const NAMES: Dictionary[StringName, String] = {&"teacher": "Учитель", &"engineer": "Инженер", &"doctor": "Врач"}
## §8и.3.
const REACH := 1.6
const END_REACH := 2.5
## §8в.16в (the playtest's numbers).
const MODULE_PRICE := 60
const HP_PRICE := 40
const HP_GAIN := 25.0
const BUYS := 2
func _panel() -> Node:
	for node in tree.get_nodes_in_group(&"talk_panel"):
		if main.is_ancestor_of(node):
			return node
	return null


func _talking() -> Variant:
	return director.call(&"talking_ally")


## The visible «… — поговорить» hints in the scene.
func _hints() -> Array[Label3D]:
	var out: Array[Label3D] = []
	for node in main.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.is_visible_in_tree() and label.text.contains("поговорить"):
			out.append(label)
	return out


# --- the room ---------------------------------------------------------------------------

## How far off its working look the hero stood when _stand_by() placed him (degrees).
var _off := 0.0


## The points of open floor (world) within reach of `place`'s talk point - the talk is
## measured from there (a desk may stand between it and the figure) - nearer it than any
## other's, not within 0.6 m of a figure: [point, degrees off the figure's `facing`].
func _spots(place: Node, facing: Vector3) -> Array:
	var out: Array = []
	var figure := figure_of(place)
	var from: Vector3 = ask_place(place, &"talk_from")
	var forward := Vector3(facing.x, 0.0, facing.z).normalized()
	for radius: float in [0.0, 0.4, 0.8, 1.15, 1.4]:
		for i in (1 if radius == 0.0 else 24):
			var angle := TAU * float(i) / 24.0
			var want := from + Vector3(sin(angle), 0.0, cos(angle)) * radius
			var local := _flat_local(want)
			var open: Vector2 = arena.nav.nearest_open(local)
			if open.distance_to(local) > 0.2:
				continue
			var point := arena.to_global(Vector3(open.x, 0.0, open.y))
			if flat_distance(point, from) > REACH - 0.15:
				continue
			var fits := true
			for other: Node in _places().values():
				if figure_of(other) != null and flat_distance(point, figure_of(other).global_position) < 0.6:
					fits = false
				if other != place and flat_distance(point, ask_place(other, &"talk_from")) <= flat_distance(point, from):
					fits = false
			if fits:
				var off := rad_to_deg(forward.angle_to(flat(point - figure.global_position))) if forward.length() > 0.5 else 0.0
				out.append([point, off])
	return out


# --- the drawn skeleton ------------------------------------------------------------------

## How far the drawn line of the hips (left thigh to right) turned between two readings
## of _drawn(), flat, in degrees; -1 when a bone is missing.
static func _turn_of(before: Dictionary, after: Dictionary) -> float:
	for reading: Dictionary in [before, after]:
		if reading.get("LeftUpLeg", Vector3.INF) == Vector3.INF or reading.get("RightUpLeg", Vector3.INF) == Vector3.INF:
			return -1.0
	var line0 := flat((before["RightUpLeg"] as Vector3) - (before["LeftUpLeg"] as Vector3))
	var line1 := flat((after["RightUpLeg"] as Vector3) - (after["LeftUpLeg"] as Vector3))
	return rad_to_deg(line0.angle_to(line1))


## The hero by `place` within reach of its talk point: at the spot `turn`-`most` degrees
## off its working look nearest the middle of the two, else the one most off (its angle
## in _off); false when there is no spot in reach. `look`: the front measured from instead
## of its `facing` (its head) - the engineer's hips.
func _stand_by(place: Node, turn: float = 0.0, most: float = 180.0, look: Vector3 = Vector3.ZERO) -> bool:
	if not ask_place(place, &"talk_from") is Vector3:
		return false
	var facing: Variant = ask_place(place, &"facing") if look == Vector3.ZERO else look
	var spots := _spots(place, facing if facing is Vector3 else Vector3.ZERO)
	if spots.is_empty():
		return false
	var best: Array = []
	var best_miss := INF
	for row: Array in spots:
		var off: float = row[1]
		# Within the angles: nearest their middle; without: nearest the angles.
		var miss := absf(off - (turn + most) * 0.5)
		if off > most:
			miss = 1000.0 + off - most
		elif off < turn:
			miss = 1000.0 + turn - off
		if miss < best_miss:
			best_miss = miss
			best = row
	_off = best[1]
	place_player(best[0])
	await physics_frames(5)
	return true


## The hero on open floor about 5 m from `place`'s figure, 3.5 m or more from all three.
func _stand_far(place: Node) -> void:
	var figure := figure_of(place)
	var away := figure.global_position
	var best := Vector3.INF
	for i in 24:
		var angle := TAU * float(i) / 24.0
		var want := figure.global_position + Vector3(sin(angle), 0.0, cos(angle)) * 5.0
		var open: Vector2 = arena.nav.nearest_open(_flat_local(want))
		var point := arena.to_global(Vector3(open.x, 0.0, open.y))
		var nearest := INF
		for other: Node in _places().values():
			nearest = minf(nearest, flat_distance(point, figure_of(other).global_position))
		if nearest >= 3.5 and (best == Vector3.INF or flat_distance(point, away) < flat_distance(best, away)):
			best = point
	if best != Vector3.INF:
		place_player(best)
	await physics_frames(5)


## The room's path (world points) from the hero to the nearest open floor 3.3 m or more
## from `from`; empty when there is none.
func _way_out(from: Vector3) -> PackedVector3Array:
	var best := PackedVector3Array()
	var best_length := INF
	for i in 24:
		var angle := TAU * float(i) / 24.0
		for radius: float in [3.4, 4.0]:
			var want := from + Vector3(sin(angle), 0.0, cos(angle)) * radius
			var open: Vector2 = arena.nav.nearest_open(_flat_local(want))
			var goal := arena.to_global(Vector3(open.x, 0.0, open.y))
			if flat_distance(goal, from) < 3.3:
				continue
			var path: PackedVector3Array = arena.nav.find_path(player.global_position, goal)
			if path.is_empty():
				continue
			var length := 0.0
			var at := player.global_position
			for point in path:
				length += flat_distance(at, point)
				at = point
			if length < best_length:
				best_length = length
				best = path
	return best


## The move keys held towards `direction` (flat): one, or two for a slant; none for zero.
func _steer(direction: Vector3) -> void:
	var flat_direction := flat(direction).normalized()
	for action: StringName in MOVES:
		var lean: float = (MOVES[action] as Vector3).dot(flat_direction) if flat_direction.length() > 0.5 else 0.0
		if lean > 0.38:
			hold(action)
		else:
			release(action)


## E by the ally the hero stands by; its turn given time; through the dialogue's lines to
## its choice (§8н.14).
func _talk_to() -> void:
	await tap(&"interact")
	await game_seconds(BLEND + 0.4)
	await to_the_choice()


func _use_test_meta(scrap: int) -> void:
	var path := qa_meta_path("trio15")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_meta().set(&"path", path)
	if scrap > 0:
		_meta().call(&"add_scrap", scrap)


func _drop_test_meta() -> void:
	var path: String = _meta().get(&"path")
	_meta().set(&"path", "")
	if not path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _meta() -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == &"MetaStore":
			return load(entry["path"])
	return null


# --- 1-2: the three at their places --------------------------------------------------------

## 3-4: from afar no hint; within reach «E — поговорить» over the ally; on E it stops work
## (a talk clip within ~0.3 s), turns to the hero (its head within 30° of him) - the
## engineer whole, the seated by the body and head with their hips where they were; the
## hint gone; the panel: its name and a line; the hero stands. Esc ends it: back to work.
func test_E_stops_the_work_and_turns_them_to_the_hero() -> bool:
	if not _ready_for("rules 8i.3: the talk"):
		return true
	await _open(16004)
	var places := _places()
	for who in WHO:
		var place: Node = places.get(who)
		if place == null:
			check(false, "control: the %s" % who)
			continue
		var figure := figure_of(place)
		# From afar: no hint.
		await _stand_far(place)
		check(_hints().is_empty(), "§8и.3 no hint from afar (the %s): %s" % [who, _hints().map(func(l: Label3D) -> String: return l.text)])
		# By him, off his working look - the engineer's, off his hips: at work his head strays far from them
		# (in working_device -104..+45 degrees, in picking_up to -162), his hips stay by his front.
		var look := Vector3.ZERO
		if who == &"engineer":
			look = _hips_front(await _drawn(figure, ["LeftUpLeg", "RightUpLeg"]))
		var placed := await _stand_by(place, 55.0, 110.0, look)
		check(placed, "control: a spot by the %s off his look" % who)
		if not placed:
			continue
		var off := _off
		# A turn is seen only from a spot off his look (the teacher's talk point is
		# across his desk, before his eyes: the most off within reach is the side).
		check(off >= 20.0, "control: the hero %.0f° off the %s's working look" % [off, who])
		var hints := _hints()
		check(hints.size() == 1 and hints[0].text.begins_with("E — поговорить"), "§8и.3 «E — поговорить» by the %s: %s" % [who, hints.map(func(l: Label3D) -> String: return l.text)])
		if hints.size() == 1:
			check(flat_distance(hints[0].global_position, figure.global_position) <= 1.0, "§8и.3 the hint over the %s: %.1f m off" % [who, flat_distance(hints[0].global_position, figure.global_position)])
		var work_clips: PackedStringArray = ask_place(place, &"work_clips")
		var talk_clips: PackedStringArray = ask_place(place, &"talk_clips")
		check(talk_clips.size() >= 1 and talk_clips.size() <= 2, "§8и.3 the %s's 1-2 talk clips: %s" % [who, talk_clips])
		var before := await _drawn(figure, ["Hips", "LeftUpLeg", "RightUpLeg"])
		var own := flat(figure.global_basis.z)
		# How far off the hero his look is at work, just before E.
		var look0: Variant = ask_place(place, &"facing")
		var off0 := rad_to_deg((look0 as Vector3).angle_to(flat(player.global_position - figure.global_position))) if look0 is Vector3 else -1.0
		var from := player.global_position
		await tap(&"interact")
		await game_seconds(BLEND + 0.1)
		check(bool(ask_place(place, &"is_talking")), "§8и.3 E: the %s talks" % who)
		check(_talking() == place or _talking() == figure, "§8и.3 the director talks to the %s" % who)
		check(talk_clips.has(String(ask_place(place, &"current_clip"))) and not work_clips.has(String(ask_place(place, &"current_clip"))), "§8и.3 the %s stops work for a talk clip within ~0.3 s: %s" % [who, ask_place(place, &"current_clip")])
		await game_seconds(0.8)
		var facing: Variant = ask_place(place, &"facing")
		var to_hero := flat(player.global_position - figure.global_position)
		var off1 := rad_to_deg((facing as Vector3).angle_to(to_hero)) if facing is Vector3 else 999.0
		check(off1 <= 30.0, "§8и.3 the %s turns to the hero: %.0f° off" % [who, off1])
		# A look that was near him anyway proves no turn: from 35° off at work, the turn closes the gap by 10°
		# or more.
		if off0 >= 35.0:
			check(off0 - off1 >= 10.0, "§8и.3 the %s turned to him: from %.0f° off at work to %.0f°" % [who, off0, off1])
		var after := await _drawn(figure, ["Hips", "LeftUpLeg", "RightUpLeg"])
		if who == &"engineer":
			# Whole: his pelvis turns with him (the drawn line of his hips), whatever turns it - hips against
			# hips: the hero off his hips' front at E, his hips' turn, his hips' front after it (a hero off his head
			# is not as far off his hips). Control: his hips' front by his own front (the figure's +Z) at work.
			var front0 := _hips_front(before)
			var front1 := _hips_front(after)
			check(front0 != Vector3.ZERO and rad_to_deg(front0.angle_to(own)) <= 45.0, "control: the engineer's hips by his front at work: %.0f° off it" % (rad_to_deg(front0.angle_to(own)) if front0 != Vector3.ZERO else -1.0))
			var hips_off := rad_to_deg(front0.angle_to(flat(from - figure.global_position))) if front0 != Vector3.ZERO else -1.0
			var hips_left := rad_to_deg(front1.angle_to(to_hero)) if front1 != Vector3.ZERO else 999.0
			check(hips_off >= 30.0, "control: the hero %.0f° off the engineer's hips at E" % hips_off)
			var turned := _turn_of(before, after)
			check(turned >= hips_off * 0.6 and hips_left <= 25.0, "§8и.3 the engineer turns whole: his hips %.0f° for the hero %.0f° off them, after it %.0f° off" % [turned, hips_off, hips_left])
		else:
			var hips0: Vector3 = before.get("Hips", Vector3.INF)
			var hips1: Vector3 = after.get("Hips", Vector3.INF)
			check(hips0 != Vector3.INF and hips1 != Vector3.INF and hips0.distance_to(hips1) <= 0.06, "§8и.3 the %s does not get up: his hips %.2f m off" % [who, hips0.distance_to(hips1) if hips0 != Vector3.INF and hips1 != Vector3.INF else -1.0])
		check(_hints().is_empty(), "§8и.3 no hint while talking")
		var panel := _panel()
		check(panel != null and bool(panel.call(&"is_shown")), "§8и.3 the panel below")
		if panel != null:
			check_eq(String(panel.call(&"name_text")), NAMES[who], "§8и.4 the panel's name")
			check(not String(panel.call(&"line_text")).strip_edges().is_empty(), "§8и.4 the %s's line: %s" % [who, panel.call(&"line_text")])
		# The hero stands on his own.
		check(not player.control_enabled, "§8и.3 the hero stands while they talk")
		await game_seconds(1.0)
		check(flat_distance(player.global_position, from) <= 0.05, "§8и.3 the hero stays put: %.2f m" % flat_distance(player.global_position, from))
		# Esc: the talk over, back to work.
		await press_key(KEY_ESCAPE)
		await game_seconds(BLEND + 0.4)
		check(not bool(ask_place(place, &"is_talking")) and _talking() == null, "§8и.3 Esc ends the talk with the %s" % who)
		check(work_clips.has(String(ask_place(place, &"current_clip"))), "§8и.3 the %s back at work: %s" % [who, ask_place(place, &"current_clip")])
		check(panel == null or not bool(panel.call(&"is_shown")), "§8и.3 the panel gone")
		check(player.control_enabled, "§8и.3 the hero his own again")
	await finish()
	return true


## Rules §8н.14 (the dialogue's window, «пауза мира»): while the window is open, moving does nothing - he
## stands till Esc, the talk on; past ~2.5 m (only by a teleport now) it still ends, the ally back at work.
func _the_window_holds_him(place: Node, who: StringName, from: Vector3, path: PackedVector3Array) -> void:
	var at := player.global_position
	var until := clock.now + 1.5
	while clock.now < until:
		_steer(path[0] - player.global_position if not path.is_empty() else Vector3.RIGHT)
		await physics_frames(1)
	_steer(Vector3.ZERO)
	check(flat_distance(player.global_position, at) <= 0.05, "§8н.14 the window open: moving does nothing - he stands: %.2f m" % flat_distance(player.global_position, at))
	check(bool(ask_place(place, &"is_talking")), "§8н.14 the talk with the %s goes on" % who)
	# Past ~2.5 m (a teleport): the talk over, the ally back at work.
	place_player(path[path.size() - 1] if not path.is_empty() else from + Vector3.RIGHT * (END_REACH + 1.0))
	await game_seconds(BLEND + 0.4)
	check(flat_distance(player.global_position, from) >= END_REACH + 0.3, "control: put %.1f m off the %s" % [flat_distance(player.global_position, from), who])
	check(_talking() == null and not bool(ask_place(place, &"is_talking")), "§8и.3 past ~2.5 m the talk with the %s ends" % who)
	check((ask_place(place, &"work_clips") as PackedStringArray).has(String(ask_place(place, &"current_clip"))), "§8и.3 the %s back at work" % who)


## 3: the talk goes on within ~2.5 m and ends past it, the ally back at work (with the dialogue's window,
## §8н.14: he stands, the end by a teleport - _the_window_holds_him). At the teacher E ends the talk too
## (meta/perks 0): §8л.5 has E open his notebook, test_qa_perks17.
func test_walking_away_ends_the_talk_and_E_at_the_teacher() -> bool:
	if not _ready_for("rules 8i.3 (R-83): walking away"):
		return true
	legacy_perks = true
	await _open(16005)
	legacy_perks = false
	var places := _places()
	for who in WHO:
		var place: Node = places.get(who)
		if place == null:
			check(false, "control: the %s" % who)
			continue
		var from: Vector3 = ask_place(place, &"talk_from")
		var placed := await _stand_by(place)
		check(placed, "control: by the %s" % who)
		if not placed:
			continue
		# A way out: the room's path to the nearest open floor 3.3 m or more from the talk
		# point (the basement is tight: straight lines run into its things).
		var path := _way_out(from)
		check(not path.is_empty(), "control: a way out from the %s" % who)
		if path.is_empty():
			continue
		await tap(&"interact")
		await game_seconds(BLEND + 0.2)
		check(bool(ask_place(place, &"is_talking")), "control: talking to the %s" % who)
		await _the_window_holds_him(place, who, from, path)
		continue
	# The teacher: E ends the talk, he sells nothing.
	var teacher: Node = places.get(&"teacher")
	if teacher != null and await _stand_by(teacher):
		await tap(&"interact")
		await game_seconds(BLEND + 0.2)
		check(bool(ask_place(teacher, &"is_talking")), "control: talking to the teacher")
		var panel := _panel()
		check(panel != null and String(panel.call(&"offer_text")).strip_edges().is_empty(), "§8и.5 the teacher sells nothing: %s" % (panel.call(&"offer_text") if panel != null else ""))
		# §8н.14: E steps the talk's lines (a line two presses, the hero's answer one); at its end (the choice)
		# E ends the talk.
		var steps := 0
		while steps < 24:
			var dialogue := tree.get_first_node_in_group(&"basement_talk")
			if dialogue == null or not dialogue.has_method(&"at_choice") or bool(dialogue.call(&"at_choice")):
				break
			await tap(&"interact")
			await game_seconds(0.15)
			steps += 1
		await tap(&"interact")
		await game_seconds(BLEND + 0.2)
		check(not bool(ask_place(teacher, &"is_talking")) and _talking() == null, "§8и.3 (R-83) E at the teacher ends the talk")
	await finish()
	return true


# --- 5: the buys --------------------------------------------------------------------------------

## Esc, only while a talk is on (out of a talk Esc is the pause).
func _end_talk() -> void:
	if _talking() != null:
		await press_key(KEY_ESCAPE)
	await game_seconds(BLEND + 0.2)


func _offer() -> String:
	var panel := _panel()
	return String(panel.call(&"offer_text")) if panel != null else ""


## 5: the doctor's health and the engineer's module in talking - their line on the panel, E buys and the
## talk goes on, the line «куплено»; the module's install screen ends the talk; two a run; at one a run the
## other «покупок больше нет»; short of scrap «мало лома» and nothing; no rings of places left.
func test_the_buys_in_talking_to_the_engineer_and_the_doctor() -> bool:
	if not _ready_for("rules 8i.5 (R-83): the buys in talking"):
		return true
	_use_test_meta(200)
	var knobs := IN.merged({&"meta/module_price": float(MODULE_PRICE), &"meta/hp_price": float(HP_PRICE), &"meta/purchases": float(BUYS)}, true)
	await _open(16006, knobs)
	check(tree.get_nodes_in_group(&"basement_stalls").is_empty(), "§8и.5 no rings of the places left")
	var places := _places()
	var doctor: Node = places.get(&"doctor")
	var engineer: Node = places.get(&"engineer")
	if doctor == null or engineer == null:
		check(false, "control: the doctor and the engineer")
		await finish()
		_drop_test_meta()
		return true
	# The doctor: health.
	check(await _stand_by(doctor), "control: by the doctor")
	await _talk_to()
	var offer := _offer()
	check(offer.begins_with("E — купить") and offer.to_lower().contains("здоровье") and offer.contains("+25") and offer.contains(str(HP_PRICE)), "§8и.5 the doctor's «E — купить здоровье +25 · 40 лома»: %s" % offer)
	var most := player.health.max_hp
	await tap(&"interact")
	await physics_frames(5)
	check_near(player.health.max_hp - most, HP_GAIN, "§8и.5 +25 health from the doctor", 0.01)
	check_near(float(_meta().call(&"scrap")), 200.0 - HP_PRICE, "§8и.5 40 scrap for it", 0.01)
	check(bool(ask_place(doctor, &"is_talking")), "§8и.5 (R-83) the talk goes on after the buy")
	check(_offer().contains("куплено"), "§8и.5 the line «куплено»: %s" % _offer())
	most = player.health.max_hp
	await tap(&"interact")
	await physics_frames(5)
	check_near(player.health.max_hp, most, "§8и.5 bought once: no more", 0.01)
	check(_talking() == null, "§8и.5 (4f51ebb) nothing left to buy: E ends the talk, as at the teacher")
	await _end_talk()
	# The engineer: a module; the install screen ends the talk.
	check(await _stand_by(engineer), "control: by the engineer")
	await _talk_to()
	offer = _offer()
	check(offer.begins_with("E — купить") and offer.to_lower().contains("модуль") and offer.contains(str(MODULE_PRICE)), "§8и.5 the engineer's «E — купить модуль · 60 лома»: %s" % offer)
	await tap(&"interact")
	await physics_frames(5)
	check_eq(int(director.state), int(RunDirector.State.INSTALL), "§8и.5 the module's install screen")
	check_near(float(_meta().call(&"scrap")), 200.0 - HP_PRICE - MODULE_PRICE, "§8и.5 60 scrap for it", 0.01)
	check(_talking() == null and not bool(ask_place(engineer, &"is_talking")), "§8и.5 (R-83) the install screen ends the talk")
	var id: StringName = director.call(&"offered_module")
	check(bool(director.call(&"install_carried", id, 1)), "control: installed")
	await physics_frames(5)
	check(_in_basement(), "§8и.5 back in the basement after it")
	await finish()
	# One a run: after the health, the engineer «покупок больше нет».
	_use_test_meta(200)
	await _open(16007, knobs.merged({&"meta/purchases": 1.0}, true))
	places = _places()
	check(await _stand_by(places[&"doctor"]), "control: by the doctor")
	await _talk_to()
	await tap(&"interact")
	await physics_frames(5)
	await _end_talk()
	var left := float(_meta().call(&"scrap"))
	check(await _stand_by(places[&"engineer"]), "control: by the engineer")
	await _talk_to()
	check(_offer().contains("покупок больше нет"), "§8и.5 the engineer «покупок больше нет»: %s" % _offer())
	await tap(&"interact")
	await physics_frames(5)
	check(_in_basement() and is_equal_approx(float(_meta().call(&"scrap")), left), "§8и.5 the buys a run kept: no second")
	check(_talking() == null, "§8и.5 (4f51ebb) «покупок больше нет»: E ends the talk")
	await finish()
	# Short of scrap: «мало лома», nothing.
	_use_test_meta(30)
	await _open(16008, knobs)
	places = _places()
	most = player.health.max_hp
	for who: StringName in [&"doctor", &"engineer"]:
		check(await _stand_by(places[who]), "control: by the %s" % who)
		await _talk_to()
		check(_offer().contains("мало лома"), "§8и.5 the %s «мало лома»: %s" % [who, _offer()])
		await tap(&"interact")
		await physics_frames(5)
		check(_talking() == null, "§8и.5 (4f51ebb) «мало лома»: E at the %s ends the talk" % who)
		await _end_talk()
	check_near(player.health.max_hp, most, "§8и.5 30 scrap buys no health of 40", 0.01)
	check(_in_basement(), "§8и.5 nor a module of 60")
	check_near(float(_meta().call(&"scrap")), 30.0, "§8и.5 nothing spent", 0.01)
	await finish()
	_drop_test_meta()
	return true


# --- 7: the figures' key -----------------------------------------------------------------------
