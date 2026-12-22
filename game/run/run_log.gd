## The log of one run for the playtest: one JSON file per run, written again after every room and when the run
## ends (death, victory, a restart, a session switch, the window closed). It only listens: to the run director,
## the drum controller, the wave director, the module effects, Events, Tuning, and the keys of the player
## (every press is counted, also those the game ignores). Task 63.3: a room's events in a file of their own
## beside it (run_log_profile.gd).
##
## Where the file goes: `directory` when it is set; otherwise `logs` next to the exe in a built game and
## `.logs/runs` of the repository when the game runs from its sources. A headless run with no `directory`
## writes nothing.
##
## Numbers in the file are plain JSON numbers. Game seconds (`time_sec`, `t`, `duration_sec`) stop on pause and
## slow down on hit-stop; wall seconds (`wall_time`, `wall_duration_sec`, `screen_sec`) are the clock on the
## wall, both counted from the start of the run. Levels, rooms, waves and chambers are numbered from 1 as in
## the rules. The format is in snapshot(). Rules: docs/features/drum-brawl/design.md, section 12.
class_name RunLog
extends Node

const FORMAT_VERSION := 2  # Goes up whenever a key of the file changes its meaning or goes away.
const META_PRESETS := preload("res://run/meta_presets.gd")  # Task 36.1 (no class_name): the meta's presets,
const RUN_SUMMARY := preload("res://run/run_summary.gd")  # the run's summary.
const BOSSES := preload("res://run/run_log_bosses.gd")  # Task 46 T4: the bosses' record,
const CHOICES := preload("res://run/run_log_choices.gd")  # the tier's choices'.
const LADDER := preload("res://run/run_log_ladder.gd")  # Task 58 (§8яу.46): the psychosis ladder's.
const PROFILE := preload("res://run/run_log_profile.gd")  # Task 63.3: the player's profile's counters and events.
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
## Rules §8с.13 (task 21): a hazard's own blow (the press's, no one sent the
## enemy there) - the environment, not «other».
const SOURCE_ENVIRONMENT := "environment"
## Who hit the hero and with what (D-038, E): "<role>_<attack>". The attack is
## named by the tag of the hit; untagged, by what the role has by default.
const ATTACKS: Array[String] = [
	"creep_lunge", "brute_circle", "brute_piston", "brute_charge", "shooter_rivet", "shooter_bottle", "shooter_fire",
	"pipe_jet", "barrel_blast", "panel_shock", "press_blow", "fall",
	# Rules §8т (task 21): the workshops' roles - the shock-worker's lunge, the fused's arm.
	"shock_lunge", "fused_arm",
	# Rules §8ф.3 (task 21): the Housekeeper's core's beam.
	"house_core_beam",
	# Rules §8у.14 (task 21): the Brigade's chain; §8ял.8 (task 31): its billets; §8яц.9: their fire.
	"brigade_chain", "brigade_billet", "brigade_fire", "other",
]
const ATTACK_BY_TAG: Dictionary[StringName, String] = {Brute.PISTON_TAG: "piston", Brute.CHARGE_TAG: "charge", Rivet.TAG: "rivet"}
const ATTACK_BY_ROLE: Dictionary[StringName, String] = {&"creep": "lunge", &"brute": "circle", &"shock": "lunge", &"fused": "arm", &"house_core": "beam"}
## A rivet flies on after its shooter may have died: it is the shooter's all the
## same; so are its bottle and the fire of it (D-040).
const ATTACK_RIVET := "shooter_rivet"
const ATTACK_BY_SHOOTER_TAG: Dictionary[StringName, String] = {
	Rivet.TAG: "shooter_rivet", FireBottle.BOTTLE_TAG: "shooter_bottle", FirePuddle.FIRE_TAG: "shooter_fire",
}
const ATTACK_OTHER := "other"
## What the room's hazards and the fall do to the hero (task 3), by the kind of
## the hazard (EnvTarget.TAGS).
const ATTACK_BY_HAZARD: Dictionary[StringName, String] = {
	&"pipe": "pipe_jet", &"barrel": "barrel_blast", &"panel": "panel_shock",
	# Rules §8с.13: the workshops' press.
	&"press": "press_blow",
}
const SHAFT_TAG := &"shaft"
## Glitch tiers (rules, section 6): below 40, 40-69, 70 and above.
## The settings' screen glitches in the header (Settings.GLITCH_FULL, _WEAK, _OFF).
const GLITCH_NAMES: Array[String] = ["full", "weak", "off"]
## Door kinds that are a choice of the player (Events.door_taken).
const CHOICE_DOORS: Array[StringName] = [&"fight", &"rest"]
## The keys whose every press is counted, by the name of the input action.
const PRESS_ACTIONS: Array[StringName] = [&"punch", &"grab", &"dash", &"drum_fire", &"drum_click", &"drum_spin"]
## Modules that act on enemies: a shot of one that touched nobody is wasted.
## The rage acts through the fists: wasted when the fists hit nobody under it.
const TARGETED_MODULES: Array[StringName] = [&"wave", &"heartburst", &"ram", &"uppercut", &"chain", &"arson", &"rage"]
const RAGE := &"rage"
const STIM := &"stim"
const CASING := &"casing"
const FISTS_PATH := ^"WeaponMount/Fists"
## Rules §8в.17: psychosis into the tier's curve every this many seconds of the game.
const PSYCHOSIS_EVERY := 5.0
## Module events whose decision has the number of elites ahead.
const DECISIONS: Array[StringName] = [&"install", &"scrap", &"leave"]
const OUTCOME_RUNNING := "running"
const OUTCOME_VICTORY := "victory"
const OUTCOME_DEATH := "death"
const OUTCOME_RESTART := "restart"
## The run was left for the range (main.gd).
const OUTCOME_SESSION := "session"
## The game was closed (the window, Q in the pause menu) or the scene went away.
const OUTCOME_QUIT := "quit"
## The label of the player is kept between launches in this file, next to tuning.cfg.
const LABEL_FILE := "host.cfg"
const LABEL_SECTION := "host"
const LABEL_KEY := "player_label"

## The label of the player, typed into the debug HUD. Static: it outlives the
## scene reload between runs; set_player_label() also keeps it in `label_path`.
static var player_label: String = ""
## The file the label is kept in between launches; empty: nowhere (headless).
static var label_path: String = ""
static var _label_restored: bool = false

## The folder of the file. Empty: the default one in a window, no file headless.
## Set after the run began, the file is started then with everything so far.
var directory: String = "":
	set(value):
		directory = value
		if _started and _path.is_empty():
			_path = _make_path()
			_write()
## The wall clock in seconds; empty: the engine's. Tests give their own.
var wall_clock: Callable = Callable()

## The public fields below are the parts' reads (run_log_*.gd); RunLog alone sets them.
var director_node: Node
## Task 46 T4: its parts - the record of the tiers' bosses, of the tier's choices.
var _bosses: BOSSES = BOSSES.new(self)
var _choices: CHOICES = CHOICES.new(self)
var _ladder: LADDER = LADDER.new(self)
var _profile: PROFILE = PROFILE.new(self)
var drum_controller: DrumController
var hero_health: Health
var player_node: Node3D
## Rules §8в.17: the loop's psychosis (its breakdowns), found once it is there.
var _psychosis_loop: PsychosisLoop
## The game time of the tier's next psychosis sample (§8в.17).
var _next_psychosis_at: float = 0.0
var waves_node: Node
var _effects: Node

var _started: bool = false
var _finished: bool = false
var _path: String = ""
var _stamp: String = ""
var run_seed: int = 0
var header: Dictionary = {}
var _rooms: Array[Dictionary] = []
## The room in progress; empty between runs.
## Rules §8яа.8а: psychosis's peak since the last rest room.
var _peak_since_rest: float = 0.0
var room_now: Dictionary = {}
var _events: Array[Dictionary] = []
var _result: Dictionary = {}

## Game seconds since the run started, and inside the room.
var clock_sec: float = 0.0
var room_clock: float = 0.0
## Wall seconds when the run and the room began.
var _wall_start: float = 0.0
var _room_wall_start: float = 0.0
var _psychosis_sum: float = 0.0
## §8яу.33 (task 50): psychosis over the floor through the room, the time's sum.
var _over_floor_sum: float = 0.0
## Seconds the drum has been able to fire since its last action; in the whole
## room; and the part of the latter that ended in a shot.
var _ready_time: float = 0.0
var _ready_total: float = 0.0
var _ready_shot: float = 0.0
var level_now: int = 0
## Rules §8с.9 (task 21): the tier the run is on (1 outside a tier's rooms too),
## when it began (the run's clock) and how long each tier before took ("1": s).
var _tier_now: int = 1
var _tier_from: float = 0.0
var _tier_sec: Dictionary = {}
var room_number: int = 0
## The kind of the door the next room is entered by.
var _entered_by: StringName = &""
## Module id -> the index in the room's shots of its latest shot.
var _last_shot_of: Dictionary[StringName, int] = {}
## Enemy instance id -> the index of the shot that hit it last (a fall down the
## shaft after a drum blow is that shot's kill).
var _enemy_shot: Dictionary[int, int] = {}
## The attack of the last hit the hero took (attack_of), for the death event.
var _last_attack: String = ""
## The playtest numbers of task 2, stage A (D-039): verbs, flow, roles.
var metrics := FightMetrics.new()
## Task 6 (rules §8а), the tier: its forks, rewards, modules and boss (snapshot "tier").
var tier_record: Dictionary = {}
## Rules §8л.9 (task 17): events before the run's first room (the shelter's
## purchases and reset, its door, «Фора») - the run's events begin with them.
var _early_events: Array[Dictionary] = []
## The wall clock at the hero's death: a restart after it says how long it took.
var _died_wall: float = 0.0
## Rules §8яж (A6, the author's plan 26): the name each role's enemies show
## (display_name), from those that came and those that hit him - the summary's
## «who hit» names them (a rivet's shooter may be gone by then).
var _role_names: Dictionary[String, String] = {}
## §8яж.6 (the critic's): the last blow that took his health (an attack of the
## log) and the hits of the last RECENT_SEC
## of game time [{t, attack, amount}] - «Добил» and the last seconds' damage.
var _last_blow: String = ""
var _recent: Array[Dictionary] = []
const RECENT_SEC := 10.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_finish(OUTCOME_QUIT)


func _exit_tree() -> void:
	# A restart or a session switch has ended the run already; nothing else takes
	# the scene away but quitting (Q in the pause menu quits without a close request).
	_finish(OUTCOME_QUIT)
	metrics.detach()


func _physics_process(delta: float) -> void:
	_count_presses()
	advance(delta)


## One step of game time: the clocks of the run and the room, psychosis over
## time and how long the drum has been ready to fire.
func advance(delta: float) -> void:
	if not _started or _finished or delta <= 0.0:
		return
	clock_sec += delta
	var fighting := String(room_now.get("kind", "")) == "fight" and (not is_instance_valid(drum_controller) or drum_controller.combat_active)
	metrics.tick(delta, fighting)
	if room_now.is_empty():
		return
	room_clock += delta
	_ladder.tick(delta)
	_profile.tick(delta, fighting)
	_bosses.find_missing(not tier_record.is_empty() and room_now.get("tier_type", "") == String(Tiers.BOSS))
	var psychosis := _psychosis()
	_sample_psychosis(psychosis)
	_psychosis_sum += psychosis * delta
	_over_floor_sum += (drum_controller.psychosis_over_floor() if is_instance_valid(drum_controller) else 0.0) * delta
	room_now["psychosis_peak"] = maxf(room_now["psychosis_peak"], psychosis)
	if is_instance_valid(drum_controller) and drum_controller.can_act():
		_ready_time += delta
		_ready_total += delta


## Whose run is logged. `director` is the RunDirector (its signals room_started,
## run_ended, restart_requested and state_changed are used, and
## `run`, room_info(), summary(), elites_ahead() when they are there). `drum`,
## `player`, `waves` (its last_start_reason) and `effects` (is_raging()) may be
## null. Call it once, before or after the run begins: a room in progress is
## picked up.
func setup(director: Node, drum: DrumController, player: Node3D, waves: Node = null, effects: Node = null) -> void:
	director_node = director
	drum_controller = drum
	player_node = player
	hero_health = player.get_node_or_null(^"Health") as Health if player != null else null
	waves_node = waves
	_effects = effects
	metrics.attach(player as Hero)
	# Rules §8ж.6 (task 14): the first brute of the tier, as the waves bring it.
	if waves != null and waves.has_signal(&"enemy_spawned") and not waves.is_connected(&"enemy_spawned", _on_enemy_spawned):
		waves.connect(&"enemy_spawned", _on_enemy_spawned)
	# Rules §8в.17: a swing of the fists that hit anyone (a strike out of a dash too).
	var fists := player.get_node_or_null(FISTS_PATH) as Fists if player != null else null
	if fists != null and not fists.swing_resolved.is_connected(_on_swing_resolved):
		fists.swing_resolved.connect(_on_swing_resolved)
	connect_director(&"room_started", _on_room_started)
	connect_director(&"run_ended", _on_run_ended)
	# Rules §8н.3: left mid-run for the menu - "quit" (a stand-in director may have none).
	if director_node != null and director_node.has_signal(&"run_quit"):
		director_node.connect(&"run_quit", _on_run_quit)
	connect_director(&"restart_requested", _on_restart_requested)
	# Rules §8ям.5 (task 31): the room's decree (a stand-in director may have none).
	if director_node != null and director_node.has_signal(&"decree_started"):
		director_node.connect(&"decree_started", _on_decree_started)
	_choices.listen()
	_bosses.listen()
	Events.enemy_died.connect(_on_enemy_died)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.player_hit.connect(_on_player_hit)
	Events.player_revived.connect(_on_player_revived)
	Events.player_dash_struck.connect(_on_dash_struck)
	# Plan 26, A3: an enemy put back from a wall - its own line (the night bot counts them).
	Events.enemy_unstuck.connect(_on_enemy_unstuck)
	Events.drum_fired.connect(_on_drum_fired)
	Events.door_taken.connect(_on_door_taken)
	Events.module_dropped.connect(_on_module_dropped)
	Events.wave_started.connect(_on_wave_started)
	Events.thing_broken.connect(_on_thing_broken)
	Events.guard_broken.connect(_on_guard_broken)
	# Rules §8яд.4 (task 25): the strong strike's presses' fates.
	Events.strike_struck.connect(_on_strike_struck)
	Events.strike_broken.connect(_on_strike_broken)
	Events.strike_refused.connect(_on_strike_refused)
	Tuning.base_changed.connect(_on_base_changed)
	Tuning.registered.connect(_on_key_registered)
	if director != null and director.get(&"run") != null and director.has_method(&"room_info"):
		var info: Variant = director.call(&"room_info")
		if info is Dictionary and not (info as Dictionary).is_empty():
			_on_room_started(info)


## The scene leaves the run for the range (main.gd): the run going on ends as "session".
func end_for_session() -> void:
	_finish(OUTCOME_SESSION)


## The folder run logs go to when `directory` is not set.
static func default_dir() -> String:
	return Tuning.storage_dir().path_join(BUILD_FOLDER if OS.has_feature("template") else SOURCE_FOLDER)


## The file of this run; empty when nothing is written.
func file_path() -> String:
	return _path


## The log as it is written (format 2):
##   header: format_version, started_at, player_label (fixed when the run starts; filled later only when it was
##     empty), seed, drum_enabled, tuning_changed [{key, value,
##     default}] (a value loaded from tuning.cfg joins when its key is first read), settings {shake (0-100),
##     glitches ("full" / "weak" / "off"), flicker, hit_stop} and input_device ("keyboard" / "gamepad", the last
##     touched) - the player's settings (§8н.15б)
##   rooms: [{level, room, kind ("fight" / "rest"), choice (entered by a door chosen out of two), finished,
##     time_sec, wall_time, duration_sec, wall_duration_sec, kills {punch, throw, drum, other}, shaft_kills
##     {same keys, a part of kills}, kills_under_rage (punch kills while the rage acted), damage_dealt {same
##     keys, overkill included}, presses {punch, grab, dash, drum_fire, drum_click, drum_spin} (every press),
##     dash_strikes (strikes out of a dash, D-038),
##     dash_strike_hits (enemies they hit), damage_taken, hits_taken (enemies), damage_taken_by / hits_taken_by
##     {creep_lunge, brute_circle, brute_piston, brute_charge (D-040), shooter_rivet, other, and any other
##     "<role>_<tag>"} (D-038, E; the shooter's rivets D-039), psychosis_avg (over game time), psychosis_peak,
##     shots [{t, wall_time, chamber, module, outcome ("module" / "misfire"), misfire_reason ("empty" / "tax" /
##     "passive" / "jammed" / ""), overclocked, via ("strike" / "q" / "f"), reach (m: the farthest struck),
##     targets, damage, kills, wasted}] (§8яу.33; no glitches since §8яу.1), misfires,
##     psychosis_over_floor_avg, overclocked_shots, breakdown_shots, fire_delays_sec [...] (ready with enemies -> the shot),
##     drum_ready_unused_sec (ready with enemies, no shot followed), q_presses / r_presses {with_enemies,
##     without_enemies}, waves [{index, t, wall_time, reason ("start" / "cleared" / "timeout")}], and the
##     playtest numbers of task 2, stage A (D-039, FightMetrics): kills_by_method, actions, switches,
##     punch_only_longest_sec, hits_together, hits_together_max, healers, brutes,
##     shooters, flow; and of task 14 (rules §8ж.6): hp_enter, hp_exit (the hero's health as he came in and as
##     he left; in the room in progress, now), hp_max, kills_by_role {creep, shooter, brute, support, kamikaze,
##     jumper, boss, elite_<role>, phantom}, nanorem_healed (what «Нанорем» gave back here); and of task 18
##     (rules §8м.2, 5): armor_damage (what the armour took here; damage_taken and the rest are the health's),
##     feed_healed («Подпитка»); and of task 55 (rules §8яф.11, FightMetrics): trophy_slots (the four slots as
##     he came in, "" an empty one), trophies {id: {damage, procs, healed, lost}}; and of task 56 (§8яф.17,
##     FightMetrics): crits, dash_through; and of task 63.3 (§12.7, run_log_profile.gd): held, by_tag, dash,
##     blocked, attacks, sec, swings_hit_recharging, drum_denied}]
##   tier (task 6, rules §8а): time_sec, forks, rewards, ... and of task 14 (§8ж.6): kills_total, kills_by_role,
##     first_brute_room (0: none yet), first_brute_sec (-1), nanorem_healed; of task 18 feed_healed and at the
##     boss's door (§8м.8) fists_at_boss_meta, fists_at_boss_all beside fists_at_boss; psychosis_curve [[t,
##     psychosis, floor]] every 5 s (63.3: the floor); level and t in forks, rewards, choices; boss2.throws
##   events: [{type, time_sec, wall_time, level, room, ...}] with type "door" (choice, hp, psychosis),
##     "module_dropped" (module, number_on_level), "module" (module, action: install / scrap / leave / limit,
##     chamber, number_on_level, and elites_ahead for install / scrap / leave), "tuning"
##     (key, value), "revive" (task 80: killer, attack, tier, hp after, lives_left), "death" (killer, attack: of the last hit the hero took, as in damage_taken_by;
##     enemies_within_3m, hp_lost_3s)
##   result: outcome ("victory", "death", "restart", "session", "quit" - the window closed or, §8н.3, the menu
##     mid-run; "running" while the run goes on), level, room, run_time_sec, wall_time and what the director's
##     summary gives (fight_time_sec, kills, scrap, rest_taken, killer); first_use_sec {dash_strike}
##     (-1: never); after a death restarted, and restart_after_sec (wall seconds) once the
##     player goes again.
func snapshot() -> Dictionary:
	if _started and str(header.get("player_label", "")).is_empty() and not player_label.is_empty():
		# A label typed after the start labels a run that had none.
		header["player_label"] = player_label
	var rooms: Array[Dictionary] = []
	for room in _rooms:
		rooms.append(room)
	if not room_now.is_empty():
		rooms.append(_room_record(false))
	var result := _result.duplicate()
	if result.is_empty():
		result = {
			"outcome": OUTCOME_RUNNING, "level": level_now, "room": room_number,
			"run_time_sec": to_hundredths(clock_sec), "wall_time": to_hundredths(_wall_since_start()),
		}
	var record := {
		"header": header.duplicate(true),
		"rooms": rooms,
		"events": _events.duplicate(true),
		"result": result,
	}
	if not tier_record.is_empty():
		record["tier"] = tier_snapshot()
	# Rules §8яе.8: the Host's arena's record (its waves, the copies' shots - lied or
	# not, the hero in the true zone or not -, the antennas broken, the fight's time).
	var host := host_record()
	if not host.is_empty():
		record["host"] = host
	return record


## §8яе.8: the Host's record ({} off his arena).
func host_record() -> Dictionary:
	if not is_instance_valid(director_node) or not director_node.has_method(&"in_host_arena") or not bool(director_node.call(&"in_host_arena")):
		return {}
	var host: Variant = director_node.call(&"host")
	if host == null or not is_instance_valid(host):
		return {}
	return (host.get(&"record") as Dictionary).duplicate(true)


## The tier of task 6 so far (rules §8а; the lead's record): its time, forks,
## rewards, scrap (the run's and what the meta file keeps), modules and boss.
func tier_snapshot() -> Dictionary:
	var tier := tier_record.duplicate(true)
	tier["time_sec"] = to_hundredths(clock_sec)
	var run: Variant = director_node.get(&"run") if is_instance_valid(director_node) else null
	tier["scrap_run"] = int(run.get(&"scrap")) if run != null else 0
	tier["scrap_meta"] = MetaStore.scrap()
	# Rules §8ж.6 (task 14): what «Нанорем» gave back in the tier.
	tier["nanorem_healed"] = to_hundredths(_nanorem_total())
	# Rules §8м.5 (task 18): what «Подпитка» gave back in the tier.
	tier["feed_healed"] = to_hundredths(_feed_total())
	# Rules §8б.24: the active and the passive chambers of the drum, as the tier ends.
	tier["chambers"] = _chambers_now()
	_bosses.add_so_far(tier["boss"])
	return tier


## Writes the file now.
func flush() -> void:
	_write()


# --- the label of the player ---------------------------------------------------

## Reads the label the last launch kept, once per launch. Headless: nothing.
static func restore_player_label() -> void:
	if _label_restored:
		return
	_label_restored = true
	if label_path.is_empty() and DisplayServer.get_name() != "headless":
		label_path = Tuning.storage_dir().path_join(LABEL_FILE)
	var kept := read_player_label(label_path)
	if not kept.is_empty():
		player_label = kept


## The label typed into the debug HUD; kept in `label_path` for the next launch.
static func set_player_label(text: String) -> void:
	player_label = text.strip_edges()
	if not label_path.is_empty():
		write_player_label(label_path, player_label)


static func read_player_label(path: String) -> String:
	if path.is_empty() or not FileAccess.file_exists(path):
		return ""
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return ""
	var kept: Variant = file.get_value(LABEL_SECTION, LABEL_KEY, "")
	return (kept as String).strip_edges() if kept is String else ""


static func write_player_label(path: String, label: String) -> Error:
	var file := ConfigFile.new()
	file.set_value(LABEL_SECTION, LABEL_KEY, label)
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	return file.save(path)


# --- the run ---------------------------------------------------------------------

func _begin_run() -> void:
	_started = true
	_finished = false
	clock_sec = 0.0
	_next_psychosis_at = 0.0
	metrics.begin_run()
	_profile.begin_run()
	_wall_start = wall_now()
	_rooms = []
	_events = []
	# Rules §8л.9: what came before the first room opens the run's events.
	_events.append_array(_early_events)
	_early_events.clear()
	_result = {}
	header = {}  # A key first read while the new one is built waits for it (below).
	level_now = 0
	_tier_now = 1
	_tier_from = 0.0
	_tier_sec = {}
	run_seed = 0
	_entered_by = &""
	_last_attack = ""
	_role_names = {}
	_last_blow = ""
	_recent = []
	var run: Variant = director_node.get(&"run") if director_node != null else null
	if run is RunState:
		run_seed = (run as RunState).run_seed
	var now := Time.get_datetime_dict_from_system()
	_stamp = "%04d%02d%02d_%02d%02d%02d" % [
		now["year"], now["month"], now["day"], now["hour"], now["minute"], now["second"],
	]
	header = {
		"format_version": FORMAT_VERSION,
		"started_at": "%04d-%02d-%02dT%02d:%02d:%02d" % [
			now["year"], now["month"], now["day"], now["hour"], now["minute"], now["second"],
		],
		# Fixed now: the label typed for the next player must not relabel this run.
		"player_label": player_label,
		"seed": run_seed, "meta_preset": META_PRESETS.name_now(), "meta_bought": META_PRESETS.bought_record(),  # Task 36.1б: the meta it starts with.
		"run_style": String((run as RunState).style_only) if run is RunState else "",  # §8яс.21 (task 63.2): a run of one style, "" any.
		"unlock_stage": Upgrades.LEVELS.stage(),  # Task 67: the stage of the cards' levels opened (0-4).
		"house_stage": Upgrades.LEVELS.house_stage(),  # Task 80.4: the house's growth, by the wins alone (0-4).
		"drum_enabled": drum_controller != null and drum_controller.is_enabled(),
		# Rules §8ц.5 (task 21): the house's answers to the run (kind:what).
		"house": director_node.call(&"house_answers") if director_node != null and director_node.has_method(&"house_answers") else [],
		"tuning_changed": [],  # Below, after the header's own reads.
		# Rules §8н.15б (task 19): the player's accessibility settings (their
		# modifiers are not in tuning_changed) and the device last touched.
		"settings": {
			"shake": Settings.shake(),
			"glitches": GLITCH_NAMES[clampi(Settings.glitches(), 0, GLITCH_NAMES.size() - 1)],
			"flicker": Settings.flicker(),
			"hit_stop": Settings.hit_stop(),
		},
		"input_device": Settings.last_device,
	}
	# A knob first read by the header's own reads (the cards' stage, the house's answers) with a
	# value loaded before is a setting from the start as well.
	header["tuning_changed"] = Tuning.changed_values().map(
		func(entry: Dictionary) -> Dictionary: return _tuning_entry(entry["key"], entry["value"], entry["default"]))
	_path = _make_path()


## The file of the run: the time it started and its seed in the name.
func _make_path() -> String:
	var folder := directory
	if folder.is_empty():
		if DisplayServer.get_name() == "headless":
			return ""
		folder = default_dir()
	var path := folder.path_join(FILE_NAME % [_stamp, run_seed, ""])
	var copy := 2
	# The same seed started twice within a second (R on the end screen) must not write over itself.
	while FileAccess.file_exists(path):
		path = folder.path_join(FILE_NAME % [_stamp, run_seed, "_%d" % copy])
		copy += 1
	return path


func _on_room_started(info: Dictionary) -> void:
	if _finished:
		return
	if not _started:
		_begin_run()
	_close_room()
	metrics.begin_room()
	_ladder.begin_room()
	var level: int = info.get("level", 1)
	if level != level_now:
		_choices.new_level()
	level_now = level
	# Rules §8с.9: a tier's rooms say their tier; a room with no type is counted as tier 1's.
	var tier: int = level if info.has("type") else 1
	if tier != _tier_now:
		_tier_sec[str(_tier_now)] = to_hundredths(clock_sec - _tier_from)
		_tier_now = tier
		_tier_from = clock_sec
	room_number = info.get("room", 1)
	room_clock = 0.0
	_room_wall_start = wall_now()
	_psychosis_sum = 0.0
	_over_floor_sum = 0.0
	_ready_time = 0.0
	_ready_total = 0.0
	_ready_shot = 0.0
	_last_shot_of.clear()
	_enemy_shot.clear()
	var presses := {}
	for action in PRESS_ACTIONS:
		presses[String(action)] = 0
	if info.has("type"):
		open_tier()
	# §8у.11: the Brigade's fight (tier 2's boss with t2boss/brigade 1); §8ф: the roof's;
	# the Trio's (tier 1's boss; tier 2's stand-in is a horde, §8с.1).
	var boss_room := String(info.get("type", "")) == String(Tiers.BOSS)
	var trio := boss_room and _tier_now < 2
	_bosses.begin_room(boss_room and _tier_now >= 2, String(info.get("template", "")) == String(RoofRoom.ID), trio)
	if trio and not tier_record.is_empty():
		# The director has counted this fight in the meta file by now.
		tier_record["boss"]["attempt"] = MetaStore.boss_attempts()
		_choices.add_fists_at_boss(tier_record)
	room_now = {
		"level": level_now,
		"room": room_number,
		# Rules §8с.9: the room's tier.
		"tier": _tier_now,
		# §8ш.7: a resident's room its own kind, no rest.
		"kind": "event" if info.get("type", &"") == Tiers.EVENT else String(info.get("kind", &"fight" if info.get("fight", true) else &"rest")),
		"layout": String(info.get("layout", "")),
		"template": template_of(info),
		# Task 6: the tier's type, the player's path and where the place came from (R-36).
		"tier_type": String(info.get("type", "")),
		# §8с.9: tier 2's paths by their names (workshop, cable, store).
		"path": Tiers.record_path(StringName(info.get("path", "")), _tier_now),
		"place_path": Tiers.record_path(StringName(info.get("place_path", "")), _tier_now),
		"tier_room": int(info.get("tier_room", 0)),
		# Only a room behind a door the player chose out of two (none without a drum).
		"choice": CHOICE_DOORS.has(_entered_by),
		"time_sec": to_hundredths(clock_sec),
		"wall_time": to_hundredths(_room_wall_start - _wall_start),
		"kills": _by_source(),
		"shaft_kills": _by_source(),
		"kills_under_rage": 0,
		"damage_dealt": _by_source(),
		"presses": presses,
		"dash_strikes": 0,
		"dash_strike_hits": 0,
		"damage_taken": 0.0,
		"hits_taken": 0,
		# Rules §8ям.5: the room's decree's id ("" none) and its counters.
		"decree": String(info.get("decree", "")), "soft": int(info.get("soft", 0)), "music": String(info.get("music", "")), "music_at": float(info.get("music_at", -1.0)),  # §8ят.6: 1 a soft room of tier 1; §13.11 (52): the tier's fight track and the second it began at.
		"decree_stats": {},
		"damage_taken_by": _by_attack(0.0),
		"hits_taken_by": _by_attack(0),
		"psychosis_peak": _psychosis(),
		"shots": [],
		"misfires": 0,
		# Rules §8б.24 (task 8): misfires of a passive augment's chamber; §8яу.33 the
		# shots in a breakdown (0 with break_silent 1).
		"passive_misfires": 0,
		"breakdown_shots": 0,
		"fire_delays_sec": [],
		"q_presses": _by_presence(),
		"r_presses": _by_presence(),
		"waves": [],
		# Task 5 §2a: every thing broken - {t, class, cause, wave} (wave: how many had started).
		"breaks": [],
		# §8яд.4: the strong strike's blows that came out, windups broken off by reason, presses
		# refused; §8яс.11а «Торсион»: the fist's blows with the card, the sum of its gain's shares on them (0..1 each).
		"strike": {"blows": 0, "broken": {}, "refused": 0, "torsion_blows": 0, "torsion_sum": 0.0},
		# Task 10 (rules §8в.17): every guard broken - {t, guard, cause, role, elite}:
		# the brute's armour by a shot or a hazard, an elite's shield.
		"guards_broken": [],
		# Task 10 (rules §8в.17, game-developer2): the loop - swings of the fists
		# that hit, the charged strikes and Q's shots that fired a module, §8яу.33
		# the overclocked ones (a passive's misfire too), the phantoms, the breakdowns.
		"swings_hit": 0,
		"loop_shots": 0,
		"overclocked_shots": 0,
		"phantoms_killed": 0,
		"breakdowns": 0,
		# Rules §8ж.6 (task 14): the hero's health as he came in and its most, the
		# kills by role, what «Нанорем» had given back in the run by then.
		"hp_enter": _hp(), "psychosis_enter": to_hundredths(_psychosis()),  # Task 36.1б: and the psychosis.
		"hp_max": to_hundredths(hero_health.max_hp) if is_instance_valid(hero_health) else 0.0,
		"kills_by_role": {},
		"nanorem_from": _nanorem_total(),
		# Rules §8м.2, §8м.5 (task 18): the damage the armour took here, what
		# «Подпитка» had given back in the run by then.
		"armor_damage": 0.0,
		"feed_from": _feed_total(),
	}
	_entered_by = &""
	_write()


func _close_room() -> void:
	if room_now.is_empty():
		return
	_rooms.append(_room_record(true))
	_profile.close_room()
	# §8яа.8а: the peak since the last rest - a rest room starts it again.
	_peak_since_rest = 0.0 if String(room_now.get("kind", "")) == "rest" else maxf(_peak_since_rest, room_now["psychosis_peak"])
	room_now = {}


## The room in progress in the shape of the file.
func _room_record(finished: bool) -> Dictionary:
	var damage: Dictionary = room_now["damage_dealt"]
	var dealt := {}
	for source: String in damage:
		dealt[source] = to_hundredths(damage[source])
	var shots: Array[Dictionary] = []
	for shot: Dictionary in room_now["shots"]:
		shots.append(_shot_record(shot))
	var average := _psychosis_sum / room_clock if room_clock > 0.0 else _psychosis()
	return {
		"level": room_now["level"],
		"room": room_now["room"],
		"tier": room_now.get("tier", 1),
		"kind": room_now["kind"],
		"layout": room_now["layout"],
		"template": room_now["template"],
		"choice": room_now["choice"],
		"tier_type": room_now.get("tier_type", ""),
		"path": room_now.get("path", ""),
		"place_path": room_now.get("place_path", ""),
		"tier_room": room_now.get("tier_room", 0),
		"finished": finished,
		"time_sec": room_now["time_sec"],
		"wall_time": room_now["wall_time"],
		"duration_sec": to_hundredths(room_clock),
		"wall_duration_sec": to_hundredths(wall_now() - _room_wall_start),
		"kills": (room_now["kills"] as Dictionary).duplicate(),
		"shaft_kills": (room_now["shaft_kills"] as Dictionary).duplicate(),
		"kills_under_rage": room_now["kills_under_rage"],
		"damage_dealt": dealt,
		"presses": (room_now["presses"] as Dictionary).duplicate(),
		"dash_strikes": room_now["dash_strikes"],
		"dash_strike_hits": room_now["dash_strike_hits"],
		"damage_taken": to_hundredths(room_now["damage_taken"]),
		"hits_taken": room_now["hits_taken"],
		"damage_taken_by": _rounded(room_now["damage_taken_by"]),
		"hits_taken_by": (room_now["hits_taken_by"] as Dictionary).duplicate(),
		"psychosis_avg": to_hundredths(average),
		"psychosis_peak": to_hundredths(room_now["psychosis_peak"]),
		# Rules §8яа.8а (task 22): the floor, the peak since the last rest.
		"psychosis_floor": to_hundredths(drum_controller.psychosis_floor() if is_instance_valid(drum_controller) else 0.0),
		"psychosis_peak_since_rest": to_hundredths(maxf(_peak_since_rest, room_now["psychosis_peak"])),
		"shots": shots,
		"misfires": room_now["misfires"],
		"passive_misfires": int(room_now.get("passive_misfires", 0)),
		"psychosis_over_floor_avg": to_hundredths(_over_floor_sum / room_clock if room_clock > 0.0 else 0.0),
		"fire_delays_sec": (room_now["fire_delays_sec"] as Array).duplicate(),
		"drum_ready_unused_sec": to_hundredths(maxf(_ready_total - _ready_shot, 0.0)),
		"q_presses": (room_now["q_presses"] as Dictionary).duplicate(),
		"r_presses": (room_now["r_presses"] as Dictionary).duplicate(),
		"waves": (room_now["waves"] as Array).duplicate(true),
		"breaks": (room_now.get("breaks", []) as Array).duplicate(true),
		# Rules §8в.17: the guards broken in the room - the armour by a shot or a hazard.
		"guards_broken": (room_now.get("guards_broken", []) as Array).duplicate(true),
		"swings_hit": int(room_now.get("swings_hit", 0)),
		# §8яд.4 (task 25): for the author's report - the strong strike's fates, the
		# misfires by their reason, the shots by their chamber's module.
		"strike": (room_now.get("strike", {}) as Dictionary).duplicate(true),
		"misfires_by_reason": _misfires_by_reason(),
		"shots_by_module": _shots_by_module(),
		"loop_shots": int(room_now.get("loop_shots", 0)),
		"overclocked_shots": int(room_now.get("overclocked_shots", 0)), "breakdown_shots": int(room_now.get("breakdown_shots", 0)),
		"phantoms_killed": int(room_now.get("phantoms_killed", 0)),
		"breakdowns": int(room_now.get("breakdowns", 0)),
		# Rules §8ж.6: the health as he came in and as he left (now, in the room
		# in progress), the kills by role, what «Нанорем» gave back in the room.
		"hp_enter": room_now.get("hp_enter", 0.0), "psychosis_enter": room_now.get("psychosis_enter", 0.0),
		"hp_exit": _hp(),
		"hp_max": room_now.get("hp_max", 0.0),
		"kills_by_role": (room_now.get("kills_by_role", {}) as Dictionary).duplicate(),
		"nanorem_healed": to_hundredths(_nanorem_total() - float(room_now.get("nanorem_from", 0.0))),
		# Rules §8м.2: beside damage_taken (the health's) the armour's; §8м.5 «Подпитка».
		"armor_damage": to_hundredths(float(room_now.get("armor_damage", 0.0))),
		"feed_healed": to_hundredths(_feed_total() - float(room_now.get("feed_from", 0.0))),
		# Rules §8ям.5 (task 31): its decree and the decree's counters (tools/decree_report.py).
		"decree": String(room_now.get("decree", "")), "soft": int(room_now.get("soft", 0)), "music": String(room_now.get("music", "")), "music_at": float(room_now.get("music_at", -1.0)),
		"decree_stats": _decree_stats(),
	}.merged(metrics.room_record()).merged(_ladder.room_record()).merged(_profile.room_record())


## §8ям.5: a decree began in the room in progress (as it came in, or by F1):
## its id, and its counters as they grow (Decree.counters, kept past its end).
func _on_decree_started(id: StringName) -> void:
	if room_now.is_empty():
		return
	room_now["decree"] = String(id)
	var decree: Variant = director_node.call(&"decree") if director_node != null and director_node.has_method(&"decree") else null
	room_now["decree_stats"] = (decree as Decree).counters if decree is Decree else {}


## The room's decree's counters, rounded.
func _decree_stats() -> Dictionary:
	var out := {}
	var stats: Dictionary = room_now.get("decree_stats", {})
	for key: String in stats:
		out[key] = to_hundredths(float(stats[key]))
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
		"outcome": String(shot["outcome"]),
		"misfire_reason": shot["misfire_reason"],
		# §8яу.33: overclocked, by which key (q, f; §8ящ: no strike since 16.12), the farthest target struck (m).
		"overclocked": shot.get("overclocked", false), "via": shot.get("via", ""), "reach": to_hundredths(float(shot.get("reach", 0.0))),
		"targets": targets,
		"damage": to_hundredths(shot["damage"]),
		"kills": shot["kills"],
		"wasted": wasted,
	}


func _on_run_ended(summary: Dictionary) -> void:
	if not _started or _finished:
		return
	var victory: bool = summary.get("victory", false)
	# §8ф, §8х: how the roof ended (game-developer2's finish_roof; "" by the time).
	if not tier_record.is_empty() and _bosses.on_roof() and director_node != null and director_node.has_method(&"roof_end"):
		tier_record["roof"]["end"] = String(director_node.call(&"roof_end"))
	if victory and not tier_record.is_empty() and hero_health != null:
		# Rules §8в.17: the hero's health as he leaves the tier.
		tier_record["hp_exit"] = to_hundredths(hero_health.hp)
	if not victory:
		var death := {"killer": String(summary.get("killer", "")), "attack": _last_attack}
		death.merge(metrics.death_record())
		if not tier_record.is_empty():
			# Task 6: on which room of the tier, of which type, in which wave.
			death["tier_room"] = room_number
			death["tier_type"] = String(room_now.get("tier_type", ""))
			# Rules §8с.9: the tier he died on.
			death["tier"] = _tier_now
			# The last wave the room started (the director stops the waves before it tells of the end).
			var waves: Array = room_now.get("waves", [])
			death["wave"] = int(waves[-1]["index"]) if not waves.is_empty() else 0
		add_event("death", death)
	_end(OUTCOME_VICTORY if victory else OUTCOME_DEATH, summary)


## Rules §8н.3: the run left for the menu mid-way - counted as a death, recorded
## as "quit" (no death event: nobody killed him).
func _on_run_quit(summary: Dictionary) -> void:
	if not _started or _finished:
		return
	_end(OUTCOME_QUIT, summary)


func _on_restart_requested(_run_seed: int) -> void:
	# After a death the run is over: the restart only says whether and when it came.
	if _finished and _result.get("outcome") == OUTCOME_DEATH and not _result.get("restarted", false):
		_result["restarted"] = true
		_result["restart_after_sec"] = to_hundredths(wall_now() - _died_wall)
		_write()
		return
	_finish(OUTCOME_RESTART)


## Closes a run nobody has ended yet: a restart, a session switch, the window
## closed, the scene gone.
func _finish(outcome: String) -> void:
	if not _started or _finished:
		return
	var summary := {}
	if is_instance_valid(director_node) and director_node.get(&"run") != null and director_node.has_method(&"summary"):
		var given: Variant = director_node.call(&"summary")
		if given is Dictionary:
			summary = given
	_end(outcome, summary)


func _end(outcome: String, summary: Dictionary) -> void:
	_close_room()
	_result = {
		"outcome": outcome,
		"level": summary.get("level", level_now),
		"room": summary.get("room", room_number),
		"run_time_sec": to_hundredths(clock_sec),
		"wall_time": to_hundredths(_wall_since_start()),
	}
	if summary.has("time_sec"):
		_result["fight_time_sec"] = to_hundredths(summary["time_sec"])
	# Rules §8с.9 (task 21): the tier it ended on and the time of each tier ("1": s).
	_result["tier"] = _tier_now
	var tier_sec := _tier_sec.duplicate()
	tier_sec[str(_tier_now)] = to_hundredths(clock_sec - _tier_from)
	_result["tier_sec"] = tier_sec
	# Rules §8яс.7: the cards of each style, the leading one at the first boss and at the end.
	_result["styles"] = Styles.summary(director_node.get(&"run") as RunState) if is_instance_valid(director_node) else {}
	for key: String in ["kills", "scrap", "rest_taken", "hp_fight4"]:  # §8ят.6: hp_fight4 the health entering tier 1's 4th fight.
		if summary.has(key):
			_result[key] = summary[key]
	if outcome == OUTCOME_DEATH:
		_result["killer"] = String(summary.get("killer", ""))
		_result["restarted"] = false
		_died_wall = wall_now()
	_result.merge(metrics.run_record())
	_result.merge(_ladder.run_record())
	_result["stats"] = end_stats()  # Rules §8яж (A6): the results the end screens show, the same sum.
	var host := host_record()  # Rules §8яе.8: the Host's arena's record as it ended.
	if not host.is_empty():
		_result["host"] = host
	_finished = true
	_write()
	RUN_SUMMARY.write(snapshot())  # Task 36.1б: its summary in user://runs/ and runs.csv.


# --- what happens in a room -------------------------------------------------------

## Every press of the six keys while a room goes on, also the ones the game
## ignores (F on cooldown, Q and R without enemies or in the roulette).
func _count_presses() -> void:
	if room_now.is_empty() or _finished:
		return
	var presence := "with_enemies" if is_instance_valid(drum_controller) and drum_controller.combat_active else "without_enemies"
	for action in PRESS_ACTIONS:
		if not Input.is_action_just_pressed(action):
			continue
		room_now["presses"][String(action)] += 1
		if action == &"drum_click":
			room_now["q_presses"][presence] += 1
		elif action == &"drum_spin":
			room_now["r_presses"][presence] += 1


func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	if room_now.is_empty():
		return
	var source := _source(hit)
	room_now["kills"][source] += 1
	# §8ф: an antenna of the roof broken.
	if enemy is RoofAntenna and not tier_record.is_empty():
		tier_record["roof"]["antennas_broken"] = int(tier_record["roof"]["antennas_broken"]) + 1
	# Rules §8ж.6 (task 14): the kills by role, the room's and the tier's.
	var role := role_of(enemy)
	var by_role: Dictionary = room_now.get_or_add("kills_by_role", {})
	by_role[role] = int(by_role.get(role, 0)) + 1
	if not tier_record.is_empty():
		tier_record["kills_total"] = int(tier_record.get("kills_total", 0)) + 1
		var tier_roles: Dictionary = tier_record.get_or_add("kills_by_role", {})
		tier_roles[role] = int(tier_roles.get(role, 0)) + 1
	if is_instance_valid(enemy) and Phantom.is_phantom(enemy):
		# Rules §8в.17: a phantom of psychosis killed.
		room_now["phantoms_killed"] = int(room_now.get("phantoms_killed", 0)) + 1
		_add_to_loop(&"phantoms_killed", 1)
	if hit.tag == SHAFT_TAG:
		room_now["shaft_kills"][source] += 1
	var id := enemy.get_instance_id() if is_instance_valid(enemy) else 0
	if hit.kind == HitInfo.KIND_DRUM:
		var index: int = _enemy_shot.get(id, _last_shot_of.get(hit.tag, -1))
		_credit_kill(index)
	elif hit.kind == HitInfo.KIND_MELEE and _raging():
		room_now["kills_under_rage"] += 1
		_credit_kill(_last_shot_of.get(RAGE, -1))


## How a kill is filed by role (rules §8ж.6): its role (creep, shooter, brute,
## support, kamikaze, jumper, boss), "elite_<role>" for an elite, "phantom" for a
## phantom of psychosis, "other" for one with none.
static func role_of(enemy: Node3D) -> String:
	if not is_instance_valid(enemy):
		return "other"
	if Phantom.is_phantom(enemy):
		return "phantom"
	var role: Variant = enemy.get(&"role")
	var name := String(role) if role is StringName or role is String else ""
	if name.is_empty():
		return "other"
	var elite: Variant = enemy.get(&"is_elite")
	return "elite_" + name if elite is bool and elite else name


## §8яж: the name `enemy`'s role shows (its display_name), kept the first time.
func _name_role(enemy: Node) -> void:
	# §8яж.6: a phantom of psychosis goes by the name of the enemy it copies (its role's).
	if not is_instance_valid(enemy) or Phantom.is_phantom(enemy):
		return
	var role: Variant = enemy.get(&"role")
	var shown: Variant = enemy.get(&"display_name")
	if not (role is StringName or role is String) or not (shown is String) or String(role).is_empty() or String(shown).is_empty():
		return
	if not _role_names.has(String(role)):
		_role_names[String(role)] = String(shown)


## Rules §8яж (A6, the author's plan 26): the run's results - one sum of the
## rooms' records (the finished ones and the one in progress), no count of its own:
##   damage_total (the health's), hits_total;
##   who [{who, name, damage, hits, attacks [{how, damage, hits}]}] - worst first,
##     each one's attacks worst first; `who` a role ("brute"), the Brigade
##     ("brigade", its chain "brigade_chain"), or a thing that is no enemy: one of
##     the room's hazards or the fall ("pipe_jet", "press_blow", "fall" ...),
##     nobody to blame ("other"); `name` the role's
##     display_name ("" for the others); `how` its attack's part of the log's
##     "<role>_<attack>";
##   shots {module: n} (the chambers' shots that went off),
##     shots_total; misfires {reason: n}, misfires_total; broken {reason: n} (the
##     strong strike's windup broken off), broken_total; psychosis_peak (the run's
##     highest), psychosis_floor (its floor as it ended);
##   §8яж.6 (the critic's): last_blow {who, name, how} (the last blow that took his
##     health: «Добил» of a death; {} none), recent [{who, name, damage, hits}] and
##     recent_total - the blows of the last recent_sec (10) of game time, worst first.
func end_stats() -> Dictionary:
	var rooms: Array[Dictionary] = []
	rooms.append_array(_rooms)
	if not room_now.is_empty():
		rooms.append(_room_record(false))
	var by_who: Dictionary = {}
	var total := 0.0
	var hits_total := 0
	var shots: Dictionary = {}
	var misfires: Dictionary = {}
	var broken: Dictionary = {}
	var peak := 0.0
	var floor_now := 0.0
	for room: Dictionary in rooms:
		var damage: Dictionary = room.get("damage_taken_by", {})
		var hits: Dictionary = room.get("hits_taken_by", {})
		for attack: String in damage:
			var parts := attack_parts(attack)
			_add_who(by_who, parts[0], parts[1], float(damage[attack]), int(hits.get(attack, 0)))
			total += float(damage[attack])
			hits_total += int(hits.get(attack, 0))
		for shot: Dictionary in room.get("shots", []):
			var outcome := String(shot.get("outcome", ""))
			if outcome == String(Drum.OUT_MODULE):
				var module := String(shot.get("module", ""))
				shots[module] = int(shots.get(module, 0)) + 1
			elif outcome == String(Drum.OUT_MISFIRE):
				var reason := String(shot.get("misfire_reason", ""))
				misfires[reason] = int(misfires.get(reason, 0)) + 1
		var strike: Dictionary = room.get("strike", {})
		var torn: Dictionary = strike.get("broken", {})
		for reason: String in torn:
			broken[reason] = int(broken.get(reason, 0)) + int(torn[reason])
		peak = maxf(peak, float(room.get("psychosis_peak", 0.0)))
		floor_now = maxf(floor_now, float(room.get("psychosis_floor", 0.0)))
	var who: Array[Dictionary] = []
	for key: String in by_who:
		var entry: Dictionary = by_who[key]
		var attacks: Array[Dictionary] = []
		for how: String in entry["attacks"]:
			var one: Dictionary = entry["attacks"][how]
			attacks.append({"how": how, "damage": to_hundredths(one["damage"]), "hits": one["hits"]})
		attacks.sort_custom(_worse)
		who.append({"who": key, "name": _role_names.get(key, ""), "damage": to_hundredths(entry["damage"]), "hits": entry["hits"], "attacks": attacks})
	who.sort_custom(_worse)
	# §8яж.6: the last blow and the last RECENT_SEC's damage by who.
	var last_blow := {}
	if not _last_blow.is_empty():
		var last := attack_parts(_last_blow)
		last_blow = {"who": last[0], "name": _role_names.get(last[0], ""), "how": last[1]}
	var by_recent: Dictionary = {}
	var recent_total := 0.0
	for blow: Dictionary in _recent:
		if float(blow["t"]) < clock_sec - RECENT_SEC:
			continue
		var parts := attack_parts(String(blow["attack"]))
		_add_who(by_recent, parts[0], "", float(blow["amount"]), 1)
		recent_total += float(blow["amount"])
	var recent: Array[Dictionary] = []
	for key: String in by_recent:
		recent.append({"who": key, "name": _role_names.get(key, ""), "damage": to_hundredths(by_recent[key]["damage"]), "hits": by_recent[key]["hits"]})
	recent.sort_custom(_worse)
	return {
		"last_blow": last_blow, "recent": recent, "recent_total": to_hundredths(recent_total), "recent_sec": RECENT_SEC,
		"damage_total": to_hundredths(total), "hits_total": hits_total, "who": who,
		"shots": shots, "shots_total": _sum(shots),
		"misfires": misfires, "misfires_total": _sum(misfires),
		"broken": broken, "broken_total": _sum(broken),
		"psychosis_peak": to_hundredths(peak), "psychosis_floor": to_hundredths(floor_now),
	}


## §8яж: who and how of a "<role>_<attack>" of the log (ATTACKS): [who, how] - a
## role and its attack; for the room's hazards, the fall, the Brigade's chain
## [the thing, ""]; for nobody to blame ["other", ""].
static func attack_parts(attack: String) -> Array[String]:
	if attack == ATTACK_OTHER or attack.is_empty():
		return [ATTACK_OTHER, ""]
	# §8яж.6: the Brigade's chain - the Brigade («Бригада — цепь»).
	if attack == "brigade_chain":
		return [WHO_BRIGADE, attack]
	if ATTACK_BY_HAZARD.values().has(attack) or attack == "fall":
		return [attack, ""]
	# The longest role the attack begins with (house_core, brigade_worker, roof_antenna).
	var cut := -1
	for role: String in WHO_ROLES:
		if attack.begins_with(role + "_") and role.length() > cut:
			cut = role.length()
	if cut < 0:
		cut = attack.find("_")
	if cut <= 0:
		return [attack, ""]
	return [attack.substr(0, cut), attack.substr(cut + 1)]


## Rules §8яж: the summary's who for the Brigade (its chain).
const WHO_BRIGADE := "brigade"
## The roles whose names hold "_" (attack_parts cuts the longest one off).
const WHO_ROLES: Array[String] = ["house_core", "brigade_worker", "roof_antenna"]


func _add_who(by_who: Dictionary, who: String, how: String, damage: float, hits: int) -> void:
	# A room's record lists every attack from 0: nothing taken, no row.
	if damage <= 0.0 and hits <= 0:
		return
	var entry: Dictionary = by_who.get_or_add(who, {"damage": 0.0, "hits": 0, "attacks": {}})
	entry["damage"] = float(entry["damage"]) + damage
	entry["hits"] = int(entry["hits"]) + hits
	if how.is_empty():
		return
	var one: Dictionary = (entry["attacks"] as Dictionary).get_or_add(how, {"damage": 0.0, "hits": 0})
	one["damage"] = float(one["damage"]) + damage
	one["hits"] = int(one["hits"]) + hits


## Worst first: the bigger damage, then the more hits, then by name (a fixed order).
static func _worse(a: Dictionary, b: Dictionary) -> bool:
	if not is_equal_approx(float(a["damage"]), float(b["damage"])):
		return float(a["damage"]) > float(b["damage"])
	if int(a["hits"]) != int(b["hits"]):
		return int(a["hits"]) > int(b["hits"])
	return String(a.get("who", a.get("how", ""))) < String(b.get("who", b.get("how", "")))


static func _sum(counts: Dictionary) -> int:
	var out := 0
	for key: Variant in counts:
		out += int(counts[key])
	return out


## Rules §8ж.6 (task 14): the first brute of the tier - the room it came into, when.
func _on_enemy_spawned(enemy: Node3D) -> void:
	_name_role(enemy)
	if tier_record.is_empty() or room_now.is_empty() or _finished or not is_instance_valid(enemy):
		return
	if int(tier_record.get("first_brute_room", 0)) > 0 or Phantom.is_phantom(enemy) or enemy.get(&"role") != &"brute":
		return
	tier_record["first_brute_room"] = room_number
	tier_record["first_brute_sec"] = to_hundredths(clock_sec)


## The hero's health now (0 with no hero).
func _hp() -> float:
	return to_hundredths(hero_health.hp) if is_instance_valid(hero_health) else 0.0


## What «Нанорем» has given back in the run so far (RunState.nanorem_healed, §8ж.5).
func _nanorem_total() -> float:
	var run: Variant = director_node.get(&"run") if is_instance_valid(director_node) else null
	if not (run is Object):
		return 0.0
	var healed: Variant = (run as Object).get(&"nanorem_healed")
	return float(healed) if healed is float else 0.0


## What «Подпитка» has given back in the run so far (RunState.feed_healed, §8м.5).
func _feed_total() -> float:
	var run: Variant = director_node.get(&"run") if is_instance_valid(director_node) else null
	if not (run is Object):
		return 0.0
	var healed: Variant = (run as Object).get(&"feed_healed")
	return float(healed) if healed is float else 0.0


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	# The fall down the shaft is the death, not damage the player dealt.
	if room_now.is_empty() or hit.tag == SHAFT_TAG:
		return
	room_now["damage_dealt"][_source(hit)] += hit.amount
	var id := enemy.get_instance_id() if is_instance_valid(enemy) else 0
	if hit.kind == HitInfo.KIND_DRUM:
		var index: int = _last_shot_of.get(hit.tag, -1)
		if index >= 0:
			_credit_hit(index, id, hit.amount, enemy.global_position if is_instance_valid(enemy) else Vector3.INF)
			_enemy_shot[id] = index
	elif hit.kind == HitInfo.KIND_MELEE and _raging():
		_credit_hit(_last_shot_of.get(RAGE, -1), id, hit.amount)
	if not tier_record.is_empty():
		_bosses.on_enemy_hit(enemy, hit)


## Task 80: a revive - who and what would have killed him (as the death's), the tier, his health after.
func _on_player_revived(hit: HitInfo, hp: float, lives: int) -> void:
	var shown: Variant = hit.source.get(&"display_name") if is_instance_valid(hit.source) else null
	var killer := String(shown) if shown is String and not (shown as String).is_empty() else String(hit.kind)
	add_event("revive", {"killer": killer, "attack": attack_of(hit), "tier": _tier_now, "hp": to_hundredths(hp), "lives_left": lives})


func _on_player_hit(hit: HitInfo) -> void:
	if room_now.is_empty():
		return
	# Rules §8м.2 (task 18): what the armour took is its own number; the rest of
	# the record - damage_taken, by attack, by the boss's persona - is the health's.
	var armor := clampf(hit.armor_taken, 0.0, hit.amount)
	var amount := hit.amount - armor
	room_now["armor_damage"] = float(room_now.get("armor_damage", 0.0)) + armor
	_remember_blow(attack_of(hit), amount)
	room_now["damage_taken"] += amount
	room_now["hits_taken"] += 1
	# §8у.11: the hero's damage in the Brigade's fight - its chain's, the rest's.
	if _bosses.brigade_fighting() and not tier_record.is_empty():
		var by: Dictionary = tier_record["boss2"]["hero_damage"]
		var from := "chain" if hit.tag == BrigadeChain.TAG else "other"
		by[from] = float(by.get(from, 0.0)) + amount
	# §8ф: what the core's beam took of the hero.
	if hit.tag == RoofBeam.TAG and not tier_record.is_empty():
		var roof: Dictionary = tier_record["roof"]
		roof["beam_hits"] = int(roof["beam_hits"]) + 1
		roof["beam_damage"] = to_hundredths(float(roof["beam_damage"]) + amount)
	_last_attack = attack_of(hit)
	if not tier_record.is_empty() and is_instance_valid(hit.source) and &"persona" in hit.source:
		# Task 6: the boss's blows by her personality at the moment.
		var persona := str(hit.source.get(&"persona"))
		var boss: Dictionary = tier_record["boss"]
		boss["damage_by_persona"][persona] = to_hundredths(float(boss["damage_by_persona"].get(persona, 0.0)) + amount)
		boss["hits_by_persona"][persona] = int(boss["hits_by_persona"].get(persona, 0)) + 1
		# Rules §7а.11: and by her attack (the hit's tag: boil, knife, mop, keys...).
		var attack := String(hit.tag) if hit.tag != &"" else "other"
		boss["damage_by_attack"][attack] = to_hundredths(float(boss["damage_by_attack"].get(attack, 0.0)) + amount)
	if is_instance_valid(hit.source):
		_name_role(hit.source)
	var by_damage: Dictionary = room_now["damage_taken_by"]
	var by_hits: Dictionary = room_now["hits_taken_by"]
	by_damage[_last_attack] = float(by_damage.get(_last_attack, 0.0)) + amount
	by_hits[_last_attack] = int(by_hits.get(_last_attack, 0)) + 1


## §8яж.6: a blow that took `amount` of his health - the last one and the recent ones.
func _remember_blow(attack: String, amount: float) -> void:
	if amount <= 0.0:
		return
	_last_blow = attack
	_recent.append({"t": clock_sec, "attack": attack, "amount": amount})
	while not _recent.is_empty() and float(_recent[0]["t"]) < clock_sec - RECENT_SEC:
		_recent.pop_front()


## Who hit the hero and with what: "<role>_<attack>" (ATTACKS), "other" when
## no enemy is to blame.
static func attack_of(hit: HitInfo) -> String:
	if ATTACK_BY_SHOOTER_TAG.has(hit.tag) and not (is_instance_valid(hit.source) and hit.source is Brigade):
		return ATTACK_BY_SHOOTER_TAG[hit.tag]
	if hit.tag == Player.FALL_TAG:
		return "fall"
	# §8у.14: the Brigade's chain (its source the Brigade, no Enemy of a role).
	if hit.tag == BrigadeChain.TAG:
		return "brigade_chain"
	# §8ял.8: its billets (their source the Brigade too); §8яц.9 (task 59): their fire.
	if hit.tag == BrigadeBillet.TAG or hit.tag == FirePuddle.FIRE_TAG:
		return "brigade_billet" if hit.tag == BrigadeBillet.TAG else "brigade_fire"
	var hazard: Variant = EnvTarget.TAGS.find_key(hit.tag)
	if hazard != null:
		return ATTACK_BY_HAZARD.get(hazard, ATTACK_OTHER)
	var enemy := hit.source as Enemy if is_instance_valid(hit.source) else null
	if enemy == null or enemy.role == &"":
		return ATTACK_OTHER
	var attack: String = ATTACK_BY_TAG.get(hit.tag, String(hit.tag))
	if hit.tag == &"":
		attack = ATTACK_BY_ROLE.get(enemy.role, String(hit.kind))
	return "%s_%s" % [enemy.role, attack]


## The template of the room `info` (RunDirector.room_info) is built from: its
## layout's id without "_mirrored".
static func template_of(info: Dictionary) -> String:
	return String(info.get("layout", "")).trim_suffix("_mirrored")


func _on_dash_struck(hits: int) -> void:
	_count("dash_strikes")
	if not room_now.is_empty() and hits > 0:
		room_now["dash_strike_hits"] = int(room_now["dash_strike_hits"]) + hits


## §8яд.4: the strong strike's blow came out.
func _on_strike_struck() -> void:
	if room_now.is_empty():
		return
	var strike: Dictionary = room_now.get("strike", {})
	strike["blows"] = int(strike.get("blows", 0)) + 1
	# §8яс.11а: «Торсион»'s share on this blow (Strike.torsion_blow; -1 none).
	var weapon := player_node.get_node_or_null(ModuleEffects.STRIKE_PATH) as Strike if is_instance_valid(player_node) else null
	if weapon != null and weapon.torsion_blow >= 0.0:
		strike["torsion_blows"] = int(strike.get("torsion_blows", 0)) + 1
		strike["torsion_sum"] = float(strike.get("torsion_sum", 0.0)) + weapon.torsion_blow


## §8яд.4: its windup broken off by `reason` (Strike.BREAK_*).
func _on_strike_broken(reason: StringName) -> void:
	if room_now.is_empty():
		return
	var broken: Dictionary = (room_now.get("strike", {}) as Dictionary).get("broken", {})
	broken[String(reason)] = int(broken.get(String(reason), 0)) + 1


## §8яд.4: a press refused in its pause (the dry click).
func _on_strike_refused(_reason: StringName) -> void:
	if room_now.is_empty():
		return
	var strike: Dictionary = room_now.get("strike", {})
	strike["refused"] = int(strike.get("refused", 0)) + 1


## §8яд.4: the room's misfires by their reason ("empty", "tax", "passive", "jammed" ...).
func _misfires_by_reason() -> Dictionary:
	var out := {}
	for shot: Dictionary in room_now.get("shots", []):
		if shot.get("outcome", &"") == Drum.OUT_MISFIRE:
			var reason := String(shot.get("misfire_reason", ""))
			out[reason] = int(out.get(reason, 0)) + 1
	return out


## §8яд.4: the room's shots by their chamber's module.
func _shots_by_module() -> Dictionary:
	var out := {}
	for shot: Dictionary in room_now.get("shots", []):
		var module := String(shot.get("module", ""))
		out[module] = int(out.get(module, 0)) + 1
	return out


## Plan 26, A3: Enemy._out_of_walls' line (who, from, to, why, depth, its last half second).
func _on_enemy_unstuck(_enemy: Node3D, info: Dictionary) -> void:
	add_event("enemy_unstuck", info)


func _on_drum_fired(result: Dictionary) -> void:
	if room_now.is_empty():
		return
	var outcome: StringName = result.get("outcome", &"")
	var module: StringName = result.get("module", &"")
	var chamber: int = result.get("chamber", -1)
	if outcome == Drum.OUT_MISFIRE:
		room_now["misfires"] += 1
		if misfire_reason(result) == Drum.REASON_PASSIVE:
			room_now["passive_misfires"] = int(room_now.get("passive_misfires", 0)) + 1
	if is_instance_valid(drum_controller) and drum_controller.is_enabled() and outcome == Drum.OUT_MODULE:
		# Rules §8в.17: a charged strike (or Q) that fired.
		room_now["loop_shots"] = int(room_now.get("loop_shots", 0)) + 1
		_add_to_loop(&"shots", 1)
	# §8яу.33: the overclocked ones apart (the tier's too), those in a breakdown.
	if bool(result.get("overclocked", false)):
		room_now["overclocked_shots"] = int(room_now.get("overclocked_shots", 0)) + 1
		_add_to_loop(&"overclocked_shots", 1)
	if is_inside_tree() and PsychosisLoop.breaking(get_tree()):
		room_now["breakdown_shots"] = int(room_now.get("breakdown_shots", 0)) + 1
	# The time the drum stood ready with enemies before this shot.
	room_now["fire_delays_sec"].append(to_hundredths(_ready_time))
	_ready_shot += _ready_time
	_ready_time = 0.0
	var shots: Array = room_now["shots"]
	shots.append({
		"t": to_hundredths(clock_sec),
		"wall_time": to_hundredths(_wall_since_start()),
		"chamber": chamber + 1,
		"module": module,
		"outcome": outcome,
		"misfire_reason": misfire_reason(result),
		"overclocked": bool(result.get("overclocked", false)), "via": String(result.get("via", &"")),
		"from": player_node.global_position if is_instance_valid(player_node) else Vector3.INF, "reach": 0.0,
		"targets": {},
		"damage": 0.0,
		"kills": 0,
		# Fired before the module acts: a stim at full health, a casing already full.
		"useless_at_cast": outcome == Drum.OUT_MODULE and _useless_now(module),
	})
	if outcome == Drum.OUT_MODULE:
		_last_shot_of[module] = shots.size() - 1


## Rules §8в.17: a swing of the fists that hit anyone - the room's and the tier's.
func _on_swing_resolved(hits: int, _kills: int) -> void:
	if hits <= 0 or room_now.is_empty() or _finished:
		return
	room_now["swings_hit"] = int(room_now.get("swings_hit", 0)) + 1
	_add_to_loop(&"swings_hit", 1)


## Rules §8в.17: `by` more of the tier's loop count `key`.
func _add_to_loop(key: StringName, by: int) -> void:
	if tier_record.is_empty():
		return
	var loop: Dictionary = tier_record.get_or_add("loop", {})
	loop[String(key)] = int(loop.get(String(key), 0)) + by


## Rules §8в.17: psychosis every PSYCHOSIS_EVERY s of the tier's game time, in
## the loop; the loop's breakdowns counted as they come.
func _sample_psychosis(psychosis: float) -> void:
	if tier_record.is_empty() or not is_instance_valid(drum_controller) or not drum_controller.is_enabled():
		return
	if not is_instance_valid(_psychosis_loop) and is_inside_tree():
		_psychosis_loop = PsychosisLoop.of(get_tree())
		if _psychosis_loop != null and not _psychosis_loop.breakdown_started.is_connected(_on_breakdown):
			_psychosis_loop.breakdown_started.connect(_on_breakdown)
	if clock_sec + 0.0001 < _next_psychosis_at:
		return
	(tier_record.get_or_add("psychosis_curve", []) as Array).append([to_hundredths(clock_sec), to_hundredths(psychosis), to_hundredths(drum_controller.psychosis_floor())])  # 63.3: and its floor.
	_next_psychosis_at = clock_sec + PSYCHOSIS_EVERY


func _on_breakdown() -> void:
	if room_now.is_empty() or _finished:
		return
	room_now["breakdowns"] = int(room_now.get("breakdowns", 0)) + 1
	_add_to_loop(&"breakdowns", 1)


## Task 5 §2a: a thing of the room broke - when, of which class, from what.
## Rules §8в.17: a guard broke - in the room's list and the tier's counts.
func _on_guard_broken(enemy: Node3D, guard: StringName, cause: StringName) -> void:
	if room_now.is_empty() or _finished:
		return
	var role: Variant = enemy.get(&"role") if is_instance_valid(enemy) else null
	var elite: Variant = enemy.get(&"is_elite") if is_instance_valid(enemy) else null
	(room_now["guards_broken"] as Array).append({
		"t": to_hundredths(room_clock), "guard": String(guard), "cause": String(cause),
		"role": String(role) if role != null else "", "elite": elite == true,
	})
	if not tier_record.is_empty():
		var counts: Dictionary = tier_record.get_or_add("guards", {})
		var of_guard: Dictionary = counts.get_or_add(String(guard), {})
		of_guard[String(cause)] = int(of_guard.get(String(cause), 0)) + 1


func _on_thing_broken(_thing: Node3D, break_class: StringName, cause: StringName) -> void:
	if room_now.is_empty() or _finished:
		return
	(room_now["breaks"] as Array).append({
		"t": to_hundredths(room_clock), "class": String(break_class), "cause": String(cause),
		"wave": (room_now["waves"] as Array).size(),
	})


func _on_wave_started(index: int, _total: int) -> void:
	if room_now.is_empty():
		return
	var reason: Variant = waves_node.get(&"last_start_reason") if is_instance_valid(waves_node) else null
	(room_now["waves"] as Array).append({
		"index": index + 1,
		"t": to_hundredths(clock_sec),
		"wall_time": to_hundredths(_wall_since_start()),
		"reason": str(reason) if reason is StringName or reason is String else "",
	})


# --- events of the run ------------------------------------------------------------

func _on_door_taken(kind: StringName) -> void:
	_entered_by = kind
	if not CHOICE_DOORS.has(kind):
		return
	add_event("door", {
		"choice": String(kind),
		"hp": to_hundredths(hero_health.hp) if is_instance_valid(hero_health) else 0.0,
		"psychosis": to_hundredths(_psychosis()),
	})


func _on_module_dropped(pickup: Node3D) -> void:
	var id := _module_of(pickup)
	var number := _choices.module_dropped(id)
	add_event("module_dropped", {"module": String(id), "number_on_level": number})


# --- the tier of task 6 (rules §8а) ----------------------------------------------


## The tier's record, begun now if there is none yet: by its first room, or by the
## purchase before the climb that comes before it.
func open_tier() -> Dictionary:
	if tier_record.is_empty():
		tier_record = _new_tier()
	return tier_record


## The tier's record, empty.
func _new_tier() -> Dictionary:
	return {
		"forks": [],
		"rewards": [],
		# Rules §8а.11 (the author's review): every module of the tier, its fate.
		"modules": {"items": [], "first_install_room": 0},
		"climb": {"bought": "", "price": 0, "scrap_before": 0},
		# Rules §8б.24 (task 8): every choice of the tier - an upgrade here, an
		# augmentation (game-developer2) - what was offered, what was taken, into
		# which chamber, over what, the screen's seconds, the room; and the fists'
		# factors from the upgrades at the boss's door (§8б.15).
		"choices": [],
		"fists_at_boss": {},
		"fists_at_boss_meta": {},
		"fists_at_boss_all": {},
		# Rules §8в.17 (task 10): the guards broken in the tier, by guard and cause:
		# {"armor": {"shot": n, "hazard": n}, "shield": {...}}.
		"guards": {},
		# Rules §8в.17 (task 10, game-developer2): the loop's tier - swings of the
		# fists that hit, charged strikes and Q's shots that fired, the overclocked
		# ones (§8яу.33), phantoms killed, breakdowns; psychosis every
		# PSYCHOSIS_EVERY s of the game [[t, psychosis]]; the hero's health as he
		# leaves the tier (-1 till then).
		"loop": {"swings_hit": 0, "shots": 0, "overclocked_shots": 0, "phantoms_killed": 0, "breakdowns": 0},
		"psychosis_curve": [],
		"hp_exit": -1.0,
		# Rules §8ж.6 (task 14): the kills of the tier, all and by role (as the
		# rooms' kills_by_role); the room of the first brute and when it came
		# (0 and -1 till one does); «Нанорем»'s heal is added as it is written.
		"kills_total": 0,
		"kills_by_role": {},
		"first_brute_room": 0,
		"first_brute_sec": -1.0,
		"boss": {
			"fight_sec": -1.0, "damage_by_persona": {}, "hits_by_persona": {}, "switches": 0, "first_persona": "",
			# Rules §7а.11 (task 7): the phases' seconds, her damage by turn, the
			# hero's damage by her attack, the shield, the windows, the drum's stuns
			# that hastened a change, the attempt.
			"phase_sec": {}, "phase_reached": 1, "turns": [], "damage_by_attack": {},
			"shield": {"raised": 0, "broken": {}}, "windows": {"opened": 0, "used": 0, "hits": 0, "damage": 0.0, "by_attack": {}},
			"hastened": 0, "attempt": 0, "won_on_attempt": 0,
		},
		# Rules §8у.11 (task 21): the Brigade's fight - its seconds and its phases',
		# the plan's top, «досрочно» times, the hero's damage by its chain and the
		# rest, the formations torn by two stunned; §8яц.1 its overheats (Overheat.record).
		"boss2": {
			"fight_sec": -1.0, "phase_sec": {}, "phase_reached": 1, "plan_peak": 0.0,
			"rushes": 0, "hero_damage": {"chain": 0.0, "other": 0.0}, "torn": 0, "won": false, "overheat": {},
		},
		# Rules §8ф (task 21, idea 6): the roof's fight - its seconds (the entrance
		# in them), when the core first stood open, the antennas broken and risen
		# again, the waves the core called, its beams and what they took of the
		# hero, the blows that met its shield, the pass, how the roof ended.
		"roof": {
			"fight_sec": -1.0, "open_sec": -1.0, "antennas_broken": 0, "rebuilds": 0,
			"waves_called": 0, "beams": 0, "beam_hits": 0, "beam_damage": 0.0,
			"blocked": 0, "won": false, "passes": 0, "end": "",
		},
	}


## A knob edited in the middle of the run. A spin box sends a value per step:
## one event per key and room keeps the last of them.
func _on_base_changed(key: StringName, value: float) -> void:
	if not _started or _finished:
		return
	if not _events.is_empty():
		var last := _events[_events.size() - 1]
		if last["type"] == "tuning" and last["key"] == String(key) and last["level"] == level_now and last["room"] == room_number:
			last["value"] = to_hundredths(value)
			last["time_sec"] = to_hundredths(clock_sec)
			last["wall_time"] = to_hundredths(_wall_since_start())
			return
	add_event("tuning", {"key": String(key), "value": to_hundredths(value)})


## A key read for the first time during the run (an enemy's, when the first one
## appears) may bring a value loaded from tuning.cfg: it was the setting from the
## start, so it joins the header.
func _on_key_registered(key: StringName) -> void:
	if not _started or _finished or not header.has("tuning_changed"):
		return
	var value := Tuning.base(key, 0.0)
	var default := Tuning.default_of(key)
	if is_equal_approx(value, default):
		return
	var changed: Array = header["tuning_changed"]
	for entry: Dictionary in changed:
		if entry["key"] == String(key):
			return
	changed.append(_tuning_entry(key, value, default))
	changed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["key"] < b["key"])


# --- pieces -----------------------------------------------------------------------

## Why a shot misfired: "empty" (an empty chamber), "black_empty" (the black
## chamber with no glitch), "tax" (a module, by the tax of the strong ones);
## "" for a shot that did not misfire.
static func misfire_reason(result: Dictionary) -> String:
	if result.get("outcome", &"") != Drum.OUT_MISFIRE:
		return ""
	# A drum of a preset says why itself ("passive" among them, §8б.1).
	var given: String = str(result.get("misfire_reason", ""))
	if given != "":
		return given
	if result.get("module", ModuleDb.NONE) == ModuleDb.NONE:
		return "empty"
	return "tax"


## The drum's chambers now: {"active": n, "passive": n}.
func _chambers_now() -> Dictionary:
	var out := {"active": 0, "passive": 0}
	if not is_instance_valid(drum_controller):
		return out
	for id in drum_controller.drum.module_ids():
		out["passive" if ModuleDb.is_passive(id) else "active"] += 1
	return out


## A module that would change nothing if it went off now: the stim at full
## health, the casing with its charges full.
func _useless_now(module: StringName) -> bool:
	match module:
		STIM:
			return is_instance_valid(hero_health) and hero_health.hp >= hero_health.max_hp - 0.001
		CASING:
			if not is_instance_valid(player_node) or not player_node.has_method(&"get_casing"):
				return false
			var full := Tuning.f(&"mod/casing_hits", ModuleEffects.TUNING[&"mod/casing_hits"])
			var charges: Variant = player_node.call(&"get_casing")
			return charges is int and charges >= roundi(full)
	return false


func _credit_hit(index: int, enemy_id: int, amount: float, at: Vector3 = Vector3.INF) -> void:
	var shots: Array = room_now["shots"]
	if index < 0 or index >= shots.size():
		return
	var shot: Dictionary = shots[index]
	(shot["targets"] as Dictionary)[enemy_id] = true
	shot["damage"] += amount
	# §8яу.33: the farthest target struck, from where the hero stood as it fired.
	var from: Vector3 = shot.get("from", Vector3.INF)
	if at != Vector3.INF and from != Vector3.INF:
		shot["reach"] = maxf(float(shot.get("reach", 0.0)), Vector2(at.x - from.x, at.z - from.z).length())


func _credit_kill(index: int) -> void:
	var shots: Array = room_now["shots"]
	if index < 0 or index >= shots.size():
		return
	shots[index]["kills"] += 1


func _raging() -> bool:
	return is_instance_valid(_effects) and _effects.has_method(&"is_raging") and _effects.call(&"is_raging")


func wall_now() -> float:
	if wall_clock.is_valid():
		return float(wall_clock.call())
	return Time.get_ticks_usec() / 1000000.0


func _wall_since_start() -> float:
	return wall_now() - _wall_start if _started else 0.0


## The parts' handlers of the director's `signal_name` (a stand-in director may lack it: a warning).
func connect_director(signal_name: StringName, handler: Callable) -> void:
	if director_node == null:
		return
	if director_node.has_signal(signal_name):
		director_node.connect(signal_name, handler)
	else:
		push_warning("RunLog: the director has no signal `%s`" % signal_name)


## An event of §8л.9: in the run's events, or kept for them while the run has
## not reached its first room (the shelter, its door).
func add_event_or_keep(type: String, fields: Dictionary) -> void:
	if _finished:
		return
	if _started:
		add_event(type, fields)
		return
	var event := {"type": type, "time_sec": 0.0, "wall_time": 0.0, "level": 0, "room": 0}
	event.merge(fields, true)
	_early_events.append(event)


func add_event(type: String, fields: Dictionary) -> void:
	if not _started or _finished:
		return
	var event := {
		"type": type, "time_sec": to_hundredths(clock_sec), "wall_time": to_hundredths(_wall_since_start()),
		"level": level_now, "room": room_number,
	}
	# Q-40: an event's own field wins over these (§8яу.70: the swap's `level` the card's).
	event.merge(fields, true)
	_events.append(event)


func _by_attack(zero: Variant) -> Dictionary:
	var out := {}
	for attack in ATTACKS:
		out[attack] = zero
	return out


func _rounded(values: Dictionary) -> Dictionary:
	var out := {}
	for key: String in values:
		out[key] = to_hundredths(values[key])
	return out


func _count(key: String) -> void:
	if not room_now.is_empty():
		room_now[key] += 1


func _source(hit: HitInfo) -> String:
	if SOURCES.has(hit.kind):
		return SOURCES[hit.kind]
	# §8с.13: a hazard's own blow is the environment's.
	return SOURCE_ENVIRONMENT if EnvTarget.is_env_tag(hit.tag) else SOURCE_OTHER


static func _by_source() -> Dictionary:
	return {"punch": 0, "throw": 0, "drum": 0, SOURCE_ENVIRONMENT: 0, SOURCE_OTHER: 0}


static func _by_presence() -> Dictionary:
	return {"with_enemies": 0, "without_enemies": 0}


static func _tuning_entry(key: StringName, value: float, default: float) -> Dictionary:
	return {"key": String(key), "value": to_hundredths(value), "default": to_hundredths(default)}


static func _module_of(pickup: Node3D) -> StringName:
	if not is_instance_valid(pickup):
		return &""
	var id: Variant = pickup.get(&"module_id")
	return id if id is StringName else &""


func _psychosis() -> float:
	return drum_controller.psychosis_total() if is_instance_valid(drum_controller) else 0.0


## `value` rounded to two decimals: every number of the log is written so (the parts and the easters too).
static func to_hundredths(value: float) -> float:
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
	var record := snapshot()
	file.store_string(JSON.stringify(record, "\t", false))
	file.close()
	# The short record of the playtest (PlaytestExport): user://playtests/, or a
	# `playtests` folder inside `directory` when one is set (tests).
	var folder := PlaytestExport.FOLDER if directory.is_empty() else directory.path_join("playtests")
	var playtest := folder.path_join(PlaytestExport.file_name_for(_path))
	if not PlaytestExport.write(playtest, PlaytestExport.summary(record)):
		push_warning("RunLog: cannot write %s" % playtest)


## §8у.11: the Brigade of the fight going on; null when there is none.
func brigade_now() -> Brigade:
	return _bosses.brigade_now()
