## «Студия» (§8яе.1): the Host's arena, a TV studio hall of primitives. The stage behind a ramp barrier
## that is a world obstacle, not a rail (a dash or a knock would go over a rail onto the stage); stands of
## silent tenants, boards over the stage, the antennas' spots kept clear (§8яе.5); no doors.
class_name StudioRoom
extends RefCounted

const ID := &"studio"
const SIZE := Vector2(20.0, 14.0)
## The hero comes in at the south.
const SPAWN := Vector2(0.0, 5.0)
## The stage (room XZ): behind the ramp, the Host on it (HOST).
const STAGE := Rect2(-10.0, -7.0, 20.0, 2.0)
## The ramp: its barrier from wall to wall in front of the stage (an obstacle).
const RAMP := Rect2(-10.0, -5.0, 20.0, 0.4)
const HOST := Vector2(0.0, -6.0)
## The stands along the side walls (obstacles, flush with the walls).
const STANDS: Array[Rect2] = [Rect2(-10.0, -3.6, 1.4, 7.0), Rect2(8.6, -3.6, 1.4, 7.0)]
## The two TV cameras by the walls (the south corners' sides, flush).
const CAMERAS: Array[Rect2] = [Rect2(-10.0, 4.8, 0.9, 0.9), Rect2(9.1, 4.8, 0.9, 0.9)]
## §8яе.5: the broadcast antennas' spots, kept clear.
const ANTENNAS: Array[Vector2] = [Vector2(-5.5, -2.0), Vector2(5.5, -2.0), Vector2(0.0, 2.5)]
## Where a copy comes in: the stage's two ends, down off it (§8яе.2).
const COPY_SPOTS: Array[Vector2] = [Vector2(-6.5, -3.4), Vector2(6.5, -3.4)]
## The room's one enemy spawn: on the floor before the ramp, not inside the stage's block (the director
## puts the Host on his stage at once).
const ENEMY_SPAWNS: Array[Vector2] = [Vector2(0.0, -3.8)]


static func make() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array(ENEMY_SPAWNS)
	layout.calm_floor = true
	layout.neon = false
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.themes.assign([])
	var obstacles: Array[Rect2] = [STAGE, RAMP]
	obstacles.append_array(STANDS)
	obstacles.append_array(CAMERAS)
	layout.obstacles = obstacles
	layout.doors = PackedVector2Array()
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [] as Array[Dictionary]
	# The stage, the stands, the cameras, the boards (StudioLook).
	layout.add_thing(RoomThings.STUDIO_STAGE, {})
	return layout


