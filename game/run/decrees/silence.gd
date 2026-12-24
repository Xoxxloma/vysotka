## «Тишина в зале» (rules §8яэ.4), tier 3 only, never on a horde: a shot of the drum calls
## `decree/silence_count` enemies of the tier in through the room's ways, at most `decree/silence_max` a room,
## never two within `decree/silence_gap`, only while the room fights. Record: shots, calls.
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 9).
const ORDER := 9
## §8яэ: never on a horde - its count runs into the floor's limit of the living.
const NOT_ON: Array[StringName] = [Tiers.HORDE]

const KNOBS := {
	&"decree/silence_max": 3.0,
	&"decree/silence_gap": 4.0,
	## How many a call brings (the clerk a single, a quarter stronger than tier 2's shock-worker).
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
	var scenes: Dictionary = {}
	if is_instance_valid(director):
		scenes = enemy_scenes
	for role in ROLES:
		if scenes.has(role) and scenes[role] != null:
			return scenes[role]
	return null


func _on_drum_fired(_result: ShotResult) -> void:
	if not is_begun() or not is_instance_valid(director) or director.state != RunLive.State.FIGHT:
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
