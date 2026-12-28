## The frame of a room's arena (§1.1 sublayers: the kit): its metrics, its layout, its routes, its
## geometry holder and what the game asks of the room built - open floor, pits, the shaft, spawns, a thing
## broken. Arena (the assembler) builds the room on it; the room's things are given this frame.
class_name ArenaFrame
extends Node3D

const WALL_HEIGHT := 3.0
const WALL_THICKNESS := 1.0
## The wall nearest to the camera is a low curb so it never hides the action.
const NEAR_WALL_VISUAL_HEIGHT := 0.3
const FLOOR_THICKNESS := 1.0
## §2.13: a point is open floor while the hero's middle is this far off every body of the room: his body's
## radius (Player.BODY_RADIUS) and a hair, so his body is in none of them.
const OPEN_FLOOR_MARGIN := 0.42
## Off the room's walls less: he stands against one (his body's radius, a hair
## of the physics' give) - past its line he is in it (the gallery's -8.2).
const OPEN_WALL_MARGIN := 0.38
## The camera's room reaches this far past a near wall with a drop along it.
const NEAR_DROP_VIEW := 3.0
const COLOR_RAIL_WHITE := Color(0.95, 0.95, 0.95)
const COLOR_RAIL_BLACK := Color(0.03, 0.03, 0.03)
## The edge of the shaft: the length of one stripe (Arena's rail, EnvTargets' frames).
const RAIL_STRIPE := 0.5
## The chute hatches' nodes under the geometry, by their index in RoomLayout.hatches (EnvTargets builds them, the
## look dresses them).
const HATCH_NAME := "Hatch%d"

@export var layout: RoomLayout

## Pathfinding for the current layout; rebuilt by build().
var nav: RoomNav

var _geometry: Node3D


## True when `world_point` is over the open lift shaft of this room.
func shaft_at(world_point: Vector3) -> bool:
	if layout == null or not layout.has_shaft():
		return false
	var local := to_local(world_point)
	return layout.shaft.has_point(Vector2(local.x, local.z))


## Where the hero goes back to off a pit's edge (Player): `safe` (his last point clear of every pit) while it
## is still clear of them by `radius` and not in a body (§2.13); once a pit opened there since («Капремонт»), or
## a dash left the point inside a thing, the open floor nearest it by the nav; the spawn with no safe point.
func safe_back(safe: Vector3, radius: float) -> Vector3:
	var shut := false
	if safe != Vector3.INF:
		shut = over_pit(safe, radius) or not open_floor(safe)
	if safe == Vector3.INF or (nav == null and shut):
		var spawn := to_global(Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
		return Vector3(spawn.x, 0.0, spawn.z)
	if shut:
		var open := nav.nearest_open(Vector2(safe.x, safe.z))
		return Vector3(open.x, 0.0, open.y)
	return Vector3(safe.x, 0.0, safe.z)


## §2.13: true when `world_point` is on the room's open floor - the hero's
## body in none of its things by OPEN_FLOOR_MARGIN (a thing a dash goes through, a
## column; a broken thing none), not past its walls (OPEN_WALL_MARGIN). The
## hero's safe point only there (Player).
func open_floor(world_point: Vector3) -> bool:
	if layout == null:
		return true
	if not within_walls(world_point):
		return false
	var local := to_local(world_point)
	var at := Vector2(local.x, local.z)
	for index in layout.obstacles.size():
		if layout.obstacles[index].grow(OPEN_FLOOR_MARGIN).has_point(at) and not layout.is_broken(index):
			return false
	return true


## True when the hero's body at `world_point` is inside the room, not in its outer walls nor behind them
## (OPEN_WALL_MARGIN); with `margin` 0 his middle alone.
func within_walls(world_point: Vector3, margin: float = OPEN_WALL_MARGIN) -> bool:
	if layout == null:
		return true
	var local := to_local(world_point)
	return layout.bounds().grow(-margin).has_point(Vector2(local.x, local.z))


## True when `world_point` is over a pit of the room (the shaft, a chute
## hatch, the gallery's edge and pits), or within `margin` of one.
func over_pit(world_point: Vector3, margin: float = 0.0) -> bool:
	if layout == null:
		return false
	var local := to_local(world_point)
	var at := Vector2(local.x, local.z)
	if layout.has_shaft() and layout.shaft.grow(margin).has_point(at):
		return true
	for rect in layout.hatches:
		if rect.grow(margin).has_point(at):
			return true
	for rect in layout.drops:
		if rect.grow(margin).has_point(at):
			return true
	return false


## True when `world_point` is over a drop of the room (the gallery's edge, a pit).
func drop_at(world_point: Vector3) -> bool:
	if layout == null:
		return false
	var local := to_local(world_point)
	for rect in layout.drops:
		if rect.has_point(Vector2(local.x, local.z)):
			return true
	return false


## The shaft of this room in world coordinates (x = world X, y = world Z); no area when there is none.
func get_shaft() -> Rect2:
	if layout == null or not layout.has_shaft():
		return Rect2()
	var corner := to_global(Vector3(layout.shaft.position.x, 0.0, layout.shaft.position.y))
	return Rect2(Vector2(corner.x, corner.z), layout.shaft.size)


## Inner playable rectangle on XZ (x = world X, y = world Z).
func get_bounds() -> Rect2:
	return layout.bounds()


## What the camera may show of the room (core/camera_view.gd's bounds() of it): the room, and NEAR_DROP_VIEW more
## past its near wall when a drop runs along that wall, so the hero at the edge stays above the bottom panel.
func get_view_bounds() -> Rect2:
	var room := get_bounds()
	for drop in layout.drops:
		if drop.end.y >= room.end.y - 0.01:
			room.size.y += NEAR_DROP_VIEW
			break
	return room


func get_player_spawn() -> Vector3:
	return to_global(Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))


func get_enemy_spawns() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for point in layout.enemy_spawns:
		out.append(to_global(Vector3(point.x, 0.0, point.y)))
	return out


## The `index`-th obstacle broken (Breakables calls it): its body leaves WORLD, the routes go over it,
## Events.obstacle_broken. Once: again, nothing; a bearing one (RoomLayout.BREAK_BEARING) never breaks.
func break_obstacle(index: int) -> void:
	if layout == null or index < 0 or index >= layout.obstacles.size():
		return
	if layout.is_broken(index) or layout.obstacle_break(index) == RoomLayout.BREAK_BEARING:
		return
	layout.set_broken(index)
	var body := _geometry.get_node_or_null(NodePath("Obstacle%d" % index)) as CollisionObject3D
	if body != null:
		body.collision_layer = 0
	nav.open(layout.obstacles[index])
	Events.obstacle_broken.emit(index, layout.obstacle_break(index))

