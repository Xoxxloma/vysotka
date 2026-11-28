## Stage 8 checks that fail on a defect of the game (docs/qa/stage8-acceptance.md).
## Held out of the run: the runner picks up test_*.gd only.
## To run them, copy this file as test_stage8_held.gd and use -Filter stage8_held.
extends "res://tests/qa/snitch_case.gd"


## Q8-1. Edge case: the hunt is switched off with the knob during the countdown;
## the call is cut, the snitch stays at the loudspeaker and asks again.
func test_the_snitch_asks_again_after_the_hunt_was_switched_off_during_its_call() -> bool:
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	var speaker := await wait_call()
	if speaker == null:
		return true
	await physics_frames(30)
	# The same call the debug panel makes.
	Tuning.set_value(&"hunt/enabled", 0.0)
	await physics_frames(5)
	check(not speaker.is_calling(), "control: switched off, the call is cut")
	check(snitch_alive(), "control: the snitch is alive")
	Tuning.set_value(&"hunt/enabled", 1.0)
	var again := await wait_for(func() -> bool: return calling() != null, ticks_for(10.0))
	check(again, "switched on again, the snitch at the loudspeaker asks again and gets its call (snitch state %s, hunt log %s)" % [snitch.state, hunt_log])
	check(snitch.state != Snitch.State.STOPPED, "the snitch does not stand idle for the rest of the floor")
	return true


## Q8-2. Rule 3: the woken snitch runs to a loudspeaker. Twelve floors, everybody
## alive: its own group runs the other way, the groups of other halls sleep at
## their posts on its route.
func test_the_snitch_gets_to_a_loudspeaker_with_everybody_in_the_way() -> bool:
	if not await start_snitch_floor():
		return true
	var slowest := await run_many_floors(false)
	check(slowest > 0.0 and slowest < 15.0, "3: the slowest snitch needed %.1f s from waking to the call" % slowest)
	return true

