## Acceptance of tiers 3 and 4: their own residents are met in a run, nobody from below (rules §8ш.10), and the
## things of the real world stand in their rooms from breakthrough 3 on, in nobody's way (§8н.11).
extends "res://tests/qa/qa_base.gd"

const RUN_SEED := 1180
const UPPER: Array[int] = [3, 4]
const BREAKTHROUGHS_MOST := 4
## §8н.11: «после прорыва 3».
const THINGS_FROM := 3
## The rooms walked: a decree's takes none, so more than one.
const ROOMS := 4


func _on_tier(tier: int, breakthroughs: int, knobs: Dictionary = {}) -> void:
	MetaPerks.open_tier(tier)
	MetaStore.set_breakthroughs(breakthroughs)
	var with := {&"run/start_tier": float(tier), &"story/intro": 0.0}
	with.merge(knobs)
	await start_main(RUN_SEED + tier, with)
	no_hit_stop()
	player.health.invulnerable = true


## Off the stairs before the tier: E at their way up, as the player goes.
func _up_the_stairs() -> void:
	RunSteps.answer_finds(director)
	place_player(director.basement_exit().exit_from())
	await physics_frames(5)
	hold(&"interact")
	await physics_frames(4)
	release(&"interact")
	await room_built()
	check_eq(director.run.room, 1, "control: tier %d's first room" % director.run.level)


## §8ш.10: a tier's own drawn and met, a thing of no tier beside them (§8ш.5).
func test_the_upper_residents_are_met_on_their_own_tiers() -> bool:
	for tier: int in [1, 2, 3, 4]:
		for breakthroughs: int in BREAKTHROUGHS_MOST + 1:
			var pool := ResidentEvents.pool(tier, {}, breakthroughs)
			check(not pool.is_empty(), "tier %d, %d breakthroughs: somebody to meet" % [tier, breakthroughs])
			for id in pool:
				check([tier, 0].has(ResidentEvents.def(id).tier), "§8ш.10 tier %d, %d breakthroughs: «%s» lives elsewhere" % [tier, breakthroughs, id])
	for tier in UPPER:
		await _on_tier(tier, BREAKTHROUGHS_MOST)
		for index: int in director.plan().size():
			if director.plan().type_of(index + 1) == Tiers.EVENT:
				director.start_room(index + 1)
				await room_built()
				var deal := director.services.events.deal
				check(deal != null and [tier, 0].has(deal.def.tier), "§8ш.10 tier %d's event room: %s" % [tier, deal.def.id if deal != null else &"empty"])
		await finish()
	return true


## §8н.11: none before the third breakthrough; after it the first room with one is fought and left by its door.
func test_the_real_things_in_the_rooms_of_the_upper_tiers() -> bool:
	for tier in UPPER:
		for breakthroughs: int in [THINGS_FROM - 1, THINGS_FROM]:
			# The share up, so that every room is due one: what the seed's rooms alone would leave to luck.
			await _on_tier(tier, breakthroughs, {&"reality/per_tier": 99.0})
			await _up_the_stairs()
			var stood := false
			for _room: int in ROOMS:
				stood = not director.run.reality.is_empty()
				var told := "%d breakthroughs, %s, %s" % [breakthroughs, room_label(), director.run.reality]
				await clear_room(60.0)
				await physics_frames(5)
				check(await walk_through(next_door()), "%s: out by its door" % told)
				if stood:
					break
			check_eq(stood, breakthroughs >= THINGS_FROM, "§8н.11 tier %d, %d breakthroughs: a thing in the first %d rooms" % [tier, breakthroughs, ROOMS])
			await finish()
	return true
