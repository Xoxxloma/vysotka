## The tall windows of a room's far wall (docs/levels/tier2.md §4; Workshops.windows): WINDOWS_MAX at
## most, WINDOW_APART apart, where no door, way in, wall thing or the shop's name stands (WINDOW_PIER of blind
## wall from a door's frame); a classic hall's free bays; a form's own windows no thing covers (keep_clear).
## No class_name: Workshops' FAR_WINDOWS.
extends RefCounted

const WINDOWS_MAX := 5
const WINDOW_APART := 2.6
const WINDOW_FROM_THING := 1.1
const WINDOW_FROM_END := 1.6
## A window's middle this far off the ends of a thing under it, standing nearer the wall than this.
const WINDOW_FROM_RECT := 0.9
const NEAR_WALL := 1.0
const WINDOW_PIER := 0.85
## A plain window's frame bars over its glass each side (PlaceLook._windows:
## its width + 0.12).
const PLAIN_FRAME_OVER := 0.06


## `low`: the kits this high at most may stand under a window (0 - none).
static func lay(layout: RoomLayout, low: float = 0.0) -> void:
	var blocked := _blocked(layout, "north", low)
	var half := layout.size * 0.5
	var spots: Array[float] = []
	if ClassicPlan.raised(layout):
		spots = ClassicPlan.bays(layout.size.x)
	else:
		var x := -half.x + WINDOW_FROM_END
		while x <= half.x - WINDOW_FROM_END:
			spots.append(x)
			x += 0.25
	var placed: Array[float] = []
	for x in spots:
		if _free(blocked, x) and placed.size() < WINDOWS_MAX and (placed.is_empty() or x - placed[-1] >= WINDOW_APART):
			placed.append(x)
	for at in placed:
		layout.decor.append({"kind": "windows", "wall": "north", "from": at - 0.01, "to": at + 0.01, "count": 1, "tall": true})


## `layout`'s own windows a door, a way in or a thing over `low` (lay) stands before go, each by itself.
static func keep_clear(layout: RoomLayout, low: float) -> void:
	var decor: Array[Dictionary] = []
	for item: Dictionary in layout.decor:
		if _word(item, "kind") != "windows":
			decor.append(item)
			continue
		var wall := _word(item, "wall")
		var blocked := _blocked(layout, wall, low)
		for at in _middles(item):
			if _free(blocked, at):
				var one := item.duplicate()
				one.merge({"from": at - 0.01, "to": at + 0.01, "count": 1}, true)
				decor.append(one)
	layout.decor = decor


## True when `rect` stands before one of `layout`'s windows.
static func before_window(layout: RoomLayout, rect: Rect2) -> bool:
	for item: Dictionary in layout.decor:
		if _word(item, "kind") != "windows":
			continue
		var span := _span(layout, _word(item, "wall"), rect)
		if span != Vector2.INF and _middles(item).any(func(at: float) -> bool: return not _free([span], at)):
			return true
	return false


static func _word(item: Dictionary, key: String) -> String:
	var out: String = item.get(key, "")
	return out


## The middles of a "windows" decor item's windows along its wall.
static func _middles(item: Dictionary) -> Array[float]:
	var out: Array[float] = []
	var from: float = item["from"]
	var to: float = item["to"]
	var wanted: int = item.get("count", 1)
	var count := maxi(1, wanted)
	for i in count:
		out.append(from + (to - from) * (float(i) + 0.5) / count)
	return out


static func _free(blocked: Array[Vector2], at: float) -> bool:
	return not blocked.any(func(span: Vector2) -> bool: return at > span.x and at < span.y)


## `point` as `wall` has it: along the wall, off it.
static func _on_wall(layout: RoomLayout, wall: String, point: Vector2) -> Vector2:
	var half := layout.size * 0.5
	match wall:
		"west":
			return Vector2(point.y, point.x + half.x)
		"east":
			return Vector2(point.y, half.x - point.x)
	return Vector2(point.x, point.y + half.y)


## The span of `wall` a thing `rect` keeps a window's middle out of; INF when it stands off that wall.
static func _span(layout: RoomLayout, wall: String, rect: Rect2) -> Vector2:
	var a := _on_wall(layout, wall, rect.position)
	var b := _on_wall(layout, wall, rect.end)
	if minf(a.y, b.y) >= NEAR_WALL:
		return Vector2.INF
	return Vector2(minf(a.x, b.x) - WINDOW_FROM_RECT, maxf(a.x, b.x) + WINDOW_FROM_RECT)


## The spans of `wall` no window's middle may stand in; the kits up to `low` high let a window over them.
static func _blocked(layout: RoomLayout, wall: String, low: float) -> Array[Vector2]:
	var blocked: Array[Vector2] = []
	# A window's middle off a door's: the door's half with its steel frame
	# (DoorLook), the pier, the window's half with its trim (window_half).
	var own_half := window_half(layout, wall)
	for door in layout.doors:
		var at := _on_wall(layout, wall, door)
		if at.y < NEAR_WALL:
			var reach := Door.WIDTH * 0.5 + RoomKit.SHOP_FRAME + WINDOW_PIER + own_half
			blocked.append(Vector2(at.x - reach, at.x + reach))
	# A way in's own width (RoomLayout.ENTRY_SIZES) and its frame, the pier, the window's half: a vent way in
	# drawn over a window otherwise.
	for index in layout.entry_points.size():
		var point := _on_wall(layout, wall, layout.entry_points[index])
		if point.y < NEAR_WALL:
			var kind: StringName = layout.entry_kinds[index] if index < layout.entry_kinds.size() else RoomLayout.ENTRY_VENT
			var reach: float = RoomLayout.ENTRY_SIZES.get(kind, Vector2(1.0, 1.0)).x * 0.5 + RoomKit.ENTRY_SHOP_FRAME + WINDOW_PIER + own_half
			blocked.append(Vector2(point.x - reach, point.x + reach))
	for item: Dictionary in layout.decor:
		if not (item.get("at") is Vector2) or _word(item, "kind") == "lamp" or _is_low(_word(item, "kit"), low):
			continue
		var stands: Vector2 = item["at"]
		var at := _on_wall(layout, wall, stands)
		if at.y < NEAR_WALL:
			var reach := WINDOW_FROM_THING + (0.6 if _word(item, "kind") == "stencil" else 0.0)
			blocked.append(Vector2(at.x - reach, at.x + reach))
	var against: Array[Rect2] = []
	for index in layout.obstacles.size():
		if not _is_low(String(layout.obstacle_kind(index)).trim_prefix(PropScale.KIT_PREFIX), low):
			against.append(layout.obstacles[index])
	if layout.has_shaft():
		against.append(layout.shaft)
	against.append_array(layout.hatches)
	for rect in against:
		var span := _span(layout, wall, rect)
		if span != Vector2.INF:
			blocked.append(span)
	return blocked


## True for a kit (no other thing) of `low` at most.
static func _is_low(kit: String, low: float) -> bool:
	return low > 0.0 and Kit.scene_of(kit) != null and Kit.high_of(kit) <= low


## Half the drawn width of `layout`'s tall window on `wall`: its glass and trim
## (the classic hall's lintel, ClassicPlan.WINDOW_TRIM; a plain frame's bars).
static func window_half(layout: RoomLayout, wall: String = "north") -> float:
	if ClassicPlan.on(layout):
		return ClassicPlan.window_size(wall, layout).x * 0.5 + ClassicPlan.WINDOW_TRIM
	return RoomKit.WINDOW_TALL.x * 0.5 + PLAIN_FRAME_OVER
