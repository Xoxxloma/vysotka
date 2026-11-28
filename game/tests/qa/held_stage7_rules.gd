## Stage 7 checks that fail on a defect of the game (docs/qa/stage7-acceptance.md).
## Held out of the run: the runner picks up test_*.gd only.
## To run them, copy this file as test_stage7_held.gd and use -Filter stage7_held.
extends "res://tests/qa/big_floor_case.gd"

const SEED := 271828
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")


## Q7-1. Rule 3: a wall between halls stops a blow. A heavy stands right behind
## the wall, the player against it on the other side, the doorways 8 m away.
func test_a_heavy_behind_the_wall_cannot_hit_the_player() -> bool:
	if not await start_run(SEED):
		return true
	for index in halls().size():
		kill_group(index)
	var start := start_hall()
	var rect := halls()[start].rect
	var x := NAN
	var probe := rect.position.x + 4.0
	while probe <= rect.end.x - 4.0 and is_nan(x):
		var solid := true
		for offset: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
			solid = solid and not arena.layout.is_free(Vector2(probe + offset, 0.0), 0.05)
		if solid and arena.layout.is_free(Vector2(probe, 1.0), 0.45) and arena.layout.is_free(Vector2(probe, -1.4), 0.75):
			x = probe
		probe += 0.5
	if is_nan(x):
		failures.append("arrangement: no stretch of wall 8 m away from every doorway")
		return true
	var stand := Vector3(x, 0.0, FloorComposer.WALL * 0.5 + 0.45)
	await place_player(stand.x, stand.z)
	var heavy := HEAVY_SCENE.instantiate() as Enemy
	heavy.setup(player, arena.nav)
	heavy.position = Vector3(x, 0.0, -(FloorComposer.WALL * 0.5 + heavy.body_radius + 0.1))
	main.add_child(heavy)
	var through := 0
	var seen := 0
	var moved := 0.0
	var from := heavy.position
	for tick in ticks_for(8.0):
		player.health.heal(99.0)
		player.global_position = stand
		await physics_frames(1)
		moved = maxf(moved, flat(heavy.global_position).distance_to(flat(from)))
		if player_hits.size() > seen:
			seen = player_hits.size()
			if heavy.global_position.z < -FloorComposer.WALL * 0.5:
				through += 1
	check_eq(through, 0, "3: a heavy on the other side of the wall does not hit the player through it (hits in 8 s)")
	check(moved > 3.0, "9: the heavy goes for a doorway instead of standing behind the wall (it moved %.1f m in 8 s)" % moved)
	return true
