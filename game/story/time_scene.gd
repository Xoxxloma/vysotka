## Rules §8х.2 (task 21, idea 7): breakthrough 4's scene «Время» - the yard of
## «Перед делом», the same car, its headlights on (§8х.10); the light goes in
## steps: day, night, day (the dark between them a blink). The hero in his seat
## out cold, the drip by him; the engineer asleep at the hood (on a crate, his
## head fallen), the teacher crossing out the days in her notebook, the doctor
## at the wheel. No line. 12-15 s; no signal of the house, no red.
class_name TimeScene
extends BeforeTheJob

const MOVE := 4.5
const BLINK := 0.25
const NIGHT_SEC := 2.8
const DAY_SEC := 2.4
const SKY := Color(0.56, 0.62, 0.7)
const SUN := Color(1.0, 0.95, 0.86)
const SUN_ENERGY := 1.3
const HERO_SEAT := Vector3(-0.15, 0.0, -0.6)
const DRIP_AT := Vector3(0.4, 0.0, -0.55)
const CRATE_AT := Vector3(-3.0, 0.0, -1.3)
const CRATE_SIZE := Vector3(0.6, 0.45, 0.5)
## The headlights' beams in the day.
const DAY_GLOW := 0.06

var day: bool = false
var sun: DirectionalLight3D
var _day_env: Environment
var _night_env: Environment


func scene_name() -> String:
	return "TimeScene"


func _build() -> void:
	focus = Vector3(-0.8, 0.6, -0.4)
	_build_yard()
	_build_van()
	_build_crew()
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = SUN
	sun.light_energy = SUN_ENERGY
	sun.shadow_enabled = true
	sun.rotation = Vector3(deg_to_rad(-52.0), deg_to_rad(28.0), 0.0)
	# The yard's day; the figures keep their warm glows (the sun bleached them).
	sun.light_cull_mask = RoomLook.PLAIN_LAMP_CULL
	sun.visible = false
	add_child(sun)


func _build_crew() -> void:
	var hero := _figure(&"hero", HERO_SEAT, 0.0, PackedStringArray([clip_file("doctor", "breathing")]), PackedStringArray(), true, MixamoClip.HIPS_ALL)
	_add_bracelet(hero)
	_slump(&"hero", 0.75)
	_prop("drip_stand", DRIP_AT, 0.0, Vector3(0.7, 1.8, 0.7))
	_figure(&"doctor", Vector3(-1.55, 0.0, -0.5), -90.0, PackedStringArray([clip_file("doctor", "breathing"), clip_file("doctor", "hands_thighs")]), PackedStringArray(), true, MixamoClip.HIPS_ALL)
	_figure(&"teacher", Vector3(1.0, 0.0, 0.6), 180.0, PackedStringArray([clip_file("teacher", "writing")]), PackedStringArray(), true, MixamoClip.HIPS_ALL)
	# Asleep at the hood: on a crate, his front to the car, his head fallen.
	_prop("crate_scrap", CRATE_AT, 90.0, CRATE_SIZE)
	_figure(&"engineer", CRATE_AT + Vector3(0.05, 0.0, 0.0), 90.0, PackedStringArray([clip_file("doctor", "breathing")]), PackedStringArray(), true, MixamoClip.HIPS_ALL)
	_slump(&"engineer", 0.95)


func _environment() -> Environment:
	_night_env = _night()
	_day_env = Environment.new()
	_day_env.background_mode = Environment.BG_COLOR
	_day_env.background_color = SKY
	_day_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_day_env.ambient_light_color = Color(0.78, 0.8, 0.84)
	_day_env.ambient_light_energy = 0.7
	_day_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return _night_env


## Day or night: the sky and the sun, the street lamp and the windows lit at
## night only (the headlights on all the while).
func set_day(on: bool) -> void:
	day = on
	if camera != null:
		camera.environment = _day_env if on else _night_env
	sun.visible = on
	# The headlights on all the while; their beams faint in the day.
	Headlights.set_glow(headlights, DAY_GLOW if on else Headlights.GLOW)
	for node: Node in get_children():
		var named := String(node.name)
		if named.begins_with("Window") or named == "StreetLight" or named == "LampHead":
			(node as Node3D).visible = not on


func steps() -> Array[Dictionary]:
	var near := _camera_at(CAMERA_TO)
	return [
		{"kind": &"glitch", "sec": GLITCH_SEC},
		{"kind": &"call", "call": set_day.bind(true), "sec": 0.0},
		{"kind": &"fade", "to": 0.0, "sec": FADE_IN_SEC},
		{"kind": &"camera", "at": near.origin, "look": AT + focus, "sec": MOVE},
		{"kind": &"fade", "to": 1.0, "sec": BLINK},
		{"kind": &"call", "call": set_day.bind(false), "sec": 0.0},
		{"kind": &"fade", "to": 0.0, "sec": BLINK},
		{"kind": &"wait", "sec": NIGHT_SEC},
		{"kind": &"fade", "to": 1.0, "sec": BLINK},
		{"kind": &"call", "call": set_day.bind(true), "sec": 0.0},
		{"kind": &"fade", "to": 0.0, "sec": BLINK},
		{"kind": &"wait", "sec": DAY_SEC},
		{"kind": &"fade", "to": 1.0, "sec": FADE_OUT_SEC},
	] as Array[Dictionary]
