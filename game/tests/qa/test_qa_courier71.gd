## Acceptance probe, rules §8ях.9/11а «Курьер» (task 71; the critic's bot, `.logs/critic/t71/sims/report.md` п. 4: in
## `t2_sewing_hall` the last Courier stood in CIRCLE 6+ s twice, 5.2-5.5 m off the hero who faced him, the room never
## ended in 180 s). Does it happen in tier 3's own places `t3_*`? In the real game: res://main.tscn, the director
## builds each place as a fighting room of tier 3 (its path's pool, the other places of it taken), the room's own
## waves stopped; a Courier comes in 6 m off the hero, the hero stands and keeps his face to him (as the bot: no back
## given); 20 s each from three spots of the room. Counted: his raids (WARN), his longest stand in CIRCLE (under
## 0.15 m a 0.5 s step).
## §8ях.9: «Кружит на 4.5-6 м»; a raid «раз в courier/every 3.5 с»; from behind (§8ях.11а courier/back_deg 110°); since
## d0ec36a4 (Q-43, found here and closed) §8ях.11а courier/patience 5 s without a raid - he raids from any side,
## courier/stuck_sec 3 s cut off - he is put at a way in. So: facing him, no stand of 6 s, and he raids.
extends "res://tests/qa/qa_base.gd"

const COURIER_SCENE := "res://enemies/courier.tscn"
const PLACES: Dictionary[StringName, StringName] = {
	&"t3_dept_hall": &"stairs", &"t3_reception": &"stairs", &"t3_meeting_hall": &"stairs",
	&"t3_archive": &"flats", &"t3_corridor_t": &"flats", &"t3_corridor_l": &"flats",
}
## The critic's п. 4: 6 s on the spot is a stand.
const STAND_SEC := 6.0
const PROBE_SEC := 20.0
const STEP := 0.5
const STILL := 0.15
const KNOBS := {
	&"run/structure": 1.0, &"run/tiers": 3.0, &"run/roof": 1.0, &"run/start_tier": 3.0, &"player/max_hp": 100000.0,
	&"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"decree/force": 0.0, &"t3/chief": 0.0,
}

var _report: Array[String] = []


## The place `id` built by the director as a fighting room of tier 3 (its path, the path's other places taken).
func _to_place(id: StringName) -> bool:
	var plan: TierPlan = director.run.tier
	for index in plan.size():
		if not [TierPlan.FIGHT, TierPlan.SKIRMISH].has(plan.type_of(index + 1)):
			continue
		director.run.path = PLACES[id]
		director.run.tier_used = {}
		for other: StringName in RoomTemplates.tier_pool(PLACES[id], 3):
			director.run.tier_used[TierPlan.room_key(other, true)] = true
			if other != id:
				director.run.tier_used[TierPlan.room_key(other, false)] = true
		director.run.room = index + 1
		director.call(&"_start_tier_room")
		await physics_frames(3)
		if arena.layout.id == id:
			return true
	return false


## Free floor spots of the room (the hero's body and 1 m round it), by a 1 m grid: the middle-most and two drawn.
func _spots(run_seed: int) -> Array[Vector3]:
	var free: Array[Vector3] = []
	var half: Vector2 = arena.layout.size * 0.5
	var x := -half.x + 2.0
	while x <= half.x - 2.0:
		var z := -half.y + 2.0
		while z <= half.y - 2.0:
			var ok := true
			for way: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				var at := arena.to_global(Vector3(x, 0.0, z) + way)
				ok = ok and not player.body_blocked_at(at) and not arena.over_pit(at, Player.BODY_RADIUS)
			if ok:
				free.append(arena.to_global(Vector3(x, 0.0, z)))
			z += 1.0
		x += 1.0
	var out: Array[Vector3] = []
	if free.is_empty():
		return out
	var middle := free[0]
	for at in free:
		middle = at if arena.to_local(at).length() < arena.to_local(middle).length() else middle
	out.append(middle)
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	for i in 2:
		out.append(free[rng.randi_range(0, free.size() - 1)])
	return out


## One Courier against the hero at `at`, his face to him (`back` - his back to him): [raids, the longest stand in
## CIRCLE (s), the distance at its end (m)].
func _one(at: Vector3, back: bool = false) -> Array:
	waves.stop()
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(3)
	place_player(at)
	var from := at
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var there := at + way * 6.0
		if not player.body_blocked_at(there) and arena.to_local(there).x == clampf(arena.to_local(there).x, -arena.layout.size.x / 2.0 + 0.6, arena.layout.size.x / 2.0 - 0.6) \
				and arena.to_local(there).z == clampf(arena.to_local(there).z, -arena.layout.size.y / 2.0 + 0.6, arena.layout.size.y / 2.0 - 0.6):
			from = there
			break
	var courier := (load(COURIER_SCENE) as PackedScene).instantiate() as Enemy
	courier.setup(player, arena.nav)
	courier.position = Vector3(from.x, 0.0, from.z)
	waves.add_child(courier)
	var raids := 0
	var stand := 0.0
	var longest := 0.0
	var off := 0.0
	var was_state := -1
	var last := courier.global_position
	var until := clock.now + PROBE_SEC
	var next := clock.now + STEP
	while clock.now < until and is_instance_valid(courier):
		var toward := courier.global_position - player.global_position
		aim_at(player.global_position - toward if back else courier.global_position)
		await physics_frames(1)
		var state := int(courier.get(&"state"))
		if state == 2 and was_state != 2:
			raids += 1
		was_state = state
		if clock.now >= next:
			next += STEP
			var moved := flat_distance(courier.global_position, last)
			last = courier.global_position
			stand = stand + STEP if state == 1 and moved < STILL else 0.0
			if stand > longest:
				longest = stand
				off = flat_distance(courier.global_position, player.global_position)
	if is_instance_valid(courier):
		courier.queue_free()
	await physics_frames(2)
	return [raids, longest, off]


func test_the_courier_on_his_ring_in_tier_3_s_places() -> bool:
	MetaStore.reach_tier(3)
	code_defaults = true
	await start_main(7131, KNOBS)
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
	for id: StringName in PLACES:
		var built := await _to_place(id)
		check(built, "control: the director builds %s" % id)
		if not built:
			continue
		var spots := _spots(hash(id))
		check(not spots.is_empty(), "control: free floor in %s" % id)
		for at in spots:
			var got: Array = await _one(at)
			var line := "%s at %s: raids %d, the longest stand %.1f s at %.1f m" % [id, arena.to_local(at).snapped(Vector3.ONE * 0.1), got[0], got[1], got[2]]
			check(float(got[1]) < STAND_SEC, "§8ях.11а courier/patience: no stand of 6 s facing the hero: %s" % line)
			check(int(got[0]) >= 1, "§8ях.11а courier/patience: facing the hero he still raids within 20 s: %s" % line)
			_report.append(line)
	print("QA courier71\n" + "\n".join(_report))
	await finish()
	return true
