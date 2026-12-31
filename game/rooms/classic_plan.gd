## The classic order's plan (§8ял.9): which rooms are built so (HALLS a double far wall, TRIMMED none; tier 3's and
## tier 4's places as the trimmed), the doors' stencils, the double far wall's bays and the windows' sizes - what
## the layouts read. ClassicHall draws it.
class_name ClassicPlan
extends RefCounted

const HALLS: Array[StringName] = [&"t2_lathe_hall", &"t2_foundry", &"t2_shaft_room", &"t2_sewing_hall", &"brigade_hall", &"t2_capital_shop", &"t2_capital_bay"]
## The rooms in its order with no double far wall; §8ям.7: the crowding's small rooms too, as the
## workshops (t2_small_*).
const TRIMMED: Array[StringName] = [&"t2_corridor_t", &"t2_corridor_l", &"t2_gallery_v2", &"t2_dormitory", &"t2_small_kitchen"]
## The ducts keep their grates (tier 1's creeps' way); the other rooms of tier 2 get the workshops'
## clean doors.
const DUCTS: Array[StringName] = [&"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor"]
## The tiers' dresses (TierDef.dress) whose every place is built so: tier 3's (tier3.md §4) and tier 4's (tier4.md
## §1.0 «Здание», its silk, dado and rail the palace's), as the trimmed ones; their doors the workshops' (door_text).
const DRESSES: Array[String] = [TierDef.OFFICE_DRESS, TierDef.PALACE_DRESS]
const SHOP_DOORS: Array[String] = [TierDef.WORKS_DRESS, TierDef.OFFICE_DRESS]
const PILASTER_EVERY := 3.0
## The windows: their glass's size and sill (on the dado's rail), the span of
## the city's picture one shows (its share of the picture's width).
const WINDOW := Vector2(1.3, 1.66)
## The trim's widest overhang each side of a window's glass (its lintel, window_bars).
const WINDOW_TRIM := 0.18
const NORTH_SILL := 0.9
const LINTEL_HIGH := 0.1
const DOOR_TOP := Door.HEIGHT + RoomKit.SHOP_BAR * 2.0 + RoomKit.SHOP_TRANSOM
const NORTH_WINDOW := Vector2(1.5, DOOR_TOP - LINTEL_HIGH - NORTH_SILL)


## True when `layout`'s room is built so (HALLS, TRIMMED).
static func on(layout: RoomLayout) -> bool:
	if layout == null:
		return false
	var id := place_of(layout)
	return HALLS.has(id) or TRIMMED.has(id) or DRESSES.has(TierDef.dress_of_place(id))


## True when `layout`'s far wall is the double one: a hall of HALLS (b).
static func raised(layout: RoomLayout) -> bool:
	return on(layout) and HALLS.has(place_of(layout))


## The place `layout` is of (its mirrored copy's too).
static func place_of(layout: RoomLayout) -> StringName:
	return StringName(String(layout.id).trim_suffix(AssemblyPicks.MIRRORED))


## The stencil on the `index`-th door of `layout` when its doors are the
## workshops' (DoorLook: a steel frame, painted leaves, a glazed transom): every
## room of tier 2 but its ducts - its shop's number («ЦЕХ № N», its wall's
## stencil), else the door's own («№ 34»). "" - tier 1's doors.
static func door_text(layout: RoomLayout, index: int) -> String:
	if layout == null:
		return ""
	var id := place_of(layout)
	# The Brigade's hall is of HALLS, as tier 2's.
	var dress := TierDef.dress_of_place(id)
	if DUCTS.has(id) or not (SHOP_DOORS.has(dress) or HALLS.has(id)):
		return ""
	# tier3.md §2: tier 3's doors the offices' numbers («КАБ. 301»).
	if dress == TierDef.OFFICE_DRESS:
		return "КАБ. %d" % (300 + 10 * (absi(hash(String(id))) % 9) + index + 1)
	for item: Dictionary in layout.decor:
		var text: String = item.get("text", "")
		var kind: String = item.get("kind", "")
		if kind == "stencil" and text.begins_with("ЦЕХ"):
			return text
	return "№ %d" % (10 * (absi(hash(String(id))) % 9 + 1) + index + 1)


## The bays of the double far wall `length` long - the middles
## between the engaged columns' places (dress_walls: every PILASTER_EVERY from
## half of it).
static func bays(length: float) -> Array[float]:
	var out: Array[float] = []
	var t := PILASTER_EVERY
	while t + PILASTER_EVERY * 0.5 < length:
		out.append(t - length * 0.5)
		t += PILASTER_EVERY
	return out


## The windows of `wall` of `layout`: their glass's size and sill (tall on a
## double far wall).
static func window_size(wall: String, layout: RoomLayout) -> Vector2:
	return NORTH_WINDOW if wall == "north" and raised(layout) else WINDOW
