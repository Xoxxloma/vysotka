## Rules §8х.2 (task 21, idea 7): breakthrough 3's scene «Кузов» - the yard of
## «Перед делом» at night, the same car, its headlights on (§8х.10): the hero
## in his seat out cold (his head fallen), a drip (drip_stand) by him, the
## doctor over him, the engineer at the hood, the teacher at the window. One
## line, the doctor's: «Ещё держится» (SCENE_VAN_LINE). 12-15 s, the camera from
## above coming down; no signal of the house, no red.
class_name VanScene
extends BeforeTheJob

const LINE := &"SCENE_VAN_LINE"
const MOVE := 7.5
const LINE_SEC := 3.0
const AFTER_SEC := 0.8
## The places (the car's space, its nose to -x).
const HERO_SEAT := Vector3(-0.15, 0.0, -0.6)
const DRIP_AT := Vector3(0.4, 0.0, -0.55)
const DOCTOR_AT := Vector3(-0.2, 0.0, 0.35)
const ENGINEER_AT := Vector3(-3.0, 0.0, -1.45)
const TEACHER_AT := Vector3(1.05, 0.0, 0.6)


func scene_name() -> String:
	return "VanScene"


func _build() -> void:
	focus = Vector3(-0.3, 0.6, -0.2)
	_build_yard()
	_build_van()
	_build_crew()


func _build_crew() -> void:
	var hero := _figure(&"hero", HERO_SEAT, 0.0, PackedStringArray([clip_file("doctor", "breathing")]), PackedStringArray(), true, MixamoClip.HIPS_ALL)
	_add_bracelet(hero)
	_slump(&"hero", 0.75)
	_prop("drip_stand", DRIP_AT, 0.0, Vector3(0.7, 1.8, 0.7))
	# Over him, his front (+z) her way: her hands at him.
	_figure(&"doctor", DOCTOR_AT, 180.0, PackedStringArray([clip_file("engineer", "working_device")]))
	# At the hood, outside, by the beams: its front to the car (+x).
	_figure(&"engineer", ENGINEER_AT, 90.0, PackedStringArray([clip_file("engineer", "working_device"), clip_file("engineer", "wiping_sweat")]))
	# At the window, seated, looking out.
	_figure(&"teacher", TEACHER_AT, 180.0, PackedStringArray([clip_file("teacher", "look_side"), clip_file("teacher", "sitting_still")]), PackedStringArray(), true, MixamoClip.HIPS_ALL)


func steps() -> Array[Dictionary]:
	var near := _camera_at(CAMERA_TO)
	return [
		{"kind": &"glitch", "sec": GLITCH_SEC},
		{"kind": &"fade", "to": 0.0, "sec": FADE_IN_SEC},
		{"kind": &"camera", "at": near.origin, "look": AT + focus, "sec": MOVE},
		{"kind": &"subtitle", "key": LINE, "sec": LINE_SEC},
		{"kind": &"wait", "sec": AFTER_SEC},
		{"kind": &"fade", "to": 1.0, "sec": FADE_OUT_SEC},
	] as Array[Dictionary]
