## The room's waves as its own enemies ask of them (docs/engineering.md §1.1, §3.3): a boss calls his clerks in, the
## copier gives its copy to the room's count. WaveDirector (waves/wave_director.gd) is the room's waves and overrides
## every method; the defaults here are no waves: nothing running, nothing sent, nothing counted. Names nothing above
## the core.
class_name RoomWaves
extends Node

## The scene an enemy of the waves was made of: the waves know their own by it.
const SCENE_META := &"wave_scene"
## The spawn's mark before an enemy stands up (§8в.6): its knob and the knob's default.
const SPAWN_MARK_KEY := &"wave/spawn_telegraph"
const SPAWN_MARK_SEC := 0.7


## The room's waves that fight now (Groups.WAVE_DIRECTORS); null none - a test, a room between its fights.
static func running(tree: SceneTree) -> RoomWaves:
	if tree == null:
		return null
	for node in tree.get_nodes_in_group(Groups.WAVE_DIRECTORS):
		var waves := node as RoomWaves
		if waves != null and waves.is_running():
			return waves
	return null


## The spawn's mark, seconds (wave/spawn_telegraph).
static func spawn_mark() -> float:
	return Tuning.f(SPAWN_MARK_KEY, SPAWN_MARK_SEC)


## True while the room fights (its waves or their clear beat).
func is_running() -> bool:
	return false


## `scenes` sent in now through the room's ways in, counted as the room's; the ways' indices used.
func send_in(_scenes: Array[PackedScene], _kinds: Array[StringName] = [], _one_way: bool = false, _elite: Array[bool] = []) -> Array[int]:
	return []


## An enemy made by someone else taken into the room's count.
func adopt(_enemy: Node3D) -> void:
	pass


## `scene` stood up at `at` (a point of the world) and counted as the room's; the enemy, or null.
func spawn_at(_scene: PackedScene, _at: Vector3) -> Node3D:
	return null
