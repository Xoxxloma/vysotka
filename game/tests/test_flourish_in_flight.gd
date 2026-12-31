extends TestCase
## Rules §8яф.22, §8яъ: «Росчерк» - every dash of the hero's own strikes the enemy nearest to him, none that a chamber
## flies him. One blow a dash, nobody within its reach - none; no stun, nothing for a blow the dash took.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const SOURCE := &"test_flourish_in_flight"
## Longer than any dash or flight here.
const FLIGHT_SEC := 0.8

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Tuning.remove_modifiers(SOURCE)
	super()


## `chamber` in the drum, «Росчерк» in its slot, nobody's blow a crit.
func _stage(chamber: StringName) -> void:
	_rig = Rig.new(self, chamber, [])
	check(_rig.rig.drum.take_trophy(Trophies.FLOURISH) >= 0, "control: in its slot")
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)
	await physics_frames(3)


func _dash(to: Vector3) -> void:
	check(_rig.hero.dash_toward(to), "control: a dash")
	await physics_frames(2)


func test_a_dash_strikes_the_nearest() -> bool:
	await _stage(&"wave")
	var near := _rig.dummy(Vector3(2.0, 0.0, 0.0))
	var farther := _rig.dummy(Vector3(-2.6, 0.0, 0.0))
	await physics_frames(2)
	await _dash(Vector3.FORWARD)
	check_eq(_rig.blows(near, Trophies.FLOURISH), [40.0] as Array[float], "40 on the nearest")
	check(_rig.blows(farther, Trophies.FLOURISH).is_empty(), "nothing on another in its reach")
	check(not near.is_stunned(), "and no stun")
	_rig.hero.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_CONTACT, farther))
	await _rig.wait(FLIGHT_SEC)
	check(_rig.blows(farther, Trophies.FLOURISH).is_empty(), "nothing for a blow the dash took")
	check_eq(_rig.blows(near, Trophies.FLOURISH).size(), 1, "one blow a dash")
	return true


func test_the_nearest_is_counted_from_where_the_dash_began() -> bool:
	await _stage(&"wave")
	var reach := Knob.default_of(&"trophy/sign/reach")
	var ahead := _rig.dummy(Vector3(0.0, 0.0, -reach - 1.0))
	await physics_frames(2)
	await _dash(Vector3.FORWARD)
	await _rig.wait(FLIGHT_SEC)
	check(_rig.blows(ahead, Trophies.FLOURISH).is_empty(), "past its reach as it began: none, though he came closer")
	return true


func test_a_chamber_s_flight_strikes_nobody() -> bool:
	await _stage(&"lunge")
	var beside := _rig.dummy(Vector3(2.0, 0.0, 0.0))
	await physics_frames(2)
	_rig.rig.drum.cut_cooldown(_rig.rig.drum.cooldown_left())
	check(_rig.rig.drum.fire(), "control: F")
	var flew := false
	for tick in ceili(FLIGHT_SEC * Engine.physics_ticks_per_second):
		flew = flew or _rig.hero.flying_as_dash
		await physics_frames(1)
	check(flew, "control: he flew as in a dash")
	check(_rig.blows(beside, Trophies.FLOURISH).is_empty(), "a flight is no dash of his")
	_rig.hero.teleport(Vector3.ZERO)
	await physics_frames(2)
	await _dash(Vector3.FORWARD)
	check_eq(_rig.blows(beside, Trophies.FLOURISH).size(), 1, "his own dash does")
	return true
