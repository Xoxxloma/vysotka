## The Conductor's room in the game's own run (run/bosses/conductor_room.gd): his orchestra on its stands in everybody's
## way, and the stage's look told of the fight - the rings by the groups that play, the curtain from stage 2 on, the
## last stage's dark with one light on him.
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
			if enemy is Conductor and (enemy as Conductor).state == Conductor.State.PHRASE:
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


## A group broken in his phrase, then he is hit to his threshold: the stage's round goes, the next one begins.
func _next_stage(him: Conductor) -> bool:
	var was := him.phase
	await _until(func() -> bool: return him.state == Conductor.State.PHRASE)
	kill(him.orchestra.sections[Conductor.LINKS.STRINGS], HitInfo.KIND_AREA)
	await physics_frames(3)
	him.hurtbox.take_hit(HitInfo.make(him.health.max_hp, HitInfo.KIND_DRUM, player))
	return await _until(func() -> bool: return him.phase > was)


func test_the_stage_follows_the_fight() -> bool:
	var him := await _met()
	if him == null:
		check(false, "control: he conducts")
		return true
	var look := _look()
	check_eq(him.orchestra.live().size(), PalaceRooms.ORCHESTRA.size(), "each group on its stand")
	for kind: StringName in PalaceRooms.ORCHESTRA:
		check(arena.layout.blocks.has(PalaceRooms.ORCHESTRA[kind]), "%s: in the way of all" % kind)
	check(look != null and look.sound.visible, "the rings of sound round him")
	check_near(look.portal.aside(), 0.0, "stage 1: the curtain is drawn together")
	check(await _next_stage(him), "control: stage 2")
	await game_seconds(3.0)
	check_near(look.portal.aside(), 1.0, "stage 2: it is open")
	check(look.sound.visible and not look.dark.visible, "the orchestra plays in the light")
	check(await _next_stage(him), "control: stage 3")
	await game_seconds(3.0)
	check_near(look.portal.aside(), 1.0, "stage 3: open still")
	check(not look.sound.visible, "no orchestra, no rings")
	check(look.dark.visible and Flat.distance(look.dark.global_position, him.global_position) < 2.0, "one light, on him")
	await _after_the_fight(him)
	return true


## Beaten, he leaves the hall lit, and nothing of his stage stands in the room after it.
func _after_the_fight(him: Conductor) -> void:
	him.orchestra.chandelier.lay(arena.to_global(Vector3.ZERO), 1.0)
	check(await _until(func() -> bool:
		if him.state == Conductor.State.SOLO:
			him.hurtbox.take_hit(HitInfo.make(him.health.max_hp, HitInfo.KIND_DRUM, player))
		return him.is_final()), "control: his finale")
	check(await _until(func() -> bool: return director.state == RunDirector.State.CLEARED), "control: he is gone")
	await game_seconds(1.0)
	check(not _look().dark.visible, "the lights are up again")
	arena.build(RoomTemplates.make(RoomTemplates.STAIRWAY))
	await physics_frames(2)
	check(tree.root.find_children("FallenChandelier*", "StaticBody3D", true, false).is_empty(), "the fallen chandelier's body goes with its room")
