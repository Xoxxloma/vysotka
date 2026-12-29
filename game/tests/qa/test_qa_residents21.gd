## Acceptance, rules §8ш: the residents' event rooms - one a tier, from room 4 (§8ш.1, §8ш.6); a deal's health
## price leaves at least 1 (§8ш.3); the stray thing only after breakthrough 2 (§8ш.3); the queue's fixed 40 scrap,
## its row grey under it (§8ш.6).
extends "res://tests/qa/qa_base.gd"

const EVENT_FROM := 4
const QUEUE_PRICE := 40
## §8ш.7: 500 seeds a tier.
const SEEDS := 500
const TIER := {
	&"tier/event_rooms": 1.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 200.0,
}


## §8ят: every skirmish of tier 1's plan `rooms` among its first tier/soft_rooms fighting rooms (and one at least).
static func _skirmishes_all_soft(rooms: Array) -> bool:
	var soft := roundi(game_knob(&"tier/soft_rooms"))
	var ordinal := 0
	var skirmishes := 0
	for room: Dictionary in rooms:
		var type := StringName(room.get("type", &""))
		if [&"skirmish", &"fight", &"horde", &"elite"].has(type):
			ordinal += 1
		if type == &"skirmish":
			skirmishes += 1
			if ordinal > soft:
				return false
	return skirmishes > 0 and soft > 0


## 1: the plans of 500 seeds on each tier - one event room from room 4; none only on tier 1 where every skirmish
## stands in its soft rooms (§8ят; R-3).
func test_an_event_room_from_room_4_one_a_tier() -> bool:
	knob(&"tier/event_rooms", 1.0)
	var problems: Array[String] = []
	var with_one := 0
	var soft_only := 0
	for tier: int in [1, 2]:
		for run_seed: int in SEEDS:
			var plan := TierPlan.build(9000 + run_seed, tier)
			var rooms: Array = plan.rooms
			var events: Array[int] = []
			for index in rooms.size():
				if StringName((rooms[index] as Dictionary).get("type", &"")) == &"event":
					events.append(index + 1)
			# §8ш.7: exactly one in every plan, from room 4; R-3: none where the skirmishes are all soft.
			var none_ok := events.is_empty() and tier == 1 and _skirmishes_all_soft(rooms)
			if none_ok:
				soft_only += 1
			elif events.size() != 1 or events[0] < EVENT_FROM:
				if problems.size() < 6:
					problems.append("tier %d seed %d: events at rooms %s" % [tier, 9000 + run_seed, events])
			if events.size() == 1:
				with_one += 1
	unknob(&"tier/event_rooms")
	check_eq(with_one + soft_only, SEEDS * 2, "§8ш.7 every plan has its event room but R-3's")
	check(soft_only > 0 and soft_only * 5 < SEEDS, "control: R-3's plans few on tier 1: %d of %d" % [soft_only, SEEDS])
	check(problems.is_empty(), "§8ш.1, §8ш.7 (M1) exactly one event a tier, not before room 4: %s" % [problems])
	return true


## 3: the stray thing in the pool only from breakthrough 2 on, on either tier.
func test_the_stray_thing_only_after_breakthrough_2() -> bool:
	for tier: int in [1, 2]:
		for breakthroughs: int in 5:
			var pool: Array = ResidentEvents.pool(tier, {}, breakthroughs)
			if breakthroughs < 2:
				check(not pool.has(&"stray_thing"), "§8ш.3 (M3) tier %d, breakthroughs %d: no stray thing: %s" % [tier, breakthroughs, pool])
			else:
				check(pool.has(&"stray_thing"), "§8ш.3 tier %d, breakthroughs %d: the stray thing may come" % [tier, breakthroughs])
	return true


## Tier 1 walked till its event room (its event `id` set ahead), the seeds from `first_seed` in
## turn (a plan with no skirmish from room 4 has none): true in it, the resident there.
func _to_the_event(first_seed: int, id: StringName) -> bool:
	for attempt in 6:
		await start_main(first_seed + attempt, TIER)
		no_hit_stop()
		director.set(&"next_event", id)
		for room in 9:
			await physics_frames(3)
			if StringName(director.room_info().type) == &"event":
				var until := clock.now + 2.0
				while director.resident() == null and clock.now < until:
					await physics_frames(1)
				return director.resident() != null
			await clear_room(60.0)
			await physics_frames(5)
			var kind := &""
			RunSteps.answer_finds(director)
			for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
				if door_of(k) != null:
					kind = k
					break
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	return false


## 3 with 6: the granny's help costs 25 health - a hero with 10 is left with 1, not killed.
func test_a_health_price_never_kills() -> bool:
	check(await _to_the_event(21951, &"granny"), "control: the granny's event room")
	if director.resident() == null:
		await finish()
		return true
	player.set_casing(0)
	player.health.apply_hit(HitInfo.make(player.health.hp - 10.0, HitInfo.KIND_AREA))
	await physics_frames(3)
	check_near(player.health.hp, 10.0, "control: the hero down to 10", 0.5)
	var dead_before := player.health.is_dead()
	check(director.services.events.choose_event(&"opt_1"), "control: the granny's help chosen")
	await physics_frames(5)
	check(not dead_before and not player.health.is_dead(), "§8ш.3 (M2) the price never kills")
	check_near(player.health.hp, 1.0, "§8ш.3 (M2) 25 off 10 leaves 1, not less", 0.01)
	await finish()
	return true


## 6 with 11: the queue's fixed 40 - with 40 it is paid, with 39 it is on trust: a wave more, the scrap untouched.
func test_the_queue_under_40_is_on_trust() -> bool:
	check(await _to_the_event(21952, &"queue"), "control: the queue's event room")
	if director.resident() == null:
		await finish()
		return true
	director.run.scrap = QUEUE_PRICE
	var paid: String = director.services.events.event_rows()[0]["text"]
	check(paid.contains("−%d лома" % QUEUE_PRICE), "§8ш.6 with 40 the place is bought: «%s»" % paid)
	director.run.scrap = QUEUE_PRICE - 1
	var row := director.services.events.event_rows()[0]
	var owed: String = row["text"]
	check(row["on"] and owed.contains("в долг"), "§8ш.11 (M4) 39 of the run's scrap: on trust: «%s»" % owed)
	check(director.services.events.choose_event(&"opt_1"), "taken")
	await physics_frames(3)
	check_eq([director.run.scrap, director.run.extra_waves], [QUEUE_PRICE - 1, 1], "§8ш.11 no scrap for it, a wave more due")
	await finish()
	return true
