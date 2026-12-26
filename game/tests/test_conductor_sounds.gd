## The Conductor's sounds (rules §8ях.5, §13.4, docs/sound-bible.md §2): each of them his own, none borrowed; each attack
## is heard coming before it is heard to strike.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const HIS := "conductor_"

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


## Every link's attack is heard coming before it is heard to strike.
func test_every_attack_is_heard_coming() -> bool:
	_stage = STAGE.new(self, Vector3(0.0, 0.0, 3.0))
	_stage.seat()
	_stage.hold()
	await physics_frames(2)
	var pairs: Dictionary[StringName, Array] = {
		&"o1": [[&"conductor_wave_windup", &"conductor_wave"], [&"conductor_wave_windup", &"violin_stroke"]],
		&"o2": [[&"conductor_brass_windup", &"trumpet_blast"], [&"conductor_brass_windup", &"conductor_brass"]],
		&"o3": [[&"conductor_timpani_roll", &"conductor_timpani_in"], [&"conductor_timpani_roll", &"conductor_crash"]],
		&"d1": [[&"conductor_hop", &"conductor_step"], [&"conductor_lunge_windup", &"conductor_lunge"], [&"conductor_baton_lit", &"conductor_forte_hit"]],
		&"d2": [[&"conductor_cadence_windup", &"conductor_cadence"]],
		&"chandelier": [[&"chandelier_warn", &"chandelier_fall"]],
	}
	for id: StringName in pairs:
		_stage.heard.clear()
		await _stage.play_link(id, STAGE.LINKS.GROUPS)
		for pair: Array in pairs[id]:
			var warning := _stage.heard.find(pair[0])
			check(warning >= 0 and warning < _stage.heard.find(pair[1]), "%s: %s after %s" % [id, pair[1], pair[0]])
	return true
