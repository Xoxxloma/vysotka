## A crowd of enemies for the art test: a fight holds 6-10 enemies of different
## types (the author), and a room is judged with them in it. Two models so far:
## three of four are creeps with blades (the first stylized enemy, at the
## height of its file), one of four a brute at 2.3 m; each walks with its own
## phase and pace so they do not step in time.
##
## A creep far from its place sprints (Lean_Forward_Sprint) and near it sneaks
## (Sneaky_Walk, also its stance). A creep that stands by the hero strikes him
## now and then (Double_Combo_Attack or Thrust_Slash): each on a clock of its
## own, so the blows come one after another, and no more than
## ATTACKERS_AT_ONCE strike at a time (the rest wait their turn, as the
## enemies of a brawler take turns to attack). A blow of the
## hero's (ArtActor.knock_back) throws one back; it gets up and comes again.
##
## They walk up to the hero and stand round him 1.5-3 m away: the places round
## him (two rings, a third for a big crowd) are shared out, each takes the free
## one nearest to it and keeps it; a place in an obstacle, over the hole or
## behind a stub is no place. On the way: a push away from each other and from
## the obstacles (circles and rectangles on the floor); walls and props stop
## them by their bodies. A push alone leaves some stuck in the pockets between
## props, so the crowd shares one coarse field of distances to the hero (cells
## of 0.5 m) and follows it round what stands in the way; with nothing in
## between they walk straight.
extends Node3D

const ArtActor := preload("res://art_test/art_actor.gd")
## The creep at the height of its file (assets/characters/creep_blades/notes.md);
## the brute as tall as in the art scene.
const CREEP_HEIGHT := 1.75
const BRUTE_HEIGHT := 2.3
## One in this many is a brute: 8 are 6 creeps and 2 brutes.
const BRUTE_EVERY := 4
const CREEP_WALK := "Sneaky_Walk"
const CREEP_RUN := "Lean_Forward_Sprint"
const CREEP_ATTACKS: PackedStringArray = ["Double_Combo_Attack", "Thrust_Slash"]
const CREEP_HIT := "BeHit_FlyUp"
const RING_MIN := 1.5
const RING_MAX := 3.0
## A creep sprints when its place is further than SPRINT_FROM and sneaks once
## it is nearer than SPRINT_UNTIL (between the two it keeps what it does).
const CREEP_SPRINT_SPEED := 4.6
const CREEP_SNEAK_SPEED := 1.0
const SPRINT_FROM := 4.0
const SPRINT_UNTIL := 2.5
const BRUTE_SPEED := 2.4
## A creep standing this close to the hero strikes: the first blow after
## ATTACK_FIRST seconds (from .. to), then a pause of ATTACK_EVERY after each.
const ATTACK_REACH := 2.4
const ATTACK_FIRST := Vector2(0.3, 3.0)
const ATTACK_EVERY := Vector2(1.5, 4.0)
const ATTACKERS_AT_ONCE := 3
## Each one is this much faster or slower, and plays its walk so.
const PACE_SPREAD := 0.12
## The pull that starts a step and the one under which it stops (no jitter).
const START_PULL := 0.3
const STOP_PULL := 0.1
## Where they appear: off the walls, away from the hero.
const SPAWN_MARGIN := 1.2
const SPAWN_MIN_DISTANCE := 5.0
## The radius of a body of 1.8 m (the hero's); the others in proportion.
const BODY_RADIUS := 0.35
const BODY_GAP := 0.2
const OBSTACLE_GAP := 0.35
const PUSH := 2.0
## How hard one whose place is across the hero is turned round him.
const GO_ROUND := 0.9
## The places round the hero: (radius, how many at most). A ring has as many
## places as there are left to stand, evenly round (a place that is no place
## goes on to the next ring): 15 are 8 and 7, a full ring each. 1.5-3 m for
## 20; a big crowd stands further.
const RINGS: Array[Vector2] = [Vector2(1.7, 8.0), Vector2(2.8, 12.0), Vector2(3.9, 16.0)]
## Places are shared out this often; one's own place counts this much nearer
## (so they do not swap back and forth).
const SLOTS_EVERY_SEC := 0.25
const KEEP_SLOT := 1.5
const PLACES_PER_RING := 100
## A place further out counts this much further, so the inner ring fills first.
const RING_COST := 1.2
const BRUTE_UNUSABLE: PackedStringArray = ["Elbow_Strike"]
## The field: its cells, how close to an obstacle or a wall a cell is shut, how
## often at most it follows the hero.
const CELL := 0.5
const CELL_CLEARANCE := 0.35
const FIELD_EVERY_SEC := 0.2
const DIAGONAL := 1.41421356
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0),
	Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

var enemies: Array[Node3D] = []
## The creeps and the brutes among them.
var creeps: Array[Node3D] = []
var brutes: Array[Node3D] = []
## Circles (x, z, radius) and rectangles on the floor (x, z) the crowd walks round.
var obstacle_circles: Array[Vector3] = []
var obstacle_rects: Array[Rect2] = []

var _hero: Node3D
var _actors: Array[ArtActor] = []
var _ring: PackedFloat32Array = PackedFloat32Array()
var _speed: PackedFloat32Array = PackedFloat32Array()
var _body: PackedFloat32Array = PackedFloat32Array()
var _walking: Array[bool] = []
var _creep: Array[bool] = []
var _sprinting: Array[bool] = []
var _pace: PackedFloat32Array = PackedFloat32Array()
## Seconds of standing by the hero until a creep's next blow; which blow is next.
var _attack_in: PackedFloat32Array = PackedFloat32Array()
var _next_attack: PackedInt32Array = PackedInt32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The place of each, by its key (ring * PLACES_PER_RING + step); -1: none,
## it keeps to the ring of _ring. Where the places are now, by key.
var _slot: PackedInt32Array = PackedInt32Array()
var _places: Dictionary[int, Vector3] = {}
var _slot_age: float = SLOTS_EVERY_SEC
var _room: Rect2 = Rect2()
var _cols: int = 0
var _rows: int = 0
var _shut: PackedByteArray = PackedByteArray()
var _field: PackedFloat32Array = PackedFloat32Array()
var _field_cell: int = -1
var _field_age: float = 0.0


## `count` enemies: creeps from copies of `creep_template`, brutes from copies
## of `brute_template` (GLB scenes, not in the tree; null: grey capsules),
## spread over `room` (x, z) away from `hero`. Set the obstacles first; call
## before add_child; the same `rng_seed` gives the same crowd.
func setup(creep_template: Node3D, brute_template: Node3D, count: int, hero: Node3D, room: Rect2, outline_color: Color, spot_color: Color, rng_seed: int = 2146) -> void:
	_hero = hero
	_build_grid(room)
	_build_field(hero.global_position)
	_rng.seed = rng_seed
	var rng := _rng
	for index in count:
		var creep := index % BRUTE_EVERY != BRUTE_EVERY - 1
		var height := CREEP_HEIGHT if creep else BRUTE_HEIGHT
		var pace := rng.randf_range(1.0 - PACE_SPREAD, 1.0 + PACE_SPREAD)
		var actor := ArtActor.new()
		actor.name = ("Creep%d" if creep else "Brute%d") % index
		actor.anim_phase = rng.randf()
		actor.anim_rate = pace
		var template := creep_template if creep else brute_template
		var copy: Node3D = null
		if template != null:
			copy = template.duplicate() as Node3D
		if creep:
			actor.walk_animation = CREEP_WALK
			actor.run_animation = CREEP_RUN
			actor.hit_animation = CREEP_HIT
			actor.one_shots = PackedStringArray(CREEP_ATTACKS)
			actor.one_shots.append(CREEP_HIT)
			actor.setup_with_model("Крип", copy, height, outline_color, spot_color, "the creep's GLB")
			creeps.append(actor)
		else:
			actor.unusable = BRUTE_UNUSABLE
			actor.setup_with_model("Громила", copy, height, outline_color, spot_color, "the brute's GLB")
			brutes.append(actor)
		actor.set_caption_visible(false)
		var body := BODY_RADIUS * height / 1.8
		actor.position = _spawn_point(rng, body)
		actor.face(hero.global_position - actor.position)
		add_child(actor)
		enemies.append(actor)
		_actors.append(actor)
		_ring.append(rng.randf_range(RING_MIN, RING_MAX))
		_speed.append((CREEP_SNEAK_SPEED if creep else BRUTE_SPEED) * pace)
		_pace.append(pace)
		_body.append(body)
		_walking.append(false)
		_creep.append(creep)
		_sprinting.append(false)
		_attack_in.append(rng.randf_range(ATTACK_FIRST.x, ATTACK_FIRST.y))
		_next_attack.append(rng.randi_range(0, CREEP_ATTACKS.size() - 1))
		_slot.append(-1)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_hero):
		return
	var hero_at := _flat(_hero.global_position)
	_field_age += delta
	if _field_age >= FIELD_EVERY_SEC and _cell_of(hero_at) != _field_cell:
		_build_field(hero_at)
	_slot_age += delta
	if _slot_age >= SLOTS_EVERY_SEC:
		_share_slots(hero_at)
	for index in _actors.size():
		var actor := _actors[index]
		# A blow or a fall plays where it is: no steering meanwhile.
		if actor.is_busy():
			_walking[index] = false
			_sprinting[index] = false
			continue
		var at := _flat(actor.global_position)
		var pull := _pull(index, at, hero_at)
		var strength := pull.length()
		if _walking[index] and strength < STOP_PULL:
			_walking[index] = false
		elif not _walking[index] and strength > START_PULL:
			_walking[index] = true
		if _walking[index]:
			var speed := _speed[index]
			if _creep[index]:
				var left := _distance_left(index, at, hero_at)
				if _sprinting[index] and left < SPRINT_UNTIL:
					_sprinting[index] = false
				elif not _sprinting[index] and left > SPRINT_FROM:
					_sprinting[index] = true
				if _sprinting[index]:
					speed = CREEP_SPRINT_SPEED * _pace[index]
			actor.walk(pull, speed * clampf(strength, 0.35, 1.0), _sprinting[index], delta)
		else:
			_sprinting[index] = false
			actor.walk(Vector3.ZERO, 0.0, false, delta)
			actor.face(hero_at - at)
			if _creep[index]:
				_strike_now_and_then(index, at, hero_at, delta)


## Creeps striking now (a fall from a blow is no strike).
func attackers() -> int:
	var count := 0
	for actor in _actors:
		if actor.is_busy() and not actor.is_knocked():
			count += 1
	return count


## True while enemy `index` sprints to its place.
func is_sprinting(index: int) -> bool:
	return index >= 0 and index < _sprinting.size() and _sprinting[index]


## How far enemy `index` at `at` still has to go: to its place, or to its ring.
func _distance_left(index: int, at: Vector3, hero_at: Vector3) -> float:
	if _places.has(_slot[index]):
		return at.distance_to(_places[_slot[index]])
	return maxf(at.distance_to(hero_at) - _ring[index], 0.0)


## A creep standing by the hero counts down to its next blow and strikes.
func _strike_now_and_then(index: int, at: Vector3, hero_at: Vector3, delta: float) -> void:
	if at.distance_to(hero_at) > ATTACK_REACH:
		return
	_attack_in[index] -= delta
	if _attack_in[index] > 0.0 or attackers() >= ATTACKERS_AT_ONCE:
		return
	var actor := _actors[index]
	actor.face(hero_at - at)
	var attack := CREEP_ATTACKS[_next_attack[index] % CREEP_ATTACKS.size()]
	_next_attack[index] += 1
	actor.play_action(attack)
	_attack_in[index] = _rng.randf_range(ATTACK_EVERY.x, ATTACK_EVERY.y)


## The places round the hero at `hero_at`, and who takes which: each keeps
## its own while it is still a place, the rest go nearest first.
func _share_slots(hero_at: Vector3) -> void:
	_slot_age = 0.0
	_places.clear()
	var left := _actors.size()
	for ring in RINGS.size():
		var radius := RINGS[ring].x
		var count := mini(int(RINGS[ring].y), left)
		for step in count:
			var angle := TAU * (step + 0.5 * (ring % 2)) / count
			var point := hero_at + Vector3(cos(angle), 0.0, sin(angle)) * radius
			var cell := _cell_of(point)
			if cell < 0 or _shut[cell] == 1 or not _clear_line(hero_at, point):
				continue
			_places[ring * PLACES_PER_RING + step] = point
			left -= 1
	# Every pair of one of them and a place, cheapest first.
	var pairs: Array[Vector3] = []
	for index in _actors.size():
		var at := _flat(_actors[index].global_position)
		for place: int in _places:
			var cost := at.distance_to(_places[place]) + int(place / float(PLACES_PER_RING)) * RING_COST
			if place == _slot[index]:
				cost -= KEEP_SLOT
			pairs.append(Vector3(cost, index, place))
	pairs.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	var taken := {}
	_slot.fill(-1)
	for pair in pairs:
		var index := int(pair.y)
		var place := int(pair.z)
		if _slot[index] >= 0 or taken.has(place):
			continue
		_slot[index] = place
		taken[place] = true


## Where enemy `index` at `at` wants to go: to its place round the hero, away
## from the others and from the obstacles. Its length is how much.
func _pull(index: int, at: Vector3, hero_at: Vector3) -> Vector3:
	var pull := Vector3.ZERO
	var to_hero := hero_at - at
	var distance := to_hero.length()
	var place := _slot[index]
	if _places.has(place):
		var target := _places[place]
		var to_place := target - at
		if _clear_line(at, target):
			pull += to_place.limit_length(1.0)
		else:
			var way := _way(at, hero_at)
			pull += (way[0] as Vector3) * minf(to_place.length(), 1.0)
	else:
		var way := _way(at, hero_at)
		var along: float = way[1]
		if along > _ring[index]:
			pull += (way[0] as Vector3) * minf(along - _ring[index], 1.0)
		elif distance < _ring[index] and distance > 0.001:
			pull -= to_hero / distance * minf(_ring[index] - distance, 1.0)
	# Off the hero's body too, and round him to a place across him: the pull
	# and the push alone are one line through him, and his body held such a
	# one against him for good.
	var hero_gap := _body[index] + BODY_RADIUS + BODY_GAP
	if distance < hero_gap and distance > 0.001:
		pull -= to_hero / distance * (hero_gap - distance) / hero_gap * PUSH
	if _places.has(place) and distance > 0.001 and _passes_by(at, _places[place], hero_at, hero_gap):
		var side := Vector3(-to_hero.z, 0.0, to_hero.x) / distance
		var lean := (_places[place] - hero_at).dot(side)
		if absf(lean) < 0.05:
			lean = 1.0 if index % 2 == 0 else -1.0
		pull += side * signf(lean) * GO_ROUND
	for other in _actors.size():
		if other == index:
			continue
		var away := at - _flat(_actors[other].global_position)
		var apart := away.length()
		var needed := _body[index] + _body[other] + BODY_GAP
		if apart < needed and apart > 0.001:
			pull += away / apart * (needed - apart) / needed * PUSH
	var clearance := _body[index] + OBSTACLE_GAP
	for circle in obstacle_circles:
		var away := at - Vector3(circle.x, 0.0, circle.y)
		var apart := away.length() - circle.z
		if apart < clearance and away.length() > 0.001:
			pull += away.normalized() * (clearance - apart) / clearance * PUSH
	for rect in obstacle_rects:
		var nearest := Vector3(clampf(at.x, rect.position.x, rect.end.x), 0.0, clampf(at.z, rect.position.y, rect.end.y))
		var away := at - nearest
		var apart := away.length()
		if apart < clearance:
			var out := away / apart if apart > 0.001 else (at - Vector3(rect.get_center().x, 0.0, rect.get_center().y)).normalized()
			pull += out * (clearance - apart) / clearance * PUSH
	return pull


## The way from `at` to the hero at `hero_at`: [direction, metres along it].
## Straight when nothing stands between; round the obstacles by the field
## otherwise.
func _way(at: Vector3, hero_at: Vector3) -> Array:
	var straight := hero_at - at
	var distance := straight.length()
	var direct: Array = [straight / distance if distance > 0.001 else Vector3.ZERO, distance]
	var cell := _cell_of(at)
	if cell < 0 or _field.is_empty() or _clear_line(at, hero_at):
		return direct
	var here := Vector2i(cell % _cols, int(cell / float(_cols)))
	var best := INF
	var towards := Vector3.ZERO
	var along := _field[cell] + at.distance_to(_cell_centre(cell))
	for step in NEIGHBOURS:
		var next := here + step
		if next.x < 0 or next.y < 0 or next.x >= _cols or next.y >= _rows:
			continue
		var index := next.x + next.y * _cols
		if is_inf(_field[index]):
			continue
		var centre := _cell_centre(index)
		var total := _field[index] + at.distance_to(centre)
		along = minf(along, total)
		if total < best:
			best = total
			towards = centre - at
	if is_inf(best) or towards.length() < 0.001:
		return direct
	return [towards.normalized(), maxf(along, distance)]


## True when the way from `from` to `to` passes closer than `gap` by `point`
## (between the two ends, not beyond them).
static func _passes_by(from: Vector3, to: Vector3, point: Vector3, gap: float) -> bool:
	var along := to - from
	var length := along.length_squared()
	if length < 0.0001:
		return false
	var share := (point - from).dot(along) / length
	if share <= 0.0 or share >= 1.0:
		return false
	return (from + along * share).distance_to(point) < gap


## Nothing shut between `from` and `to`, looked at every half cell.
func _clear_line(from: Vector3, to: Vector3) -> bool:
	var length := from.distance_to(to)
	var steps := int(length / (CELL * 0.5))
	for step in range(1, steps):
		var cell := _cell_of(from.lerp(to, step / float(steps)))
		if cell >= 0 and _shut[cell] == 1:
			return false
	return true


## Which cells a body cannot stand in: by the walls, in the obstacles.
func _build_grid(room: Rect2) -> void:
	_room = room
	_cols = ceili(room.size.x / CELL)
	_rows = ceili(room.size.y / CELL)
	_shut = PackedByteArray()
	_shut.resize(_cols * _rows)
	var inside := room.grow(-CELL_CLEARANCE)
	for index in _cols * _rows:
		var centre := _cell_centre(index)
		var point := Vector2(centre.x, centre.z)
		var shut := not inside.has_point(point)
		for circle in obstacle_circles:
			if shut:
				break
			shut = point.distance_to(Vector2(circle.x, circle.y)) < circle.z + CELL_CLEARANCE
		for rect in obstacle_rects:
			if shut:
				break
			shut = rect.grow(CELL_CLEARANCE).has_point(point)
		_shut[index] = 1 if shut else 0


## Distances along the floor from the hero at `from` to every open cell
## (Dijkstra over 8 neighbours, no cutting the corners of shut cells).
func _build_field(from: Vector3) -> void:
	_field_age = 0.0
	_field = PackedFloat32Array()
	_field.resize(_cols * _rows)
	_field.fill(INF)
	var start := _cell_of(from)
	_field_cell = start
	if start < 0:
		return
	_field[start] = 0.0
	var heap_cost := PackedFloat32Array([0.0])
	var heap_cell := PackedInt32Array([start])
	while not heap_cell.is_empty():
		var cost := heap_cost[0]
		var cell := heap_cell[0]
		_heap_pop(heap_cost, heap_cell)
		if cost > _field[cell]:
			continue
		var here := Vector2i(cell % _cols, int(cell / float(_cols)))
		for step in NEIGHBOURS:
			var next := here + step
			if next.x < 0 or next.y < 0 or next.x >= _cols or next.y >= _rows:
				continue
			var index := next.x + next.y * _cols
			if _shut[index] == 1:
				continue
			var diagonal := step.x != 0 and step.y != 0
			if diagonal and (_shut[here.x + step.x + here.y * _cols] == 1 or _shut[here.x + next.y * _cols] == 1):
				continue
			var reached := cost + CELL * (DIAGONAL if diagonal else 1.0)
			if reached < _field[index]:
				_field[index] = reached
				_heap_push(heap_cost, heap_cell, reached, index)


static func _heap_push(costs: PackedFloat32Array, cells: PackedInt32Array, cost: float, cell: int) -> void:
	costs.append(cost)
	cells.append(cell)
	var child := costs.size() - 1
	while child > 0:
		var parent := int((child - 1) / 2.0)
		if costs[parent] <= costs[child]:
			break
		_heap_swap(costs, cells, parent, child)
		child = parent


static func _heap_pop(costs: PackedFloat32Array, cells: PackedInt32Array) -> void:
	var last := costs.size() - 1
	_heap_swap(costs, cells, 0, last)
	costs.resize(last)
	cells.resize(last)
	var parent := 0
	while true:
		var smallest := parent
		for child: int in [parent * 2 + 1, parent * 2 + 2]:
			if child < last and costs[child] < costs[smallest]:
				smallest = child
		if smallest == parent:
			return
		_heap_swap(costs, cells, parent, smallest)
		parent = smallest


static func _heap_swap(costs: PackedFloat32Array, cells: PackedInt32Array, a: int, b: int) -> void:
	var cost := costs[a]
	costs[a] = costs[b]
	costs[b] = cost
	var cell := cells[a]
	cells[a] = cells[b]
	cells[b] = cell


## The cell under `at`, -1 off the room.
func _cell_of(at: Vector3) -> int:
	var col := floori((at.x - _room.position.x) / CELL)
	var row := floori((at.z - _room.position.y) / CELL)
	if col < 0 or row < 0 or col >= _cols or row >= _rows:
		return -1
	return col + row * _cols


func _cell_centre(index: int) -> Vector3:
	var col := index % _cols
	var row := int(index / float(_cols))
	return Vector3(_room.position.x + (col + 0.5) * CELL, 0.0, _room.position.y + (row + 0.5) * CELL)


## A free place: off the walls, away from the hero, out of the obstacles and
## of the enemies already there, with a way to the hero.
func _spawn_point(rng: RandomNumberGenerator, body: float) -> Vector3:
	var inner := _room.grow(-SPAWN_MARGIN)
	var hero_at := _flat(_hero.global_position)
	var point := Vector3(inner.position.x, 0.0, inner.position.y)
	for attempt in 120:
		point = Vector3(rng.randf_range(inner.position.x, inner.end.x), 0.0, rng.randf_range(inner.position.y, inner.end.y))
		if point.distance_to(hero_at) < SPAWN_MIN_DISTANCE:
			continue
		var cell := _cell_of(point)
		if cell < 0 or _shut[cell] == 1 or (not _field.is_empty() and is_inf(_field[cell])):
			continue
		if not _crowded(point, body + 0.3):
			return point
	return point


func _crowded(point: Vector3, clearance: float) -> bool:
	for actor in _actors:
		if _flat(actor.position).distance_to(point) < clearance * 2.0:
			return true
	return false


static func _flat(at: Vector3) -> Vector3:
	return Vector3(at.x, 0.0, at.z)
