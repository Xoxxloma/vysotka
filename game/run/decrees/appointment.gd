## Rules §8яэ.6 (task 71, the author 17.12: «приём по записи - выжить 45 с»; «Очередь»
## with its circles on the floor was removed as unplayable, none here): «Приём по
## записи», tier 3 only. The room holds `decree/appointment_sec` 45 s from its
## start, whatever is killed: the waves' clear waits (WaveDirector.clear_gate);
## while fewer than `decree/appointment_floor` 3 enemies stand or come, the next
## wave of the room's table comes in through its ways (WaveDirector.send_in), round
## and round. At 45 s the rest go (taken off, no death, no scrap) and the room is
## cleared - doors, its reward. The countdown on the room's boards and by the HUD's
## mark (DECREE_APPOINTMENT_LEFT, tell_count), its end on the boards
## (DECREE_APPOINTMENT_OVER). Never on a horde. Its record: waves sent, the rest
## sent away.
extends Decree

const KNOBS := {
	&"decree/appointment_sec": 45.0,
	&"decree/appointment_floor": 3.0,
}
const LEFT_KEY := &"DECREE_APPOINTMENT_LEFT"
const OVER_KEY := &"DECREE_APPOINTMENT_OVER"

## The room's waves (compose's), sent again in turn.
var rows: Array = []
var elapsed := 0.0
var _next := 0
var _told := -1
var _over := false


func compose(table: Array, _tier: int) -> Array:
	rows = table.duplicate(true)
	return table


func begin() -> void:
	counters["sent"] = 0.0
	counters["sent_away"] = 0.0
	if is_instance_valid(waves):
		waves.clear_gate = _gate


func end() -> void:
	if is_instance_valid(waves) and waves.clear_gate.is_valid() and waves.clear_gate.get_object() == self:
		waves.clear_gate = Callable()
	if is_inside_tree():
		get_tree().call_group(HUD_GROUP, &"set_count", "")
	super()


## The seconds the reception still lasts.
func left() -> float:
	return maxf(knob(&"decree/appointment_sec") - elapsed, 0.0)


func holds_clear() -> bool:
	return not _over


func _gate() -> bool:
	return _over


func tick(delta: float) -> void:
	if not is_begun() or _over or not is_instance_valid(director) or director.state != RunDirector.State.FIGHT:
		return
	elapsed += delta
	var shown := ceili(left())
	if shown != _told:
		_told = shown
		tell_count(Strings.of(LEFT_KEY) % shown)
	if left() <= 0.0:
		_close()
		return
	if is_instance_valid(waves) and waves.alive_count() + waves.pending_count() < roundi(knob(&"decree/appointment_floor")):
		_send_next()


## The table's next wave in through the room's ways.
func _send_next() -> void:
	if rows.is_empty():
		return
	var scenes_of: Dictionary = director.get(&"_enemy_scenes")
	var wave: Array = rows[_next % rows.size()]
	_next += 1
	var scenes: Array[PackedScene] = []
	var elite: Array[bool] = []
	for enemy: Dictionary in wave:
		var scene: PackedScene = scenes_of.get(StringName(enemy.get("role", &"")))
		if scene != null:
			scenes.append(scene)
			elite.append(bool(enemy.get("elite", false)))
	if scenes.is_empty():
		return
	waves.send_in(scenes, [], false, elite)
	count("sent")


## 45 s: the rest sent away, the room let go.
func _close() -> void:
	_over = true
	if is_instance_valid(waves):
		counters["sent_away"] = float(waves.alive_count() + waves.pending_count())
		waves.stop()
	tell_event(Strings.of(OVER_KEY))
	if is_inside_tree():
		get_tree().call_group(HUD_GROUP, &"set_count", "")
	release()
