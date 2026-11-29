## Turns the map of a level into an ordinary RoomLayout: one rectangle, every
## wall an obstacle, so Arena, RoomNav and the camera need nothing new.
## Pure data: no nodes, no randomness.
##
## Symbols, one per 2 x 2 m tile:
##   #  wall                     .  floor
##   +  doorway (floor between two places)
##   o  pillar or crate (an obstacle inside a place)
##   S  where the player starts  F  where he lands after a fall from above
##   e  enemy post               p  floor under a loudspeaker (on the wall to the north, west or east)
##   L  lift cabin (two tiles, open to one side)
##   X  weak slab (the hole)
##   digit or capital letter other than S F L X: the label of the place
##
## A place is a connected patch of floor bounded by walls and doorways. A labelled
## place is a room: it has a title, a group and a rectangle that wakes the group.
## An unlabelled place is a corridor: nobody stands in it.
class_name LevelBuilder
extends RefCounted

const TILE := 2.0
## Above the height attacks are cast at, so walls stop bullets.
const WALL_HEIGHT := 1.4
## Drawn lower: a wall across the view hides the floor behind it from the tilted camera.
const WALL_VISUAL_HEIGHT := 1.0

const WALL := "#"
const FLOOR := "."
const DOOR := "+"
const PROP := "o"
const START := "S"
const FALL := "F"
const POST := "e"
const SPEAKER := "p"
const CABIN := "L"
const SLAB := "X"
const MARKERS := "SFLX"

const NORTH := Vector2i(0, -1)
const SOUTH := Vector2i(0, 1)
const WEST := Vector2i(-1, 0)
const EAST := Vector2i(1, 0)
const SIDES: Array[Vector2i] = [NORTH, WEST, EAST, SOUTH]


## Everything found on the map, before it becomes a layout.
class Scan:
	extends RefCounted
	var cols: int = 0
	var rows: int = 0
	## Index of the place every tile belongs to, -1 for walls, doorways and the cabin.
	var region_of: PackedInt32Array = PackedInt32Array()
	## Tiles of every place.
	var regions: Array[Array] = []
	## Label of every place, "" for a corridor.
	var labels: PackedStringArray = PackedStringArray()
	var problems: PackedStringArray = PackedStringArray()


## What is wrong with the level, one line per problem. Empty: the level can be built.
static func check(def: LevelDef) -> PackedStringArray:
	var scan := _scan(def)
	if scan.problems.is_empty():
		_assemble(def, scan)
	return scan.problems


## The layout of a level. A level with problems is still built as far as it goes,
## and every problem is reported as an error.
static func build(def: LevelDef) -> RoomLayout:
	var scan := _scan(def)
	var layout := _assemble(def, scan)
	for problem in scan.problems:
		push_error("level `%s`: %s" % [def.id, problem])
	return layout


static func is_label(symbol: String) -> bool:
	if symbol.length() != 1 or MARKERS.contains(symbol):
		return false
	return (symbol >= "0" and symbol <= "9") or (symbol >= "A" and symbol <= "Z")


## Centre of tile (column, row) in layout coordinates.
static func tile_centre(def: LevelDef, tile: Vector2i) -> Vector2:
	var size := Vector2(def.rows[0].length(), def.rows.size()) * TILE
	return -size * 0.5 + (Vector2(tile) + Vector2(0.5, 0.5)) * TILE


static func _scan(def: LevelDef) -> Scan:
	var scan := Scan.new()
	scan.rows = def.rows.size()
	if scan.rows == 0:
		scan.problems.append("the map is empty")
		return scan
	scan.cols = def.rows[0].length()
	for row in scan.rows:
		if def.rows[row].length() != scan.cols:
			scan.problems.append("row %d is %d tiles long, the first row is %d" % [
				row, def.rows[row].length(), scan.cols,
			])
	if not scan.problems.is_empty():
		return scan
	scan.region_of.resize(scan.cols * scan.rows)
	scan.region_of.fill(-1)
	for row in scan.rows:
		for col in scan.cols:
			var tile := Vector2i(col, row)
			if not _is_place_floor(_at(def, tile)) or scan.region_of[_tile_index(scan, tile)] != -1:
				continue
			_flood(def, scan, tile)
	return scan


## Marks the place that contains `from` and reads its label.
static func _flood(def: LevelDef, scan: Scan, from: Vector2i) -> void:
	var region := scan.regions.size()
	var tiles: Array[Vector2i] = []
	var label := ""
	var stack: Array[Vector2i] = [from]
	scan.region_of[_tile_index(scan, from)] = region
	while not stack.is_empty():
		var tile: Vector2i = stack.pop_back()
		tiles.append(tile)
		var symbol := _at(def, tile)
		if is_label(symbol):
			if label != "" and label != symbol:
				scan.problems.append("one place carries two labels, `%s` and `%s`" % [label, symbol])
			label = symbol
		for side in SIDES:
			var next := tile + side
			if not _is_place_floor(_at(def, next)) or scan.region_of[_tile_index(scan, next)] != -1:
				continue
			scan.region_of[_tile_index(scan, next)] = region
			stack.append(next)
	scan.regions.append(tiles)
	scan.labels.append(label)


static func _assemble(def: LevelDef, scan: Scan) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = def.id
	layout.obstacle_height = WALL_HEIGHT
	layout.obstacle_visual_height = WALL_VISUAL_HEIGHT
	if scan.cols == 0 or scan.regions.is_empty():
		return layout
	layout.size = Vector2(scan.cols, scan.rows) * TILE
	_add_obstacles(def, scan, layout, WALL, RoomLayout.KIND_WALL)
	_add_obstacles(def, scan, layout, PROP, RoomLayout.KIND_PROP)
	_add_halls(def, scan, layout)
	_add_marks(def, scan, layout)
	_add_lift(def, scan, layout)
	layout.build_index()
	return layout


## Merges the tiles of one solid symbol into as few rectangles as a simple sweep gives.
static func _add_obstacles(def: LevelDef, scan: Scan, layout: RoomLayout, symbol: String, kind: int) -> void:
	var used := PackedByteArray()
	used.resize(scan.cols * scan.rows)
	for row in scan.rows:
		for col in scan.cols:
			if def.rows[row][col] != symbol or used[row * scan.cols + col] == 1:
				continue
			var width := 1
			while col + width < scan.cols and def.rows[row][col + width] == symbol \
					and used[row * scan.cols + col + width] == 0:
				width += 1
			var height := 1
			while row + height < scan.rows and _row_is(def, used, scan.cols, row + height, col, width, symbol):
				height += 1
			for y in range(row, row + height):
				for x in range(col, col + width):
					used[y * scan.cols + x] = 1
			var corner := tile_centre(def, Vector2i(col, row)) - Vector2(TILE, TILE) * 0.5
			layout.obstacles.append(Rect2(corner, Vector2(width, height) * TILE))
			layout.obstacle_kinds.append(kind)


static func _row_is(
	def: LevelDef, used: PackedByteArray, cols: int, row: int, col: int, width: int, symbol: String
) -> bool:
	for x in range(col, col + width):
		if def.rows[row][x] != symbol or used[row * cols + x] == 1:
			return false
	return true


## One hall per place of the level, in the order the level lists them.
static func _add_halls(def: LevelDef, scan: Scan, layout: RoomLayout) -> void:
	for region in scan.regions.size():
		var label := scan.labels[region]
		if label != "" and not def.places.has(label):
			scan.problems.append("the map has a place `%s` the level does not describe" % label)
		if label == "":
			for tile: Vector2i in scan.regions[region]:
				if _at(def, tile) == POST:
					scan.problems.append("an enemy post at %s stands in a corridor" % tile)
	for label in def.places:
		var place := def.places[label]
		var hall := RoomHall.new()
		hall.template_id = StringName(label)
		hall.title = place.title
		hall.kind = place.kind
		layout.halls.append(hall)
		var region := scan.labels.find(label)
		if region < 0:
			scan.problems.append("the level describes a place `%s` the map does not have" % label)
			continue
		if scan.labels.count(label) > 1:
			scan.problems.append("label `%s` stands in more than one place" % label)
		var tiles: Array = scan.regions[region].duplicate()
		# Reading order: the group of a place is listed post by post, left to right, top row first.
		tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.y < b.y or (a.y == b.y and a.x < b.x))
		var from: Vector2i = tiles[0]
		var to: Vector2i = tiles[0]
		for tile: Vector2i in tiles:
			from = from.min(tile)
			to = to.max(tile)
			if _at(def, tile) == POST:
				hall.enemy_spawns.append(tile_centre(def, tile))
				layout.enemy_spawns.append(tile_centre(def, tile))
		# The rectangle wakes the group, so nothing of another place may lie inside it.
		for row in range(from.y, to.y + 1):
			for col in range(from.x, to.x + 1):
				var tile := Vector2i(col, row)
				var symbol := _at(def, tile)
				if symbol != WALL and symbol != PROP and scan.region_of[_tile_index(scan, tile)] != region:
					scan.problems.append("place `%s` is not a rectangle: tile %s is not its own" % [label, tile])
		var corner := tile_centre(def, from) - Vector2(TILE, TILE) * 0.5
		hall.rect = Rect2(corner, Vector2(to - from + Vector2i.ONE) * TILE)
		if not place.group.is_empty() and hall.enemy_spawns.is_empty():
			scan.problems.append("place `%s` has a group and no enemy post" % label)


## The start, the landing place, the loudspeakers and the weak slab.
static func _add_marks(def: LevelDef, scan: Scan, layout: RoomLayout) -> void:
	var starts := 0
	var falls := 0
	for row in scan.rows:
		for col in scan.cols:
			var tile := Vector2i(col, row)
			match _at(def, tile):
				START:
					starts += 1
					layout.player_spawn = tile_centre(def, tile)
				FALL:
					falls += 1
					layout.hot_spawn = tile_centre(def, tile)
					var label := scan.labels[scan.region_of[_tile_index(scan, tile)]]
					layout.hot_hall = def.places.keys().find(label)
					if layout.hot_hall < 0 or def.places[label].group.is_empty():
						scan.problems.append("the landing place must lie in a place with a group")
				SPEAKER:
					_add_speaker(def, scan, layout, tile)
				SLAB:
					var spot := ExitSpot.new()
					spot.kind = ExitSpot.HOLE
					spot.position = tile_centre(def, tile)
					layout.exits.append(spot)
	if starts != 1:
		scan.problems.append("the map needs exactly one start, it has %d" % starts)
	if falls > 1:
		scan.problems.append("the map has %d landing places, one at most" % falls)


## The loudspeaker hangs on the wall next to its tile. Never on the wall to the
## south: that one stands between the loudspeaker and the camera.
static func _add_speaker(def: LevelDef, scan: Scan, layout: RoomLayout, tile: Vector2i) -> void:
	for side: Vector2i in [NORTH, WEST, EAST]:
		if _is_solid(_at(def, tile + side)):
			layout.speakers.append(tile_centre(def, tile) + Vector2(side) * TILE * 0.5)
			layout.speaker_normals.append(-Vector2(side))
			return
	scan.problems.append("the loudspeaker at %s has no wall to the north, west or east" % tile)


## The cabin is two tiles side by side, walled in on every side but one.
static func _add_lift(def: LevelDef, scan: Scan, layout: RoomLayout) -> void:
	var cabin: Array[Vector2i] = []
	for row in scan.rows:
		for col in scan.cols:
			if def.rows[row][col] == CABIN:
				cabin.append(Vector2i(col, row))
	if cabin.is_empty():
		return
	if cabin.size() != 2 or (cabin[1] - cabin[0]).abs() not in [Vector2i(1, 0), Vector2i(0, 1)]:
		scan.problems.append("the lift cabin must be two tiles side by side")
		return
	var along := cabin[1] - cabin[0]
	var open: Array[Vector2i] = []
	for side in SIDES:
		if side == along or side == -along:
			if not _is_solid(_at(def, cabin[0] - along)) or not _is_solid(_at(def, cabin[1] + along)):
				scan.problems.append("the ends of the lift cabin must be walls")
			continue
		var first := _at(def, cabin[0] + side)
		var second := _at(def, cabin[1] + side)
		if _is_place_floor(first) and _is_place_floor(second):
			open.append(side)
		elif not _is_solid(first) or not _is_solid(second):
			scan.problems.append("a side of the lift cabin is half wall, half floor")
	if open.size() != 1:
		scan.problems.append("the lift cabin must be open to exactly one side, it is open to %d" % open.size())
		return
	if open[0] == NORTH:
		scan.problems.append("the lift doors face north: the cabin would hide them from the camera")
	var spot := ExitSpot.new()
	spot.kind = ExitSpot.LIFT
	spot.facing = Vector2(open[0])
	spot.position = (tile_centre(def, cabin[0]) + tile_centre(def, cabin[1])) * 0.5 + spot.facing * TILE * 0.5
	layout.exits.append(spot)


## The symbol at a tile; everything outside the map is wall.
static func _at(def: LevelDef, tile: Vector2i) -> String:
	if tile.y < 0 or tile.y >= def.rows.size() or tile.x < 0 or tile.x >= def.rows[tile.y].length():
		return WALL
	return def.rows[tile.y][tile.x]


static func _is_solid(symbol: String) -> bool:
	return symbol == WALL or symbol == PROP


## Floor that belongs to a place: not a wall, a doorway or the lift cabin.
static func _is_place_floor(symbol: String) -> bool:
	return symbol != WALL and symbol != PROP and symbol != DOOR and symbol != CABIN


static func _tile_index(scan: Scan, tile: Vector2i) -> int:
	return tile.y * scan.cols + tile.x
