## The Conductor's sounds (rules §8ях.5, §13.4, docs/sound-bible.md §2): each of them his own, none borrowed; each attack
## with a sound of its warning is heard coming before it is heard to strike.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const ATTACKS := preload("res://enemies/conductor_attacks.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const HIS := "conductor_"
## The longest attack, from its first red to its last blow (s).
const PLAYED_SEC := 7.0

var _stage: STAGE


func cleanup() -> void:
	if _stage != null:
		_stage.close()
		_stage = null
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


func test_every_attack_is_heard_coming() -> bool:
	_stage = STAGE.new(self, Vector3(0.5, 0.0, 6.0))
	_stage.seat()
	_stage.hold()
	await physics_frames(2)
	var him := _stage.him
	him.steps.lay_if_bare()
	for attack: StringName in ATTACKS.WARN_SOUNDS:
		var warning := ATTACKS.WARN_SOUNDS[attack]
		if warning == &"":
			continue
		_stage.heard.clear()
		# An attack begins on a beat: later its warning is cut short.
		while not him.clock.tick(1.0 / Engine.physics_ticks_per_second):
			pass
		check(him.orchestra.begin(attack, PHRASES.HERO) > 0, "control: %s begins" % attack)
		for _tick in ceili(PLAYED_SEC * Engine.physics_ticks_per_second):
			him.clock.tick(1.0 / Engine.physics_ticks_per_second)
			him.blows.tick()
			him.orchestra.tick()
		var struck := _stage.heard.size()
		for sound: StringName in ATTACKS.SOUNDS[attack]:
			if _stage.heard.has(sound):
				struck = mini(struck, _stage.heard.find(sound))
		var coming := _stage.heard.find(warning)
		check(struck < _stage.heard.size() and coming >= 0 and coming < struck, "%s: %s first: %s" % [attack, warning, _stage.heard])
		him.orchestra.drop()
	return true
