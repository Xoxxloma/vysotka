## Acceptance after the author's demo (71248f8, stage-a.cfg): living enemies
## turned invisible on level 1. A living enemy is seen after every state it goes
## through - knocked down, stunned, hard, thrown, broken free of a grab: its model
## (or its capsule without one) shown, under the enemy and not sunk under the
## floor; only the dead leave a corpse.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-4.0, 0.0, 2.0)
const STAGE_A := {
	&"player/max_hp": 200.0, &"drum/enabled": 0.0, &"level/rooms": 3.0, &"level/waves_set": 2.0,
	&"creep/hp": 500.0, &"creep/damage": 0.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0,
}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, STAGE_A.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


static func look_of(enemy: Node) -> CharacterVisual:
	if not is_instance_valid(enemy):
		return null
	for found in enemy.find_children("Look", "", true, false):
		if found is CharacterVisual:
			return found
	return null


## Why a living enemy is not seen, or "" when it is.
static func unseen(enemy: Enemy) -> String:
	if not is_instance_valid(enemy) or enemy.health.is_dead():
		return "gone or dead"
	# On the floor: an enemy is never meant to leave it (a vent drops it from 2 m).
	if enemy.global_position.y > 2.5 or enemy.global_position.y < -0.5:
		return "it is %.1f m off the floor" % enemy.global_position.y
	var look := look_of(enemy)
	if look != null and look.has_model():
		var model := look.model
		if not is_instance_valid(model):
			return "its model is freed"
		if not look.is_ancestor_of(model):
			return "its model left it (%s)" % model.get_parent().name
		if not model.is_visible_in_tree():
			return "its model is hidden"
		if model.global_position.y < enemy.global_position.y - 0.3:
			return "its model is %.2f m under it" % (enemy.global_position.y - model.global_position.y)
		var off := flat_distance(model.global_position, enemy.global_position)
		if off > 1.0:
			return "its model is %.2f m off it" % off
		var scale := model.global_basis.get_scale()
		if minf(scale.x, minf(scale.y, scale.z)) < 0.2:
			return "its model is shrunk to %s" % scale
		var meshes := 0
		for found in model.find_children("*", "MeshInstance3D", true, false):
			if (found as MeshInstance3D).is_visible_in_tree():
				meshes += 1
		if meshes == 0:
			return "no mesh of its model is shown"
		return ""
	var capsule := enemy.get_node_or_null(^"Visual/Mesh") as Node3D
	if capsule == null or not capsule.is_visible_in_tree():
		return "neither a model nor a capsule is shown"
	return ""


func _check_seen(enemy: Enemy, after: String) -> void:
	var why := unseen(enemy)
	check(why.is_empty(), "after %s the living %s is seen: %s" % [after, enemy.role, why])


## Watches `enemy` every tick for `seconds`; the first reason it was not seen.
func _watch(enemy: Enemy, seconds: float) -> String:
	var until := clock.now + seconds
	while clock.now < until:
		await physics_frames(1)
		if not is_instance_valid(enemy) or enemy.health.is_dead():
			return ""
		var why := unseen(enemy)
		if not why.is_empty():
			return "%.2f s in: %s" % [seconds - (until - clock.now), why]
	return ""


func test_a_knocked_down_creep_is_seen_through_and_after() -> bool:
	await _setup(4101)
	var thrown := spawn(&"creep", HERO + Vector3(1.3, 0.0, 0.0))
	var victim := spawn(&"creep", HERO + Vector3(3.5, 0.0, 0.0), true)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	var why := await _watch(victim, 2.5)
	check(throw_hits.has(victim), "control: the thrown creep knocked the other down")
	check(why.is_empty(), "§2.10 knocked down and up again, the creep is seen: %s" % why)
	_check_seen(victim, "being knocked down")
	_check_seen(thrown, "being thrown (it landed)")
	await finish()
	return true


func test_a_stunned_and_a_hard_creep_are_seen() -> bool:
	await _setup(4102)
	var creep := spawn(&"creep", HERO + Vector3(1.8, 0.0, 0.0), true) as Creep
	# Two cuts make it hard (rules 2.4): each cut is a stun.
	for i in 2:
		var until := clock.now + 3.0
		while clock.now < until and creep.state != Creep.State.WINDUP:
			place_player(creep.global_position + Vector3.LEFT * 1.6)
			aim(Vector3.RIGHT)
			await physics_frames(1)
		var from := enemy_hits.size()
		await tap(&"punch")
		for k in 24:
			if not hits_on(creep, from).is_empty():
				break
			await physics_frames(1)
		var why := await _watch(creep, 0.8)
		check(why.is_empty(), "§2.4 cut %d (stunned), the creep is seen: %s" % [i + 1, why])
	check(creep.is_poised(), "control: the creep is hard")
	var why := await _watch(creep, 2.5)
	check(why.is_empty(), "§2.4 hard and after, the creep is seen: %s" % why)
	# A module's stun.
	effects.cast(&"chain")
	why = await _watch(creep, 1.0)
	check(why.is_empty(), "stunned by the chain and after, the creep is seen: %s" % why)
	await finish()
	return true


func test_a_thrown_creep_and_one_that_broke_free_are_seen() -> bool:
	# grab/cooldown 0: grabbed again 1.2 s after it broke free (the recharge of
	# rules 2.9 is the grab suite's).
	await _setup(4103, {&"grab/break_push": 6.0, &"grab/cooldown": 0.0})
	var held := spawn(&"creep", HERO + Vector3(1.3, 0.0, 0.0), true)
	await physics_frames(2)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == held, "control: held")
	var why := await _watch(held, 0.5)
	check(why.is_empty(), "held, the creep is seen: %s" % why)
	# It breaks free when the hold runs out (3 s).
	while grab.is_holding():
		await physics_frames(1)
	why = await _watch(held, 1.5)
	check(why.is_empty(), "broken free, the creep is seen: %s" % why)
	# Grabbed again and thrown.
	held.global_position = player.global_position + Vector3(1.3, 0.0, 0.0)
	aim(Vector3.RIGHT)
	await game_seconds(1.2)
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == held, "control: held again")
	await tap(&"grab")
	why = await _watch(held, 2.0)
	check(why.is_empty(), "thrown and landed, the creep is seen: %s" % why)
	await finish()
	return true


## The stage A run itself: every living enemy of 1·1 seen every tick while the
## hero fights with every verb, until the room is clear.
func test_every_living_enemy_of_a_stage_a_room_is_seen_while_it_lives() -> bool:
	await start_main(4104, STAGE_A.merged({&"creep/hp": 30.0, &"player/max_hp": 100000.0}, true))
	no_hit_stop()
	var first_unseen := ""
	var until := clock.now + 40.0
	var tick := 0
	while clock.now < until and director.state == RunDirector.State.FIGHT:
		tick += 1
		player.health.heal(1000.0)
		# Punch, grab and throw, dash: the verbs that put enemies in their states.
		match tick % 40:
			0:
				Input.action_press(&"punch")
			3:
				Input.action_release(&"punch")
			10:
				Input.action_press(&"grab")
			12:
				Input.action_release(&"grab")
			25:
				Input.action_press(&"grab")
			27:
				Input.action_release(&"grab")
		var near: Enemy = null
		for enemy: Enemy in waves.get_enemies():
			if near == null or flat_distance(enemy.global_position, player.global_position) < flat_distance(near.global_position, player.global_position):
				near = enemy
		if near != null:
			aim(flat(near.global_position - player.global_position).normalized())
		await physics_frames(1)
		for enemy: Enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy.is_active() and first_unseen.is_empty():
				var why := unseen(enemy)
				if not why.is_empty():
					first_unseen = "%s at %.1f s: %s" % [enemy.role, clock.now, why]
		# Kill what drags on, so the waves come.
		if tick % 240 == 0:
			for enemy in waves.get_enemies().slice(0, 3):
				kill(enemy)
	for action: StringName in [&"punch", &"grab"]:
		Input.action_release(action)
	check(first_unseen.is_empty(), "every living enemy of 1·1 is seen while it lives: %s" % first_unseen)
	await finish()
	return true


## The second guess at the invisible enemies (4130b93): a creep without a token
## circling the hero goes behind a wall. The hero in each corner, 7 creeps after
## him, no token for any (`ai/melee_tokens` 0: all circle): for 6 s every creep
## stays inside the room (its body within the walls), on the floor, seen.
func test_with_the_hero_in_a_corner_7_creeps_stay_inside_the_room() -> bool:
	await _setup(4105, {&"player/max_hp": 100000.0, &"ai/melee_tokens": 0.0})
	# The room's floor inside its walls (the arena stands at the origin).
	var inside: Rect2 = arena.get_bounds()
	# The hero 0.9 m off both walls of a corner: never on a creep pressed there.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		for enemy in waves.get_enemies():
			enemy.queue_free()
		await physics_frames(2)
		var at := Vector3(inside.get_center().x + corner.x * (inside.size.x * 0.5 - 0.9), 0.0, inside.get_center().y + corner.y * (inside.size.y * 0.5 - 0.9))
		place_player(at)
		var creeps: Array[Enemy] = []
		# 7 creeps round the hero on the floor - not over the shaft (the test's own spawn).
		var tried := 0
		while creeps.size() < 7 and tried < 40:
			var angle := TAU * float(tried) / 14.0
			tried += 1
			var spot := at + Vector3(cos(angle), 0.0, sin(angle)) * 5.0
			spot.x = clampf(spot.x, inside.position.x + 1.0, inside.end.x - 1.0)
			spot.z = clampf(spot.z, inside.position.y + 1.0, inside.end.y - 1.0)
			if arena.shaft_at(spot) or EnvTargets.hatch_at(arena, spot):
				continue
			# Never two at one point (that is defect Q-12, a test of its own).
			var taken := false
			for other in creeps:
				if flat_distance(other.global_position, spot) < 1.0:
					taken = true
			if taken:
				continue
			creeps.append(spawn(&"creep", spot, true))
		check_eq(creeps.size(), 7, "control: 7 creeps on the floor")
		var outside := ""
		var until := clock.now + 6.0
		while clock.now < until and outside.is_empty():
			place_player(at)
			await physics_frames(1)
			for creep in creeps:
				var p := Vector2(creep.global_position.x, creep.global_position.z)
				if not inside.grow(-creep.body_radius + 0.05).has_point(p):
					outside = "%s at %s (the room %s), state %s" % [creep.name, p, inside, (creep as Creep).state]
					break
				if absf(creep.global_position.y) > 0.3 or arena.shaft_at(creep.global_position):
					outside = "%s off the floor at %s" % [creep.name, creep.global_position]
					break
		check(outside.is_empty(), "the hero in the corner %s: every creep stays inside the room: %s" % [corner, outside])
		for creep in creeps:
			check(unseen(creep).is_empty() or not is_instance_valid(creep), "and is seen: %s" % unseen(creep))
	await finish()
	return true


## A living enemy stays on the floor. Two creeps put at one point (as a way in
## puts every enemy it lets in at its own point, Enemy.enter_from) are pushed
## apart straight up and, with nothing to bring them down, fly on - alive, out
## of sight: the author's invisible enemies, if anything ever puts two together.
func test_two_enemies_at_one_point_stay_on_the_floor() -> bool:
	await _setup(4106)
	var a := spawn(&"creep", Vector3(2.0, 0.0, 2.0))
	var b := spawn(&"creep", Vector3(2.0, 0.0, 2.0))
	await game_seconds(1.0)
	var highest := maxf(a.global_position.y, b.global_position.y)
	# Q-12, closed in 53836a9: the two are parted across the floor and kept on it.
	check(highest < 0.01, "Q-12: two creeps at one point stay on the floor: %.3f m" % highest)
	var room: Rect2 = arena.get_bounds()
	for creep in [a, b]:
		check(room.has_point(Vector2(creep.global_position.x, creep.global_position.z)), "Q-12: and inside the room: %s" % creep.global_position)
	check(flat_distance(a.global_position, b.global_position) > 0.3, "Q-12: and are parted across it: %.2f m apart" % flat_distance(a.global_position, b.global_position))
	await finish()
	return true

