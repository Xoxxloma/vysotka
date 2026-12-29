extends TestCase
## Rules §8яъ, §8яф.22: a chamber's flight is his dash for «Росчерк» too - a blow it took is answered as one his own dash
## took. «Стриж»'s flight, «Гарпун»'s to a boss; once an attacker a flight; a flight that is no dash («Таран») is none.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const LUNGE := &"lunge"
const HARPOON := &"harpoon"
const BOSS_AT := Vector3(0.0, 0.0, -8.0)
## Longer than any flight here.
const FLIGHT_SEC := 0.8
const EPSILON := 0.01

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Tuning.remove_modifiers(&"test_flourish_in_flight")
	super()


## `chamber` in the drum, «Росчерк» in its slot, nobody's blow a crit.
func _stage(chamber: StringName) -> void:
	_rig = Rig.new(self, chamber, [])
	check(_rig.rig.drum.take_trophy(Trophies.FLOURISH) >= 0, "control: in its slot")
	Tuning.add_modifier(&"test_flourish_in_flight", &"crit/chance", Tuning.Op.SET, 0.0)
	await physics_frames(3)


func _fire() -> void:
	_rig.rig.drum.cut_cooldown(_rig.rig.drum.cooldown_left())
	check(_rig.rig.drum.fire(), "control: F")


## Till he flies.
func _till_flight() -> void:
	for tick in ceili(FLIGHT_SEC * Engine.physics_ticks_per_second):
		if _rig.hero.is_launching():
			return
		await physics_frames(1)


## A blow of `enemy` at him, taken by his i-frames.
func _strike_from(enemy: Enemy) -> void:
	check(_rig.hero.is_launching(), "control: in the flight")
	var hp := _rig.hero.health.hp
	_rig.hero.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_CONTACT, enemy))
	check_near(_rig.hero.health.hp, hp, "control: the blow is dodged")


## What «Росчерк» gives back: its share of the third blow of a series.
func _answer() -> float:
	return Knob.default_of(&"trophy/sign/blow") * Knob.default_of(&"fists/finisher_damage")


func _boss() -> Boss:
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(null, null)
	boss.position = BOSS_AT
	add_node(boss)
	boss.health.set_max_hp(Rig.TOUGH)
	boss.health.reset()
	return boss


func test_a_blow_in_the_flight_is_answered() -> bool:
	await _stage(LUNGE)
	var near := _rig.dummy(Vector3(3.0, 0.0, -4.0))
	var other := _rig.dummy(Vector3(-3.0, 0.0, -4.0))
	var far := _rig.dummy(Vector3(0.0, 0.0, Knob.default_of(&"trophy/sign/reach") + 1.0))
	await physics_frames(2)
	_fire()
	await _till_flight()
	await physics_frames(2)
	for enemy: Dummy in [near, near, other, far]:
		_strike_from(enemy)
	await physics_frames(2)
	check_eq(_rig.blows(near, Trophies.FLOURISH).size(), 1, "«Стриж»: two of his blows, one answer")
	check_eq(_rig.blows(near, Trophies.FLOURISH), [_answer()] as Array[float], "as hard as to a dash")
	check(near.is_stunned(), "and he is stunned")
	check_eq(_rig.blows(other, Trophies.FLOURISH).size(), 1, "each who struck his own")
	check(_rig.blows(far, Trophies.FLOURISH).is_empty(), "one past its reach none")
	await _rig.wait(FLIGHT_SEC + Knob.default_of(&"drum/shot_gap"))
	_rig.hero.teleport(Vector3.ZERO)
	await physics_frames(2)
	_fire()
	await _till_flight()
	_strike_from(near)
	await physics_frames(2)
	check_eq(_rig.blows(near, Trophies.FLOURISH).size(), 2, "the next flight answers him anew")
	return true


## He untouchable by the flight, «Росчерк» hears of it, to its last tick; the flight over, neither.
func test_the_whole_flight_is_the_dash_s() -> bool:
	await _stage(LUNGE)
	_fire()
	await _till_flight()
	var ticks := 0
	for tick in ceili(FLIGHT_SEC * Engine.physics_ticks_per_second):
		check_eq(_rig.hero.is_dash_invulnerable(), _rig.hero.health.invulnerable, "tick %d: as long as nothing hurts him" % tick)
		ticks += 1 if _rig.hero.is_dash_invulnerable() else 0
		await physics_frames(1)
	var sec := Knob.default_of(&"module/lunge/lane") / Knob.default_of(&"module/lunge/speed")
	check(ticks >= floori(sec * Engine.physics_ticks_per_second), "control: %d ticks of it" % ticks)
	check(not _rig.hero.is_dash_invulnerable(), "landed: over")
	return true


func test_the_flight_to_a_boss_answers_too() -> bool:
	await _stage(HARPOON)
	var boss := _boss()
	var beside := _rig.dummy(Vector3(2.5, 0.0, -3.0))
	await physics_frames(3)
	_fire()
	await _till_flight()
	await physics_frames(1)
	_strike_from(boss)
	_strike_from(beside)
	await physics_frames(2)
	check_eq(_rig.blows(beside, Trophies.FLOURISH).size(), 1, "«Гарпун»: one by the way answered")
	var on_boss := _rig.blows(boss, Trophies.FLOURISH)
	check_eq(on_boss.size(), 1, "the boss too")
	if not on_boss.is_empty():
		check_near(on_boss[0], _answer() * Knob.default_of(&"trophy/sign/boss"), "by his share", EPSILON)
	return true


func test_a_flight_that_is_no_dash_answers_nobody() -> bool:
	await _stage(&"ram")
	var near := _rig.dummy(Vector3(3.0, 0.0, -4.0))
	await physics_frames(2)
	_rig.hero.launch(Rig.AHEAD, 4.0, 0.3)
	await physics_frames(2)
	_strike_from(near)
	check(not _rig.hero.is_dash_invulnerable(), "a body carried is in no dash")
	await physics_frames(2)
	check(_rig.blows(near, Trophies.FLOURISH).is_empty(), "no answer")
	return true
