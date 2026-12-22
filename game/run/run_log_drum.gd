## The drum in the run log's room (rules §12.5, §8яу.33): each shot as it fires, the enemies and the damage it is
## credited with, the seconds the drum stood ready, the shots in the file's shape, the chambers now. RunLog holds it
## (RunLog._drum). No class_name: preload("res://run/run_log_drum.gd").
extends RefCounted

const TIER := preload("res://run/run_log_tier.gd")
## Modules that act on enemies: a shot of one that touched nobody is wasted.
## The rage acts through the fists: wasted when the fists hit nobody under it.
const TARGETED_MODULES: Array[StringName] = [&"wave", &"heartburst", &"ram", &"uppercut", &"chain", &"arson", &"rage"]
const RAGE := &"rage"

var l: RunLog
var _tier: TIER
## Seconds the drum has been able to fire since its last action; in the whole
## room; and the part of the latter that ended in a shot.
var _ready_time: float = 0.0
var _ready_total: float = 0.0
var _ready_shot: float = 0.0
## Module id -> the index in the room's shots of its latest shot.
var _last_shot_of: Dictionary[StringName, int] = {}
## Enemy instance id -> the index of the shot that hit it last (a fall down the
## shaft after a drum blow is that shot's kill).
var _enemy_shot: Dictionary[int, int] = {}


func _init(host: RunLog, tier: TIER) -> void:
	l = host
	_tier = tier


## A room begins: its ready seconds and its shots' credit anew.
func begin_room() -> void:
	_ready_time = 0.0
	_ready_total = 0.0
	_ready_shot = 0.0
	_last_shot_of.clear()
	_enemy_shot.clear()


## One step of the room's game time: how long the drum has been ready to fire.
func tick(delta: float) -> void:
	if is_instance_valid(l.drum_controller) and l.drum_controller.can_act():
		_ready_time += delta
		_ready_total += delta


## The seconds it stood ready with enemies and no shot followed.
func ready_unused() -> float:
	return RunLog.to_hundredths(maxf(_ready_total - _ready_shot, 0.0))


func on_drum_fired(result: Dictionary) -> void:
	var room := l.room_now
	if room.is_empty():
		return
	var outcome: StringName = result.get("outcome", &"")
	var module: StringName = result.get("module", &"")
	var chamber: int = result.get("chamber", -1)
	if outcome == Drum.OUT_MISFIRE:
		room["misfires"] += 1
		if RunLog.misfire_reason(result) == Drum.REASON_PASSIVE:
			room["passive_misfires"] = (room.get("passive_misfires", 0) as int) + 1
	if is_instance_valid(l.drum_controller) and l.drum_controller.is_enabled() and outcome == Drum.OUT_MODULE:
		# Rules §8в.17: a charged strike (or Q) that fired.
		room["loop_shots"] = (room.get("loop_shots", 0) as int) + 1
		_tier.add_to_loop(&"shots", 1)
	# §8яу.33: the overclocked ones apart (the tier's too), those in a breakdown.
	if (result.get("overclocked", false) as bool):
		room["overclocked_shots"] = (room.get("overclocked_shots", 0) as int) + 1
		_tier.add_to_loop(&"overclocked_shots", 1)
	if l.is_inside_tree() and PsychosisLoop.breaking(l.get_tree()):
		room["breakdown_shots"] = (room.get("breakdown_shots", 0) as int) + 1
	# The time the drum stood ready with enemies before this shot.
	(room["fire_delays_sec"] as Array).append(RunLog.to_hundredths(_ready_time))
	_ready_shot += _ready_time
	_ready_time = 0.0
	var shots: Array = room["shots"]
	shots.append({
		"t": RunLog.to_hundredths(l.clock_sec),
		"wall_time": RunLog.to_hundredths(l.wall_since_start()),
		"chamber": chamber + 1,
		"module": module,
		"outcome": outcome,
		"misfire_reason": RunLog.misfire_reason(result),
		"overclocked": (result.get("overclocked", false) as bool), "via": (result.get("via", &"") as String),
		"from": l.player_node.global_position if is_instance_valid(l.player_node) else Vector3.INF, "reach": 0.0,
		"targets": {},
		"damage": 0.0,
		"kills": 0,
		# Fired before the module acts: a stim at full health, a casing already full.
		"useless_at_cast": outcome == Drum.OUT_MODULE and l.useless_now(module),
	})
	if outcome == Drum.OUT_MODULE:
		_last_shot_of[module] = shots.size() - 1


## An enemy hit: a drum's blow is its module's latest shot's; a punch under the rage (`raging`) the rage's.
func credit_hit(enemy: Node3D, hit: HitInfo, raging: bool) -> void:
	var id := enemy.get_instance_id() if is_instance_valid(enemy) else 0
	if hit.kind == HitInfo.KIND_DRUM:
		var index: int = _last_shot_of.get(hit.tag, -1)
		if index >= 0:
			_credit(index, id, hit.amount, enemy.global_position if is_instance_valid(enemy) else Vector3.INF)
			_enemy_shot[id] = index
	elif raging:
		var rage: int = _last_shot_of.get(RAGE, -1)
		_credit(rage, id, hit.amount)


## An enemy killed: by the drum, the shot that hit it last (or its module's latest); a punch under the rage, the rage's.
func credit_kill(enemy: Node3D, hit: HitInfo, raging: bool) -> void:
	var id := enemy.get_instance_id() if is_instance_valid(enemy) else 0
	if hit.kind == HitInfo.KIND_DRUM:
		var index: int = _enemy_shot.get(id, _last_shot_of.get(hit.tag, -1))
		_credit_kill(index)
	elif raging:
		var rage: int = _last_shot_of.get(RAGE, -1)
		_credit_kill(rage)


## The room's shots in the shape of the file.
func records() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for shot: Dictionary in l.room_now["shots"]:
		out.append(_shot_record(shot))
	return out


## A shot in the shape of the file.
func _shot_record(shot: Dictionary) -> Dictionary:
	var targets := (shot["targets"] as Dictionary).size()
	var module: StringName = shot["module"]
	var wasted := false
	if shot["outcome"] == Drum.OUT_MODULE:
		if TARGETED_MODULES.has(module):
			wasted = targets == 0
		else:
			wasted = shot["useless_at_cast"]
	return {
		"t": shot["t"],
		"wall_time": shot["wall_time"],
		"chamber": shot["chamber"],
		"module": String(module),
		"outcome": (shot["outcome"] as String),
		"misfire_reason": shot["misfire_reason"],
		# §8яу.33: overclocked, by which key (q, f; §8ящ: no strike since 16.12), the farthest target struck (m).
		"overclocked": shot.get("overclocked", false), "via": shot.get("via", ""), "reach": RunLog.to_hundredths(shot.get("reach", 0.0) as float),
		"targets": targets,
		"damage": RunLog.to_hundredths(shot["damage"] as float),
		"kills": shot["kills"],
		"wasted": wasted,
	}


## §8яд.4: the room's misfires by their reason ("empty", "tax", "passive", "jammed" ...).
func misfires_by_reason() -> Dictionary:
	var out := {}
	for shot: Dictionary in l.room_now.get("shots", []):
		if shot.get("outcome", &"") == Drum.OUT_MISFIRE:
			var reason := (shot.get("misfire_reason", "") as String)
			out[reason] = (out.get(reason, 0) as int) + 1
	return out


## §8яд.4: the room's shots by their chamber's module.
func shots_by_module() -> Dictionary:
	var out := {}
	for shot: Dictionary in l.room_now.get("shots", []):
		var module := (shot.get("module", "") as String)
		out[module] = (out.get(module, 0) as int) + 1
	return out


## The drum's chambers now: {"active": n, "passive": n}.
func chambers_now() -> Dictionary:
	var out := {"active": 0, "passive": 0}
	if not is_instance_valid(l.drum_controller):
		return out
	for id: StringName in l.drum_controller.drum.module_ids():
		out["passive" if ModuleDb.is_passive(id) else "active"] += 1
	return out


func _credit(index: int, enemy_id: int, amount: float, at: Vector3 = Vector3.INF) -> void:
	var shots: Array = l.room_now["shots"]
	if index < 0 or index >= shots.size():
		return
	var shot: Dictionary = shots[index]
	(shot["targets"] as Dictionary)[enemy_id] = true
	shot["damage"] += amount
	# §8яу.33: the farthest target struck, from where the hero stood as it fired.
	var from: Vector3 = shot.get("from", Vector3.INF)
	if at != Vector3.INF and from != Vector3.INF:
		shot["reach"] = maxf((shot.get("reach", 0.0) as float), Vector2(at.x - from.x, at.z - from.z).length())


func _credit_kill(index: int) -> void:
	var shots: Array = l.room_now["shots"]
	if index < 0 or index >= shots.size():
		return
	shots[index]["kills"] += 1
