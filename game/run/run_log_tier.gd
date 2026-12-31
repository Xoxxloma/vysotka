## The tier's own counts in the run log (rules §8в.17, §8ж.6): its section of the tier's record - the guards, the
## loop, the psychosis curve, the kills, the first brute - and what fills it. RunLog holds it (RunLog._tier); the
## record is RunLog.tier_record. No class_name: preload("res://run/run_log_tier.gd").
extends RefCounted

const HUNDREDTHS := preload("res://core/hundredths.gd")

## Rules §8в.17: psychosis into the tier's curve every this many seconds of the game.
const PSYCHOSIS_EVERY := 5.0

var l: RunLog
## Rules §8в.17: the loop's psychosis (its breakdowns), found once it is there.
var _psychosis_loop: PsychosisLoop
## The game time of the tier's next psychosis sample (§8в.17).
var _next_psychosis_at: float = 0.0


func _init(host: RunLog) -> void:
	l = host


## A run begins: the curve from its start.
func begin_run() -> void:
	_next_psychosis_at = 0.0


## Its section of the tier's empty record.
func section() -> Dictionary:
	return {
		# Rules §8в.17: the guards broken in the tier, by guard and cause:
		# {"armor": {"shot": n, "hazard": n}, "shield": {...}}.
		"guards": {},
		# Rules §8в.17: the loop's tier - swings of the fists that hit, charged strikes and Q's shots that
		# fired, the overclocked ones (§8яу.33), phantoms killed, breakdowns; psychosis every
		# PSYCHOSIS_EVERY s of the game [[t, psychosis, floor]]; the hero's health as he leaves each tier,
		# up its stairs or by the run's win ({"1": hp}, a tier not left yet none: leave()).
		"loop": {"swings_hit": 0, "shots": 0, "overclocked_shots": 0, "phantoms_killed": 0, "breakdowns": 0},
		"psychosis_curve": [],
		"hp_exit": {},
		# Rules §8ж.6: the kills of the tier, all and by role (as the rooms' kills_by_role); the room of
		# the first brute and when it came (0 and -1 till one does).
		"kills_total": 0,
		"kills_by_role": {},
		"first_brute_room": 0,
		"first_brute_sec": -1.0,
	}


## Rules §8в.17: the hero left `tier` with `hp` - up its stairs or by the run's win.
func leave(tier: int, hp: float) -> void:
	if l.tier_record.is_empty():
		return
	var by_tier: Dictionary = l.tier_record.get_or_add("hp_exit", {})
	by_tier[str(tier)] = HUNDREDTHS.of(hp)


## Rules §8в.17: `by` more of the tier's loop count `key`.
func add_to_loop(key: StringName, by: int) -> void:
	if l.tier_record.is_empty():
		return
	var loop: Dictionary = l.tier_record.get_or_add("loop", {})
	loop[String(key)] = (loop.get(String(key), 0) as int) + by


## Rules §8в.17: psychosis every PSYCHOSIS_EVERY s of the tier's game time, in
## the loop; the loop's breakdowns counted as they come.
func sample_psychosis(psychosis: float) -> void:
	var drum := l.drum_controller
	if l.tier_record.is_empty() or not is_instance_valid(drum) or not drum.is_enabled():
		return
	if not is_instance_valid(_psychosis_loop) and l.is_inside_tree():
		_psychosis_loop = PsychosisLoop.of(l.get_tree())
		if _psychosis_loop != null and not _psychosis_loop.breakdown_started.is_connected(_on_breakdown):
			_psychosis_loop.breakdown_started.connect(_on_breakdown)
	if l.clock_sec + 0.0001 < _next_psychosis_at:
		return
	var curve: Array = l.tier_record.get_or_add("psychosis_curve", [])
	curve.append([HUNDREDTHS.of(l.clock_sec), HUNDREDTHS.of(psychosis), HUNDREDTHS.of(drum.psychosis_floor())])
	_next_psychosis_at = l.clock_sec + PSYCHOSIS_EVERY


func _on_breakdown() -> void:
	if l.room_now.is_empty() or l.is_finished():
		return
	l.room_now["breakdowns"] = (l.room_now.get("breakdowns", 0) as int) + 1
	add_to_loop(&"breakdowns", 1)


## Rules §8ж.6: a kill of `role` in the tier's counts; §8в.17: a phantom of psychosis in its loop.
func count_kill(role: String, phantom: bool) -> void:
	if l.tier_record.is_empty():
		return
	l.tier_record["kills_total"] = (l.tier_record.get("kills_total", 0) as int) + 1
	var by_role: Dictionary = l.tier_record.get_or_add("kills_by_role", {})
	by_role[role] = (by_role.get(role, 0) as int) + 1
	if phantom:
		add_to_loop(&"phantoms_killed", 1)


## Rules §8ж.6: the first brute of the tier - the room it came into, when.
func on_enemy_spawned(enemy: Node3D) -> void:
	var tier := l.tier_record
	if tier.is_empty() or l.room_now.is_empty() or l.is_finished() or not is_instance_valid(enemy):
		return
	if (tier.get("first_brute_room", 0) as int) > 0 or Phantom.is_phantom(enemy) or enemy.get(&"role") != &"brute":
		return
	tier["first_brute_room"] = l.room_number
	tier["first_brute_sec"] = HUNDREDTHS.of(l.clock_sec)
