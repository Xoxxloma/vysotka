## Acceptance, rules 8яз (task 48.3, the author on build task-48, run 548821: «9 раунд 1 яруса слева
## вверху ОПЯТЬ застряли враги, в 10 раз уже»; game-developer's 33363ce7, the rules 0159e3ed):
## 1. A healer by the crowd's middle stands at the edge of the one on it and never walks into it.
## 2. A jam of bodies: an enemy that wants to go and for 1.5 s runs into enemies' bodies, 4 m and more
##    from the hero, passes through them; its body back once it is out. The crowd round the hero keeps
##    its bodies as before; the boss takes no part.
## 3. A shooter backing off with nowhere to go (a wall nearer than 1 m behind it) stands and shoots.
## The author's room: run 548821, tier 1, room 9 - corridor_t, either mirror, its own wave, built by
## the director: cleared, and no enemy for 6 s neither coming nearer, nor in the crowd round him, nor attacking.
## The code by name: RunDirector run (tier rooms, tier_used, room), _start_room(); Enemy body_radius,
## distance_to_target(), state; Shooter; Events.shooter_burst; Layers.ENEMY_BODY.
extends "res://tests/qa/qa_base.gd"

const AUTHOR_SEED := 548821
const AUTHOR_ROOM := 9
const AUTHOR_PLACE := &"corridor_t"
## §8яз by the numbers.
const JAM_SEC := 1.5
const JAM_FAR := 4.0
const WALL_BEHIND := 1.0
## Stuck: this long neither nearer by 0.5 m, nor in the crowd round him (JAM_FAR), nor attacking.
const STALL_SEC := 6.0
const NEARER := 0.5
const KILL_REACH := 2.3
const ROOM_SEC := 120.0
## One far enemy that attacks (in the fight, not stuck) knocked out this often: the drum's part.
const FAR_KILL_SEC := 4.0
const ATTACKING: Array[String] = ["WINDUP", "LUNGE", "CIRCLE", "FEINT", "TELEGRAPH", "PISTON", "CHARGE_WINDUP", "CHARGE", "GRAB_WINDUP", "GRAB_HOLD", "AIM", "BURST", "RELOAD", "LEAP", "LIT", "SERIES", "RAM"]
## Bodies pressed into each other deeper than this: walked into.
const PRESSED := 0.12
const ROOM_KNOBS := {&"wave/spawn_telegraph": 0.0, &"decree/enabled": 0.0, &"house/enabled": 0.0, &"event/tour": 0.0, &"room/fade": 0.0, &"meta/shop": 0.0}


static func _state_name(enemy: Enemy) -> String:
	var value: Variant = enemy.get(&"state")
	if value == null:
		return "?"
	var script := enemy.get_script() as GDScript
	while script != null:
		var states: Variant = script.get_script_constant_map().get("State")
		if states is Dictionary:
			for key: String in (states as Dictionary):
				if int((states as Dictionary)[key]) == int(value):
					return key
		script = script.get_base_script()
	return str(value)


static func _flat(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func _alive() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in waves.get_enemies():
		if is_instance_valid(node) and node is Enemy and not (node as Enemy).health.is_dead():
			out.append(node)
	return out


func _knock_out(enemy: Enemy) -> void:
	enemy.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE, player, Vector3.ZERO, 0.0, &"qa48"))


## The author's room 9 of his run in `mirrored`, built by the director, its plan's own wave.
func _author_s_room(mirrored: bool) -> String:
	code_defaults = true
	await start_main(AUTHOR_SEED, ROOM_KNOBS.merged({&"player/max_hp": 100000.0}, true))
	no_hit_stop()
	await physics_frames(3)
	var run := director.run
	# Every place of the stairs spent but his: corridor_t in his mirror (the pool grew since 33363ce7).
	var used := {}
	for template: StringName in TierPlan.pool(TierPlan.STAIRS):
		for each: bool in [false, true]:
			if template != AUTHOR_PLACE or each != mirrored:
				used[TierPlan.room_key(template, each)] = true
	run.tier_used = used
	run.path = &"stairs"
	run.room = AUTHOR_ROOM
	waves.stop()
	director.call(&"_start_room", true)
	await physics_frames(3)
	var info := director.room_info()
	return "%s %s, %s" % [info.get("template", "?"), "mirrored" if bool(info.get("mirrored", false)) else "plain", run.tier.type_of(AUTHOR_ROOM)]


## The room fought by a hero who cannot die, standing on four open spots by turns away from the west
## end, his fists a knock-out of the nearest within reach each half second, the drum one far attacker
## each 4 s. Returns [cleared, the stalls ("role at (x, z) state ..."), seconds].
func _fight_it_out() -> Array:
	(player.get_node(^"Health") as Health).invulnerable = true
	var spots: Array[Vector2] = [Vector2(0.0, 3.0), Vector2(0.0, -5.5), Vector2(4.0, -6.0), Vector2(-4.0, -6.0)]
	var watch := {}
	var stalls: Array[String] = []
	var t := 0.0
	var kill_left := 0.5
	var far_left := FAR_KILL_SEC
	var spot := -1
	while t < ROOM_SEC and director.state != RunDirector.State.CLEARED:
		var want := int(t / 8.0) % spots.size()
		if want != spot:
			spot = want
			var open := arena.nav.nearest_open(spots[spot])
			place_player(arena.to_global(Vector3(open.x, 0.0, open.y)))
		await game_seconds(0.1)
		t += 0.1
		var hero := _flat(player)
		var alive := _alive()
		kill_left -= 0.1
		if kill_left <= 0.0:
			kill_left = 0.5
			var nearest: Enemy = null
			for enemy in alive:
				if _flat(enemy).distance_to(hero) <= KILL_REACH and (nearest == null or _flat(enemy).distance_to(hero) < _flat(nearest).distance_to(hero)):
					nearest = enemy
			if nearest != null:
				_knock_out(nearest)
		far_left -= 0.1
		if far_left <= 0.0:
			far_left = FAR_KILL_SEC
			for enemy in alive:
				if ATTACKING.has(_state_name(enemy)) and _flat(enemy).distance_to(hero) > KILL_REACH and not enemy.health.is_dead():
					_knock_out(enemy)
					break
		for enemy in alive:
			if enemy.health.is_dead():
				continue
			var id := enemy.get_instance_id()
			var far := _flat(enemy).distance_to(hero)
			# §8яз with §7.3: round the hero (under 4 m) the crowd waits its turn for a token - no jam.
			var busy := ATTACKING.has(_state_name(enemy)) or far < JAM_FAR
			if enemy is Support and not (enemy as Support).is_last_in_room():
				busy = true  # By its crowd, as its rule says (§8як.18).
			if not watch.has(id):
				watch[id] = {"best": far, "since": t, "told": false}
			var w: Dictionary = watch[id]
			if busy or far < float(w["best"]) - NEARER:
				w["best"] = far
				w["since"] = t
				w["told"] = false
			elif t - float(w["since"]) >= STALL_SEC and not bool(w["told"]):
				w["told"] = true
				stalls.append("%s at (%.1f, %.1f) %s, %.1f m off him for %.0f s" % [enemy.role, enemy.global_position.x, enemy.global_position.z, _state_name(enemy), far, t - float(w["since"])])
	return [director.state == RunDirector.State.CLEARED, stalls, t]


## The author's room, its mirror first (his 548821 had it): cleared, no stall.
func test_the_author_s_room_9_mirrored() -> bool:
	var label := await _author_s_room(true)
	print("NOTE §8яз the author's room: %s" % label)
	check(String(director.room_info().get("template", "")) == String(AUTHOR_PLACE), "control: corridor_t: %s" % label)
	var got := await _fight_it_out()
	print("NOTE §8яз %s: %s in %.1f s, stalls %s" % [label, "cleared" if bool(got[0]) else "NOT cleared", float(got[2]), got[1]])
	check(bool(got[0]), "§8яз the author's room 9 (%s) cleared in %.0f s: left %s" % [label, ROOM_SEC, _alive().map(func(e: Enemy) -> String: return "%s@(%.1f,%.1f) %s" % [e.role, e.global_position.x, e.global_position.z, _state_name(e)])])
	check((got[1] as Array).is_empty(), "§8яз nobody stuck %.0f s (neither nearer, in reach, nor attacking): %s" % [STALL_SEC, got[1]])
	await finish()
	return true


func test_the_author_s_room_9_plain() -> bool:
	var label := await _author_s_room(false)
	check(String(director.room_info().get("template", "")) == String(AUTHOR_PLACE), "control: corridor_t: %s" % label)
	var got := await _fight_it_out()
	print("NOTE §8яз %s: %s in %.1f s, stalls %s" % [label, "cleared" if bool(got[0]) else "NOT cleared", float(got[2]), got[1]])
	check(bool(got[0]), "§8яз the room 9 plain (%s) cleared in %.0f s" % [label, ROOM_SEC])
	check((got[1] as Array).is_empty(), "§8яз nobody stuck %.0f s: %s" % [STALL_SEC, got[1]])
	await finish()
	return true


## §8яз.1: two healers and the wave's last fighter (a shooter) in the stem's corner of the author's room:
## the healers stand at its edge and never walk into it; it gets out of the corner (or shoots).
func test_healers_stand_at_the_edge_of_the_one_they_keep_by() -> bool:
	await _author_s_room(true)
	waves.stop()
	for enemy in _alive():
		enemy.queue_free()
	await physics_frames(3)
	(player.get_node(^"Health") as Health).invulnerable = true
	# The stem's far corner: the open cell farthest from the crossing, by the room's nav.
	var corner := arena.nav.nearest_open(Vector2(-6.0, 11.0))
	var at := arena.to_global(Vector3(corner.x, 0.0, corner.y))
	var hero_at := arena.nav.nearest_open(Vector2(-3.8, -5.8))
	place_player(arena.to_global(Vector3(hero_at.x, 0.0, hero_at.y)))
	var shooter := spawn(&"shooter", at, true)
	var healers: Array[Enemy] = [spawn(&"support", at + Vector3(0.6, 0.0, -0.5), true), spawn(&"support", at + Vector3(0.0, 0.0, -1.2), true)]
	var shots := [0]
	var count := func(who: Node3D) -> void:
		if who == shooter:
			shots[0] += 1
	Events.shooter_burst.connect(count)
	await physics_frames(2)
	var from := shooter.distance_to_target()
	var deepest := 0.0
	var waited := 0.0
	while waited < 8.0:
		await game_seconds(0.1)
		waited += 0.1
		for healer in healers:
			if is_instance_valid(healer) and is_instance_valid(shooter):
				deepest = maxf(deepest, healer.body_radius + shooter.body_radius - Enemy.flat_distance(healer.global_position, shooter.global_position))
	Events.shooter_burst.disconnect(count)
	var out := is_instance_valid(shooter) and shooter.distance_to_target() <= from - 2.0
	check(deepest < PRESSED, "§8яз.1 the healers stand at its edge, never walk into it: pressed %.2f m" % deepest)
	check(out or shots[0] > 0, "§8яз the one they keep by is not pinned: %.1f m nearer, %d bursts in 8 s" % [from - shooter.distance_to_target(), shots[0]])
	await finish()
	return true


## §8яз.2: a creep walking to the hero (far, 4 m and more) through a wall of enemies' bodies that push
## back: it passes through them no sooner than 1.5 s held, its body back once it is out; with the hero
## nearer than 4 m the crowd keeps its bodies.
func test_a_jam_far_from_him_passes_through_after_1_5_s() -> bool:
	await start_main(48302, ROOM_KNOBS)
	no_hit_stop()
	await stage()
	(player.get_node(^"Health") as Health).invulnerable = true
	var centre := arena.nav.nearest_open(Vector2.ZERO)
	var mid := arena.to_global(Vector3(centre.x, 0.0, centre.y))
	place_player(mid + Vector3(0.0, 0.0, -7.0))
	var creep := spawn(&"creep", mid + Vector3(0.0, 0.0, 1.0), true)
	await physics_frames(4)
	# A wall of brutes across its way, each walking into it (their target the creep's spot behind it).
	var wall: Array[Enemy] = []
	for x in [-1.6, 0.0, 1.6]:
		var brute := spawn(&"brute", mid + Vector3(x, 0.0, -0.6))
		wall.append(brute)
	var held_from := -1.0
	var passed_at := -1.0
	var t := 0.0
	while t < 6.0 and passed_at < 0.0:
		for brute in wall:
			if is_instance_valid(brute):
				brute.set(&"_walk_off_goal", creep.global_position + Vector3(0.0, 0.0, 0.8))
				brute.set(&"_walk_off_speed", 3.0)
		await game_seconds(0.05)
		t += 0.05
		var touching := false
		for index in creep.get_slide_collision_count():
			touching = touching or creep.get_slide_collision(index).get_collider() is Enemy
		if touching and held_from < 0.0:
			held_from = t
		if creep.collision_mask & Layers.ENEMY_BODY == 0:
			passed_at = t
	for brute in wall:
		if is_instance_valid(brute):
			brute.set(&"_walk_off_goal", Vector3.INF)
	print("NOTE §8яз.2 held from %.2f s, passed through at %.2f s, %.1f m off him" % [held_from, passed_at, creep.distance_to_target()])
	check(held_from >= 0.0, "control: the creep held by the wall's bodies")
	check(passed_at >= 0.0, "§8яз.2 held far from him, it passes through the bodies")
	if held_from >= 0.0 and passed_at >= 0.0:
		check(passed_at - held_from >= JAM_SEC - 0.15, "§8яз.2 not before %.1f s held: %.2f s" % [JAM_SEC, passed_at - held_from])
		check(passed_at - held_from <= JAM_SEC + 1.5, "§8яз.2 soon after %.1f s held: %.2f s" % [JAM_SEC, passed_at - held_from])
	var until := clock.now + 4.0
	while clock.now < until and creep.collision_mask & Layers.ENEMY_BODY == 0:
		await physics_frames(2)
	check(creep.collision_mask & Layers.ENEMY_BODY != 0 and creep.collision_layer & Layers.ENEMY_BODY != 0, "§8яз.2 out of them, its body back")
	await finish()
	return true


func test_the_crowd_round_him_keeps_its_bodies() -> bool:
	await start_main(48303, ROOM_KNOBS)
	no_hit_stop()
	await stage()
	(player.get_node(^"Health") as Health).invulnerable = true
	var centre := arena.nav.nearest_open(Vector2.ZERO)
	var hero := arena.to_global(Vector3(centre.x, 0.0, centre.y))
	place_player(hero)
	var crowd: Array[Enemy] = []
	for index in 8:
		var angle := TAU * float(index) / 8.0
		crowd.append(spawn(&"creep", hero + Vector3(cos(angle), 0.0, sin(angle)) * 3.5, true))
	var passed := 0
	var t := 0.0
	while t < 8.0:
		await game_seconds(0.1)
		t += 0.1
		for creep in crowd:
			if is_instance_valid(creep) and creep.distance_to_target() < JAM_FAR and creep.collision_mask & Layers.ENEMY_BODY == 0:
				passed += 1
	check_eq(passed, 0, "§8яз.2 the crowd within %.0f m of him keeps its bodies" % JAM_FAR)
	await finish()
	return true


## §8яз.3: a shooter with company backing off from the hero, a wall nearer than 1 m behind it: it stands
## and shoots (no backing into the wall for good).
func test_a_shooter_with_a_wall_behind_stands_and_shoots() -> bool:
	await _author_s_room(false)
	waves.stop()
	for enemy in _alive():
		enemy.queue_free()
	await physics_frames(3)
	(player.get_node(^"Health") as Health).invulnerable = true
	# The crossing's north wall: its open cell nearest (0, -10.3), the hero 4.4 m south of it.
	var wall_cell := arena.nav.nearest_open(Vector2(0.0, -10.3))
	var at := arena.to_global(Vector3(wall_cell.x, 0.0, wall_cell.y))
	var hit := tree.root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 0.8, 0.0), at + Vector3(0.0, 0.8, -WALL_BEHIND - 0.4), Layers.WORLD))
	check(not hit.is_empty() and Enemy.flat_distance(hit["position"], at) <= WALL_BEHIND + 0.4, "control: a wall behind it within %.1f m" % (WALL_BEHIND + 0.4))
	place_player(at + Vector3(0.0, 0.0, 4.4))
	var shooter := spawn(&"shooter", at, true)
	var company := arena.nav.nearest_open(Vector2(-12.0, -6.0))
	spawn(&"creep", arena.to_global(Vector3(company.x, 0.0, company.y)))
	var bursts := [0]
	var count := func(who: Node3D) -> void:
		if who == shooter:
			bursts[0] += 1
	Events.shooter_burst.connect(count)
	await game_seconds(6.0)
	Events.shooter_burst.disconnect(count)
	check(bursts[0] > 0, "§8яз.3 backed against the wall, %.1f m from him, it shoots within 6 s: %d bursts" % [shooter.distance_to_target(), bursts[0]])
	await finish()
	return true
