## Acceptance helper, rules §8к: the shelter - its room, kits and drawn boxes, the ways through it and
## the people in it; test_qa_shelter16*.
extends "res://tests/qa/qa_base.gd"

const TRIO := preload("res://tests/qa/test_qa_trio15.gd")
const BASEMENT := &"basement"
const IN := {&"run/basement": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}
const CALM := "var calm"
const SPEED_KEY := "hero/shelter_speed"
## §8к.5 (as §8и.3): the door's reach.
const REACH := 1.6
## The shelter after a return (§8н.9: the three in it, no new game's intro over it), the test standing in it.
func _in(run_seed: int) -> void:
	MetaStore.add_story_return()
	await start_shelter(run_seed, IN)


## The kits by what they are: the basement's own names or §8к.4's ready and new ones.
const KITS := {
	"car": ["basement_clinic", "van_half", "van_clinic"],
	"seat": ["basement_seat", "car_seat_bench"],
	"bench": ["basement_bench", "aug_workbench"],
	"desk": ["basement_desk", "teacher_desk"],
	"cabinet": ["basement_cabinet", "teacher_cabinet"],
}


# --- reading the room ---------------------------------------------------------------------

func _in_basement() -> bool:
	return director.in_basement()


## The floor rect of the first kit of KITS[what] the room has; null when none.
static func _rect_of(layout: RoomLayout, what: String) -> Variant:
	for name: String in KITS.get(what, [what]):
		for i in layout.obstacles.size():
			if String(layout.obstacle_kind(i)) == "kit:" + name:
				return layout.obstacles[i]
	return null


## How far `point` is from `rect` (0 inside it).
static func _off_rect(point: Vector2, rect: Rect2) -> float:
	var nearest := Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y))
	return point.distance_to(nearest)


func _flat_local(point: Vector3) -> Vector2:
	var local := arena.to_local(point)
	return Vector2(local.x, local.z)


func _world(local: Vector2) -> Vector3:
	return arena.to_global(Vector3(local.x, 0.0, local.y))


## The three's places by who.
func _places() -> Dictionary:
	var out := {}
	for group: StringName in TRIO.PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node.get(&"who") != null and not out.has(StringName(node.get(&"who"))):
				out[StringName(node.get(&"who"))] = node
		if not out.is_empty():
			return out
	return out


## The basement's door up: shut till E (§8к.5), its kind set all the same.
func _door() -> Door:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			return door
	return null


func _snap() -> void:
	await physics_frames(2)
	var rig := main.get(&"camera_rig") as CameraRig
	if rig != null:
		rig.snap_to_target()
	await physics_frames(2)


## A spot of open floor (world) `from_three` m or more from the three and `from_door` m
## or more from the door's way out, the nearest the middle; Vector3.INF when none.
func _open_spot(from_three: float, from_door: float) -> Vector3:
	var half: Vector2 = arena.layout.size * 0.5
	var door := _door()
	var best := Vector3.INF
	for x in range(int(-half.x), int(half.x) + 1):
		for z in range(int(-half.y), int(half.y) + 1):
			var want := Vector2(x, z)
			var open: Vector2 = arena.nav.nearest_open(want)
			if open.distance_to(want) > 0.5:
				continue
			var point := _world(open)
			var fits := door == null or flat_distance(point, door.get_entry_point()) >= from_door
			for place: Node in _places().values():
				if flat_distance(point, TRIO.figure_of(place).global_position) < from_three:
					fits = false
			if fits and (best == Vector3.INF or open.length() < _flat_local(best).length()):
				best = point
	return best


## E by the door, the drum's own chamber kept (§8яяг.1) - true when the tier's room 1 came within 3 s.
## Without the door's marker (ROOM) through the open doorway.
func _out_by_door() -> bool:
	var door := _door()
	if door == null:
		return false
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	RunSteps.pick_chamber(director)
	var until := clock.now + 3.0
	while _in_basement() and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return not _in_basement() and int(director.run.room) == 1


# --- 3: the room ---------------------------------------------------------------------------

## Where `point` falls in the game's frame (the project's window, 16:9 - not the headless
## run's square root): its x and y as shares of the frame's half-width and half-height from
## its middle (within 1: in the frame); null behind the camera. The rig's camera keeps its
## field of view by `keep_aspect`, so the window's own size only widens or narrows it.
static func _in_game_frame(camera: Camera3D, point: Vector3) -> Variant:
	if camera == null or camera.is_position_behind(point):
		return null
	var size := camera.get_viewport().get_visible_rect().size
	var at := camera.unproject_position(point) - size * 0.5
	var game := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 1600)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 900)))
	# The unit the fov is kept in: half the window's height (KEEP_HEIGHT) or width.
	var unit := size.y * 0.5 if camera.keep_aspect == Camera3D.KEEP_HEIGHT else size.x * 0.5
	var game_half := Vector2(game.x / game.y, 1.0) if camera.keep_aspect == Camera3D.KEEP_HEIGHT else Vector2(1.0, game.y / game.x)
	return Vector2(at.x / unit / game_half.x, at.y / unit / game_half.y)
