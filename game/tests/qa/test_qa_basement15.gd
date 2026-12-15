## Acceptance, rules 8з (task 15, D-051; docs/story.md): the basement.
## 1: its own template, not a fighting room - no enemies, hazards, waves or rewards; about
##    16 x 12 m; by the author's concept: the doctor's ambulance in the middle, the car
##    seat and the drip before it; the engineer's bench, generator, batteries and server
##    cabinet to the left; the teacher's desk and chalkboard to the right; the exit a steel
##    door in the north wall, nothing over it.
## 2: warm light from the ambulance, green at the teacher's desk, the rest a cold dusk; no
##    red at all (test_qa_colors::test_the_basement_wears_no_signal); no eye of the
##    Housekeeper, no board, no poster, no hologram.
## 3: the game's start and a new run open in the basement; the hero walks; its door leads
##    to the tier's room 1. «Перед подъёмом»'s buys (§8в.16в: a module 60, health 40, two
##    a run) move into it: a module at the engineer's bench, health at the doctor's seat,
##    a hint «E» by each. The end screen stays; its new run leads to the basement.
##
## The code (game-developer2): run/basement (TierPlan), RoomTemplates.BASEMENT,
## RunDirector.State.BASEMENT and in_basement(), room_info() type basement room 0;
## Door.KIND_NEXT; the places of buying (group basement_stalls; what &"module" / &"hp",
## its labels); the kits basement_clinic, _seat, _bench, _power, _teacher and the
## lamps Lamp_Clinic, Lamp_Desk in layout.decor. Until the code holds `run/basement`,
## PENDING. §8и.5 (D-052, R-83) moves the buys into talking to the engineer and the
## doctor and takes the places away: with game-developer2's talk (class_name
## BasementTalk) the buys at the places are PENDING here - test_qa_trio15 has them.
## §8к (task 16, D-053) makes the room wider (about 14 x 10), lays its corners anew and
## shuts its door till E: with game-developer2's door (its hint «E — выйти» in the code)
## 12 x 9, the places of §8з.1 and the walk into the door are not checked here -
## test_qa_shelter16 has the shelter; up into room 1 goes by E. The teacher's green light
## §8к.6 replaced by his warm lamp (the lead, ea745d4); the cold lamp on the right wall
## stays.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const STALLS := &"basement_stalls"
## §8к.5: game-developer2's heavy door - out by E only.
const DOOR_E := "E — выйти"
const BASEMENT := &"basement"
const IN := {&"run/basement": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100.0, &"wave/spawn_telegraph": 0.0}
## §8в.16в.
const MODULE_PRICE := 60
const HP_PRICE := 40
const HP_GAIN := 25.0
const BUYS := 2


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _meta() -> Script:
	return global_script(&"MetaStore")


func _use_test_meta(scrap: int) -> void:
	var path := qa_meta_path("basement15")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_meta().set(&"path", path)
	if scrap > 0:
		_meta().call(&"add_scrap", scrap)


func _drop_test_meta() -> void:
	var path: String = _meta().get(&"path")
	_meta().set(&"path", "")
	if not path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The middle of the obstacle of kit `kit` (an ObstacleLook kit: "kit:<name>"), or of its
## decor entry; null when the room has none.
static func _kit_at(layout: RoomLayout, kit: String) -> Variant:
	for i in layout.obstacles.size():
		if String(layout.obstacle_kind(i)) == "kit:" + kit:
			return layout.obstacles[i].get_center()
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == "kit" and String(item.get("kit", "")) == kit:
			return item.get("at", Vector2.ZERO)
	return null


func _in_basement() -> bool:
	return bool(director.call(&"in_basement"))


## 1-2 (R-81, b71574d): the template - no fight in it; one door, in the north wall, nothing
## over it; cables on the floor; a cold lamp on the right wall (R-81, kept by §8к.6), no red
## light; none of the house's order built in it. Till §8к's room (DOOR_E): about 12 x 9 m;
## its things where the concept has them (the ambulance in the middle, the seat before it,
## a cart left of it; the bench and the generator to the left; the teacher's desk, the
## board behind it facing the camera, the server cabinet and the tyres at the right wall);
## a warm lamp by the ambulance. The things' places wait for game-developer2's density
## pass (its kit basement_generator).
func test_the_basement_by_the_concept() -> bool:
	await start_main(15001)
	await stage()
	var layout := RoomTemplates.make(BASEMENT, false)
	var half := layout.size * 0.5
	# §8к.3: the wider room lays its corners anew - test_qa_shelter16 checks it; here the
	# old room's size and places only while it stands.
	check(not RoomTemplates.FIGHT_IDS.has(BASEMENT), "§8з.1 not a fighting room")
	check(layout.entry_points.is_empty(), "§8з.1 no enemies' ways in: %s" % [layout.entry_points])
	for key: String in ["panels", "pipes", "gas"]:
		var points: Variant = layout.get(key)
		check(points == null or (points as Array).is_empty(), "§8з.1 no hazards: %s %s" % [key, points])
	check(layout.hatches.is_empty(), "§8з.1 no hatches")
	# The concept's places.
	var clinic: Variant = _kit_at(layout, "basement_clinic")
	var seat: Variant = _kit_at(layout, "basement_seat")
	var trolley: Variant = _kit_at(layout, "basement_trolley")
	var bench: Variant = _kit_at(layout, "basement_bench")
	var generator: Variant = _kit_at(layout, "basement_generator")
	var teacher: Variant = _kit_at(layout, "basement_desk")
	var board: Variant = _kit_at(layout, "basement_board")
	var cabinet: Variant = _kit_at(layout, "basement_cabinet")
	var tyres: Variant = _kit_at(layout, "junk_tyres")
	# Its exit: one door, in the north wall, nothing on the wall over it.
	check_eq(layout.doors.size(), 1, "§8з.1 one way out")
	for door: Vector2 in layout.doors:
		check(layout.inward_normal(door).is_equal_approx(Vector2(0.0, 1.0)), "§8з.1 the door in the north wall: %s" % door)
		for item: Dictionary in layout.decor:
			var at: Variant = item.get("at", null)
			if at is Vector2 and layout.inward_normal(at as Vector2).is_equal_approx(Vector2(0.0, 1.0)):
				check(absf((at as Vector2).x - door.x) > 1.5, "§8з.1 nothing over the door: %s %s at %s" % [item.get("kind", ""), item.get("kit", ""), at])
	# Built: its lamps - a cold one on the right wall (R-81; §8к.6 keeps it), in the old
	# room a warm one by the ambulance; no red light; none of the house's order. The green
	# at the desk §8к.6 replaced (the lead, ea745d4): the teacher's warm lamp.
	arena.build(layout)
	await physics_frames(2)
	var warm := false
	var cold := false
	for node in arena.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light.is_queued_for_deletion() or light.light_energy <= 0.0:
			continue
		var colour := light.light_color
		check(COLORS.signal_of(colour) != COLORS.RED, "§8з.2 no red light: %s %s" % [light.name, colour])
		var local := arena.to_local(light.global_position)
		var at := Vector2(local.x, local.z)
		if colour.r > colour.b and colour.h >= 0.04 and colour.h <= 0.17 and clinic is Vector2 and at.distance_to(clinic) <= 4.0:
			warm = true
		if colour.b >= colour.r and colour.s < 0.35 and at.x >= half.x - 1.5:
			cold = true
	check(cold, "§8з.1 (R-81, §8к.6) a cold lamp on the right wall")
	check(not arena.find_children("FloorCable*", "", true, false).is_empty(), "§8з.1 (R-81) cables on the floor")
	for node in arena.find_children("*", "", true, false):
		if node.is_queued_for_deletion():
			continue
		var name := String(node.name).to_lower()
		check(not name.contains("upravdom_eye"), "§8з.2 no eye of the Housekeeper: %s" % node.name)
		check(not node.is_in_group(&"led_boards"), "§8з.2 no board: %s" % node.name)
		check(not name.begins_with("lightposter") and not name.begins_with("paperposter"), "§8з.2 no poster: %s" % node.name)
		var script := node.get_script() as Script
		check(script == null or script.resource_path != "res://art/hologram.gd", "§8з.2 no hologram: %s" % node.name)
	await finish()
	return true


## 3: the run opens in the basement - no enemy in 5 s, the hero walks; its door up, no
## word over it (§8к.5: from afar - by it only «E — выйти»), through it (by E with §8к's
## door) the tier's room 1.
func test_the_run_opens_in_the_basement_its_door_up() -> bool:
	await start_main(15002, IN)
	await physics_frames(5)
	check(_in_basement(), "§8з.3 the run opens in the basement")
	var info: Dictionary = director.call(&"room_info")
	check_eq(StringName(info.get("type", &"")), BASEMENT, "§8з.3 room_info: the basement")
	check_eq(int(director.run.room), 0, "§8з.3 no room of the tier yet")
	await game_seconds(5.0)
	check(waves.get_enemies().is_empty(), "§8з.1 no enemy in the basement: %d" % waves.get_enemies().size())
	var from := player.global_position
	hold(&"move_right")
	await game_seconds(1.0)
	release(&"move_right")
	# §8к.7 (task 16): in the shelter he walks at hero/shelter_speed (where the code has it).
	var speed := Tuning.f(&"hero/shelter_speed", 0.0) if code_mentions("hero/shelter_speed") else Tuning.f(&"player/speed", 7.0)
	check(player.global_position.distance_to(from) > 0.7 * speed, "§8з.3 (§8к.7) the hero walks in it: %.1f m in 1 s at %.2f m/s" % [player.global_position.distance_to(from), speed])
	var door := _door()
	check(door != null, "§8з.3 its door up")
	if door != null:
		var near := flat_distance(player.global_position, door.get_entry_point()) <= 2.5
		var words := main.find_children("*", "Label3D", true, false).filter(func(l: Node) -> bool: return (l as Label3D).is_visible_in_tree() and not (l as Label3D).text.strip_edges().is_empty() and flat_distance((l as Label3D).global_position, door.global_position) <= 2.0 and not (near and (l as Label3D).text.begins_with(DOOR_E)))
		check(words.is_empty(), "§8з.1 nothing over the door, no word either: %s" % [words.map(func(l: Node) -> String: return (l as Label3D).text)])
	check(await _go_up(), "§8з.3 through it")
	await physics_frames(5)
	check(not _in_basement(), "§8з.3 out of the basement")
	check_eq(int(director.run.room), 1, "§8з.3 the tier's room 1")
	await finish()
	return true


## The basement's door up: §8к.5's is shut till E, its kind set all the same.
func _door() -> Door:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			return door
	return null


## Up into the tier's room 1: through the open door, or with §8к.5's door (DOOR_E in the
## code) by E within its reach. True when room 1 came.
func _go_up() -> bool:
	var door := _door()
	if door == null:
		return false
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while _in_basement() and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return not _in_basement() and int(director.run.room) == 1


func _stall(what: StringName) -> Node3D:
	for node in tree.get_nodes_in_group(STALLS):
		if main.is_ancestor_of(node) and StringName(node.get(&"what")) == what:
			return node
	return null


## The texts of `stall`'s labels (`visible_only`: those shown now).
func _stall_text(stall: Node, visible_only: bool = false) -> String:
	var out := ""
	for label: Node in stall.find_children("*", "Label3D", true, false):
		if visible_only and not (label as Label3D).is_visible_in_tree():
			continue
		out += (label as Label3D).text + " | "
	return out


## The hero by `stall` (within its reach), E pressed.
func _take(stall: Node3D) -> void:
	await _stand_by(stall)
	await tap(&"interact")
	await physics_frames(5)


func _stand_by(stall: Node3D, off: float = 0.8) -> void:
	place_player(stall.global_position + Vector3(0.0, 0.0, off))
	await physics_frames(3)


## 3: the end screen stays; its new run opens in the basement.
func test_a_new_run_from_the_end_screen_opens_in_the_basement() -> bool:
	await start_main(15005, IN)
	await physics_frames(5)
	check(await _go_up(), "control: up into room 1")
	await physics_frames(5)
	player.health.apply_hit(HitInfo.make(player.health.hp + 100.0, HitInfo.KIND_MELEE))
	await game_seconds(3.0)
	var end := int(RunDirector.State.DEAD)
	check_eq(int(director.state), end, "control: the end screen (§8з.3: it stays)")
	# The restart the end screen asks for: caught (it would reload the tree's scene), then
	# played by reload() with this run's knobs - as main.restart() does with the run's.
	catch_restarts()
	await game_seconds(1.0)
	await press_key(KEY_ENTER)
	await physics_frames(3)
	check_eq(restarts.size(), 1, "§8з.3 the end screen's Enter asks for a new run")
	if restarts.is_empty():
		await finish()
		return true
	await reload(restarts[0], IN)
	await physics_frames(10)
	check(_in_basement(), "§8з.3 the end screen's new run opens in the basement")
	check_eq(int(director.run.room), 0, "§8з.3 no room of the tier yet")
	await finish()
	return true


## The game camera's distance to the floor point it looks at (its height over the floor
## along its look): the rig's bounds move it, not this.
func _camera_distance() -> float:
	var camera := tree.root.get_camera_3d()
	var forward := -camera.global_basis.z.normalized()
	if forward.y > -0.05:
		return -1.0
	return (camera.global_position.y - arena.global_position.y) / -forward.y


func _snap() -> void:
	await physics_frames(2)
	var rig: Variant = main.get(&"camera_rig")
	if rig is Object and (rig as Object).has_method(&"snap_to_target"):
		(rig as Object).call(&"snap_to_target")
	await physics_frames(2)


## R-82 (3c0b5d5): in the basement the camera closer than in a fight by
## camera/basement_distance (about 0.7); the hero at its south wall seen, no wall between;
## in room 1 the fighting distance again.
func test_the_camera_closer_in_the_basement() -> bool:
	await start_main(15007, IN)
	await physics_frames(5)
	var share := Tuning.f(&"camera/basement_distance", -1.0)
	check(share >= 0.6 and share <= 0.8, "§8з.1 (R-82) about 0.7 of the fight's distance: %.2f" % share)
	await _snap()
	var near := _camera_distance()
	# The hero at the south wall: the camera sees him, no wall between.
	var half: Vector2 = arena.layout.size * 0.5
	var south: Vector2 = arena.nav.nearest_open(Vector2(0.0, half.y - 0.7))
	place_player(arena.to_global(Vector3(south.x, 0.0, south.y)))
	await _snap()
	# By what the walls draw, not their bodies: the south wall is a low kerb drawn (0.3 m)
	# over a body 3 m high that keeps the hero in - that body hides nothing.
	var camera := tree.root.get_camera_3d()
	var torso := player.global_position + Vector3.UP * 1.2
	var hidden_by := _drawn_wall_between(camera.global_position, torso)
	check(hidden_by.is_empty(), "§8з.1 (R-82) the hero at the south wall seen: a drawn wall between, %s" % hidden_by)
	check(await _go_up(), "control: up into room 1")
	await physics_frames(5)
	await _snap()
	var far := _camera_distance()
	check(near > 0.0 and far > 0.0, "control: the camera's distances %.2f, %.2f" % [near, far])
	if near > 0.0 and far > 0.0:
		check_near(near / far, share, "§8з.1 (R-82) the basement's camera at %.2f of the fight's: %.2f m and %.2f m" % [share, near, far], 0.02)
		check_near(far, Tuning.f(&"camera/distance", -1.0), "§8з.1 (R-82) in room 1 the fighting distance again", 0.3)
	await finish()
	return true


## The name of a drawn wall the segment `from` - `to` passes through (its meshes' boxes), or
## "" when none: 100 points along it.
func _drawn_wall_between(from: Vector3, to: Vector3) -> String:
	var boxes: Array = []
	for wall in arena.find_children("Wall*", "", true, false):
		for m: Node in wall.find_children("*", "MeshInstance3D", true, false):
			var mesh := m as MeshInstance3D
			if mesh.mesh != null and mesh.is_visible_in_tree():
				boxes.append([wall.name, mesh.global_transform * mesh.get_aabb()])
	for i in range(1, 100):
		var point := from.lerp(to, float(i) / 100.0)
		for row: Array in boxes:
			if (row[1] as AABB).has_point(point):
				return String(row[0])
	return ""
