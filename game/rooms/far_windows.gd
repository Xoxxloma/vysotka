## Task 27, §4 (docs/levels/tier2.md: «Здание: ... высокие окна») and task 31.9c
## (the lead before the author's playtest: «визуальный баг - двери выхода
## рисуются поверх окон»; a window 1.5 m from a door's middle stood 0.3-0.7 m
## into its steel frame and transom): the tall windows of a tier-2 room's far
## wall (Workshops.windows; PlaceLook's decor "windows", "tall") -
## - WINDOWS_MAX at most, WINDOW_APART apart, where no door nor way in stands
##   (WINDOW_PIER of blind wall between its drawn frame and a window's drawn
##   trim: a door's bay is blind, room for a pilaster), no wall thing nor the
##   shop's name (WINDOW_FROM_THING), no thing or hole against the wall;
## - on a classic hall's double far wall (ClassicHall.raised) in its bays
##   (ClassicHall.bays: between the engaged columns' places) - the free ones;
##   the row over them (ClassicHall.upper_windows) in every bay, over the doors
##   too, is the classic hall's own (ClassicHall.dress_walls).
## (No class_name: Workshops' FAR_WINDOWS.)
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
	if ClassicHall.raised(layout):
		spots = ClassicHall.bays(layout.size.x)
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
			var reach := Door.WIDTH * 0.5 + DoorLook.SHOP_FRAME + WINDOW_PIER + own_half
			blocked.append(Vector2(door.x - reach, door.x + reach))
	# (dev3 on 30.7: the lathe hall's vent way in stood on its west window.) A way
	# in's own width (EntryPoint.SIZES) and its frame, the pier, the window's half.
	for index in layout.entry_points.size():
		var point := layout.entry_points[index]
		if point.y < near:
			var kind: StringName = layout.entry_kinds[index] if index < layout.entry_kinds.size() else EntryPoint.KIND_VENT
			var reach: float = EntryPoint.SIZES.get(kind, Vector2(1.0, 1.0)).x * 0.5 + EntryPoint.SHOP_FRAME + WINDOW_PIER + own_half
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
## (the classic hall's lintel, ClassicHall.WINDOW_TRIM; a plain frame's bars).
static func window_half(layout: RoomLayout) -> float:
	if ClassicHall.on(layout):
		return ClassicHall.window_size("north", layout).x * 0.5 + ClassicHall.WINDOW_TRIM
	return PlaceLook.WINDOW_TALL.x * 0.5 + PLAIN_FRAME_OVER
