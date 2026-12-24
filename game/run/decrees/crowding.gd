## «Уплотнение» (rules §8ям.7), tiers 1-2: a small room with an ordinary room's enemies, and while it fights
## `decree/crowding_extra` tenants of the tier's ordinary role are moved in through its doors - by default all
## at once as the second wave comes (`decree/crowding_burst`); in a room of one wave (the ambush) where the second would
## come (§8ж.2: its share killed or its timeout). The room clears only once they are in and down.
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 2).
const ORDER := 2

const TUNING_OWN: Dictionary[StringName, float] = {
	## The most moved in (the least one fewer: «2-3»).
	&"decree/crowding_extra": 3.0,
	&"decree/crowding_gap": 6.0,
	&"decree/crowding_burst": 1.0,
}
## §8ям.7: the tenants by the room's doors.
const WAYS: Array[StringName] = [RoomLayout.ENTRY_DOOR]

## How many it moves in this room; how many so far; the next one's seconds.
var due: int = 0
var sent: int = 0
var _moving: bool = false
## The ways the last of them came by (their indices in the room's ways in).
var last_ways: Array[int] = []
var _gap_left: float = 0.0


static func own_tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_OWN[key])


## Its place: the small room of the path on its tier (SmallRooms.places).
func templates(path: StringName, tier: int) -> Array[StringName]:
	return RoomTemplates.SmallRooms.places(path, tier)


func begin() -> void:
	var most := maxi(roundi(own_tuned(&"decree/crowding_extra")), 0)
	due = rng.randi_range(maxi(most - 1, 0), most)
	counters["moved_in"] = 0.0
	own_tuned(&"decree/crowding_gap")
	if is_instance_valid(waves):
		if not waves.wave_started.is_connected(_on_wave_started):
			waves.wave_started.connect(_on_wave_started)
		waves.clear_gate = all_sent


func end() -> void:
	if is_instance_valid(waves):
		if waves.wave_started.is_connected(_on_wave_started):
			waves.wave_started.disconnect(_on_wave_started)
		if waves.clear_gate.is_valid() and waves.clear_gate.get_object() == self:
			waves.clear_gate = Callable()
	super()


## WaveDirector.clear_gate: the room may clear once every tenant is sent (and
## so in: the waves fight on till the ones on their way are out and down).
func all_sent() -> bool:
	return sent >= due


## The room's second wave comes: the first tenant now - all of them, crushing in (burst). A room of one: tick().
func _on_wave_started(index: int, _total: int) -> void:
	if index >= 1 and not _moving:
		_moving = true
		_gap_left = 0.0
		if bursts():
			_move_in_all()


## All at once by one door (decree/crowding_burst 1).
func bursts() -> bool:
	return own_tuned(&"decree/crowding_burst") >= 0.5


func tick(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: its tenants come in at the world's pace (Четвёртое измерение)
	if sent >= due:
		return
	# A room of one wave (the ambush, §8ж.1) has no second: they come where it would have come (§8ж.2).
	if not _moving and _one_wave() and waves.next_due():
		_moving = true
		_gap_left = 0.0
		if bursts():
			_move_in_all()
			return
	# The waves over and nobody in the room (nor on the way) - the next one at once.
	if _waves_over_and_empty():
		_moving = true
		_gap_left = 0.0
		if bursts():
			_move_in_all()
			return
	if not _moving:
		return
	_gap_left -= delta
	if _gap_left <= 0.0:
		_move_in()


func _one_wave() -> bool:
	return is_instance_valid(waves) and waves.wave_count == 1


func _waves_over_and_empty() -> bool:
	return is_instance_valid(waves) and waves.wave_count > 0 and waves.wave_index >= waves.wave_count - 1 \
			and waves.alive_count() == 0 and waves.pending_count() == 0


## The crush: every tenant still due at once, by one door, one after another.
func _move_in_all() -> void:
	var scene := _tenant_scene()
	if scene == null:
		sent = due
		return
	var scenes: Array[PackedScene] = []
	for i in due - sent:
		scenes.append(scene)
	if scenes.is_empty():
		return
	last_ways = waves.send_in(scenes, WAYS, true)
	count("moved_in", scenes.size())
	sent = due


## The tier's ordinary role's scene; null with none (or no waves).
func _tenant_scene() -> PackedScene:
	var role := TierForce.mass(director.run.level) if is_instance_valid(director) and director.run != null else Roles.CREEP
	var scenes: Dictionary = {}
	if is_instance_valid(director):
		scenes = enemy_scenes
	return (scenes.get(role) as PackedScene) if is_instance_valid(waves) else null


## One tenant through the doors: the tier's ordinary role.
func _move_in() -> void:
	_gap_left = maxf(own_tuned(&"decree/crowding_gap"), 0.0)
	var scene := _tenant_scene()
	if scene == null:
		sent = due
		return
	last_ways = waves.send_in([scene] as Array[PackedScene], WAYS)
	sent += 1
	count("moved_in")
