## Acceptance, rule 8a.12: the rest before the boss only heals (no screen, the game goes on), her door signed with
## three lines. (§8а.11's module drops and §8а.14а's «Перед подъёмом» are gone from the game: §8б, §8л.4.)
extends "res://tests/qa/qa_base.gd"

var META_PATH: String = qa_meta_path("test")
const QUIET := {
	&"player/max_hp": 1000.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}
## Rules 8a.12, word for word, the three lines on her personas.
const BOSS_LINES: Array[String] = [
	"Кухарка: черпак, кипяток, ножи — уворачивайся",
	"Уборщица: швабра, мокрый пол, обвал — держи позицию",
	# §8c.4: the sign of the loop (no grab, §8д.21).
	"Вахтёрша: крипы и щит — отбрось в неё крипа",
]
## A whole tier 1 is walked at most this many rooms.
const ROOMS_MAX := 20


func _use_test_meta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = META_PATH


func _drop_test_meta() -> void:
	MetaStore.path = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	RunSteps.answer_finds(director)
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## 12: a whole tier on the game's defaults, every room cleared, nothing taken; the rest before the boss opens no
## screen (the game goes on in the cleared room), its door to the boss signed with the three lines.
func test_the_rest_before_the_boss_only_heals_and_signs_her_door() -> bool:
	_use_test_meta()
	await start_main(6901, QUIET)
	no_hit_stop()
	var rest_boss_seen := false
	for room in ROOMS_MAX:
		await physics_frames(3)
		var info: RoomInfo = director.room_info()
		if director.state == RunDirector.State.FIGHT:
			await clear_room(90.0)
		await physics_frames(5)
		if info.type == &"rest_boss":
			rest_boss_seen = true
			check(director.state == RunDirector.State.CLEARED and not tree.paused, "§8a.12 the rest before the boss opens no screen")
			var sign := _boss_sign()
			for line in BOSS_LINES:
				check(sign.contains(line), "§8a.12 the door to the boss is signed «%s»: «%s»" % [line, sign])
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
	check(rest_boss_seen, "control: the walk reached the rest before the boss")
	await finish()
	_drop_test_meta()
	return true


## The text over the door that leads to the boss.
func _boss_sign() -> String:
	RunSteps.answer_finds(director)
	var names := (Door as Script).get_script_constant_map()
	for key: String in names:
		if not key.begins_with("KIND_"):
			continue
		var door := door_of(names[key])
		if door != null and door.get_label().contains("БОСС"):
			return door.get_label()
	return ""
