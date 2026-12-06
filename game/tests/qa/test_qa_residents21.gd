## Acceptance, rules 8sh with the critic's 8sh.6 (task 21, idea 10, D-067; game-developer's
## a8f959e, bc279b5, 921e3df): the residents' event rooms.
## 1: an event room in place of a skirmish, not in the first 3 rooms, one a tier (tier/event_rooms
##    1; TestCase 0).
## 3: a deal's price never kills - a health price leaves at least 1.
## 3: the stray thing only after breakthrough 2.
## 6: the queue a fixed 40 of the run's scrap - with less, its row grey (not taken).
## Mutations (the lead): an event room before room 4 or two on a tier; a health price taking the
## hero below 1; the stray thing offered before breakthrough 2; the queue's row not grey under 40.
## The code by name: TierPlan.build(seed, tier) (rooms' type &"event"), ResidentEvents.pool(tier,
## met, breakthroughs), RunDirector.next_event, resident(), event_rows() ({id, text, on}),
## choose_event(id).
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name ResidentEvents"
const EVENT_FROM := 4
const QUEUE_PRICE := 40
const GRANNY_HP := 25.0
## §8ш.7: 500 seeds a tier.
const SEEDS := 500
const TIER := {
	&"run/structure": 1.0, &"tier/event_rooms": 1.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 200.0,
	&"psychosis/bonus_max": 0.0,
}


## 1: the plans of 200 seeds on each tier - at most one event room, never before room 4; some
## plans have one (M1).
func test_an_event_room_from_room_4_one_a_tier() -> bool:
	if not awaits_text(MARK, "rules 8sh.1: the event rooms"):
		return true
	knob(&"tier/event_rooms", 1.0)
	var problems: Array[String] = []
	var with_one := 0
	for tier in [1, 2]:
		for run_seed in SEEDS:
			var plan: Variant = (TierPlan as Script).call(&"build", 9000 + run_seed, tier)
			var rooms: Array = plan.get(&"rooms")
			var events: Array[int] = []
			for index in rooms.size():
				if StringName((rooms[index] as Dictionary).get("type", &"")) == &"event":
					events.append(index + 1)
			# §8ш.7 (the critic's play-review): exactly one in every plan, from room 4.
			if events.size() != 1 or events[0] < EVENT_FROM:
				if problems.size() < 6:
					problems.append("tier %d seed %d: events at rooms %s" % [tier, 9000 + run_seed, events])
			if events.size() == 1:
				with_one += 1
	unknob(&"tier/event_rooms")
	check_eq(with_one, SEEDS * 2, "§8ш.7 every plan has its event room")
	check(problems.is_empty(), "§8ш.1, §8ш.7 (M1) exactly one event a tier, not before room 4: %s" % [problems])
	return true


## 3: the stray thing in the pool only from breakthrough 2 on, on either tier (M3).
func test_the_stray_thing_only_after_breakthrough_2() -> bool:
	if not awaits_text(MARK, "rules 8sh.3: the stray thing"):
		return true
	for tier in [1, 2]:
		for breakthroughs in 5:
			var pool: Array = (ResidentEvents as Script).call(&"pool", tier, {}, breakthroughs)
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
			if StringName(director.room_info().get("type", &"")) == &"event":
				var until := clock.now + 2.0
				while director.call(&"resident") == null and clock.now < until:
					await physics_frames(1)
				return director.call(&"resident") != null
			await clear_room(60.0)
			await physics_frames(5)
			var kind := &""
			for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
				if door_of(k) != null:
					kind = k
					break
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	return false


## 3 with 6: the granny's help costs 25 health - a hero with 10 is left with 1, not killed (M2).
func test_a_health_price_never_kills() -> bool:
	if not awaits_text(MARK, "rules 8sh.3: a deal's price"):
		return true
	check(await _to_the_event(21951, &"granny"), "control: the granny's event room")
	if director.call(&"resident") == null:
		await finish()
		return true
	player.set_casing(0)
	player.health.apply_hit(HitInfo.make(player.health.hp - 10.0, HitInfo.KIND_AREA))
	await physics_frames(3)
	check_near(player.health.hp, 10.0, "control: the hero down to 10", 0.5)
	var dead_before := player.health.is_dead()
	check(bool(director.call(&"choose_event", &"opt_1")), "control: the granny's help chosen")
	await physics_frames(5)
	check(not dead_before and not player.health.is_dead(), "§8ш.3 (M2) the price never kills")
	check_near(player.health.hp, 1.0, "§8ш.3 (M2) 25 off 10 leaves 1, not less", 0.01)
	await finish()
	return true


## 6: the queue's fixed 40 - with 39 its row grey and not taken; with 40 it is on (M4).
func test_the_queue_s_row_grey_under_40() -> bool:
	if not awaits_text(MARK, "rules 8sh.6: the queue"):
		return true
	check(await _to_the_event(21952, &"queue"), "control: the queue's event room")
	if director.call(&"resident") == null:
		await finish()
		return true
	director.run.scrap = QUEUE_PRICE - 1
	var rows: Array = director.call(&"event_rows")
	check(not rows.is_empty(), "control: the queue's rows")
	if not rows.is_empty():
		check(not bool((rows[0] as Dictionary).get("on", true)), "§8ш.6 (M4) 39 of the run's scrap: the queue's row grey")
		var scrap := int(director.run.scrap)
		director.call(&"choose_event", &"opt_1")
		await physics_frames(3)
		check_eq(int(director.run.scrap), scrap, "§8ш.6 a grey row takes nothing")
	director.run.scrap = QUEUE_PRICE
	rows = director.call(&"event_rows")
	if not rows.is_empty():
		check(bool((rows[0] as Dictionary).get("on", false)), "§8ш.6 with 40 the queue's row on")
	await finish()
	return true
