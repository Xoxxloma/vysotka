## Rules §8х.5 with §8х.10 (task 21, idea 7), slice C: «очнуться» - the car's
## cabin (the yard of «Перед делом», the same car), the hero in his seat comes
## to (his fallen head up as the frame clears out of white), the three over him
## - the same figures - the warm lamp brighter. One line, the doctor's:
## END_WAKE_LINE. Then the credits (CreditsRoll) and the menu - StoryDirector's.
## No signal of the house, no red.
class_name WakeScene
extends BeforeTheJob

## Its id (BeforeTheJob.ID is the first scene's).
const WAKE_ID := &"wake"
const LINE := &"END_WAKE_LINE"
const WHITE := Color(1.0, 1.0, 1.0)
const BLACK := Color(0.0, 0.0, 0.0)
## The camera near from the first frame: from START down to NEAR.
const START := 4.6
const NEAR := 3.2
const CLEAR_SEC := 2.0
const LIFT_SEC := 1.5
const MOVE := 2.5
const LINE_SEC := 3.5
const AFTER_SEC := 0.8
const OUT_SEC := 1.5
## The cabin's lamp as the others' (the lead: the four in «Кузов»'s warm look);
## the three's glows, all three close round him, each this share of their own -
## together on him what one's is in «Кузов» (three at full burned him white).
const LAMP := BeforeTheJob.CABIN_LAMP
const GLOW_SHARE := 0.45
const HERO_SEAT := Vector3(-0.15, 0.0, -0.6)
const DOCTOR_AT := Vector3(-0.2, 0.0, 0.3)
const ENGINEER_AT := Vector3(0.6, 0.0, -0.1)
const TEACHER_AT := Vector3(-0.9, 0.0, 0.0)


func scene_name() -> String:
	return "WakeScene"


func camera_start() -> float:
	return START


func _build() -> void:
	focus = Vector3(-0.15, 0.8, -0.45)
	_build_yard()
	_build_van()
	_build_crew()
	var lamp := get_node_or_null(^"CabinLamp") as OmniLight3D
	if lamp != null:
		lamp.light_energy = LAMP
	for glow in find_children("FigureGlow", "OmniLight3D", true, false):
		(glow as OmniLight3D).light_energy = FIGURE_GLOW * GLOW_SHARE


func _build_crew() -> void:
	var hero := _figure(&"hero", HERO_SEAT, 0.0, PackedStringArray([clip_file("doctor", "hands_thighs")]), PackedStringArray(), true, MixamoClip.HIPS_ALL)
	_add_bracelet(hero)
	_slump(&"hero", 0.7)
	# Over him, each turned to him: the doctor before him (her line), the
	# engineer at his left, the teacher at his right.
	_figure(&"doctor", DOCTOR_AT, 180.0, PackedStringArray([clip_file("engineer", "talk_one_hand")]))
	_figure(&"engineer", ENGINEER_AT, _yaw_to(ENGINEER_AT, HERO_SEAT), PackedStringArray([clip_file("engineer", "wiping_sweat")]))
	_figure(&"teacher", TEACHER_AT, _yaw_to(TEACHER_AT, HERO_SEAT), PackedStringArray([clip_file("engineer", "talk_general")]))


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	return rad_to_deg(atan2(to.x - from.x, to.z - from.z))


func steps() -> Array[Dictionary]:
	var near := _camera_at(NEAR)
	return [
		{"kind": &"fade", "to": 0.0, "sec": CLEAR_SEC, "color": WHITE},
		{"kind": &"call", "call": lift.bind(&"hero", LIFT_SEC), "sec": LIFT_SEC},
		{"kind": &"camera", "at": near.origin, "look": AT + focus, "sec": MOVE},
		{"kind": &"subtitle", "key": LINE, "sec": LINE_SEC},
		{"kind": &"wait", "sec": AFTER_SEC},
		{"kind": &"fade", "to": 1.0, "sec": OUT_SEC, "color": BLACK},
	] as Array[Dictionary]
