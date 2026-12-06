## Rules §8с.5 with §8с.12 (task 21, idea 3): the machines of tier 2's rooms -
## the belt (Conveyor) and the press (MachinePress), «things, not markings».
## In every second fighting room of tier 2 (its signature) one or two of them in
## place of the room's old hazards - 2-4 hazards a room in all, as ever (§2.16);
## a press at the belt's end (covering its last 2 m) in one belt room of three.
## Each on free floor: off the room's things, its places, its holes and the
## shaft, off the hero's way in, the doors' fronts, the enemies' ways in and
## spawn points and the old hazards (the belt is no free point: RoomLayout.on_machine).
class_name Workshops
extends RefCounted

## The belt: its width, its lengths (longest first), the grid it is looked for on.
const BELT_WIDTH := 1.75
const BELT_LENGTHS: Array[float] = [10.0, 9.0, 8.0, 7.0, 6.0]
const STEP := 0.5
## The press's plate, and how much of the belt's end it covers (§8с.12).
const PRESS_SIZE := Vector2(2.0, 2.0)
const PRESS_ON_BELT := 2.0
## Clearances: off things and holes, off the walls, off the hero's way in, the
## doors' fronts and the enemies' ways in and spawn points, off the old hazards.
const FROM_SOLID := 0.6
const FROM_WALL := 1.0
const FROM_SPAWN := 2.5
const FROM_DOOR := 3.0
const FROM_ENTRY := 2.5
const FROM_ENEMY_SPAWN := 1.5
const FROM_HAZARD := 1.5
## §8с.5: a press at the belt's end in one belt room of three.
const PAIR_ONE_IN := 3


## The machines of a fighting room of tier 2 whose number among them is
## `ordinal` (from 1): none in the odd ones (§8с.12: every second), in the even
## ones a belt or a press, sometimes both (a pair) - by `seed`. Puts them on
## `layout` (belts, presses) and takes as many old hazards out of it. Returns
## what was laid: {belt, press, pair}.
static func lay(layout: RoomLayout, ordinal: int, seed: int) -> Dictionary:
	var laid := {"belt": false, "press": false, "pair": false}
	if ordinal <= 0 or ordinal % 2 != 0:
		return laid
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, &"workshops"])
	# What the room keeps whatever comes (its drops, hatches, gas): the machines
	# no more than env/count_max leaves beside them (§2.16: 2-4 in all).
	var room_for := roundi(EnvTargets.tuned(&"env/count_max")) - _kept(layout)
	if room_for <= 0:
		return laid
	var want_belt := rng.randf() < 0.6
	var pair := want_belt and rng.randi_range(1, PAIR_ONE_IN) == 1 and room_for >= 2
	if want_belt:
		var belt := find_belt(layout, rng)
		if not belt.is_empty():
			layout.belts.append(belt)
			laid["belt"] = true
			if pair:
				var on_end := press_on_belt(belt)
				if press_fits(layout, on_end, true):
					layout.presses.append(on_end)
					laid["press"] = true
					laid["pair"] = true
	if not laid["belt"]:
		var press := find_press(layout, rng)
		if press != Rect2():
			layout.presses.append(press)
			laid["press"] = true
	_make_room(layout, int(laid["belt"]) + int(laid["press"]))
	return laid


## The press's plate over the last PRESS_ON_BELT metres of `belt` ({rect, along}).
static func press_on_belt(belt: Dictionary) -> Rect2:
	var rect: Rect2 = belt["rect"]
	var along: Vector2 = belt["along"]
	var centre := rect.get_center()
	var half_length := (rect.size.x if absf(along.x) > 0.5 else rect.size.y) * 0.5
	var at := centre + along * (half_length - PRESS_ON_BELT * 0.5)
	return Rect2(at - PRESS_SIZE * 0.5, PRESS_SIZE)


## A belt on free floor of `layout`: {rect, along}; {} when none fits.
static func find_belt(layout: RoomLayout, rng: RandomNumberGenerator) -> Dictionary:
	for length in BELT_LENGTHS:
		var found: Array[Dictionary] = []
		for across_x: bool in [true, false]:
			var size := Vector2(length, BELT_WIDTH) if across_x else Vector2(BELT_WIDTH, length)
			for rect in _grid(layout, size):
				if _fits(layout, rect, false):
					var way := Vector2(1.0, 0.0) if across_x else Vector2(0.0, 1.0)
					found.append({"rect": rect, "along": way if rng.randf() < 0.5 else -way})
		if not found.is_empty():
			return found[rng.randi_range(0, found.size() - 1)]
	return {}


## A press's plate on free floor of `layout`; Rect2() when none fits.
static func find_press(layout: RoomLayout, rng: RandomNumberGenerator) -> Rect2:
	var found: Array[Rect2] = []
	for rect in _grid(layout, PRESS_SIZE):
		if press_fits(layout, rect, false):
			found.append(rect)
	return found[rng.randi_range(0, found.size() - 1)] if not found.is_empty() else Rect2()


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
static func _fits(layout: RoomLayout, rect: Rect2, on_belt: bool) -> bool:
	var grown := rect.grow(FROM_SOLID)
	for solid in Assemblies.solids_of(layout):
		if solid.intersects(grown):
			return false
	for place: Dictionary in layout.places:
		if (place["rect"] as Rect2).intersects(grown):
			return false
	if rect.grow(FROM_SPAWN).has_point(layout.player_spawn):
		return false
	for door in layout.doors:
		if rect.grow(FROM_DOOR).has_point(door):
			return false
	for point in layout.entry_points:
		if rect.grow(FROM_ENTRY).has_point(point):
			return false
	for point in layout.enemy_spawns:
		if rect.grow(FROM_ENEMY_SPAWN).has_point(point):
			return false
	var hazards: Array[Vector2] = []
	for point in layout.panels:
		hazards.append(point)
	for point in layout.pipes:
		hazards.append(point)
	for point in layout.barrels:
		hazards.append(point)
	for point in hazards:
		if rect.grow(FROM_HAZARD).has_point(point):
			return false
	for belt: Dictionary in layout.belts:
		if not on_belt and (belt["rect"] as Rect2).grow(FROM_SOLID).intersects(rect):
			return false
	for press in layout.presses:
		if press.grow(FROM_SOLID).intersects(rect):
			return false
	return true


## The hazards of `layout` no machine takes the place of: its drops, its
## hatches, its gas cylinders.
static func _kept(layout: RoomLayout) -> int:
	var gas := 0
	for at in layout.barrels:
		if layout.gas.has(at):
			gas += 1
	return layout.drops.size() + layout.hatches.size() + gas


## §8с.5: the machines in place of the old hazards - 2-4 a room in all
## (env/count_max): `added` of them taken out, the barrels first, then the
## panels, the pipes; never below what the room keeps (its drops, its gas).
static func _make_room(layout: RoomLayout, added: int) -> void:
	var high := roundi(EnvTargets.tuned(&"env/count_max"))
	var count := func() -> int:
		return layout.panels.size() + layout.pipes.size() + layout.barrels.size() + layout.hatches.size() + layout.drops.size() + layout.belts.size() + layout.presses.size()
	var out := added
	while out > 0 or count.call() > high:
		var taken := false
		for index in range(layout.barrels.size() - 1, -1, -1):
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
