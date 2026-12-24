## «Приём по записи» (rules §8яэ.6), tiers 3-4, never on a horde: the room holds `decree/appointment_sec`
## whatever is killed, the next wave of its table coming in while fewer than `decree/appointment_floor` stand;
## at its end every one standing dies by the decree's blow (no kill, scrap or find) and the room is cleared.
## A room's elite comes once and is let go by nobody: the ordinary ones leave, the room is over when he is down.
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 7).
const ORDER := 7
## §8яэ: never on a horde - its count runs into the floor's limit of the living.
const NOT_ON: Array[StringName] = [Tiers.HORDE]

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
		count_told.emit("")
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
	if not is_begun() or _over or not is_instance_valid(director) or director.state != RunLive.State.FIGHT:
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


## The table's next wave in through the room's ways, all ordinary: its elites come with the table itself, once.
func _send_next() -> void:
	if rows.is_empty():
		return
	var scenes_of: Dictionary = enemy_scenes
	var wave: Array = rows[_next % rows.size()]
	_next += 1
	var scenes: Array[PackedScene] = []
	for enemy: Dictionary in wave:
		var scene: PackedScene = scenes_of.get(StringName(enemy.get("role", &"")))
		if scene != null:
			scenes.append(scene)
	if scenes.is_empty():
		return
	waves.send_in(scenes)
	count("sent")


## Its time out: the rest sent away - the standing die, the coming never come; the room let go, or left to its elites.
func _close() -> void:
	_over = true
	var fights_on := false
	if is_instance_valid(waves):
		var there := waves.alive_count() + waves.pending_count()
		for enemy in waves.get_enemies():
			_dismiss(enemy)
		fights_on = waves.leave_the_elites()
		counters["sent_away"] = float(there - waves.alive_count() - waves.pending_count())
		if not fights_on:
			waves.stop()
	tell_event(Strings.of(OVER_KEY))
	if is_inside_tree():
		count_told.emit("")
	if not fights_on:
		release()


## `enemy` dies as a kill lays him down (his death, his body) by the decree's blow - no
## kill of the hero's (fight.gd). A kamikaze (his death a blast) and one that cannot be
## hurt now are left to the waves' own end (WaveDirector.leave_the_elites()); an elite stays.
func _dismiss(enemy: Node3D) -> void:
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or enemy is Kamikaze or (enemy as Actor).is_elite:
		return
	var health := enemy.get_node_or_null(^"Health") as Health
	if health == null or health.is_dead() or health.invulnerable:
		return
	var blow := HitInfo.make(health.hp + health.armor + 1.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, DISMISS_TAG)
	blow.true_damage = true
	health.apply_hit(blow)
