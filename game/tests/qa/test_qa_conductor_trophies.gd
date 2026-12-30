## Acceptance, §8яф.24, §8щ.1: the Conductor's trophies in the game's own scene - he falls, his four are offered, the
## one chosen stands in the fourth slot, goes with the hero over the stairs onto the roof and works there; a new run
## begins without it.
extends "res://tests/qa/qa_base.gd"

const RUN_SEED := 1180
const SLOT := 3
## A fighting room of the tier the batons are lit in.
const ROOM := 2
const BATONS := &"six_batons"
## Rules §8яф.24: an overclocked shot lights three of the six, each +4 % of the hero's damage.
const SHOT_GAIN := 1.12


func cleanup() -> void:
	preload("res://run/alarm.gd").clear()
	Tiers.clear_numbers()
	super()


func _conductor() -> Conductor:
	for _i: int in 300:
		for enemy in waves.get_enemies():
			if enemy is Conductor:
				return enemy as Conductor
		await physics_frames(1)
	return null


func _interact() -> void:
	hold(&"interact")
	await physics_frames(4)
	release(&"interact")


## His fall, E at his trophy, the card `id` pressed. False when any of it failed.
func _win(id: StringName) -> bool:
	await start_main(RUN_SEED, {&"run/start_tier": 4.0, &"run/start_at_boss": 1.0, &"story/intro": 0.0})
	await past_the_entrance()
	no_hit_stop()
	player.health.invulnerable = true
	# «Шесть палочек» come only to an overclocked chamber (rules §8яяд.3).
	check(drum.drum.overclock(drum.drum.own_chamber()), "control: the chamber overclocked")
	Events.drum_changed.emit()
	var him := await _conductor()
	check(him != null, "control: the Conductor")
	if him == null:
		return false
	kill(him, HitInfo.KIND_AREA)
	var from := clock.now
	while director.trophy_pickup() == null and clock.now - from < 12.0:
		await physics_frames(1)
	var trophy := director.trophy_pickup()
	check(trophy != null, "§8щ.1 his trophy lies after his fall")
	if trophy == null:
		return false
	place_player(trophy.global_position + Vector3(0.0, 0.0, 1.0))
	await physics_frames(5)
	await _interact()
	await frames(3)
	var cards := overlay.screen(&"cards") as CardChoiceScreen
	check(cards.is_open(), "E: his cards")
	if not cards.is_open():
		return false
	var ids: Array[StringName] = []
	for card in cards.cards():
		var offered: StringName = card["id"]
		ids.append(offered)
	check_eq(ids.size(), 4, "§8яф.24 his four: %s" % str(ids))
	check(ids.has(id), "«%s» among them: %s" % [id, str(ids)])
	if not ids.has(id) or not cards.choose(ids.find(id)):
		return false
	await frames(3)
	return true


func _slots() -> Array[StringName]:
	return drum.trophy_slots()


## Off his stage, over the stairs, onto the roof.
func _to_the_roof() -> void:
	await game_seconds(6.0)
	check(await walk_through(next_door()), "up from his stage")
	await physics_frames(5)
	if director.on_stairs():
		RunSteps.answer_finds(director)
		var exit := director.basement_exit()
		place_player(exit.exit_from())
		await physics_frames(5)
		await _interact()
		await room_built()
	await past_the_entrance()
	check(director.on_roof() and not director.on_stairs(), "control: the roof")


func test_each_stands_goes_on_and_ends_with_the_run() -> bool:
	for id: StringName in ModuleDb.trophy_ids(TierDef.CONDUCTOR):
		if not await _win(id):
			await finish()
			continue
		check_eq(_slots()[SLOT], id, "«%s» in the fourth slot" % id)
		await _to_the_roof()
		check_eq(_slots()[SLOT], id, "«%s» still there on the roof" % id)
		await reload(RUN_SEED + 1, {&"run/start_tier": 1.0, &"run/start_at_boss": 0.0})
		check(_slots().all(func(slot: StringName) -> bool: return slot == &""), "«%s»: a new run without it: %s" % [id, _slots()])
		await finish()
	return true


## §8яф.24 «Шесть палочек» in a run of the fourth tier: lit by F on an overclocked chamber, kept through the door to
## the next room, all out by an enemy's blow there.
func test_the_batons_kept_through_a_door_and_out_by_a_blow() -> bool:
	await start_main(RUN_SEED, {&"run/start_tier": 4.0, &"story/intro": 0.0})
	no_hit_stop()
	player.health.invulnerable = true
	director.start_room(ROOM)
	await room_built()
	await game_seconds(1.0)
	check_eq(director.state, RunDirector.State.FIGHT, "control: a fight")
	check(drum.take_trophy(BATONS) == SLOT, "control: the batons in the fourth slot")
	var first: StringName = drum.drum.own_chamber()
	check(drum.drum.overclock(first), "control: «%s» in the first chamber overclocked" % first)
	var before := PlayerDamage.scale()
	await tap(&"drum_fire")
	await game_seconds(0.4)
	check(not fired.is_empty() and fired[0].overclocked and fired[0].outcome == Drum.OUT_MODULE, "control: F, an overclocked shot off")
	check_near(PlayerDamage.scale() / before, SHOT_GAIN, "three batons lit", 0.001)
	await clear_room(90.0)
	await game_seconds(1.0)
	check(await walk_through(next_door()), "control: on to the next room")
	await room_built()
	await past_the_entrance()
	check_near(PlayerDamage.scale() / before, SHOT_GAIN, "a door keeps them lit", 0.001)
	var foe := spawn(&"creep", player.global_position + Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	player.health.invulnerable = false
	player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, foe, Vector3.LEFT, 0.0))
	await physics_frames(2)
	check(not player_hits.is_empty(), "control: the blow reached him")
	check_near(PlayerDamage.scale() / before, 1.0, "his blow puts them all out", 0.001)
	await finish()
	return true
