## Rules §7а.4 and §7а.12: the cleaner's wet zones and the cook's boiling water lie as long, then dry. One dried does nothing
## more at once - no burn, no slow, no puddle's step - and its look goes smoothly, not from under his feet; the hero it held
## walks as ever. The zones of «Потоп»'s sweep outlast its last aimed chunk.
extends "res://tests/boss_case.gd"

const FRAME := 1.0 / 60.0

var _loops: Array[bool] = []


func cleanup() -> void:
	if Events.sfx_loop.is_connected(_on_loop):
		Events.sfx_loop.disconnect(_on_loop)
	super()


func _on_loop(id: StringName, _owner: Node3D, on: bool) -> void:
	if id == WaterPuddle.BOIL_SOUND:
		_loops.append(on)


## What blows tagged `tag` took off the hero.
func _took(tag: StringName) -> float:
	return _taken.get(tag, 0.0)


## Her puddles of `blow`, once they lie.
func _puddles_of(boss: Boss, persona: StringName, blow: StringName) -> Array[WaterPuddle]:
	boss.own_moves = false
	boss.become(persona)
	await physics_frames(2)
	boss.perform(blow)
	for _step in 240:
		if not WaterPuddle.all(boss).is_empty():
			break
		await physics_frames(1)
	return WaterPuddle.all(boss)


## The hero held in `puddle` till it is no puddle of the room's: how long it lay.
func _stand_till_dry(boss: Boss, puddle: WaterPuddle) -> float:
	var lay := 0.0
	while WaterPuddle.all(boss).has(puddle) and lay < 20.0:
		_player.global_position = puddle.centre
		_player.health.heal(1000.0)
		await physics_frames(1)
		lay += FRAME
	return lay


func test_both_lie_as_long() -> bool:
	var boss := _begin()
	check_near(boss.tune(&"boss/cleaner/wet_sec"), boss.tune(&"boss/cook/boil_puddle_sec"), "the cleaner's as long as the cook's", 0.001)
	_end()
	return true


func test_a_wet_zone_dries_under_him() -> bool:
	var boss := _begin()
	var zones := await _puddles_of(boss, Boss.CLEANER, Boss.MOP)
	check(not zones.is_empty(), "control: wet zones")
	var zone := zones[0]
	_player.global_position = zone.centre
	await physics_frames(3)
	check_near(_player.speed_scale, boss.tune(&"boss/cleaner/wet_slow"), "control: slowed in it", 0.001)
	var lay := await _stand_till_dry(boss, zone)
	check_near(lay + 3.0 * FRAME, boss.tune(&"boss/cleaner/wet_sec"), "it lies its time", 0.1)
	await physics_frames(2)
	check_near(_player.speed_scale, 1.0, "dried under him: he walks as ever", 0.001)
	await _check_fades(zone)
	var burnt := _took(Boss.WET_TAG)
	check(burnt > 0.0, "control: it hurt him while it lay")
	await _run(1.2, false)
	check_near(_took(Boss.WET_TAG), burnt, "and hurts no more", 0.001)
	check(not is_instance_valid(zone), "its look gone too")
	check(WaterPuddle.all(boss).is_empty(), "all of the sweep's dry")
	_end()
	return true


func test_the_boiling_water_dries_under_him() -> bool:
	Events.sfx_loop.connect(_on_loop)
	var boss := _begin()
	var puddles := await _puddles_of(boss, Boss.COOK, Boss.BOIL)
	check(not puddles.is_empty(), "control: boiling water")
	var puddle := puddles[0]
	var steam := puddle.get_node(^"Steam") as CPUParticles3D
	var lay := await _stand_till_dry(boss, puddle)
	check_near(lay, boss.tune(&"boss/cook/boil_puddle_sec"), "it lies its time", 0.1)
	check(_loops.has(false), "its bubbling stops with it")
	check(not steam.emitting, "no more steam comes")
	await _check_fades(puddle)
	var burnt := _took(Boss.BOIL_PUDDLE_TAG)
	check(burnt > 0.0, "control: it burnt him while it lay")
	await _run(1.2, false)
	check_near(_took(Boss.BOIL_PUDDLE_TAG), burnt, "and burns no more", 0.001)
	check(not is_instance_valid(puddle), "its look gone too")
	_end()
	return true


## Dried just now: still seen, less and less.
func _check_fades(puddle: WaterPuddle) -> void:
	check(is_instance_valid(puddle) and not puddle.is_queued_for_deletion(), "not gone from under his feet")
	var water := puddle.get_node(^"Water") as MeshInstance3D
	var seen: float = puddle.there()
	check(seen > 0.7, "still seen: %.2f" % seen)
	await physics_frames(12)
	check(puddle.there() < seen - 0.2 and puddle.there() > 0.0, "less of it: %.2f" % puddle.there())
	var drawn: float = water.get_instance_shader_parameter(&"there")
	check_near(drawn, puddle.there(), "its water with it", 0.05)
