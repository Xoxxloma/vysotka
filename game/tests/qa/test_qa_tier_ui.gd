## Acceptance, rules 8a.5, 16-18 «Интерфейс» (D-043). 16: the tier's progress - the
## room's number of all and the next room's type when known. 17: at a fork, hints
## over the ways: «Лестница: толпа, больше лома», «Вентиляция: тесно, засады,
## быстро», «Квартиры: опасности, чаще награды». 18: the modules picked, in a corner
## of the screen till they are installed.
##
## The code (game-developer's slice 4): hud.get_room_text() («Ярус 1 · комната 4/11 ·
## бой · … · дальше: элитка»), hud.get_carried(), Door.get_label(); the run's
## room_info (tier_room, tier_rooms, next_type). Read by name at run time; until the
## code holds `func get_carried`, PENDING.
extends "res://tests/qa/qa_base.gd"

## Rules 8a.5, word for word.
const HINTS: Array[String] = [
	"Лестница: толпа, больше лома",
	"Вентиляция: тесно, засады, быстро",
	"Квартиры: опасности, чаще награды",
]
const QUIET := {
	&"run/structure": 1.0, &"player/max_hp": 1000.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"drum/preset": 1.0,
}


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


## A whole tier: the room line says the room of all and the next type; every fork
## hints its ways in the rules' words; a picked module shows in the corner till it
## is installed.
func test_the_room_line_the_fork_hints_and_the_carried_modules() -> bool:
	if not awaits_text("func get_carried", "rules 8a.16-18: the tier's interface"):
		return true
	var titles: Dictionary = global_script(&"TierPlan").get_script_constant_map().get("TITLES", {})
	await start_main(6701, QUIET)
	no_hit_stop()
	var hud: Node = overlay.hud
	var forks_seen := 0
	var carried_seen := false
	for room in 12:
		await physics_frames(3)
		var info: Dictionary = director.call(&"room_info")
		var text := String(hud.call(&"get_room_text"))
		var mark := "%d/%d" % [int(info.get("tier_room", 0)), int(info.get("tier_rooms", 0))]
		check(text.contains(mark), "§8a.16 %s: the line names the room of all (%s): «%s»" % [room_label(), mark, text])
		var next: StringName = info.get("next_type", &"")
		if next != &"":
			var title := String(titles.get(next, next))
			check(text.contains("дальше: " + title), "§8a.16 %s: and the next room's type (%s): «%s»" % [room_label(), title, text])
		elif info.get("type") == &"boss":
			check(not text.contains("дальше"), "§8a.16 the boss's room has no «дальше»: «%s»" % text)
		if director.state == RunDirector.State.FIGHT:
			await clear_room(90.0)
		await physics_frames(5)
		# The modules lying here picked: then the corner lists them.
		# 918a409: no carrying - the modules go in at once (test_qa_modules7).
		var picked := 0 if code_mentions("meta/module_price") else await _pick_modules()
		if picked > 0:
			var corner: PackedStringArray = hud.call(&"get_carried")
			check(corner.size() == (director.call(&"carried_modules") as Array).size(), "§8a.18 the corner lists the modules in the hands: %s" % [corner])
			carried_seen = true
		# A fork: two or three ways, each with its hint in the rules' words.
		var hints := _fork_hints()
		if hints.size() >= 2:
			forks_seen += 1
			for hint in hints:
				check(HINTS.has(hint), "§8a.17 %s: a way's hint in the rules' words: «%s»" % [room_label(), hint])
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
		if int(director.state) == int((RunDirector.State as Dictionary).get("INSTALL", -1)):
			director.call(&"scrap_carried")
			await physics_frames(3)
			# Q-19, fixed in df917d3: the hands emptied before the events, the corner too.
			check((hud.call(&"get_carried") as PackedStringArray).is_empty(), "§8a.18 after the choice before the boss the corner is empty")
			break
	check(forks_seen >= 2, "§8a.3/17 the walk met 2-3 forks with hints: %d" % forks_seen)
	check(carried_seen or code_mentions("meta/module_price"), "control: a module was picked on the way")
	await finish()
	return true


## The hints over the ways out now open (fork doors of the stairs, the vent, the flats).
func _fork_hints() -> Array[String]:
	var out: Array[String] = []
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_STAIRS", "KIND_VENT", "KIND_FLATS"]:
		if not names.has(key):
			continue
		var door: Node = door_of(names[key])
		if door != null and door.has_method(&"get_label"):
			out.append(String(door.call(&"get_label")))
	return out


func _pick_modules() -> int:
	var picked := 0
	var pickups: Array[Node3D] = []
	for node in main.find_children("*", "", true, false):
		var script := node.get_script() as Script
		if script != null and script.get_global_name() == &"ModulePickup":
			pickups.append(node as Node3D)
	for node in pickups:
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		place_player(node.global_position + Vector3(0.6, 0.0, 0.0))
		await physics_frames(2)
		await tap(&"interact")
		await physics_frames(3)
		picked += 1
	return picked


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""
