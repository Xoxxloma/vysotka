## Rules §8яю.2, a tier's alarm by itself: its rise by the wins, its cap, its fall by the deaths in a row, the growth of a
## room on the tiers' bases, the Trio's five states, the levels fixed at the door. A run's door, death and way out to
## the menu through the director: test_alarm_run.gd.
extends TestCase

const ALARM := preload("res://run/alarm.gd")
const LEVELS := preload("res://run/card_levels.gd")
const SOURCE := &"test_alarm"
const SEEDS := 20
## The boss in tier 3's rooms, his own table's.
const CHIEF := &"chief/hp"
const CHIEF_SCRIPT := preload("res://enemies/chief.gd")

var _changes: Array[AlarmChange] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	ALARM.clear()
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run of its own past its door on tier `tier`, the save's levels fixed.
func _run(tier: int) -> RunState:
	var run := RunState.start(1)
	run.level = tier
	run.writes_progress = true
	ALARM.begin_run(run)
	return run


## A run on tier `tier` with its alarm at `level`, its boss won before or not.
func _at(tier: int, level: int, beaten: bool = true) -> RunState:
	var kept := TierAlarm.new()
	kept.tier = Tiers.def(tier).alarm_tier
	kept.level = level
	kept.beaten = beaten
	ALARM.keep(kept)
	return _run(tier)


func _alarm() -> ALARM:
	var out := ALARM.new()
	_changes.clear()
	out.changed.connect(func(change: AlarmChange) -> void: _changes.append(change))
	return out


func _win(alarm: ALARM, tier: int, times: int = 1) -> void:
	for i in times:
		alarm.win(_run(tier))


func _die(alarm: ALARM, tier: int, times: int = 1) -> void:
	for i in times:
		alarm.death(_run(tier))


func _per_level() -> int:
	return roundi(ALARM.tuned(&"alarm/wins_per_level"))


func _row() -> int:
	return roundi(ALARM.tuned(&"alarm/decay_deaths"))


## What a knob is multiplied by now against its default.
func _factor(key: StringName) -> float:
	var base: float = Knob.default_of(key) if key != CHIEF else CHIEF_SCRIPT.TUNING_C[CHIEF]
	return Tuning.f(key, base) / base


# --- the rise and the fall ----------------------------------------------------------------------------------------

func test_the_wins_raise_the_tier_to_its_cap() -> bool:
	var alarm := _alarm()
	var fresh := ALARM.saved(2)
	check_eq([fresh.level, fresh.beaten, fresh.to_next], [0, false, _per_level()], "a new game: no alarm, all the wins ahead")
	_win(alarm, 2)
	var told := ALARM.saved(2)
	check_eq([told.level, told.beaten, told.to_next], [0, true, _per_level() - 1], "one win: towards the level")
	check_eq(_changes.size(), 1, "the first win told")
	check_eq([_changes[0].tier, _changes[0].was, _changes[0].now, _changes[0].cause], [2, 0, 0, AlarmChange.Cause.FIRST_WIN], "as the first win over its boss")
	_changes.clear()
	for level in range(1, ALARM.cap() + 1):
		_win(alarm, 2, _per_level() - ALARM.saved(2).wins)
		check_eq(ALARM.saved(2).level, level, "%d wins a level: %d" % [_per_level(), level])
		check_eq([_changes[-1].was, _changes[-1].now, _changes[-1].cause], [level - 1, level, AlarmChange.Cause.RISE], "the rise told")
	_changes.clear()
	_win(alarm, 2, _per_level() * 2)
	told = ALARM.saved(2)
	check_eq([told.level, told.cap, told.to_next], [ALARM.cap(), ALARM.cap(), 0], "the cap: no more, nothing left to win")
	check(_changes.is_empty(), "and nothing told")
	check_eq([ALARM.saved(1).level, ALARM.saved(3).level], [0, 0], "the other tiers as they were")
	return true


func test_the_deaths_in_a_row_lower_it_never_below_the_base() -> bool:
	var alarm := _alarm()
	_win(alarm, 1, _per_level() * ALARM.cap())
	_changes.clear()
	_die(alarm, 1, _row() - 1)
	check_eq(ALARM.saved(1).level, ALARM.cap(), "fewer deaths than a row: as it was")
	_win(alarm, 1)
	_die(alarm, 1, _row() - 1)
	check_eq(ALARM.saved(1).level, ALARM.cap(), "a win between them forgets the row")
	_die(alarm, 2)
	check_eq(ALARM.saved(1).level, ALARM.cap(), "a death on another tier is that tier's")
	_die(alarm, 1)
	check_eq(ALARM.saved(1).level, ALARM.cap() - 1, "the row full: a level off")
	check_eq([_changes.size(), _changes[-1].now, _changes[-1].cause], [1, ALARM.cap() - 1, AlarmChange.Cause.FALL], "the fall told, once")
	check_eq(ALARM.saved(1).to_next, _per_level(), "back up by a whole level's wins")
	_die(alarm, 1, _row() * (ALARM.cap() + 2))
	var floor_now := ALARM.saved(1)
	check_eq([floor_now.level, floor_now.beaten], [0, true], "never below the base; its boss stays won")
	_win(alarm, 1, _per_level())
	_knob(&"alarm/decay_deaths", 0.0)
	_die(alarm, 1, 10)
	check_eq(ALARM.saved(1).level, 1, "the knob 0: no fall at all")
	return true


## The change the player has not been told of yet waits in the save: a fall comes with a death, the shelter after it is
## another scene. Several before he is told - from the level he knows to the one now.
func test_a_change_waits_in_the_save_till_it_is_shown() -> bool:
	var alarm := _alarm()
	check(ALARM.saved(2).news == null, "a new game: nothing to tell")
	_win(alarm, 2)
	var news := ALARM.saved(2).news
	check(news != null and news.cause == AlarmChange.Cause.FIRST_WIN, "the first win waits")
	check(ALARM.saved(1).news == null, "of its own tier")
	_win(alarm, 2, _per_level() * ALARM.cap() - 1)
	news = ALARM.saved(2).news
	check(news != null and news.was == 0 and news.now == ALARM.cap() and news.cause == AlarmChange.Cause.RISE, "two rises unseen: one, from the level he knows")
	ALARM.shown(2)
	check(ALARM.saved(2).news == null, "shown: nothing left to tell")
	check_eq([ALARM.saved(2).level, ALARM.saved(2).beaten], [ALARM.cap(), true], "the alarm itself as it was")
	_die(alarm, 2, _row())
	news = ALARM.saved(2).news
	check(news != null and news.was == ALARM.cap() and news.now == ALARM.cap() - 1 and news.cause == AlarmChange.Cause.FALL, "a fall waits for the shelter")
	_win(alarm, 2, _per_level())
	check(ALARM.saved(2).news == null, "back at the level he knows before he was told: nothing to tell")
	return true


## The roof is no tier: its win and its deaths are nobody's; it stands on the top tier's alarm.
func test_the_roof_counts_nothing() -> bool:
	var alarm := _alarm()
	var roof := Tiers.roof_level()
	check(roof > 0, "control: the game has its roof")
	_win(alarm, roof, _per_level())
	_die(alarm, roof, _row())
	check(_changes.is_empty(), "nothing told of the roof")
	for tier in range(1, Tiers.MOST + 1):
		var kept := ALARM.saved(tier)
		check_eq([kept.wins, kept.deaths, kept.beaten], [0, 0, false], "tier %d as it was" % tier)
	return true


func test_a_run_that_writes_no_progress_changes_nothing() -> bool:
	var alarm := _alarm()
	var run := _run(1)
	run.writes_progress = false
	for i in _per_level() * 3:
		alarm.win(run)
		alarm.death(run)
	check(_changes.is_empty() and not ALARM.saved(1).beaten, "no win, no death counted")
	return true


# --- the save -----------------------------------------------------------------------------------------------------

func test_a_new_game_and_an_old_save_begin_with_none() -> bool:
	_win(_alarm(), 1, _per_level())
	check_eq(ALARM.saved(1).level, 1, "control: kept")
	MetaStore.new_game()
	check_eq([ALARM.saved(1).level, ALARM.saved(1).beaten], [0, false], "«Новая игра»: gone with the file")
	# A save of before the alarm: its bosses won, no section of it.
	MetaStore.reach_tier(3)
	LEVELS.note_win(1)
	LEVELS.note_win(2)
	for tier in range(1, Tiers.MOST + 1):
		check_eq([ALARM.saved(tier).level, ALARM.saved(tier).beaten], [0, false], "tier %d: an old save's wins are not carried" % tier)
	check_eq(LEVELS.wins_stage(), 2, "the cards' stage its own")
	return true


## A win counts for the runs to come: the run in progress stays as it left the shelter.
func test_the_levels_are_fixed_at_the_door() -> bool:
	var run := _run(1)
	var before := ALARM.count_scale(run, 9)
	_win(_alarm(), 1, _per_level())
	check_eq([ALARM.now(run, 1).level, ALARM.saved(1).level], [0, 1], "the run at its door's, the save on")
	check_near(ALARM.count_scale(run, 9), before, "its waves the same")
	check_eq(ALARM.now(_run(1), 1).level, 1, "the next run's door takes it")
	for level in ALARM.cap() + 1:
		_knob(ALARM.FORCE, float(level))
		var forced := _run(1)
		for tier in range(1, Tiers.MOST + 1):
			check_eq(ALARM.now(forced, tier).level, level, "alarm/force %d: tier %d" % [level, tier])
		check_eq(ALARM.now(run, 1).level, 0, "a run past its door keeps its own")
	return true


# --- the growth ---------------------------------------------------------------------------------------------------

## The tiers' bases go up one by one, the roof on the top tier's.
func test_the_tiers_bases() -> bool:
	for tier in range(1, Tiers.MOST + 1):
		var def := Tiers.def(tier)
		check_eq([def.alarm_base, def.alarm_tier], [tier - 1, tier], "tier %d" % tier)
	var roof := Tiers.def(Tiers.roof_level())
	check_eq([roof.alarm_base, roof.alarm_tier], [Tiers.def(Tiers.MOST).alarm_base, Tiers.MOST], "the roof: the top tier's base and alarm")
	return true


## Every rung of the base and the alarm: the enemies' health, the waves, the next wave sooner, the bosses.
func test_a_room_grows_by_its_rungs() -> bool:
	var next := TierPlan.tuned(&"tier/wave_next_share")
	var waves := Tuning.f(ALARM.COUNT_KEY, WaveDirector.TUNING_DEFAULTS[ALARM.COUNT_KEY])
	var bosses: Dictionary[int, StringName] = {2: &"t2boss/hp", 3: &"kadr/hp", Tiers.roof_level(): &"roof/core_hp"}
	for tier in range(1, Tiers.levels() + 1):
		for level in ALARM.cap() + 1:
			var told := "tier %d, alarm %d" % [tier, level]
			var run := _at(tier, level)
			var rungs := float(Tiers.def(tier).alarm_base + level)
			ALARM.enter(run, 9)
			for key: StringName in [&"creep/hp", &"brute/hp", &"dept/hp", &"corps/hp"]:
				check_near(_factor(key), 1.0 + ALARM.tuned(&"alarm/hp_step") * rungs, "%s: %s" % [told, key])
			check_near(ALARM.count_scale(run, 9), waves + ALARM.tuned(&"alarm/count_step") * rungs, "%s: the waves" % told)
			check_near(TierPlan.tuned(&"tier/wave_next_share"), next - ALARM.tuned(&"alarm/overlap_step") * rungs, "%s: the next wave sooner" % told)
			var boss := 1.0 + ALARM.tuned(&"alarm/boss_step") * rungs
			check_near(_factor(CHIEF), boss, "%s: a boss in the tier's rooms" % told)
			for at: int in bosses:
				check_near(_factor(bosses[at]), boss if at == tier else 1.0, "%s: %s, its own level's alone" % [told, bosses[at]])
			ALARM.clear()
			check_near(_factor(&"creep/hp"), 1.0, "%s: off, the health back" % told)
	return true


## The Trio: before the first win over her, after it, at alarm 1 and 2; fallen back to 0 she keeps the second.
func test_the_trio_s_five_states() -> bool:
	var alarm := _alarm()
	var steps: Array[float] = []
	steps.append(_trio())
	_win(alarm, 1)
	steps.append(_trio())
	_win(alarm, 1, _per_level() - 1)
	steps.append(_trio())
	_win(alarm, 1, _per_level())
	steps.append(_trio())
	var wanted: Array[float] = [
		TierDef.TUNING[&"alarm/first_trio"], TierDef.TUNING[&"alarm/second_trio"], TierDef.TUNING[&"alarm/trio_1"],
		1.0 + ALARM.tuned(&"alarm/boss_step") * 2.0,
	]
	for i in wanted.size():
		check_near(steps[i], wanted[i], "state %d: ×%.2f" % [i, wanted[i]])
		check(i == 0 or steps[i] > steps[i - 1], "each heavier than the one before")
	_die(alarm, 1, _row() * ALARM.cap())
	check_eq(ALARM.saved(1).level, 0, "control: fallen to 0")
	check_near(_trio(), wanted[1], "fallen back: the first meeting's discount is not given again")
	return true


func _trio() -> float:
	ALARM.enter(_run(1), 0)
	var out := _factor(&"boss/hp")
	ALARM.clear()
	return out


## A tier with its full alarm is no heavier than the next one's base: in the enemies' health by its own scale, and in
## the rungs, the last one of which the full alarm's decree takes the place of (crowd_rungs).
func test_the_next_tier_is_heavier_than_a_full_alarm() -> bool:
	for tier in range(1, Tiers.MOST):
		var def := Tiers.def(tier)
		var next := Tiers.def(tier + 1)
		check(def.alarm_base + ALARM.cap() - 1 <= next.alarm_base, "tier %d: a rung short of its full alarm, no more rungs than the next one's base" % tier)
		ALARM.enter(_at(tier, ALARM.cap()), 9)
		Tiers.apply_numbers(tier)
		var full := _factor(&"brute/hp")
		ALARM.enter(_at(tier + 1, 0), 9)
		Tiers.apply_numbers(tier + 1)
		var base := _factor(&"brute/hp")
		check(full < base, "tier %d full ×%.2f, tier %d at its base ×%.2f" % [tier, full, tier + 1, base])
		Tiers.clear_numbers()
	return true


# --- the run's first rooms ----------------------------------------------------------------------------------------

## The planned enemies of tier 1's fighting rooms for `run_seed` in a run at `level`, by ordinal (from 1).
func _rooms(run_seed: int, level: int) -> Array[int]:
	var out: Array[int] = []
	var run := _at(1, level)
	run.run_seed = run_seed
	run.path = Tiers.FLATS
	var director := RunDirector.new()
	director.run = run
	director.ctx.plan = TierPlan.build(run_seed, 1)
	for room in range(1, director.plan().size() + 1):
		var type := director.plan().type_of(room)
		if not Tiers.FIGHTING.has(type):
			continue
		run.room = room
		var second: bool = director.plan().rooms[room - 1]["second_half"]
		var size := 0
		for wave: Array in director.services.rooms.tier_waves(type, second, run.rng(RunState.STREAM_TIER), {}):
			size += wave.size()
		out.append(size)
	director.free()
	return out


func test_the_run_s_first_rooms_take_it_by_parts() -> bool:
	var ramp := roundi(ALARM.tuned(&"alarm/ramp_rooms"))
	var first := Tiers.def(1)
	check_near(ALARM.share(first, 1), 0.0, "the first fighting room: none of the growth")
	for ordinal in range(2, ramp + 2):
		check(ALARM.share(first, ordinal) > ALARM.share(first, ordinal - 1), "room %d takes more than room %d" % [ordinal, ordinal - 1])
	check_near(ALARM.share(first, ramp + 1), 1.0, "past the ramp all of it")
	for tier in range(2, Tiers.MOST + 1):
		check_near(ALARM.share(Tiers.def(tier), 1), 1.0, "tier %d: all of it from its door" % tier)
	var late: Array[int] = [0, 0]
	for run_seed in range(1, SEEDS + 1):
		var calm := _rooms(run_seed, 0)
		var full := _rooms(run_seed, ALARM.cap())
		check_eq(full[0], calm[0], "seed %d: the first room the same at any alarm" % run_seed)
		for ordinal in range(ramp, calm.size()):
			late[0] += calm[ordinal]
			late[1] += full[ordinal]
	check(late[1] > late[0], "past the ramp the rooms fuller: %d against %d" % [late[1], late[0]])
	return true
