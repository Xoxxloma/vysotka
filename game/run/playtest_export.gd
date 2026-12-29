## The playtest record: a short JSON per run in user://playtests/, written after every room and at the run's end,
## next to the full run log - only the numbers runs and rooms are compared by. Pure: summary() turns
## RunLog.snapshot() into it, RunLog writes it; tools/playtests_to_csv.py makes CSV tables of a folder of them.
class_name PlaytestExport
extends RefCounted

const HUNDREDTHS := preload("res://core/hundredths.gd")
const RUN_SUMMARY := preload("res://run/run_summary.gd")

const FORMAT_VERSION := 1
const FOLDER := "user://playtests"
const FILE_NAME := "playtest_%s.json"
const SOURCES: Array[String] = ["punch", "throw", "drum", "other"]
const KILLS: Array[String] = ["punch", "dash_strike", "throw", "throw_env", "shaft", "wall", "drum", "friendly", "other"]
const BRUTE_ATTACKS: Array[String] = ["circle", "piston", "charge", "grab", "other"]
const USES: Array[String] = ["punch", "grab", "throw", "throw_at_enemy", "throw_into_hazard", "dash", "dash_strike"]
const DRUM_COUNTS: Array[String] = ["shots", "misfires", "overclocked", "wasted"]
## What breaks things.
const BREAK_CLASSES: Array[String] = ["small", "cover", "hazard"]
const BREAK_CAUSES: Array[String] = ["hit", "throw", "dash", "charge", "knock", "module"]
## The boss's personalities (Boss.PERSONAS).
const PERSONAS: Array[String] = ["cook", "cleaner", "concierge"]
const BREAK_COUNTS: Array[String] = ["throws_through_cover", "hazards_set_off", "covers_by_brute", "covers_before_wave2"]


## The file name for a run log file `run_<stamp>_seed<seed>.json`: the same stamp and seed.
static func file_name_for(run_log_path: String) -> String:
	var base := run_log_path.get_file().get_basename()
	return FILE_NAME % base.trim_prefix("run_")


## The record of a run (format FORMAT_VERSION): run, rooms, totals (the rooms summed) and,
## in a run of the tier, tier (tier_summary). `snapshot` is RunLog.snapshot().
static func summary(snapshot: Dictionary) -> Dictionary:
	var header: Dictionary = snapshot.get("header", {})
	var result: Dictionary = snapshot.get("result", {})
	var death := _death(snapshot.get("events", []))
	var rooms: Array[Dictionary] = []
	for room: Dictionary in snapshot.get("rooms", []):
		rooms.append(room_summary(room, death))
	var record := {
		"format_version": FORMAT_VERSION,
		"run": {
			"started_at": header.get("started_at", ""),
			"player_label": header.get("player_label", ""),
			"seed": header.get("seed", 0),
			"waves_set": header.get("waves_set", -1),
			"outcome": result.get("outcome", ""),
			"level": result.get("level", 0),
			"room": result.get("room", 0),
			"run_time_sec": result.get("run_time_sec", 0.0),
			"death": death,
			"revives": _revives(snapshot.get("events", [])),
		},
		"rooms": rooms,
		"totals": totals(rooms),
	}
	if snapshot.has("tier"):
		record["tier"] = tier_summary(snapshot["tier"])
	return record


## The tier of a run (rules §8а): its time, the forks and the way taken, the rewards
## offered and taken, the scrap, the modules (dropped and picked, seconds from the drop
## to E, the seconds of the choice before the boss and what was chosen) and the boss.
static func tier_summary(tier: Dictionary) -> Dictionary:
	var modules: Dictionary = tier.get("modules", {})
	return {
		"time_sec": HUNDREDTHS.of(float(tier.get("time_sec", 0.0))),
		"forks": tier.get("forks", []),
		"forks_taken": _forks_taken(tier.get("forks", []) as Array),
		"rewards": _rewards(tier.get("rewards", []) as Array),
		"scrap_run": int(tier.get("scrap_run", 0)),
		"scrap_meta": int(tier.get("scrap_meta", 0)),
		"modules": _modules(modules),
		"climb": _climb(tier.get("climb", {}) as Dictionary, modules),
		"choices": _choices(tier.get("choices", [])),
		"fists_at_boss": tier.get("fists_at_boss", {}),
		# Rules §8м.8: from what is bought, and all of them.
		"fists_at_boss_meta": tier.get("fists_at_boss_meta", {}),
		"fists_at_boss_all": tier.get("fists_at_boss_all", {}),
		# Rules §8в.17: the guards broken, by guard and cause.
		"guards": tier.get("guards", {}),
		# Rules §8ж.6: the kills of the tier, the first brute's room, the heal of «Нанорем».
		"kills_total": int(tier.get("kills_total", 0)),
		"kills_by_role": (tier.get("kills_by_role", {}) as Dictionary).duplicate(),
		"first_brute_room": int(tier.get("first_brute_room", 0)),
		"first_brute_sec": HUNDREDTHS.of(float(tier.get("first_brute_sec", -1.0))),
		"nanorem_healed": HUNDREDTHS.of(float(tier.get("nanorem_healed", 0.0))),
		# Rules §8м.5: the heal of «Подпитка».
		"feed_healed": HUNDREDTHS.of(float(tier.get("feed_healed", 0.0))),
		# Rules §8в.17: the health he left each tier with ({"1": hp}).
		"hp_exit": (tier.get("hp_exit", {}) as Dictionary).duplicate(),
		"boss": _boss(tier.get("boss", {}) as Dictionary),
	}


## The way taken through the forks: their taken paths joined by ">".
static func _forks_taken(forks: Array) -> String:
	var taken_paths: Array[String] = []
	for fork: Dictionary in forks:
		if str(fork.get("taken", "")) != "":
			taken_paths.append(str(fork["taken"]))
	return ">".join(taken_paths)


## The rewards of the tier: offered, taken, left untaken, taken by kind, the scrap paid, and the items.
static func _rewards(items: Array) -> Dictionary:
	var offered := 0
	var taken := 0
	var left := 0
	var by_kind := {}
	var scrap_paid := 0.0
	for item: Dictionary in items:
		var kind := str(item.get("taken", ""))
		if not (item.get("offered", []) as Array).is_empty():
			offered += 1
			if kind == "":
				left += 1
		if kind != "":
			taken += 1
			by_kind[kind] = int(by_kind.get(kind, 0)) + 1
			if kind == "scrap":
				scrap_paid += float(item.get("amount", 0.0))
	return {
		"offered": offered, "taken": taken, "left": left,
		"by_kind": by_kind, "scrap_paid": HUNDREDTHS.of(scrap_paid), "items": items,
	}


## The modules dropped in the rooms (the climb's own is in _climb): how each ended, the seconds
## from the drop to E, the seconds of every module's screen (the climb's too), and a line of them.
static func _modules(modules: Dictionary) -> Dictionary:
	var counts := {"dropped": 0, "installed": 0, "scrapped": 0, "not_picked": 0}
	var pick_sec: Array[float] = []
	var screen_sec: Array[float] = []
	var detail := PackedStringArray()
	for item: Dictionary in modules.get("items", []):
		var outcome := str(item.get("outcome", ""))
		if float(item.get("screen_sec", -1.0)) >= 0.0:
			screen_sec.append(float(item["screen_sec"]))
		if str(item.get("source", "")) == "climb":
			continue
		counts["dropped"] += 1
		match outcome:
			"installed":
				counts["installed"] += 1
				detail.append("%s@%d<%s%s" % [item["module"], int(item["chamber"]), item["replaced"],
					"+%d" % int(item["from_hammer"]) if int(item.get("from_hammer", -1)) >= 0 else ""])
			"scrap":
				counts["scrapped"] += 1
				detail.append("%s:scrap" % item["module"])
			_:
				counts["not_picked"] += 1
				detail.append("%s:left" % item["module"])
		if float(item.get("pick_sec", -1.0)) >= 0.0:
			pick_sec.append(float(item["pick_sec"]))
	return {
		"dropped": counts["dropped"],
		"installed": counts["installed"],
		"scrapped": counts["scrapped"],
		"not_picked": counts["not_picked"],
		"pick_sec": pick_sec,
		"pick_sec_mean": _mean(pick_sec),
		"screen_sec": screen_sec,
		"screen_sec_mean": _mean(screen_sec),
		"first_install_room": int(modules.get("first_install_room", 0)),
		"items": modules.get("items", []),
		"detail": "; ".join(detail),
	}


## The climb of the tier, with the module it gave and how that ended (the last one's, if more).
static func _climb(climb: Dictionary, modules: Dictionary) -> Dictionary:
	var out := climb.duplicate()
	for item: Dictionary in modules.get("items", []):
		if str(item.get("source", "")) == "climb":
			out["module"] = str(item.get("module", ""))
			out["outcome"] = str(item.get("outcome", ""))
	return out


## The boss fight: its seconds, her damage and hits by personality, her phases and turns,
## the shield, the windows, the attempts.
static func _boss(boss: Dictionary) -> Dictionary:
	var damage := _zeros(PERSONAS, 0.0)
	var hits := _zeros(PERSONAS, 0)
	for persona: String in boss.get("damage_by_persona", {}):
		damage[persona] = HUNDREDTHS.of(float(boss["damage_by_persona"][persona]))
	for persona: String in boss.get("hits_by_persona", {}):
		hits[persona] = int(boss["hits_by_persona"][persona])
	return {
		"fight_sec": HUNDREDTHS.of(float(boss.get("fight_sec", -1.0))),
		"fight_sec_so_far": HUNDREDTHS.of(float(boss.get("fight_sec_so_far", boss.get("fight_sec", -1.0)))),
		"damage_by_persona": damage,
		"hits_by_persona": hits,
		"switches": int(boss.get("switches", 0)),
		"first_persona": str(boss.get("first_persona", "")),
		"phase_sec": _phase_seconds(boss.get("phase_sec", {})),
		"phase_reached": int(boss.get("phase_reached", 1)),
		"turns": boss.get("turns", []),
		"turn_damage": _turn_damage(boss.get("turns", [])),
		"damage_by_attack": boss.get("damage_by_attack", {}),
		"shield": _shield(boss.get("shield", {})),
		"windows": boss.get("windows", {"opened": 0, "used": 0, "hits": 0, "damage": 0.0, "by_attack": {}}),
		"hastened": int(boss.get("hastened", 0)),
		"attempt": int(boss.get("attempt", 0)), "won_on_attempt": int(boss.get("won_on_attempt", 0)),
		"combos": boss.get("combos", {}),
	}


## Rules §8б.24: the choices of the tier - how many upgrades and
## augmentations were taken, the screens' mean seconds, and a line of them
## ("upgrade:karepin@3; augment:lunge@5>2", taken@room>chamber; "-" none taken).
static func _choices(items: Array) -> Dictionary:
	var counts := {"upgrade": 0, "augment": 0}
	var screen_sec: Array[float] = []
	var detail := PackedStringArray()
	for item: Dictionary in items:
		var kind := str(item.get("kind", ""))
		var taken := str(item.get("taken", ""))
		if taken != "" and counts.has(kind):
			counts[kind] += 1
		if float(item.get("screen_sec", -1.0)) >= 0.0:
			screen_sec.append(float(item["screen_sec"]))
		var chamber := int(item.get("chamber", 0))
		detail.append("%s:%s@%d%s" % [kind, taken if taken != "" else "-", int(item.get("room", 0)), ">%d" % chamber if chamber > 0 else ""])
	return {
		"upgrades": counts["upgrade"], "augments": counts["augment"],
		"screen_sec_mean": _mean(screen_sec), "detail": "; ".join(detail), "items": items,
	}


## The seconds of her three phases ("1", "2", "3"; 0 for a phase not reached).
static func _phase_seconds(phases: Dictionary) -> Dictionary:
	var out := {}
	for phase: String in ["1", "2", "3"]:
		out[phase] = HUNDREDTHS.of(float(phases.get(phase, 0.0)))
	return out


## Her damage taken in the turns of each personality, summed.
static func _turn_damage(turns: Array) -> Dictionary:
	var out := _zeros(PERSONAS, 0.0)
	for turn: Dictionary in turns:
		var who := str(turn.get("who", ""))
		out[who] = HUNDREDTHS.of(float(out.get(who, 0.0)) + float(turn.get("damage", 0.0)))
	return out


## The shield: raised, and broken by each cause (0 for none).
static func _shield(shield: Dictionary) -> Dictionary:
	var broken: Dictionary = shield.get("broken", {})
	return {
		"raised": int(shield.get("raised", 0)),
		"wave": int(broken.get("wave", 0)),
		"thrown": int(broken.get("thrown", 0)),
		"change": int(broken.get("change", 0)),
	}


## One room of the run log in the record. `death` is the run's death ({} when none).
static func room_summary(room: Dictionary, death: Dictionary = {}) -> Dictionary:
	var dealt: Dictionary = room.get("damage_dealt", {})
	var dealt_total := 0.0
	for source in SOURCES:
		var amount: float = dealt.get(source, 0.0)
		dealt_total += amount
	var kills_by := _kills_by(room.get("kills_by_method", {}) as Dictionary)
	var kills := 0
	for method: String in kills_by:
		kills += int(kills_by[method])
	var drum := _drum(room)
	var died_here := not death.is_empty() and int(death.get("level", -1)) == int(room.get("level", -2)) \
		and int(death.get("room", -1)) == int(room.get("room", -2))
	return {
		"level": room.get("level", 0),
		"room": room.get("room", 0),
		"template": room.get("template", ""),
		# The room is over, by the hero's death too; the boss of it fell.
		"finished": room.get("finished", false),
		"boss_won": room.get("boss_won", false),
		"time_sec": HUNDREDTHS.of(float(room.get("duration_sec", 0.0))),
		"damage_taken": HUNDREDTHS.of(float(room.get("damage_taken", 0.0))),
		"damage_dealt": HUNDREDTHS.of(dealt_total),
		"damage_dealt_by": _dealt_by(dealt),
		"kills": kills,
		"kills_by": kills_by,
		"drum_kill_share": HUNDREDTHS.of(float(kills_by["drum"]) / kills) if kills > 0 else -1.0,
		# The drum's misfires against its shots in the room.
		"misfire_share": HUNDREDTHS.of(float(drum["misfires"]) / drum["shots"]) if int(drum["shots"]) > 0 else -1.0,
		"died_here": died_here,
		"uses": _uses(room),
		"drum": drum,
		"brute": _brute(room),
		"breaks": _breaks(room),
		# The tier's type, the player's path, where the place came from.
		"tier_type": room.get("tier_type", ""),
		"path": room.get("path", ""),
		"place_path": room.get("place_path", ""),
		"tier_room": room.get("tier_room", 0),
		# Rules §8ж.6: the hero's health as he came in and left, the kills
		# by role, what «Нанорем» gave back here.
		"hp_enter": HUNDREDTHS.of(float(room.get("hp_enter", 0.0))),
		"hp_exit": HUNDREDTHS.of(float(room.get("hp_exit", 0.0))),
		"kills_by_role": (room.get("kills_by_role", {}) as Dictionary).duplicate(),
		"nanorem_healed": HUNDREDTHS.of(float(room.get("nanorem_healed", 0.0))),
		# Rules §8м.2, §8м.5: the damage the armour took (damage_taken is the
		# health's), the heal of «Подпитка».
		"armor_damage": HUNDREDTHS.of(float(room.get("armor_damage", 0.0))),
		"feed_healed": HUNDREDTHS.of(float(room.get("feed_healed", 0.0))),
		# Rules §8ям.5: the room's decree ("" none) and its counters -
		# tools/decree_report.py reads them.
		"decree": String(room.get("decree", "")),
		"decree_stats": (room.get("decree_stats", {}) as Dictionary).duplicate(),
		# What of his build worked here (run_log_build.gd); its perks', his own and nobody's damage are damage_dealt.
		"build": (room.get("build", {}) as Dictionary).duplicate(true),
	}


## The damage dealt by each source (SOURCES; others dropped).
static func _dealt_by(dealt: Dictionary) -> Dictionary:
	var out := {}
	for source in SOURCES:
		out[source] = HUNDREDTHS.of(float(dealt.get(source, 0.0)))
	return out


## The kills by method (KILLS): every friendly kind as "friendly", an unknown one as "other".
static func _kills_by(by_method: Dictionary) -> Dictionary:
	var kills_by := {}
	for method in KILLS:
		kills_by[method] = 0
	for method: String in by_method:
		var count := int(by_method[method])
		if method.begins_with("friendly"):
			kills_by["friendly"] += count
		elif kills_by.has(method):
			kills_by[method] += count
		else:
			kills_by["other"] += count
	return kills_by


## The hero's uses of his moves (USES): the presses where the log has them, the actions otherwise.
static func _uses(room: Dictionary) -> Dictionary:
	var actions: Dictionary = room.get("actions", {})
	var presses: Dictionary = room.get("presses", {})
	var throws_into: Dictionary = room.get("throws_into", {})
	var into_hazard := 0
	for kind: String in throws_into:
		into_hazard += int(throws_into[kind])
	return {
		"punch": int(presses.get("punch", actions.get("punch", 0))),
		"grab": int(room.get("grabs", actions.get("grab", 0))),
		"throw": int(room.get("throws", actions.get("throw", 0))),
		"throw_at_enemy": int(room.get("throw_hits", 0)),
		"throw_into_hazard": into_hazard,
		"dash": int(actions.get("dash", presses.get("dash", 0))),
		"dash_strike": int(room.get("dash_strikes", actions.get("dash_strike", 0))),
	}


## The drum in the room: its shots, those by module, the misfires, the overclocked and the wasted.
static func _drum(room: Dictionary) -> Dictionary:
	var by_module := {}
	var wasted := 0
	var shots: Array = room.get("shots", [])
	for shot: Dictionary in shots:
		if shot.get("outcome", "") == "module":
			var id := str(shot.get("module", ""))
			by_module[id] = int(by_module.get(id, 0)) + 1
		if bool(shot.get("wasted", false)):
			wasted += 1
	return {
		"shots": shots.size(),
		"by_module": by_module,
		"misfires": int(room.get("misfires", 0)),
		"overclocked": int(room.get("overclocked_shots", 0)),
		"wasted": wasted,
	}


## The numbers of the rooms summed: what a whole run did.
static func totals(rooms: Array[Dictionary]) -> Dictionary:
	var out := {
		"rooms": rooms.size(), "time_sec": 0.0, "damage_taken": 0.0, "armor_damage": 0.0, "damage_dealt": 0.0,
		"damage_dealt_by": _zeros(SOURCES, 0.0), "kills": 0, "kills_by": _zeros(KILLS, 0),
		"uses": _zeros(USES, 0), "drum": _zeros(DRUM_COUNTS, 0), "drum_by_module": {},
		"brute_hits_by": _zeros(BRUTE_ATTACKS, 0), "brute_damage_by": _zeros(BRUTE_ATTACKS, 0.0),
		"breaks_by_class": _zeros(BREAK_CLASSES, 0), "breaks_by_cause": _zeros(BREAK_CAUSES, 0), "breaks": _zeros(BREAK_COUNTS, 0),
	}
	for room in rooms:
		for key in ["time_sec", "damage_taken", "armor_damage", "damage_dealt"]:
			out[key] = HUNDREDTHS.of(float(out[key]) + float(room.get(key, 0.0)))
		out["kills"] += int(room["kills"])
		_add(out["damage_dealt_by"], room["damage_dealt_by"])
		_add(out["kills_by"], room["kills_by"])
		_add(out["uses"], room["uses"])
		var drum: Dictionary = room["drum"]
		for key in DRUM_COUNTS:
			out["drum"][key] += int(drum[key])
		_add(out["drum_by_module"], drum["by_module"])
		_add(out["brute_hits_by"], room["brute"]["hits_by"])
		_add(out["brute_damage_by"], room["brute"]["damage_by"])
		var breaks: Dictionary = room["breaks"]
		_add(out["breaks_by_class"], breaks["by_class"])
		_add(out["breaks_by_cause"], breaks["by_cause"])
		_add(out["breaks"], breaks["counts"])
	# What of his build worked over the run: in the bosses' rooms and in all the others.
	out["build"] = {
		"rooms": _builds_sum(rooms.filter(func(room: Dictionary) -> bool: return not RUN_SUMMARY.is_boss_room(room))),
		"bosses": _builds_sum(rooms.filter(RUN_SUMMARY.is_boss_room)),
	}
	var kills := int(out["kills"])
	out["drum_kill_share"] = HUNDREDTHS.of(float(out["kills_by"]["drum"]) / kills) if kills > 0 else -1.0
	return out


## The "build" of `rooms` summed, in its own shape; {} of rooms with none (a record made before it).
static func _builds_sum(rooms: Array[Dictionary]) -> Dictionary:
	var sum := {}
	for room in rooms:
		_add_deep(sum, room["build"] as Dictionary)
	return sum


## `more`'s numbers added into `sum`'s by their keys, at every depth; a word (a line's kind) stays as it is.
static func _add_deep(sum: Dictionary, more: Dictionary) -> void:
	for key: String in more:
		var value: Variant = more[key]
		if value is Dictionary:
			_add_deep(sum.get_or_add(key, {}) as Dictionary, value as Dictionary)
		elif value is float:
			sum[key] = HUNDREDTHS.of((sum.get(key, 0.0) as float) + (value as float))
		elif value is int:
			sum[key] = (sum.get(key, 0) as int) + (value as int)
		else:
			sum[key] = value


## Writes `record` to `path` (folders made). False when it could not.
static func write(path: String, record: Dictionary) -> bool:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(record, "\t", false))
	file.close()
	return true


## The brute's blows on the hero: hits and damage by attack.
static func _brute(room: Dictionary) -> Dictionary:
	var hits_by := _zeros(BRUTE_ATTACKS, 0)
	var damage_by := _zeros(BRUTE_ATTACKS, 0.0)
	var hits: Dictionary = room.get("hits_taken_by", {})
	var damage: Dictionary = room.get("damage_taken_by", {})
	for attack: String in hits:
		if attack.begins_with("brute_"):
			var name := attack.trim_prefix("brute_")
			var slot := name if hits_by.has(name) else "other"
			hits_by[slot] += int(hits[attack])
			damage_by[slot] = HUNDREDTHS.of(float(damage_by[slot]) + float(damage.get(attack, 0.0)))
	return {"hits_by": hits_by, "damage_by": damage_by}


## What broke in the room: by class and by cause, throws through a cover,
## hazards set off by a break, covers the brute's charge broke, covers broken before the
## second wave, the second the first cover broke (-1: none did).
static func _breaks(room: Dictionary) -> Dictionary:
	var by_class := _zeros(BREAK_CLASSES, 0)
	var by_cause := _zeros(BREAK_CAUSES, 0)
	var counts := _zeros(BREAK_COUNTS, 0)
	var first_cover := -1.0
	for entry: Dictionary in room.get("breaks", []):
		var klass := str(entry.get("class", ""))
		var cause := str(entry.get("cause", ""))
		if by_class.has(klass):
			by_class[klass] += 1
		if by_cause.has(cause):
			by_cause[cause] += 1
		if klass == "cover":
			if cause == "throw":
				counts["throws_through_cover"] += 1
			if cause == "charge":
				counts["covers_by_brute"] += 1
			if int(entry.get("wave", 0)) <= 1:
				counts["covers_before_wave2"] += 1
			var t := float(entry.get("t", 0.0))
			if first_cover < 0.0 or t < first_cover:
				first_cover = t
		if klass == "hazard":
			counts["hazards_set_off"] += 1
	return {"by_class": by_class, "by_cause": by_cause, "counts": counts, "first_cover_sec": HUNDREDTHS.of(first_cover) if first_cover >= 0.0 else -1.0}


## The death of the run: {killer, attack, level, room}; {} when the hero lived.
static func _death(events: Array) -> Dictionary:
	for event: Dictionary in events:
		if event.get("type", "") == "death":
			return {
				"killer": event.get("killer", ""), "attack": event.get("attack", ""),
				"level": event.get("level", 0), "room": event.get("room", 0),
				"tier_room": event.get("tier_room", 0), "tier_type": event.get("tier_type", ""),
				"wave": event.get("wave", 0),
			}
	return {}


## Every revive of the run, in order: {killer, attack, level, room, tier, hp}.
static func _revives(events: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in events:
		if event.get("type", "") == "revive":
			out.append({
				"killer": event.get("killer", ""), "attack": event.get("attack", ""), "level": event.get("level", 0),
				"room": event.get("room", 0), "tier": event.get("tier", 0), "hp": event.get("hp", 0.0),
			})
	return out


## The mean of `values`, rounded; -1 with none.
static func _mean(values: Array[float]) -> float:
	if values.is_empty():
		return -1.0
	var sum := 0.0
	for value in values:
		sum += value
	return HUNDREDTHS.of(sum / values.size())


static func _zeros(keys: Array[String], zero: Variant) -> Dictionary:
	var out := {}
	for key in keys:
		out[key] = zero
	return out


static func _add(into: Dictionary, from: Dictionary) -> void:
	for key: String in from:
		var value: Variant = from[key]
		if value is float:
			into[key] = HUNDREDTHS.of(float(into.get(key, 0.0)) + float(value))
		else:
			into[key] = int(into.get(key, 0)) + int(value)
