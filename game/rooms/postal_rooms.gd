## Task 77.6c (the author on tier 3: «станки убрать с лвл 2 и вот как раз что то почтовое
## добавить»): tier 3's «Пневмопочта» path walks tier 2's forms as they are (t2_*,
## RoomTemplates.TIER3_POOL); on tier 3 some of their workshop kits by a wall give their
## places to the post's things (assets/props/tier3, .logs/game-developer-3/t77/postal_props.md):
## the capsules' rack, the sorter, the parcel cart, the parcel locker. Tier 2's rooms stay as
## they are: the director calls lay() only on tier 3 (task 111, 1.3).
##
## A postal kit takes the smallest workshop kit that holds it whose back is on a wall or a
## thing (a duct, a main), its back on the same line - so it stands inside the old one's rect
## and the ways round it only widen; of its spots along that line (the middle, either end)
## the first keeping the ways (R-55: a touch or 2.5 m, Assemblies) is taken. A wall unit
## (FACING) takes a place it faces the camera from (its back north, or on a side wall) - the
## camera never sees its back.
extends RefCounted

const KIT_PREFIX := "kit:"
## The postal kits of each room, in turn.
const ROOMS: Dictionary[StringName, Array] = {
	&"t2_cable_tunnel": ["bureau_capsules", "bureau_cart"],
	&"t2_vent_box": ["bureau_sorter"],
	&"t2_tech_floor": ["bureau_capsules", "bureau_locker", "bureau_cart"],
}
## The postal kits whose face the camera must see.
const FACING: Array[String] = ["bureau_capsules", "bureau_sorter", "bureau_locker"]
## The workshop kits a postal one may stand in place of (not the honour boards, not the
## immersion chair of the future: the house's three layers of time keep theirs).
const REPLACES: Array[String] = [
	"boiler_valves", "boiler_unit", "boiler_room", "charge_post", "charge_bay",
	"scrap_pile", "scrap_bay", "scrap_yard", "store_crates", "store_rack", "store_aisle", "junk",
]
## A side closer than this to a wall or a thing has its back on it.
const BACK_TOUCH := 0.1


## Lays the postal kits of `layout` (a room of ROOMS, either version) in place of its workshop kits; how
## many were laid (0 for a room not in ROOMS).
static func lay(layout: RoomLayout) -> int:
	var wanted: Array = ROOMS.get(StringName(String(layout.id).trim_suffix(AssemblyPicks.MIRRORED)), [])
	var taken: Array[int] = []
	for name: String in wanted:
		var spot := _spot(layout, name, taken)
		if spot.is_empty():
			continue
		_put(layout, int(spot["index"]), name, spot["rect"], float(spot["yaw"]))
		taken.append(int(spot["index"]))
	if not taken.is_empty():
		RoomMounts._over(layout, layout.mounts)
	return taken.size()


## The kit of the obstacle `index` of `layout` ("" when it is no kit).
static func kit_at(layout: RoomLayout, index: int) -> String:
	var kind := String(layout.obstacle_kind(index))
	return kind.trim_prefix(KIT_PREFIX) if kind.begins_with(KIT_PREFIX) else ""


## Where postal kit `name` stands in `layout` - {index, rect, yaw} of the smallest workshop
## kit holding it (not one of `taken`); {} for none.
static func _spot(layout: RoomLayout, name: String, taken: Array[int]) -> Dictionary:
	var block := Kit.block_of(name)
	var order: Array[int] = []
	for index in layout.obstacles.size():
		if not taken.has(index) and REPLACES.has(kit_at(layout, index)):
			order.append(index)
	order.sort_custom(func(a: int, b: int) -> bool: return layout.obstacles[a].get_area() < layout.obstacles[b].get_area())
	for index in order:
		var old := layout.obstacles[index]
		for out: Vector2 in _backs(layout, index):
			if name in FACING and out.y < -0.5:
				continue
			var size := Vector2(block.y, block.x) if absf(out.x) > 0.5 else block
			if size.x > old.size.x + 0.001 or size.y > old.size.y + 0.001:
				continue
			for rect in _along(old, out, size):
				if _keeps_ways(layout, index, rect):
					return {"index": index, "rect": rect, "yaw": -rad_to_deg(atan2(out.x, out.y))}
	return {}


## The ways out of the obstacle `index`'s sides whose backs are on a wall or a thing (its
## own back first, as its yaw says), each the way its front would face.
static func _backs(layout: RoomLayout, index: int) -> Array[Vector2]:
	var rect := layout.obstacles[index]
	var yaw := deg_to_rad(layout.obstacle_yaw(index))
	var own := Vector2(-sin(yaw), cos(yaw)).round()
	var out: Array[Vector2] = []
	for way: Vector2 in [own, Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]:
		if not out.has(way) and _back_on(layout, index, rect, way):
			out.append(way)
	return out


## True when the side of `rect` behind `out` lies on a wall of `layout` or on another
## obstacle of it (not a kit: a duct, a main, a column).
static func _back_on(layout: RoomLayout, index: int, rect: Rect2, out: Vector2) -> bool:
	var half := layout.size * 0.5
	var line := rect.get_center() - out * rect.size.dot(out.abs()) * 0.5
	if absf(out.x) > 0.5 and absf(absf(line.x) - half.x) < BACK_TOUCH and signf(line.x) == -signf(out.x):
		return true
	if absf(out.y) > 0.5 and absf(absf(line.y) - half.y) < BACK_TOUCH and signf(line.y) == -signf(out.y):
		return true
	# A strip BACK_TOUCH deep behind that side, as long as it but its ends (a thing
	# beside it, corner to corner, is no back).
	var along := Vector2(absf(out.y), absf(out.x))
	var reach := along * maxf(rect.size.dot(along) * 0.5 - BACK_TOUCH, 0.0)
	var strip := Rect2(line - reach - out * BACK_TOUCH, Vector2.ZERO).expand(line + reach)
	for other in layout.obstacles.size():
		if other == index or kit_at(layout, other) != "":
			continue
		if layout.obstacles[other].grow(0.001).intersects(strip):
			return true
	return false


## `size`'s spots in `old` with their back on `old`'s side behind `out`: the middle,
## then either end along that side.
static func _along(old: Rect2, out: Vector2, size: Vector2) -> Array[Rect2]:
	var axis := 1 if absf(out.x) > 0.5 else 0
	var back := old.get_center() - out * old.size.dot(out.abs()) * 0.5
	var depth_mid := back + out * size.dot(out.abs()) * 0.5
	var spots: Array[Rect2] = []
	for slide: float in [0.0, -1.0, 1.0]:
		var mid := depth_mid
		mid[axis] = old.get_center()[axis] + slide * (old.size[axis] - size[axis]) * 0.5
		spots.append(Rect2(mid - size * 0.5, size))
	return spots


## True when `rect` in place of obstacle `index` keeps the ways (R-55) with every other
## solid and wall of `layout` - or misses one no worse than the old rect did.
static func _keeps_ways(layout: RoomLayout, index: int, rect: Rect2) -> bool:
	var solids := Assemblies.solids_of(layout)
	solids.remove_at(index)
	var all := solids.duplicate()
	all.append_array(Assemblies.walls_of(layout))
	var holes := Assemblies.holes_of(layout)
	var old := layout.obstacles[index]
	for solid in all:
		var touch := Assemblies.HOLE_TOUCH if holes.has(solid) else Assemblies.TOUCH
		if Assemblies._touch_or_way(Assemblies.apart(rect, solid), touch) or Assemblies.shielded(rect, solid, all):
			continue
		if not (Assemblies._touch_or_way(Assemblies.apart(old, solid), touch) or Assemblies.shielded(old, solid, all)):
			continue
		return false
	return true


## Obstacle `index` of `layout` becomes postal kit `name` at `rect`, its front turned `yaw`.
static func _put(layout: RoomLayout, index: int, name: String, rect: Rect2, yaw: float) -> void:
	layout.obstacles[index] = rect
	layout.obstacle_kinds[index] = StringName(KIT_PREFIX + name)
	layout.obstacle_yaws[index] = yaw
	layout.obstacle_breaks[index] = Kit.break_class_of(name)
	if index < layout.obstacle_scales.size():
		layout.obstacle_scales[index] = PropScale.of_kit(name)
	# No assembly or island of the workshop's any more.
	for row in range(layout.assemblies.size() - 1, -1, -1):
		if int(layout.assemblies[row].get("obstacle", -1)) == index:
			layout.assemblies.remove_at(row)
	for row in range(layout.islands.size() - 1, -1, -1):
		var members: PackedInt32Array = layout.islands[row]["members"]
		if members.has(index):
			members.remove_at(members.find(index))
			if members.is_empty():
				layout.islands.remove_at(row)
			else:
				layout.islands[row]["members"] = members
