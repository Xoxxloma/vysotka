## The playtest record (autonomous run 1, item 4): a short JSON per run in
## user://playtests/, written again after every room and when the run ends,
## next to the full run log. It holds only what the author asked to compare
## drum presets and rooms by; everything else stays in the run log.
## Pure: summary() turns RunLog.snapshot() into the record; RunLog writes it.
## tools/playtests_to_csv.py turns a folder of these files into CSV tables.
##
## Format 1:
##   run: started_at, player_label, seed, drum_preset (0-6), drum_preset_name,
##     waves_set, outcome, level, room, run_time_sec, death {killer, attack, level, room}
##     (empty when the hero did not die), revives [{killer, attack, level, room, tier, hp}]
##     (task 80: each extra life spent, his health after; [] none)
##   rooms: [{level, room, template, finished, time_sec, damage_taken,
##     damage_dealt, damage_dealt_by {punch, throw, drum, other}, kills,
##     kills_by {punch, dash_strike, throw, throw_env, shaft, wall, drum, friendly, other},
##     drum_kill_share (0..1; -1 with no kills), misfire_share (the drum's
##     misfires of its shots, 0..1; -1 with no shots), died_here,
##     uses {punch, grab, throw, throw_at_enemy, throw_into_hazard, dash, dash_strike},
##     drum {shots, by_module {id: count}, misfires, overclocked (§8яу.33), steps (Q of steps 2-3:
##       a turn, no shot), skips (the dry click of 4A), spins, wasted},
##     brute {hits_by {circle, piston, charge, grab, other}, damage_by {same}},
##     breaks {by_class {small, cover, hazard}, by_cause {hit, throw, dash, charge, knock, module},
##       counts {throws_through_cover, hazards_set_off, covers_by_brute, covers_before_wave2},
##       first_cover_sec} (task 5 §2a)}]
##   totals: the same numbers as a room, summed over the rooms (no template).
##   Task 6 (rules §8а), a run of the tier: each room also its tier_type,
##   path (the player's), place_path (where its place came from, R-36),
##   tier_room (task 14, rules §8ж.6: and hp_enter, hp_exit, kills_by_role
##   {role or "elite_<role>" or "phantom": n}, nanorem_healed); the death its
##   tier_room, tier_type, wave; and
##   tier: time_sec, forks [{room, offered [paths], taken}], forks_taken ("a>b>c"),
##     rewards {offered, taken, left, by_kind {kind: taken}, scrap_paid, items [...]},
##     scrap_run, scrap_meta, modules (rules §8а.11 after the author's review;
##     the elites' only - the one bought before the climb is in `climb`)
##     {dropped, installed, scrapped, not_picked, pick_sec [...], pick_sec_mean,
##     screen_sec [...], screen_sec_mean (-1 with none), first_install_room
##     (0: none), items [{module, source "elite"/"climb", room, outcome
##     "installed"/"scrap"/"not_picked", chamber, replaced (a module or "empty"),
##     from_hammer (-1: a drum fired at random), pick_sec, screen_sec}],
##     detail ("arson@2<wave+1; ...")}, climb {bought "module"/"hp"/"none",
##     price, scrap_before, module}, choices (task 8, rules §8б.24) {upgrades,
##     augments (taken), screen_sec_mean, detail ("upgrade:karepin@3; ..."), items
##     [{kind, room, type, offered, taken, chamber, replaced, screen_sec}]},
##     fists_at_boss {damage, tempo, product} (the upgrades' factors at her door),
##     guards {armor {shot, hazard}, shield {shot, behind, knocked}} (task 10, rules §8в.17),
##     kills_total, kills_by_role, first_brute_room (0: none), first_brute_sec
##     (-1), nanorem_healed (task 14, rules §8ж.6),
##     forks [... change ("+1 skirmish", "fight>elite": what the path did, §8б.18)],
##     boss {fight_sec (-1: not won), fight_sec_so_far,
##     damage_by_persona {cook, cleaner, concierge}, hits_by_persona {same},
##     switches, first_persona; rules §7а.11 (task 7): phase_sec {"1", "2", "3"},
##     phase_reached, turns [{who, damage, phase}], turn_damage {by persona: her
##     damage taken in its turns}, damage_by_attack {her attack's tag: the hero's
##     damage}, shield {raised, wave, thrown, change}, windows {opened, used, hits,
##     damage, by_attack}, hastened (the drum's stuns that brought a change
##     nearer), attempt (her fights so far, every launch), won_on_attempt (0: not
##     won), combos (§7а.12: {name: {started, finished, hero_damage}, singles: {count, hero_damage}})}.
class_name PlaytestExport
extends RefCounted

const FORMAT_VERSION := 1
const FOLDER := "user://playtests"
const FILE_NAME := "playtest_%s.json"
## The names of the drum presets (rules, section 3a), by `drum/preset`.
const PRESET_NAMES: Array[String] = [
	"Без барабана", "Шаг 1", "Шаг 2", "Шаг 3", "Шаг 4А — наган", "Шаг 4Б — случайно", "Концепт целиком",
]
const SOURCES: Array[String] = ["punch", "throw", "drum", "other"]
const KILLS: Array[String] = ["punch", "dash_strike", "throw", "throw_env", "shaft", "wall", "drum", "friendly", "other"]
const BRUTE_ATTACKS: Array[String] = ["circle", "piston", "charge", "grab", "other"]
const USES: Array[String] = ["punch", "grab", "throw", "throw_at_enemy", "throw_into_hazard", "dash", "dash_strike"]
const DRUM_COUNTS: Array[String] = ["shots", "misfires", "overclocked", "steps", "skips", "spins", "wasted"]
## Task 5 §2a: what breaks things.
const BREAK_CLASSES: Array[String] = ["small", "cover", "hazard"]
const BREAK_CAUSES: Array[String] = ["hit", "throw", "dash", "charge", "knock", "module"]
## Task 6: the boss's personalities (Boss.PERSONAS).
const PERSONAS: Array[String] = ["cook", "cleaner", "concierge"]
const BREAK_COUNTS: Array[String] = ["throws_through_cover", "hazards_set_off", "covers_by_brute", "covers_before_wave2"]


## The file name for a run log file `run_<stamp>_seed<seed>.json`: the same stamp and seed.
static func file_name_for(run_log_path: String) -> String:
	var base := run_log_path.get_file().get_basename()
	return FILE_NAME % base.trim_prefix("run_")


static func preset_name(preset: int) -> String:
	if preset >= 0 and preset < PRESET_NAMES.size():
		return PRESET_NAMES[preset]
	return "пресет %d" % preset


## The record of a run. `snapshot` is RunLog.snapshot().
static func summary(snapshot: Dictionary) -> Dictionary:
	var header: Dictionary = snapshot.get("header", {})
	var result: Dictionary = snapshot.get("result", {})
	var death := _death(snapshot.get("events", []))
	var rooms: Array[Dictionary] = []
	for room: Dictionary in snapshot.get("rooms", []):
		rooms.append(room_summary(room, death))
	var preset := int(header.get("drum_preset", -1))
	var record := {
		"format_version": FORMAT_VERSION,
		"run": {
			"started_at": header.get("started_at", ""),
			"player_label": header.get("player_label", ""),
			"seed": header.get("seed", 0),
			"drum_preset": preset,
			"drum_preset_name": preset_name(preset),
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


## The tier of a run (task 6, rules §8а; the lead's record): its time, the forks
## and the way taken, the rewards offered and taken, the scrap, the modules (the
## critic's three numbers: dropped and picked, seconds from the drop to E, the
## seconds of the choice before the boss and what was chosen) and the boss.
static func tier_summary(tier: Dictionary) -> Dictionary:
	var taken_paths: Array[String] = []
	for fork: Dictionary in tier.get("forks", []):
		if str(fork.get("taken", "")) != "":
			taken_paths.append(str(fork["taken"]))
	var offered := 0
	var taken := 0
	var left := 0
	var by_kind := {}
	var scrap_paid := 0.0
	for item: Dictionary in tier.get("rewards", []):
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
	var modules: Dictionary = tier.get("modules", {})
	var counts := {"dropped": 0, "installed": 0, "scrapped": 0, "not_picked": 0}
	var pick_sec: Array[float] = []
	var screen_sec: Array[float] = []
	var detail := PackedStringArray()
	var climb: Dictionary = (tier.get("climb", {}) as Dictionary).duplicate()
	for item: Dictionary in modules.get("items", []):
		var outcome := str(item.get("outcome", ""))
		if float(item.get("screen_sec", -1.0)) >= 0.0:
			screen_sec.append(float(item["screen_sec"]))
		if str(item.get("source", "")) == "climb":
			climb["module"] = str(item.get("module", ""))
			climb["outcome"] = outcome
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
	var boss: Dictionary = tier.get("boss", {})
	var damage := _zeros(PERSONAS, 0.0)
	var hits := _zeros(PERSONAS, 0)
	for persona: String in boss.get("damage_by_persona", {}):
		damage[persona] = _round(float(boss["damage_by_persona"][persona]))
	for persona: String in boss.get("hits_by_persona", {}):
		hits[persona] = int(boss["hits_by_persona"][persona])
	return {
		"time_sec": _round(float(tier.get("time_sec", 0.0))),
		"forks": tier.get("forks", []),
		"forks_taken": ">".join(taken_paths),
		"rewards": {
			"offered": offered, "taken": taken, "left": left,
			"by_kind": by_kind, "scrap_paid": _round(scrap_paid), "items": tier.get("rewards", []),
		},
		"scrap_run": int(tier.get("scrap_run", 0)),
		"scrap_meta": int(tier.get("scrap_meta", 0)),
		"modules": {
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
		},
		"climb": climb,
		"choices": _choices(tier.get("choices", [])),
		"fists_at_boss": tier.get("fists_at_boss", {}),
		# Rules §8м.8 (task 18): from what is bought, and all of them.
		"fists_at_boss_meta": tier.get("fists_at_boss_meta", {}),
		"fists_at_boss_all": tier.get("fists_at_boss_all", {}),
		# Rules §8в.17 (task 10): the guards broken, by guard and cause.
		"guards": tier.get("guards", {}),
		# Rules §8ж.6 (task 14): the kills of the tier, the first brute's room, the heal of «Нанорем».
		"kills_total": int(tier.get("kills_total", 0)),
		"kills_by_role": (tier.get("kills_by_role", {}) as Dictionary).duplicate(),
		"first_brute_room": int(tier.get("first_brute_room", 0)),
		"first_brute_sec": _round(float(tier.get("first_brute_sec", -1.0))),
		"nanorem_healed": _round(float(tier.get("nanorem_healed", 0.0))),
		# Rules §8м.5 (task 18): the heal of «Подпитка».
		"feed_healed": _round(float(tier.get("feed_healed", 0.0))),
		"boss": {
			"fight_sec": _round(float(boss.get("fight_sec", -1.0))),
			"fight_sec_so_far": _round(float(boss.get("fight_sec_so_far", boss.get("fight_sec", -1.0)))),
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
		},
	}


## Rules §8б.24 (task 8): the choices of the tier - how many upgrades and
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
		out[phase] = _round(float(phases.get(phase, 0.0)))
	return out


## Her damage taken in the turns of each personality, summed.
static func _turn_damage(turns: Array) -> Dictionary:
	var out := _zeros(PERSONAS, 0.0)
	for turn: Dictionary in turns:
		var who := str(turn.get("who", ""))
		out[who] = _round(float(out.get(who, 0.0)) + float(turn.get("damage", 0.0)))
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
	var dealt_by := {}
	var dealt_total := 0.0
	for source in SOURCES:
		var amount := float(dealt.get(source, 0.0))
		dealt_by[source] = _round(amount)
		dealt_total += amount
	var by_method: Dictionary = room.get("kills_by_method", {})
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
	var kills := 0
	for method: String in kills_by:
		kills += int(kills_by[method])
	var actions: Dictionary = room.get("actions", {})
	var presses: Dictionary = room.get("presses", {})
	var throws_into: Dictionary = room.get("throws_into", {})
	var into_hazard := 0
	for kind: String in throws_into:
		into_hazard += int(throws_into[kind])
	var uses := {
		"punch": int(presses.get("punch", actions.get("punch", 0))),
		"grab": int(room.get("grabs", actions.get("grab", 0))),
		"throw": int(room.get("throws", actions.get("throw", 0))),
		"throw_at_enemy": int(room.get("throw_hits", 0)),
		"throw_into_hazard": into_hazard,
		"dash": int(actions.get("dash", presses.get("dash", 0))),
		"dash_strike": int(room.get("dash_strikes", actions.get("dash_strike", 0))),
	}
	var by_module := {}
	var wasted := 0
	var shots: Array = room.get("shots", [])
	for shot: Dictionary in shots:
		if shot.get("outcome", "") == "module":
			var id := str(shot.get("module", ""))
			by_module[id] = int(by_module.get(id, 0)) + 1
		if bool(shot.get("wasted", false)):
			wasted += 1
	var drum := {
		"shots": shots.size(),
		"by_module": by_module,
		"misfires": int(room.get("misfires", 0)),
		"overclocked": int(room.get("overclocked_shots", 0)),
		"steps": int(room.get("steps", 0)),
		"skips": int(room.get("clicks", 0)),
		"spins": int(room.get("spins", 0)),
		"wasted": wasted,
	}
	var died_here := not death.is_empty() and int(death.get("level", -1)) == int(room.get("level", -2)) \
		and int(death.get("room", -1)) == int(room.get("room", -2))
	return {
		"level": room.get("level", 0),
		"room": room.get("room", 0),
		"template": room.get("template", ""),
		"finished": room.get("finished", false),
		"time_sec": _round(float(room.get("duration_sec", 0.0))),
		"damage_taken": _round(float(room.get("damage_taken", 0.0))),
		"damage_dealt": _round(dealt_total),
		"damage_dealt_by": dealt_by,
		"kills": kills,
		"kills_by": kills_by,
		"drum_kill_share": _round(float(kills_by["drum"]) / kills) if kills > 0 else -1.0,
		# Task 6 (the critic): the drum's misfires against its shots in the room.
		"misfire_share": _round(float(drum["misfires"]) / drum["shots"]) if int(drum["shots"]) > 0 else -1.0,
		"died_here": died_here,
		"uses": uses,
		"drum": drum,
		"brute": _brute(room),
		"breaks": _breaks(room),
		# Task 6: the tier's type, the player's path, where the place came from.
		"tier_type": room.get("tier_type", ""),
		"path": room.get("path", ""),
		"place_path": room.get("place_path", ""),
		"tier_room": room.get("tier_room", 0),
		# Task 14 (rules §8ж.6): the hero's health as he came in and left, the kills
		# by role, what «Нанорем» gave back here.
		"hp_enter": _round(float(room.get("hp_enter", 0.0))),
		"hp_exit": _round(float(room.get("hp_exit", 0.0))),
		"kills_by_role": (room.get("kills_by_role", {}) as Dictionary).duplicate(),
		"nanorem_healed": _round(float(room.get("nanorem_healed", 0.0))),
		# Task 18 (rules §8м.2, 5): the damage the armour took (damage_taken is the
		# health's), the heal of «Подпитка».
		"armor_damage": _round(float(room.get("armor_damage", 0.0))),
		"feed_healed": _round(float(room.get("feed_healed", 0.0))),
		# Rules §8ям.5 (task 31): the room's decree ("" none) and its counters -
		# tools/decree_report.py reads them.
		"decree": String(room.get("decree", "")),
		"decree_stats": (room.get("decree_stats", {}) as Dictionary).duplicate(),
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
			out[key] = _round(float(out[key]) + float(room.get(key, 0.0)))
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
	var kills := int(out["kills"])
	out["drum_kill_share"] = _round(float(out["kills_by"]["drum"]) / kills) if kills > 0 else -1.0
	return out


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
			damage_by[slot] = _round(float(damage_by[slot]) + float(damage.get(attack, 0.0)))
	return {"hits_by": hits_by, "damage_by": damage_by}


## What broke in the room (task 5 §2a): by class and by cause, throws through a cover,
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
	return {"by_class": by_class, "by_cause": by_cause, "counts": counts, "first_cover_sec": _round(first_cover) if first_cover >= 0.0 else -1.0}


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


## Task 80: every revive of the run, in order: {killer, attack, level, room, tier, hp}.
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
	return _round(sum / values.size())


static func _zeros(keys: Array[String], zero: Variant) -> Dictionary:
	var out := {}
	for key in keys:
		out[key] = zero
	return out


static func _add(into: Dictionary, from: Dictionary) -> void:
	for key: String in from:
		var value: Variant = from[key]
		if value is float:
			into[key] = _round(float(into.get(key, 0.0)) + float(value))
		else:
			into[key] = int(into.get(key, 0)) + int(value)


static func _round(value: float) -> float:
	return roundf(value * 100.0) / 100.0
