## The run's results the end screens show (rules §8яж, §8яж.6): one sum of the rooms' records, no count of its own,
## and the blows it keeps for them - the last one, the recent ones, the names the roles show. RunLog holds it
## (RunLog._stats). No class_name: preload("res://run/run_log_stats.gd").
extends RefCounted

const HUNDREDTHS := preload("res://core/hundredths.gd")

## §8яж.6: the hits of this many last seconds of game time are the recent ones.
const RECENT_SEC := 10.0

var l: RunLog
## Rules §8яж: the name each role's enemies show (display_name), from those that came and those that hit
## him - the summary's «who hit» names them (a rivet's shooter may be gone by then).
var _role_names: Dictionary[String, String] = {}
## §8яж.6: the last blow that took his health (an attack of the log) and the hits of the last RECENT_SEC
## of game time [{t, attack, amount}] - «Добил» and the last seconds' damage.
var _last_blow: String = ""
var _recent: Array[Dictionary] = []


func _init(host: RunLog) -> void:
	l = host


## A run begins: nothing remembered.
func begin_run() -> void:
	_role_names = {}
	_last_blow = ""
	_recent = []


## §8яж: the name `enemy`'s role shows (its display_name), kept the first time.
func name_role(enemy: Node) -> void:
	# §8яж.6: a phantom of psychosis goes by the name of the enemy it copies (its role's).
	if not is_instance_valid(enemy) or Phantom.is_phantom(enemy):
		return
	var role: Variant = enemy.get(&"role")
	var shown: Variant = enemy.get(&"display_name")
	if not (role is StringName or role is String) or not (shown is String) or (role as String).is_empty() or (shown as String).is_empty():
		return
	if not _role_names.has(role as String):
		_role_names[role as String] = (shown as String)


## §8яж.6: a blow that took `amount` of his health - the last one and the recent ones.
func remember_blow(attack: String, amount: float) -> void:
	if amount <= 0.0:
		return
	_last_blow = attack
	_recent.append({"t": l.clock_sec, "attack": attack, "amount": amount})
	while not _recent.is_empty() and (_recent[0]["t"] as float) < l.clock_sec - RECENT_SEC:
		_recent.pop_front()


## The run's results of `rooms` (the finished ones and the one in progress); the keys are RunLog.end_stats'.
func summary(rooms: Array[Dictionary]) -> Dictionary:
	var by_who: Dictionary = {}
	var total := 0.0
	var hits_total := 0
	for room: Dictionary in rooms:
		var damage: Dictionary = room.get("damage_taken_by", {})
		var hits: Dictionary = room.get("hits_taken_by", {})
		for attack: String in damage:
			var parts := RunLog.attack_parts(attack)
			_add_who(by_who, parts[0], parts[1], (damage[attack] as float), (hits.get(attack, 0) as int))
			total += (damage[attack] as float)
			hits_total += (hits.get(attack, 0) as int)
	var drum := _drum_sums(rooms)
	var shots: Dictionary = drum["shots"]
	var misfires: Dictionary = drum["misfires"]
	var broken: Dictionary = drum["broken"]
	var by_recent: Dictionary = {}
	var recent_total := 0.0
	for blow: Dictionary in _recent:
		if (blow["t"] as float) < l.clock_sec - RECENT_SEC:
			continue
		var parts := RunLog.attack_parts(blow["attack"] as String)
		_add_who(by_recent, parts[0], "", (blow["amount"] as float), 1)
		recent_total += (blow["amount"] as float)
	return {
		"last_blow": _last_blow_row(), "recent": _recent_rows(by_recent), "recent_total": HUNDREDTHS.of(recent_total), "recent_sec": RECENT_SEC,
		"damage_total": HUNDREDTHS.of(total), "hits_total": hits_total, "who": _who_rows(by_who),
		"shots": shots, "shots_total": _sum(shots),
		"misfires": misfires, "misfires_total": _sum(misfires),
		"broken": broken, "broken_total": _sum(broken),
		"psychosis_peak": HUNDREDTHS.of(drum["peak"] as float), "psychosis_floor": HUNDREDTHS.of(drum["floor"] as float),
	}


## The rooms' shots that went off by module, the misfires by reason, the strong strike's windups broken off by
## reason; psychosis's highest and its floor as it ended.
func _drum_sums(rooms: Array[Dictionary]) -> Dictionary:
	var shots: Dictionary = {}
	var misfires: Dictionary = {}
	var broken: Dictionary = {}
	var peak := 0.0
	var floor_now := 0.0
	for room: Dictionary in rooms:
		for shot: Dictionary in room.get("shots", []):
			var outcome := (shot.get("outcome", "") as String)
			if outcome == String(Drum.OUT_MODULE):
				var module := (shot.get("module", "") as String)
				shots[module] = (shots.get(module, 0) as int) + 1
			elif outcome == String(Drum.OUT_MISFIRE):
				var reason := (shot.get("misfire_reason", "") as String)
				misfires[reason] = (misfires.get(reason, 0) as int) + 1
		var strike: Dictionary = room.get("strike", {})
		var torn: Dictionary = strike.get("broken", {})
		for reason: String in torn:
			broken[reason] = (broken.get(reason, 0) as int) + (torn[reason] as int)
		peak = maxf(peak, (room.get("psychosis_peak", 0.0) as float))
		floor_now = maxf(floor_now, (room.get("psychosis_floor", 0.0) as float))
	return {"shots": shots, "misfires": misfires, "broken": broken, "peak": peak, "floor": floor_now}


## Who hit him, worst first, each one's attacks worst first.
func _who_rows(by_who: Dictionary) -> Array[Dictionary]:
	var who: Array[Dictionary] = []
	for key: String in by_who:
		var entry: Dictionary = by_who[key]
		var attacks: Array[Dictionary] = []
		var by_how: Dictionary = entry["attacks"]
		for how: String in by_how:
			var one: Dictionary = by_how[how]
			attacks.append({"how": how, "damage": HUNDREDTHS.of(one["damage"] as float), "hits": one["hits"]})
		attacks.sort_custom(_worse)
		who.append({"who": key, "name": _role_names.get(key, ""), "damage": HUNDREDTHS.of(entry["damage"] as float), "hits": entry["hits"], "attacks": attacks})
	who.sort_custom(_worse)
	return who


## §8яж.6: the last blow ({} none).
func _last_blow_row() -> Dictionary:
	if _last_blow.is_empty():
		return {}
	var last := RunLog.attack_parts(_last_blow)
	return {"who": last[0], "name": _role_names.get(last[0], ""), "how": last[1]}


## §8яж.6: the last RECENT_SEC's damage by who, worst first.
func _recent_rows(by_recent: Dictionary) -> Array[Dictionary]:
	var recent: Array[Dictionary] = []
	for key: String in by_recent:
		var row: Dictionary = by_recent[key]
		recent.append({"who": key, "name": _role_names.get(key, ""), "damage": HUNDREDTHS.of(row["damage"] as float), "hits": row["hits"]})
	recent.sort_custom(_worse)
	return recent


static func _add_who(by_who: Dictionary, who: String, how: String, damage: float, hits: int) -> void:
	# A room's record lists every attack from 0: nothing taken, no row.
	if damage <= 0.0 and hits <= 0:
		return
	var entry: Dictionary = by_who.get_or_add(who, {"damage": 0.0, "hits": 0, "attacks": {}})
	entry["damage"] = (entry["damage"] as float) + damage
	entry["hits"] = (entry["hits"] as int) + hits
	if how.is_empty():
		return
	var one: Dictionary = (entry["attacks"] as Dictionary).get_or_add(how, {"damage": 0.0, "hits": 0})
	one["damage"] = (one["damage"] as float) + damage
	one["hits"] = (one["hits"] as int) + hits


## Worst first: the bigger damage, then the more hits, then by name (a fixed order).
static func _worse(a: Dictionary, b: Dictionary) -> bool:
	if not is_equal_approx((a["damage"] as float), (b["damage"] as float)):
		return (a["damage"] as float) > (b["damage"] as float)
	if (a["hits"] as int) != (b["hits"] as int):
		return (a["hits"] as int) > (b["hits"] as int)
	return (a.get("who", a.get("how", "")) as String) < (b.get("who", b.get("how", "")) as String)


static func _sum(counts: Dictionary) -> int:
	var out := 0
	for key: Variant in counts:
		out += (counts[key] as int)
	return out
