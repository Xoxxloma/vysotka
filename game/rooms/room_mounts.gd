## Task 13 (rules §8д.12, §8д.17, R-64, R-67; game-developer hangs the neon and
## the hologram, the lists are game-developer2's): the places on a room's walls
## a neon assembly or the hologram may take - the free runs of its north, east
## and west walls (no south one: the camera sees it as a curb) and of the faces
## that look into the room of its inner walls and the ducts' masses. What is
## left of a wall after its doorways, ways in, hazards on it, the shaft, the
## columns, inner walls and masses against it, and its wall kits that are no
## neon. The neon written by hand into the templates (signs, posters, the
## Housekeeper's screens, the cables) is not cut out: the neon's generator
## takes its place.
##
## Each mount (layout.mounts): "at" the middle of the run on the wall's line,
## "inward" the normal into the room, "side" &"north" / &"east" / &"west" (the
## wall it is on, as the room's walls are named), "width" the run's length,
## "top" how high its wall goes (a room's 3 m, a mass's cut), "depth" the free
## floor before it, "over" the assembly standing at it (&"" for none),
## "above" how high what stands against the wall under it is drawn (0 none:
## the neon hangs over it), "yields" the room's cold tube it takes the place
## of (an index of RoomLook.tube_places(); -1 none).
##
## R-69 (the lead on the crowded north walls of the corridors): a mount keeps
## clear of the room's cold tubes, but one of the north wall's may yield to a
## neon assembly, one a room at most - the neon's generator takes it down. So
## for each tube of the north wall a mount more, its run as it is with that
## tube gone ("yields" its index), beside the mounts clear of it.
class_name RoomMounts
extends RefCounted

const NORTH := &"north"
const EAST := &"east"
const WEST := &"west"
## A run shorter than this hangs nothing.
const MIN_WIDTH := 1.2
## Clear of a doorway and its frame, a way in, a hazard on the wall.
const DOOR_CLEAR := PlaceRooms.DOOR_HALF + 0.2
const WAY_CLEAR := 1.0
const HAZARD_CLEAR := 0.8
## A point this near a wall's line is on it; a body this near stands against it.
const ON_LINE := 0.6
const AGAINST := 0.5
## The free floor before a run is looked for this far, in a strip this wide.
const DEPTH_MAX := 4.0
const DEPTH_STRIP := 0.5
## The wall kits that are no neon: they keep their piece of the wall.
const NOT_NEON: Array[String] = ["wall_kitchen", "wall_pipes", "wall_portraits", "wall_stand", "electrical"]
## The bodies a wall is hidden behind where they stand against it.
const WALLS_OF: Array[StringName] = [RoomTemplates.PILLAR, CorridorTemplate.WALL, PlaceRooms.DUCT, PlaceRooms.DUCT_WALL]
## A sign hangs this high (NeonLook.SIGN_HEIGHT): a ray of the camera coming
## down to it is hit only by what stands higher. Anything this high against a
## wall hides it (a scaffold, a fridge on the barricade's tables).
const HANG := 2.3
const HIDES := 2.0
## Clear of a room's cold tube either side of it.
const TUBE_CLEAR := 0.3
## The mains of the technical floor lie this low (§8г.20).
const MAINS_TOP := 0.8

static var _widths: Dictionary[String, float] = {}
static var _tops: Dictionary[String, float] = {}


## The mounts of `layout` as it is now (plain or mirrored).
static func of(layout: RoomLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var eyes := _Eyes.new(layout)
	var tubes := RoomLook.tube_places(layout)
	for line in _lines(layout):
		for run in _runs(layout, line, eyes, -1):
			out.append(_mount(layout, line, run, -1))
		if line["side"] != NORTH or int(line.get("source", -1)) >= 0:
			continue
		# R-69: the run each tube of the north wall yields when it is taken down.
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


## Task 13 (§8д.10, §8г.20): each mount says what stands at its wall before it -
## "over": the assembly of layout.assemblies by a wall whose back is on the
## mount's line and overlaps it most (&"" none; the Housekeeper's corner hangs
## over the pump room); "above": how high the tallest thing against the wall
## under it is drawn (0 for none) - the neon hangs over it, not in it.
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
## tube `spare` (an index of RoomLook.tube_places(); -1 none) not cut out.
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
		{"from": Vector2(-half.x, -half.y), "along": Vector2(1.0, 0.0), "length": layout.size.x, "inward": Vector2(0.0, 1.0), "side": NORTH, "top": Arena.WALL_HEIGHT},
		{"from": Vector2(half.x, -half.y), "along": Vector2(0.0, 1.0), "length": layout.size.y, "inward": Vector2(-1.0, 0.0), "side": EAST, "top": Arena.WALL_HEIGHT},
		{"from": Vector2(-half.x, -half.y), "along": Vector2(0.0, 1.0), "length": layout.size.y, "inward": Vector2(1.0, 0.0), "side": WEST, "top": Arena.WALL_HEIGHT},
	]
	for index in layout.obstacles.size():
		var kind := layout.obstacle_kind(index)
		var rect := layout.obstacles[index]
		var top := 0.0
		if kind == PlaceRooms.DUCT or kind == PlaceRooms.DUCT_WALL:
			top = ObstacleLook.mass_height()
		elif kind == CorridorTemplate.WALL and minf(rect.size.x, rect.size.y) < ObstacleLook.ROOF_FROM:
			top = Arena.WALL_HEIGHT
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
	# The room's cold tubes (RoomLook.tube_places): a sign laid over one was
	# burnt white (game-developer's frames) - each with TUBE_CLEAR either side.
	var tubes := RoomLook.tube_places(layout)
	for index in tubes.size():
		if index == spare:
			continue
		var at: Vector3 = tubes[index]["at"]
		var on := _on_line(line, Vector2(at.x, at.z))
		if on.y <= ON_LINE:
			cuts.append(Vector2(on.x - RoomLook.TUBE_LENGTH * 0.5 - TUBE_CLEAR, on.x + RoomLook.TUBE_LENGTH * 0.5 + TUBE_CLEAR))
	# The shaft by the far wall: the lift's cable hangs in it, from the camera
	# a black line down the wall over it (game-developer's frames). A hole by a
	# wall elsewhere (the stairs' well) hides none of it: the neon hangs over
	# it, its depth (none) keeps the hologram off.
	var rects: Array[Rect2] = []
	if layout.has_shaft():
		rects.append(layout.shaft)
	for index in layout.obstacles.size():
		if index == int(line.get("source", -1)):
			continue
		# (An assembly's height is the eyes' to judge (R-64): over the pump room
		# the wall is seen, behind a barricade's wardrobe it is not; the mount
		# says how high it stands, "above".)
		var assembly := String(layout.obstacle_kind(index)).begins_with(Assemblies.PREFIX) and Assemblies.catalog().has(String(layout.obstacle_kind(index)).trim_prefix(Assemblies.PREFIX))
		if WALLS_OF.has(layout.obstacle_kind(index)) or (height_of(layout, index) >= HIDES and not assembly):
			rects.append(layout.obstacles[index])
	for rect in rects:
		var span := _span(line, rect)
		if span != Vector2.INF:
			cuts.append(span)
	return cuts


static func _is_door_way(layout: RoomLayout, at: Vector2) -> bool:
	var index := Array(layout.entry_points).find(at)
	return index >= 0 and index < layout.entry_kinds.size() and layout.entry_kinds[index] == EntryPoint.KIND_DOOR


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


## R-64: what of a wall the game's camera sees - the camera's knobs' pitch and
## distance, its focus where its bounds (Stage.camera_bounds) hold it before
## the wall: level with a point and as far south as it goes. A point of a run
## is seen when the rays from both to it, at a sign's height (a mass's just
## under its cut), pass every body as high as it is drawn.
class _Eyes:
	const STEP := 0.2
	var layout: RoomLayout
	var bounds: Rect2
	var lens: Vector3
	var solids: Array[AABB] = []
	var owners: Array[int] = []

	func _init(of: RoomLayout) -> void:
		layout = of
		bounds = Stage.camera_bounds(layout.bounds())
		var pitch := deg_to_rad(Tuning.f(&"camera/pitch_deg", CameraRig.TUNING_DEFAULTS[&"camera/pitch_deg"]))
		var distance := Tuning.f(&"camera/distance", CameraRig.TUNING_DEFAULTS[&"camera/distance"])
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
	if kind == RoomTemplates.PILLAR or kind == CorridorTemplate.WALL:
		return ObstacleLook.PILLAR_HEIGHT
	if kind == PlaceRooms.DUCT or kind == PlaceRooms.DUCT_WALL:
		return ObstacleLook.mass_height()
	if kind == PlaceRooms.MAINS:
		return MAINS_TOP
	if kind == PlaceRooms.SCAFFOLD:
		return ObstacleLook.SCAFFOLD_DECKS[ObstacleLook.SCAFFOLD_DECKS.size() - 1] + 0.9
	var text := String(kind)
	if text.begins_with(PlaceRooms.KIT_PREFIX):
		return _top_of(text.trim_prefix(PlaceRooms.KIT_PREFIX)) * scale
	if text.begins_with(ObstacleLook.THINGS_PREFIX):
		var top := 0.0
		for name in text.trim_prefix(ObstacleLook.THINGS_PREFIX).split(","):
			if ObstacleLook.PROPS.has(name):
				var stack: Array = ObstacleLook.PROPS[name].get("stack", [1, 1])
				top = maxf(top, float(ObstacleLook.PROPS[name]["height"]) * int(stack[1]))
		if top > 0.0:
			return top * scale
	return layout.obstacle_height * ObstacleLook.MAX_HEIGHT_SHARE * scale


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


## How wide wall kit `name` is (its things' extent along x), cached.
static func _width_of(name: String) -> float:
	if not _widths.has(name):
		var width := 1.0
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
				width = (high - low) * PropScale.of_kit(name)
			kit.free()
		_widths[name] = width
	return _widths[name]
