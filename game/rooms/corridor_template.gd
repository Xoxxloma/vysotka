## The long corridor with doors (rules §8 «Комнаты», task 3): a corridor
## CORRIDOR_WIDTH wide runs from the hero's way in (the near, south wall) 30 m
## north to a hall of HALL_SIZE at its end, with the lift shaft and the way out
## in the hall's far wall. The doors of the communal flats on both sides of the
## corridor and of the hall are its ways in from the world: enemies come from every side, but
## through no more than WAYS_AT_ONCE ways at once (RoomLayout.ways_at_once), so
## the corridor is no mincer. Two wardrobes pushed across it leave a narrow way
## (NARROW m); niches in its walls, the wardrobes and a column in the hall are
## the covers. Its hazards: a chute hatch in the corridor's floor, a switchboard
## on the hall's wall, a barrel in the hall.
##
## The room is a rectangle like every other: the corridor's walls are obstacles
## of the kind WALL (dressed as concrete to the ceiling), so the ways in and the
## hatch stand at their faces (RoomLayout.inward_normal knows obstacle faces).
## The ways in and the hazards are laid here, not by EntryPoints and EnvTargets.
class_name CorridorTemplate
extends RefCounted

const ID := &"corridor"
const WALL := &"wall"
const CABINET := &"cabinet"
const SIZE := Vector2(14.0, 42.0)
const CORRIDOR_WIDTH := 10.0
const HALL_SIZE := Vector2(14.0, 12.0)
const NARROW := 2.5
const WAYS_AT_ONCE := 2
## The west edge of the shaft (it touches the far wall, like every fight room's).
const SHAFT_X := 4.0
const SHAFT_SIZE := Vector2(3.0, 3.0)

## The corridor's walls from z 21 (the near wall) to z -9 (the hall), 2 m thick,
## with niches 1.2 m deep and 2 m long: the east wall has two, the west one.
const WALLS: Array[Rect2] = [
	Rect2(5.0, 9.0, 2.0, 12.0), Rect2(6.2, 7.0, 0.8, 2.0), Rect2(5.0, -3.0, 2.0, 10.0),
	Rect2(6.2, -5.0, 0.8, 2.0), Rect2(5.0, -9.0, 2.0, 4.0),
	Rect2(-7.0, 3.0, 2.0, 18.0), Rect2(-7.0, 1.0, 0.8, 2.0), Rect2(-7.0, -9.0, 2.0, 10.0),
]
## The niches (covers in the walls), x of the wall face to the niche's back.
const NICHES: Array[Rect2] = [
	Rect2(5.0, 7.0, 1.2, 2.0), Rect2(5.0, -5.0, 1.2, 2.0), Rect2(-6.2, 1.0, 1.2, 2.0),
]
## Two wardrobes across the corridor at z 4-5, NARROW m between them.
const CABINETS: Array[Rect2] = [Rect2(-5.0, 4.0, 3.5, 1.0), Rect2(1.0, 4.0, 4.0, 1.0)]
## A column in the hall: at its middle (task 27, §5: a lone one only there).
const COLUMN := Rect2(-1.0, -16.0, 2.0, 2.0)
## The middle of the hall.
const HALL_MIDDLE := Vector2(0.0, -SIZE.y * 0.5 + HALL_SIZE.y * 0.5)

const PLAYER_SPAWN := Vector2(0.0, 18.5)
## Marks for a wave that cannot come from the world (no ways in): in the hall and the corridor.
const ENEMY_SPAWNS: Array[Vector2] = [
	Vector2(-4.0, -19.0), Vector2(0.0, -11.0), Vector2(4.0, -13.0), Vector2(-3.0, -2.0), Vector2(3.0, 8.0),
]
## The way out: two door places in the hall's far wall, as every room has
## (RoomTemplates._door_places: the middle, and 3.5 m off it away from the shaft).
const DOORS: Array[Vector2] = [Vector2(0.0, -21.0), Vector2(-3.5, -21.0)]
## The ways in: doors of the flats on the corridor's faces and on the hall's side
## walls, a chute in the corridor. [point on the wall, kind].
const ENTRIES: Array = [
	[Vector2(-5.0, 15.0), EntryPoint.KIND_DOOR], [Vector2(5.0, 17.5), EntryPoint.KIND_DOOR],
	[Vector2(5.0, 11.0), EntryPoint.KIND_CHUTE], [Vector2(-5.0, -5.0), EntryPoint.KIND_DOOR],
	[Vector2(-7.0, -15.5), EntryPoint.KIND_DOOR], [Vector2(7.0, -13.0), EntryPoint.KIND_DOOR],
]
## The hazards, in the order they are kept when env/count_max is lower.
const HATCH := Rect2(3.5, -1.5, 1.5, 1.5)
const PANEL := Vector2(-7.0, -11.0)
const BARREL := Vector2(2.5, -12.0)


## The corridor; `mirrored` flips it left-right.
static func make(mirrored: bool = false) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	var obstacles: Array[Rect2] = []
	var kinds: Array[StringName] = []
	for rect in WALLS:
		obstacles.append(rect)
		kinds.append(WALL)
	for rect in CABINETS:
		obstacles.append(rect)
		kinds.append(CABINET)
	obstacles.append(COLUMN)
	kinds.append(RoomTemplates.PILLAR)
	layout.obstacles = obstacles
	layout.obstacle_kinds = kinds
	layout.player_spawn = PLAYER_SPAWN
	layout.enemy_spawns = PackedVector2Array(ENEMY_SPAWNS)
	layout.shaft = Rect2(Vector2(SHAFT_X, -SIZE.y * 0.5), SHAFT_SIZE)
	layout.doors = PackedVector2Array(DOORS)
	layout.ways_at_once = WAYS_AT_ONCE
	_lay_hazards(layout)
	layout.entry_points = PackedVector2Array()
	layout.entry_kinds = []
	for entry: Array in ENTRIES:
		layout.entry_points.append(entry[0])
		layout.entry_kinds.append(entry[1])
	if mirrored:
		_mirror(layout)
	return layout


## The niches of a layout made by make() (flipped with it): covers that are no obstacle.
static func niches(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for rect in NICHES:
		out.append(Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y) if String(layout.id).ends_with("_mirrored") else rect)
	return out


## The hatch, the switchboard and the barrel, as many as env/count_max lets
## (0: a room with none, as for every template).
static func _lay_hazards(layout: RoomLayout) -> void:
	layout.hatches = []
	layout.panels = PackedVector2Array()
	layout.pipes = PackedVector2Array()
	layout.barrels = PackedVector2Array()
	var room := roundi(EnvTargets.tuned(&"env/count_max"))
	if room >= 1:
		layout.hatches.append(HATCH)
	if room >= 2:
		layout.panels.append(PANEL)
	if room >= 3:
		layout.barrels.append(BARREL)


## RoomTemplates' mirror, and the ways in and the hazards laid here with it.
static func _mirror(layout: RoomLayout) -> void:
	RoomTemplates._mirror(layout)
	var hatches: Array[Rect2] = []
	for rect in layout.hatches:
		hatches.append(Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y))
	layout.hatches = hatches
	layout.panels = _flipped(layout.panels)
	layout.pipes = _flipped(layout.pipes)
	layout.barrels = _flipped(layout.barrels)
	layout.entry_points = _flipped(layout.entry_points)


static func _flipped(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(Vector2(-point.x, point.y))
	return out
