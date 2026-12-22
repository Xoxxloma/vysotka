## Acceptance, rules 2.13 as the author's word of 10 Dec has it (df33de95, task 41: «если рывок длинный, а на
## полу дыра (лифт или то, что пропал пол в конкретном испытании), рывком нельзя его перепрыгнуть» - a bug):
## a dash that ends on the floor past a hole carries the hero over it - no fall; a dash or a push that ends over
## the hole, or stops at a wall over it, falls: 25 and back by the edge he went over. The lift shaft and a fallen
## section of «Капремонт» (decree capital). His walk as ever: test_qa_fall, test_qa_shaft, test_qa_decree_capital31.
## The base dash is 3.5 m (player/dash_speed 17.5 x player/dash_duration 0.2), the shaft 3 m, a section of
## «Капремонт» 4 m: the long dash here by player/dash_speed (as «Туполин» lengthens it, upgrade/tupolin).
## Each crossing on a line the test finds over the pit: his start short of its near edge, open floor for his body
## past it, no wall on the way.
extends "res://tests/qa/qa_base.gd"

const FALL := 25.0
## The long dash: as long as the line over the pit needs (its body CLEAR past it), at most this.
const LONG_MAX := 8.0
## His start short of the pit's edge: the long dash and the push (his body 0.4 clear of it), the short dash.
const LEAD := 0.8
const SHORT_LEAD := 1.2
## His centre this far inside the pit at the short dash's end, and his body this far clear past it after the long.
const INSIDE := 0.5
const CLEAR := 0.6
## Back by the edge he went over: on his side of it, at most this far off.
const BACK_NEAR := 1.6
## The push across the shaft, and the floor it needs past its start (its slide to a stop, 5.2 m by the friction).
const PUSH := 25.0
const PUSH_FLOOR := 6.0
const QUIET := {
	&"env/count_max": 0.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## «Капремонт» by F1 in tier 1 (the tier's plan), its falls hastened (a fall a second, 0.5 s of warning: the order
## and the choice as ever) - its pits on entry lie at the walls (from the edges in), no floor past them.
const CAPITAL := {
	&"decree/force": 1.0, &"decree/capital_period": 1.0, &"decree/capital_period_spread": 0.0,
	&"decree/capital_gap": 0.5, &"decree/capital_warn": 0.5,
}
## The falls waited for at most this long (till the decree's falls_due are down).
const FALLS_SEC := 40.0

var falls: Array[Vector3] = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, QUIET.merged(knobs, true))
	no_hit_stop()
	await stage()
	# The grey room (open_room): the scene measured on its floor, its block and its shaft.
	await open_room()
	_listen()
	await physics_frames(2)


func _listen() -> void:
	falls = []
	if not Events.player_fell.is_connected(_on_fell):
		Events.player_fell.connect(_on_fell)


func _on_fell(at: Vector3) -> void:
	falls.append(at)


func finish() -> void:
	if Events.player_fell.is_connected(_on_fell):
		Events.player_fell.disconnect(_on_fell)
	await super.finish()


# --- the shaft ------------------------------------------------------------------------------------------------

## The long dash over the shaft lands on the floor past it: no fall, nothing taken. The short one that ends over
## it falls: 25, back by its near edge. The long one north into the wall over it: stopped over the pit - a fall.
func test_the_dash_over_the_shaft_lands_past_it_or_falls_where_it_ends() -> bool:
	await _setup(4111)
	var shaft := arena.get_shaft()
	check(shaft.has_area(), "control: the grey room has its shaft")
	if not shaft.has_area():
		await finish()
		return true
	# The short dash, the base 3.5 m: it ends over the shaft.
	var reach := _reach()
	var short := _line_over(shaft, SHORT_LEAD, reach, false)
	check(not short.is_empty(), "control: a line into the shaft for the base dash of %.1f m, its end %.1f m inside" % [reach, INSIDE])
	if not short.is_empty():
		await _short_dash_falls(short, "§2.13 the shaft")
	# The long dash: over the shaft and on.
	var long := _line_over(shaft, LEAD, LONG_MAX, true)
	check(not long.is_empty(), "control: a line over the shaft with floor past it for a dash of up to %.1f m" % LONG_MAX)
	if not long.is_empty():
		await _long_dash_lands(long, "§2.13 the shaft")
	# The long dash north into the wall the shaft stands at: stopped over the pit, he falls.
	_lengthen(LONG_MAX)
	var start := Vector3(shaft.get_center().x, 0.0, shaft.end.y + SHORT_LEAD)
	var wall := _wall_ahead(start, Vector3.FORWARD, _reach() + Player.BODY_RADIUS)
	var stop := start + Vector3.FORWARD * (wall - Player.BODY_RADIUS)
	check(wall < _reach() + Player.BODY_RADIUS and arena.over_pit(stop), "control: the wall %.2f m ahead stops a dash of %.1f m over the shaft" % [wall, _reach()])
	place_player(start)
	await physics_frames(2)
	await game_seconds(1.0)
	var hp := player.health.hp
	var before := falls.size()
	await _dash(Vector3.FORWARD)
	check_eq(falls.size() - before, 1, "§2.13 a long dash stopped by the wall over the shaft: he falls")
	check_near(hp - player.health.hp, FALL, "§2.13 for 25", 0.001)
	_check_back(start, Vector3.FORWARD, shaft.end.y, "§2.13 the dash into the wall over the shaft")
	await finish()
	return true


## A push across the shaft that ends on the floor past it: no fall, the blow's 1 and nothing more.
func test_a_push_over_the_shaft_lands_past_it() -> bool:
	await _setup(4112)
	var shaft := arena.get_shaft()
	var line := _line_over(shaft, LEAD, PUSH_FLOOR, true, PUSH_FLOOR) if shaft.has_area() else []
	check(not line.is_empty(), "control: a line over the shaft with %.1f m of floor from his start" % PUSH_FLOOR)
	if line.is_empty():
		await finish()
		return true
	var start: Vector3 = line[0]
	var dir: Vector3 = line[1]
	var far: float = line[3]
	place_player(start)
	await physics_frames(2)
	var hp := player.health.hp
	var over := false
	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, null, dir, PUSH))
	for i in 90:
		await physics_frames(1)
		over = over or arena.over_pit(player.global_position)
	check(over, "control: the push carried his centre over the shaft")
	check(falls.is_empty(), "§2.13 a push of %.0f m/s that ends on the floor past the shaft: no fall" % PUSH)
	check_near(hp - player.health.hp, 1.0, "§2.13 the blow's 1, no fall's 25", 0.001)
	var gone := (player.global_position - start).dot(dir)
	check(gone > far and not arena.over_pit(player.global_position), "§2.13 on the floor past the shaft: %.2f m along, its far edge at %.2f" % [gone, far])
	await finish()
	return true


# --- «Капремонт» --------------------------------------------------------------------------------------------

## A fallen section of «Капремонт»: the short dash that ends over it falls (25, back by its near edge); the long
## dash over it lands past it, no fall. Its falls hastened till all due are down (the waves stopped, the hero on a
## section that never falls), then the decree's fight over (cleared()): no more falls.
func test_the_dash_over_a_fallen_section_lands_past_it_or_falls_where_it_ends() -> bool:
	var pits := await _capital_pits(4113)
	check(not pits.is_empty(), "control: «Капремонт» with sections down")
	var reach := _reach()
	var short := []
	var long := []
	for rect: Rect2 in pits:
		if short.is_empty():
			short = _line_over(rect, SHORT_LEAD, reach, false)
		if long.is_empty():
			long = _line_over(rect, LEAD, LONG_MAX, true)
	check(not short.is_empty(), "control: a line into a fallen section for the base dash of %.1f m, its end %.1f m inside" % [reach, INSIDE])
	check(not long.is_empty(), "control: a line over a fallen section with floor past it for a dash of up to %.1f m" % LONG_MAX)
	if not short.is_empty():
		await _short_dash_falls(short, "§2.13 «Капремонт»")
	if not long.is_empty():
		await _long_dash_lands(long, "§2.13 «Капремонт»")
	await finish()
	return true


## The fallen sections of the first «Капремонт» room the tier's plan gives (world rects: x - X, y - Z), its falls
## done and stopped (the pits stay); [] when the run met none.
func _capital_pits(run_seed: int) -> Array[Rect2]:
	var pits: Array[Rect2] = []
	await start_main(run_seed, QUIET.merged(CAPITAL, true))
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
	for step in 5:
		if StringName(director.call(&"decree_id")) == &"capital":
			break
		await clear_room()
		await physics_frames(8)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
	check_eq(StringName(director.call(&"decree_id")), &"capital", "control: «Капремонт» in a fighting room (%s)" % room_label())
	var decree: Object = director.call(&"decree")
	if decree == null:
		return pits
	var until := clock.now + 3.0
	while (decree.get(&"sections") as Array).is_empty() and clock.now < until:
		await physics_frames(1)
	# The waves stopped (their enemies gone with them; the room stays in its fight - a stopped room never clears),
	# the hero on a section that never falls; the falls come by their clock till all due are down. Then the decree
	# told its fight is over (cleared(), as the director tells it): no more falls, the pits stay.
	waves.stop()
	await physics_frames(2)
	var stand := Vector3.INF
	var can_fall: Array = decree.get(&"can_fall")
	var all: Array = decree.get(&"sections")
	for n in mini(all.size(), can_fall.size()):
		var middle := arena.to_global(Vector3((all[n] as Rect2).get_center().x, 0.0, (all[n] as Rect2).get_center().y))
		if stand == Vector3.INF and not bool(can_fall[n]) and _open(middle):
			stand = middle
	check(stand != Vector3.INF, "control: a section that never falls for the hero to wait on")
	if stand != Vector3.INF:
		place_player(stand)
	var due := int(decree.get(&"falls_due"))
	var down_at_entry := (decree.get(&"fallen") as Array).count(true)
	until = clock.now + FALLS_SEC
	while clock.now < until and (decree.get(&"fallen") as Array).count(true) < due:
		if stand != Vector3.INF and flat_distance(player.global_position, stand) > 0.5:
			place_player(stand)
		await game_seconds(0.25)
	await game_seconds(1.0)
	decree.call(&"cleared")
	await physics_frames(2)
	var sections: Array = (decree.get(&"sections") as Array).duplicate()
	var fallen: Array = (decree.get(&"fallen") as Array).duplicate()
	check(fallen.count(true) > down_at_entry, "control: the falls came: %d down of %d due (%d on entry)" % [fallen.count(true), due, down_at_entry])
	_listen()
	for n in mini(sections.size(), fallen.size()):
		if not bool(fallen[n]):
			continue
		var rect: Rect2 = sections[n]
		var a := arena.to_global(Vector3(rect.position.x, 0.0, rect.position.y))
		var b := arena.to_global(Vector3(rect.end.x, 0.0, rect.end.y))
		var world := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(b.x - a.x), absf(b.z - a.z)))
		check(arena.over_pit(Vector3(world.get_center().x, 0.0, world.get_center().y)), "control: the fallen section %s a pit of the room" % world)
		pits.append(world)
	return pits


# --- the return after a fall (the loop soak's red on f0cf2e2f; game-developer's ceb6fc66) ------------------------

## The hero's place at each fall, taken as Events.player_fell comes (before any push out of a body): what he
## stood in then.
var _put_in: Array[String] = []


func _on_fell_where(_at: Vector3) -> void:
	var blocker: Node = player.blocking_body(player.global_position)
	_put_in.append(String(blocker.name) if blocker != null else "")


## §2.13 with §8ял.4: a dash through a thing at the shaft's edge (the dash passes it) that ends over the shaft:
## the fall puts him back on open floor, never inside the thing - his safe point never taken inside a body while
## he passes it. (On f0cf2e2f it was: in a gallery the push out of a landing at a wall left him in the wall, the
## room unfinished.) A cover 0.8 m and a machine 2.4 m deep, a room laid by hand.
func test_a_fall_after_a_dash_through_a_thing_puts_him_on_open_floor() -> bool:
	await _setup(4114)
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(5)
	Events.player_fell.connect(_on_fell_where)
	for row: Array in [[Rect2(-1.5, 0.0, 3.0, 0.8), RoomLayout.BREAK_COVER, "a cover 0.8 m"], [Rect2(-2.5, 0.0, 5.0, 2.4), RoomLayout.BREAK_BEARING, "a machine 2.4 m"]]:
		var layout := RoomLayout.new()
		layout.id = &"qa_fall_back"
		layout.size = Vector2(24.0, 16.0)
		layout.player_spawn = Vector2(0.0, 3.0)
		var rects: Array[Rect2] = [row[0]]
		var kinds: Array[StringName] = [&""]
		var breaks: Array[StringName] = [row[1]]
		layout.obstacles = rects
		layout.obstacle_kinds = kinds
		layout.obstacle_breaks = breaks
		layout.shaft = Rect2(-1.5, -3.0, 3.0, 3.0)
		place_player(arena.to_global(Vector3(0.0, 0.0, 3.0)))
		await physics_frames(1)
		arena.build(layout)
		await physics_frames(3)
		place_player(arena.to_global(Vector3(0.0, 0.0, 3.0)))
		await game_seconds(1.5)
		_put_in.clear()
		var before := falls.size()
		var safe_inside := 0
		aim(Vector3.FORWARD)
		await physics_frames(1)
		Input.action_press(&"dash")
		for i in 40:
			await physics_frames(1)
			if i == 2:
				Input.action_release(&"dash")
			var safe: Vector3 = player.call(&"safe_point")
			if safe != Vector3.INF and player.blocking_body(safe) != null:
				safe_inside += 1
			if falls.size() > before and not player.is_dashing():
				break
		Input.action_release(&"dash")
		await physics_frames(3)
		check_eq(falls.size() - before, 1, "control (%s): the dash through it ended over the shaft - a fall" % row[2])
		check_eq(safe_inside, 0, "§2.13 (%s): no safe point taken inside it as he passed" % row[2])
		check(not _put_in.is_empty() and _put_in.all(func(n: String) -> bool: return n.is_empty()), "§2.13 (%s): the fall puts him on open floor, in nothing: %s" % [row[2], _put_in])
		check(player.blocking_body(player.global_position) == null, "§2.13 (%s): and he stands free after it" % row[2])
	Events.player_fell.disconnect(_on_fell_where)
	await finish()
	return true


# --- the dashes -----------------------------------------------------------------------------------------------

## The short dash along `line` ends over the pit: one fall, 25, back by its near edge.
func _short_dash_falls(line: Array, what: String) -> void:
	var start: Vector3 = line[0]
	var dir: Vector3 = line[1]
	var near: float = line[2]
	place_player(start)
	await physics_frames(2)
	await game_seconds(1.0)
	var hp := player.health.hp
	var before := falls.size()
	await _dash(dir)
	check_eq(falls.size() - before, 1, "%s: a dash of %.1f m that ends %.1f m into the pit: he falls" % [what, _reach(), _reach() - near])
	check_near(hp - player.health.hp, FALL, "%s: for 25" % what, 0.001)
	_check_back(start, dir, _edge_at(start, dir, near), what)


## The long dash along `line` (its length line[4]) goes over the pit and lands past it: no fall, nothing taken.
func _long_dash_lands(line: Array, what: String) -> void:
	var start: Vector3 = line[0]
	var dir: Vector3 = line[1]
	var far: float = line[3]
	_lengthen(float(line[4]))
	place_player(start)
	await physics_frames(2)
	await game_seconds(1.0)
	var hp := player.health.hp
	var before := falls.size()
	var over := await _dash(dir)
	check(over, "control (%s): the dash carried his centre over the pit" % what)
	check_eq(falls.size() - before, 0, "%s: a dash of %.1f m that ends on the floor past the pit: no fall" % [what, _reach()])
	check_near(player.health.hp, hp, "%s: nothing taken" % what, 0.001)
	var gone := (player.global_position - start).dot(dir)
	check(gone > far + Player.BODY_RADIUS and not arena.over_pit(player.global_position, Player.BODY_RADIUS - 0.05), "%s: he stands past the pit, %.2f m along (its far edge %.2f)" % [what, gone, far])


## After a fall: on the floor on his own side of the edge he went over, at most BACK_NEAR off it.
func _check_back(start: Vector3, dir: Vector3, edge: float, what: String) -> void:
	var at := player.global_position
	var axis := at.x if absf(dir.x) > 0.5 else at.z
	var toward := signf(dir.x if absf(dir.x) > 0.5 else dir.z)
	var short_of := (edge - axis) * toward
	check(not arena.over_pit(at), "%s: back on the floor: %s" % [what, at.snappedf(0.01)])
	check(short_of > 0.0 and short_of <= BACK_NEAR, "%s: back by the edge he went over, %.2f m short of it" % [what, short_of])
	check(absf((at - start).cross(dir).y) < 0.5, "%s: where he went over, %.2f m aside" % [what, absf((at - start).cross(dir).y)])


## A dash along `dir` by the keys' way (the aim, the dash key); true when his centre was over a pit in it.
func _dash(dir: Vector3) -> bool:
	aim(dir)
	await physics_frames(1)
	Input.action_press(&"dash")
	for i in 4:
		await physics_frames(1)
		if player.is_dashing():
			break
	Input.action_release(&"dash")
	var over := arena.over_pit(player.global_position)
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var cap := clock.now + 10.0
	while player.is_dashing() and clock.now < cap:
		over = over or arena.over_pit(player.global_position)
		await physics_frames(1)
	await physics_frames(3)
	return over


## The dash's length now: player/dash_speed x player/dash_duration.
func _reach() -> float:
	return Tuning.f(&"player/dash_speed", game_knob(&"player/dash_speed")) * _duration()


func _duration() -> float:
	return Tuning.f(&"player/dash_duration", game_knob(&"player/dash_duration"))


## A dash of `length` m by its speed (as «Туполин» lengthens it), its time as the game has it.
func _lengthen(length: float) -> void:
	knob(&"player/dash_speed", length / maxf(_duration(), 0.001))


# --- the lines ------------------------------------------------------------------------------------------------

## A line over the pit `rect` (world: x - X, y - Z): [start, dir, near, far, length] - his start `lead` m short
## of the rect's edge, the pit he meets from `near` to `far` m along it. `carry`: a dash of `length` (at most
## `reach`) lands with his body CLEAR past `far`, the floor open to there and to `floor_to`; else the dash of
## `reach` ends INSIDE m or more inside the pit. No wall on the way to its end; his start on open floor. [] when
## the rect has none.
func _line_over(rect: Rect2, lead: float, reach: float, carry: bool, floor_to: float = 0.0) -> Array:
	for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var across_x := absf(dir.x) > 0.5
		var side_from := rect.position.y if across_x else rect.position.x
		var side_to := rect.end.y if across_x else rect.end.x
		var middle := (side_from + side_to) * 0.5
		var edge := (rect.position.x if dir.x > 0.0 else rect.end.x) if across_x else (rect.position.y if dir.z > 0.0 else rect.end.y)
		for offset: float in [0.0, -1.0, 1.0, -2.0, 2.0]:
			var along := middle + offset
			if along < side_from + 0.6 or along > side_to - 0.6:
				continue
			var at_edge := Vector3(edge, 0.0, along) if across_x else Vector3(along, 0.0, edge)
			var start := at_edge - dir * lead
			if not _open(start):
				continue
			var span := _pit_span(start, dir, reach + 2.0)
			if span.x < 0.0:
				continue
			var length := reach
			var fits := false
			if carry:
				length = span.y + Player.BODY_RADIUS + CLEAR
				var floor_end := maxf(length + 0.5, floor_to)
				fits = length <= reach and _open(start + dir * length)
				var t := span.y + 0.05
				while fits and t <= floor_end:
					fits = not arena.over_pit(start + dir * t)
					t += 0.25
				fits = fits and _wall_ahead(start, dir, floor_end + Player.BODY_RADIUS) >= floor_end + Player.BODY_RADIUS
			else:
				fits = span.x < reach - INSIDE and span.y >= reach + INSIDE
				fits = fits and _wall_ahead(start, dir, reach + Player.BODY_RADIUS) >= reach + Player.BODY_RADIUS
			if fits:
				return [start, dir, span.x, span.y, length]
	return []


## Where along `dir` from `from` the first pit begins and that pit ends (m, by 0.05); (-1, -1) when none within
## `length`.
func _pit_span(from: Vector3, dir: Vector3, length: float) -> Vector2:
	var near := -1.0
	var t := 0.0
	while t <= length:
		var over := arena.over_pit(from + dir * t)
		if over and near < 0.0:
			near = t
		elif not over and near >= 0.0:
			return Vector2(near, t)
		t += 0.05
	return Vector2(near, length) if near >= 0.0 else Vector2(-1.0, -1.0)


## Open floor for his body at `at`: no pit within his body and a margin, nothing of the world or an enemy in it.
func _open(at: Vector3) -> bool:
	var local := arena.to_local(at)
	var inside := arena.get_bounds().grow(-Player.BODY_RADIUS).has_point(Vector2(local.x, local.z))
	return inside and not arena.over_pit(at, Player.BODY_RADIUS + 0.15) and not player.body_blocked_at(at)


## How far along `dir` from `from` a wall stands (the world's bodies at 1.6 m, over the pits' low rails), up to
## `length`; `length` when none.
func _wall_ahead(from: Vector3, dir: Vector3, length: float) -> float:
	var space := player.get_world_3d().direct_space_state
	var up := Vector3.UP * 1.6
	var query := PhysicsRayQueryParameters3D.create(from + up, from + up + dir * length, Layers.WORLD)
	var exclude: Array[RID] = [player.get_rid()]
	query.exclude = exclude
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return length
	return flat_distance(hit["position"], from)


## The pit's near edge along `dir` from `start`, `near` m on: its x (along x) or z (along z).
static func _edge_at(start: Vector3, dir: Vector3, near: float) -> float:
	var at := start + dir * near
	return at.x if absf(dir.x) > 0.5 else at.z
