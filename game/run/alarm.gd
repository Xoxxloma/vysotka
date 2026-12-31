## Rules §8яю.2: a tier's alarm - each tier stands on its own base (TierDef.alarm_base), the wins over its boss raise
## its alarm over it, the deaths on it in a row lower it. A rung (the base's or the alarm's): the enemies' health, the
## waves' count, the next wave sooner, the boss's health. Between the runs the save keeps it (SECTION), a run
## keeps the levels it left the shelter with (RunState.alarms). The run's services hold one: a win and a death reach
## it, it tells of a change. No class_name: preload("res://run/alarm.gd").
extends RefCounted

## A tier's alarm changed in the save (the director's alarm_changed).
signal changed(change: AlarmChange)

const SOURCE := &"alarm"
const TUNING: Dictionary[StringName, float] = {
	&"alarm/cap": 2.0,
	&"alarm/wins_per_level": 2.0,
	## The deaths in a row that take a level off; 0 none do.
	&"alarm/decay_deaths": 3.0,
	&"alarm/hp_step": 0.1,
	&"alarm/count_step": 0.125,
	&"alarm/overlap_step": 0.05,
	&"alarm/boss_step": 0.1,
	## The decrees a full alarm adds to its tier, in place of the crowd's last rung.
	&"alarm/decrees_full": 1.0,
	## The run's first fighting rooms that take the growth by parts (share()).
	&"alarm/ramp_rooms": 3.0,
	## -1 the save's; 0 and up every tier's level from the next run on.
	FORCE: -1.0,
}
const FORCE := &"alarm/force"
const COUNT_KEY := &"wave/count_scale"
const NEXT_KEY := &"tier/wave_next_share"
## The save's section (MetaStore.section_value): "t<tier>" -> [level, wins, deaths in a row, its boss won once, then
## the change not told yet: the level it was, its cause (NO_NEWS none)].
const SECTION := "alarm"
const KEPT := 6
const NO_NEWS := -1


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


# --- the save -----------------------------------------------------------------------------------------------------

## Tier `tier`'s alarm as the player is told it: the save's (none kept - level 0, its boss not won), its level under
## the cap, the wins to the next.
static func saved(tier: int) -> TierAlarm:
	var out := TierAlarm.new()
	out.tier = tier
	var kept: Variant = MetaStore.section_value(SECTION, "t%d" % tier, PackedInt32Array())
	if kept is PackedInt32Array:
		var row: PackedInt32Array = kept
		if row.size() == KEPT:
			out.level = row[0]
			out.wins = maxi(row[1], 0)
			out.deaths = maxi(row[2], 0)
			out.beaten = row[3] > 0
			if row[5] != NO_NEWS:
				out.news = AlarmChange.of(tier, row[4], out.level, row[5] as AlarmChange.Cause)
	return _told(out)


static func keep(alarm: TierAlarm) -> void:
	var news := alarm.news
	MetaStore.set_section_value(SECTION, "t%d" % alarm.tier, PackedInt32Array([
		alarm.level, alarm.wins, alarm.deaths, 1 if alarm.beaten else 0,
		news.was if news != null else alarm.level, int(news.cause) if news != null else NO_NEWS]))


## The player was told of tier `tier`'s change (TierAlarm.news of saved()): nothing is left untold. A change waits in
## the save for it - a fall comes with a death, the shelter that tells of it is another scene.
static func shown(tier: int) -> void:
	var alarm := saved(tier)
	if alarm.news != null:
		alarm.news = null
		keep(alarm)


## The player knows of the alarm: the boss of the first tier (TierDef.base) was won once. Before it no place names it.
static func known() -> bool:
	return saved(first_tier()).beaten


## The tier a run begins on (TierDef.base).
static func first_tier() -> int:
	for tier in range(1, Tiers.MOST + 1):
		if Tiers.def(tier).base:
			return tier
	return 1


# --- the levels ---------------------------------------------------------------------------------------------------

static func cap() -> int:
	return maxi(roundi(tuned(&"alarm/cap")), 0)


## `alarm/force` holds every tier's level.
static func forced() -> bool:
	return roundi(tuned(FORCE)) >= 0


## Tier `tier`'s alarm in `run`: as fixed at its door; before it the forced level, else the save's.
static func now(run: RunState, tier: int) -> TierAlarm:
	if run != null and run.alarms.has(tier):
		return run.alarms[tier]
	var out := saved(tier)
	if forced():
		out.level = roundi(tuned(FORCE))
		out = _told(out)
	return out


static func _told(alarm: TierAlarm) -> TierAlarm:
	alarm.cap = cap()
	alarm.level = clampi(alarm.level, 0, alarm.cap)
	alarm.to_next = maxi(_wins_per_level() - alarm.wins, 1) if alarm.level < alarm.cap else 0
	return alarm


static func _wins_per_level() -> int:
	return maxi(roundi(tuned(&"alarm/wins_per_level")), 1)


## `run`'s levels fixed: as it begins (the shelter shows them), anew at its door for all of it - forced, else `levels`
## by tier (a preset's, its bosses won; [] none), else the save's.
static func begin_run(run: RunState, levels: Array[int] = []) -> void:
	run.alarms.clear()
	for tier in range(1, Tiers.MOST + 1):
		var alarm := now(run, tier)
		if not forced() and tier <= levels.size():
			alarm.level = levels[tier - 1]
			alarm.beaten = true
			alarm = _told(alarm)
		run.alarms[tier] = alarm


## The boss of `run`'s tier is down: a win towards the next level, the deaths in a row forgotten.
func win(run: RunState) -> void:
	var alarm := _counted(run)
	if alarm == null:
		return
	var was := alarm.level
	var first := not alarm.beaten
	alarm.beaten = true
	alarm.deaths = 0
	if alarm.level < alarm.cap:
		alarm.wins += 1
		if alarm.wins >= _wins_per_level():
			alarm.wins = 0
			alarm.level += 1
	if alarm.level > was:
		_tell(alarm, AlarmChange.of(alarm.tier, was, alarm.level, AlarmChange.Cause.RISE))
	elif first:
		_tell(alarm, AlarmChange.of(alarm.tier, was, was, AlarmChange.Cause.FIRST_WIN))
	else:
		keep(alarm)


## `run`'s hero died on its tier, in a room or at its boss's: `alarm/decay_deaths` in a row take a level off, never
## below the base; the level begins with no win counted.
func death(run: RunState) -> void:
	var alarm := _counted(run)
	if alarm == null:
		return
	var was := alarm.level
	alarm.deaths += 1
	var enough := roundi(tuned(&"alarm/decay_deaths"))
	if enough > 0 and alarm.deaths >= enough and was > 0:
		alarm.level -= 1
		alarm.wins = 0
		alarm.deaths = 0
	if alarm.level < was:
		_tell(alarm, AlarmChange.of(alarm.tier, was, alarm.level, AlarmChange.Cause.FALL))
	else:
		keep(alarm)


## `alarm` changed by `change`: kept with it till the player is told, and told of now.
func _tell(alarm: TierAlarm, change: AlarmChange) -> void:
	alarm.news = _with(alarm.news, change)
	keep(alarm)
	changed.emit(change)


## The changes `before` (null none) and `change` after it as one: from the level the player knows to the one now; back
## at it - only a first win is still news (null none).
static func _with(before: AlarmChange, change: AlarmChange) -> AlarmChange:
	if before == null:
		return change
	if change.now != before.was:
		var cause := AlarmChange.Cause.RISE if change.now > before.was else AlarmChange.Cause.FALL
		return AlarmChange.of(change.tier, before.was, change.now, cause)
	if before.cause == AlarmChange.Cause.FIRST_WIN or change.cause == AlarmChange.Cause.FIRST_WIN:
		return AlarmChange.of(change.tier, change.now, change.now, AlarmChange.Cause.FIRST_WIN)
	return null


## The save's alarm a win or a death of `run` counts on; null - none: no progress of its own (RunState.writes_progress)
## or the roof, which is no tier (it borrows the top tier's alarm).
static func _counted(run: RunState) -> TierAlarm:
	if run == null or not run.writes_progress or Tiers.is_roof(run.level):
		return null
	return saved(run.level)


# --- the growth ---------------------------------------------------------------------------------------------------

## The rungs level `def`'s enemies and waves stand on at its alarm. A full alarm's last one is the decree it adds:
## with `added` of them on the way (TierPlan.added_decrees) that rung is off, with none it stays.
static func crowd_rungs(def: TierDef, alarm: TierAlarm, added: int = 0) -> int:
	return def.alarm_base + alarm.level - (1 if added > 0 and _is_full(alarm) else 0)


## crowd_rungs() of `run`'s level now, with what a resident's deal moved them by (§8ш.9); never under none.
static func rungs(run: RunState, added: int = 0) -> int:
	var def := Tiers.def(run.level)
	return maxi(crowd_rungs(def, now(run, def.alarm_tier), added) + run.alarm_shift, 0)


## The decrees `run`'s alarm adds to the plan of its level (TierPlan.add_decrees): a full one's; a level that has none
## open (the roof) - none.
static func decrees(run: RunState) -> int:
	var def := Tiers.def(run.level)
	if def.decrees.is_empty() or not _is_full(now(run, def.alarm_tier)):
		return 0
	return maxi(roundi(tuned(&"alarm/decrees_full")), 0)


static func _is_full(alarm: TierAlarm) -> bool:
	return alarm.level > 0 and alarm.level >= alarm.cap


## The health multiplier of level `def`'s boss at its alarm: its own shares first (BossDef.hp_shares: before the first
## win, after it, at alarm 1...), past them the rungs' of the base and the whole alarm, `shift` of a resident's deal on
## them (§8ш.10).
static func boss_scale(def: TierDef, alarm: TierAlarm, shift: int = 0) -> float:
	var shares := def.boss.hp_shares
	var at := alarm.level + 1 if alarm.beaten or alarm.level > 0 else 0
	if at < shares.size():
		return Tuning.f(shares[at], Knob.default_of(shares[at], 1.0))
	return _boss_ladder(def, alarm, shift)


static func _boss_ladder(def: TierDef, alarm: TierAlarm, shift: int) -> float:
	return 1.0 + maxf(tuned(&"alarm/boss_step"), 0.0) * float(maxi(def.alarm_base + alarm.level + shift, 0))


## The enemies' health multiplier on `steps` rungs with `part` of the growth.
static func hp_scale(steps: int, part: float = 1.0) -> float:
	return 1.0 + maxf(tuned(&"alarm/hp_step"), 0.0) * float(steps) * part


## The share of the growth fighting room `ordinal` (from 1; 0 a rest, a boss, the stairs) of level `def` takes: the
## run's first tier's (TierDef.base) first `alarm/ramp_rooms` (k - 1) / that, the rest 1 - no jump at the soft
## start's end nor at a tier's door.
static func share(def: TierDef, ordinal: int) -> float:
	var rooms := roundi(tuned(&"alarm/ramp_rooms"))
	if ordinal <= 0 or rooms <= 0 or ordinal > rooms or not def.base:
		return 1.0
	return float(ordinal - 1) / float(rooms)


## The waves' scale of fighting room `ordinal` of `run`'s level: `wave/count_scale` with the rungs' gain (below 1 the
## cut, WaveThinning; above 1 more in the creeps' places), `added` as crowd_rungs. Not a modifier on that knob: the waves
## made in code ask here.
static func count_scale(run: RunState, ordinal: int, added: int = 0) -> float:
	var def := Tiers.def(run.level)
	var gain := maxf(tuned(&"alarm/count_step"), 0.0) * float(rungs(run, added))
	return Tuning.f(COUNT_KEY, WaveDirector.TUNING_DEFAULTS[COUNT_KEY]) + gain * share(def, ordinal)


## A room of `run` begins: the growth of its level's fighting room `ordinal` laid anew - the enemies' health, the next
## wave sooner (`added` as crowd_rungs), the health of its boss and of the bosses in its rooms (Knob.BOSS_HP).
static func enter(run: RunState, ordinal: int, added: int = 0) -> void:
	clear()
	var def := Tiers.def(run.level)
	var alarm := now(run, def.alarm_tier)
	var on := rungs(run, added)
	var part := share(def, ordinal)
	_scale(Tiers.hp_keys(), hp_scale(on, part))
	_scale(Tiers.boss_hp_keys(), _boss_ladder(def, alarm, run.alarm_shift))
	if def.boss != null and def.boss.hp_key != &"":
		_scale([def.boss.hp_key], boss_scale(def, alarm, run.alarm_shift))
	var sooner := maxf(tuned(&"alarm/overlap_step"), 0.0) * float(on) * part
	if sooner > 0.0:
		Tuning.add_modifier(SOURCE, NEXT_KEY, Tuning.Op.ADD, -sooner)


static func _scale(keys: Array[StringName], by: float) -> void:
	if is_equal_approx(by, 1.0):
		return
	for key: StringName in keys:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.MUL, by)


## The growth off.
static func clear() -> void:
	Tuning.remove_modifiers(SOURCE)
