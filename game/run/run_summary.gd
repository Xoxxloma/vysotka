## A run's summary out of its RunLog record, to compare tries: one short JSON a run in `user://runs/`
## and a line of `runs.csv`, the end screen's numbers. Written by RunLog as a run ends; headless
## (the tests, the bots) only with `directory` set. No class_name (load it by its path).
extends RefCounted

const FOLDER := "user://runs"
const CSV := "runs.csv"
const FILE_NAME := "run_%s_seed%d%s.json"
## The bosses' rooms, by tier type or template.
const BOSS_TYPE := "boss"
const ROOF := "roof"
## The outcome of a run won (RunLog's).
const VICTORY := "victory"
const TOP := 3
const TOP_ATTACKS := 2
## The columns of runs.csv, in order.
const COLUMNS: Array[String] = [
	"started_at", "meta_preset", "seed", "outcome", "tier", "run_sec", "tier1_sec", "tier2_sec", "tier3_sec",
	"boss1_hp", "boss1_psychosis", "boss1_sec", "boss2_hp", "boss2_psychosis", "boss2_sec",
	"boss3_hp", "boss3_psychosis", "boss3_sec", "death_where", "death_by", "damage_total", "damage_top",
	"decrees", "upgrades", "augments", "chambers",
	# Tier 4's time last: a runs.csv begun before it keeps its columns.
	"tier4_sec",
	# §8в.17: the health he left each tier with, after the columns before them.
	"tier1_hp_exit", "tier2_hp_exit", "tier3_hp_exit", "tier4_hp_exit",
]

## The columns by tier ("tier<N><part>"): the summary's key of each part, by tier ("1": number).
const TIER_PARTS: Dictionary[String, String] = {"_sec": "tier_sec", "_hp_exit": "tier_hp_exit"}

## A test's (or a bot's) own folder; "" - FOLDER, nothing headless.
static var directory: String = ""


## The folder the summaries go to now; "" writes nothing.
static func folder() -> String:
	if directory != "":
		return directory
	return "" if DisplayServer.get_name() == "headless" else FOLDER


## The summary of a RunLog record (RunLog.snapshot()): the meta's preset and the seed; the outcome,
## the tier it ended on, each tier's seconds and the health he left it with (§8в.17); each boss's room
## (health and psychosis coming in, the fight's seconds, won or not); the death (where, by what; the top
## three damage dealers with their two worst attacks); the decrees, the upgrades and augments taken, the
## chambers at the end.
static func of(record: Dictionary) -> Dictionary:
	var header: Dictionary = record.get("header", {})
	var result: Dictionary = record.get("result", {})
	var tier: Dictionary = record.get("tier", {})
	var rooms: Array = record.get("rooms", [])
	var stats: Dictionary = result.get("stats", {})
	return {
		"started_at": str(header.get("started_at", "")),
		"meta_preset": str(header.get("meta_preset", "")),
		"meta_bought": header.get("meta_bought", {}),
		"seed": int(header.get("seed", 0)),
		"outcome": str(result.get("outcome", "")),
		"tier": int(result.get("tier", 0)),
		"run_sec": float(result.get("run_time_sec", 0.0)),
		"tier_sec": result.get("tier_sec", {}),
		"tier_hp_exit": tier.get("hp_exit", {}),
		"bosses": _bosses(rooms, str(result.get("outcome", ""))),
		"death": _death(record.get("events", []), result),
		"damage_total": float(stats.get("damage_total", 0.0)),
		"damage_top": _top(stats.get("who", [])),
		"decrees": _decrees(rooms),
		"upgrades": _taken(tier, "upgrade"),
		"augments": _taken(tier, "augment"),
		"chambers": tier.get("chambers", []),
	}


## Writes `record`'s summary: its own file and its line of runs.csv (the
## header first in a new one). The summary's file; "" with no folder.
static func write(record: Dictionary) -> String:
	var dir := folder()
	if dir.is_empty():
		return ""
	DirAccess.make_dir_recursive_absolute(dir)
	var summary := of(record)
	var stamp := str(summary["started_at"]).replace("-", "").replace(":", "").replace("T", "_")
	var path := dir.path_join(FILE_NAME % [stamp, int(summary["seed"]), ""])
	var copy := 2
	while FileAccess.file_exists(path):
		path = dir.path_join(FILE_NAME % [stamp, int(summary["seed"]), "_%d" % copy])
		copy += 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("RunSummary: cannot write %s" % path)
		return ""
	file.store_string(JSON.stringify(summary, "\t") + "\n")
	file.close()
	_append_line(dir.path_join(CSV), summary)
	return path


## The line of runs.csv of `summary` (COLUMNS).
static func csv_line(summary: Dictionary) -> String:
	var cells: Array[String] = []
	for column in COLUMNS:
		cells.append(_cell(_column(summary, column)))
	return ",".join(cells)


static func csv_header() -> String:
	return ",".join(COLUMNS)


static func _append_line(path: String, summary: Dictionary) -> void:
	var fresh := not FileAccess.file_exists(path)
	var file := FileAccess.open(path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if file == null:
		push_warning("RunSummary: cannot write %s" % path)
		return
	if fresh:
		# A UTF-8 mark: a spreadsheet reads «свой» and the names right.
		file.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
		file.store_string(csv_header() + "\n")
	else:
		file.seek_end()
	file.store_string(csv_line(summary) + "\n")
	file.close()


static func _column(summary: Dictionary, column: String) -> String:
	var bosses: Array = summary.get("bosses", [])
	for part: String in TIER_PARTS:
		if column.begins_with("tier") and column.ends_with(part):
			var by_tier: Dictionary = summary.get(TIER_PARTS[part], {})
			var at := column.trim_prefix("tier").trim_suffix(part)
			return _number(by_tier[at]) if by_tier.has(at) else ""
	if column.begins_with("boss"):
		var index := int(column.substr(4, 1)) - 1
		if index >= bosses.size():
			return ""
		var boss: Dictionary = bosses[index]
		var part := column.substr(6)
		return _number(boss.get({"hp": "hp_enter", "psychosis": "psychosis_enter", "sec": "fight_sec"}[part], ""))
	match column:
		"death_where":
			var death: Dictionary = summary.get("death", {})
			return "" if death.is_empty() else "%d.%d %s w%d" % [int(death["tier"]), int(death["room"]), death["type"], int(death["wave"])]
		"death_by":
			var death: Dictionary = summary.get("death", {})
			return "" if death.is_empty() else "%s %s" % [death["killer"], death["attack"]]
		"damage_top":
			var parts: Array[String] = []
			for entry: Dictionary in summary.get("damage_top", []):
				var attacks: Array[String] = []
				for attack: Dictionary in entry.get("attacks", []):
					attacks.append("%s %s" % [attack["how"], _number(attack["damage"])])
				parts.append("%s %s (%s)" % [entry["who"], _number(entry["damage"]), ", ".join(attacks)])
			return "; ".join(parts)
		"decrees", "upgrades", "augments", "chambers":
			var words: Array[String] = []
			for item: Variant in summary.get(column, []):
				words.append(str(item))
			return "; ".join(words)
	return _number(summary.get(column, ""))


## A number for the line: a whole one as it is (120), else to a tenth (95.5).
static func _number(value: Variant) -> String:
	if value is float:
		var tenth := snappedf(value, 0.1)
		return str(roundi(tenth)) if is_equal_approx(tenth, roundf(tenth)) else str(tenth)
	return str(value)


static func _cell(text: String) -> String:
	if text.contains(",") or text.contains("\"") or text.contains("\n"):
		return "\"%s\"" % text.replace("\"", "\"\"")
	return text


## A boss's room of the record: a tier's or the roof.
static func is_boss_room(room: Dictionary) -> bool:
	return str(room.get("tier_type", "")) == BOSS_TYPE or str(room.get("template", "")) == ROOF


## The bosses' rooms in order: {tier, boss ("trio" / "brigade" / "kadrovik" / "t3stub" / "conductor" / "roof"),
## hp_enter, psychosis_enter, fight_sec, won}. Won: the boss fell (the room's boss_won; a record without it - the run went
## on past the room), or the run was won there; a room's `finished` only says the room is over.
static func _bosses(rooms: Array, outcome: String) -> Array:
	var out: Array = []
	for index in rooms.size():
		var room: Dictionary = rooms[index]
		if not is_boss_room(room):
			continue
		var roof := str(room.get("template", "")) == ROOF
		var last := index == rooms.size() - 1
		var tier := int(room.get("tier", room.get("level", 0)))
		out.append({
			"tier": tier,
			"boss": "roof" if roof else _boss_name(tier, str(room.get("template", ""))),
			"hp_enter": float(room.get("hp_enter", 0.0)),
			"psychosis_enter": float(room.get("psychosis_enter", 0.0)),
			"fight_sec": float(room.get("duration_sec", 0.0)),
			"won": bool(room.get("boss_won", not last)) or (last and outcome == VICTORY),
		})
	return out


## The boss of `tier`'s room by its template (TierDef.boss): the Trio, the Brigade, tier 3's Kadrovik or
## its studio stub, tier 4's Conductor.
static func _boss_name(tier: int, template: String) -> String:
	var boss := Tiers.def(tier).boss.id
	return "t3stub" if boss == TierDef.KADROVIK and template == "studio" else String(boss)


## Where and by what he died: {tier, room, type, wave, killer, attack}; {} alive.
static func _death(events: Array, result: Dictionary) -> Dictionary:
	if str(result.get("outcome", "")) != "death":
		return {}
	for index in range(events.size() - 1, -1, -1):
		var event: Dictionary = events[index]
		if str(event.get("type", "")) == "death":
			return {
				"tier": int(event.get("tier", result.get("tier", 0))), "room": int(event.get("tier_room", result.get("room", 0))),
				"type": str(event.get("tier_type", "")), "wave": int(event.get("wave", 0)),
				"killer": str(event.get("killer", "")), "attack": str(event.get("attack", "")),
			}
	return {"tier": int(result.get("tier", 0)), "room": int(result.get("room", 0)), "type": "", "wave": 0, "killer": str(result.get("killer", "")), "attack": ""}


## The damage to the hero, the TOP worst by who, each with its TOP_ATTACKS worst.
static func _top(who: Array) -> Array:
	var out: Array = []
	for entry: Dictionary in who.slice(0, TOP):
		out.append({
			"who": str(entry.get("who", "")), "name": str(entry.get("name", "")),
			"damage": float(entry.get("damage", 0.0)), "attacks": (entry.get("attacks", []) as Array).slice(0, TOP_ATTACKS),
		})
	return out


## The decrees of the run's rooms in order: "<tier>.<room> <id>".
static func _decrees(rooms: Array) -> Array:
	var out: Array = []
	for room: Dictionary in rooms:
		var decree := str(room.get("decree", ""))
		if decree != "":
			out.append("%d.%d %s" % [int(room.get("tier", 0)), int(room.get("tier_room", room.get("room", 0))), decree])
	return out


## The `kind` choices taken ("upgrade" / "augment"), in order.
static func _taken(tier: Dictionary, kind: String) -> Array:
	var out: Array = []
	for item: Dictionary in tier.get("choices", []):
		if str(item.get("kind", "")) == kind and str(item.get("taken", "")) != "":
			out.append(str(item["taken"]))
	return out
