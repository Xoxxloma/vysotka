extends TestCase
## The drum's stuns (rules §8яяг.18): the shots of every chamber and the chambers' own passives stun one body no oftener
## than every `module/stun_every` s, one count for them all; the same shot may make its own stun longer; whom no stun
## takes is slowed for as long; a fist's stun is no part of it.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const STUNS := preload("res://drum/shot_stuns.gd")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const AT := Vector3(0.0, 0.0, -3.0)

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super.cleanup()


func _stage(chamber: StringName, passives: Array[StringName] = []) -> void:
	_rig = Rig.new(self, chamber, passives)
	await physics_frames(2)


func _knob(key: StringName) -> float:
	return Tuning.f(key, ModuleDb.PRESET_TUNING[key])


func _every() -> float:
	return STUNS.tuned(&"module/stun_every")


## `time` s of the game, then a frame more: what lasted so long is over.
func _past(time: float) -> void:
	await _rig.wait(time)
	await physics_frames(2)


func test_the_next_stun_waits_whatever_chamber_it_is_of() -> bool:
	await _stage(&"chain")
	var enemy := _rig.dummy(AT)
	var bystander := _rig.dummy(Vector3(0.0, 0.0, 9.5))
	await physics_frames(2)
	_rig.fire(&"chain")
	check(enemy.is_stunned(), "«Разрядник» stuns")
	await _past(_knob(&"module/chain/stun"))
	check(not enemy.is_stunned(), "for its own time")
	_rig.fire(&"stun")
	check(not enemy.is_stunned(), "another chamber's stun does not take him so soon")
	check(not _rig.rig.effects.stuns.hold(enemy, 1.0), "nor a passive's of no shot")
	check(_rig.rig.effects.stuns.hold(bystander, 0.1), "one none of them stunned has a count of his own")
	await _past(_every() - _knob(&"module/chain/stun"))
	_rig.fire(&"stun")
	check(enemy.is_stunned(), "after %.1f s it does" % _every())
	return true


func test_a_passive_s_stun_and_the_shots_are_one_count() -> bool:
	await _stage(&"chain")
	var enemy := _rig.dummy(AT)
	await physics_frames(2)
	var port := PassivePort.new(_rig.hero, _rig.rig.drum, _rig.rig.effects)
	check(port.stun(enemy, 0.2), "a passive stuns")
	await _past(0.2)
	_rig.fire(&"chain")
	check(Rig.lost(enemy) > 0.0, "control: the bolt struck him")
	check(not enemy.is_stunned(), "and does not stun him so soon after it")
	return true


func test_the_same_shot_makes_its_stun_longer() -> bool:
	await _stage(&"chain", [&"chain_back"])
	var enemy := _rig.dummy(AT)
	await physics_frames(2)
	_rig.fire(&"chain")
	await _past(_knob(&"module/chain/stun"))
	check(enemy.is_stunned(), "the bolt come back stuns him anew")
	await _past(0.3)
	check(not enemy.is_stunned(), "control: and that is over too")
	_rig.fire(&"chain")
	check(not enemy.is_stunned(), "the next shot is another one")
	return true


func test_the_longer_hold_of_a_passive_goes_with_the_shot() -> bool:
	await _stage(&"chain", [&"chain_hold"])
	var enemy := _rig.dummy(AT)
	await physics_frames(2)
	_rig.fire(&"chain")
	await _past(_knob(&"module/chain/stun"))
	check(enemy.is_stunned(), "«Судорога» holds him past the chamber's own time")
	return true


func test_a_fist_s_stun_is_no_part_of_the_count() -> bool:
	await _stage(&"chain")
	var enemy := _rig.dummy(AT)
	await physics_frames(2)
	enemy.stun(0.1)
	_rig.fire(&"chain")
	await _past(0.1)
	check(enemy.is_stunned(), "a shot stuns one a fist stunned just now")
	await _past(_knob(&"module/chain/stun"))
	check(not enemy.is_stunned(), "control: the shot's is over")
	enemy.stun(0.5)
	check(enemy.is_stunned(), "a fist stuns one a shot stunned just now")
	return true


## Rules §8яяг.18: «Гиперболоид» and «Импульс» stun from level 1 for 1.2 s, «Разрядник» for 1 s; level 3 of «Импульс» 1.5 s.
func test_each_chamber_holds_for_its_time() -> bool:
	for row: Array in [[&"rail", 1, 1.2], [&"rail", 3, 1.2], [&"wave", 1, 1.2], [&"wave", 2, 1.2], [&"wave", 3, 1.5], [&"chain", 1, 1.0], [&"chain", 3, 1.0]]:
		var chamber: StringName = row[0]
		var level: int = row[1]
		var time: float = row[2]
		await _stage(chamber)
		while _rig.rig.drum.drum.raise_level(chamber, level):
			pass
		Events.drum_changed.emit()
		var enemy := _rig.dummy(AT)
		await physics_frames(2)
		_rig.fire(chamber)
		await _rig.wait(time - 0.1)
		check(enemy.is_stunned(), "%s %d: held for %.1f s" % [chamber, level, time])
		await _past(0.1)
		check(not enemy.is_stunned(), "%s %d: no longer" % [chamber, level])
		_rig.close()
		_rig = null
	return true


## The beams and waves a passive itself lets off hurt, they hold nobody.
func test_a_passive_s_own_wave_holds_nobody() -> bool:
	await _stage(&"wave", [&"wave_ring"])
	var past_the_wave := _rig.dummy(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	await _rig.wait(0.7)
	check(Rig.lost(past_the_wave) > 0.0, "control: the echo reached him")
	check(not past_the_wave.is_stunned() and not past_the_wave.is_slowed(), "and left him on his feet")
	return true


func test_whom_no_stun_takes_is_slowed() -> bool:
	await _stage(&"chain")
	var guarded := _rig.dummy(AT)
	guarded.house_guard = &"stun"
	await physics_frames(2)
	_rig.fire(&"chain")
	check(not guarded.is_stunned(), "the house keeps stuns off him")
	check(guarded.is_slowed(), "the shot slows him")
	check_near(WorldTime.own_of(guarded), 1.0 - STUNS.tuned(&"module/stun_slow"), "by its share")
	await _past(_knob(&"module/chain/stun"))
	check(not guarded.is_slowed(), "for as long as it would have stunned him")
	_rig.fire(&"chain")
	check(not guarded.is_slowed(), "no oftener than it would have stunned him")
	return true


func test_a_boss_is_slowed_by_the_same_shots() -> bool:
	for chamber: StringName in [&"rail", &"wave", &"chain"]:
		await _stage(chamber)
		var boss := BOSS_SCENE.instantiate() as Boss
		boss.setup(_rig.hero, null)
		boss.position = AT
		add_node(boss)
		await physics_frames(2)
		_rig.fire(chamber)
		check(Rig.lost(boss) > 0.0, "control: %s struck her" % chamber)
		check(not boss.is_stunned() and boss.is_slowed(), "%s: slowed, not stunned" % chamber)
		check_near(WorldTime.of(boss), 1.0 - STUNS.tuned(&"module/stun_slow"), "%s: by the drum's share" % chamber)
		boss.free()
		_rig.close()
		_rig = null
	return true
