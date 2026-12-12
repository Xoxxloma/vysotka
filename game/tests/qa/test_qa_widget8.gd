## Acceptance, rules 8b.20 (task 8, D-044; fc37dc9, R-40) and the mark of «Заслон»
## (8b.11): the drum widget of the rewards.
## 20: an active chamber - the turquoise circle with rivets, a passive one - the muted
## nut, an empty one grey; on a chamber the first three letters of the name; the chamber
## under the hammer on top, ringed white; in the centre «дальше: «Имя»» (the full short
## name) or «дальше: осечка». §8яу.1, 6 (task 50): no cursed chamber (its purple circle,
## its lock, «дальше: сбой» gone) - six chambers; an overclocked one wears the violet
## edge. 11: «Заслон» armed - its mark by the health.
##
## The code (game-developer2's part D, c743e17): DrumWidget frame_of(), chamber_text(),
## next_text(), highlighted_chamber(), black_color(), chamber_color(); the HUD's
## «ЗАСЛОН». Until the code holds `func frame_of`, PENDING.
extends "res://tests/qa/qa_base.gd"

var META_PATH: String = qa_meta_path("widget8")
const QUIET := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"player/max_hp": 1000.0, &"module/lunge/speed": 1000.0,
}


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _use_test_meta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	global_script(&"MetaStore").set(&"path", META_PATH)


func _drop_test_meta() -> void:
	global_script(&"MetaStore").set(&"path", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


func _widget() -> Node:
	return overlay.hud.call(&"get_drum_widget") if overlay.hud.has_method(&"get_drum_widget") else overlay.hud.get(&"drum_widget")


func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


func _shoot() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	await game_seconds(0.3)


## The centre's line, as one line.
func _next(widget: Node) -> String:
	return String(widget.call(&"next_text")).replace("\n", " ")


## «дальше: «Имя»» naming `id`: the name in «» is the start of its title (its short name).
func _names(widget: Node, id: StringName) -> bool:
	var text := _next(widget)
	var title := ModuleDb.get_def(id).title
	if not text.begins_with("дальше: «") or not text.ends_with("»"):
		return false
	var name := text.trim_prefix("дальше: «").trim_suffix("»")
	return not name.is_empty() and title.begins_with(name)


func test_the_widget_of_the_rewards_drum() -> bool:
	_use_test_meta()
	await start_main(9601, QUIET)
	no_hit_stop()
	await stage()
	spawn(&"creep", player.global_position + _inward() * 10.0)
	await physics_frames(3)
	var widget := _widget()
	check(widget != null, "control: the drum widget")
	if widget == null:
		await finish()
		_drop_test_meta()
		return true
	# The start: the wave, five empty (§8яу.1: no seventh, cursed one).
	check_eq(drum.drum.chamber_count(), 6, "§8яу.1 six chambers")
	check_eq(widget.call(&"frame_of", 0), CardFrame.ACTIVE, "§8b.20 chamber 1, the wave: the active frame")
	for chamber in range(1, 6):
		check_eq(widget.call(&"frame_of", chamber), &"empty", "§8b.20 chamber %d: empty" % (chamber + 1))
	check_eq(String(widget.call(&"chamber_text", 0)).to_lower(), ModuleDb.get_def(&"wave").title.left(3).to_lower(), "§8b.20 (fc37dc9) on the wave's chamber the first three letters of «%s»" % ModuleDb.get_def(&"wave").title)
	var empty: Color = widget.call(&"chamber_color", 3)
	check(empty.s < 0.25, "§8b.20 an empty chamber is grey: saturation %.2f" % empty.s)
	var loaded: Color = widget.call(&"chamber_color", 0)
	check(loaded.h > 0.40 and loaded.h < 0.56, "§8b.20/§10.8 the wave's chamber is the hero's turquoise: hue %.2f" % loaded.h)
	check(_names(widget, &"wave"), "§8b.20 the centre: «дальше: «Имя»» of the wave: «%s»" % _next(widget))
	check_eq(int(widget.call(&"highlighted_chamber")), drum.drum.shot_chamber(true), "§8b.20 the chamber under the hammer is the one ringed")
	# A passive and an active in: the nut, three letters, «дальше: осечка».
	drum.install(1, &"kinetic")
	drum.install(2, &"lunge")
	await physics_frames(2)
	check_eq(widget.call(&"frame_of", 1), CardFrame.PASSIVE, "§8b.20 «Кинетик»: the passive frame (the nut)")
	check_eq(String(widget.call(&"chamber_text", 1)).to_lower(), "кин", "§8b.20 on its chamber «КИН»")
	await _shoot()
	check_eq(_next(widget), "дальше: осечка", "§8b.20 the passive next: «дальше: осечка»")
	check_eq(int(widget.call(&"highlighted_chamber")), 1, "§8b.20 the passive's chamber is ringed")
	await _shoot()
	check(_names(widget, &"lunge"), "§8b.20 the lunge next: «дальше: «%s»»: «%s»" % [ModuleDb.get_def(&"lunge").title, _next(widget)])
	await _shoot()
	check(_names(widget, &"wave"), "§8яу.1 after the lunge the wave again (no cursed one, no «дальше: сбой»): «%s»" % _next(widget))
	# §8яу.6: the lunge overclocked - its chamber wears the overclock's edge, the others not; the edge violet.
	# The widget's edge is game-developer-3's (game/ui, slice 2's batch): PENDING till the widget says it.
	if not widget.has_method(&"is_overclocked"):
		pending("§8яу.6 the overclock's edge on the widget: awaits DrumWidget.is_overclocked (game-developer-3)")
		await finish()
		_drop_test_meta()
		return true
	for chamber in 6:
		check(not bool(widget.call(&"is_overclocked", chamber)), "control: chamber %d plain before" % (chamber + 1))
	check(drum.drum.overclock(&"lunge"), "control: «Стриж» overclocked")
	await physics_frames(2)
	check(bool(widget.call(&"is_overclocked", 2)), "§8яу.6 the overclocked chamber (3) wears the edge")
	check(not bool(widget.call(&"is_overclocked", 1)) and not bool(widget.call(&"is_overclocked", 0)), "§8яу.6 the plain ones not")
	var edge: Variant = (load("res://ui/overclock_look.gd") as Script).get_script_constant_map().get("COLOR")
	check(edge is Color and (edge as Color).h >= 0.68 and (edge as Color).h <= 0.9 and (edge as Color).s >= 0.35, "§8яу.6 the edge violet: %s" % [edge])
	await finish()
	_drop_test_meta()
	return true


## 11: «Заслон» in the drum - armed in the next fighting room, its mark «ЗАСЛОН» by
## the health; spent - the mark gone.
func test_the_mark_of_the_screen_by_the_health() -> bool:
	_use_test_meta()
	await start_main(9602, QUIET)
	no_hit_stop()
	drum.install(1, &"screen")
	await clear_room(120.0)
	var names := (Door as Script).get_script_constant_map()
	var walked := false
	for attempt in 3:
		var door := &""
		for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
			if names.has(key) and door_of(names[key]) != null:
				door = names[key]
				break
		if door == &"" or not await walk_through(door):
			break
		await physics_frames(5)
		if director.call(&"room_type") != &"rest":
			walked = true
			break
		await clear_room(30.0)
	check(walked, "control: a fighting room after the first")
	check(player.has_screen(), "control: «Заслон» armed")
	check(_mark_shown(), "§8b.11 «Заслон» armed: «ЗАСЛОН» by the health")
	var creep := spawn(&"creep", player.global_position + _inward() * 1.5)
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, creep, _inward()))
	await physics_frames(2)
	check(not _mark_shown(), "§8b.11 «Заслон» spent: the mark gone")
	kill(creep)
	await finish()
	_drop_test_meta()
	return true


func _mark_shown() -> bool:
	for node in overlay.hud.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == "ЗАСЛОН" and label.is_visible_in_tree():
			return true
	return false
