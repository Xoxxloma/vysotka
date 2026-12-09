## Acceptance, rules 8c.15 (task 10, D-045; 85f78c6, 31fef61; the defaults the tier
## as it was): the pressure of the playtest's config.
## `tier/wave_next_share` 0.6 - the next wave once 60 % of the one before is killed
## (6 creeps: on the 4th, not the 3rd; 4 creeps of the vent: on the 3rd); `tier/wave_timeout` 20 - or 20 s after it
## came, for every wave of the tier, the horde too; the horde keeps its half.
## Defaults 1 and 45 before task 32 T1 (the whole wave or 45 s); 0.6 and 20 since (the author's balance, §8в.15).
## `tier/fight_healer` 1 - from the middle of the tier on, a healer in the second
## wave of a fight; before the middle none.
## `tier/late_specials` (the jumper and the kamikaze) waits: they are not in the code.
##
## The code (game-developer's 2bc0cc4): TierPlan's knobs, WaveDef.timeout,
## WaveDirector.wave_index, RunDirector.room_info (type, second_half). Until the code
## holds `tier/wave_next_share`, PENDING.
extends "res://tests/qa/qa_base.gd"

const TIER := {
	&"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"support/aura_heal": 0.0,
}


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, TIER.merged(knobs, true))
	no_hit_stop()
	await physics_frames(3)


func _live() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in waves.get_enemies():
		if is_instance_valid(node) and node is Enemy and not (node as Enemy).health.is_dead():
			out.append(node as Enemy)
	return out


## Waits until wave `index` has begun and its enemies have come in through the
## doors (no new one for 1 s, all stepped in); the time it began (its own clock,
## WaveDirector._wave_time, so a wave begun before the test looked counts right).
func _wave_in(index: int, limit: float = 60.0) -> float:
	var until := clock.now + limit
	while clock.now < until and int(waves.get(&"wave_index")) < index:
		await physics_frames(1)
	var began := clock.now - float(waves.get(&"_wave_time"))
	var count := -1
	var steady := clock.now
	var settle := clock.now + 6.0
	while clock.now < settle:
		await physics_frames(1)
		var live := _live()
		if live.size() != count:
			count = live.size()
			steady = clock.now
		elif count > 0 and clock.now - steady >= 1.0 and live.all(func(e: Enemy) -> bool: return e.is_active()):
			break
	return began


## The first room of the tier for these seeds is a fight (6 creeps, then 5 and 2
## shooters): the first of `seeds` that gives it.
func _fight_first(seeds: Array, knobs: Dictionary) -> bool:
	for run_seed: int in seeds:
		await _start(run_seed, knobs)
		var info: Dictionary = director.call(&"room_info")
		if info.get("type") == &"fight":
			return true
		await finish()
	return false


## 15: 0.6 - wave 2 does not come at 3 of 6 killed, comes at the 4th; the default 1 -
## not at 5 of 6, at the 6th.
func test_the_next_wave_comes_at_60_percent_killed() -> bool:
	if not awaits("tier/wave_next_share", "rules 8c.15: the waves' share"):
		return true
	# 0.6 the default since task 32 T1 (the author's balance, §8в.15; was 1.0): 0.6 by the game's own, 1.0 set.
	for row: Array in [[0.6, 3], [1.0, 5]]:
		var knobs := {&"tier/wave_timeout": 1000.0}
		if float(row[0]) >= 1.0:
			knobs[&"tier/wave_next_share"] = row[0]
		check(await _fight_first([10401, 10402, 10403, 10404, 10405, 10406], knobs), "control: a tier whose first room is a fight")
		await _wave_in(0)
		var first := _live()
		var n := first.size()
		check(n >= 3, "control: the fight's first wave has 3 or more (%d; 6 by 8a.4, times the path's factor)" % n)
		# The next comes once share x n are killed: one short of it - nothing.
		var hold := int(ceil(float(row[0]) * n - 0.0001)) - 1
		for i in mini(hold, n):
			kill(first[i])
		await game_seconds(1.5)
		check_eq(int(waves.get(&"wave_index")), 0, "§8c.15 share %.1f: %d of %d killed - no next wave yet" % [row[0], hold, n])
		if n > hold:
			kill(first[hold])
		var t0 := clock.now
		while clock.now - t0 < 2.0 and int(waves.get(&"wave_index")) < 1:
			await physics_frames(1)
		check_eq(int(waves.get(&"wave_index")), 1, "§8c.15 share %.1f: the %d-th of %d killed brings the next wave" % [row[0], hold + 1, n])
		await finish()
	return true


## 15 (85f78c6): 20 s after the first wave came, the second whatever is alive - the default since task 32 T1
## (was 45 s).
func test_the_next_wave_comes_20_s_after_the_one_before() -> bool:
	if not awaits("tier/wave_next_share", "rules 8c.15: the waves' timeout"):
		return true
	# 20 the default since task 32 T1 (the author's balance, §8в.15; was 45): 20 by the game's own, 45 set.
	for row: Array in [[20.0, false], [45.0, true]]:
		var knobs := {}
		if row[1]:
			knobs[&"tier/wave_timeout"] = row[0]
		check(await _fight_first([10411, 10412, 10413, 10414, 10415, 10416], knobs), "control: a tier whose first room is a fight")
		var began := await _wave_in(0)
		var came := await _wave_in(1, float(row[0]) + 5.0)
		check_eq(int(waves.get(&"wave_index")), 1, "control: the second wave came")
		check_near(came - began, float(row[0]), "§8c.15 with nobody killed the second wave comes %.0f s after the first" % row[0], 0.1)
		await finish()
	return true


## The roles in the wave director's enemies now.
func _roles() -> Array:
	var out: Array = []
	for enemy in _live():
		out.append(enemy.get_script().get_global_name())
	return out


## 15, 85f78c6: a walk of the tier - in every fight its second wave has a healer
## from the middle on (fight_healer 1), none before; the horde's waves come 20 s
## apart with nobody killed (the timeout for every wave of the tier).
func test_a_healer_in_the_late_fights_and_the_horde_on_20_s() -> bool:
	if not awaits("tier/fight_healer", "rules 8c.15: the healer and the horde"):
		return true
	await _start(10421, {&"tier/fight_healer": 1.0, &"tier/wave_timeout": 20.0, &"tier/wave_next_share": 0.6})
	var fights := {true: 0, false: 0}
	var horde_seen := false
	for room in 14:
		await physics_frames(3)
		var info: Dictionary = director.call(&"room_info")
		var type: StringName = info.get("type", &"")
		var late: bool = info.get("second_half", false)
		if type == &"fight":
			await _wave_in(0)
			for enemy in _live():
				kill(enemy)
			await _wave_in(1, 25.0)
			var has_healer := _roles().has(&"Support")
			check_eq(has_healer, late, "§8c.15 a fight %s the middle: a healer in its second wave %s (%s)" % ["past" if late else "before", "yes" if late else "no", _roles()])
			fights[late] = int(fights[late]) + 1
		elif type == &"horde":
			var began := await _wave_in(0)
			var came := await _wave_in(1, 25.0)
			check_near(came - began, 20.0, "§8c.15 (85f78c6) the horde's second wave 20 s after its first with nobody killed", 0.1)
			horde_seen = true
		if director.state == RunDirector.State.FIGHT:
			await clear_room(120.0)
		await physics_frames(5)
		if type == &"rest_boss":
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
	check(int(fights[true]) >= 1 and int(fights[false]) >= 1, "control: fights before and past the middle (%s)" % [fights])
	check(horde_seen, "control: the horde was met")
	await finish()
	return true


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""
