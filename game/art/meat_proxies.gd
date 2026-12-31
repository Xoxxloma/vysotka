## The meat proxies (docs/levels/tier2.md): décor workers of the workshops, a socket in the nape and a cable
## to a wall or a machine; no part in a fight (no red, no bar, never in a wave). An obstacle each (a blow passes,
## bodies stop as at a column), laid by a seed of its own after the hazards; 1-2 of a workshop's seated.
class_name MeatProxies
extends RefCounted

const SHUFFLE := preload("res://core/shuffle.gd")
const KIND := &"meat_proxy"
## Its body: a square of a 0.30 radius's side (the arena's obstacle box).
const SIZE := Vector2(0.6, 0.6)
## Its back off what it stands against.
const BACK_GAP := 0.1
## Design §8г.2: a gap under FLUSH is "against"; else PASSAGE at least.
const FLUSH := 0.5
const PASSAGE := 2.5
## Off the doors' fronts, the hero's spawn, the enemies' and the hazards.
const FROM_DOOR := 3.0
const FROM_SPAWN := 2.5
const FROM_ENEMY_SPAWN := 1.5
const FROM_HAZARD := 1.5
## The floor before it free this far (PASSAGE), looked at every FRONT_STEP, a
## body of FRONT_RADIUS.
const FRONT_STEP := 0.5
const FRONT_RADIUS := 0.25
## Off a wall's mount (RoomMounts): this deep before its run.
const FROM_MOUNT := 1.5
## Where along an anchor's side a proxy is looked for.
const STEP := 0.5
## How many: a workshop, the checkpoint.
const WORKSHOP_COUNT := Vector2i(3, 5)
const REST_COUNT := Vector2i(1, 2)
## The cable's end on what it stands against: off the proxy's middle along it.
const CABLE_SIDE := 0.45
## The decor item of each: {kind CABLE, obstacle (its index), to (the cable's end
## on the floor at what it stands against), phase (its stance's, 0-1), twitch
## (its head's twitch every this many seconds)}.
const CABLE := "meat_cable"
const TWITCH_SEC := Vector2(6.0, 12.0)
## How many of a workshop's seated (at machines only; none in the checkpoint), by a
## seed of their own; their body (width, depth along its facing).
const SEATED_COUNT := Vector2i(1, 2)
const SEATED_SIZE := Vector2(0.6, 1.0)


## What a room tells its proxies (the workshops': Workshops.meat_shop): how many stand there, whether some sit at its
## machines, the lines kept whole (the fused's runs, `rails` in pairs) and how far off them, the machines they sit at,
## the floor décor's room (a stencil's height, a puddle's share of its size kept free).
class Shop:
	var count: Vector2i = Vector2i.ZERO
	var seated: bool = false
	var rails: PackedVector2Array = PackedVector2Array()
	var rail_clear: float = 0.0
	var machines: Array[Rect2] = []
	var stencil_high: float = 0.0
	var wet_free: float = 1.0


## Lays `layout`'s proxies (its room seed `seed`, its room's `shop`): obstacles of KIND and their decor items
## (CABLE). Returns how many.
static func place(layout: RoomLayout, seed: int, shop: Shop) -> int:
	var wanted := shop.count
	if wanted.y <= 0:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["meat_proxies", String(layout.id), seed])
	var count := rng.randi_range(wanted.x, wanted.y)
	# The ways in clear now: clear after too.
	var clear_ways := clear_ways_of(layout)
	var machines := _spots_of(layout, shop.machines)
	SHUFFLE.in_place(machines, rng)
	for spot in machines:
		spot["machine"] = true
	var walls := wall_spots(layout)
	SHUFFLE.in_place(walls, rng)
	# The seated first, at machines (their own seed: the rest's draws kept).
	var seated_left := 0
	if shop.seated:
		var seat_rng := RandomNumberGenerator.new()
		seat_rng.seed = hash(["meat_seated", String(layout.id), seed])
		seated_left = mini(seat_rng.randi_range(SEATED_COUNT.x, SEATED_COUNT.y), count)
	var placed := 0
	for spot: Dictionary in machines + walls:
		if placed >= count:
			break
		var seated := seated_left > 0 and bool(spot.get("machine", false))
		var rect := _rect_at(spot, seated)
		if seated and not fits(layout, rect, spot["out"], shop, clear_ways):
			seated = false
			rect = _rect_at(spot, false)
		if not fits(layout, rect, spot["out"], shop, clear_ways):
			continue
		var index := _add(layout, rect, spot["out"])
		var item := {"kind": CABLE, "obstacle": index,
			"to": spot["back"] + Vector2(-spot["out"].y, spot["out"].x) * rng.randf_range(-CABLE_SIDE, CABLE_SIDE),
			"phase": rng.randf(), "twitch": rng.randf_range(TWITCH_SEC.x, TWITCH_SEC.y)}
		if seated:
			item["seated"] = true
			seated_left -= 1
		layout.decor.append(item)
		placed += 1
	return placed


## The body of a proxy at `spot`: its back BACK_GAP off what it stands against,
## SIZE standing, SEATED_SIZE seated (its depth along `spot`'s out).
static func _rect_at(spot: Dictionary, seated: bool) -> Rect2:
	var out_way: Vector2 = spot["out"]
	var size := SEATED_SIZE if seated else Vector2(SIZE.x, SIZE.x)
	var at: Vector2 = spot["back"] + out_way * (BACK_GAP + size.y * 0.5)
	var box := Vector2(size.y, size.x) if absf(out_way.x) > 0.5 else size
	return Rect2(at - box * 0.5, box)


## True when `layout`'s proxy obstacle `index` is seated.
static func is_seated(layout: RoomLayout, index: int) -> bool:
	return bool(cable_of(layout, index).get("seated", false))


## The indices of `layout`'s proxies (obstacles of KIND).
static func of(layout: RoomLayout) -> PackedInt32Array:
	var out := PackedInt32Array()
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == KIND:
			out.append(index)
	return out


## The decor item (CABLE) of `layout`'s proxy obstacle `index`; empty if none.
static func cable_of(layout: RoomLayout, index: int) -> Dictionary:
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == CABLE and int(item.get("obstacle", -1)) == index:
			return item
	return {}


## The spots along `rects`' sides: {at (its middle), out (the side's outward
## normal: the way it faces), back (the point of the side behind it)}.
static func _spots_of(layout: RoomLayout, rects: Array[Rect2]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var off := BACK_GAP + SIZE.x * 0.5
	for rect in rects:
		for side: Array in [
			[rect.position, Vector2(rect.end.x, rect.position.y), Vector2(0.0, -1.0)],
			[Vector2(rect.position.x, rect.end.y), rect.end, Vector2(0.0, 1.0)],
			[rect.position, Vector2(rect.position.x, rect.end.y), Vector2(-1.0, 0.0)],
			[Vector2(rect.end.x, rect.position.y), rect.end, Vector2(1.0, 0.0)],
		]:
			out.append_array(_along(side[0], side[1], side[2], off))
	return out


## The indices of `layout`'s ways in a body can walk in by now (EntryPoints.walk_clear): kept so by fits().
static func clear_ways_of(layout: RoomLayout) -> Array[int]:
	var out: Array[int] = []
	for index in layout.entry_points.size():
		var point := layout.entry_points[index]
		if EntryPoints.walk_clear(layout, point, layout.inward_normal(point)):
			out.append(index)
	return out


## The spots along `layout`'s walls (the room's bounds, facing in): {at, out, back} as _spots_of's.
static func wall_spots(layout: RoomLayout) -> Array[Dictionary]:
	var bounds := layout.bounds()
	var off := BACK_GAP + SIZE.x * 0.5
	var out: Array[Dictionary] = []
	for side: Array in [
		[bounds.position, Vector2(bounds.end.x, bounds.position.y), Vector2(0.0, 1.0)],
		[Vector2(bounds.position.x, bounds.end.y), bounds.end, Vector2(0.0, -1.0)],
		[bounds.position, Vector2(bounds.position.x, bounds.end.y), Vector2(1.0, 0.0)],
		[Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(-1.0, 0.0)],
	]:
		out.append_array(_along(side[0], side[1], side[2], off))
	return out


static func _along(from: Vector2, to: Vector2, out_way: Vector2, off: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var steps := int(from.distance_to(to) / STEP)
	for step in range(1, steps):
		var back := from.lerp(to, float(step) / steps)
		out.append({"at": back + out_way * off, "out": out_way, "back": back})
	return out


## A proxy may stand at `rect`: on free floor, against a wall or a thing and
## with a passage before it and to every side (§8г.2), off the doors' fronts, the
## spawns, the hazards, the ways in still clear (`clear_ways`), `shop`'s rails and floor décor, and the other proxies.
static func fits(layout: RoomLayout, rect: Rect2, out_way: Vector2, shop: Shop, clear_ways: Array[int]) -> bool:
	var at := rect.get_center()
	# Its half depth along its facing and half width (a seated one's longer).
	var half := absf(rect.size.dot(out_way.abs())) * 0.5
	var side := minf(rect.size.x, rect.size.y) * 0.5
	for t: float in [-1.0, 0.0, 1.0]:
		var point := at + out_way * (half - side) * t
		if not layout.is_free(point, side + 0.02) or layout.on_machine(point, side):
			return false
	# The floor before it free: a slot between a column and a machine's face is a
	# "touch" both ways by §8г.2, yet leaves only 0.3 m before the figure.
	var ahead := half + FRONT_STEP
	while ahead <= half + PASSAGE + 0.001:
		if not layout.is_free(at + out_way * ahead, FRONT_RADIUS):
			return false
		ahead += FRONT_STEP
	if not _gaps_fit(layout, rect):
		return false
	for door in layout.doors:
		if door.distance_to(at) < FROM_DOOR:
			return false
	if at.distance_to(layout.player_spawn) < FROM_SPAWN:
		return false
	for point in layout.enemy_spawns:
		if point.distance_to(at) < FROM_ENEMY_SPAWN:
			return false
	for list: PackedVector2Array in [layout.panels, layout.pipes, layout.barrels, layout.gas]:
		for point in list:
			if point.distance_to(at) < FROM_HAZARD:
				return false
	if _on_floor_decor(layout, rect, shop):
		return false
	for mount: Dictionary in layout.mounts:
		var inward: Vector2 = mount.get("inward", Vector2.ZERO)
		var along := Vector2(-inward.y, inward.x)
		var off: Vector2 = at - (mount.get("at", Vector2.ZERO) as Vector2)
		if absf(off.dot(along)) < float(mount.get("width", 0.0)) * 0.5 + SIZE.x * 0.5 and off.dot(inward) < FROM_MOUNT:
			return false
	var rails := shop.rails
	for index in range(0, rails.size() - 1, 2):
		if Geometry2D.get_closest_point_to_segment(at, rails[index], rails[index + 1]).distance_to(at) < shop.rail_clear + SIZE.x * 0.5:
			return false
	# The ways in clear as they were with it standing (§8яи).
	layout.obstacles.append(rect)
	var ways_kept := true
	for index in clear_ways:
		var point := layout.entry_points[index]
		if not EntryPoints.walk_clear(layout, point, layout.inward_normal(point)):
			ways_kept = false
			break
	layout.obstacles.remove_at(layout.obstacles.size() - 1)
	return ways_kept


## `rect` on the room's floor décor (laid before): a machine's number before it, a puddle under a lamp, a hatched
## zone, a cable on the floor - each kept on free floor by `shop`'s room for them.
static func _on_floor_decor(layout: RoomLayout, rect: Rect2, shop: Shop) -> bool:
	for item: Dictionary in layout.decor:
		match String(item.get("kind", "")):
			"stencil":
				if bool(item.get("floor", false)) and rect.grow(float(item.get("height", shop.stencil_high))).has_point(item["at"]):
					return true
			"wet":
				if rect.grow(float(item.get("size", 1.0)) * shop.wet_free).has_point(item["at"]):
					return true
			"hatch_zone":
				if rect.grow(0.02).intersects(item["rect"]):
					return true
			"floor_cable":
				var points: PackedVector2Array = item.get("points", PackedVector2Array())
				for i in points.size():
					if rect.grow(0.12).has_point(points[i]) or (i > 0 and rect.grow(0.12).has_point((points[i] + points[i - 1]) * 0.5)):
						return true
	return false


## §8г.2 for `rect` as the rooms' own check has it (Assemblies.keeps_the_ways:
## every gap to the walls, the obstacles and the holes a touch or a way, unless
## shielded), against one of them at least, and never beside another proxy.
static func _gaps_fit(layout: RoomLayout, rect: Rect2) -> bool:
	var solids := Assemblies.solids_of(layout)
	if not Assemblies.keeps_the_ways(rect, layout, solids):
		return false
	var against := false
	for solid in solids + Assemblies.walls_of(layout):
		against = against or Assemblies.apart(rect, solid) < FLUSH
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == KIND and Assemblies.apart(rect, layout.obstacles[index]) < PASSAGE:
			return false
	return against


## Adds `rect` to `layout`'s obstacles as a proxy facing `out_way`; its index.
static func _add(layout: RoomLayout, rect: Rect2, out_way: Vector2) -> int:
	var index := layout.obstacles.size()
	while layout.obstacle_kinds.size() < index:
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < index:
		layout.obstacle_yaws.append(0.0)
	layout.obstacles.append(rect)
	layout.obstacle_kinds.append(KIND)
	# Its yaw (degrees, as the kits': the look turns by minus): a look's front is
	# its -Z (CharacterVisual's), turned out, away from what it stands against.
	layout.obstacle_yaws.append(-rad_to_deg(atan2(-out_way.x, -out_way.y)))
	return index
