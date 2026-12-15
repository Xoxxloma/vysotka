## Task 48.3 (the author's run 548821, tier 1, room 9 - corridor_t: «9 раунд 1
## яруса, слева вверху ОПЯТЬ застряли враги, в 10 раз уже»; task 42's «враги
## столкнулись в левом верхнем углу и не бегут на меня»). The replay of his room
## (the director's own build, his wave): the wave's last shooter pinned in the
## stem's corner by two healers walking into it - the middle of their crowd -
## all three pushing for good, the wave unending. Then: no enemy stands 6 s and
## more neither coming nor attacking (a sweep of the place and its mirror):
## - a healer stops at the edge of the one it keeps by, never walks into it;
## - a walk held by enemies' bodies, far from the hero, passes through them
##   (EnemyUnstuck._unjam) - the crowd round him keeps its bodies as before;
## - a shooter backed against a wall, its way back no way, stands and shoots.
extends "res://tests/qa/qa_base.gd"

## How long the pinned one takes to be out at most.
const OUT_SEC := 6.0
## The replay's places (corridor_t mirrored; the copy's sweep, seed 548821, room 9).
const PINNED_AT := Vector3(-1.6, 0.0, 10.6)
const HEALERS_AT: Array[Vector3] = [Vector3(-1.0, 0.0, 10.1), Vector3(-1.6, 0.0, 9.4)]
const HERO_FAR := Vector3(-3.8, 0.0, -5.8)
## Bodies that press each other deeper than this: walked into.
const PRESSED := 0.12


func _room(mirrored: bool) -> void:
	await start_main(48003, {&"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await stage()
	arena.build(RoomTemplates.make(&"corridor_t", mirrored, AssemblyPicks.new(), 548821))
	await physics_frames(3)
	var health := player.get_node(^"Health") as Health
	health.invulnerable = true


## How deep `a` and `b` press into each other (their bodies' sum less their distance).
static func _press(a: Enemy, b: Enemy) -> float:
	return a.body_radius + b.body_radius - Enemy.flat_distance(a.global_position, b.global_position)


func test_healers_never_pin_the_last_one_in_a_corner() -> bool:
	await _room(true)
	place_player(HERO_FAR)
	var shooter := spawn(&"shooter", PINNED_AT, true)
	var healers: Array[Enemy] = [spawn(&"support", HEALERS_AT[0], true), spawn(&"support", HEALERS_AT[1], true)]
	await physics_frames(2)
	var from := shooter.distance_to_target()
	var deepest := 0.0
	var waited := 0.0
	while waited < OUT_SEC and shooter.distance_to_target() > from - 3.0:
		await game_seconds(0.1)
		waited += 0.1
		for healer in healers:
			deepest = maxf(deepest, _press(healer, shooter))
	check(shooter.distance_to_target() <= from - 3.0, "48.3 the pinned shooter out of the corner within %.0f s: %.1f m off him (was %.1f)" % [OUT_SEC, shooter.distance_to_target(), from])
	check(deepest < PRESSED, "48.3 its healers stop at its edge, never walk into it: pressed %.2f m" % deepest)
	await finish()
	return true


func test_a_walk_held_by_bodies_passes_through_them() -> bool:
	await _room(true)
	place_player(HERO_FAR)
	var creep := spawn(&"creep", PINNED_AT, true)
	# Two of them walking into it for good (as the healers did): held, they push.
	var pushers: Array[Enemy] = [spawn(&"creep", HEALERS_AT[0]), spawn(&"creep", HEALERS_AT[1])]
	await physics_frames(2)
	var from := creep.distance_to_target()
	var waited := 0.0
	while waited < OUT_SEC and creep.distance_to_target() > from - 3.0:
		for pusher in pushers:
			pusher._walk_off_goal = creep.global_position
			pusher._walk_off_speed = 4.0
		await game_seconds(0.1)
		waited += 0.1
	check(creep.distance_to_target() <= from - 3.0, "48.3 held by pushing bodies far from him, it passes through within %.0f s: %.1f m off him (was %.1f)" % [OUT_SEC, creep.distance_to_target(), from])
	for pusher in pushers:
		pusher._walk_off_goal = Vector3.INF
	# Clear of them, its body is back.
	await game_seconds(2.0)
	check(creep.collision_mask & Layers.ENEMY_BODY != 0 and creep.collision_layer & Layers.ENEMY_BODY != 0, "48.3 out of them, its body meets theirs again")
	await finish()
	return true


func test_the_crowd_round_him_keeps_its_bodies() -> bool:
	await _room(false)
	var hero := Vector3(0.0, 0.0, -5.5)
	place_player(hero)
	var crowd: Array[Enemy] = []
	for index in 7:
		var angle := TAU * float(index) / 7.0
		crowd.append(spawn(&"creep", hero + Vector3(cos(angle), 0.0, sin(angle)) * 5.0, true))
	var passed := 0
	var waited := 0.0
	while waited < 8.0:
		await game_seconds(0.1)
		waited += 0.1
		for creep in crowd:
			if is_instance_valid(creep) and creep.distance_to_target() < Enemy.UNSTUCK.JAM_FAR and creep.collision_mask & Layers.ENEMY_BODY == 0:
				passed += 1
	check_eq(passed, 0, "48.3 the crowd round him (within %.0f m) never passes through its own" % Enemy.UNSTUCK.JAM_FAR)
	await finish()
	return true


func test_a_cornered_shooter_stands_and_shoots() -> bool:
	await _room(false)
	# Against the crossing's north wall, the hero closer than its flee range.
	var at := Vector3(0.0, 0.0, -10.3)
	place_player(at + Vector3(0.0, 0.0, 4.4))
	var shooter := spawn(&"shooter", at, true)
	# Not the room's last (that one keeps no distance anyway, §8яз).
	spawn(&"creep", Vector3(-12.0, 0.0, -6.0))
	var bursts := [0]
	Events.shooter_burst.connect(func(_who: Node) -> void: bursts[0] += 1)
	await game_seconds(6.0)
	check(bursts[0] > 0, "48.3 backed against the wall %.1f m from him, it shoots within 6 s" % shooter.distance_to_target())
	await finish()
	return true
