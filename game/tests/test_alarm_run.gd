## Rules §8яю.2 through the director, on the game's defaults: a run's door fixes the tiers' alarms and whether the run
## counts, a death and a boss down reach the save, the way out to the menu does not; a run on a preset or with the
## alarm forced plays on its own levels and writes nothing.
extends TestCase

const ALARM := preload("res://run/alarm.gd")
const META_PRESETS := preload("res://run/meta_presets.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_alarm_run"
const SETTINGS_FILE := "user://test_alarm_run.cfg"
const LOGS := "user://test_alarm_run_logs"
const RUN_SEED := 1130

var _director: RunDirector
var _changes: Array[AlarmChange] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	MetaStore.lay_preset(null, {})
	ALARM.clear()
	if DirAccess.dir_exists_absolute(LOGS):
		for file: String in DirAccess.get_files_at(LOGS):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(LOGS.path_join(file)))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LOGS))
	if FileAccess.file_exists(SETTINGS_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_FILE))
	super()


## A run of style `style` begun over stub enemies and taken out of the shelter as a player leaves it.
func _out(style: StringName = &"") -> void:
	Settings.path = SETTINGS_FILE
	Settings.reload()
	Settings.set_run_style(style)
	var arena := Arena.new()
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, str(role))
	_director.setup(arena, player, waves, scenes)
	_changes.clear()
	_director.alarm_changed.connect(func(change: AlarmChange) -> void: _changes.append(change))
	_director.begin(RUN_SEED)
	await physics_frames(2)
	await RunSteps.out_of_basement(_director)


func _die() -> void:
	Events.player_died.emit(HitInfo.make(999.0, HitInfo.KIND_MELEE))


## The tier's boss down, in his room.
func _win() -> void:
	_director.run.room = _director.plan().size()
	_director.services.bosses.win_tier()


func _levels() -> Array[int]:
	var out: Array[int] = []
	for tier in range(1, Tiers.MOST + 1):
		out.append(_director.tier_alarm(tier).level)
	return out


func test_a_death_counts_and_the_way_to_the_menu_does_not() -> bool:
	await _out()
	check(_director.run.writes_progress, "a run on the save counts")
	check(_director.quit_run(), "control: left for the menu mid-run")
	check_eq([ALARM.saved(1).deaths, ALARM.saved(1).wins], [0, 0], "neither a death nor a win")
	await _out()
	_die()
	check_eq(ALARM.saved(1).deaths, 1, "a death: one in the row")
	_die()
	check_eq(ALARM.saved(1).deaths, 1, "once a run")
	return true


func test_a_boss_down_counts_and_the_run_goes_on_as_it_began() -> bool:
	await _out()
	_win()
	check_eq([ALARM.saved(1).wins, ALARM.saved(1).beaten], [1, true], "the win kept")
	check_eq(_changes.size(), 1, "the run tells of it")
	check_eq(_changes[0].cause, AlarmChange.Cause.FIRST_WIN, "the first win over her")
	check(not _director.tier_alarm(1).beaten, "the run's own alarm as at its door")
	return true


func test_a_preset_s_run_has_its_own_levels_and_writes_nothing() -> bool:
	var before := ALARM.saved(1)
	before.level = 1
	before.wins = 1
	before.deaths = roundi(ALARM.tuned(&"alarm/decay_deaths")) - 1
	before.beaten = true
	ALARM.keep(before)
	await _out(Styles.HEAVY)
	_counts_nowhere(before, "a run of one style", META_PRESETS.ALARMS)
	Tuning.add_modifier(SOURCE, MetaPerks.START_PRESET, Tuning.Op.SET, float(META_PRESETS.RUNS_15_KNOB))
	await _out()
	_counts_nowhere(before, "«15 забегов»", META_PRESETS.ALARMS)
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, ALARM.FORCE, Tuning.Op.SET, 2.0)
	await _out()
	_counts_nowhere(before, "alarm/force 2", [2, 2, 2, 2])
	Tuning.remove_modifiers(SOURCE)
	await _out()
	check_eq(_levels(), [1, 0, 0, 0] as Array[int], "the next run on the save: the save's")
	check(_director.run.writes_progress, "and it counts")
	return true


## The run in progress stands on `wanted`; its win and its death leave the save as `before`.
func _counts_nowhere(before: TierAlarm, told: String, wanted: Array[int]) -> void:
	check_eq(_levels(), wanted, "%s: its own levels" % told)
	check(not _director.run.writes_progress, "%s: no progress of its own" % told)
	_win()
	_die()
	var after := ALARM.saved(1)
	check_eq([after.level, after.wins, after.deaths], [before.level, before.wins, before.deaths], "%s: the save as it was" % told)
	check(_changes.is_empty(), "%s: nothing told" % told)


## §8яс.21: the run's record keeps the levels it was played on and what changed them.
func test_the_run_s_record_has_its_alarms() -> bool:
	Tuning.add_modifier(SOURCE, ALARM.FORCE, Tuning.Op.SET, 1.0)
	await _out()
	var log_node := RunLog.new()
	log_node.directory = LOGS
	add_node(log_node)
	log_node.setup(_director, null, _director.ctx.hero)
	check_eq(log_node.header.get("alarms"), [1, 1, 1, 1], "the tiers' levels")
	check_eq(log_node.header.get("writes_progress"), false, "a forced run counts nowhere")
	_director.alarm_changed.emit(AlarmChange.of(1, 1, 2, AlarmChange.Cause.RISE))
	var events: Array = log_node.snapshot()["events"]
	var last: Dictionary = events[-1]
	check_eq([last["type"], last["tier"], last["was"], last["now"], last["cause"]], ["alarm", 1, 1, 2, "rise"], "the change an event")
	return true
