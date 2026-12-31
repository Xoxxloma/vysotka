## The free runs of a room's walls a neon assembly or the hologram may take (§8д.12, §8д.17): north, east,
## west walls and inner faces, less doorways, ways in, hazards, the shaft and what stands against them.
## A north wall's cold tube may yield to one neon a room ("yields"), so the crowded north walls still hang one.
class_name RoomMounts
extends RefCounted

const CAMERA_VIEW := preload("res://core/camera_view.gd")
const NORTH := &"north"
const EAST := &"east"
const WEST := &"west"
## A run shorter than this hangs nothing.
const MIN_WIDTH := 1.2
## Clear of a doorway and its frame, a way in, a hazard on the wall.
const DOOR_CLEAR := PlaceKit.DOOR_HALF + 0.2
const WAY_CLEAR := 1.0
const HAZARD_CLEAR := 0.8
## A point this near a wall's line is on it; a body this near stands against it.
const ON_LINE := 0.6
const AGAINST := 0.5
## The free floor before a run is looked for this far, in a strip this wide.
const DEPTH_MAX := 4.0
const DEPTH_STRIP := 0.5
## The wall kits that are no neon: they keep their piece of the wall.
const NOT_NEON: Array[String] = ["wall_kitchen", "wall_pipes", "wall_portraits", "wall_stand", "electrical", "wall_pipes_run", "wall_shelf_high"]
## The bodies a wall is hidden behind where they stand against it.
const WALLS_OF: Array[StringName] = [PlaceKit.PILLAR, CorridorTemplate.WALL, PlaceKit.DUCT, PlaceKit.DUCT_WALL]
## A sign hangs this high (NeonLook.SIGN_HEIGHT): a ray of the camera coming
## down to it is hit only by what stands higher. Anything this high against a
## wall hides it (a scaffold, a fridge on the barricade's tables).
const HANG := 2.3
const HIDES := 2.0
## Clear of a room's cold tube either side of it.
const TUBE_CLEAR := 0.3
## The mains of the technical floor lie this low (§8г.20).
const MAINS_TOP := 0.8

## Wall kits' extents along x before the props' scale (_width_of).
static var _widths: Dictionary[String, float] = {}
static var _tops: Dictionary[String, float] = {}
## A neon tube on the far wall every this many metres, at this height, of this length.
const TUBE_EVERY := 8.0
const TUBE_HEIGHT := 2.55
const TUBE_LENGTH := 1.4
const SHADOWED_TUBES := 2
## A wall inside the room this long at least gets tubes of its own; none this
## near the hero's way in.
const WALL_TUBE_MIN := 3.5
const TUBE_CLEAR_OF_SPAWN := 4.0
## Its projector this far off a north wall (from the camera's 55 degrees his
## head, 4 m up, is drawn on the 3 m wall, not over it); off a side wall, its
## slogan's half and HOLO_SIDE_GAP.
const HOLO_PROJECTOR_OUT := 1.0
const HOLO_SIDE_GAP := 0.1
## The wall it stands at; the floor under it (its slogan's width, centred on the projector);
## a way in no nearer than this.
const HOLO_WALL_RUN := 1.2
const HOLO_FLOOR := Vector2(3.0, 1.2)
const HOLO_ENTRY_CLEAR := 1.0
## No slogan before a door: the floor this deep into the room before its doorway, and this
## round the doorway.
const HOLO_DOOR_FRONT := 1.0
const HOLO_DOORWAY_CLEAR := 0.2


## The mounts of `layout` as it is now (plain or mirrored).
static func of(layout: RoomLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var eyes := _Eyes.new(layout)
	var tubes := tube_places(layout)
	for line in _lines(layout):
		for run in _runs(layout, line, eyes, -1):
			out.append(_mount(layout, line, run, -1))
		if line["side"] != NORTH or int(line.get("source", -1)) >= 0:
			continue
		# The run each tube of the north wall yields when it is taken down.
		for index in tubes.size():
			if not tubes[index]["far"]:
				continue
			var at: Vector3 = tubes[index]["at"]
			var t := _on_line(line, Vector2(at.x, at.z)).x
			for run in _runs(layout, line, eyes, index):
				if run.x <= t and t <= run.y:
					out.append(_mount(layout, line, run, index))
	_over(layout, out)
	return out


## Each mount says what stands at its wall before it (§8д.10, §8г.20) - "over": the assembly by a wall
## whose back is on the mount's line and overlaps it most (&"" none); "above": how high the tallest thing
## against the wall under it is drawn (0 none) - the neon hangs over it, not in it.
static func _over(layout: RoomLayout, mounts: Array[Dictionary]) -> void:
	for mount in mounts:
		var inward: Vector2 = mount["inward"]
		var along := Vector2(inward.y, -inward.x).abs()
		var at: Vector2 = mount["at"]
		var half := float(mount["width"]) * 0.5
		var best := 0.0
		var above := 0.0
		for index in layout.obstacles.size():
			var rect := layout.obstacles[index]
			# Its back: the side of it towards the wall.
			var back := rect.get_center() - inward * rect.size.dot(inward.abs()) * 0.5
			if absf((back - at).dot(inward)) > ON_LINE:
				continue
			var centre := (rect.get_center() - at).dot(along)
			var extent := rect.size.dot(along) * 0.5
			var overlap := minf(centre + extent, half) - maxf(centre - extent, -half)
			if overlap <= 0.0 or WALLS_OF.has(layout.obstacle_kind(index)):
				continue
			above = maxf(above, height_of(layout, index))
			for row: Dictionary in layout.assemblies:
				if int(row["obstacle"]) == index and (layout.places[int(row["place"])]["wall"] as Vector2).is_equal_approx(inward) and overlap > best:
					best = overlap
					mount["over"] = row["name"]
		mount["above"] = above


## The free runs of `line` seen from the camera, MIN_WIDTH long or more, the
## tube `spare` (an index of tube_places(); -1 none) not cut out.
static func _runs(layout: RoomLayout, line: Dictionary, eyes: _Eyes, spare: int) -> Array[Vector2]:
	var free: Array[Vector2] = [Vector2(0.0, line["length"])]
	for cut in _cuts(layout, line, spare):
		free = _without(free, cut)
	var out: Array[Vector2] = []
	for run in eyes.seen(free, line):
		if run.y - run.x >= MIN_WIDTH:
			out.append(run)
	return out


static func _mount(layout: RoomLayout, line: Dictionary, run: Vector2, yields: int) -> Dictionary:
	var origin: Vector2 = line["from"]
	var along: Vector2 = line["along"]
	var at := origin + along * (run.x + run.y) * 0.5
	var inward: Vector2 = line["inward"]
	return {
		"at": at, "inward": inward, "side": line["side"], "width": run.y - run.x,
		"top": line["top"], "depth": _depth(layout, at, along, inward, line.get("source", -1)), "over": &"", "above": 0.0,
		"yields": yields,
	}


## The lines of the walls a mount may be on: {from, along, length, inward,
## side, top, source (the obstacle whose face it is; -1 a room's wall)}.
static func _lines(layout: RoomLayout) -> Array[Dictionary]:
	var half := layout.size * 0.5
	var lines: Array[Dictionary] = [
		{"from": Vector2(-half.x, -half.y), "along": Vector2(1.0, 0.0), "length": layout.size.x, "inward": Vector2(0.0, 1.0), "side": NORTH, "top": ArenaFrame.WALL_HEIGHT},
		{"from": Vector2(half.x, -half.y), "along": Vector2(0.0, 1.0), "length": layout.size.y, "inward": Vector2(-1.0, 0.0), "side": EAST, "top": ArenaFrame.WALL_HEIGHT},
		{"from": Vector2(-half.x, -half.y), "along": Vector2(0.0, 1.0), "length": layout.size.y, "inward": Vector2(1.0, 0.0), "side": WEST, "top": ArenaFrame.WALL_HEIGHT},
	]
	for index in layout.obstacles.size():
		var kind := layout.obstacle_kind(index)
		var rect := layout.obstacles[index]
		var top := 0.0
		if kind == PlaceKit.DUCT or kind == PlaceKit.DUCT_WALL:
			top = PlaceKit.mass_height()
		elif kind == CorridorTemplate.WALL and minf(rect.size.x, rect.size.y) < RoomKit.ROOF_FROM:
			top = ArenaFrame.WALL_HEIGHT
		else:
			continue
		# Its south face looks at the camera as a north wall; its east face as a
		# west wall, its west face as an east one.
		lines.append({"from": Vector2(rect.position.x, rect.end.y), "along": Vector2(1.0, 0.0), "length": rect.size.x, "inward": Vector2(0.0, 1.0), "side": NORTH, "top": top, "source": index})
		lines.append({"from": Vector2(rect.end.x, rect.position.y), "along": Vector2(0.0, 1.0), "length": rect.size.y, "inward": Vector2(1.0, 0.0), "side": WEST, "top": top, "source": index})
		lines.append({"from": Vector2(rect.position.x, rect.position.y), "along": Vector2(0.0, 1.0), "length": rect.size.y, "inward": Vector2(-1.0, 0.0), "side": EAST, "top": top, "source": index})
	return lines


## What is cut out of `line`: [from, to] along it; the tube `spare` left.
static func _cuts(layout: RoomLayout, line: Dictionary, spare: int = -1) -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	var points: Array = []
	for door in layout.doors:
		points.append([door, DOOR_CLEAR])
	for at in layout.entry_points:
		points.append([at, DOOR_CLEAR if _is_door_way(layout, at) else WAY_CLEAR])
	for at in Array(layout.panels) + Array(layout.pipes) + Array(layout.gas):
		points.append([at, HAZARD_CLEAR])
	for item in layout.decor:
		if String(item.get("kind", "")) == "kit" and NOT_NEON.has(String(item.get("kit", ""))):
			points.append([item["at"], _width_of(String(item["kit"])) * 0.5 + 0.1])
	for point: Array in points:
		var on := _on_line(line, point[0])
		if on.y <= ON_LINE:
			cuts.append(Vector2(on.x - float(point[1]), on.x + float(point[1])))
	# The room's cold tubes (tube_places): a sign laid over one burns white - each with
	# TUBE_CLEAR either side.
	var tubes := tube_places(layout)
	for index in tubes.size():
		if index == spare:
			continue
		var at: Vector3 = tubes[index]["at"]
		var on := _on_line(line, Vector2(at.x, at.z))
		if on.y <= ON_LINE:
			cuts.append(Vector2(on.x - TUBE_LENGTH * 0.5 - TUBE_CLEAR, on.x + TUBE_LENGTH * 0.5 + TUBE_CLEAR))
	# The shaft by the far wall: the lift's cable reads as a black line down the wall over it. A hole by
	# a wall elsewhere (the stairs' well) hides none of it: the neon hangs over it, its depth (none) keeps
	# the hologram off.
	var rects: Array[Rect2] = []
	# No wall where the room's own spaces open past it.
	rects.append_array(layout.alcoves)
	if layout.has_shaft():
		rects.append(layout.shaft)
	for index in layout.obstacles.size():
		if index == int(line.get("source", -1)):
			continue
		# (An assembly's height is the eyes' to judge: over the pump room the wall is seen, behind a
		# barricade's wardrobe it is not; the mount says how high it stands, "above".)
		var assembly := String(layout.obstacle_kind(index)).begins_with(PropScale.KIT_PREFIX) and Assemblies.catalog().has(String(layout.obstacle_kind(index)).trim_prefix(PropScale.KIT_PREFIX))
		if WALLS_OF.has(layout.obstacle_kind(index)) or (height_of(layout, index) >= HIDES and not assembly):
			rects.append(layout.obstacles[index])
	for rect in rects:
		var span := _span(line, rect)
		if span != Vector2.INF:
			cuts.append(span)
	return cuts


static func _is_door_way(layout: RoomLayout, at: Vector2) -> bool:
	var index := Array(layout.entry_points).find(at)
	return index >= 0 and index < layout.entry_kinds.size() and layout.entry_kinds[index] == RoomLayout.ENTRY_DOOR


## `point` on `line`: x how far along, y how far off it (into the room or out).
static func _on_line(line: Dictionary, point: Vector2) -> Vector2:
	var from: Vector2 = line["from"]
	var along: Vector2 = line["along"]
	var t := (point - from).dot(along)
	if t < -ON_LINE or t > float(line["length"]) + ON_LINE:
		return Vector2(t, INF)
	return Vector2(t, absf((point - from).dot(line["inward"])))


## The part of `line` that `rect` stands against (within AGAINST of it, in
## front of it); INF when it does not.
static func _span(line: Dictionary, rect: Rect2) -> Vector2:
	var from: Vector2 = line["from"]
	var along: Vector2 = line["along"]
	var inward: Vector2 = line["inward"]
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var near := INF
	var far := -INF
	var low := INF
	var high := -INF
	for corner: Vector2 in corners:
		var depth := (corner - from).dot(inward)
		var t := (corner - from).dot(along)
		near = minf(near, depth)
		far = maxf(far, depth)
		low = minf(low, t)
		high = maxf(high, t)
	if far < -0.01 or near > AGAINST:
		return Vector2.INF
	if high < 0.0 or low > float(line["length"]):
		return Vector2.INF
	return Vector2(low - 0.1, high + 0.1)


static func _without(runs: Array[Vector2], cut: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for run in runs:
		if cut.y <= run.x or cut.x >= run.y:
			out.append(run)
			continue
		if cut.x > run.x:
			out.append(Vector2(run.x, cut.x))
		if cut.y < run.y:
			out.append(Vector2(cut.y, run.y))
	return out


## The free floor before `at` into the room (a strip DEPTH_STRIP either side):
## to the nearest body, hole or hazard, at most DEPTH_MAX.
static func _depth(layout: RoomLayout, at: Vector2, along: Vector2, inward: Vector2, source: int) -> float:
	var depth := DEPTH_MAX
	var step := 0.1
	var travelled := step
	while travelled < DEPTH_MAX:
		var centre := at + inward * travelled
		for offset: float in [-DEPTH_STRIP, 0.0, DEPTH_STRIP]:
			var point := centre + along * offset
			if not layout.bounds().has_point(point):
				return travelled - step
			for index in layout.obstacles.size():
				if index != source and layout.obstacles[index].has_point(point):
					return travelled - step
			if layout.has_shaft() and layout.shaft.has_point(point):
				return travelled - step
			for hole in layout.hatches + layout.drops:
				if hole.has_point(point):
					return travelled - step
			for hazard in Array(layout.barrels) + Array(layout.gas):
				if (hazard as Vector2).distance_to(point) < 0.5:
					return travelled - step
		travelled += step
	return depth


## What of a wall the game's camera sees: the camera's knobs' pitch and distance, its focus held by
## CAMERA_VIEW.bounds level with a point and as far south as it goes. A point of a run is seen when the
## rays to it at a sign's height (a mass's just under its cut) pass every body as high as it is drawn.
class _Eyes:
	const STEP := 0.2
	var layout: RoomLayout
	var bounds: Rect2
	var lens: Vector3
	var solids: Array[AABB] = []
	var owners: Array[int] = []

	func _init(of: RoomLayout) -> void:
		layout = of
		bounds = CAMERA_VIEW.bounds(layout.bounds())
		var pitch := deg_to_rad(Tuning.f(&"camera/pitch_deg", CAMERA_VIEW.PITCH_DEG))
		var distance := Tuning.f(&"camera/distance", CAMERA_VIEW.DISTANCE)
		lens = Vector3(0.0, sin(pitch), cos(pitch)) * distance
		for index in layout.obstacles.size():
			var rect := layout.obstacles[index]
			solids.append(AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, RoomMounts.height_of(layout, index), rect.size.y)))
			owners.append(index)

	## The parts of `runs` along `line` seen, MIN_WIDTH long or more.
	func seen(runs: Array[Vector2], line: Dictionary) -> Array[Vector2]:
		var out: Array[Vector2] = []
		var from: Vector2 = line["from"]
		var along: Vector2 = line["along"]
		var inward: Vector2 = line["inward"]
		var height := minf(RoomMounts.HANG, float(line["top"]) - 0.15)
		var source := int(line.get("source", -1))
		# The points looked at lie on a grid of the room's own (every STEP of x
		# or z from its middle), so the mirrored room looks at the same points.
		var offset := from.dot(along)
		for run in runs:
			var ts: Array[float] = [run.x]
			var k := ceili((offset + run.x) / STEP + 0.001)
			while k * STEP - offset < run.y - 0.001:
				ts.append(k * STEP - offset)
				k += 1
			ts.append(run.y)
			var start := -1.0
			var last := run.x
			for t in ts:
				var at := from + along * t + inward * 0.05
				if _sees(Vector3(at.x, height, at.y), source):
					if start < 0.0:
						start = t
					last = t
				elif start >= 0.0:
					if last - start >= RoomMounts.MIN_WIDTH:
						out.append(Vector2(start, last))
					start = -1.0
			if start >= 0.0 and last - start >= RoomMounts.MIN_WIDTH:
				out.append(Vector2(start, last))
		return out

	func _sees(point: Vector3, source: int) -> bool:
		for z: float in [point.z, bounds.end.y]:
			var focus := Vector3(clampf(point.x, bounds.position.x, bounds.end.x), 0.0, clampf(z, bounds.position.y, bounds.end.y))
			var eye := focus + lens
			for index in solids.size():
				if owners[index] == source:
					continue
				if solids[index].intersects_segment(eye, point) != null:
					return false
		return true


## How high the body `index` of `layout` is drawn - what a ray of the camera to
## a wall may hit: a column or an inner wall up to the ceiling, a mass at its
## cut, the mains low, a scaffold to its top deck, a kit to its tallest thing,
## the props to their models' heights (stacked), all as large as they are now.
static func height_of(layout: RoomLayout, index: int) -> float:
	var kind := layout.obstacle_kind(index)
	var scale := layout.obstacle_scale(index)
	if kind == PlaceKit.PILLAR or kind == CorridorTemplate.WALL:
		return RoomKit.PILLAR_HEIGHT
	if kind == PlaceKit.DUCT or kind == PlaceKit.DUCT_WALL:
		return PlaceKit.mass_height()
	if kind == PlaceKit.MAINS:
		return MAINS_TOP
	if kind == PlaceKit.SCAFFOLD:
		return RoomKit.SCAFFOLD_TOP
	var text := String(kind)
	if text.begins_with(PropScale.KIT_PREFIX):
		return _top_of(text.trim_prefix(PropScale.KIT_PREFIX)) * scale
	if text.begins_with(PropScale.THINGS_PREFIX):
		var top := 0.0
		for name in text.trim_prefix(PropScale.THINGS_PREFIX).split(","):
			if PropModels.PROPS.has(name):
				var stack: Array = PropModels.PROPS[name].get("stack", [1, 1])
				top = maxf(top, float(PropModels.PROPS[name]["height"]) * int(stack[1]))
		if top > 0.0:
			return top * scale
	return layout.obstacle_height * RoomKit.MAX_HEIGHT_SHARE * scale


## The top of kit `name`'s tallest thing (before the props' scale), cached.
static func _top_of(name: String) -> float:
	if not _tops.has(name):
		var top := 1.0
		var scene := Kit.scene_of(name)
		if scene != null:
			var kit := scene.instantiate() as Kit
			top = 0.0
			for node in kit.find_children("*", "Node3D", true, false):
				var item := node as KitItem
				if item != null:
					# A tipped thing counted standing: never lower than it is.
					top = maxf(top, item.position.y + item.size.y)
			kit.free()
		_tops[name] = top
	return _tops[name]


## How wide wall kit `name` is (its things' extent along x) at the props' scale of now (§8g.1: the knob acts
## from the next room); the extent before the scale cached, the scale read each time.
static func _width_of(name: String) -> float:
	if not _widths.has(name):
		var extent := -1.0
		var scene := Kit.scene_of(name)
		if scene != null:
			var kit := scene.instantiate() as Kit
			var low := INF
			var high := -INF
			for node in kit.find_children("*", "Node3D", true, false):
				var item := node as KitItem
				if item != null:
					low = minf(low, item.position.x - item.size.x * 0.5)
					high = maxf(high, item.position.x + item.size.x * 0.5)
			if high > low:
				extent = high - low
			kit.free()
		_widths[name] = extent
	# -1: no kit or no things - 1 m, unscaled.
	return _widths[name] * PropScale.of_kit(name) if _widths[name] >= 0.0 else 1.0


## Where the room's cold neon tubes hang (RoomMounts keeps the neon signs off them - a sign laid over a tube
## burns white): each {"at": its middle, "along_z": lying along z, "normal": the way out of its wall, "far":
## on the far wall, "shadowed": it casts shadows}. Along the far (north) wall when the room has neon; along
## the faces of the corridor's inner walls (a long corridor needs its lamps).
static func tube_places(layout: RoomLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# A mirrored room's tubes the plain one's mirrored: its shifts along x the other way (the mounts of the
	# walls mirror too).
	var flip := -1.0 if String(layout.id).ends_with("_mirrored") else 1.0
	if layout.neon:
		var half := layout.size * 0.5
		var count := maxi(roundi(layout.size.x / TUBE_EVERY), 2)
		for index in count:
			var x := -half.x + layout.size.x * (float(index) + 0.5) / count
			var at := Vector3(x, TUBE_HEIGHT, -half.y + 0.08)
			if _near_a_door(layout, x):
				# Not over a door: its sign hangs there.
				at.x += TUBE_LENGTH * 1.5 * flip
			out.append({"at": at, "along_z": false, "normal": Vector2(0.0, 1.0), "far": true, "shadowed": index < SHADOWED_TUBES})
	for obstacle in layout.obstacles.size():
		if layout.obstacle_kind(obstacle) != CorridorTemplate.WALL:
			continue
		var rect := layout.obstacles[obstacle]
		var along_z := rect.size.y >= rect.size.x
		var length := rect.size.y if along_z else rect.size.x
		if length < WALL_TUBE_MIN:
			continue
		for side: float in [-1.0, 1.0]:
			# The face on this side and the way out of it.
			var normal := Vector2(side, 0.0) if along_z else Vector2(0.0, side)
			var face := rect.get_center() + normal * (rect.size.x if along_z else rect.size.y) * 0.5
			if not layout.is_free(face + normal * 1.0, 0.3):
				continue
			var count := maxi(1, roundi(length / TUBE_EVERY))
			for i in count:
				var offset := -length * 0.5 + length * (float(i) + 0.5) / count
				offset = _clear_of_ways(layout, face, normal, offset, length, 1.0 if along_z else flip)
				if is_nan(offset):
					continue
				var tangent := Vector2(0.0, 1.0) if along_z else Vector2(1.0, 0.0)
				# Not right over the hero's way in: a glare under him.
				if (face + tangent * offset).distance_to(layout.player_spawn) < TUBE_CLEAR_OF_SPAWN:
					continue
				var at2 := face + tangent * offset + normal * 0.08
				out.append({"at": Vector3(at2.x, TUBE_HEIGHT, at2.y), "along_z": along_z, "normal": normal, "far": false, "shadowed": false})
	return out


## `offset` along the face (from its middle) moved off the ways in on it (a
## tube over a door hid its frame); NAN when no place of the face is clear.
static func _clear_of_ways(layout: RoomLayout, face: Vector2, normal: Vector2, offset: float, length: float, flip: float = 1.0) -> float:
	var tangent := Vector2(normal.y, -normal.x).abs()
	for shift: float in [0.0, 2.0, -2.0, 3.0, -3.0]:
		var at := offset + shift * flip
		if absf(at) > length * 0.5 - TUBE_LENGTH * 0.5:
			continue
		var point := face + tangent * at
		var clear := true
		for way in layout.entry_points:
			if way.distance_to(point) < Door.WIDTH * 0.75:
				clear = false
		if clear:
			return at
	return NAN


## True when a door stands within a door's width of `x` on the far wall.
static func _near_a_door(layout: RoomLayout, x: float) -> bool:
	for point in layout.doors:
		if layout.inward_normal(point).y > 0.5 and absf(point.x - x) < Door.WIDTH:
			return true
	return false


## The places in `layout` it may stand at along `mount` (a run of a north or a side wall):
## [{at: its projector's point on the floor, wall: the point of the wall behind it}], `step` apart.
static func hologram_spots(layout: RoomLayout, mount: Dictionary, holes: Array[Rect2], doors: Array[AABB], step: float = 0.25) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var side: StringName = mount.get("side", &"")
	var width: float = mount.get("width", 0.0)
	if not [RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST].has(side) or width < HOLO_WALL_RUN:
		return out
	var inward: Vector2 = mount["inward"]
	var along := Vector2(inward.y, -inward.x)
	var out_from_wall := HOLO_PROJECTOR_OUT if side == RoomMounts.NORTH else HOLO_FLOOR.x * 0.5 + HOLO_SIDE_GAP
	var half := width * 0.5 - HOLO_WALL_RUN * 0.5
	var offset := -half
	while offset <= half + 0.001:
		var wall: Vector2 = (mount["at"] as Vector2) + along * offset
		var at := wall + inward * out_from_wall
		offset += step
		# Out of the room's south third.
		if at.y > layout.size.y * 0.5 - layout.size.y / 3.0:
			continue
		var near := false
		for entry in layout.entry_points:
			near = near or entry.distance_to(wall) < HOLO_ENTRY_CLEAR + HOLO_WALL_RUN * 0.5
		if near:
			continue
		if hologram_floor_free(layout, hologram_floor(at), holes, doors):
			out.append({"at": at, "wall": wall})
	return out


## The floor under it (its slogan stands over it), its projector at `at`.
static func hologram_floor(at: Vector2) -> Rect2:
	return Rect2(at - HOLO_FLOOR * 0.5, HOLO_FLOOR)


## A doorway `box` of `layout` (PlaceKit.doorways) on the floor, HOLO_DOORWAY_CLEAR round it, and
## the floor before it HOLO_DOOR_FRONT into the room from its wall (no slogan before a door).
static func hologram_door_front(layout: RoomLayout, box: AABB) -> Rect2:
	var rect := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	var room := layout.bounds()
	var centre := rect.get_center()
	var to_wall: Array[float] = [absf(centre.y - room.position.y), absf(centre.y - room.end.y), absf(centre.x - room.position.x), absf(centre.x - room.end.x)]
	var front: Rect2
	match to_wall.find(to_wall.min()):
		0:
			front = Rect2(rect.position.x, room.position.y, rect.size.x, HOLO_DOOR_FRONT)
		1:
			front = Rect2(rect.position.x, room.end.y - HOLO_DOOR_FRONT, rect.size.x, HOLO_DOOR_FRONT)
		2:
			front = Rect2(room.position.x, rect.position.y, HOLO_DOOR_FRONT, rect.size.y)
		_:
			front = Rect2(room.end.x - HOLO_DOOR_FRONT, rect.position.y, HOLO_DOOR_FRONT, rect.size.y)
	return rect.merge(front).grow(HOLO_DOORWAY_CLEAR)


## Inside the room, on no assembly's spot (an obstacle), no doorway or the floor before it,
## hole or the shaft, no way in within HOLO_ENTRY_CLEAR.
static func hologram_floor_free(layout: RoomLayout, spot: Rect2, holes: Array[Rect2], doors: Array[AABB]) -> bool:
	if not layout.bounds().encloses(spot):
		return false
	for rect in layout.obstacles:
		if rect.intersects(spot):
			return false
	for rect in holes:
		if rect.intersects(spot):
			return false
	for box in doors:
		if hologram_door_front(layout, box).intersects(spot):
			return false
	for entry in layout.entry_points:
		if spot.grow(HOLO_ENTRY_CLEAR).has_point(entry):
			return false
	return true
