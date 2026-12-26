## Acceptance of the house's memory of the Conductor (rules §8ц.2) in the real scene: the last fight's worst attack is
## told to the part of his fight it belongs to - the floor (the lunge, the cadence) or the podium (Q-59: the podium was
## told the floor's blow too, a SCRIPT ERROR at each of its attacks).
extends "res://tests/qa/qa_base.gd"

const RUN_SEED := 11907
const KNOBS: Dictionary[StringName, float] = {&"run/start_tier": 4.0, &"run/start_at_boss": 1.0, &"story/intro": 0.0}


## His room, the house keeping `attack` of the fight before.
func _met(attack: StringName) -> Conductor:
	HouseMemory.wipe()
	MetaPerks.open_tier(4)
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.CONDUCTOR).house_key, String(attack))
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": String(TierDef.CONDUCTOR)})
	await start_main(RUN_SEED, KNOBS)
	await room_built()
	for frame: int in 240:
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			if enemy is Conductor:
				return enemy as Conductor
		await physics_frames(1)
	return null


func test_he_is_told_the_blow_of_the_last_fight() -> bool:
	for attack: StringName in [Conductor.DUEL.LUNGE, Conductor.DUEL.CADENCE, Conductor.SCORE.WAVE]:
		var him := await _met(attack)
		check(him != null, "control: the Conductor stands, %s kept" % attack)
		if him != null:
			var floor_s := attack != Conductor.SCORE.WAVE
			check_eq(him.duel.remembered, attack if floor_s else &"", "§8ц.2 the floor is told its own blow alone, %s kept" % attack)
			check_eq(him.score.remembered, &"" if floor_s else attack, "§8ц.2 the podium is told its own part alone (Q-59), %s kept" % attack)
		await finish()
	HouseMemory.wipe()
	return true
