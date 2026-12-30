## Acceptance, rules §8як.8, §8b.11, §8яу.1, §8яу.6: the drum on the HUD - the run's chamber in its own round, the places
## of its passives on the circle, passive / empty looks, the overclock's edge; «Заслон» armed - its mark by the health.
extends "res://tests/qa/qa_base.gd"

var META_PATH: String = qa_meta_path("widget8")
const QUIET := {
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


func _widget() -> DrumWidget:
	return overlay.hud.drum_widget


func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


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
	# The start: the wave in its own round, every place of its passives empty (§8яу.1: no cursed one).
	check_eq(widget.own.module(), &"wave", "§8як.8 the run's chamber, the wave, in its own round")
	check_eq(widget.places().size(), drum.drum.slots().size(), "§8як.8 a place on the circle a place of the drum")
	for index in widget.places().size():
		check_eq(widget.place_icon(index), ChamberIcon.EMPTY_ID, "§8b.20 place %d: empty" % (index + 1))
	# A passive in: its nut with its icon.
	drum.install(1, &"nozzle")
	await physics_frames(2)
	check_eq(widget.place_kind(0), ChamberIcon.PASSIVE, "§8b.20 «Сопло»: the passive look (the nut)")
	check_eq(widget.place_icon(0), &"nozzle", "§8b.20 its icon")
	# §8яу.6: the wave overclocked - its round wears the overclock's edge.
	check(not widget.own.is_overclocked(), "control: plain before")
	check(drum.drum.overclock(&"wave"), "control: the wave overclocked")
	await physics_frames(2)
	check(widget.own.is_overclocked(), "§8яу.6 the overclocked chamber wears the edge")
	var edge: Variant = (load("res://ui/overclock_look.gd") as Script).get_script_constant_map().get("COLOR")
	check(edge is Color and (edge as Color) == preload("res://art/static_look.gd").KEY, "§8яу.6, task 57: the edge static: %s" % [edge])
	await finish()
	_drop_test_meta()
	return true


## 11: «Заслон» in the drum - armed by every third shot of it (§8яу.66), its mark «ЗАСЛОН» by
## the health; spent - the mark gone.
func test_the_mark_of_the_screen_by_the_health() -> bool:
	_use_test_meta()
	await start_main(9602, QUIET)
	no_hit_stop()
	drum.install(1, &"screen")
	# A live enemy: the drum acts only in a fight.
	var keeper := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(5)
	for shot in 3:
		check(not _mark_shown(), "§8b.11 «Заслон» not armed before the third shot: no mark")
		# The fight's time on to the end of the recharge and of the gap between two shots.
		await game_seconds(0.3)
		drum.advance(drum.cooldown_left() + 0.05)
		await tap(&"drum_fire")
		await physics_frames(3)
	check_eq(fired.size(), 3, "control: F fired three times")
	check(player.has_screen(), "control: «Заслон» armed")
	check(_mark_shown(), "§8b.11 «Заслон» armed: «ЗАСЛОН» by the health")
	var creep := spawn(&"creep", player.global_position + _inward() * 1.5)
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, creep, _inward()))
	await physics_frames(2)
	check(not _mark_shown(), "§8b.11 «Заслон» spent: the mark gone")
	kill(creep)
	kill(keeper)
	await finish()
	_drop_test_meta()
	return true


func _mark_shown() -> bool:
	for node in overlay.hud.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == "ЗАСЛОН" and label.is_visible_in_tree():
			return true
	return false
