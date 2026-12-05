## Acceptance, rules 8ж.4 (task 14, D-050): the brute bigger.
## - A plain brute the size of the elite one before (x1.2, D-043); the elite brute x1.15
##   more (x1.38). Knobs brute/scale 1.2, elite/brute_scale 1.15.
## - His body and his attacks' zones grow with his model; his health and damage do not.
## - A bigger brute goes through the doors and the corridors, never stuck in the ways
##   between the assemblies and the doors, in a plain and a mirrored room.
## R-79 (20a77f5, game-developer2's reading): the zones round his body grow (the slam's radius,
## the attack's range, the piston's width, the grab's reach); the piston's and the
## charge's lengths are reaches, not body - they stay.
##
## The code (game-developer2): Enemy.body_size (1, 1.2, 1.38; set in _ready after
## make_elite), body_radius 0.65 x body_size, Brute._zone(key) = the knob x body_size;
## the elites' general model scale (elite/size_scale) not on the brute. The suite runs
## on the code's defaults (code_defaults: qa_base pins the old acceptance's brute at 1).
## Until the code holds `elite/brute_scale`, PENDING.
extends "res://tests/qa/qa_base.gd"

const MARK := "elite/brute_scale"
const B := &"brute"
## Rules 8ж.4 with D-043.
const PLAIN := 1.2
const ELITE := 1.2 * 1.15
## His numbers before (task 4, rules 7): the body, the zones that grow.
const RADIUS_1 := 0.65
const ZONES_1 := {&"brute/slam_radius": 3.2, &"brute/attack_range": 3.0, &"brute/piston_width": 1.6, &"brute/grab_range": 1.6}
const REACHES_1 := {&"brute/piston_length": 7.0, &"brute/charge_length": 14.0}
const QUIET := {&"creep/damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0}


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	code_defaults = true
	await start_main(run_seed, QUIET.merged(knobs, true))
	no_hit_stop()
	await stage()


func _finish() -> void:
	await finish()
	code_defaults = false


## The capsule radii of `enemy`'s body and hurtbox: [body, hurtbox] (0 when none).
static func _capsules(enemy: Node) -> Array[float]:
	var out: Array[float] = [0.0, 0.0]
	for node in enemy.find_children("*", "CollisionShape3D", true, false):
		var shape := (node as CollisionShape3D).shape
		if not shape is CapsuleShape3D and not shape is CylinderShape3D:
			continue
		var radius: float = shape.get(&"radius")
		var scale := (node as Node3D).global_basis.get_scale().x
		var is_hurtbox := node.get_parent() is Area3D
		var index := 1 if is_hurtbox else 0
		out[index] = maxf(out[index], radius * scale)
	return out


static func _model_scale(enemy: Node) -> float:
	var visual := enemy.get_node_or_null(^"Visual") as Node3D
	return visual.scale.x if visual != null else -1.0


## 4: the knobs' defaults; a plain brute x1.2 and an elite one x1.38 against a brute at
## 1 - his body's radius, his capsules, his model; the zones round him x his size, the
## reaches not; his health and damage the same at every size.
func test_his_size_body_and_zones() -> bool:
	if not awaits(MARK, "rules 8zh.4: the brute bigger"):
		return true
	await _start(14401)
	var base := spawn(B, player.global_position + Vector3(6.0, 0.0, 0.0))
	await physics_frames(3)
	check_near(Tuning.default_of(&"brute/scale"), PLAIN, "§8ж.4 brute/scale 1.2 by default", 0.001)
	check_near(Tuning.default_of(&"elite/brute_scale"), 1.15, "§8ж.4 elite/brute_scale 1.15 by default", 0.001)
	var hp_plain := float(base.health.max_hp)
	await _finish()
	var sizes := {}
	for row: Array in [[1.0, false, 1.0], [PLAIN, false, PLAIN], [PLAIN, true, ELITE]]:
		await _start(14402, {&"brute/scale": row[0]} if row[0] == 1.0 else {})
		var brute := spawn(B, player.global_position + Vector3(6.0, 0.0, 0.0), false, row[1])
		await physics_frames(3)
		var label := "%s brute" % ("elite" if row[1] else ("plain" if row[0] != 1.0 else "a x1"))
		var size := float(brute.get(&"body_size"))
		check_near(size, float(row[2]), "§8ж.4 the %s: his size x%.2f" % [label, row[2]], 0.001)
		check_near(float(brute.get(&"body_radius")), RADIUS_1 * float(row[2]), "§8ж.4 the %s: his body's radius" % label, 0.005)
		check_near(_model_scale(brute), float(row[2]), "§8ж.4 the %s: his model x%.2f (no elite x1.2 on top)" % [label, row[2]], 0.005)
		sizes[label] = _capsules(brute)
		for key: StringName in ZONES_1:
			var zone := float(brute.call(&"_zone", key))
			check_near(zone, float(ZONES_1[key]) * float(row[2]), "§8ж.4 the %s: %s grows with him" % [label, key], 0.005)
		# R-79 (20a77f5): the piston's and the ram's lengths are reaches - their knobs as
		# they were (Brute._zone scales whatever key it is given: no measure of them).
		for key: StringName in REACHES_1:
			check_near(Tuning.f(key, -1.0), float(REACHES_1[key]), "§8ж.4 (R-79) the %s: %s a reach, as it was" % [label, key], 0.001)
		# Health and damage: the same at any size (the elite's by its own scales).
		if not row[1]:
			check_near(float(brute.health.max_hp), hp_plain, "§8ж.4 the %s: his health the same" % label, 0.01)
		check_near(Tuning.f(&"brute/damage", -1.0), 0.0, "control: the test's damage knob", 0.001)
		await _finish()
	# The capsules: the plain one's x1.2 the x1 one's, the elite's x1.38.
	var one: Array = sizes.get("a x1 brute", [0.0, 0.0])
	for label: String in ["plain brute", "elite brute"]:
		var want := PLAIN if label == "plain brute" else ELITE
		var got: Array = sizes.get(label, [0.0, 0.0])
		for i in 2:
			if float(one[i]) > 0.0:
				check_near(float(got[i]) / float(one[i]), want, "§8ж.4 the %s's %s capsule x%.2f" % [label, "body" if i == 0 else "hurtbox", want], 0.01)
	check(float(one[0]) > 0.0 and float(one[1]) > 0.0, "control: the brute's body and hurtbox capsules found: %s" % [one])
	return true


## 4: his damage the same at any size - a slam of the plain brute (x1.2) takes as much
## as a x1 one's. (Its reach x1.2: by his zones, above.)
func test_his_slam_hurts_the_same() -> bool:
	if not awaits(MARK, "rules 8zh.4: the damage not"):
		return true
	var hurt := {}
	for row: Array in [[1.0, "x1"], [PLAIN, "plain"]]:
		var knobs := {&"brute/damage": 25.0, &"brute/piston_range_min": 99.0, &"brute/charge_min_range": 99.0}
		if row[0] == 1.0:
			knobs[&"brute/scale"] = 1.0
		await _start(14403, knobs)
		var open: Vector2 = arena.nav.nearest_open(Vector2.ZERO)
		place_player(Vector3(open.x, 0.0, open.y))
		var brute := spawn(B, player.global_position + Vector3(2.5, 0.0, 0.0), true)
		var from := player.health.hp
		var until := clock.now + 6.0
		while clock.now < until and is_equal_approx(player.health.hp, from):
			place_player(Vector3(open.x, 0.0, open.y))
			await physics_frames(1)
		hurt[row[1]] = from - player.health.hp
		kill(brute)
		await _finish()
	check(float(hurt.get("x1", 0.0)) > 0.0, "control: the x1 brute's slam landed: %s" % [hurt])
	check_near(float(hurt.get("plain", 0.0)), float(hurt.get("x1", -1.0)), "§8ж.4 the plain brute's slam hurts as the x1 one's", 0.01)
	return true


## 4: the elite brute (the biggest, x1.38) has a way of his size from every enemies'
## way in to the room's middle and to the front of each door, in every fighting room of
## the tier, plain and mirrored - through the doors and the corridors, between the
## assemblies.
func test_the_biggest_brute_has_his_ways_in_every_room() -> bool:
	if not awaits(MARK, "rules 8zh.4: the brute's ways"):
		return true
	await _start(14404)
	var elite := spawn(B, player.global_position + Vector3(6.0, 0.0, 0.0), false, true)
	await physics_frames(3)
	var radius := float(elite.get(&"body_radius")) + float(Enemy.NAV_MARGIN)
	check(radius >= RADIUS_1 * ELITE, "control: the elite brute's radius %.2f" % radius)
	kill(elite)
	var rooms := 0
	for id: StringName in RoomTemplates.FIGHT_IDS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			arena.build(layout)
			await physics_frames(2)
			var nav: RoomNav = arena.nav.with_radius(radius)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var middle: Vector2 = nav.nearest_open(Vector2.ZERO)
			var goals: Array[Vector3] = [Vector3(middle.x, 0.0, middle.y)]
			for door: Vector2 in layout.doors:
				var front := door + layout.inward_normal(door) * 1.2
				goals.append(Vector3(front.x, 0.0, front.y))
			rooms += 1
			for entry: EntryPoint in EntryPoints.of(arena):
				var at := arena.to_local(entry.global_position)
				for goal in goals:
					var path := nav.find_path(Vector3(at.x, 0.0, at.z), goal)
					check(not path.is_empty(), "§8ж.4 %s: the elite brute's way from the way in at (%.1f, %.1f) to (%.1f, %.1f)" % [label, at.x, at.z, goal.x, goal.z])
	check(rooms >= 10, "control: rooms looked at: %d" % rooms)
	await _finish()
	return true


## 4: the plain brute in a walk - from the farthest way in of a corridor and of the
## kitchen, plain and mirrored, he comes up to the hero standing at a door's front
## within 20 s (not stuck between the assemblies or in a doorway).
func test_the_brute_comes_through() -> bool:
	if not awaits(MARK, "rules 8zh.4: the brute not stuck"):
		return true
	for id: StringName in [&"corridor_t", &"corridor_l", &"kitchen_v2"]:
		for mirrored: bool in [false, true]:
			# His piston and charge off: he walks up to strike (the piston stops him at 7 m).
			await _start(14405, {&"brute/piston_range_min": 99.0, &"brute/charge_min_range": 99.0})
			var layout := RoomTemplates.make(id, mirrored)
			arena.build(layout)
			await physics_frames(2)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var door: Vector2 = layout.doors[0]
			var front := door + layout.inward_normal(door) * 1.2
			place_player(Vector3(front.x, 0.0, front.y))
			var far: EntryPoint = null
			for entry: EntryPoint in EntryPoints.of(arena):
				if far == null or entry.global_position.distance_to(player.global_position) > far.global_position.distance_to(player.global_position):
					far = entry
			check(far != null, "control: %s has ways in" % label)
			if far == null:
				await _finish()
				continue
			var brute := spawn(B, far.global_position, true, true)
			var until := clock.now + 20.0
			var near := INF
			while clock.now < until:
				place_player(Vector3(front.x, 0.0, front.y))
				await physics_frames(3)
				if not is_instance_valid(brute):
					break
				near = minf(near, Vector2(brute.global_position.x - player.global_position.x, brute.global_position.z - player.global_position.z).length())
				if near <= 4.5:
					break
			check(near <= 4.5, "§8ж.4 %s: the elite brute comes from the far way in to the hero at a door within 20 s: nearest %.1f m" % [label, near])
			await _finish()
	return true
