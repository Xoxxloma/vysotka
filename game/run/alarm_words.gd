## Rules §8яю.2: what the player reads of the tiers' alarms - the boards' lines (HouseVoice), the plate at the
## shelter's door, the run's summary. Before the first win over the first tier's boss (alarm.gd known()) no line at
## all. No class_name: preload("res://run/alarm_words.gd").
extends RefCounted

const ALARM := preload("res://run/alarm.gd")
const SEP := " · "
## The plate's levels a row: more do not fit its width.
const DOOR_ROW := 2


## `change` as the boss's room's boards say it: the first tier's first win, a level risen; "" nothing - a fall is the
## door's (fallen()), another boss's first win changes nothing he meets.
static func of_change(change: AlarmChange) -> String:
	if not ALARM.known():
		return ""
	match change.cause:
		AlarmChange.Cause.FIRST_WIN:
			return Strings.of(&"ALARM_FIRST_WIN") if Tiers.def(change.tier).base else ""
		AlarmChange.Cause.RISE:
			return _risen(change)
		AlarmChange.Cause.FALL:
			return ""
	return ""


## The whole alarm by its own line, the first level by its; the levels between (`alarm/cap` over 2) as the door does.
static func _risen(change: AlarmChange) -> String:
	if change.now >= ALARM.cap():
		return Strings.of(&"ALARM_UP_2") % change.tier
	if change.now == 1:
		return Strings.of(&"ALARM_UP_1") % change.tier
	return Strings.of(&"ALARM_DOOR") % [change.tier, change.now, ALARM.cap()]


## The levels lost and not told yet, a line each; none for `run` that does not count (its levels are not the save's).
static func fallen(run: RunState) -> Array[String]:
	var out: Array[String] = []
	if not run.writes_progress or not ALARM.known():
		return out
	for tier in range(1, Tiers.MOST + 1):
		var news := ALARM.saved(tier).news
		if news != null and news.cause == AlarmChange.Cause.FALL:
			out.append(Strings.of(&"ALARM_DOWN") % tier)
	return out


## The player has read fallen() and the levels of at_door(): no change is news any more - a rise he left the boss's
## room without seeing either, so that a later fall from it is.
static func tell_levels(run: RunState) -> void:
	if not run.writes_progress or not ALARM.known():
		return
	for tier in range(1, Tiers.MOST + 1):
		ALARM.shown(tier)


## The tiers' alarms `run` stands on, DOOR_ROW a row.
static func at_door(run: RunState) -> Array[String]:
	var levels: Array[TierAlarm] = []
	for tier in range(1, Tiers.MOST + 1):
		levels.append(ALARM.now(run, tier))
	var told := PackedStringArray()
	for alarm in _told_of(levels):
		told.append(Strings.of(&"ALARM_DOOR") % [alarm.tier, alarm.level, alarm.cap])
	var out: Array[String] = []
	for at in range(0, told.size(), DOOR_ROW):
		out.append(SEP.join(told.slice(at, at + DOOR_ROW)))
	return out


## A line for the boards of the tier's room `room` under `alarm`, the next one each room; "" on no alarm.
static func in_room(alarm: TierAlarm, room: int) -> String:
	if alarm.level <= 0 or not ALARM.known():
		return ""
	var keys := LedBoard.numbered("ALARM_ROOM_%d")
	return "" if keys.is_empty() else Strings.of(keys[posmod(room - 1, keys.size())])


## The save's alarms after a run: each one's level and the wins to the next.
static func in_summary() -> Array[String]:
	var levels: Array[TierAlarm] = []
	for tier in range(1, Tiers.MOST + 1):
		levels.append(ALARM.saved(tier))
	var out: Array[String] = []
	for alarm in _told_of(levels):
		if alarm.level >= alarm.cap:
			out.append(Strings.of(&"ALARM_SUMMARY_FULL") % alarm.tier)
		else:
			out.append(Strings.of(&"ALARM_SUMMARY") % [alarm.tier, alarm.level, alarm.cap, alarm.to_next])
	return out


## Those of `levels` the player is told of: the first tier's always, another's once its boss was won or it has a level.
static func _told_of(levels: Array[TierAlarm]) -> Array[TierAlarm]:
	var out: Array[TierAlarm] = []
	if not ALARM.known():
		return out
	for alarm in levels:
		if Tiers.def(alarm.tier).base or alarm.beaten or alarm.level > 0:
			out.append(alarm)
	return out
