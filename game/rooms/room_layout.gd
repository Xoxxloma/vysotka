## Data for one room: everything is in metres on the XZ plane, centred on the origin.
## Vector2/Rect2 use x = world X and y = world Z. The player comes in from the
## south (+Z); the far wall is the north one (-Z).
class_name RoomLayout
extends Resource

## The break classes of the obstacles.
const BREAK_SMALL := &"small"
const BREAK_COVER := &"cover"
const BREAK_BEARING := &"bearing"

@export var id: StringName = &"room"
## Inner playable size: x = width (world X), y = depth (world Z).
@export var size: Vector2 = Vector2(24.0, 14.0)
## Solid blocks; `position` is the min corner.
@export var obstacles: Array[Rect2] = []
## What each obstacle is, for its look: &"junk" (the default, also for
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
## What the shaft looks like (§8яв.5): PIT_LIFT the lift's (ShaftLook), PIT_FURNACE the foundry's
## furnace pit - a yellow-black edge, molten amber below. The same body and fall either way (§8яв.6а).
const PIT_LIFT := &""
const PIT_FURNACE := &"furnace"
@export var pit_look: StringName = PIT_LIFT
## Places of the doors: points on the inner face of the far wall. A single door
## stands on the first one; two doors take the first two.
@export var doors: PackedVector2Array = PackedVector2Array()
## Rules §8б.19: where doors 1 and 2 go when the fork is spread - on the side
## walls (DoorSpread; none, one or two); RoomTemplates.make(..., spread) moves them.
@export var side_doors: PackedVector2Array = PackedVector2Array()
## The kinds of the room's hazards (the surroundings to throw enemies into, §2.16-19): the switchboards, steam
## pipes, chute hatches and barrels the layouts lay (panels, pipes, hatches, barrels), the drops' edge, the
## workshops' press, tier 4's chandeliers and fly battens. EnvTarget makes them.
const HAZARD_PANEL := &"panel"
const HAZARD_PIPE := &"pipe"
const HAZARD_HATCH := &"hatch"
const HAZARD_BARREL := &"barrel"
## The gallery's edge and its pits (RoomLayout.drops): a fall, the brute's too.
const HAZARD_EDGE := &"edge"
## §8с.5: the workshops' press (MachinePress, its own node).
const HAZARD_PRESS := &"press"
## Tier 4's machines over the floor (tier4.md §1.0), their own nodes (rooms/palace/): the chandelier's fall,
## the fly batten's.
const HAZARD_CHANDELIER := &"chandelier"
const HAZARD_BATTEN := &"batten"
## The surroundings to throw enemies into (rules §2.16-19; laid by EnvTargets). Chute hatches in the floor at a wall: like the shaft, nobody
## walks into one, routes and spawn points keep off it, and a thrown or flung
## enemy falls. Switchboards and steam pipes: points on the inner face of a wall;
## nobody walks into those either, they take a thrown or flung enemy out.
## Barrels: points on the floor out in the room; walked past, never
## in the way.
@export var hatches: Array[Rect2] = []
@export var panels: PackedVector2Array = PackedVector2Array()
@export var pipes: PackedVector2Array = PackedVector2Array()
@export var barrels: PackedVector2Array = PackedVector2Array()
## Where the room itself wants its barrels (the gas cylinders by the stoves of
## a kitchen, rules §8): EnvTargets takes them first.
@export var gas: PackedVector2Array = PackedVector2Array()
## Drops of the room itself (the gallery): the edge with no railing and
## the pits by it, the void under the façade. Like the shaft: nobody walks in,
## routes and spawn points keep off, a flung or thrown enemy falls (the brute
## too, rules §2.17), the hero on a dash or a push (§2.13). Hazards of the room
## (EnvTargets counts them).
@export var drops: Array[Rect2] = []
## Rules §8ф.2: walls for the hero alone (Layers.EDGE) - over
## the roof's gaps in the parapet (its drops): he never goes over the edge, a
## flung or thrown enemy does (§2.14).
@export var hero_walls: Array[Rect2] = []
## The rooms made as places (PlaceRooms): the yaw (degrees) each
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
## Rules §8г.4: the islands of things - each {theme: StringName (the
## PlaceRooms.ISLAND_* of what it is), members: PackedInt32Array (its
## obstacles)}; set tight, the floor between them the arena.
@export var islands: Array[Dictionary] = []
## How the `index`-th obstacle breaks (Breakables breaks it, Arena.break_obstacle takes it out of the way): BREAK_SMALL,
## BREAK_COVER, BREAK_BEARING (never: walls, columns, the stage, the landmarks).
## Not said: BREAK_BEARING. The hazards are EnvTargets, not obstacles.
@export var obstacle_breaks: Array[StringName] = []
## Kits of the room's ordinary fights (PlaceKit.add_kits' rows), not among its obstacles: the run lays them
## (PlaceKit.lay_fight_kits) but in a mini-boss's room, whose floor stays open.
var fight_kits: Array = []
## The obstacles broken in this room (Arena.break_obstacle): in nobody's way.
## Not saved: a room built again has them whole.
var broken: Array[bool] = []
## Walls that stand for a while (the boss's grate, §7а): in everybody's way
## while they are here. Not saved.
var blocks: Array[Rect2] = []
## Of `blocks`, the floor one may stand on - «Капремонт»'s cracked sections: off the nav and the ways,
## but no wall (Enemy's guard puts nobody off).
var cracks: Array[Rect2] = []
## Raised rounds one walks and fights on where no find is laid (the Conductor's podium): the middle (x, y), the
## radius (z). Not saved.
var stands: Array[Vector3] = []
## The room's own spaces past its walls' faces, seen from above as the room is (the auditorium's boxes): the outer
## rects of their walls, room XZ. The house's dark mass, the neighbours' pockets and the walls' own dressing keep
## off them (RoomLook, PlaceKit.doorways); what is in them is the room's own look's. Not saved.
var alcoves: Array[Rect2] = []
@export var floor_patches: Array[Dictionary] = []
@export var decals: Array[Dictionary] = []
@export var decor: Array[Dictionary] = []
## The neon of the far wall (RoomLook); false: the room is lit by its own story
## (its windows, its lamp, the light through its breach: PlaceLook).
@export var neon: bool = true
## The floor's tiles half as contrasted (the rooms made as places: their floor is
## the patches and the things, not the check of the tiles).
@export var calm_floor: bool = false
## What the floor and the walls are (RoomLook): SURFACE_TILES the kitchens' tiles; SURFACE_CONCRETE bare
## concrete with stains and grates (the vents' chambers); SURFACE_DUCT a duct's riveted sheet steel, so the
## ventilation's rooms never read as kitchens.
const SURFACE_TILES := &"tiles"
const SURFACE_CONCRETE := &"concrete"
const SURFACE_DUCT := &"duct"
## The workshops' factory concrete - worn, oil, shavings (T2Materials).
const SURFACE_FACTORY := &"factory"
@export var surface: StringName = SURFACE_TILES
## What the doors out look like (DoorLook): EXIT_DOOR a flat's iron leaves; EXIT_GRATE a duct's steel
## grate (§8г.20: no flat's door in the ventilation); EXIT_BLAST the shelter's blast door with the crew's
## lock (§8к.5, shut till E); EXIT_ENTRANCE the room's way in again (§8яр.1: a neighbour's room, ajar).
const EXIT_DOOR := &"door"
const EXIT_GRATE := &"grate"
const EXIT_BLAST := &"blast"
const EXIT_ENTRANCE := &"entrance"
@export var exit_look: StringName = EXIT_DOOR
## Rules §8г.20: the ventilation has no
## railings at all - not by its shaft, its holes or its ways out; its shaft is
## a hole torn in sheet steel, dark inside (ShaftLook). True elsewhere.
@export var railings: bool = true
## Rules §8д.5: the themes of the place (Kit.THEMES) its assemblies
## and neon are chosen by; empty for a room with none (the rest, the boss's).
@export var themes: Array[StringName] = []
## Rules §8д.3: the places of its assemblies the template keeps -
## {rect, size (Kit.SIZE_*), wall (the inward normal of the wall it stands
## against, ZERO in the middle)} - and what was set into them (Assemblies.dress):
## {name, variant, place, rect, theme, yaw, obstacle}.
@export var places: Array[Dictionary] = []
@export var assemblies: Array[Dictionary] = []
## Where a heap of junk of the template's (kit "junk", a cover that
## breaks) may stand - {at, yaw} - set only when the assemblies hold fewer
## than Assemblies.MIN_BREAKING of them.
@export var spare_junk: Array[Dictionary] = []
## Rules §8д.12, §8д.17: the free runs of its walls the neon and the
## hologram hang at (RoomMounts: at, inward, side, width, top, depth, over,
## yields).
@export var mounts: Array[Dictionary] = []
## The north wall's cold tube a neon assembly took the place of (an index
## of RoomMounts.tube_places(); -1 none) - the neon's generator says it, the
## room's look takes it and its light down. One a room at most.
@export var taken_tube: int = -1
## Rules §8д.12: the run's path the room is on (Tiers.PATHS; &"" outside
## a tier: the house's rules) and the seed its walls are dressed by (the LED
## boards, the posters, the overlays), both put by the run's director before the
## room is built.
@export var path: StringName = &""
@export var dress_seed: int = 0
## What each way in is (entry_kinds): a flat's door, a vent grate, a chute hatch, the front door, a breach;
## EntryPoint draws them, the layouts lay them.
const ENTRY_DOOR := &"door"
const ENTRY_VENT := &"vent"
const ENTRY_CHUTE := &"chute"
const ENTRY_FRONT := &"front"
## ENTRY_BREACH: a breach in the wall into the room next door (the kitchen's): a hole with broken edges and rubble at its
## foot, the dark of the next room in it.
const ENTRY_BREACH := &"breach"
## Sizes of the openings (width, height) and how high each sits.
const ENTRY_SIZES: Dictionary[StringName, Vector2] = {
	ENTRY_DOOR: Vector2(1.1, 2.1),
	ENTRY_FRONT: Vector2(1.3, 2.2),
	ENTRY_VENT: Vector2(0.8, 0.5),
	ENTRY_CHUTE: Vector2(0.7, 0.7),
	ENTRY_BREACH: Vector2(2.6, 2.7),
}
## The ways in from the world (rules §8, A4; laid by EntryPoints): points on the
## inner face of a wall, and what each is (ENTRY_*).
@export var entry_points: PackedVector2Array = PackedVector2Array()
@export var entry_kinds: Array[StringName] = []
## The room's own door for its ways in (ENTRY_DOOR), before its tier's (TierDress.way_door): its model ("" none), its
## size. Not saved.
var way_in_door: String = ""
var way_in_size := Vector3.ZERO
## No more ways in than this are used at once by a wave (the corridor: 2); 0: any.
@export var ways_at_once: int = 0
## Rules §8с.5: the machines of a tier 2 room (Workshops) - its belts,
## {rect, along (a unit along x or z)}, and its presses' plates. Floor that is
## walked (the routes cross them), but no free point (on_machine).
@export var belts: Array[Dictionary] = []
@export var presses: Array[Rect2] = []
## Rules §8с.4, §8с.12: tier 2's look - the floor's colour times this (the
## workshops' concrete, another shade of the floors there are) and the haze of
## its halls (0: none; 1: RoomLook.HAZE_DENSITY over the fog).
@export var floor_tint: Color = Color.WHITE
@export var haze: float = 0.0
## Rules §8т.2: where the room's fused stand (Workshops.fused_spots):
## by its machines, on free floor; RunDirector puts them there for its fight.
@export var fused_spots: PackedVector2Array = PackedVector2Array()
## The things of the room that are nodes of their own, by kind (RoomThings: a kind's script): kind -> its entries,
## each what its thing's RoomThing.lay() reads, in the room's own coordinates (mirrored with it). A new kind of thing
## is a row of RoomThings and its entries here, not a field of this model.
@export var things: Dictionary[StringName, Array] = {}
## The dress of the place's tier (TierDress): its script by path (TierDef.dress of the tier the place is of); "" the
## house's own, tier 1's. The rooms' registry sets it, TierDress.of() reads it.
@export var dress: String = ""
## The room's own look over the place's (RoomLook): its script by path; "" none. Set by the rooms' registry.
@export var look: String = ""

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


## True when `point` (`radius` round it) is on a stand.
func on_stand(point: Vector2, radius: float = 0.0) -> bool:
	return stands.any(func(stand: Vector3) -> bool: return point.distance_to(Vector2(stand.x, stand.y)) < stand.z + radius)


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


## Lays a thing of `kind` (RoomThings) with its `entry`, after the ones of its kind laid before.
func add_thing(kind: StringName, entry: Dictionary) -> void:
	if not things.has(kind):
		things[kind] = []
	things[kind].append(entry)


## True when `point` lies on a cracked section (cracks).
func on_crack(point: Vector2) -> bool:
	for crack in cracks:
		if crack.has_point(point):
			return true
	return false


## True when a circle of `radius` at `point` is inside the room and clear of every obstacle not broken,
## the shaft, the blocks, the chute hatches and the drops.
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


## is_free at every point of the segment from `a` to `b`, `step` apart: what the segment's box does not touch is
## looked at once, not at each point (a crowd's routes ask thousands of points a second).
func is_free_line(a: Vector2, b: Vector2, radius: float, step: float) -> bool:
	var inside := bounds().grow(-radius)
	if not inside.has_point(a) or not inside.has_point(b):
		return false
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(0.001)
	var near: Array[Rect2] = []
	for index in obstacles.size():
		var grown := obstacles[index].grow(radius)
		if grown.intersects(box, true) and not is_broken(index):
			near.append(grown)
	var others: Array[Rect2] = blocks + hatches + drops
	if has_shaft():
		others.append(shaft)
	for rect in others:
		var grown := rect.grow(radius)
		if grown.intersects(box, true):
			near.append(grown)
	if near.is_empty():
		return true
	var steps := maxi(ceili(a.distance_to(b) / step), 1)
	for i in steps + 1:
		var point := a.lerp(b, float(i) / float(steps))
		for rect in near:
			if rect.has_point(point):
				return false
	return true
