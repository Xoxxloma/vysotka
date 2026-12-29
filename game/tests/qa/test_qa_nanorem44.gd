## Acceptance, rules 8yan.7: «Нанорем» heals at most upgrade/nanorem_room_cap a room, 30 again in the next room,
## the cap not grown by the power. The most health 400 (threshold 30 % at 120), the hero at 10: by its rate he
## would climb to 120, the cap stops him at 40. Its card's line: test_qa_upgrades.
extends "res://tests/qa/qa_base.gd"

## No harm at all (no blow pauses it); no psychosis bonus.
const QUIET := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
	&"player/max_hp": 400.0,
}
const CAP := 30.0
const LOW := 10.0
## Long enough for 30 at its slowest rate (1 a second) and a while past it.
const LONG := 50.0


## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
func pinned() -> Dictionary:
	return super().merged({&"upgrade/power": 1.0})


## `staged`: the waves stopped (the room stays in its fight - a stopped room never clears); else its waves killed
## and the room cleared, its doors open.
func _setup(run_seed: int, knobs: Dictionary = {}, staged: bool = true) -> void:
	await start_main(run_seed, QUIET.merged(knobs, true))
	no_hit_stop()
	if staged:
		await stage()
	else:
		await clear_room()
	director.run.upgrades[&"nanorem"] = 1
	await physics_frames(2)


## What it gives back from `from` in LONG s of a quiet room; the control that it did heal at its start.
func _healed_from(from: float, what: String) -> float:
	player.health.hp = from
	await game_seconds(5.0)
	check(player.health.hp > from + 1.0, "control (%s): «Нанорем» heals below its threshold: %.2f in 5 s" % [what, player.health.hp - from])
	await game_seconds(LONG - 5.0)
	return player.health.hp - from


## 30 a room: from 10 of 400 it stops at 40, not at the threshold's 120.
func test_it_heals_30_a_room_and_stops() -> bool:
	await _setup(4441)
	var healed := await _healed_from(LOW, "the room")
	check_near(healed, CAP, "§8ян.7 (task 44) «Нанорем» stops at 30 a room: %.2f healed in %.0f s" % [healed, LONG], 0.3)
	await finish()
	return true


## The cap is the room's: in the next room it gives 30 again. The first room cleared, its 30 given there.
func test_the_next_room_heals_30_again() -> bool:
	await _setup(4442, {}, false)
	var first := await _healed_from(LOW, "the first room")
	check_near(first, CAP, "control: 30 in the first room: %.2f" % first, 0.3)
	await physics_frames(8)
	var kind := &""
	RunSteps.answer_finds(director)
	for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
		if kind == &"" and door_of(k) != null:
			kind = k
	check(kind != &"" and await walk_through(kind), "control: into the next room")
	await physics_frames(3)
	await stage()
	var low := player.health.hp
	check(low < player.health.max_hp * 0.3 - CAP, "control: still well below the threshold: %.2f" % low)
	var second := await _healed_from(low, "the next room")
	check_near(second, CAP, "§8ян.7 (task 44) the next room: 30 again: %.2f" % second, 0.3)
	await finish()
	return true


## The power grows its rate, never its cap: the game's power is 1.5 (the tests above); at upgrade/power 2 still
## 30, not 60.
func test_the_cap_is_30_at_any_power() -> bool:
	await _setup(4443, {&"upgrade/power": 2.0})
	var healed := await _healed_from(LOW, "power 2")
	check_near(healed, CAP, "§8ян.7 (task 44) at power 2 the cap stays 30: %.2f" % healed, 0.3)
	await finish()
	return true
