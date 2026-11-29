## The log of one run for the playtest: one JSON file per run, written again
## after every room and when the run ends (death, victory, a restart, the window
## closed). It only listens: to the run director, the drum controller, Events
## and Tuning.
##
## Where the file goes: `directory` when it is set; otherwise `logs` next to the
## exe in a built game and `.logs/runs` of the repository when the game runs
## from its sources. A headless run with no `directory` writes nothing.
##
## Numbers in the file are plain JSON numbers, seconds are game seconds, levels,
## rooms and chambers are numbered from 1 as in the rules. The format is in
## snapshot(). Rules: docs/features/drum-brawl/design.md, section 12.
class_name RunLog
extends Node

## Goes up whenever a key of the file changes its meaning or goes away.
const FORMAT_VERSION := 1
const FILE_NAME := "run_%s_seed%d%s.json"
const BUILD_FOLDER := "logs"
const SOURCE_FOLDER := "runs"
## How a kill or a hit is filed, by HitInfo.kind (rules, section 12.5). A fall
## down the shaft keeps the kind of what sent the enemy there; the finisher is a
## punch, the ticks of the arson module are the drum.
const SOURCES: Dictionary[StringName, String] = {
	HitInfo.KIND_MELEE: "punch",
	HitInfo.KIND_THROW: "throw",
	HitInfo.KIND_DRUM: "drum",
}
## Anything else that hurts an enemy. No such hit exists in the rules: a number
## here is a bug to look at.
const SOURCE_OTHER := "other"
const SHAFT_TAG := &"shaft"
const MODE_NAMES: Array[String] = ["roulette", "revolver"]
## Glitch tiers (rules, section 6): below 40, 40-69, 70 and above.
const TIER_NAMES: Array[String] = ["low", "mid", "high"]
## Door kinds that are a choice of the player (Events.door_taken).
const CHOICE_DOORS: Array[StringName] = [&"fight", &"rest"]
const OUTCOME_RUNNING := "running"
const OUTCOME_VICTORY := "victory"
const OUTCOME_DEATH := "death"
const OUTCOME_RESTART := "restart"
## The game was closed (the window, Q in the pause menu) or the scene went away.
const OUTCOME_QUIT := "quit"

## The label of the player, typed into the debug HUD. Static: it outlives the
## scene reload between runs. Written into the header at every save.
static var player_label: String = ""

## The folder of the file. Empty: the default one in a window, no file headless.
## Set after the run began, the file is started then with everything so far.
var directory: String = "":
	set(value):
		directory = value
		if _started and _path.is_empty():
			_path = _make_path()
			_write()

var _director: Node
var _drum: DrumController
var _health: Health

var _started: bool = false
var _finished: bool = false
var _path: String = ""
var _stamp: String = ""
var _seed: int = 0
var _header: Dictionary = {}
var _rooms: Array[Dictionary] = []
## The room in progress; empty between runs.
var _room: Dictionary = {}
var _events: Array[Dictionary] = []
var _result: Dictionary = {}

## Game seconds since the run started, and inside the room.
var _clock: float = 0.0
var _room_clock: float = 0.0
var _psychosis_sum: float = 0.0
## Seconds the drum has been able to fire since its last action.
var _ready_time: float = 0.0
var _level: int = 0
var _room_number: int = 0
var _drops_on_level: int = 0
## Module id -> which drop of the level it was.
var _drop_numbers: Dictionary[StringName, int] = {}
## Module id -> how many times the install screen was opened for it.
var _offers: Dictionary[StringName, int] = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_finish(OUTCOME_QUIT)


func _exit_tree() -> void:
	# A restart has ended the run already; nothing else takes the scene away
	# but quitting (Q in the pause menu quits without a close request).
	_finish(OUTCOME_QUIT)


func _physics_process(delta: float) -> void:
	advance(delta)


## One step of game time: the clocks of the run and the room, psychosis over
## time and how long the drum has been ready to fire.
func advance(delta: float) -> void:
	if not _started or _finished or delta <= 0.0:
		return
	_clock += delta
	if _room.is_empty():
		return
	_room_clock += delta
	var psychosis := _psychosis()
	_psychosis_sum += psychosis * delta
	_room["psychosis_peak"] = maxf(_room["psychosis_peak"], psychosis)
	if is_instance_valid(_drum) and _drum.can_act():
		_ready_time += delta


## Whose run is logged. `director` is the RunDirector (its signals room_started,
## run_ended, restart_requested and install_offered are used, and `run`,
## room_info(), summary() when they are there); `drum` and `player` may be null.
## Call it once, before or after the run begins: a room in progress is picked up.
func setup(director: Node, drum: DrumController, player: Node3D) -> void:
	_director = director
	_drum = drum
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	_connect_director(&"room_started", _on_room_started)
	_connect_director(&"run_ended", _on_run_ended)
	_connect_director(&"restart_requested", _on_restart_requested)
	_connect_director(&"install_offered", _on_install_offered)
	Events.enemy_died.connect(_on_enemy_died)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.player_hit.connect(_on_player_hit)
	Events.grab_started.connect(_on_grab_started)
	Events.enemy_thrown.connect(_on_enemy_thrown)
	Events.throw_hit.connect(_on_throw_hit)
	Events.drum_fired.connect(_on_drum_fired)
	Events.drum_spun.connect(_on_drum_spun)
	Events.door_taken.connect(_on_door_taken)
	Events.module_dropped.connect(_on_module_dropped)
	Events.module_resolved.connect(_on_module_resolved)
	Tuning.base_changed.connect(_on_base_changed)
	Tuning.registered.connect(_on_key_registered)
	if drum != null:
		drum.attempted.connect(_on_attempted)
	if director != null and director.get(&"run") != null and director.has_method(&"room_info"):
		var info: Variant = director.call(&"room_info")
		if info is Dictionary and not (info as Dictionary).is_empty():
			_on_room_started(info)


## The folder run logs go to when `directory` is not set.
static func default_dir() -> String:
	return Tuning.storage_dir().path_join(BUILD_FOLDER if OS.has_feature("template") else SOURCE_FOLDER)


## The file of this run; empty when nothing is written.
func file_path() -> String:
	return _path


## The log as it is written:
##   header: format_version, started_at, player_label, seed, drum_enabled,
##     drum_mode ("roulette" / "revolver"), peek, tuning_changed [{key, value,
##     default}] (a value loaded from tuning.cfg joins when its key is first read)
##   rooms: [{level, room, kind ("fight" / "rest"), choice, finished, duration_sec,
##     kills {punch, throw, drum, other}, shaft_kills {same keys, a part of kills},
##     damage_dealt {same keys, overkill included}, grabs, throws, throw_hits,
##     damage_taken, hits_taken, psychosis_avg (over time), psychosis_peak,
##     shots, misfires, glitches, glitches_by_tier {low, mid, high}, clicks, spins,
##     clicks_under_hammer / spins_under_hammer [{chamber, content, module}],
##     fire_delays_sec [...], q_presses / r_presses {with_enemies, without_enemies}}]
##   events: [{type, time_sec, level, room, ...}] with type "door" (choice, hp,
##     psychosis), "module_dropped" (module, number_on_level), "module" (module,
##     action: install / scrap / leave / limit, chamber, number_on_level, offers:
##     how many times the install screen was opened for it), "tuning" (key,
##     value), "death" (killer)
##   result: outcome ("victory", "death", "restart", "quit"; "running" while the
##     run goes on), level, room, run_time_sec and what the director's summary
##     gives (fight_time_sec, kills, scrap, rest_taken, killer).
func snapshot() -> Dictionary:
	var header := _header.duplicate(true)
	header["player_label"] = player_label
	var rooms: Array[Dictionary] = []
	for room in _rooms:
		rooms.append(room)
	if not _room.is_empty():
		rooms.append(_room_record(false))
	var result := _result.duplicate()
	if result.is_empty():
		result = {"outcome": OUTCOME_RUNNING, "level": _level, "room": _room_number, "run_time_sec": _round(_clock)}
	return {
		"header": header,
		"rooms": rooms,
		"events": _events.duplicate(true),
		"result": result,
	}


## Writes the file now.
func flush() -> void:
	_write()


# --- the run ---------------------------------------------------------------------

func _begin_run() -> void:
	_started = true
	_finished = false
	_clock = 0.0
	_rooms = []
	_events = []
	_result = {}
	_level = 0
	_seed = 0
	var run: Variant = _director.get(&"run") if _director != null else null
	if run is RunState:
		_seed = (run as RunState).run_seed
	var now := Time.get_datetime_dict_from_system()
	_stamp = "%04d%02d%02d_%02d%02d%02d" % [
		now["year"], now["month"], now["day"], now["hour"], now["minute"], now["second"],
	]
	var changed: Array[Dictionary] = []
	for entry in Tuning.changed_values():
		changed.append(_tuning_entry(entry["key"], entry["value"], entry["default"]))
	_header = {
		"format_version": FORMAT_VERSION,
		"started_at": "%04d-%02d-%02dT%02d:%02d:%02d" % [
			now["year"], now["month"], now["day"], now["hour"], now["minute"], now["second"],
		],
		"player_label": player_label,
		"seed": _seed,
		"drum_enabled": _drum != null and _drum.is_enabled(),
		"drum_mode": MODE_NAMES[_drum.mode()] if _drum != null else MODE_NAMES[0],
		"peek": _drum != null and _drum.peek(),
		"tuning_changed": changed,
	}
	_path = _make_path()


## The file of the run: the time it started and its seed in the name.
func _make_path() -> String:
	var folder := directory
	if folder.is_empty():
		if DisplayServer.get_name() == "headless":
			return ""
		folder = default_dir()
	var path := folder.path_join(FILE_NAME % [_stamp, _seed, ""])
	var copy := 2
	# The same seed started twice within a second (R on the end screen) must not write over itself.
	while FileAccess.file_exists(path):
		path = folder.path_join(FILE_NAME % [_stamp, _seed, "_%d" % copy])
		copy += 1
	return path


func _on_room_started(info: Dictionary) -> void:
	if _finished:
		return
	if not _started:
		_begin_run()
	_close_room()
	var level: int = info.get("level", 1)
	if level != _level:
		_drops_on_level = 0
		_drop_numbers.clear()
	_level = level
	_room_number = info.get("room", 1)
	_room_clock = 0.0
	_psychosis_sum = 0.0
	_ready_time = 0.0
	_room = {
		"level": _level,
		"room": _room_number,
		"kind": String(info.get("kind", &"fight" if info.get("fight", true) else &"rest")),
		"choice": bool(info.get("choice", false)),
		"kills": _by_source(),
		"shaft_kills": _by_source(),
		"damage_dealt": _by_source(),
		"grabs": 0,
		"throws": 0,
		"throw_hits": 0,
		"damage_taken": 0.0,
		"hits_taken": 0,
		"psychosis_peak": _psychosis(),
		"shots": 0,
		"misfires": 0,
		"glitches_by_tier": _by_tier(),
		"clicks": 0,
		"spins": 0,
		"clicks_under_hammer": [],
		"spins_under_hammer": [],
		"fire_delays_sec": [],
		"q_presses": _by_presence(),
		"r_presses": _by_presence(),
	}
	_write()


func _close_room() -> void:
	if _room.is_empty():
		return
	_rooms.append(_room_record(true))
	_room = {}


## The room in progress in the shape of the file.
func _room_record(finished: bool) -> Dictionary:
	var damage: Dictionary = _room["damage_dealt"]
	var dealt := {}
	for source: String in damage:
		dealt[source] = _round(damage[source])
	var tiers: Dictionary = _room["glitches_by_tier"]
	var glitches := 0
	for tier: String in tiers:
		glitches += tiers[tier]
	var average := _psychosis_sum / _room_clock if _room_clock > 0.0 else _psychosis()
	return {
		"level": _room["level"],
		"room": _room["room"],
		"kind": _room["kind"],
		"choice": _room["choice"],
		"finished": finished,
		"duration_sec": _round(_room_clock),
		"kills": (_room["kills"] as Dictionary).duplicate(),
		"shaft_kills": (_room["shaft_kills"] as Dictionary).duplicate(),
		"damage_dealt": dealt,
		"grabs": _room["grabs"],
		"throws": _room["throws"],
		"throw_hits": _room["throw_hits"],
		"damage_taken": _round(_room["damage_taken"]),
		"hits_taken": _room["hits_taken"],
		"psychosis_avg": _round(average),
		"psychosis_peak": _round(_room["psychosis_peak"]),
		"shots": _room["shots"],
		"misfires": _room["misfires"],
		"glitches": glitches,
		"glitches_by_tier": tiers.duplicate(),
		"clicks": _room["clicks"],
		"spins": _room["spins"],
		"clicks_under_hammer": (_room["clicks_under_hammer"] as Array).duplicate(true),
		"spins_under_hammer": (_room["spins_under_hammer"] as Array).duplicate(true),
		"fire_delays_sec": (_room["fire_delays_sec"] as Array).duplicate(),
		"q_presses": (_room["q_presses"] as Dictionary).duplicate(),
		"r_presses": (_room["r_presses"] as Dictionary).duplicate(),
	}


func _on_run_ended(summary: Dictionary) -> void:
	if not _started or _finished:
		return
	var victory: bool = summary.get("victory", false)
	if not victory:
		_add_event("death", {"killer": String(summary.get("killer", ""))})
	_end(OUTCOME_VICTORY if victory else OUTCOME_DEATH, summary)


func _on_restart_requested(_run_seed: int) -> void:
	_finish(OUTCOME_RESTART)


## Closes a run nobody has ended yet: a restart, the window closed, the scene gone.
func _finish(outcome: String) -> void:
	if not _started or _finished:
		return
	var summary := {}
	if is_instance_valid(_director) and _director.get(&"run") != null and _director.has_method(&"summary"):
		var given: Variant = _director.call(&"summary")
		if given is Dictionary:
			summary = given
	_end(outcome, summary)


func _end(outcome: String, summary: Dictionary) -> void:
	_close_room()
	_result = {
		"outcome": outcome,
		"level": summary.get("level", _level),
		"room": summary.get("room", _room_number),
		"run_time_sec": _round(_clock),
	}
	if summary.has("time_sec"):
		_result["fight_time_sec"] = _round(summary["time_sec"])
	for key: String in ["kills", "scrap", "rest_taken"]:
		if summary.has(key):
			_result[key] = summary[key]
	if outcome == OUTCOME_DEATH:
		_result["killer"] = String(summary.get("killer", ""))
	_finished = true
	_write()


# --- what happens in a room -------------------------------------------------------

func _on_enemy_died(_enemy: Node3D, hit: HitInfo) -> void:
	if _room.is_empty():
		return
	var source := _source(hit)
	_room["kills"][source] += 1
	if hit.tag == SHAFT_TAG:
		_room["shaft_kills"][source] += 1


func _on_enemy_hit(_enemy: Node3D, hit: HitInfo) -> void:
	# The fall down the shaft is the death, not damage the player dealt.
	if _room.is_empty() or hit.tag == SHAFT_TAG:
		return
	_room["damage_dealt"][_source(hit)] += hit.amount


func _on_player_hit(hit: HitInfo) -> void:
	if _room.is_empty():
		return
	_room["damage_taken"] += hit.amount
	_room["hits_taken"] += 1


func _on_grab_started(_enemy: Node3D) -> void:
	_count("grabs")


func _on_enemy_thrown(_enemy: Node3D) -> void:
	_count("throws")


func _on_throw_hit(_victim: Node3D, _thrown: Node3D) -> void:
	_count("throw_hits")


func _on_drum_fired(result: Dictionary) -> void:
	if _room.is_empty():
		return
	var outcome: StringName = result.get("outcome", &"")
	if outcome == Drum.OUT_SKIP:
		_room["clicks"] += 1
		_room["clicks_under_hammer"].append(_under_hammer(result))
		return
	_room["shots"] += 1
	if outcome == Drum.OUT_MISFIRE:
		_room["misfires"] += 1
	elif outcome == Drum.OUT_GLITCH:
		var tier := clampi(result.get("tier", 0), 0, TIER_NAMES.size() - 1)
		_room["glitches_by_tier"][TIER_NAMES[tier]] += 1


func _on_drum_spun() -> void:
	if _room.is_empty():
		return
	_room["spins"] += 1
	_room["spins_under_hammer"].append(_under_hammer(_drum.last_spin if is_instance_valid(_drum) else {}))


## Every press of F, Q and R, whether the drum obeyed or not.
func _on_attempted(action: StringName, acted: bool) -> void:
	if _room.is_empty():
		return
	var presence := "with_enemies" if is_instance_valid(_drum) and _drum.combat_active else "without_enemies"
	match action:
		DrumController.ACTION_FIRE:
			if acted:
				_room["fire_delays_sec"].append(_round(_ready_time))
		DrumController.ACTION_CLICK:
			_room["q_presses"][presence] += 1
		DrumController.ACTION_SPIN:
			_room["r_presses"][presence] += 1
	if acted:
		_ready_time = 0.0


# --- events of the run ------------------------------------------------------------

func _on_door_taken(kind: StringName) -> void:
	if not CHOICE_DOORS.has(kind):
		return
	_add_event("door", {
		"choice": String(kind),
		"hp": _round(_health.hp) if is_instance_valid(_health) else 0.0,
		"psychosis": _round(_psychosis()),
	})


func _on_module_dropped(pickup: Node3D) -> void:
	var id := _module_of(pickup)
	_drops_on_level += 1
	_drop_numbers[id] = _drops_on_level
	_offers.erase(id)
	_add_event("module_dropped", {"module": String(id), "number_on_level": _drops_on_level})


func _on_install_offered(module_id: StringName) -> void:
	_offers[module_id] = _offers.get(module_id, 0) + 1


func _on_module_resolved(module_id: StringName, action: StringName, chamber: int) -> void:
	_add_event("module", {
		"module": String(module_id),
		"action": String(action),
		# 1..6 as in the rules; 0 when the module went into no chamber.
		"chamber": chamber + 1 if chamber >= 0 else 0,
		"number_on_level": _drop_numbers.get(module_id, 0),
		"offers": _offers.get(module_id, 0),
	})
	_offers.erase(module_id)


## A knob edited in the middle of the run. A spin box sends a value per step:
## one event per key and room keeps the last of them.
func _on_base_changed(key: StringName, value: float) -> void:
	if not _started or _finished:
		return
	if not _events.is_empty():
		var last := _events[_events.size() - 1]
		if last["type"] == "tuning" and last["key"] == String(key) and last["level"] == _level and last["room"] == _room_number:
			last["value"] = _round(value)
			last["time_sec"] = _round(_clock)
			return
	_add_event("tuning", {"key": String(key), "value": _round(value)})


## A key read for the first time during the run (an enemy's, when the first one
## appears) may bring a value loaded from tuning.cfg: it was the setting from the
## start, so it joins the header.
func _on_key_registered(key: StringName) -> void:
	if not _started or _finished:
		return
	var value := Tuning.base(key, 0.0)
	var default := Tuning.default_of(key)
	if is_equal_approx(value, default):
		return
	var changed: Array = _header["tuning_changed"]
	for entry: Dictionary in changed:
		if entry["key"] == String(key):
			return
	changed.append(_tuning_entry(key, value, default))
	changed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["key"] < b["key"])


# --- pieces -----------------------------------------------------------------------

func _connect_director(signal_name: StringName, handler: Callable) -> void:
	if _director == null:
		return
	if _director.has_signal(signal_name):
		_director.connect(signal_name, handler)
	else:
		push_warning("RunLog: the director has no signal `%s`" % signal_name)


func _add_event(type: String, fields: Dictionary) -> void:
	if not _started or _finished:
		return
	var event := {"type": type, "time_sec": _round(_clock), "level": _level, "room": _room_number}
	event.merge(fields)
	_events.append(event)


func _count(key: String) -> void:
	if not _room.is_empty():
		_room[key] += 1


func _source(hit: HitInfo) -> String:
	return SOURCES.get(hit.kind, SOURCE_OTHER)


static func _by_source() -> Dictionary:
	return {"punch": 0, "throw": 0, "drum": 0, SOURCE_OTHER: 0}


static func _by_tier() -> Dictionary:
	var tiers := {}
	for tier in TIER_NAMES:
		tiers[tier] = 0
	return tiers


static func _by_presence() -> Dictionary:
	return {"with_enemies": 0, "without_enemies": 0}


static func _tuning_entry(key: StringName, value: float, default: float) -> Dictionary:
	return {"key": String(key), "value": _round(value), "default": _round(default)}


## {chamber, content, module} of what a dry click or a spin left: the chamber is 1..7.
static func _under_hammer(info: Dictionary) -> Dictionary:
	var chamber: int = info.get("chamber", -1)
	return {
		"chamber": chamber + 1,
		"content": String(info.get("content", &"")),
		"module": String(info.get("module", &"")),
	}


static func _module_of(pickup: Node3D) -> StringName:
	if not is_instance_valid(pickup):
		return &""
	var id: Variant = pickup.get(&"module_id")
	return id if id is StringName else &""


func _psychosis() -> float:
	return _drum.psychosis_total() if is_instance_valid(_drum) else 0.0


static func _round(value: float) -> float:
	return roundf(value * 100.0) / 100.0


func _write() -> void:
	if _path.is_empty():
		return
	var error := DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	if error != OK:
		push_warning("RunLog: cannot make %s (%s)" % [_path.get_base_dir(), error_string(error)])
		return
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_warning("RunLog: cannot write %s (%s)" % [_path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(snapshot(), "\t", false))
	file.close()
