## The log of one run for the playtest: one JSON file per run, written again after every room and when the run
## ends. It only listens (the director, the drum, the waves, the module effects, Events, Tuning, the keys); its parts
## (run_log_*.gd) keep the room, the shots, the build's work, the tier, the results, the bosses, the choices, the
## ladder, the profile (§12).
class_name RunLog
extends Node

const FORMAT_VERSION := 3  # Goes up whenever a key of the file changes its meaning or goes away.
const META_PRESETS := preload("res://run/meta_presets.gd")  # The meta's presets (no class_name),
const RUN_SUMMARY := preload("res://run/run_summary.gd")  # the run's summary.
const BOSSES := preload("res://run/run_log_bosses.gd")  # its parts: the bosses' record,
const CHOICES := preload("res://run/run_log_choices.gd")  # the tier's choices'.
const LADDER := preload("res://run/run_log_ladder.gd")  # the psychosis ladder's (§8яу.46),
const PROFILE := preload("res://run/run_log_profile.gd")  # the player's profile's counters and events (§12.7).
const ROOM := preload("res://run/run_log_room.gd")  # The room in progress,
const DRUM := preload("res://run/run_log_drum.gd")  # the drum's shots in it,
const BUILD := preload("res://run/run_log_build.gd")  # what of the build worked in it,
const TIER := preload("res://run/run_log_tier.gd")  # the tier's own counts,
const STATS := preload("res://run/run_log_stats.gd")  # the run's results.
const HUNDREDTHS := preload("res://core/hundredths.gd")
const RunLive := preload("res://run/run_live.gd")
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
## Rules §8с.13: a hazard's own blow (the press's, no one sent the
## enemy there) - the environment, not «other».
const SOURCE_ENVIRONMENT := "environment"
## Who hit the hero and with what (D-038, E): "<role>_<attack>". The attack is
## named by the tag of the hit; untagged, by what the role has by default.
const ATTACKS: Array[String] = [
	"creep_lunge", "brute_circle", "brute_piston", "brute_charge", "shooter_rivet", "shooter_bottle", "shooter_fire",
	"pipe_jet", "barrel_blast", "panel_shock", "press_blow", "fall",
	# Rules §8т: the workshops' roles - the shock-worker's lunge, the fused's arm.
	"shock_lunge", "fused_arm",
	# Rules §8ф.3: the Housekeeper's core's beam.
	"house_core_beam",
	# Rules §8у.14: the Brigade's chain; §8ял.8: its billets; §8яц.9: their fire.
	"brigade_chain", "brigade_billet", "brigade_fire", "other",
]
const ATTACK_BY_TAG: Dictionary[StringName, String] = {Brute.PISTON_TAG: "piston", HitInfo.TAG_CHARGE: "charge", Rivet.TAG: "rivet"}
const ATTACK_BY_ROLE: Dictionary[StringName, String] = {&"creep": "lunge", &"brute": "circle", &"shock": "lunge", &"fused": "arm", &"house_core": "beam"}
## A shot flies on after its shooter may have died: it is his all the same, by the role it keeps (HitInfo.shot_by).
## What keeps none is the shooter's: a rivet, his bottle and the fire of it (D-040).
const ATTACK_RIVET := "shooter_rivet"
const ATTACK_BY_SHOOTER_TAG: Dictionary[StringName, String] = {
	Rivet.TAG: "shooter_rivet", FireBottle.BOTTLE_TAG: "shooter_bottle", FirePuddle.FIRE_TAG: "shooter_fire",
}
const ATTACK_OTHER := "other"
## What the room's hazards and the fall do to the hero, by the kind of
## the hazard (EnvTarget.TAGS).
const ATTACK_BY_HAZARD: Dictionary[StringName, String] = {
	&"pipe": "pipe_jet", &"barrel": "barrel_blast", &"panel": "panel_shock",
	# Rules §8с.13: the workshops' press.
	&"press": "press_blow",
}
## Glitch tiers (rules, section 6): below 40, 40-69, 70 and above.
## The settings' screen glitches in the header (Settings.GLITCH_FULL, _WEAK, _OFF).
const GLITCH_NAMES: Array[String] = ["full", "weak", "off"]
## Door kinds that are a choice of the player (Events.door_taken).
const CHOICE_DOORS: Array[StringName] = [&"fight", &"rest"]
## «Ярость» on the hero (kills_under_rage: ModuleEffects.acting).
const RAGE := &"rage"
const FISTS_PATH := ^"WeaponMount/Fists"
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

## The folder of the file. Empty: `logs` next to the exe in a built game, the repository's runs folder when the game
## runs from its sources (default_dir()); a headless run writes nothing.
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
var director_node: RunLive
## Its parts - the record of the tiers' bosses, of the tier's choices.
var _bosses: BOSSES = BOSSES.new(self)
var _choices: CHOICES = CHOICES.new(self)
var _ladder: LADDER = LADDER.new(self)
var _profile: PROFILE = PROFILE.new(self)
var _tier: TIER = TIER.new(self)
var _drum: DRUM = DRUM.new(self, _tier)
var _room: ROOM = ROOM.new(self, _drum)
var _build: BUILD = BUILD.new()
var _stats: STATS = STATS.new(self)
var drum_controller: DrumController
var hero_health: Health
var player_node: Node3D
var waves_node: Node
var _effects: ModuleEffects

var _started: bool = false
var _finished: bool = false
var _path: String = ""
var _stamp: String = ""
var run_seed: int = 0
var header: Dictionary = {}
var _rooms: Array[Dictionary] = []
## The room in progress; empty between runs.
var room_now: Dictionary = {}
var _events: Array[Dictionary] = []
var _result: Dictionary = {}

## Game seconds since the run started, and inside the room.
var clock_sec: float = 0.0
var room_clock: float = 0.0
## Wall seconds when the run began.
var _wall_start: float = 0.0
var level_now: int = 0
## Rules §8с.9: the tier the run is on (1 outside a tier's rooms too),
## when it began (the run's clock) and how long each tier before took ("1": s).
var tier_now: int = 1
var _tier_from: float = 0.0
var _tier_sec: Dictionary = {}
var room_number: int = 0
## The kind of the door the next room is entered by.
var _entered_by: StringName = &""
## The attack of the last hit the hero took (attack_of), for the death event.
var _last_attack: String = ""
## The playtest numbers (D-039): verbs, flow, roles.
var metrics := FightMetrics.new()
## The tier (rules §8а): its forks, rewards, modules and boss (snapshot "tier").
var tier_record: Dictionary = {}
## Rules §8л.9: events before the run's first room (the shelter's
## purchases and reset, its door, «Фора») - the run's events begin with them.
var _early_events: Array[Dictionary] = []
## The wall clock at the hero's death: a restart after it says how long it took.
var _died_wall: float = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_finish(OUTCOME_QUIT)


func _exit_tree() -> void:
	# A restart or a session switch has ended the run already; nothing else takes
	# the scene away but quitting (Q in the pause menu quits without a close request).
	_finish(OUTCOME_QUIT)
	metrics.detach()


func _physics_process(delta: float) -> void:
	_room.count_presses()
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
	var psychosis := psychosis_now()
	_tier.sample_psychosis(psychosis)
	_room.tick(delta, psychosis)
	_drum.tick(delta)


## Whose run is logged. `director` is the live run (RunLive: the RunDirector, a test's stand-in) - its signals
## room_started, run_ended, restart_requested and the parts' ones (those a stand-in has), its `run` and what it
## answers (room_info(), summary(), elites_ahead()...). `drum`, `player`, `waves` (its last_start_reason) and
## `effects` (is_raging()) may be null. Call it once, before or after the run begins: a room in progress is
## picked up.
func setup(director: RunLive, drum: DrumController, player: Node3D, waves: Node = null, effects: ModuleEffects = null) -> void:
	director_node = director
	drum_controller = drum
	player_node = player
	hero_health = player.get_node_or_null(^"Health") as Health if player != null else null
	waves_node = waves
	_effects = effects
	metrics.attach(player as Hero)
	_build.listen(drum)
	if player is Hero and not (player as Hero).room_watch.put_back.is_connected(_on_hero_put_back):
		(player as Hero).room_watch.put_back.connect(_on_hero_put_back)
	# Rules §8ж.6: the first brute of the tier, as the waves bring it.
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
	# Rules §8ям.5: the room's decree (a stand-in director may have none).
	if director_node != null and director_node.has_signal(&"decree_started"):
		director_node.connect(&"decree_started", _on_decree_started)
	if director != null:
		director.alarm_changed.connect(_on_alarm_changed)
	_choices.listen()
	_bosses.listen()
	Events.enemy_died.connect(_on_enemy_died)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.player_hit.connect(_on_player_hit)
	Events.player_revived.connect(_on_player_revived)
	Events.player_dash_struck.connect(_room.on_dash_struck)
	# An enemy put back from a wall - its own line (the night bot counts them).
	Events.enemy_unstuck.connect(_on_enemy_unstuck)
	Events.drum_fired.connect(_drum.on_drum_fired)
	Events.door_taken.connect(_on_door_taken)
	Events.wave_started.connect(_room.on_wave_started)
	Events.thing_broken.connect(_room.on_thing_broken)
	Events.guard_broken.connect(_room.on_guard_broken)
	# Rules §8яд.4: the strong strike's presses' fates.
	Events.strike_struck.connect(_room.on_strike_struck)
	Events.strike_broken.connect(_room.on_strike_broken)
	Events.strike_refused.connect(_room.on_strike_refused)
	Tuning.base_changed.connect(_on_base_changed)
	Tuning.registered.connect(_on_key_registered)
	if director != null and director.run != null:
		var info := director.room_info()
		if info != null:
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


## The log as it is written (format 2). Numbers are plain JSON numbers. Game seconds (`time_sec`, `t`, `duration_sec`)
## stop on pause and slow down on hit-stop; wall seconds (`wall_time`, `wall_duration_sec`, `screen_sec`) are the wall
## clock, both from the run's start. Levels, rooms, waves and the drum's places count from 1 as in the
## rules, 0 the run's own chamber:
##   header: format_version, started_at, player_label (fixed when the run starts; filled later only when it was
##     empty), seed, drum_enabled, tuning_changed [{key, value,
##     default}] (a value loaded from tuning.cfg joins when its key is first read), settings {shake (0-100),
##     glitches ("full" / "weak" / "off"), flicker, hit_stop} and input_device ("keyboard" / "gamepad", the last
##     touched) - the player's settings (§8н.15б);
##     alarms (§8яю.2: the levels of the tiers' alarms, tier 1's first), writes_progress (its wins and deaths count)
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
##     targets, damage, kills, wasted}] (§8яу.33; no glitches, §8яу.1), misfires,
##     psychosis_over_floor_avg, overclocked_shots, breakdown_shots, fire_delays_sec [...] (ready with enemies -> the shot),
##     drum_ready_unused_sec (ready with enemies, no shot followed), q_presses / r_presses {with_enemies,
##     without_enemies}, waves [{index, t, wall_time, reason ("start" / "cleared" / "timeout")}], and the
##     playtest numbers (D-039, FightMetrics): kills_by_method, actions, switches,
##     punch_only_longest_sec, hits_together, hits_together_max, healers, brutes,
##     shooters, flow; (§8ж.6) hp_enter, hp_exit (the hero's health as he came in and as
##     he left; in the room in progress, now), hp_max, kills_by_role {creep, shooter, brute, support, kamikaze,
##     jumper, boss, elite_<role>, phantom}, nanorem_healed (what «Нанорем» gave back here);
##     (§8м.2, 5) armor_damage (what the armour took here; damage_taken and the rest are the health's),
##     feed_healed («Подпитка»); (§8яф.11, FightMetrics) trophy_slots (the four slots as
##     he came in, "" an empty one), trophies {id: {damage, procs, healed, lost}}; (§8яф.17,
##     FightMetrics) crits, dash_through; (§12.7, run_log_profile.gd) held (its chambers
##     [id, overclocked, flashed takings], flash_price: psychosis a shot for all of them), by_tag, dash,
##     blocked, attacks, sec, swings_hit_recharging, drum_denied;
##     boss_won (the boss of the room fell); build (run_log_build.gd: the damage by whose it was - each perk's, his own
##     hands' and chamber's, nobody's -, F's second presses, the shots that struck nobody)}]
##   tier (rules §8а): time_sec, forks, rewards, ...; (§8ж.6) kills_total, kills_by_role,
##     first_brute_room (0: none yet), first_brute_sec (-1), nanorem_healed; feed_healed and at the
##     boss's door (§8м.8) fists_at_boss_meta, fists_at_boss_all beside fists_at_boss; psychosis_curve [[t,
##     psychosis, floor]] every PSYCHOSIS_EVERY s; (§8в.17) hp_exit {"<tier>": the health he left it with, up its
##     stairs or by the win}; level and t in forks, rewards, choices; boss2.throws
##   events: [{type, time_sec, wall_time, level, room, ...}] with type "door" (choice, hp, psychosis), "tuning"
##     (key, value), "alarm" (tier, was, now, cause: rise, fall, first_win - §8яю.2), "revive" (killer, attack, tier, hp after, lives_left), "death" (killer, attack: of the last hit the hero took, as in damage_taken_by;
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
	var rooms := _room_records()
	var result := _result.duplicate()
	if result.is_empty():
		result = {
			"outcome": OUTCOME_RUNNING, "level": level_now, "room": room_number,
			"run_time_sec": HUNDREDTHS.of(clock_sec), "wall_time": HUNDREDTHS.of(wall_since_start()),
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
	if not is_instance_valid(director_node) or not director_node.in_host_arena():
		return {}
	var host := director_node.host()
	if host == null or not is_instance_valid(host) or not host is Host:
		return {}
	return (host as Host).record.duplicate(true)


## The tier so far (rules §8а): its time, forks,
## rewards, scrap (the run's and what the meta file keeps), modules and boss.
func tier_snapshot() -> Dictionary:
	var tier := tier_record.duplicate(true)
	tier["time_sec"] = HUNDREDTHS.of(clock_sec)
	var run := director_node.run if is_instance_valid(director_node) else null
	tier["scrap_run"] = run.scrap if run != null else 0
	tier["scrap_meta"] = MetaStore.scrap()
	# Rules §8ж.6: what «Нанорем» gave back in the tier.
	tier["nanorem_healed"] = HUNDREDTHS.of(run_healed(&"nanorem_healed"))
	# Rules §8м.5: what «Подпитка» gave back in the tier.
	tier["feed_healed"] = HUNDREDTHS.of(run_healed(&"feed_healed"))
	# Rules §8б.24: the active and the passive chambers of the drum, as the tier ends.
	tier["chambers"] = _drum.chambers_now()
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
	_tier.begin_run()
	metrics.begin_run()
	_build.begin_run()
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
	tier_now = 1
	_tier_from = 0.0
	_tier_sec = {}
	run_seed = 0
	_entered_by = &""
	_last_attack = ""
	_stats.begin_run()
	var run := director_node.run if director_node != null else null
	if run != null:
		run_seed = run.run_seed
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
		"seed": run_seed, "meta_preset": META_PRESETS.name_now(), "meta_bought": META_PRESETS.bought_record(),  # The meta it starts with.
		"run_style": String(run.style_only) if run != null else "",  # §8яс.21: a run of one style, "" any.
		"unlock_stage": Upgrades.LEVELS.stage(),  # The stage of the cards' levels opened (0-4).
		"alarms": _alarms(),  # §8яю.2: the tiers' alarms of the run, tier 1's first.
		"writes_progress": run != null and run.writes_progress,  # Its wins and deaths count between the runs.
		"drum_enabled": drum_controller != null and drum_controller.is_enabled(),
		# Rules §8ц.5: the house's answers to the run (kind:what).
		"house": director_node.house_answers() if director_node != null else [],
		"tuning_changed": [],  # Below, after the header's own reads.
		# Rules §8н.15б: the player's accessibility settings (their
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


func _on_room_started(info: RoomInfo) -> void:
	if _finished:
		return
	if not _started:
		_begin_run()
	_close_room()
	metrics.begin_room()
	_ladder.begin_room()
	var level := info.level
	level_now = level
	# Rules §8с.9: a tier's rooms say their tier; a room with no type is counted as tier 1's.
	var typed := info.type != &""
	var tier: int = level if typed else 1
	if tier != tier_now:
		_tier_sec[str(tier_now)] = HUNDREDTHS.of(clock_sec - _tier_from)
		if hero_health != null:
			# Rules §8в.17: up the stairs - the health he left the tier with (the stairs heal after this).
			_tier.leave(tier_now, hero_health.hp)
		tier_now = tier
		_tier_from = clock_sec
	room_number = info.room
	room_clock = 0.0
	_room.begin(_wall_start)
	_drum.begin_room()
	_build.begin_room()
	if typed:
		open_tier()
	# §8у.11: the Brigade's fight (tier 2's boss with t2boss/brigade 1); §8ф: the roof's;
	# the Trio's (tier 1's boss; tier 2's stand-in is a horde, §8с.1).
	var boss_room := info.type == Tiers.BOSS
	var first_tier := Tiers.def(tier_now).base
	var trio := boss_room and first_tier
	_bosses.begin_room(boss_room and not first_tier, String(info.template) == String(RoofRoom.ID), trio)
	if trio and not tier_record.is_empty():
		# The director has counted this fight in the meta file by now.
		tier_record["boss"]["attempt"] = MetaStore.boss_attempts()
		_choices.add_fists_at_boss(tier_record)
	room_now = _room.open(info, CHOICE_DOORS.has(_entered_by))
	_entered_by = &""
	_write()


func _close_room() -> void:
	if room_now.is_empty():
		return
	_rooms.append(room_record(true))
	_profile.close_room()
	_room.close()
	room_now = {}


## The room in progress in the shape of the file, with its parts' numbers.
func room_record(finished: bool) -> Dictionary:
	var record := _room.record(finished).merged(metrics.room_record()).merged(_ladder.room_record()).merged(_profile.room_record())
	_build.write_to(record)
	return record


## The rooms' records: the finished ones and the one in progress.
func _room_records() -> Array[Dictionary]:
	var rooms: Array[Dictionary] = []
	rooms.append_array(_rooms)
	if not room_now.is_empty():
		rooms.append(room_record(false))
	return rooms


## §8яю.2: the levels of the tiers' alarms the run is on, tier 1's first; [] with no director.
func _alarms() -> Array[int]:
	var out: Array[int] = []
	if director_node != null:
		for tier in range(1, Tiers.MOST + 1):
			out.append(director_node.tier_alarm(tier).level)
	return out


## §8яю.2: a tier's alarm changed for the runs to come.
func _on_alarm_changed(change: AlarmChange) -> void:
	add_event("alarm", {
		"tier": change.tier, "was": change.was, "now": change.now,
		"cause": String(AlarmChange.Cause.find_key(change.cause)).to_lower(),
	})


## §8ям.5: a decree began in the room in progress (as it came in, or by F1):
## its id, and its counters as they grow (Decree.counters, kept past its end).
func _on_decree_started(id: StringName) -> void:
	if room_now.is_empty():
		return
	room_now["decree"] = String(id)
	room_now["decree_stats"] = director_node.decree_counters() if director_node != null else {}


func _on_run_ended(summary: RunSummary) -> void:
	if not _started or _finished:
		return
	var victory := summary.victory
	# §8ф, §8х: how the roof ended (finish_roof's; "" by the time).
	if not tier_record.is_empty() and _bosses.on_roof() and director_node != null:
		tier_record["roof"]["end"] = String(director_node.roof_end())
	if victory and hero_health != null:
		# Rules §8в.17: the hero's health as he leaves the last tier.
		_tier.leave(tier_now, hero_health.hp)
	if not victory:
		var death := {"killer": summary.killer, "attack": _last_attack}
		death.merge(metrics.death_record())
		if not tier_record.is_empty():
			# On which room of the tier, of which type, in which wave.
			death["tier_room"] = room_number
			death["tier_type"] = String(room_now.get("tier_type", ""))
			# Rules §8с.9: the tier he died on.
			death["tier"] = tier_now
			# The last wave the room started (the director stops the waves before it tells of the end).
			var waves: Array = room_now.get("waves", [])
			death["wave"] = int(waves[-1]["index"]) if not waves.is_empty() else 0
		add_event("death", death)
	_end(OUTCOME_VICTORY if victory else OUTCOME_DEATH, summary)


## Rules §8н.3: the run left for the menu mid-way - counted as a death, recorded
## as "quit" (no death event: nobody killed him).
func _on_run_quit(summary: RunSummary) -> void:
	if not _started or _finished:
		return
	_end(OUTCOME_QUIT, summary)


func _on_restart_requested(_run_seed: int) -> void:
	# After a death the run is over: the restart only says whether and when it came.
	if _finished and _result.get("outcome") == OUTCOME_DEATH and not _result.get("restarted", false):
		_result["restarted"] = true
		_result["restart_after_sec"] = HUNDREDTHS.of(wall_now() - _died_wall)
		_write()
		return
	_finish(OUTCOME_RESTART)


## Closes a run nobody has ended yet: a restart, a session switch, the window
## closed, the scene gone.
func _finish(outcome: String) -> void:
	if not _started or _finished:
		return
	var summary: RunSummary = null
	if is_instance_valid(director_node) and director_node.run != null:
		summary = director_node.summary()
	_end(outcome, summary)


## The run's result; `summary` null - a run with no summary (its director gone): where the log saw it end.
func _end(outcome: String, summary: RunSummary) -> void:
	_close_room()
	_result = {
		"outcome": outcome,
		"level": summary.level if summary != null else level_now,
		"room": summary.room if summary != null else room_number,
		"run_time_sec": HUNDREDTHS.of(clock_sec),
		"wall_time": HUNDREDTHS.of(wall_since_start()),
	}
	if summary != null:
		_result["fight_time_sec"] = HUNDREDTHS.of(summary.time_sec)
	# Rules §8с.9: the tier it ended on and the time of each tier ("1": s).
	_result["tier"] = tier_now
	var tier_sec := _tier_sec.duplicate()
	tier_sec[str(tier_now)] = HUNDREDTHS.of(clock_sec - _tier_from)
	_result["tier_sec"] = tier_sec
	# Rules §8яс.7: the cards of each style, the leading one at the first boss and at the end.
	_result["styles"] = Styles.summary(director_node.run) if is_instance_valid(director_node) else {}
	if summary != null:
		_result["kills"] = summary.kills
		_result["scrap"] = summary.scrap
		_result["rest_taken"] = summary.rest_taken
		_result["hp_fight4"] = summary.hp_fight4  # §8ят.6: the health entering tier 1's 4th fight.
	if outcome == OUTCOME_DEATH:
		_result["killer"] = summary.killer if summary != null else ""
		_result["restarted"] = false
		_died_wall = wall_now()
	_result.merge(metrics.run_record())
	_result.merge(_ladder.run_record())
	_result["stats"] = end_stats()  # Rules §8яж: the results the end screens show, the same sum.
	var host := host_record()  # Rules §8яе.8: the Host's arena's record as it ended.
	if not host.is_empty():
		_result["host"] = host
	_finished = true
	_write()
	RUN_SUMMARY.write(snapshot())  # Its summary in user://runs/ and runs.csv.


# --- what happens in a room -------------------------------------------------------

func _on_enemy_died(enemy: Actor, hit: HitInfo) -> void:
	if room_now.is_empty():
		return
	# Rules §8ж.6: the kills by role, the room's and the tier's; §8в.17: a phantom of psychosis killed.
	var role := role_of(enemy)
	var phantom := is_instance_valid(enemy) and Phantom.is_phantom(enemy)
	var raging := hit.kind == HitInfo.KIND_MELEE and _raging()
	_room.count_kill(_source(hit), role, phantom, hit.tag == HitInfo.TAG_SHAFT, raging)
	if not tier_record.is_empty():
		_bosses.on_enemy_died(enemy)
	_tier.count_kill(role, phantom)
	_drum.credit_kill(enemy, hit, raging)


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


## Rules §8яж: the run's results - one sum of the rooms' records (the finished ones and the one in progress), no
## count of its own:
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
##   §8яж.6: last_blow {who, name, how} (the last blow that took his
##     health: «Добил» of a death; {} none), recent [{who, name, damage, hits}] and
##     recent_total - the blows of the last RECENT_SEC of game time, worst first.
func end_stats() -> Dictionary:
	return _stats.summary(_room_records())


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
	# The longest role the attack begins with (a role of the registry, corps_ballet; house_core, brigade_worker).
	var cut := -1
	for role: String in _who_roles():
		if attack.begins_with(role + "_") and role.length() > cut:
			cut = role.length()
	if cut < 0:
		cut = attack.find("_")
	if cut <= 0:
		return [attack, ""]
	return [attack.substr(0, cut), attack.substr(cut + 1)]


## Rules §8яж: the summary's who for the Brigade (its chain).
const WHO_BRIGADE := "brigade"
## The bodies of no role of the registry whose names hold "_" (the bosses' and the roof's: attack_parts cuts the
## longest one off).
const WHO_ROLES: Array[String] = ["house_core", "brigade_worker", "roof_antenna"]


## The names attack_parts may cut off whole: WHO_ROLES and the registry's roles that hold "_".
static func _who_roles() -> Array[String]:
	var out: Array[String] = WHO_ROLES.duplicate()
	for def: RoleDef in Roles.all():
		if String(def.id).contains("_"):
			out.append(String(def.id))
	return out


## Rules §8яж: the name of its role; §8ж.6: the first brute of the tier.
func _on_enemy_spawned(enemy: Node3D) -> void:
	_stats.name_role(enemy)
	_tier.on_enemy_spawned(enemy)


## The hero's health now (0 with no hero).
func hp_now() -> float:
	return HUNDREDTHS.of(hero_health.hp) if is_instance_valid(hero_health) else 0.0


## What «Нанорем» or «Подпитка» has given back in the run so far: RunState's `field`, nanorem_healed (§8ж.5) or
## feed_healed (§8м.5).
func run_healed(field: StringName) -> float:
	var run := director_node.run if is_instance_valid(director_node) else null
	if run == null:
		return 0.0
	var healed: Variant = run.get(field)
	return float(healed) if healed is float else 0.0


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	# The fall down the shaft is the death, not damage the player dealt.
	if room_now.is_empty() or hit.tag == HitInfo.TAG_SHAFT:
		return
	room_now["damage_dealt"][_source(hit)] += hit.amount
	_build.add(hit)
	_drum.credit_hit(enemy, hit, hit.kind == HitInfo.KIND_MELEE and _raging())
	if not tier_record.is_empty():
		_bosses.on_enemy_hit(enemy, hit)


## A revive - who and what would have killed him (as the death's), the tier, his health after.
func _on_player_revived(hit: HitInfo, hp: float, lives: int) -> void:
	var shown: Variant = hit.source.get(&"display_name") if is_instance_valid(hit.source) else null
	var killer := String(shown) if shown is String and not (shown as String).is_empty() else String(hit.kind)
	add_event("revive", {"killer": killer, "attack": attack_of(hit), "tier": tier_now, "hp": HUNDREDTHS.of(hp), "lives_left": lives})


func _on_player_hit(hit: HitInfo) -> void:
	if room_now.is_empty():
		return
	# Rules §8м.2: what the armour took is its own number; the rest of the record - damage_taken, by
	# attack, by the boss's persona - is the health's.
	var armor := clampf(hit.armor_taken, 0.0, hit.amount)
	var amount := hit.amount - armor
	_last_attack = attack_of(hit)
	_stats.remember_blow(_last_attack, amount)
	_room.take_hit(_last_attack, amount, armor)
	if not tier_record.is_empty():
		_bosses.on_player_hit(hit, amount)
	if is_instance_valid(hit.source):
		_stats.name_role(hit.source)


## Who hit the hero and with what: "<role>_<attack>" (ATTACKS), "other" when
## no enemy is to blame.
static func attack_of(hit: HitInfo) -> String:
	var enemy := hit.source as Enemy if is_instance_valid(hit.source) else null
	var role := enemy.role if enemy != null else hit.shot_by
	if role == &"" and ATTACK_BY_SHOOTER_TAG.has(hit.tag) and not (is_instance_valid(hit.source) and hit.source is Brigade):
		return ATTACK_BY_SHOOTER_TAG[hit.tag]
	if hit.tag == Player.FALL_TAG:
		return "fall"
	# §8у.14: the Brigade's chain (its source the Brigade, no Enemy of a role).
	if hit.tag == BrigadeChain.TAG:
		return "brigade_chain"
	# §8ял.8: its billets (their source the Brigade too); §8яц.9: their fire.
	if hit.tag == BrigadeBillet.TAG or (hit.tag == FirePuddle.FIRE_TAG and role == &""):
		return "brigade_billet" if hit.tag == BrigadeBillet.TAG else "brigade_fire"
	var hazard: Variant = EnvTarget.TAGS.find_key(hit.tag)
	if hazard != null:
		return ATTACK_BY_HAZARD.get(hazard, ATTACK_OTHER)
	if role == &"":
		return ATTACK_OTHER
	var attack: String = ATTACK_BY_TAG.get(hit.tag, String(hit.tag))
	if hit.tag == &"":
		attack = ATTACK_BY_ROLE.get(role, String(hit.kind))
	return "%s_%s" % [role, attack]


## The template of the room `info` (RunDirector.room_info) is built from: its
## layout's id without "_mirrored".
static func template_of(info: RoomInfo) -> String:
	return String(info.layout).trim_suffix("_mirrored")


## Enemy._out_of_walls' line (who, from, to, why, depth, its last half second).
func _on_enemy_unstuck(_enemy: Actor, info: Dictionary) -> void:
	add_event("enemy_unstuck", info)


## The hero was out of the walls and put back (core/room_watch.gd): the net's row, a cause to be found by it.
func _on_hero_put_back(left: Vector3, from: Vector3, to: Vector3, moves: Array[StringName]) -> void:
	add_event("hero_out_of_walls", {
		"template": room_now.get("template", ""), "left": _spot(left), "from": _spot(from), "to": _spot(to),
		"doing": ">".join(PackedStringArray(moves)),
	})


## A point of the floor as the log writes it; none - [].
static func _spot(at: Vector3) -> Array:
	return [HUNDREDTHS.of(at.x), HUNDREDTHS.of(at.z)] if at.is_finite() else []


## Rules §8в.17: a swing of the fists that hit anyone - the room's and the tier's.
func _on_swing_resolved(hits: int, _kills: int) -> void:
	if hits <= 0 or room_now.is_empty() or _finished:
		return
	room_now["swings_hit"] = int(room_now.get("swings_hit", 0)) + 1
	_tier.add_to_loop(&"swings_hit", 1)


# --- events of the run ------------------------------------------------------------

func _on_door_taken(kind: StringName) -> void:
	_entered_by = kind
	if not CHOICE_DOORS.has(kind):
		return
	add_event("door", {
		"choice": String(kind),
		"hp": HUNDREDTHS.of(hero_health.hp) if is_instance_valid(hero_health) else 0.0,
		"psychosis": HUNDREDTHS.of(psychosis_now()),
	})


# --- the tier (rules §8а) ---------------------------------------------------------


## The tier's record, begun now if there is none yet (by its first room).
func open_tier() -> Dictionary:
	if tier_record.is_empty():
		tier_record = new_tier()
	return tier_record


## The tier's record, empty: its sections are its parts' - the choices', the tier's own counts', the bosses'.
func new_tier() -> Dictionary:
	return _choices.tier_section().merged(_tier.section()).merged(_bosses.tier_section())


## A knob edited in the middle of the run. A spin box sends a value per step:
## one event per key and room keeps the last of them.
func _on_base_changed(key: StringName, value: float) -> void:
	if not _started or _finished:
		return
	if not _events.is_empty():
		var last := _events[_events.size() - 1]
		if last["type"] == "tuning" and last["key"] == String(key) and last["level"] == level_now and last["room"] == room_number:
			last["value"] = HUNDREDTHS.of(value)
			last["time_sec"] = HUNDREDTHS.of(clock_sec)
			last["wall_time"] = HUNDREDTHS.of(wall_since_start())
			return
	add_event("tuning", {"key": String(key), "value": HUNDREDTHS.of(value)})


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
static func misfire_reason(result: ShotResult) -> String:
	if result.outcome != Drum.OUT_MISFIRE:
		return ""
	# A drum of a preset says why itself ("passive" among them, §8б.1).
	var given := result.misfire_reason
	if given != "":
		return given
	if result.module == ModuleDb.NONE:
		return "empty"
	return "tax"


## A module that would change nothing if it went off now (its chamber `overclocked`): the stim at full health, the
## casing with as many charges as its shot gives (its level, its overclock) - each effect's own (ModuleEffect).
func useless_now(module: StringName, overclocked: bool) -> bool:
	return is_instance_valid(_effects) and _effects.changes_nothing(module, overclocked)


func _raging() -> bool:
	return is_instance_valid(_effects) and _effects.acting(RAGE)


func wall_now() -> float:
	if wall_clock.is_valid():
		return float(wall_clock.call())
	return Time.get_ticks_usec() / 1000000.0


func wall_since_start() -> float:
	return wall_now() - _wall_start if _started else 0.0


## The run has ended (a room's counters stop).
func is_finished() -> bool:
	return _finished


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
		"type": type, "time_sec": HUNDREDTHS.of(clock_sec), "wall_time": HUNDREDTHS.of(wall_since_start()),
		"level": level_now, "room": room_number,
	}
	# An event's own field wins over these (§8яу.70: the swap's `level` the card's).
	event.merge(fields, true)
	_events.append(event)


func _source(hit: HitInfo) -> String:
	if SOURCES.has(hit.kind):
		return SOURCES[hit.kind]
	# §8с.13: a hazard's own blow is the environment's.
	return SOURCE_ENVIRONMENT if EnvTarget.is_env_tag(hit.tag) else SOURCE_OTHER


static func _tuning_entry(key: StringName, value: float, default: float) -> Dictionary:
	return {"key": String(key), "value": HUNDREDTHS.of(value), "default": HUNDREDTHS.of(default)}


func psychosis_now() -> float:
	return drum_controller.psychosis_total() if is_instance_valid(drum_controller) else 0.0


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
