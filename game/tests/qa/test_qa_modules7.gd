## Acceptance, rules 8a.11-14a as the author's concept review rewrote them (918a409).
## 11: E on a module opens the install screen at once (the game paused) - into any
## chamber but the cursed one, replacing what it held, or to scrap +5
## (`reward/module_scrap`); no carrying; E works only in a cleared room, till then
## the module lies and glows. 12: the rest before the boss only heals; over the door
## to the boss a sign of three lines on her personas. 14a: before the first room,
## «Перед подъёмом» - for scrap one of two, a module (40, `meta/module_price`) or +25
## health for the run (25, `meta/hp_price`), or nothing; one buy a run. 18: no corner
## of modules carried.
##
## The code (game-developer's names): RunDirector state INSTALL / PREPARE,
## offered_module(), install_carried(id, chamber), scrap_carried(), buy_module(),
## buy_hp(), skip_shop(), before_climb_offered; MetaStore; TierPlan.BOSS_SIGN; the
## HUD's get_carried(). Read by name at run time; until the code holds
## `meta/module_price`, PENDING.
extends "res://tests/qa/qa_base.gd"

var META_PATH: String = qa_meta_path("test")
const QUIET := {
	&"run/structure": 1.0, &"player/max_hp": 1000.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"drum/preset": 7.0,
}
## Rules 8a.12, word for word, the three lines on her personas.
const BOSS_LINES: Array[String] = [
	"Кухарка: черпак, кипяток, ножи — уворачивайся",
	"Уборщица: швабра, мокрый пол, обвал — держи позицию",
	# §8c.4: the sign of the loop (no grab, §8д.21).
	"Вахтёрша: крипы и щит — отбрось в неё крипа",
]


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _meta() -> Script:
	return global_script(&"MetaStore")


func _use_test_meta(scrap: int) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	_meta().set(&"path", META_PATH)
	if scrap > 0:
		_meta().call(&"add_scrap", scrap)


func _drop_test_meta() -> void:
	_meta().set(&"path", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


func _state(name: String) -> int:
	return int((RunDirector.State as Dictionary).get(name, -100))


## The modules lying in the room now.
func _pickups() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in main.find_children("*", "", true, false):
		var script := node.get_script() as Script
		if script != null and script.get_global_name() == &"ModulePickup" and (node as Node3D).is_visible_in_tree():
			out.append(node as Node3D)
	return out


func _press_e_at(pickup: Node3D) -> void:
	place_player(pickup.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## 11, 12, 18: a whole tier. An elite's module: E in the fight does nothing; E in the
## cleared room opens the install, which puts it in at once, the cursed chamber
## refused; the next goes to scrap +5; no corner; the rest before the boss only heals,
## its door to the boss signed with the three lines.
func test_a_module_installs_at_once_after_the_fight_and_the_rest_only_heals() -> bool:
	_use_test_meta(0)
	await start_main(6901, QUIET)
	no_hit_stop()
	var install := _state("INSTALL")
	var installs := 0
	var scraps := 0
	var fight_tried := false
	var rest_boss_seen := false
	for room in 12:
		await physics_frames(3)
		var info: Dictionary = director.call(&"room_info")
		# E while the room still fights: nothing.
		if director.state == RunDirector.State.FIGHT:
			var until := clock.now + 60.0
			while clock.now < until and director.state == RunDirector.State.FIGHT and not fight_tried:
				for enemy in waves.get_enemies():
					if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
						kill(enemy)
				await physics_frames(1)
				var lying := _pickups()
				if not lying.is_empty() and director.state == RunDirector.State.FIGHT:
					await _press_e_at(lying[0])
					check(int(director.state) != install and not tree.paused, "§8a.11 E in a room still fighting opens nothing")
					fight_tried = true
			await clear_room(90.0)
		await physics_frames(5)
		for pickup in _pickups():
			if not is_instance_valid(pickup):
				continue
			await _press_e_at(pickup)
			check_eq(int(director.state), install, "§8a.11 E in a cleared room opens the install at once")
			check(tree.paused, "§8a.11 the game waits on it")
			var id: StringName = director.call(&"offered_module")
			if installs == 0:
				# §8яу.1, R-89: no cursed chamber in the old drum either - six chambers, none past them.
				check_eq(drum.drum.chamber_count(), 6, "§8яу.1 the old drum's six chambers")
				check(not bool(director.call(&"install_carried", id, 6)), "§8a.11 no chamber 7 to install into")
				check(bool(director.call(&"install_carried", id, 1)), "§8a.11 into chamber 1")
				await physics_frames(2)
				check_eq(drum.drum.module_at(1), id, "§8a.11 it replaces what chamber 1 held")
				installs += 1
			else:
				var before := float(_meta().call(&"scrap"))
				check(bool(director.call(&"scrap_carried")), "§8a.11 or to scrap")
				await physics_frames(2)
				check_near(float(_meta().call(&"scrap")) - before, 5.0, "§8a.11 +5 scrap, kept between launches")
				scraps += 1
			check(not tree.paused and director.state == RunDirector.State.CLEARED, "§8a.11 then back to the cleared room")
			check((director.call(&"carried_modules") as Array).is_empty(), "§8a.11 nothing is carried")
			check((overlay.hud.call(&"get_carried") as PackedStringArray).is_empty(), "§8a.18 no corner of modules carried")
		if info.get("type") == &"rest_boss":
			rest_boss_seen = true
			check(int(director.state) != install, "§8a.12 the rest before the boss offers no install")
			var sign := _boss_sign()
			for line in BOSS_LINES:
				check(sign.contains(line), "§8a.12 the door to the boss is signed «%s»: «%s»" % [line, sign])
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
	check(fight_tried, "control: a module was tried in a fighting room")
	check(installs >= 1 and scraps >= 1, "control: one module installed, one scrapped (%d, %d)" % [installs, scraps])
	check(rest_boss_seen, "control: the walk reached the rest before the boss")
	await finish()
	_drop_test_meta()
	return true


## The text over the door that leads to the boss.
func _boss_sign() -> String:
	var names := (Door as Script).get_script_constant_map()
	for key: String in names:
		if not key.begins_with("KIND_"):
			continue
		var door: Node = door_of(names[key])
		if door != null and door.has_method(&"get_label") and String(door.call(&"get_label")).contains("БОСС"):
			return String(door.call(&"get_label"))
	return ""


## 14a: «Перед подъёмом» - a module for 40 or +25 health for 25, one buy a run;
## short of scrap, no buy; then room 1.
func test_before_the_climb_one_buy_for_scrap() -> bool:
	var prepare := _state("PREPARE")
	# Short of scrap: 30 - no module (40), health (25) yes.
	_use_test_meta(30)
	# No SET of player/max_hp here: a SET wins over the +25 the buy adds.
	var shop := QUIET.duplicate()
	shop.erase(&"player/max_hp")
	shop[&"meta/shop"] = 1.0
	await start_main(6902, shop)
	await physics_frames(3)
	check_near(Tuning.default_of(&"meta/module_price"), 40.0, "§8a.14a a module costs 40")
	check_near(Tuning.default_of(&"meta/hp_price"), 25.0, "§8a.14a +25 health costs 25")
	check_eq(int(director.state), prepare, "§8a.14a the run opens on «Перед подъёмом»")
	check(tree.paused, "§8a.14a the game waits on it")
	check(not bool(director.call(&"buy_module")), "§8a.14a 30 scrap buys no module of 40")
	var max_hp := player.health.max_hp
	check(bool(director.call(&"buy_hp")), "§8a.14a 30 scrap buys +25 health")
	await physics_frames(3)
	check_near(player.health.max_hp - max_hp, 25.0, "§8a.14a +25 health for the run")
	check_near(float(_meta().call(&"scrap")), 5.0, "§8a.14a 25 scrap spent")
	check(not bool(director.call(&"buy_hp")) and not bool(director.call(&"buy_module")), "§8a.14a one buy a run")
	check(int(director.state) != prepare and not tree.paused, "§8a.14a then room 1")
	await finish()
	# Enough for a module: 40 - its install screen before room 1.
	_use_test_meta(45)
	await start_main(6903, QUIET.merged({&"meta/shop": 1.0}, true))
	await physics_frames(3)
	check(bool(director.call(&"buy_module")), "§8a.14a 45 scrap buys a module")
	await physics_frames(3)
	check_eq(int(director.state), _state("INSTALL"), "§8a.14a its install screen opens before room 1")
	check_near(float(_meta().call(&"scrap")), 5.0, "§8a.14a 40 scrap spent")
	var id: StringName = director.call(&"offered_module")
	check(bool(director.call(&"install_carried", id, 1)), "§8a.14a it goes in like an elite's")
	await finish()
	# Nothing.
	_use_test_meta(100)
	await start_main(6904, QUIET.merged({&"meta/shop": 1.0}, true))
	await physics_frames(3)
	check(bool(director.call(&"skip_shop")), "§8a.14a or nothing")
	await physics_frames(3)
	check(int(director.state) != prepare and not tree.paused, "§8a.14a and room 1")
	check_near(float(_meta().call(&"scrap")), 100.0, "§8a.14a nothing spent")
	await finish()
	_drop_test_meta()
	return true
