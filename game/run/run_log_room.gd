## The run log's room in progress (rules §12.5): its record as it opens, its counters as it goes (the keys, the
## hero's hits, the kills, the strong strike, the waves, the things and guards broken) and its record in the file's
## shape. RunLog holds it (RunLog._room); the room is RunLog.room_now. No class_name: preload("res://run/run_log_room.gd").
extends RefCounted

const DRUM := preload("res://run/run_log_drum.gd")
const HUNDREDTHS := preload("res://core/hundredths.gd")
## The keys whose every press is counted, by the name of the input action.
const PRESS_ACTIONS: Array[StringName] = [&"punch", &"grab", &"dash", &"drum_fire", &"drum_click", &"drum_spin"]

var l: RunLog
var _drum: DRUM
## Wall seconds when the room began, and that since the run began.
var _wall_start: float = 0.0
var _wall_time: float = 0.0
## Psychosis over the room's game time; §8яу.33: psychosis over the floor through the room - the time's sums.
var _psychosis_sum: float = 0.0
var _over_floor_sum: float = 0.0
## Rules §8яа.8а: psychosis's peak since the last rest room.
var _peak_since_rest: float = 0.0


func _init(host: RunLog, drum: DRUM) -> void:
	l = host
	_drum = drum


## A room begins (the run began at `run_wall_start`, wall seconds): its clock and sums anew.
func begin(run_wall_start: float) -> void:
	_wall_start = l.wall_now()
	_wall_time = _wall_start - run_wall_start
	_psychosis_sum = 0.0
	_over_floor_sum = 0.0


## One step of the room's game time at `psychosis`: its sums and its peak.
func tick(delta: float, psychosis: float) -> void:
	var drum := l.drum_controller
	_psychosis_sum += psychosis * delta
	_over_floor_sum += (drum.psychosis_over_floor() if is_instance_valid(drum) else 0.0) * delta
	l.room_now["psychosis_peak"] = maxf((l.room_now["psychosis_peak"] as float), psychosis)


## The room closes: §8яа.8а the peak since the last rest - a rest room starts it again.
func close() -> void:
	var room := l.room_now
	_peak_since_rest = 0.0 if (room.get("kind", "") as String) == "rest" else maxf(_peak_since_rest, (room["psychosis_peak"] as float))


## The room `info` (RunDirector.room_info) as it opens; `choice`: behind a door the player chose out of two.
func open(info: RoomInfo, choice: bool) -> Dictionary:
	return _opened_where(info, choice).merged(_opened_counts(info))


func _opened_where(info: RoomInfo, choice: bool) -> Dictionary:
	return {
		"level": l.level_now,
		"room": l.room_number,
		# Rules §8с.9: the room's tier.
		"tier": l.tier_now,
		# §8ш.7: a resident's room its own kind, no rest.
		"kind": "event" if info.type == Tiers.EVENT else String(info.kind if info.kind != &"" else (Tiers.FIGHT if info.fight else Tiers.REST)),
		"layout": String(info.layout),
		"template": RunLog.template_of(info),
		# The tier's type, the player's path and where the place came from.
		"tier_type": String(info.type),
		# §8с.9: tier 2's paths by their names (workshop, cable, store).
		"path": Tiers.record_path(info.path, l.tier_now),
		"place_path": Tiers.record_path(info.place_path, l.tier_now),
		"tier_room": info.tier_room,
		# Only a room behind a door the player chose out of two (none without a drum).
		"choice": choice,
		"time_sec": HUNDREDTHS.of(l.clock_sec),
		"wall_time": HUNDREDTHS.of(_wall_time),
	}


func _opened_counts(info: RoomInfo) -> Dictionary:
	var presses := {}
	for action: StringName in PRESS_ACTIONS:
		presses[String(action)] = 0
	var health := l.hero_health
	return {
		"kills": _by_source(),
		"shaft_kills": _by_source(),
		"kills_under_rage": 0,
		"damage_dealt": _by_source(),
		"presses": presses,
		"dash_strikes": 0,
		"dash_strike_hits": 0,
		"damage_taken": 0.0,
		"hits_taken": 0,
		# Rules §8ям.5: the room's decree's id ("" none) and its counters; §8ят.6: 1 a soft room of tier 1;
		# §13.11: the tier's fight track and the second it began at.
		"decree": String(info.decree), "soft": 1 if info.soft else 0, "music": String(info.music), "music_at": info.music_at,
		"decree_stats": {},
		"damage_taken_by": _by_attack(0.0),
		"hits_taken_by": _by_attack(0),
		"psychosis_peak": l.psychosis_now(),
		"shots": [],
		"misfires": 0,
		# Rules §8б.24: misfires of a passive augment's chamber; §8яу.33 the shots in a breakdown
		# (0 with break_silent 1).
		"passive_misfires": 0,
		"breakdown_shots": 0,
		"fire_delays_sec": [],
		"q_presses": _by_presence(),
		"r_presses": _by_presence(),
		"waves": [],
		# Every thing broken - {t, class, cause, wave} (wave: how many had started).
		"breaks": [],
		# §8яд.4: the strong strike's blows that came out, windups broken off by reason, presses
		# refused; §8яс.11а «Торсион»: the fist's blows with the card, the sum of its gain's shares on them (0..1 each).
		"strike": {"blows": 0, "broken": {}, "refused": 0, "torsion_blows": 0, "torsion_sum": 0.0},
		# Rules §8в.17: every guard broken - {t, guard, cause, role, elite}: the brute's armour by a shot
		# or a hazard, an elite's shield.
		"guards_broken": [],
		# Rules §8в.17: the loop - swings of the fists that hit, the charged strikes and Q's shots that
		# fired a module, §8яу.33 the overclocked ones (a passive's misfire too), the phantoms, the breakdowns.
		"swings_hit": 0,
		"loop_shots": 0,
		"overclocked_shots": 0,
		"phantoms_killed": 0,
		"breakdowns": 0,
		# Rules §8ж.6: the hero's health as he came in and its most, and the psychosis; the kills by
		# role, what «Нанорем» had given back in the run by then.
		"hp_enter": l.hp_now(), "psychosis_enter": HUNDREDTHS.of(l.psychosis_now()),
		"hp_max": HUNDREDTHS.of(health.max_hp) if is_instance_valid(health) else 0.0,
		"kills_by_role": {},
		"nanorem_from": l.run_healed(&"nanorem_healed"),
		"bosses_won_from": _bosses_won(),
		# Rules §8м.2, §8м.5: the damage the armour took here, what «Подпитка» had given back in the run by then.
		"armor_damage": 0.0,
		"feed_from": l.run_healed(&"feed_healed"),
	}


## The room in progress in the shape of the file (`finished` once it has closed).
func record(finished: bool) -> Dictionary:
	return _where(finished).merged(_taken()).merged(_drum_and_loop()).merged(_health_and_decree())


func _where(finished: bool) -> Dictionary:
	var room := l.room_now
	return {
		"level": room["level"],
		"room": room["room"],
		"tier": room.get("tier", 1),
		"kind": room["kind"],
		"layout": room["layout"],
		"template": room["template"],
		"choice": room["choice"],
		"tier_type": room.get("tier_type", ""),
		"path": room.get("path", ""),
		"place_path": room.get("place_path", ""),
		"tier_room": room.get("tier_room", 0),
		"finished": finished,
		# The boss of the room fell: `finished` says only that the room is over, a death in it too.
		"boss_won": _bosses_won() > (room.get("bosses_won_from", 0) as int),
		"time_sec": room["time_sec"],
		"wall_time": room["wall_time"],
		"duration_sec": HUNDREDTHS.of(l.room_clock),
		"wall_duration_sec": HUNDREDTHS.of(l.wall_now() - _wall_start),
	}


func _taken() -> Dictionary:
	var room := l.room_now
	var dealt: Dictionary = room["damage_dealt"]
	var taken_by: Dictionary = room["damage_taken_by"]
	return {
		"kills": (room["kills"] as Dictionary).duplicate(),
		"shaft_kills": (room["shaft_kills"] as Dictionary).duplicate(),
		"kills_under_rage": room["kills_under_rage"],
		"damage_dealt": _rounded(dealt),
		"presses": (room["presses"] as Dictionary).duplicate(),
		"dash_strikes": room["dash_strikes"],
		"dash_strike_hits": room["dash_strike_hits"],
		"damage_taken": HUNDREDTHS.of(room["damage_taken"] as float),
		"hits_taken": room["hits_taken"],
		"damage_taken_by": _rounded(taken_by),
		"hits_taken_by": (room["hits_taken_by"] as Dictionary).duplicate(),
	}


func _drum_and_loop() -> Dictionary:
	var room := l.room_now
	var clock := l.room_clock
	var drum := l.drum_controller
	return {
		"psychosis_avg": HUNDREDTHS.of(_psychosis_sum / clock if clock > 0.0 else l.psychosis_now()),
		"psychosis_peak": HUNDREDTHS.of(room["psychosis_peak"] as float),
		# Rules §8яа.8а: the floor, the peak since the last rest.
		"psychosis_floor": HUNDREDTHS.of(drum.psychosis_floor() if is_instance_valid(drum) else 0.0),
		"psychosis_peak_since_rest": HUNDREDTHS.of(maxf(_peak_since_rest, (room["psychosis_peak"] as float))),
		"shots": _drum.records(),
		"misfires": room["misfires"],
		"passive_misfires": (room.get("passive_misfires", 0) as int),
		"psychosis_over_floor_avg": HUNDREDTHS.of(_over_floor_sum / clock if clock > 0.0 else 0.0),
		"fire_delays_sec": (room["fire_delays_sec"] as Array).duplicate(),
		"drum_ready_unused_sec": _drum.ready_unused(),
		"q_presses": (room["q_presses"] as Dictionary).duplicate(),
		"r_presses": (room["r_presses"] as Dictionary).duplicate(),
		"waves": (room["waves"] as Array).duplicate(true),
		"breaks": (room.get("breaks", []) as Array).duplicate(true),
		# Rules §8в.17: the guards broken in the room - the armour by a shot or a hazard.
		"guards_broken": (room.get("guards_broken", []) as Array).duplicate(true),
		"swings_hit": (room.get("swings_hit", 0) as int),
		# §8яд.4: for the report - the strong strike's fates, the misfires by their reason, the shots by
		# their chamber's module.
		"strike": (room.get("strike", {}) as Dictionary).duplicate(true),
		"misfires_by_reason": _drum.misfires_by_reason(),
		"shots_by_module": _drum.shots_by_module(),
		"loop_shots": (room.get("loop_shots", 0) as int),
		"overclocked_shots": (room.get("overclocked_shots", 0) as int), "breakdown_shots": (room.get("breakdown_shots", 0) as int),
		"phantoms_killed": (room.get("phantoms_killed", 0) as int),
		"breakdowns": (room.get("breakdowns", 0) as int),
	}


func _health_and_decree() -> Dictionary:
	var room := l.room_now
	var decree_stats: Dictionary = room.get("decree_stats", {})
	return {
		# Rules §8ж.6: the health as he came in and as he left (now, in the room in progress), the kills by
		# role, what «Нанорем» gave back in the room.
		"hp_enter": room.get("hp_enter", 0.0), "psychosis_enter": room.get("psychosis_enter", 0.0),
		"hp_exit": l.hp_now(),
		"hp_max": room.get("hp_max", 0.0),
		"kills_by_role": (room.get("kills_by_role", {}) as Dictionary).duplicate(),
		"nanorem_healed": HUNDREDTHS.of(l.run_healed(&"nanorem_healed") - (room.get("nanorem_from", 0.0) as float)),
		# Rules §8м.2: beside damage_taken (the health's) the armour's; §8м.5 «Подпитка».
		"armor_damage": HUNDREDTHS.of(room.get("armor_damage", 0.0) as float),
		"feed_healed": HUNDREDTHS.of(l.run_healed(&"feed_healed") - (room.get("feed_from", 0.0) as float)),
		# Rules §8ям.5: its decree and the decree's counters (tools/decree_report.py).
		"decree": (room.get("decree", "") as String), "soft": (room.get("soft", 0) as int), "music": (room.get("music", "") as String), "music_at": (room.get("music_at", -1.0) as float),
		"decree_stats": _rounded(decree_stats),
	}


## Every press of the six keys while a room goes on, also the ones the game
## ignores (F on cooldown, Q and R without enemies or in the roulette).
func count_presses() -> void:
	var room := l.room_now
	if room.is_empty() or l.is_finished():
		return
	var drum := l.drum_controller
	var presence := "with_enemies" if is_instance_valid(drum) and drum.combat_active else "without_enemies"
	for action: StringName in PRESS_ACTIONS:
		if not Input.is_action_just_pressed(action):
			continue
		room["presses"][String(action)] += 1
		if action == &"drum_click":
			room["q_presses"][presence] += 1
		elif action == &"drum_spin":
			room["r_presses"][presence] += 1


## A kill in the room: by `source`, of `role` (rules §8ж.6), a phantom of psychosis (§8в.17), down the shaft, a
## punch under the rage.
func count_kill(source: String, role: String, phantom: bool, shaft: bool, raging: bool) -> void:
	var room := l.room_now
	room["kills"][source] += 1
	var by_role: Dictionary = room.get_or_add("kills_by_role", {})
	by_role[role] = (by_role.get(role, 0) as int) + 1
	if phantom:
		room["phantoms_killed"] = (room.get("phantoms_killed", 0) as int) + 1
	if shaft:
		room["shaft_kills"][source] += 1
	if raging:
		room["kills_under_rage"] += 1


## The hero hit by `attack`: `amount` of his health, `armor` of his armour (rules §8м.2: its own number; the rest
## of the record - damage_taken, by attack - is the health's).
func take_hit(attack: String, amount: float, armor: float) -> void:
	var room := l.room_now
	room["armor_damage"] = (room.get("armor_damage", 0.0) as float) + armor
	room["damage_taken"] += amount
	room["hits_taken"] += 1
	var by_damage: Dictionary = room["damage_taken_by"]
	var by_hits: Dictionary = room["hits_taken_by"]
	by_damage[attack] = (by_damage.get(attack, 0.0) as float) + amount
	by_hits[attack] = (by_hits.get(attack, 0) as int) + 1


func on_dash_struck(hits: int) -> void:
	var room := l.room_now
	if room.is_empty():
		return
	room["dash_strikes"] += 1
	if hits > 0:
		room["dash_strike_hits"] = (room["dash_strike_hits"] as int) + hits


## §8яд.4: the strong strike's blow came out.
func on_strike_struck() -> void:
	if l.room_now.is_empty():
		return
	var strike: Dictionary = l.room_now.get("strike", {})
	strike["blows"] = (strike.get("blows", 0) as int) + 1
	# §8яс.11а: «Торсион»'s share on this blow (Strike.torsion_blow; -1 none).
	var weapon := l.player_node.get_node_or_null(ModuleEffects.STRIKE_PATH) as Strike if is_instance_valid(l.player_node) else null
	if weapon != null and weapon.torsion_blow >= 0.0:
		strike["torsion_blows"] = (strike.get("torsion_blows", 0) as int) + 1
		strike["torsion_sum"] = (strike.get("torsion_sum", 0.0) as float) + weapon.torsion_blow


## §8яд.4: its windup broken off by `reason` (Strike.BREAK_*).
func on_strike_broken(reason: StringName) -> void:
	if l.room_now.is_empty():
		return
	var broken: Dictionary = (l.room_now.get("strike", {}) as Dictionary).get("broken", {})
	broken[String(reason)] = (broken.get(String(reason), 0) as int) + 1


## §8яд.4: a press refused in its pause (the dry click).
func on_strike_refused(_reason: StringName) -> void:
	if l.room_now.is_empty():
		return
	var strike: Dictionary = l.room_now.get("strike", {})
	strike["refused"] = (strike.get("refused", 0) as int) + 1


## Rules §8в.17: a guard broke - in the room's list and the tier's counts.
func on_guard_broken(enemy: Actor, guard: StringName, cause: StringName) -> void:
	if l.room_now.is_empty() or l.is_finished():
		return
	var valid := is_instance_valid(enemy)
	(l.room_now["guards_broken"] as Array).append({
		"t": HUNDREDTHS.of(l.room_clock), "guard": String(guard), "cause": String(cause),
		"role": String(enemy.role) if valid else "", "elite": valid and enemy.is_elite,
	})
	if not l.tier_record.is_empty():
		var counts: Dictionary = l.tier_record.get_or_add("guards", {})
		var of_guard: Dictionary = counts.get_or_add(String(guard), {})
		of_guard[String(cause)] = (of_guard.get(String(cause), 0) as int) + 1


## A thing of the room broke - when, of which class, from what.
func on_thing_broken(_thing: Node3D, break_class: StringName, cause: StringName) -> void:
	if l.room_now.is_empty() or l.is_finished():
		return
	(l.room_now["breaks"] as Array).append({
		"t": HUNDREDTHS.of(l.room_clock), "class": String(break_class), "cause": String(cause),
		"wave": (l.room_now["waves"] as Array).size(),
	})


func on_wave_started(index: int, _total: int) -> void:
	if l.room_now.is_empty():
		return
	var reason: Variant = l.waves_node.get(&"last_start_reason") if is_instance_valid(l.waves_node) else null
	(l.room_now["waves"] as Array).append({
		"index": index + 1,
		"t": HUNDREDTHS.of(l.clock_sec),
		"wall_time": HUNDREDTHS.of(l.wall_since_start()),
		"reason": str(reason) if reason is StringName or reason is String else "",
	})


func _by_attack(zero: Variant) -> Dictionary:
	var out := {}
	for attack: String in RunLog.ATTACKS:
		out[attack] = zero
	return out


## The bosses the run has won so far (RunState.bosses_won).
func _bosses_won() -> int:
	var run := l.director_node.run if is_instance_valid(l.director_node) else null
	return run.bosses_won if run != null else 0


## Each number of `values` rounded as the file writes it.
static func _rounded(values: Dictionary) -> Dictionary:
	var out := {}
	for key: String in values:
		out[key] = HUNDREDTHS.of(values[key] as float)
	return out


static func _by_source() -> Dictionary:
	return {"punch": 0, "throw": 0, "drum": 0, RunLog.SOURCE_ENVIRONMENT: 0, RunLog.SOURCE_OTHER: 0}


static func _by_presence() -> Dictionary:
	return {"with_enemies": 0, "without_enemies": 0}
