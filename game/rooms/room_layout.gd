## Data for one room: everything is in metres on the XZ plane, centred on the origin.
## Vector2/Rect2 use x = world X and y = world Z. The player comes in from the
## south (+Z); the far wall is the north one (-Z).
class_name RoomLayout
extends Resource

## The break classes of the obstacles (task 5 §3, agreed with game-developer).
const BREAK_SMALL := &"small"
const BREAK_COVER := &"cover"
const BREAK_BEARING := &"bearing"

@export var id: StringName = &"room"
## Inner playable size: x = width (world X), y = depth (world Z).
@export var size: Vector2 = Vector2(24.0, 14.0)
## Solid blocks; `position` is the min corner.
@export var obstacles: Array[Rect2] = []
## What each obstacle is, for its look (task 3): &"junk" (the default, also for
## an obstacle past the end of this list), &"pillar" (a thick column of the
## walls' concrete), &"table" (a row of kitchen tables and stoves). The body is
## the same whatever it is.
@export var obstacle_kinds: Array[StringName] = []
@export var obstacle_height: float = 2.2
@export var player_spawn: Vector2 = Vector2(0.0, 4.5)
@export var enemy_spawns: PackedVector2Array = PackedVector2Array()
## The open lift shaft. No area: the room has none. Nobody walks into it: for
## routes and spawn points it is an obstacle.
@export var shaft: Rect2 = Rect2()
## Rules §8яв.5 (task 24): what the shaft looks like - PIT_LIFT the lift's
## (ShaftLook), PIT_FURNACE the foundry's furnace pit: a yellow-black edge, the
## molten metal's amber below. The same body and fall either way (§8яв.6а).
const PIT_LIFT := &""
const PIT_FURNACE := &"furnace"
@export var pit_look: StringName = PIT_LIFT
## Places of the doors: points on the inner face of the far wall. A single door
## stands on the first one; two doors take the first two.
@export var doors: PackedVector2Array = PackedVector2Array()
## Rules §8б.19 (47.4): where doors 1 and 2 go when the fork is spread - on the side
## walls (DoorSpread; none, one or two); RoomTemplates.make(..., spread) moves them.
@export var side_doors: PackedVector2Array = PackedVector2Array()
## The surroundings to throw enemies into (task 2, A2.2; rules §2.16-19; laid
## by EnvTargets). Chute hatches in the floor at a wall: like the shaft, nobody
## walks into one, routes and spawn points keep off it, and a thrown or flung
## enemy falls. Switchboards and steam pipes: points on the inner face of a wall;
## nobody walks into those either, they take a thrown or flung enemy out.
## Barrels (task 3): points on the floor out in the room; walked past, never
## in the way.
@export var hatches: Array[Rect2] = []
@export var panels: PackedVector2Array = PackedVector2Array()
@export var pipes: PackedVector2Array = PackedVector2Array()
@export var barrels: PackedVector2Array = PackedVector2Array()
## Where the room itself wants its barrels (the gas cylinders by the stoves of
## a kitchen, rules §8): EnvTargets takes them first.
@export var gas: PackedVector2Array = PackedVector2Array()
## Drops of the room itself (task 3, the gallery): the edge with no railing and
## the pits by it, the void under the façade. Like the shaft: nobody walks in,
## routes and spawn points keep off, a flung or thrown enemy falls (the brute
## too, rules §2.17), the hero on a dash or a push (§2.13). Hazards of the room
## (EnvTargets counts them).
@export var drops: Array[Rect2] = []
## Rules §8ф.2 (task 21, idea 6): walls for the hero alone (Layers.EDGE) - over
## the roof's gaps in the parapet (its drops): he never goes over the edge, a
## flung or thrown enemy does (§2.14).
@export var hero_walls: Array[Rect2] = []
## Task 4, the rooms made as places (PlaceRooms): the yaw (degrees) each
## obstacle's things are turned by (0 past the end of the list); patches of
## other floor coverings, {rect, surface: "parquet" | "linoleum" | "concrete"};
## decals on the floor, {at, size, kind: "puddle" | "debris", yaw}; things with
## no body, {kind: "model" (model, at, yaw, height) | "windows" (wall, from,
## to, count) | "railing" (y, from, to) | "fallen_edge" (y, from, to, edge)}. Only
## the look reads them.
@export var obstacle_yaws: Array[float] = []
## Rules §8г.1: how much each obstacle's prop grew (PropScale.grow), its rect
## already grown; 1 past the end of the list.
@export var obstacle_scales: Array[float] = []
## Rules §8г.4 (task 12): the islands of things - each {theme: StringName (the
## PlaceRooms.ISLAND_* of what it is), members: PackedInt32Array (its
## obstacles)}; set tight, the floor between them the arena.
@export var islands: Array[Dictionary] = []
## Task 5 §3: how the `index`-th obstacle breaks (game-developer's Breakables
## breaks it, Arena.break_obstacle takes it out of the way): BREAK_SMALL,
## BREAK_COVER, BREAK_BEARING (never: walls, columns, the stage, the landmarks).
## Not said: BREAK_BEARING. The hazards are EnvTargets, not obstacles.
@export var obstacle_breaks: Array[StringName] = []
## The obstacles broken in this room (Arena.break_obstacle): in nobody's way.
## Not saved: a room built again has them whole.
var broken: Array[bool] = []
## Walls that stand for a while (the boss's grate, §7а): in everybody's way
## while they are here. Not saved.
var blocks: Array[Rect2] = []
## Task 33.11c: of `blocks`, the floor one may stand on - «Капремонт»'s cracked
## sections: off the nav and the ways, but no wall (Enemy's guard puts nobody off).
var cracks: Array[Rect2] = []
@export var floor_patches: Array[Dictionary] = []
@export var decals: Array[Dictionary] = []
@export var decor: Array[Dictionary] = []
## The neon of the far wall (RoomLook); false: the room is lit by its own story
## (its windows, its lamp, the light through its breach: PlaceLook).
@export var neon: bool = true
## The floor's tiles half as contrasted (the rooms made as places: their floor is
## the patches and the things, not the check of the tiles; the critic after 6120618).
@export var calm_floor: bool = false
## What the floor and the walls are (RoomLook): SURFACE_TILES the kitchens'
## tiles; SURFACE_CONCRETE bare concrete with stains and grates (the vents'
## chambers); SURFACE_DUCT a duct's riveted sheet steel, floor and walls (the
## author, the polish backlog: the ventilation's rooms read as kitchens).
const SURFACE_TILES := &"tiles"
const SURFACE_CONCRETE := &"concrete"
const SURFACE_DUCT := &"duct"
## Task 27, §4: the workshops' factory concrete - worn, oil, shavings (T2Materials).
const SURFACE_FACTORY := &"factory"
@export var surface: StringName = SURFACE_TILES
## What the doors out look like (DoorLook): EXIT_DOOR a flat's iron leaves;
## EXIT_GRATE a duct's steel grate (rules §8г.20: the ventilation's places, no
## flat's door can be there); EXIT_BLAST the shelter's blast door with the
## crew's lock (rules §8к.5, task 16: door_blast, shut till E); EXIT_ENTRANCE
## the room's way in again (§8яр.1, task 39.5: a neighbour's room - its leaf
## ajar as it opens, no dark).
const EXIT_DOOR := &"door"
const EXIT_GRATE := &"grate"
const EXIT_BLAST := &"blast"
const EXIT_ENTRANCE := &"entrance"
@export var exit_look: StringName = EXIT_DOOR
## Rules §8г.20 (the author after task 12's playtest): the ventilation has no
## railings at all - not by its shaft, its holes or its ways out; its shaft is
## a hole torn in sheet steel, dark inside (ShaftLook). True elsewhere.
@export var railings: bool = true
## Task 13 (§8д.5): the themes of the place (Assemblies.THEMES) its assemblies
## and neon are chosen by; empty for a room with none (the rest, the boss's).
@export var themes: Array[StringName] = []
## Task 13 (§8д.3, R-68): the places of its assemblies the template keeps -
## {rect, size (Kit.SIZE_*), wall (the inward normal of the wall it stands
## against, ZERO in the middle)} - and what was set into them (Assemblies.dress):
## {name, variant, place, rect, theme, yaw, obstacle}.
@export var places: Array[Dictionary] = []
@export var assemblies: Array[Dictionary] = []
## R-75: where a heap of junk of the template's (kit "junk", a cover that
## breaks) may stand - {at, yaw} - set only when the assemblies hold fewer
## than Assemblies.MIN_BREAKING of them.
@export var spare_junk: Array[Dictionary] = []
## Task 13 (§8д.12, §8д.17): the free runs of its walls the neon and the
## hologram hang at (RoomMounts: at, inward, side, width, top, depth, over,
## yields).
@export var mounts: Array[Dictionary] = []
## R-69: the north wall's cold tube a neon assembly took the place of (an index
## of RoomLook.tube_places(); -1 none) - the neon's generator says it, the
## room's look takes it and its light down. One a room at most.
@export var taken_tube: int = -1
## Task 13 (§8д.12): the run's path the room is on (TierPlan.PATHS; &"" outside
## a tier: the house's rules) and the seed its walls are dressed by (the LED
## boards, the posters, the overlays), both put by the run's director before the
## room is built.
@export var path: StringName = &""
@export var dress_seed: int = 0
## The ways in from the world (rules §8, A4; laid by EntryPoints): points on the
## inner face of a wall, and what each is (EntryPoint.KIND_*).
@export var entry_points: PackedVector2Array = PackedVector2Array()
@export var entry_kinds: Array[StringName] = []
## No more ways in than this are used at once by a wave (the corridor: 2); 0: any.
@export var ways_at_once: int = 0
## Rules §8с.5 (task 21): the machines of a tier 2 room (Workshops) - its belts,
## {rect, along (a unit along x or z)}, and its presses' plates. Floor that is
## walked (the routes cross them), but no free point (on_machine).
@export var belts: Array[Dictionary] = []
@export var presses: Array[Rect2] = []
## Rules §8с.4, §8с.12: tier 2's look - the floor's colour times this (the
## workshops' concrete, another shade of the floors there are) and the haze of
## its halls (0: none; 1: RoomLook.HAZE_DENSITY over the fog).
@export var floor_tint: Color = Color.WHITE
@export var haze: float = 0.0
## Rules §8т.2 (task 21): where the room's fused stand (Workshops.fused_spots):
## by its machines, on free floor; RunDirector puts them there for its fight.
@export var fused_spots: PackedVector2Array = PackedVector2Array()

## A point this close to an edge of the room counts as lying on that wall.
const EDGE_EPS := 0.01


func bounds() -> Rect2:
	return Rect2(-size * 0.5, size)


## Rules §8с.12: `point` (`radius` round it) is on a belt or a press's plate -
## no free point for what lies in a room (upgrades, an elite's container, a
## choice's things) nor for an enemy to come in at.
func on_machine(point: Vector2, radius: float = 0.0) -> bool:
	for belt: Dictionary in belts:
		if (belt["rect"] as Rect2).grow(radius).has_point(point):
			return true
	for press in presses:
		if press.grow(radius).has_point(point):
			return true
	return false


## Unit vector from the wall under `point` into the room; zero when `point` is
## not on the edge of the room.
func inward_normal(point: Vector2) -> Vector2:
	var half := size * 0.5
	if absf(absf(point.y) - half.y) <= EDGE_EPS and absf(point.x) <= half.x + EDGE_EPS:
		return Vector2(0.0, -signf(point.y))
	if absf(absf(point.x) - half.x) <= EDGE_EPS and absf(point.y) <= half.y + EDGE_EPS:
		return Vector2(-signf(point.x), 0.0)
	# The face of an obstacle that is a wall inside the room (the corridor's): out of it.
	for rect in obstacles:
		if not rect.grow(EDGE_EPS).has_point(point):
			continue
		if absf(point.x - rect.position.x) <= EDGE_EPS and point.y > rect.position.y and point.y < rect.end.y:
			return Vector2(-1.0, 0.0)
		if absf(point.x - rect.end.x) <= EDGE_EPS and point.y > rect.position.y and point.y < rect.end.y:
			return Vector2(1.0, 0.0)
		if absf(point.y - rect.position.y) <= EDGE_EPS and point.x > rect.position.x and point.x < rect.end.x:
			return Vector2(0.0, -1.0)
		if absf(point.y - rect.end.y) <= EDGE_EPS and point.x > rect.position.x and point.x < rect.end.x:
			return Vector2(0.0, 1.0)
	return Vector2.ZERO


## What the `index`-th obstacle is (obstacle_kinds), &"junk" when not said.
func obstacle_kind(index: int) -> StringName:
	return obstacle_kinds[index] if index < obstacle_kinds.size() else &"junk"


## How the `index`-th obstacle breaks (obstacle_breaks); BREAK_BEARING when not said.
func obstacle_break(index: int) -> StringName:
	if index < obstacle_breaks.size() and obstacle_breaks[index] != &"":
		return obstacle_breaks[index]
	return BREAK_BEARING


func is_broken(index: int) -> bool:
	return index >= 0 and index < broken.size() and broken[index]


## Marks the `index`-th obstacle broken (Arena.break_obstacle).
func set_broken(index: int) -> void:
	if index < 0 or index >= obstacles.size():
		return
	if broken.size() < obstacles.size():
		broken.resize(obstacles.size())
	broken[index] = true


## The yaw (degrees) the `index`-th obstacle's things are turned by; 0 when not said.
func obstacle_yaw(index: int) -> float:
	return obstacle_yaws[index] if index < obstacle_yaws.size() else 0.0


## Rules §8г.4: what the `index`-th island covers - the rects of its things together.
func island_rect(index: int) -> Rect2:
	var members: PackedInt32Array = islands[index]["members"]
	if members.is_empty():
		return Rect2()
	var rect := obstacles[members[0]]
	for member in members:
		rect = rect.merge(obstacles[member])
	return rect


## The island the `obstacle`-th obstacle is of; -1 for none.
func island_of(obstacle: int) -> int:
	for index in islands.size():
		if (islands[index]["members"] as PackedInt32Array).has(obstacle):
			return index
	return -1


## Rules §8г.1: how much the `index`-th obstacle's prop grew (PropScale.grow); 1 when not said.
func obstacle_scale(index: int) -> float:
	return obstacle_scales[index] if index < obstacle_scales.size() else 1.0


func has_shaft() -> bool:
	return shaft.has_area()


## True when a circle of `radius` at `point` is inside the room and clear of
## every obstacle, of the shaft and of the chute hatches.
## Task 33.11c: `point` on a cracked section (cracks).
func on_crack(point: Vector2) -> bool:
	for crack in cracks:
		if crack.has_point(point):
			return true
	return false


func is_free(point: Vector2, radius: float) -> bool:
	if not bounds().grow(-radius).has_point(point):
		return false
	for index in obstacles.size():
		if obstacles[index].grow(radius).has_point(point) and not is_broken(index):
			return false
	if has_shaft() and shaft.grow(radius).has_point(point):
		return false
	for block in blocks:
		if block.grow(radius).has_point(point):
			return false
	for hatch in hatches:
		if hatch.grow(radius).has_point(point):
			return false
	for drop in drops:
		if drop.grow(radius).has_point(point):
			return false
	return true
