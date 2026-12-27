## The Conductor's room in the game's own run (run/bosses/conductor_room.gd): his orchestra on its stands in everybody's
## way, and the stage's look told of the fight - the rings by the groups that play, the curtain from stage 2 on.
extends "res://tests/qa/qa_base.gd"

const RUN_SEED := 12104
const LOOK := preload("res://art/boss_stage_look.gd")
const LIMIT_SEC := 60.0


## Straight at him, his entrance's tale left out.
func _met() -> Conductor:
	await start_main(RUN_SEED, {&"run/start_tier": 4.0, &"run/start_at_boss": 1.0, &"story/intro": 0.0})
	await past_the_entrance()
	for _step in ceili(LIMIT_SEC * Engine.physics_ticks_per_second):
		for enemy: Node in tree.get_nodes_in_group(Groups.ENEMIES):
			if enemy is Conductor and (enemy as Conductor).state == Conductor.State.PLAY:
				return enemy as Conductor
		await physics_frames(1)
	return null


func _look() -> LOOK:
	return arena.find_child("BossStageLook", true, false) as LOOK


func _until(done: Callable) -> bool:
	for _step in ceili(LIMIT_SEC * Engine.physics_ticks_per_second):
		player.health.restore_to(player.health.max_hp)
		if done.call():
			return true
		await physics_frames(1)
	return false


## Every group broken, he is beaten in his window and out of his solo.
func _through_a_stage(him: Conductor) -> void:
	for kind: StringName in him.orchestra.sections:
		kill(him.orchestra.sections[kind], HitInfo.KIND_AREA)
	await physics_frames(3)
	check_eq(_look().sound.count(), 0, "no group plays, no rings")
	him.hurtbox.take_hit(HitInfo.make(him.health.max_hp, HitInfo.KIND_DRUM, player))
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY), "control: he plays alone")
	him.hurtbox.take_hit(HitInfo.make(him.health.max_hp, HitInfo.KIND_DRUM, player))
	await physics_frames(3)


func test_the_stage_follows_the_fight() -> bool:
	var him := await _met()
	if him == null:
		check(false, "control: he conducts")
		await finish()
		return true
	var look := _look()
	check_eq(him.orchestra.live().size(), PalaceRooms.ORCHESTRA.size(), "each group on its stand")
	for kind: StringName in PalaceRooms.ORCHESTRA:
		check(arena.layout.blocks.has(PalaceRooms.ORCHESTRA[kind]), "%s: in the way of all" % kind)
	check(look != null and look.sound.visible, "the rings of sound round him")
	check_near(look.portal.aside(), 0.0, "stage 1: the curtain is drawn together")
	await _through_a_stage(him)
	check_eq(him.phase, 2, "control: stage 2")
	await game_seconds(3.0)
	check_near(look.portal.aside(), 1.0, "stage 2: it is open")
	check(look.sound.visible and not look.dark.visible, "the orchestra plays in the light")
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY), "control: it plays")
	await _through_a_stage(him)
	check(him.is_final(), "control: his finale")
	check(await _until(func() -> bool: return director.state == RunDirector.State.CLEARED), "he is gone, the room is cleared")
	await game_seconds(1.0)
	check(not look.dark.visible and not look.sound.visible, "the hall lit, no rings")
	await finish()
	return true
