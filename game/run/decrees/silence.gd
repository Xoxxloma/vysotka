## Rules §8яэ.4 (task 71, the author 17.12: «тишина в зале»): «Тишина в зале»,
## tier 3 only. A shot of the drum (Events.drum_fired: any outcome) calls
## `decree/silence_count` 2 enemies of the tier in through the room's ways
## (WaveDirector.send_in, in the room's count): «Отдел»'s clerks (role `department`) once its scene is there,
## till then the room's mass - tier 2's shock-worker, tier 1's creep. At most
## `decree/silence_max` 3 calls a room, never two within `decree/silence_gap`
## 4 s, only while the room fights. Never on a horde. The boards and the HUD's
## mark say the count (DECREE_SILENCE_CALLED, tell_count). Its record: shots, calls.
extends Decree

const KNOBS := {
	&"decree/silence_max": 3.0,
	&"decree/silence_gap": 4.0,
	## How many a call brings. Task 94 (the clerk a single a quarter stronger than tier
	## 2's shock-worker; the critic's .logs/critic/t94, the author: «если он так считает
	## то ок»): two (was three, `decree/silence_three`).
	&"decree/silence_count": 2.0,
}
## The roles a call brings, the first the director has a scene of.
const ROLES: Array[StringName] = [&"department", &"shock", &"creep"]
const CALLED_KEY := &"DECREE_SILENCE_CALLED"

var _since := INF


func begin() -> void:
	counters["shots"] = 0.0
	counters["calls"] = 0.0
	Events.drum_fired.connect(_on_drum_fired)


func end() -> void:
	if Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.disconnect(_on_drum_fired)
	super()


func tick(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: its gap between calls at the world's pace (Четвёртое измерение)
	_since += delta


## The scene a call brings (ROLES' first the director has), null none.
func call_scene() -> PackedScene:
	var scenes: Dictionary = director.get(&"_enemy_scenes") if is_instance_valid(director) else {}
	for role in ROLES:
		if scenes.has(role) and scenes[role] != null:
			return scenes[role]
	return null


func _on_drum_fired(_result: Dictionary) -> void:
	if not is_begun() or not is_instance_valid(director) or director.state != RunDirector.State.FIGHT:
		return
	count("shots")
	var most := roundi(knob(&"decree/silence_max"))
	if int(counters.get("calls", 0.0)) >= most or _since < knob(&"decree/silence_gap"):
		return
	var scene := call_scene()
	if scene == null or not is_instance_valid(waves):
		return
	var scenes: Array[PackedScene] = []
	for index in maxi(roundi(knob(&"decree/silence_count")), 1):
		scenes.append(scene)
	waves.send_in(scenes)
	_since = 0.0
	count("calls")
	tell_count(Strings.of(CALLED_KEY) % [int(counters["calls"]), most])
