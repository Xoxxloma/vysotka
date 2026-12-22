## R-57 (rules §8г.20, task 12): the vents borrow no place of their neighbours -
## a stairs' or a flat's room with flat doors is no duct; the fork offers them
## only while their own free places are no fewer than the rooms of the stretch
## after it (one less when the vents take a skirmish out of it).
extends TestCase


func cleanup() -> void:
	super.cleanup()
	_defaults()


## TierPlan's knobs at their defaults - each read first (TierPlan.tuned registers it), so a knob no
## code has read yet is not left waiting for its key.
func _defaults() -> void:
	for key: StringName in TierPlan.TUNING:
		TierPlan.tuned(key)
		Tuning.set_value(key, TierPlan.TUNING[key])


## Every place of the vents but `left` used.
func _used_but(left: int) -> Dictionary:
	var used := {}
	var keep := left
	for template in TierPlan.pool(Tiers.VENT):
		for mirrored: bool in [false, true]:
			if keep > 0:
				keep -= 1
				continue
			used[TierPlan.room_key(template, mirrored)] = true
	return used


## A plan whose first fork has a stretch of fighting rooms after it.
func _plan() -> TierPlan:
	for seed_value in 200:
		var plan := TierPlan.build(seed_value)
		var forks := plan.forks()
		if not forks.is_empty() and plan.vent_rooms(forks[0], false) >= 2:
			return plan
	return null


func test_the_vents_borrow_nothing() -> bool:
	_defaults()
	check(TierPlan.NEIGHBOURS[Tiers.VENT].is_empty(), "R-57 no neighbour of the vents")
	check(not TierPlan.NEIGHBOURS[Tiers.STAIRS].is_empty() and not TierPlan.NEIGHBOURS[Tiers.FLATS].is_empty(), "§8а.8 the stairs and the flats still borrow")
	var places := TierPlan.pool(Tiers.VENT).size() * 2
	check_eq(TierPlan.free_places(Tiers.VENT, {}), places, "a plain and a mirrored version, each a place")
	var rng := RandomNumberGenerator.new()
	rng.seed = 57
	var used := {}
	for i in places:
		var pick := TierPlan.pick_room(Tiers.VENT, used, rng)
		check_eq(pick["path"], Tiers.VENT, "R-57 pick %d: the vents' own place" % (i + 1))
		used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
		check_eq(TierPlan.free_places(Tiers.VENT, used), places - i - 1, "one place fewer")
	return true


func test_the_fork_offers_no_vents_when_their_places_run_short() -> bool:
	_defaults()
	var plan := _plan()
	check(plan != null, "a plan with a fork")
	if plan == null:
		return true
	var after: int = plan.forks()[0]
	var need := plan.vent_rooms(after, false)
	check(not plan.vent_fits(after, _used_but(need - 1), false), "R-57 %d free for %d rooms: no" % [need - 1, need])
	check(plan.vent_fits(after, _used_but(need), false), "R-57 %d free for %d rooms: yes" % [need, need])
	var director := RunDirector.new()
	var run := RunState.new()
	run.run_seed = 5
	run.tier = plan
	run.room = after
	director.run = run
	var edits := director.rewards_on()
	var short := plan.vent_rooms(after, edits) - 1
	run.tier_used = _used_but(short)
	for places in [2, 3]:
		check(not director.fork_paths(places).has(Tiers.VENT), "R-57 the fork (%d doors): no vents with %d places left" % [places, short])
	run.tier_used = _used_but(short + 1)
	check(director.fork_paths(3).has(Tiers.VENT), "R-57 enough places: the vents offered")
	run.tier_used = {}
	check_eq(director.fork_paths(3), Tiers.PATHS, "a fresh run: all three ways")
	director.free()
	return true


## The vents take a skirmish out of their stretch (§8б.18): that room takes no place.
func test_a_skirmish_the_vents_take_out_needs_no_place() -> bool:
	_defaults()
	for seed_value in 200:
		var plan := TierPlan.build(seed_value)
		for after in plan.forks():
			var edit := plan.plan_fork(after, [Tiers.VENT], RandomNumberGenerator.new())[Tiers.VENT] as Dictionary
			var plain := plan.vent_rooms(after, false)
			var edited := plan.vent_rooms(after, true)
			if edit["edit"] == TierPlan.EDIT_REMOVE:
				check_eq(edited, plain - 1, "R-57 seed %d fork %d: the skirmish taken out takes no place" % [seed_value, after])
			else:
				check_eq(edited, plain, "R-57 seed %d fork %d: nothing taken out" % [seed_value, after])
	return true
