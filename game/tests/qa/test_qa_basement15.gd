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
## Door.KIND_NEXT «НАВЕРХ»; BasementStall (group basement_stalls; what &"module" / &"hp",
## REACH, its label); the kits basement_clinic, _seat, _bench, _power, _teacher and the
## lamps Lamp_Clinic, Lamp_Desk in layout.decor. Until the code holds `run/basement`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "run/basement"
const STALLS := &"basement_stalls"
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


static func _kit_at(layout: RoomLayout, kit: String) -> Variant:
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == "kit" and String(item.get("kit", "")) == kit:
			return item.get("at", Vector2.ZERO)
	return null


func _in_basement() -> bool:
	return bool(director.call(&"in_basement"))


## 1-2: the template - its size; no fight in it; its things where the concept has them;
## its lamps warm and green, none red; one door, in the north wall, nothing over it; none
## of the house's order (the eye, the boards, the posters, the holograms) built in it.
func test_the_basement_by_the_concept() -> bool:
	if not awaits(MARK, "rules 8z.1-2: the basement"):
		return true
	await start_main(15001)
	await stage()
	var layout := RoomTemplates.make(BASEMENT, false)
	check(layout.size.x >= 14.0 and layout.size.x <= 18.0 and layout.size.y >= 10.0 and layout.size.y <= 14.0, "§8з.1 about 16 x 12 m: %s" % layout.size)
	check(not RoomTemplates.FIGHT_IDS.has(BASEMENT), "§8з.1 not a fighting room")
	check(layout.entry_points.is_empty(), "§8з.1 no enemies' ways in: %s" % [layout.entry_points])
	for key: String in ["panels", "pipes", "gas"]:
		var points: Variant = layout.get(key)
		check(points == null or (points as Array).is_empty(), "§8з.1 no hazards: %s %s" % [key, points])
	check(layout.hatches.is_empty(), "§8з.1 no hatches")
	# The concept's places.
	var clinic: Variant = _kit_at(layout, "basement_clinic")
	var seat: Variant = _kit_at(layout, "basement_seat")
	var bench: Variant = _kit_at(layout, "basement_bench")
	var power: Variant = _kit_at(layout, "basement_power")
	var teacher: Variant = _kit_at(layout, "basement_teacher")
	check(clinic is Vector2 and absf((clinic as Vector2).x) <= 2.5, "§8з.1 the ambulance in the middle: %s" % [clinic])
	check(seat is Vector2 and clinic is Vector2 and (seat as Vector2).y > (clinic as Vector2).y and absf((seat as Vector2).x - (clinic as Vector2).x) <= 3.0, "§8з.1 the seat and the drip before it: %s, the ambulance %s" % [seat, clinic])
	check(bench is Vector2 and (bench as Vector2).x < -2.0, "§8з.1 the engineer's bench to the left: %s" % [bench])
	check(power is Vector2 and (power as Vector2).x < -2.0, "§8з.1 the generator and the server cabinet to the left: %s" % [power])
	check(teacher is Vector2 and (teacher as Vector2).x > 2.0, "§8з.1 the teacher's desk and chalkboard to the right: %s" % [teacher])
	# The lamps: one warm by the ambulance, one green by the desk; none red.
	var warm := false
	var green := false
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) != "lamp":
			continue
		var colour: Color = item.get("color", Color.WHITE)
		check(COLORS.signal_of(colour) != COLORS.RED, "§8з.2 no red lamp: %s" % colour)
		var at: Vector2 = item.get("at", Vector2.INF)
		if colour.r > colour.b and colour.h >= 0.04 and colour.h <= 0.17 and clinic is Vector2 and at.distance_to(clinic) <= 4.0:
			warm = true
		if colour.g > colour.r and colour.g > colour.b and teacher is Vector2 and at.distance_to(teacher) <= 3.0:
			green = true
	check(warm, "§8з.2 a warm light from the ambulance")
	check(green, "§8з.2 a green light at the teacher's desk")
	# Its exit: one door, in the north wall, nothing on the wall over it.
	check_eq(layout.doors.size(), 1, "§8з.1 one way out")
	for door: Vector2 in layout.doors:
		check(layout.inward_normal(door).is_equal_approx(Vector2(0.0, 1.0)), "§8з.1 the door in the north wall: %s" % door)
		for item: Dictionary in layout.decor:
			var at: Variant = item.get("at", null)
			if at is Vector2 and layout.inward_normal(at as Vector2).is_equal_approx(Vector2(0.0, 1.0)):
				check(absf((at as Vector2).x - door.x) > 1.5, "§8з.1 nothing over the door: %s %s at %s" % [item.get("kind", ""), item.get("kit", ""), at])
	# Built: none of the house's order.
	arena.build(layout)
	await physics_frames(2)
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


## 3: the run opens in the basement - no enemy in 5 s, the hero walks; its door «НАВЕРХ»
## open, through it the tier's room 1.
func test_the_run_opens_in_the_basement_its_door_up() -> bool:
	if not awaits(MARK, "rules 8z.3: the run opens in the basement"):
		return true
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
	check(player.global_position.distance_to(from) > 2.0, "§8з.3 the hero walks in it: %.1f m" % player.global_position.distance_to(from))
	var door: Door = door_of(Door.KIND_NEXT)
	check(door != null, "§8з.3 its door up")
	check(await walk_through(Door.KIND_NEXT), "§8з.3 through it")
	await physics_frames(5)
	check(not _in_basement(), "§8з.3 out of the basement")
	check_eq(int(director.run.room), 1, "§8з.3 the tier's room 1")
	await finish()
	return true


func _stall(what: StringName) -> Node3D:
	for node in tree.get_nodes_in_group(STALLS):
		if main.is_ancestor_of(node) and StringName(node.get(&"what")) == what:
			return node
	return null


func _stall_text(stall: Node) -> String:
	var out := ""
	for label: Node in stall.find_children("*", "Label3D", true, false):
		out += (label as Label3D).text + " | "
	return out


## The hero by `stall`, E pressed.
func _take(stall: Node3D) -> void:
	place_player(stall.global_position + (Vector3(0.0, 0.0, 1.0) * 0.8))
	await physics_frames(3)
	await tap(&"interact")
	await physics_frames(5)


## 3: the buys in the basement - a module at the engineer's bench (60), +25 health at the
## doctor's seat (40), each with its price and «E»; two a run, a third refused; short of
## scrap, nothing.
func test_the_buys_at_the_bench_and_the_seat() -> bool:
	if not awaits(MARK, "rules 8z.3: the buys in the basement"):
		return true
	_use_test_meta(200)
	var knobs := IN.duplicate()
	knobs.erase(&"player/max_hp")
	await start_main(15003, knobs)
	await physics_frames(5)
	var bench := _stall(&"module")
	var seat := _stall(&"hp")
	check(bench != null and seat != null, "§8з.3 a place to buy a module and one for health")
	if bench == null or seat == null:
		await finish()
		_drop_test_meta()
		return true
	var layout: RoomLayout = arena.layout
	var at_bench: Variant = _kit_at(layout, "basement_bench")
	var at_seat: Variant = _kit_at(layout, "basement_seat")
	var flat := func(n: Node3D) -> Vector2:
		var local := arena.to_local(n.global_position)
		return Vector2(local.x, local.z)
	check(at_bench is Vector2 and flat.call(bench).distance_to(at_bench) <= 3.0, "§8з.3 the module at the engineer's bench: %s, the bench %s" % [flat.call(bench), at_bench])
	check(at_seat is Vector2 and flat.call(seat).distance_to(at_seat) <= 3.0, "§8з.3 health at the doctor's seat: %s, the seat %s" % [flat.call(seat), at_seat])
	check(_stall_text(bench).contains(str(MODULE_PRICE)), "§8з.3 (§8в.16в) the module's price 60 by it: %s" % _stall_text(bench))
	check(_stall_text(seat).contains(str(HP_PRICE)) and _stall_text(seat).contains("25"), "§8з.3 (§8в.16в) +25 health for 40 by it: %s" % _stall_text(seat))
	check(_stall_text(bench).contains("E") and _stall_text(seat).contains("E"), "§8з.3 a hint «E» by each")
	# Health.
	var most := player.health.max_hp
	await _take(seat)
	check_near(player.health.max_hp - most, HP_GAIN, "§8з.3 +25 health at the seat", 0.01)
	check_near(float(_meta().call(&"scrap")), 200.0 - HP_PRICE, "§8з.3 40 scrap for it", 0.01)
	# The module: its install screen, then the basement again.
	await _take(bench)
	check_eq(int(director.state), int((RunDirector.State as Dictionary).get("INSTALL", -1)), "§8з.3 the module's install screen")
	check_near(float(_meta().call(&"scrap")), 200.0 - HP_PRICE - MODULE_PRICE, "§8з.3 60 scrap for it", 0.01)
	var id: StringName = director.call(&"offered_module")
	check(bool(director.call(&"install_carried", id, 1)), "control: installed")
	await physics_frames(5)
	check(_in_basement(), "§8з.3 back in the basement after it")
	# Two a run: a third refused.
	var scrap := float(_meta().call(&"scrap"))
	most = player.health.max_hp
	await _take(_stall(&"hp"))
	check_near(player.health.max_hp, most, "§8з.3 (§8в.16в) two buys a run - a third refused", 0.01)
	check_near(float(_meta().call(&"scrap")), scrap, "§8з.3 nothing spent on a third", 0.01)
	await finish()
	# Short of scrap: nothing.
	_use_test_meta(30)
	await start_main(15004, knobs)
	await physics_frames(5)
	most = player.health.max_hp
	await _take(_stall(&"hp"))
	await _take(_stall(&"module"))
	check_near(player.health.max_hp, most, "§8з.3 30 scrap buys no health of 40", 0.01)
	check(_in_basement(), "§8з.3 nor a module of 60")
	check_near(float(_meta().call(&"scrap")), 30.0, "§8з.3 nothing spent", 0.01)
	await finish()
	_drop_test_meta()
	return true


## 3: the end screen stays; its new run opens in the basement.
func test_a_new_run_from_the_end_screen_opens_in_the_basement() -> bool:
	if not awaits(MARK, "rules 8z.3: a new run from the end screen"):
		return true
	await start_main(15005, IN)
	await physics_frames(5)
	check(await walk_through(Door.KIND_NEXT), "control: up into room 1")
	await physics_frames(5)
	player.health.apply_hit(HitInfo.make(player.health.hp + 100.0, HitInfo.KIND_MELEE))
	await game_seconds(3.0)
	var end := int(RunDirector.State.DEAD)
	check_eq(int(director.state), end, "control: the end screen (§8з.3: it stays)")
	await game_seconds(1.0)
	await press_key(KEY_ENTER)
	await physics_frames(10)
	check(_in_basement(), "§8з.3 the end screen's new run opens in the basement")
	check_eq(int(director.run.room), 0, "§8з.3 no room of the tier yet")
	await finish()
	return true
