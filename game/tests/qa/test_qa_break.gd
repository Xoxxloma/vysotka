## Acceptance, rules 2a «Разрушаемость» (task 5, D-042; d6b9675, after the critic
## 2ca6eea). Four classes: small things break from any blow of the hero, a thrown
## enemy, the hero's dash, the brute's charge, a module; a cover takes 3 heavy blows
## (`break/cover_hits`: the third of a series or one from a dash; the ordinary blows
## of a series do not count), or one thrown enemy, or the brute's charge; a hazard
## breaks as a cover and fires its own blow; load-bearing things never break.
## 1: 3-6 debris, gone after 6 s (`break/debris_sec`), never more than 60 at once
## (`break/debris_max`). 2: a broken thing blocks neither the way nor shots, stays
## broken, the lines and the navigation update at once. 3: thrown into a cover, an
## enemy breaks it, its flight ends there, it takes the throw x 1.5
## (`break/throw_bonus`) and a stun of 0.5 s (`break/throw_stun`). 4: the brute's
## charge breaks covers and goes on unstunned; only load-bearing things stun it.
## 6: the slam of 2.15 only against load-bearing things: knocked into a cover faster
## than the threshold, an enemy breaks it instead. 7: 2-3 load-bearing covers in
## the open part of each room. 9: a small thing breaks with no hit-stop.
##
## The code: 5051c7d (game-developer; Breakables, Breakable.break_class,
## is_broken, Events.thing_broken(thing, break_class, cause), the group "debris")
## and 52a780d (game-developer2, the rooms' classes). Written before the code, the
## calls are still made by name.
extends "res://tests/qa/qa_base.gd"

const GROUP := &"breakables"
const CLASS_FIELD := &"break_class"
const DEBRIS_GROUP := &"debris"
## RoomLayout.BREAK_SMALL, BREAK_COVER and BREAK_BEARING (game-developer2), not
## named: this file must compile before that code is in.
const SMALL := &"small"
const COVER := &"cover"
const BEARING := &"bearing"

const TOUGH := {
	&"level/waves_set": 3.0, &"creep/hp": 500.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"brute/hp": 5000.0,
	&"psychosis/bonus_max": 0.0, &"grab/cooldown": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
}

## [thing, break_class, cause] of every Events.thing_broken.
var broken_log: Array = []


func _on_thing_broken(thing: Node, break_class: StringName, cause: StringName) -> void:
	broken_log.append([thing, break_class, cause])


func _listen_breaks() -> void:
	broken_log = []
	if Events.has_signal(&"thing_broken") and not Events.is_connected(&"thing_broken", _on_thing_broken):
		Events.connect(&"thing_broken", _on_thing_broken)


func _unlisten_breaks() -> void:
	if Events.has_signal(&"thing_broken") and Events.is_connected(&"thing_broken", _on_thing_broken):
		Events.disconnect(&"thing_broken", _on_thing_broken)


func _done() -> void:
	_unlisten_breaks()
	await finish()


func cause_of(thing: Node) -> StringName:
	for entry: Array in broken_log:
		if entry[0] == thing:
			return entry[2]
	return &""


func _things(of_class: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(GROUP):
		if node is Node3D and main.is_ancestor_of(node) and node.get(CLASS_FIELD) == of_class and not is_broken(node):
			out.append(node)
	return out


static func is_broken(thing: Node) -> bool:
	return bool(thing.call(&"is_broken")) if thing.has_method(&"is_broken") else false


func _debris() -> int:
	var count := 0
	for node in tree.get_nodes_in_group(DEBRIS_GROUP):
		if main.is_ancestor_of(node):
			count += 1
	return count


## The load-bearing obstacles of the room: [index, centre] each.
func _bearing() -> Array[Array]:
	var out: Array[Array] = []
	var layout := arena.layout
	if not layout.has_method(&"obstacle_break"):
		return out
	for index in layout.obstacles.size():
		if layout.call(&"obstacle_break", index) == BEARING:
			var rect := layout.obstacles[index]
			out.append([index, Vector3(rect.get_center().x, 0.0, rect.get_center().y)])
	return out


## Whether a room seen so far had any thing with a class (game-developer2's slice 1).
var classes_seen := false


func _find(want: StringName) -> Node3D:
	if not _things(SMALL).is_empty() or not _things(COVER).is_empty():
		classes_seen = true
	match want:
		&"hazard":
			var targets := EnvTargets.targets(arena)
			return targets[0] if not targets.is_empty() else null
		&"bearing":
			for entry in _bearing():
				var marker := Node3D.new()
				add_node(marker)
				marker.global_position = entry[1]
				marker.set_meta(&"index", entry[0])
				return marker
			return null
	# A thing the hero can stand by: 0.7 m off its edge he is not pushed aside (in a
	# group he is, and his blow lands on a neighbour).
	for thing in _things(want):
		var side := _side_of(thing)
		var wanted := spot(thing) + side * (half_of(thing, side) + 0.7)
		place_player(wanted)
		await physics_frames(2)
		if flat_distance(player.global_position, wanted) < 0.15:
			return thing
	return null


## The first room of set 3 that has `want` (a break class, &"hazard" or &"bearing"):
## a room is searched as it loads, cleared and left when it has none; the one that
## has it gets its waves stopped and its enemies gone. Null when three rooms have none.
func _room_with(run_seed: int, want: StringName, knobs: Dictionary = {}) -> Node3D:
	classes_seen = false
	await start_main(run_seed, TOUGH.merged(knobs, true))
	no_hit_stop()
	_listen_breaks()
	for room in 3:
		await physics_frames(3)
		var found: Node3D = await _find(want)
		if found != null:
			await stage()
			for enemy in waves.get_enemies():
				kill(enemy)
			await physics_frames(3)
			return found
		if director.state == RunDirector.State.FIGHT:
			await clear_room(60.0)
		var kind := Door.KIND_FIGHT if door_of(Door.KIND_FIGHT) != null else Door.KIND_NEXT
		if director.state != RunDirector.State.CLEARED or not await walk_through(kind):
			break
	return null


## False, a failed control, when `thing` was not found.
func _found(thing: Node3D, what: String) -> bool:
	check(thing != null, "control: a room of set 3 has %s" % what)
	return thing != null


## The middle of `thing` on the floor: its footprint's, or its own place.
## An enemy of `role` at `at` that has stepped in (is_active): a body still
## stepping in does not move, a push would be lost on it.
func _spawn_active(role: StringName, at: Vector3, chase: bool = false) -> Enemy:
	var enemy := spawn(role, at, chase)
	var until := clock.now + 3.0
	while clock.now < until and not enemy.is_active():
		await physics_frames(1)
	return enemy


static func spot(thing: Node3D) -> Vector3:
	var footprint: Variant = thing.get(&"footprint")
	if footprint is Rect2 and (footprint as Rect2).has_area():
		var centre := (footprint as Rect2).get_center()
		return Vector3(centre.x, 0.0, centre.y)
	return Vector3(thing.global_position.x, 0.0, thing.global_position.z)


## How far the edge of `thing` is from its middle towards `side` (0.4 when it has
## no footprint).
static func half_of(thing: Node3D, side: Vector3) -> float:
	var footprint: Variant = thing.get(&"footprint")
	if footprint is Rect2 and (footprint as Rect2).has_area():
		var size := (footprint as Rect2).size
		return absf(side.x) * size.x * 0.5 + absf(side.z) * size.y * 0.5
	return 0.4


## A way from `thing` into the room: the first side with 4 m of floor and no wall.
func _side_of(thing: Node3D) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var edge := half_of(thing, dir)
		var from := spot(thing) + dir * (edge + 0.3) + Vector3.UP * 0.6
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * 4.0, Layers.WORLD)
		if space.intersect_ray(query).is_empty() and not arena.over_pit(spot(thing) + dir * (edge + 4.0), 0.5):
			return dir
	return Vector3.RIGHT


## One punch at `thing` from 0.7 m off its edge on `side`; `gap` s after it.
func _punch_at(thing: Node3D, side: Vector3, gap: float) -> void:
	place_player(spot(thing) + side * (half_of(thing, side) + 0.7))
	aim(-side)
	await physics_frames(1)
	await tap(&"punch")
	await game_seconds(gap)


## A whole series of three (its third the heavy one), then a pause that ends it.
func _series(thing: Node3D) -> void:
	var side := _side_of(thing)
	for i in 3:
		await _punch_at(thing, side, 0.3)
	await game_seconds(0.8)


## The hero `distance` m out from `thing`, holding a creep, throws it at it.
func _throw_at(thing: Node3D, distance: float = 4.0) -> Enemy:
	var side := _side_of(thing)
	var at := spot(thing) + side * (half_of(thing, side) + distance)
	place_player(at)
	aim(-side)
	var creep := await _spawn_active(&"creep", at - side * 1.3)
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	await game_seconds(0.8)
	return creep


## A cover takes 3 heavy blows (the third of a series), not the ordinary ones; a
## small thing breaks from one blow with no hit-stop; a load-bearing thing never.
func test_a_cover_takes_3_heavy_blows_a_small_thing_one_a_bearing_none() -> bool:
	var cover := await _room_with(5001, COVER)
	check_near(Tuning.default_of(&"break/cover_hits"), 3.0, "§2a break/cover_hits is 3")
	if _found(cover, "a cover"):
		var side := _side_of(cover)
		for i in 6:
			await _punch_at(cover, side, 0.9)
		check(not is_broken(cover), "§2a six ordinary blows (each the first of a series) do not break a cover")
		await _series(cover)
		await _series(cover)
		check(not is_broken(cover), "§2a two heavy blows do not")
		await _series(cover)
		check(is_broken(cover), "§2a the third heavy blow breaks it")
		check_eq(cause_of(cover), &"hit", "§2a Events.thing_broken says a hit")
	await _done()
	var small := await _room_with(5002, SMALL)
	if _found(small, "small things"):
		var feel: FeelDirector = main.get_node(^"FeelDirector")
		await _punch_at(small, _side_of(small), 0.0)
		var stopped := 0.0
		var until := clock.now + 0.4
		while clock.now < until and not is_broken(small):
			stopped = maxf(stopped, feel.hit_stop_left())
			await physics_frames(1)
		for i in 3:
			stopped = maxf(stopped, feel.hit_stop_left())
			await physics_frames(1)
		check(is_broken(small), "§2a a small thing breaks from one ordinary blow")
		check_near(stopped, 0.0, "§2a.9 with no hit-stop")
	await _done()
	var bearing := await _room_with(5003, &"bearing")
	check(bearing != null, "control: a room of set 3 has a load-bearing obstacle")
	if bearing != null:
		for i in 3:
			await _series(bearing)
		check(not bool(arena.layout.call(&"is_broken", int(bearing.get_meta(&"index")))), "§2a a load-bearing thing never breaks")
		# Its own break never said; a cover beside it may break from the same series (§2a: a cover
		# takes 3 heavy blows - b7d8599's room 5003 has one by it).
		var its := broken_log.filter(func(entry: Array) -> bool: return entry[0] == bearing)
		check(its.is_empty(), "§2a the load-bearing thing never said broken: %s" % [its])
	await _done()
	return true


## 3: thrown into a cover: it breaks, the flight ends there, 25 x 1.5 and 0.5 s.
func test_thrown_through_a_table_its_flight_ends_1_5_times_the_throw_0_5_s() -> bool:
	var cover := await _room_with(5010, COVER)
	check_near(Tuning.default_of(&"break/throw_bonus"), 1.5, "§2a.3 break/throw_bonus is 1.5")
	check_near(Tuning.default_of(&"break/throw_stun"), 0.5, "§2a.3 break/throw_stun is 0.5")
	if _found(cover, "a cover"):
		# Its stun watched from the throw on: down for the throw's 1 s and break/throw_stun
		# 0.5 s more, 1.5 s in all (rules 2a.3, a98a19c).
		var stun_span := [-1.0, -1.0]
		var thrown: Array[Enemy] = []
		var watch := func() -> void:
			if thrown.is_empty() or not is_instance_valid(thrown[0]):
				return
			if thrown[0].is_stunned():
				if stun_span[0] < 0.0:
					stun_span[0] = clock.now
			elif stun_span[0] >= 0.0 and stun_span[1] < 0.0:
				stun_span[1] = clock.now
		tree.physics_frame.connect(watch)
		var side := _side_of(cover)
		var at := spot(cover) + side * (half_of(cover, side) + 4.0)
		place_player(at)
		aim(-side)
		var creep := await _spawn_active(&"creep", at - side * 1.3)
		thrown.append(creep)
		await tap(&"grab")
		await physics_frames(1)
		await tap(&"grab")
		await game_seconds(2.5)
		tree.physics_frame.disconnect(watch)
		check(is_broken(cover), "§2a.3 one thrown enemy breaks the cover")
		check(stun_span[0] > 0.0 and stun_span[1] > 0.0, "control: the thrown one lay stunned and got up")
		if stun_span[1] > 0.0:
			check_near(stun_span[1] - stun_span[0], RULES[&"throw/knockdown"] + 0.5, "§2a.3 it lies 1 s of the throw and 0.5 s more", 3.0 * TICK)
		check_eq(cause_of(cover), &"throw", "§2a.3 Events.thing_broken says a throw")
		var biggest := 0.0
		for hit in hits_on(creep):
			biggest = maxf(biggest, hit["amount"])
		check_near(biggest, RULES[&"throw/damage"] * 1.5, "§2a.3 the thrown one takes the throw x 1.5", 0.01)
		var past := flat(creep.global_position - spot(cover)).dot(-_side_of(cover))
		check(past < half_of(cover, _side_of(cover)) + 0.6, "§2a.3 its flight ends on the cover: %.2f m past its middle" % past)
	await _done()
	return true


## 4: the brute's charge breaks a cover and goes on unstunned; a load-bearing
## obstacle stops and stuns it.
func test_the_brute_charges_through_a_cover_unstunned() -> bool:
	var cover := await _room_with(5020, COVER, {&"brute/piston_range_max": 0.0, &"brute/slam_close": 0.0})
	if not _found(cover, "a cover"):
		await _done()
		return true
	var side := _side_of(cover)
	var edge := half_of(cover, side)
	place_player(spot(cover) - side * (edge + 2.5))
	var brute := spawn(&"brute", spot(cover) + side * (edge + 6.0), true) as Brute
	var until := clock.now + 3.0
	while clock.now < until and brute.state != Brute.State.CHARGE:
		place_player(spot(cover) - side * (edge + 2.5))
		await physics_frames(1)
	check_eq(brute.state, Brute.State.CHARGE, "control: the brute charges at the hero behind the cover")
	# Judged where it has gone 1 m past the cover's far edge: at the end of its run a
	# wall stuns it (D-040), and so may a hazard it broke on the way (rules 2a.10).
	var passed := false
	var stunned_there := false
	until = clock.now + 2.0
	while clock.now < until and brute.state == Brute.State.CHARGE and not passed:
		await physics_frames(1)
		if flat(brute.global_position - spot(cover)).dot(-side) > edge + 1.0:
			passed = true
			stunned_there = brute.is_stunned()
	check(is_broken(cover), "§2a.4 the charge breaks the cover")
	check_eq(cause_of(cover), &"charge", "§2a.4 Events.thing_broken says the charge")
	check(passed, "§2a.4 and goes on, 1 m past the cover's far edge, still charging")
	check(not stunned_there, "§2a.4 a cover does not stun the brute")
	await _done()
	return true


## 2: a broken cover blocks neither the way nor shots and stays broken.
func test_a_broken_cover_blocks_nothing_and_stays_broken() -> bool:
	var cover := await _room_with(5030, COVER)
	if not _found(cover, "a cover"):
		await _done()
		return true
	var side := _side_of(cover)
	var edge := half_of(cover, side)
	var space := player.get_world_3d().direct_space_state
	var a := spot(cover) + side * (edge + 1.0) + Vector3.UP * 0.6
	var b := spot(cover) - side * (edge + 1.0) + Vector3.UP * 0.6
	var exclude: Array[RID] = [player.get_rid()]
	var query := PhysicsRayQueryParameters3D.create(a, b)
	query.exclude = exclude
	check(not space.intersect_ray(query).is_empty(), "control: the whole cover stops a line through it")
	for i in 3:
		await _series(cover)
	check(is_broken(cover), "control: the cover is broken")
	query = PhysicsRayQueryParameters3D.create(a, b)
	query.exclude = exclude
	var hit := space.intersect_ray(query)
	check(hit.is_empty() or hit["collider"] is Enemy, "§2a.2 a broken cover stops no shot: %s" % [hit.get("collider")])
	place_player(spot(cover) + side * (edge + 0.8))
	var key := &"move_left" if side.x > 0.5 else &"move_right" if side.x < -0.5 else &"move_up" if side.z > 0.5 else &"move_down"
	hold(key)
	await game_seconds(0.8)
	release(key)
	check(flat(player.global_position - spot(cover)).dot(side) < 0.0, "§2a.2 nor the way: the hero walks through where it stood")
	await game_seconds(10.0)
	check(is_broken(cover), "§2a.2 and it stays broken")
	await _done()
	return true


## A hazard breaks as a cover (3 heavy blows) and fires its own blow.
func test_a_broken_hazard_fires_its_own_blow() -> bool:
	var hazard := await _room_with(5040, &"hazard", {&"env/count_min": 4.0, &"env/count_max": 4.0})
	check(hazard != null, "control: a room of set 3 has a hazard")
	if hazard == null:
		await _done()
		return true
	var side := _side_of(hazard)
	var near := await _spawn_active(&"creep", spot(hazard) + side.cross(Vector3.UP) * 1.0)
	# Watched every frame: the switchboard's shock only stuns (1.5 s, rules 2.16).
	var affected := [false]
	var watch := func() -> void:
		if is_instance_valid(near) and (near.is_stunned() or not hits_on(near).is_empty()):
			affected[0] = true
	tree.physics_frame.connect(watch)
	for i in 3:
		await _series(hazard)
	await game_seconds(1.0)
	tree.physics_frame.disconnect(watch)
	check(broken_log.any(func(e: Array) -> bool: return e[0] == hazard and e[1] == &"hazard"), "§2a a hazard breaks from 3 heavy blows: %s" % [broken_log])
	check(affected[0], "§2a and fires its own blow: a creep 1 m off is hit or stunned (%s)" % hazard.get(&"kind"))
	await _done()
	return true


## 6: knocked into a cover faster than the threshold, an enemy breaks it and takes
## no slam of 2.15.
func test_knocked_into_a_cover_breaks_it_instead_of_a_slam() -> bool:
	var cover := await _room_with(5050, COVER)
	if not _found(cover, "a cover"):
		await _done()
		return true
	var side := _side_of(cover)
	# The hero out of the creep's way (the search for the cover left him by it).
	place_player(spot(cover) + side * (half_of(cover, side) + 2.5) + side.cross(Vector3.UP) * 2.5)
	var creep := await _spawn_active(&"creep", spot(cover) + side * (half_of(cover, side) + 1.0))
	# A push of 14 m/s straight at the cover (a hit's push goes away from its source).
	creep.apply_knockback(-side * 14.0)
	await game_seconds(0.8)
	check(is_broken(cover), "§2a.6 an enemy knocked into a cover at 14 m/s breaks it")
	check_eq(cause_of(cover), &"knock", "§2a.6 Events.thing_broken says a knock")
	var slams := hits_on(creep).filter(func(h: Dictionary) -> bool: return h["tag"] == Enemy.WALL_TAG)
	check(slams.is_empty(), "§2a.6 and takes no slam of 2.15")
	await _done()
	return true


## The table of 2a: a module of the drum breaks small things.
func test_a_module_breaks_small_things() -> bool:
	var small := await _room_with(5055, SMALL, {&"drum/preset": 1.0})
	if _found(small, "small things"):
		# The hero where he can stand 2 m off: with the generator's junk piles (R-75)
		# the spot by the first small thing may be taken - the hero pushed out of it, past
		# the module's reach. The first small thing he truly stands 2 m off.
		for thing: Node3D in [small] + _things(SMALL):
			var side := _side_of(thing)
			place_player(spot(thing) + side * (half_of(thing, side) + 2.0))
			await physics_frames(2)
			var off := Vector2(player.global_position.x - spot(thing).x, player.global_position.z - spot(thing).z).length()
			if off <= half_of(thing, side) + 2.1:
				small = thing
				break
		var stands := Vector2(player.global_position.x - spot(small).x, player.global_position.z - spot(small).z).length()
		check(stands <= half_of(small, _side_of(small)) + 2.1, "control: the hero 2 m off a small thing: %.2f m" % stands)
		effects.cast(&"wave")
		await game_seconds(0.5)
		check(is_broken(small), "§2a the wave of the drum breaks a small thing 2 m off")
		check_eq(cause_of(small), &"module", "§2a Events.thing_broken says a module")
	await _done()
	return true


## 1: 3-6 debris a break, gone after 6 s; never more than break/debris_max at once.
func test_debris_3_to_6_gone_after_6_s_and_never_over_the_cap() -> bool:
	var small := await _room_with(5060, SMALL)
	check_near(Tuning.default_of(&"break/debris_sec"), 6.0, "§2a.1 break/debris_sec is 6")
	check_near(Tuning.default_of(&"break/debris_max"), 60.0, "§2a.1 break/debris_max is 60")
	if not _found(small, "small things"):
		await _done()
		return true
	var before := _debris()
	var breaks_before := broken_log.size()
	await _punch_at(small, _side_of(small), 0.3)
	var made := _debris() - before
	var breaks := broken_log.size() - breaks_before
	check(breaks >= 1, "control: the blow broke a thing")
	check(made >= 3 * breaks and made <= 6 * breaks, "§2a.1 a break leaves 3-6 debris: %d for %d broken" % [made, breaks])
	await game_seconds(6.2)
	check_eq(_debris(), before, "§2a.1 the debris is gone after 6 s")
	await _done()
	# The cap at 4 for the test: three breaks never leave more than 4.
	await _room_with(5061, SMALL, {&"break/debris_max": 4.0})
	var smalls := _things(SMALL)
	check(smalls.size() >= 2, "control: two small things to break")
	var most := 0
	for thing in smalls.slice(0, 3):
		await _punch_at(thing, _side_of(thing), 0.1)
		most = maxi(most, _debris())
	check(most <= 4, "§2a.1 never more debris than break/debris_max: %d" % most)
	await _done()
	return true


## 7: 2-3 load-bearing covers in the open part of each room of set 3 (2 m off the
## walls at least).
func test_every_room_has_load_bearing_covers_in_its_open_part() -> bool:
	await start_main(5070, TOUGH.merged({&"level/rooms": 6.0, &"wave/spawn_telegraph": 0.0}, true))
	no_hit_stop()
	var counts: Dictionary = {}
	for room in 6:
		var inside := arena.get_bounds().grow(-2.0)
		var open := 0
		for entry in _bearing():
			var at: Vector3 = entry[1]
			if inside.has_point(Vector2(at.x, at.z)):
				open += 1
		counts[room_label()] = open
		if director.state == RunDirector.State.FIGHT:
			await clear_room(60.0)
		var kind := Door.KIND_FIGHT if door_of(Door.KIND_FIGHT) != null else Door.KIND_NEXT
		if director.state != RunDirector.State.CLEARED or not await walk_through(kind):
			break
	check(counts.size() >= 3, "control: the run went through the rooms: %s" % [counts])
	for label: String in counts:
		check(int(counts[label]) >= 2, "§2a.7 %s has 2-3 load-bearing covers in its open part: %d" % [label, counts[label]])
	await finish()
	return true


## 8: a hazard on the path of the brute's charge is lit with its telegraph - a red
## ring round it (fd9bfc4: Brute.hazards_on_path(), the ring 0.9 m).
func test_a_hazard_on_the_charge_path_is_lit() -> bool:
	var hazard := await _room_with(5080, &"hazard", {&"env/count_min": 4.0, &"env/count_max": 4.0, &"brute/piston_range_max": 0.0, &"brute/slam_close": 0.0})
	check(hazard != null, "control: a room of set 3 has a hazard")
	if hazard == null:
		await _done()
		return true
	var flat_in: Vector2 = hazard.get(&"inward")
	var inward := Vector3(flat_in.x, 0.0, flat_in.y).normalized()
	var along := inward.cross(Vector3.UP)
	var lane := spot(hazard) + inward * 0.8
	place_player(lane - along * 6.0)
	var brute := spawn(&"brute", lane + along * 6.0, true) as Brute
	var until := clock.now + 3.0
	while clock.now < until and brute.state != Brute.State.CHARGE_WINDUP:
		place_player(lane - along * 6.0)
		await physics_frames(1)
	check_eq(brute.state, Brute.State.CHARGE_WINDUP, "control: the brute hunches for a charge past the hazard")
	await physics_frames(3)
	var on_path: Array = brute.call(&"hazards_on_path")
	check(on_path.has(hazard), "§2a.8 the hazard 0.8 m off the path is on it: %s" % [on_path])
	# Red, strong vertices round the hazard, 0.6-1.2 m off its middle.
	var ring := 0
	for node in brute.find_children("*", "", true, false):
		var mark := node as Telegraph
		if mark == null or not mark.is_visible_in_tree() or mark.mesh == null:
			continue
		for surface in mark.mesh.get_surface_count():
			var arrays := mark.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i in points.size():
				var off := flat_distance(points[i], spot(hazard))
				if off > 0.6 and off < 1.2 and colours[i].a > 0.6 and colours[i].r > colours[i].g + 0.3:
					ring += 1
	check(ring >= 8, "§2a.8 a red ring round it in the brute's telegraph: %d vertices" % ring)
	await _done()
	return true
