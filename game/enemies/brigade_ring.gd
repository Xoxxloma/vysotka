## The Brigade's ring laid round the hero over the hall (§8ял.8) and its squeeze (§8у.14 «Стяжка кольца»): its five
## ways from its middle and the open floor along each. The Brigade's part `ring`.
extends RefCounted

## Its five ways from its middle: of RING_WAYS round, those with RING_CLEAR of open floor or more (none nearer the
## hero than his body and a worker's).
const RING_WAYS := 36
const RING_CLEAR := 1.4
## A set of ways keeps the hero this far inside its five at RING_TO (an even spread's own 2 m × cos 72° and a little
## less: the corners' widest gap 110°).
const RING_KEEP := 0.6

var brigade: Brigade
## Its ways from its middle (flat, unit) and the open floor along each (m); empty - the five at even turns (a ring
## not laid in a room).
var ways: Array[Vector3] = []
var reaches: Array[float] = []
## The middle and the turn it was laid at (the ways' order round the middle).
var _middle: Vector3 = Vector3.ZERO
var _turn: float = 0.0


func _init(owner_brigade: Brigade) -> void:
	brigade = owner_brigade


## True once laid in a room: its places are open by its ways' own measure.
func is_laid() -> bool:
	return ways.size() == Brigade.COUNT


## Laid round `middle` (the hero's spot, Brigade.open_floor.ring_middle) at `turn` (§8ял.8: almost all the floor
## inside); its radius back - the farthest of its ways' open floor (it closes from there, its places on the walls till
## it comes in past them), RING_FROM when not laid. Its ways those of RING_WAYS round and the open floor's four corners
## with RING_CLEAR of open floor or more; of the sets of five (_sets) the one whose five on the walls hold the most
## floor (_most_floor).
func lay(middle: Vector3, turn: float) -> float:
	_middle = middle
	_turn = turn
	ways.clear()
	reaches.clear()
	var body := brigade.open_floor.widest_body()
	var room := brigade.arena().grow(-body)
	var far := room.size.length()
	var corners: Array[Vector3] = []
	var round_ways := _ways_round(room, corners)
	var open_ways: Array[Vector3] = []
	var open_reach: Array[float] = []
	for way in round_ways:
		var reach := _middle.distance_to(brigade.open_floor.open(_middle + way * far, _middle, body, true))
		if reach >= RING_CLEAR:
			open_ways.append(way)
			open_reach.append(reach)
	if open_ways.size() < Brigade.COUNT:
		return Brigade.RING_FROM
	for pick: int in _most_floor(_sets(open_ways, round_ways.size(), corners), open_ways, open_reach):
		ways.append(open_ways[pick])
		reaches.append(open_reach[pick])
	var farthest: float = reaches.max()
	return maxf(farthest, Brigade.RING_TO)


## RING_WAYS ways round from the turn and the ways to `room`'s four corners (into `corners` too), in their order round
## the middle.
func _ways_round(room: Rect2, corners: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in RING_WAYS:
		var angle := _turn + TAU * float(k) / float(RING_WAYS)
		out.append(Vector3(cos(angle), 0.0, sin(angle)))
	for corner: Vector2 in [room.position, Vector2(room.end.x, room.position.y), room.end, Vector2(room.position.x, room.end.y)]:
		var to := Vector3(corner.x, 0.0, corner.y) - _middle
		if to.length() > 0.01:
			corners.append(to.normalized())
			out.append(to.normalized())
	out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _angle_of(a) < _angle_of(b))
	return out


## The sets of five of `open_ways` (indices): spread evenly over them (turned by each of them while all `count` are
## open), and the four corners with the open way halving the widest gap between them.
func _sets(open_ways: Array[Vector3], count: int, corners: Array[Vector3]) -> Array:
	var sets: Array = []
	var spread := func(turned: int) -> Array[int]:
		var picks: Array[int] = []
		for index in Brigade.COUNT:
			picks.append((floori((float(index) + 0.5) * float(open_ways.size()) / float(Brigade.COUNT)) + turned) % open_ways.size())
		picks.sort()
		return picks
	sets.append(spread.call(0))
	if open_ways.size() == count:
		for turned in range(1, open_ways.size()):
			sets.append(spread.call(turned))
	var at_corners: Array[int] = []
	for corner in corners:
		var found := open_ways.find(corner)
		if found >= 0:
			at_corners.append(found)
	if at_corners.size() == 4:
		var picks := _corners_and_fifth(open_ways, at_corners)
		if not picks.is_empty():
			sets.append(picks)
	return sets


## The four corners (`at_corners`, indices of `open_ways`) and the open way nearest the middle of the widest gap
## between them; empty without one.
func _corners_and_fifth(open_ways: Array[Vector3], at_corners: Array[int]) -> Array[int]:
	at_corners.sort()
	var widest := -1.0
	var fifth := -1
	for index in 4:
		var from := at_corners[index]
		var to := at_corners[(index + 1) % 4]
		var gap := wrapf(_angle_of(open_ways[to]) - _angle_of(open_ways[from]), 0.0, TAU)
		if gap > widest:
			var halfway := wrapf(_angle_of(open_ways[from]) + gap * 0.5, 0.0, TAU)
			var best := -1
			for k in open_ways.size():
				if at_corners.has(k):
					continue
				if best < 0 or absf(angle_difference(_angle_of(open_ways[k]), halfway)) < absf(angle_difference(_angle_of(open_ways[best]), halfway)):
					best = k
			if best >= 0:
				widest = gap
				fifth = best
	if fifth < 0:
		return []
	var picks: Array[int] = at_corners.duplicate()
	picks.append(fifth)
	picks.sort()
	return picks


## Of `sets` the one whose five on the walls hold the most floor, of those keeping the hero RING_KEEP inside it at
## RING_TO (none keeps him - by a wall, in a corner: the first, the even spread).
func _most_floor(sets: Array, open_ways: Array[Vector3], open_reach: Array[float]) -> Array:
	var chosen: Array = sets[0]
	var most := -1.0
	for picks: Array in sets:
		var walls := PackedVector2Array()
		var small := PackedVector2Array()
		for pick: int in picks:
			var on := _middle + open_ways[pick] * open_reach[pick]
			var near := _middle + open_ways[pick] * minf(Brigade.RING_TO, open_reach[pick])
			walls.append(Vector2(on.x, on.z))
			small.append(Vector2(near.x, near.z))
		if _keeps(small, Vector2(_middle.x, _middle.z)) < RING_KEEP:
			continue
		var area := _area(walls)
		if area > most:
			most = area
			chosen = picks
	return chosen


## A flat way's angle (0..TAU) from the turn: the ring's order round its middle.
func _angle_of(way: Vector3) -> float:
	return wrapf(atan2(way.z, way.x) - _turn, 0.0, TAU)


## How far `point` is inside `polygon` (its nearest side; negative outside).
static func _keeps(polygon: PackedVector2Array, point: Vector2) -> float:
	var nearest := INF
	for index in polygon.size():
		var a := polygon[index]
		var b := polygon[(index + 1) % polygon.size()]
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)))
	return nearest if Geometry2D.is_point_in_polygon(point, polygon) else -nearest


## A polygon's area.
static func _area(polygon: PackedVector2Array) -> float:
	var twice := 0.0
	for index in polygon.size():
		var a := polygon[index]
		var b := polygon[(index + 1) % polygon.size()]
		twice += a.x * b.y - b.x * a.y
	return absf(twice) * 0.5


## Its five's places round `middle` at `radius`: along its ways (each no farther than its open floor), or - not laid
## - at even turns from `turn`.
func places(middle: Vector3, radius: float, turn: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for index in Brigade.COUNT:
		if is_laid():
			out.append(middle + ways[index] * minf(radius, reaches[index]))
			continue
		var angle := turn + TAU * float(index) / float(Brigade.COUNT)
		out.append(middle + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	return out


## Its chains as long as their two places are apart (RING_LINK_MIN at least):
## taut where the five stand at their places, along the walls too.
func lengths(spots: Array[Vector3]) -> void:
	var chains := brigade.chains
	if spots.size() != Brigade.COUNT or chains.size() != Brigade.COUNT:
		return
	for index in Brigade.COUNT:
		var apart := Brigade.flat(spots[index]).distance_to(Brigade.flat(spots[(index + 1) % Brigade.COUNT]))
		chains[index].length = maxf(apart, Brigade.RING_LINK_MIN)


## §8у.14 «Стяжка кольца»: the ring closed round `middle` (its hold), the chain
## squeezes - a hero inside its pentagon (the five as they stand) takes one strike
## of the chain (t2boss/chain_damage, chain_knockback outward from the middle); in a
## dash he goes through (note_dodged, «Встречный»). Out of it - dashed through
## the chain or by a stunned one's hole - nothing.
func squeeze(middle_at: Vector3) -> void:
	# The squeeze is the ring's one strike at its hold: its push could throw the hero on the taut chain for a
	# second bite, so the chain rests the hold.
	for chain in brigade.chains:
		chain.rest(Brigade.tuned(&"t2boss/ring_hold"))
	var pentagon := PackedVector2Array()
	for worker in brigade.workers:
		pentagon.append(Vector2(worker.global_position.x, worker.global_position.z))
	if pentagon.size() < 3 or not brigade.is_inside_tree():
		return
	var middle := Vector2(middle_at.x, middle_at.z)
	var reach := Brigade.RING_TO
	for corner in pentagon:
		reach = maxf(reach, corner.distance_to(middle))
	# §8ял.8: its middle outside the five (a ring by a wall, in a corner: its ways
	# fanned over the open floor) - the walls close it: a hero within RING_TO of
	# its middle is in it too.
	var fanned := not Geometry2D.is_point_in_polygon(middle, pentagon)
	var shape := SphereShape3D.new()
	shape.radius = reach + 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(middle.x, BrigadeChain.HAND_HEIGHT, middle.y))
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in brigade.get_world_3d().direct_space_state.intersect_shape(query, 4):
		var found := result.get("collider") as Hurtbox
		if found == null:
			continue
		var at := Vector2(found.global_position.x, found.global_position.z)
		if not Geometry2D.is_point_in_polygon(at, pentagon) and not (fanned and at.distance_to(middle) <= Brigade.RING_TO):
			continue
		var away := Vector3(at.x - middle.x, 0.0, at.y - middle.y)
		var hit := HitInfo.make(Brigade.tuned(&"t2boss/chain_damage") * Enemy.damage_scale_of(null), HitInfo.KIND_CONTACT, brigade, away.normalized() if away.length() > 0.01 else Vector3.BACK, Brigade.tuned(&"t2boss/chain_knockback"), BrigadeChain.TAG).afar()
		if HeroBite.bite(found, hit, brigade):  # once in t2boss/chain_rehit
			brigade.squeezed.emit()
