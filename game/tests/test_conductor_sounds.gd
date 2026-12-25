## The Conductor's sounds (rules §8ях.5, §13.4, docs/sound-bible.md §2): each of them his own, none borrowed; each blow
## of the floor is heard coming before it is heard to strike.
extends TestCase

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const SCENE := preload("res://enemies/conductor.tscn")
const HIS := "conductor_"

var _room: FIGHT


func cleanup() -> void:
	if _room != null:
		_room.close()
		_room = null
	super()


func test_every_sound_of_his_is_his_own() -> bool:
	var files := (add_node(AudioDirector.new()) as AudioDirector).files
	await frames(1)
	var his := SfxPlayer.ENEMY.SOUNDS.keys().filter(func(id: StringName) -> bool: return String(id).begins_with(HIS))
	check(not his.is_empty(), "control: he has sounds")
	for id: StringName in his:
		check(not files.streams_of(id).is_empty(), "%s has its files" % id)
		check(SfxPlayer.paths_of(id)[0].contains(id), "%s from its own file" % id)
	return true


func test_the_blows_of_the_floor_are_heard_coming() -> bool:
	_room = FIGHT.new(self, Vector3(0.0, 0.0, 5.0), Vector2(24.0, 18.0))
	_room.enemy(SCENE, Vector3(0.0, 0.0, -5.0))
	var warned: Dictionary[StringName, StringName] = {
		&"conductor_lunge": &"conductor_lunge_windup", &"conductor_cadence": &"conductor_cadence_windup",
		&"conductor_forte_hit": &"conductor_baton_lit",
	}
	var blows: Array[StringName] = []
	blows.assign(warned.keys())
	var missing: Array[StringName] = await _room.missing_after(blows, 90.0)
	check(missing.is_empty(), "control: each struck (not: %s)" % [missing])
	for blow in blows:
		var warning := _room.heard.find(warned[blow])
		check(warning >= 0 and warning < _room.heard.find(blow), "%s after %s" % [blow, warned[blow]])
		check_eq(SfxPlayer.ENEMY.WINDUP_OF.get(warned[blow], &""), blow, "%s: its warning, heard no farther than one" % blow)
	return true
