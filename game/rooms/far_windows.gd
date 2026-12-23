## The tall windows of a tier-2 room's far wall (docs/levels/tier2.md §4; Workshops.windows): WINDOWS_MAX at
## most, WINDOW_APART apart, where no door, way in, wall thing or the shop's name stands (WINDOW_PIER of blind
## wall from a door's frame); a classic hall's free bays. No class_name: Workshops' FAR_WINDOWS.
extends RefCounted

const WINDOWS_MAX := 5
const WINDOW_APART := 2.6
const WINDOW_FROM_THING := 1.1
const WINDOW_FROM_END := 1.6
const WINDOW_PIER := 0.85
## A plain window's frame bars over its glass each side (PlaceLook._windows:
## its width + 0.12).
const PLAIN_FRAME_OVER := 0.06


static func lay(layout: RoomLayout) -> void:
	var blocked := _blocked(layout)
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
		var free := not blocked.any(func(span: Vector2) -> bool: return x > span.x and x < span.y)
		if free and placed.size() < WINDOWS_MAX and (placed.is_empty() or x - placed[-1] >= WINDOW_APART):
			placed.append(x)
	for at in placed:
		layout.decor.append({"kind": "windows", "wall": "north", "from": at - 0.01, "to": at + 0.01, "count": 1, "tall": true})


## The spans of the far wall no window's middle may stand in.
static func _blocked(layout: RoomLayout) -> Array[Vector2]:
	var near := -layout.size.y * 0.5 + 1.0
	var blocked: Array[Vector2] = []
	# A window's middle off a door's: the door's half with its steel frame
	# (DoorLook), the pier, the window's half with its trim (window_half).
	var own_half := window_half(layout)
	for door in layout.doors:
		if door.y < near:
			var reach := Door.WIDTH * 0.5 + RoomKit.SHOP_FRAME + WINDOW_PIER + own_half
			blocked.append(Vector2(door.x - reach, door.x + reach))
	# A way in's own width (RoomLayout.ENTRY_SIZES) and its frame, the pier, the window's half: a vent way in
	# drawn over a window otherwise.
	for index in layout.entry_points.size():
		var point := layout.entry_points[index]
		if point.y < near:
			var kind: StringName = layout.entry_kinds[index] if index < layout.entry_kinds.size() else RoomLayout.ENTRY_VENT
			var reach: float = RoomLayout.ENTRY_SIZES.get(kind, Vector2(1.0, 1.0)).x * 0.5 + RoomKit.ENTRY_SHOP_FRAME + WINDOW_PIER + own_half
			blocked.append(Vector2(point.x - reach, point.x + reach))
	for item: Dictionary in layout.decor:
		var at: Variant = item.get("at")
		if at is Vector2 and (at as Vector2).y < near and String(item.get("kind", "")) != "lamp":
			var reach := WINDOW_FROM_THING + (0.6 if String(item.get("kind", "")) == "stencil" else 0.0)
			blocked.append(Vector2((at as Vector2).x - reach, (at as Vector2).x + reach))
	var against: Array[Rect2] = layout.obstacles.duplicate()
	if layout.has_shaft():
		against.append(layout.shaft)
	against.append_array(layout.hatches)
	for rect in against:
		if rect.position.y < near:
			blocked.append(Vector2(rect.position.x - 0.9, rect.end.x + 0.9))
	return blocked


## Half the drawn width of `layout`'s tall far-wall window: its glass and trim
## (the classic hall's lintel, ClassicPlan.WINDOW_TRIM; a plain frame's bars).
static func window_half(layout: RoomLayout) -> float:
	if ClassicPlan.on(layout):
		return ClassicPlan.window_size("north", layout).x * 0.5 + ClassicPlan.WINDOW_TRIM
	return RoomKit.WINDOW_TALL.x * 0.5 + PLAIN_FRAME_OVER
