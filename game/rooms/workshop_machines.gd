## Tier 2's machines (§8с.5, §8с.12-13): the belt (Conveyor) and the press (MachinePress) take the place of old
## hazards in the odd fighting rooms, on free floor, never cutting the hero off a door. Workshops.lay lays them.
extends RefCounted

## The belt: its width, its lengths (longest first), the grid it is looked for on.
const BELT_WIDTH := 1.75
const BELT_LENGTHS: Array[float] = [10.0, 9.0, 8.0, 7.0, 6.0]
const STEP := 0.5
## The press's plate, and how much of the belt's end it covers (§8с.12).
const PRESS_SIZE := Vector2(2.0, 2.0)
## Clearances: off things and holes, off the walls, off the hero's way in, the
## doors' fronts and the enemies' ways in and spawn points, off the old hazards.
const FROM_SOLID := 0.6
## §8с.13: a belt keeps this off the room's things - it lies in an aisle of the
## shop hall's rows of machines (2.8 m between them).
const BELT_CLEAR := 0.4
const FROM_WALL := 1.0
const FROM_SPAWN := 2.5
const FROM_DOOR := 3.0
const FROM_ENTRY := 2.5
const FROM_ENEMY_SPAWN := 1.5
const FROM_HAZARD := 1.5
## §8с.13: the hero's way from where he comes in to the floor DOOR_FRONT before every door - over the floor
## past the presses' plates; a belt only crossed (along it, it could be the whole way of a narrow bend). A
## machine that cuts a door off is laid elsewhere. Cells of WAY_CELL, his radius HERO_RADIUS.
const HERO_RADIUS := 0.42
const DOOR_FRONT := 1.0
## The cells round the floor before a door that count as reaching it.
const DOOR_NEAR := 0.75
const WAY_CELL := 0.5
## A step on the floor's cells: [dx, dz, its axis - 1 across x, 2 across z].
const WAY_STEPS: Array[Vector3i] = [Vector3i(1, 0, 1), Vector3i(-1, 0, 1), Vector3i(0, 1, 2), Vector3i(0, -1, 2)]
## §8с.5: a press at the belt's end in one belt room of three.
const PAIR_ONE_IN := 3


## The machines of a fighting room of tier 2 whose number among them is
## `ordinal` (from 1): none in the even ones (§8с.13: the odd ones, 1, 3, 5),
## in the odd ones - the n-th of them by (ordinal + 1) / 2 - the first a belt,
## the second a pair (a belt and a press on its end), the others a belt or a
## press, sometimes a pair, by `room_seed`. Puts them on `layout` (belts, presses)
## and takes as many old hazards out of it. Returns what was laid: {belt, press, pair}.
## `pair_due` (the tier's sure pair not laid yet): a pair from the second machine room on, till one is laid
## (a room with no room for it hands it on to the next one).
static func lay(layout: RoomLayout, ordinal: int, room_seed: int, pair_due: bool = false) -> Dictionary:
	var laid := {"belt": false, "press": false, "pair": false}
	# Tier 3 lays no machines (its places' dress the institution's).
	if not machine_room(ordinal) or TierDef.dress_of_place(layout.id) == TierDef.OFFICE_DRESS:
		return laid
	# §8яв.4: the sewing hall has no hazards of its own.
	if String(layout.id).contains(String(WorkshopRooms.SEWING_HALL)):
		return laid
	@warning_ignore("integer_division")
	var nth := (ordinal + 1) / 2
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([room_seed, &"workshops"])
	# What the room keeps whatever comes (its drops, hatches, gas): the machines
	# no more than env/count_max leaves beside them (§2.16: 2-4 in all).
	var room_for := roundi(EnvKnobs.tuned(&"env/count_max")) - _kept(layout)
	if room_for <= 0:
		return laid
	var want_belt := rng.randf() < 0.6
	var pair := want_belt and rng.randi_range(1, PAIR_ONE_IN) == 1
	if nth == 1:
		want_belt = true
		pair = false
	elif nth == 2 or pair_due:
		want_belt = true
		pair = true
	pair = pair and room_for >= 2
	# §8с.13: the room's floor and its doors for the hero, before any machine.
	var ways := ways_of(layout)
	if want_belt:
		# The sure pair looks for a belt whose end has the press's plate's room.
		var belt := find_belt(layout, rng, pair, ways)
		if belt.is_empty() and pair:
			belt = find_belt(layout, rng, false, ways)
		if not belt.is_empty():
			layout.belts.append(belt)
			laid["belt"] = true
			if pair:
				var on_end := press_on_belt(belt)
				if press_fits(layout, on_end, true):
					layout.presses.append(on_end)
					# (A belt found for no pair: its press may cut a door off.)
					if doors_reached(layout, ways):
						laid["press"] = true
						laid["pair"] = true
					else:
						layout.presses.pop_back()
	if not laid["belt"]:
		var press := find_press(layout, rng, ways)
		if press != Rect2():
			layout.presses.append(press)
			laid["press"] = true
	_make_room(layout, int(laid["belt"] as bool) + int(laid["press"] as bool))
	return laid


## True when the fighting room `ordinal` of tier 2 has machines (§8с.13: the odd ones).
static func machine_room(ordinal: int) -> bool:
	return ordinal > 0 and ordinal % 2 == 1


## §8с.13: the press's plate centred on `belt`'s end ({rect, along}) - a metre
## over the belt, a metre past it: what the belt carries stops in its middle.
static func press_on_belt(belt: Dictionary) -> Rect2:
	var rect: Rect2 = belt["rect"]
	var along: Vector2 = belt["along"]
	var centre := rect.get_center()
	var half_length := (rect.size.x if absf(along.x) > 0.5 else rect.size.y) * 0.5
	var at := centre + along * half_length
	return Rect2(at - PRESS_SIZE * 0.5, PRESS_SIZE)


## A belt on free floor of `layout`: {rect, along}; {} when none fits. With
## `pair`, only one whose end has room for the press's plate (press_on_belt).
## §8с.13: none (with its press) that cuts a door off (doors_reached; `ways` the
## room's floor, ways_of).
static func find_belt(layout: RoomLayout, rng: RandomNumberGenerator, pair: bool = false, ways: Dictionary = {}) -> Dictionary:
	for length: float in BELT_LENGTHS:
		var found: Array[Dictionary] = []
		for across_x: bool in [true, false]:
			var size := Vector2(length, BELT_WIDTH) if across_x else Vector2(BELT_WIDTH, length)
			for rect: Rect2 in _grid(layout, size):
				if _fits(layout, rect, false, BELT_CLEAR):
					var way := Vector2(1.0, 0.0) if across_x else Vector2(0.0, 1.0)
					for along: Vector2 in ([way, -way] if pair else [way if rng.randf() < 0.5 else -way]):
						var belt := {"rect": rect, "along": along}
						if not pair or press_fits(layout, press_on_belt(belt), true):
							found.append(belt)
		if found.is_empty():
			continue
		if ways.is_empty():
			ways = ways_of(layout)
		# Drawn in turn; one that cuts a door off is dropped and the next drawn.
		while not found.is_empty():
			var index := rng.randi_range(0, found.size() - 1)
			var belt: Dictionary = found[index]
			layout.belts.append(belt)
			if pair:
				layout.presses.append(press_on_belt(belt))
			var reaches := doors_reached(layout, ways)
			layout.belts.pop_back()
			if pair:
				layout.presses.pop_back()
			if reaches:
				return belt
			found.remove_at(index)
	return {}


## A press's plate on free floor of `layout`; Rect2() when none fits - §8с.13:
## none that cuts a door off.
static func find_press(layout: RoomLayout, rng: RandomNumberGenerator, ways: Dictionary = {}) -> Rect2:
	var found: Array[Rect2] = []
	for rect: Rect2 in _grid(layout, PRESS_SIZE):
		if press_fits(layout, rect, false):
			found.append(rect)
	if not found.is_empty() and ways.is_empty():
		ways = ways_of(layout)
	while not found.is_empty():
		var index := rng.randi_range(0, found.size() - 1)
		layout.presses.append(found[index])
		var reaches := doors_reached(layout, ways)
		layout.presses.pop_back()
		if reaches:
			return found[index]
		found.remove_at(index)
	return Rect2()


## §8с.13: the room's floor for the hero before any machine - {origin, cols,
## free (a byte a cell: 1 walkable), start (his way in's cell), doors (each
## door's cells by its front, only the doors this floor reaches)}.
static func ways_of(layout: RoomLayout) -> Dictionary:
	var room := layout.bounds()
	var cols := ceili(room.size.x / WAY_CELL)
	var rows := ceili(room.size.y / WAY_CELL)
	var free := PackedByteArray()
	free.resize(cols * rows)
	var ways := {"origin": room.position, "cols": cols, "rows": rows, "free": free}
	for index: int in free.size():
		free[index] = 1 if layout.is_free(_way_cell(ways, index), HERO_RADIUS) else 0
	ways["free"] = free
	var start := -1
	var nearest := INF
	for index: int in free.size():
		var distance := _way_cell(ways, index).distance_squared_to(layout.player_spawn)
		if free[index] == 1 and distance < nearest:
			nearest = distance
			start = index
	ways["start"] = start
	var doors: Array[PackedInt32Array] = []
	for door: Vector2 in layout.doors:
		var inward := layout.inward_normal(door)
		if inward == Vector2.ZERO:
			inward = (room.get_center() - door).normalized()
		var front := door + inward * DOOR_FRONT
		var cells := PackedInt32Array()
		for index: int in free.size():
			if free[index] == 1 and _way_cell(ways, index).distance_to(front) <= DOOR_NEAR:
				cells.append(index)
		doors.append(cells)
	# Only the doors its floor reaches are the machines' care (a door cut off
	# by the room itself is no machine's doing).
	var reached := _flood(ways, PackedByteArray(), PackedByteArray())
	var kept: Array[PackedInt32Array] = []
	for cells: PackedInt32Array in doors:
		if _any_reached(reached, cells):
			kept.append(cells)
	ways["doors"] = kept
	return ways


## §8с.13: every door `ways` (ways_of) holds reached with `layout`'s machines
## laid - the presses' plates no floor, a belt's cells crossed only.
static func doors_reached(layout: RoomLayout, ways: Dictionary = {}) -> bool:
	if ways.is_empty():
		ways = ways_of(layout)
	var free: PackedByteArray = ways["free"]
	var blocked := PackedByteArray()
	blocked.resize(free.size())
	var across := PackedByteArray()
	across.resize(free.size())
	for index: int in free.size():
		if free[index] == 0:
			continue
		var at := _way_cell(ways, index)
		for press: Rect2 in layout.presses:
			if press.grow(HERO_RADIUS).has_point(at):
				blocked[index] = 1
		for belt: Dictionary in layout.belts:
			if (belt["rect"] as Rect2).has_point(at):
				var along: Vector2 = belt["along"]
				across[index] = 2 if absf(along.x) > 0.5 else 1
	var reached := _flood(ways, blocked, across)
	for cells: PackedInt32Array in ways["doors"]:
		if not _any_reached(reached, cells):
			return false
	return true


## The cells reached from `ways`' start: 4 ways round, not `blocked`; on a belt's
## cell (`across` its step's axis) only across it.
static func _flood(ways: Dictionary, blocked: PackedByteArray, across: PackedByteArray) -> PackedByteArray:
	var free: PackedByteArray = ways["free"]
	var cols: int = ways["cols"]
	var rows: int = ways["rows"]
	var reached := PackedByteArray()
	reached.resize(free.size())
	var start: int = ways["start"]
	if start < 0 or (not blocked.is_empty() and blocked[start] == 1):
		return reached
	reached[start] = 1
	var queue := PackedInt32Array([start])
	var head := 0
	while head < queue.size():
		var index := queue[head]
		head += 1
		var col := index % cols
		@warning_ignore("integer_division")
		var row := (index - col) / cols
		for step: Vector3i in WAY_STEPS:
			var next_col := col + step.x
			var next_row := row + step.y
			if next_col < 0 or next_col >= cols or next_row < 0 or next_row >= rows:
				continue
			var next := next_row * cols + next_col
			if free[next] == 0 or reached[next] == 1:
				continue
			if not blocked.is_empty() and blocked[next] == 1:
				continue
			if not across.is_empty() and ((across[index] != 0 and across[index] != step.z) or (across[next] != 0 and across[next] != step.z)):
				continue
			reached[next] = 1
			queue.append(next)
	return reached


static func _any_reached(reached: PackedByteArray, cells: PackedInt32Array) -> bool:
	for index: int in cells:
		if reached[index] == 1:
			return true
	return false


static func _way_cell(ways: Dictionary, index: int) -> Vector2:
	var cols: int = ways["cols"]
	var col := index % cols
	var origin: Vector2 = ways["origin"]
	@warning_ignore("integer_division")
	var row := (index - col) / cols
	return origin + (Vector2(col, row) + Vector2(0.5, 0.5)) * WAY_CELL


static func press_fits(layout: RoomLayout, rect: Rect2, on_belt: bool) -> bool:
	return _fits(layout, rect, on_belt)


## The rects of `size` on a STEP grid inside the room, FROM_WALL off its walls.
static func _grid(layout: RoomLayout, size: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var room := layout.bounds().grow(-FROM_WALL)
	var x := room.position.x
	while x + size.x <= room.end.x + 0.001:
		var z := room.position.y
		while z + size.y <= room.end.y + 0.001:
			out.append(Rect2(Vector2(x, z), size))
			z += STEP
		x += STEP
	return out


## `rect` on free floor of `layout` (§8с.5, §8с.12): off its things, places,
## holes and shaft, its doors' fronts, the hero's way in, the enemies' ways in
## and spawn points, the old hazards and the machines laid (a press on its
## belt's end, `on_belt`, may lie on that belt).
static func _fits(layout: RoomLayout, rect: Rect2, on_belt: bool, clear: float = FROM_SOLID) -> bool:
	var grown := rect.grow(clear)
	for solid: Rect2 in Assemblies.solids_of(layout):
		if solid.intersects(grown):
			return false
	for place: Dictionary in layout.places:
		if (place["rect"] as Rect2).intersects(grown):
			return false
	if rect.grow(FROM_SPAWN).has_point(layout.player_spawn):
		return false
	for door: Vector2 in layout.doors:
		if rect.grow(FROM_DOOR).has_point(door):
			return false
	for point: Vector2 in layout.entry_points:
		if rect.grow(FROM_ENTRY).has_point(point):
			return false
	for point: Vector2 in layout.enemy_spawns:
		if rect.grow(FROM_ENEMY_SPAWN).has_point(point):
			return false
	var hazards: Array[Vector2] = []
	for point: Vector2 in layout.panels:
		hazards.append(point)
	for point: Vector2 in layout.pipes:
		hazards.append(point)
	for point: Vector2 in layout.barrels:
		hazards.append(point)
	for point: Vector2 in hazards:
		if rect.grow(FROM_HAZARD).has_point(point):
			return false
	for belt: Dictionary in layout.belts:
		if not on_belt and (belt["rect"] as Rect2).grow(FROM_SOLID).intersects(rect):
			return false
	for press: Rect2 in layout.presses:
		if press.grow(FROM_SOLID).intersects(rect):
			return false
	return true


## The hazards of `layout` no machine takes the place of: its drops, its
## hatches, its gas cylinders.
static func _kept(layout: RoomLayout) -> int:
	var gas := 0
	for at: Vector2 in layout.barrels:
		if layout.gas.has(at):
			gas += 1
	return layout.drops.size() + layout.hatches.size() + gas


## §8с.5: the machines in place of the old hazards - 2-4 a room in all
## (env/count_max): `added` of them taken out, the barrels first, then the
## panels, the pipes; never below what the room keeps (its drops, its gas).
static func _make_room(layout: RoomLayout, added: int) -> void:
	var high := roundi(EnvKnobs.tuned(&"env/count_max"))
	var count := func() -> int:
		return layout.panels.size() + layout.pipes.size() + layout.barrels.size() + layout.hatches.size() + layout.drops.size() + layout.belts.size() + layout.presses.size()
	var out := added
	while out > 0 or count.call() > high:
		var taken := false
		for index: int in range(layout.barrels.size() - 1, -1, -1):
			if not layout.gas.has(layout.barrels[index]):
				layout.barrels.remove_at(index)
				taken = true
				break
		if not taken and not layout.panels.is_empty():
			layout.panels.remove_at(layout.panels.size() - 1)
			taken = true
		if not taken and not layout.pipes.is_empty():
			layout.pipes.remove_at(layout.pipes.size() - 1)
			taken = true
		if not taken:
			return
		out -= 1
