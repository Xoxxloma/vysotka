## Rules §8ям.7 (task 31.12, the author's tasks/31_roomds.md): «Уплотнение»,
## tier 1 on. Its room a small one (RoomTemplates.SmallRooms: about 40 % less
## floor than the ordinary rooms of its path on its tier, a fight room as any -
## the shaft, the ways, the checks), the enemies as many as an ordinary room of
## the place has; and while it fights more tenants are moved in -
## `decree/crowding_extra` 2-3 of the tier's ordinary role (the creeps on tier 1,
## the shock-workers on tier 2), one at a time through the room's door ways in
## while it has any (65c1800; announced as every other way in,
## WaveDirector.send_in): the first once the room's second wave comes, then
## every `decree/crowding_gap` 6 s - at once when the waves are over and the
## room is empty. 31.12d (question 48, the author's «на свой вкус»; a trickle of one
## every 6 s was no closer than any room): by default the crush -
## `decree/crowding_burst` 1: all of them at once by one door as the second wave
## comes (in a room of one wave: as it is over and empty); 0 - one at a time, as
## above. The room clears only once they are in and down: its last wave
## down, the waves' clear waits for them (WaveDirector.clear_gate - 31.12b, QA
## on 4fa7801: sent after the clear they never came in). Its record: the
## tenants moved in.
extends Decree

const TUNING_OWN: Dictionary[StringName, float] = {
	## The most moved in (the least one fewer: «2-3»).
	&"decree/crowding_extra": 3.0,
	&"decree/crowding_gap": 6.0,
	&"decree/crowding_burst": 1.0,
}
## §8ям.7 (65c1800): the tenants by the room's doors.
const WAYS: Array[StringName] = [EntryPoint.KIND_DOOR]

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


## The room's second wave comes: the first tenant now - all of them, crushing in (burst).
func _on_wave_started(index: int, _total: int) -> void:
	if index >= 1 and not _moving:
		_moving = true
		_gap_left = 0.0
		if bursts():
			_move_in_all()


## 31.12d: all at once by one door (decree/crowding_burst 1).
func bursts() -> bool:
	return own_tuned(&"decree/crowding_burst") >= 0.5


func tick(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: its tenants come in at the world's pace (Четвёртое измерение)
	if sent >= due:
		return
	# 65c1800: the waves over and nobody in the room (nor on the way) - the next
	# one at once; a room of one wave too.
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
	var role := Tiers.SHOCK if is_instance_valid(director) and director.run != null and director.run.level >= 2 else LevelTable.CREEP
	var scenes: Dictionary = director.get(&"_enemy_scenes") if is_instance_valid(director) else {}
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
