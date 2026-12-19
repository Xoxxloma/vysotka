## Task 83.2 (rules §8яяа.2): the Zone's anomalies by the room's seed - 10-14
## (`zone/count_min`, `zone/count_max`) of the three kinds, each kind at least three
## times, `zone/radius` m round, on the free floor between the way in and the way
## out (BAND), never at the hero's spawn or before the way out, a gap between two.
## There is always a way to the way out (reachable()): a draw that shuts it is drawn
## again (TRIES times); after that the anomaly nearest the straight line goes till
## the way opens.
## No class_name: preload("res://run/easter/zone_plan.gd").
extends RefCounted

## «мясорубка» - damage; «жарка» - damage and fire; «трамплин» - damage and a throw.
const MEAT := &"meat"
const FRY := &"fry"
const SPRING := &"spring"
const KINDS: Array[StringName] = [MEAT, FRY, SPRING]
const TUNING: Dictionary[StringName, float] = {
	&"zone/count_min": 10.0,
	&"zone/count_max": 14.0,
	## An anomaly's radius, m (the hero in it - inside by his middle).
	&"zone/radius": 1.2,
}
## The rows the anomalies stand in (z from, z to): south of the way out's front,
## north of the spawn.
const BAND := Vector2(-7.6, 5.4)
## Clear of the spawn and of the way out's front, m; the least gap between two, m.
const SPAWN_CLEAR := 3.5
const EXIT_CLEAR := 2.6
const GAP := 0.5
## The hero's half-width for the way's check, m; its grid's step, m.
const HERO_RADIUS := 0.4
const STEP := 0.5
const TRIES := 40
const SPOT_TRIES := 300


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The anomalies of `layout` (the Zone) for `seed`: {kind, at: Vector2, radius} each;
## the way from its spawn to its way out kept open.
static func make(layout: RoomLayout, seed: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for attempt in TRIES:
		out = _draw(layout, hash([seed, &"zone", attempt]))
		if reachable(layout, out):
			return out
	while not out.is_empty() and not reachable(layout, out):
		out.remove_at(_nearest_line(layout, out))
	return out


## True when the hero gets from `layout`'s spawn to the front of its way out
## without stepping into one of `anomalies` or an obstacle.
static func reachable(layout: RoomLayout, anomalies: Array[Dictionary]) -> bool:
	var half := layout.size * 0.5
	var columns := int(layout.size.x / STEP)
	var rows := int(layout.size.y / STEP)
	var start := _cell(layout, layout.player_spawn)
	var goal := _cell(layout, exit_front(layout))
	var free := PackedByteArray()
	free.resize(columns * rows)
	for row in rows:
		for column in columns:
			var point := Vector2(-half.x + (column + 0.5) * STEP, -half.y + (row + 0.5) * STEP)
			free[row * columns + column] = 1 if _open(layout, anomalies, point) else 0
	var seen := PackedByteArray()
	seen.resize(columns * rows)
	var queue: Array[Vector2i] = [start]
	seen[start.y * columns + start.x] = 1
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		if (at - goal).length_squared() <= 1:
			return true
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next := at + step
			if next.x < 0 or next.y < 0 or next.x >= columns or next.y >= rows:
				continue
			var index := next.y * columns + next.x
			if seen[index] == 0 and free[index] == 1:
				seen[index] = 1
				queue.append(next)
	return false


## The floor point before `layout`'s way out the hero walks to.
static func exit_front(layout: RoomLayout) -> Vector2:
	var door := layout.doors[0] if not layout.doors.is_empty() else Vector2.ZERO
	return door + layout.inward_normal(door) * 1.0


## The anomaly of `anomalies` whose round holds `point`; -1 none.
static func at_point(anomalies: Array[Dictionary], point: Vector2, margin: float = 0.0) -> int:
	for index in anomalies.size():
		var anomaly: Dictionary = anomalies[index]
		if point.distance_to(anomaly["at"]) <= float(anomaly["radius"]) + margin:
			return index
	return -1


static func _draw(layout: RoomLayout, seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var low := roundi(tuned(&"zone/count_min"))
	var count := rng.randi_range(low, maxi(roundi(tuned(&"zone/count_max")), low))
	var radius := maxf(tuned(&"zone/radius"), 0.3)
	var kinds: Array[StringName] = []
	for index in count:
		kinds.append(KINDS[index % KINDS.size()])
	for index in range(kinds.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var kept := kinds[index]
		kinds[index] = kinds[other]
		kinds[other] = kept
	var out: Array[Dictionary] = []
	var half_x := layout.size.x * 0.5 - radius
	for kind in kinds:
		for attempt in SPOT_TRIES:
			var at := Vector2(rng.randf_range(-half_x, half_x), rng.randf_range(BAND.x, BAND.y))
			if _fits(layout, out, at, radius):
				out.append({"kind": kind, "at": at, "radius": radius})
				break
	return out


static func _fits(layout: RoomLayout, placed: Array[Dictionary], at: Vector2, radius: float) -> bool:
	if not layout.is_free(at, radius * 0.5):
		return false
	if at.distance_to(layout.player_spawn) < SPAWN_CLEAR + radius or at.distance_to(exit_front(layout)) < EXIT_CLEAR + radius:
		return false
	for other: Dictionary in placed:
		if at.distance_to(other["at"]) < radius + float(other["radius"]) + GAP:
			return false
	return true


static func _open(layout: RoomLayout, anomalies: Array[Dictionary], point: Vector2) -> bool:
	return layout.is_free(point, HERO_RADIUS) and at_point(anomalies, point, HERO_RADIUS) < 0


static func _cell(layout: RoomLayout, point: Vector2) -> Vector2i:
	var half := layout.size * 0.5
	return Vector2i(clampi(int((point.x + half.x) / STEP), 0, int(layout.size.x / STEP) - 1), clampi(int((point.y + half.y) / STEP), 0, int(layout.size.y / STEP) - 1))


static func _nearest_line(layout: RoomLayout, anomalies: Array[Dictionary]) -> int:
	var from := layout.player_spawn
	var to := exit_front(layout)
	var best := 0
	var best_distance := INF
	for index in anomalies.size():
		var at: Vector2 = anomalies[index]["at"]
		var distance := at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best
