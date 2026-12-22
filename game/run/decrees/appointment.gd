## Rules §8яэ.6 (task 71, the author 17.12: «приём по записи - выжить 45 с»; «Очередь»
## with its circles on the floor was removed as unplayable, none here): «Приём по
## записи», tier 3 only. The room holds `decree/appointment_sec` 30 s from its
## start, whatever is killed: the waves' clear waits (WaveDirector.clear_gate);
## while fewer than `decree/appointment_floor` 5 enemies stand or come, the next
## wave of the room's table comes in through its ways (WaveDirector.send_in), round
## and round. At its end the rest go and the room is cleared - doors, its reward.
## The countdown on the room's boards and by the HUD's mark
## (DECREE_APPOINTMENT_LEFT, tell_count), its end on the boards
## (DECREE_APPOINTMENT_OVER). Never on a horde. Its record: waves sent, the rest
## sent away.
## Task 77.3 (the author on task-76b: «60с это очень много / сократить до 30 но
## врагов оставить столько же + после окончания времени сдела тогда уж анимацию
## всем врагам что они умирают, сейчас они просто исчезают»): 30 s (was 45); the
## same enemies in the shorter time - the floor x45/30 (3 -> 4.5, up to 5): they come
## denser. At its end every one standing dies as a kill lays him down (his own death,
## his body) - the decree's blow (Decree.DISMISS_TAG): no kill of the hero's, no
## scrap, no find (fight.gd); the ones still on their way in never come. A kamikaze
## is taken off as before: his death is a blast.
extends Decree

const KNOBS := {
	&"decree/appointment_sec": 30.0,
	&"decree/appointment_floor": 5.0,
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
	delta *= WorldTime.of(self)  # §8яо.2: its countdown and waves at the world's pace (Четвёртое измерение)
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


## Its time out: the rest sent away - the standing die, the coming never come; the room let go.
func _close() -> void:
	_over = true
	if is_instance_valid(waves):
		counters["sent_away"] = float(waves.alive_count() + waves.pending_count())
		for enemy in waves.get_enemies():
			_dismiss(enemy)
		waves.stop()
	tell_event(Strings.of(OVER_KEY))
	if is_inside_tree():
		get_tree().call_group(HUD_GROUP, &"set_count", "")
	release()


## 77.3: `enemy` dies as a kill lays him down (his death, his body) by the decree's
## blow - no kill of the hero's (fight.gd). A kamikaze (his death a blast) and one
## that cannot be hurt now are left to WaveDirector.stop(): taken off as before.
func _dismiss(enemy: Node3D) -> void:
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or enemy is Kamikaze:
		return
	var health := enemy.get_node_or_null(^"Health") as Health
	if health == null or health.is_dead() or health.invulnerable:
		return
	var blow := HitInfo.make(health.hp + health.armor + 1.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, DISMISS_TAG)
	blow.true_damage = true
	health.apply_hit(blow)
