## The live run as the run's services see it (RunLive): a stand-in's answers are its defaults - no room, no rewards, no
## tier, no drum, no knob, no price; its state set is told once, the same state again not at all.
extends TestCase

const RUN_LIVE := preload("res://run/run_live.gd")


func test_a_stand_in_answers_by_its_defaults() -> bool:
	var live := add_node(RUN_LIVE.new()) as RUN_LIVE
	check_eq(live.room_type(), &"", "no room")
	check(not live.rewards_on() and not live.has_drum() and not live.in_basement(), "no rewards, no drum, no basement")
	check_eq(live.tier_number(), 0, "no tier")
	check_eq(live.last_tier(), 0, "no last tier")
	check_eq(live.tuned(&"room/heal"), 0.0, "no knob of its own")
	check_eq(live.price(&"meta/hp_price"), 0, "no price")
	return true


func test_its_state_set_is_told_once() -> bool:
	var live := add_node(RUN_LIVE.new()) as RUN_LIVE
	var told: Array[RUN_LIVE.State] = []
	live.state_changed.connect(func(state: RUN_LIVE.State) -> void: told.append(state))
	live.set_state(RUN_LIVE.State.FIGHT)
	live.set_state(RUN_LIVE.State.FIGHT)
	live.set_state(RUN_LIVE.State.CLEARED)
	check_eq(live.state, RUN_LIVE.State.CLEARED, "the state as set")
	check_eq(told, [RUN_LIVE.State.FIGHT, RUN_LIVE.State.CLEARED] as Array[RUN_LIVE.State], "told once each, not twice")
	return true
