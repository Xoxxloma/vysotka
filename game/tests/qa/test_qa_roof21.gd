## Acceptance, rules §8f: the roof and the Housekeeper's core - no damage while an antenna stands (3); 25 s after
## the last fell two rise at half health (3, 8); the parapet's gaps a wall for the hero (2, 8).
extends "res://tests/qa/qa_base.gd"

const ON_THE_ROOF := {
	&"run/tiers": 2.0, &"run/roof": 1.0, &"run/start_tier": 3.0,
	&"roof/intro": 0.0, &"wave/spawn_telegraph": 0.0, &"player/max_hp": 100000.0,
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
}
const REBUILD_SEC := 25.0
const REBUILD_COUNT := 2
const ANTENNA_HP := 400.0
const REBUILD_SHARE := 0.5
const DASH := 3.5


## Up the roof's stairs by E: true on the roof (its room 1).
func _up_the_stairs() -> bool:
	RunSteps.answer_finds(director)
	var exit: Node3D = director.basement_exit()
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await room_built()
	return int(director.run.room) == 1


## On the roof, its fight on: its core, or null.
func _on_the_roof(run_seed: int) -> Node:
	MetaStore.reach_tier(3)
	await start_main(run_seed, ON_THE_ROOF)
	no_hit_stop()
	await physics_frames(5)
	if not await _up_the_stairs():
		return null
	player.health.invulnerable = true
	var core: Node = null
	var until := clock.now + 5.0
	while core == null and clock.now < until:
		await physics_frames(1)
		core = director.house_core()
	return core


func _standing(core: Node) -> Array:
	return (core as HouseCore).standing()


## 3: shielded while an antenna stands - a blow takes nothing; all down - the blow takes.
func test_the_core_takes_nothing_while_an_antenna_stands() -> bool:
	var core := await _on_the_roof(21901)
	check(core != null, "control: on the roof, its core")
	if core == null:
		await finish()
		return true
	var antennas := _standing(core)
	check_eq(antennas.size(), 3, "§8ф.2 three antennas round the core")
	var health := core.get(&"health") as Health
	var hp := health.hp
	(core.get(&"hurtbox") as Hurtbox).take_hit(HitInfo.make(100.0, HitInfo.KIND_MELEE, player))
	await physics_frames(3)
	check_near(health.hp, hp, "§8ф.3 (M4) the core takes nothing while an antenna stands", 0.01)
	# The antennas down, one by one: still shielded till the last.
	for index in antennas.size():
		kill(antennas[index])
		await physics_frames(3)
		if index < antennas.size() - 1:
			hp = health.hp
			(core.get(&"hurtbox") as Hurtbox).take_hit(HitInfo.make(100.0, HitInfo.KIND_MELEE, player))
			await physics_frames(3)
			check_near(health.hp, hp, "§8ф.3 (M4) %d antenna(s) left: the core takes nothing" % (antennas.size() - 1 - index), 0.01)
	hp = health.hp
	(core.get(&"hurtbox") as Hurtbox).take_hit(HitInfo.make(100.0, HitInfo.KIND_MELEE, player))
	await physics_frames(3)
	check(health.hp < hp, "§8ф.3 all antennas down: the core takes the blow: %.0f -> %.0f" % [hp, health.hp])
	await finish()
	return true


## 3 with 8: 25 s after the last antenna fell (the core alive), two rise at half health.
func test_two_antennas_rise_after_25_s() -> bool:
	var core := await _on_the_roof(21902)
	check(core != null, "control: on the roof, its core")
	if core == null:
		await finish()
		return true
	for antenna: Node in _standing(core):
		kill(antenna)
		await physics_frames(2)
	await physics_frames(3)
	check(_standing(core).is_empty(), "control: all antennas down")
	var down_at := clock.now
	var until := down_at + REBUILD_SEC + 3.0
	while _standing(core).is_empty() and clock.now < until:
		await physics_frames(1)
	var risen := _standing(core)
	check_eq(risen.size(), REBUILD_COUNT, "§8ф.3 (M5) two antennas rise again")
	check_near(clock.now - down_at, REBUILD_SEC, "§8ф.3 (M5) 25 s after the last fell", 0.2)
	for antenna: Node in risen:
		check_near((antenna.get(&"health") as Health).hp, ANTENNA_HP * REBUILD_SHARE, "§8ф.3, §8ф.8 a risen antenna with half health (200)", 0.5)
	await finish()
	return true


## 2 with 8: the hero dashing and walking into a gap of the parapet never falls off.
func test_the_hero_never_falls_through_a_gap() -> bool:
	var core := await _on_the_roof(21903)
	check(core != null, "control: on the roof")
	if core == null:
		await finish()
		return true
	var gaps: Array = arena.layout.drops
	check(gaps.size() >= 5, "§8ф.8 the parapet's gaps (5-6): %d" % gaps.size())
	var falls := [0]
	var on_fell := func(_at: Vector3) -> void: falls[0] += 1
	Events.player_fell.connect(on_fell)
	var half: Vector2 = arena.layout.size * 0.5
	var out_of: Array[String] = []
	for gap: Rect2 in gaps.slice(0, 3):
		var middle := Vector3(gap.get_center().x, 0.0, gap.get_center().y)
		var outward := Vector3(middle.x, 0.0, middle.z).normalized()
		var start := arena.to_global(middle - outward * 2.5)
		place_player(start)
		aim(outward)
		await physics_frames(3)
		var action := move_action(outward)
		hold(action)
		Input.action_press(&"dash")
		await physics_frames(3)
		Input.action_release(&"dash")
		await game_seconds(1.5)
		release(action)
		var at := arena.to_local(player.global_position)
		if absf(at.x) > half.x + 0.3 or absf(at.z) > half.y + 0.3:
			out_of.append("gap %s: the hero at %s" % [gap, at])
	Events.player_fell.disconnect(on_fell)
	check_eq(int(falls[0]), 0, "§8ф.8 (M6) the hero never falls through a gap of the parapet")
	check(out_of.is_empty(), "§8ф.8 (M6) the hero kept on the roof: %s" % [out_of])
	await finish()
	return true
