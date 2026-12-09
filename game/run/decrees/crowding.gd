## Rules §8ям.7 (task 31.12, the author's tasks/31_roomds.md): «Уплотнение»,
## tier 1 on. Its room a small one (RoomTemplates.SmallRooms: about 40 % less
## floor, a fight room as any - the shaft, the ways, the checks), the enemies as
## many as an ordinary room of the place has; and while it fights more tenants
## are moved in - `decree/crowding_extra` 2-3 of the tier's ordinary role (the
## creeps on tier 1, the shock-workers on tier 2), one at a time through the
## room's ways in (announced as every other way in, WaveDirector.send_in): the
## first once the room's second wave comes, then every `decree/crowding_gap`
## 6 s. The room clears only once they are in and down (holds_clear: an empty
## room calls the next one at once). Its record: the tenants moved in.
extends Decree

const TUNING_OWN: Dictionary[StringName, float] = {
	## The most moved in (the least one fewer: «2-3»).
	&"decree/crowding_extra": 3.0,
	&"decree/crowding_gap": 6.0,
}

## How many it moves in this room; how many so far; the next one's seconds.
var due: int = 0
var sent: int = 0
var _moving: bool = false
var _gap_left: float = 0.0
## The room held by it (holds_clear) till its tenants are in and down.
var _held: bool = false


static func own_tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_OWN[key])


## Its place: the small room of the path (tier 2's the same form as the workshops).
func templates(path: StringName, tier: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in RoomTemplates.SmallRooms.BY_PATH.get(path, []):
		out.append(StringName(RoomTemplates.T2_PREFIX + String(id)) if tier >= 2 else id)
	return out


func begin() -> void:
	var most := maxi(roundi(own_tuned(&"decree/crowding_extra")), 0)
	due = rng.randi_range(maxi(most - 1, 0), most)
	counters["moved_in"] = 0.0
	own_tuned(&"decree/crowding_gap")
	if is_instance_valid(waves) and not waves.wave_started.is_connected(_on_wave_started):
		waves.wave_started.connect(_on_wave_started)


func end() -> void:
	if is_instance_valid(waves) and waves.wave_started.is_connected(_on_wave_started):
		waves.wave_started.disconnect(_on_wave_started)
	super()


## The room's second wave comes: the first tenant now.
func _on_wave_started(index: int, _total: int) -> void:
	if index >= 1 and not _moving:
		_moving = true
		_gap_left = 0.0


func tick(delta: float) -> void:
	if not _moving or sent >= due:
		if sent >= due and _held and is_instance_valid(waves) and waves.alive_count() == 0:
			_held = false
			release()
		return
	_gap_left -= delta
	if _gap_left <= 0.0:
		_move_in()


## The waves down: kept while tenants are still to come or alive - the room
## empty, the next one comes at once.
func holds_clear() -> bool:
	if sent < due:
		_moving = true
		_gap_left = 0.0
		_held = true
		return true
	if is_instance_valid(waves) and waves.alive_count() > 0:
		_held = true
		return true
	return false


## One tenant through the ways in: the tier's ordinary role.
func _move_in() -> void:
	_gap_left = maxf(own_tuned(&"decree/crowding_gap"), 0.0)
	var role := Tiers.SHOCK if is_instance_valid(director) and director.run != null and director.run.level >= 2 else LevelTable.CREEP
	var scenes: Dictionary = director.get(&"_enemy_scenes") if is_instance_valid(director) else {}
	var scene := scenes.get(role) as PackedScene
	if scene == null or not is_instance_valid(waves):
		sent = due
		return
	waves.send_in([scene] as Array[PackedScene])
	sent += 1
	count("moved_in")
