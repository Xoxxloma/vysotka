## Extension probe «a new tier with its own boss» (docs/tasks/113_alarm.md §9; docs/engineering.md §14 П4, П10): what
## grows with a tier takes a new tier and its bosses through their rows alone. Green means, with no file of the game
## edited:
## 1. a level's row says the rungs it stands on (alarm_base); a row without them is no level;
## 2. a level's own boss grows with its level by the knob its BossDef names (hp_key) - no list of bosses anywhere - and
##    by its own first steps where its row has them (hp_shares);
## 3. a boss inside the tier's rooms grows by its knob's trait (Knob.BOSS_HP).
extends TestCase

const OWNER := preload("res://tests/extension/probe_boss_health.gd")
const ALARM := preload("res://run/alarm.gd")
const TIER := 2
const NEW_TIER := 5
const BASE := 4
const BOSS := {
	"id": &"probe_boss", "name_key": &"", "role": &"probe_boss", "scene": "res://tests/extension/probe_boss.tscn",
	"room": "res://tests/extension/probe_boss_room.gd", "arena": &"t2_pillar_hall", "intro": "", "track": &"",
	"board": &"BOSS2", "sign_key": &"ROUTE_T2_BOSS", "trophies": [], "house_key": "", "house_field": "",
	"house_line": &"", "hp_key": OWNER.LEVEL_BOSS,
}


func cleanup() -> void:
	ALARM.clear()
	TierDef.take_boss(TIER)
	Knob.take(OWNER)
	super()


func test_a_new_level_says_its_rungs_in_its_row() -> bool:
	var row := TierDef.TABLE[TIER].duplicate()
	row["alarm_base"] = BASE
	check_eq(TierDef.from_row(NEW_TIER, false, row).alarm_base, BASE, "its base its row's")
	row.erase("alarm_base")
	check(not TierDef.row_errors(row).is_empty(), "a row with no base is no level")
	return true


func test_a_new_boss_grows_by_the_knob_its_row_names() -> bool:
	check(BossDef.row_errors(BOSS).is_empty(), "its row a BossDef's: %s" % [BossDef.row_errors(BOSS)])
	var run := _run()
	ALARM.enter(run, 0)
	check(not Tuning.has_modifiers(OWNER.LEVEL_BOSS) and not Tuning.has_modifiers(OWNER.ROOM_BOSS), "control: neither known before")
	TierDef.give_boss(TIER, BossDef.from_row(BOSS))
	Knob.give(OWNER)
	ALARM.enter(run, 0)
	var rungs := ALARM.boss_scale(Tiers.def(TIER), ALARM.now(run, TIER))
	check(rungs > 1.0, "control: the tier's bosses grow (×%.2f)" % rungs)
	for key: StringName in [OWNER.LEVEL_BOSS, OWNER.ROOM_BOSS]:
		check_near(OWNER.hp(key), Knob.default_of(key) * rungs, "%s grows with its tier" % key)
	ALARM.clear()
	check_near(OWNER.hp(OWNER.LEVEL_BOSS), OWNER.TUNING[OWNER.LEVEL_BOSS], "its own again after")
	return true


## A row with its own first steps: they stand in place of the rungs, in their order.
func test_a_new_boss_s_own_first_steps_are_its_row_s() -> bool:
	var row := BOSS.duplicate()
	row["hp_shares"] = [OWNER.FIRST_SHARE]
	check(BossDef.row_errors(row).is_empty(), "a BossDef's row")
	TierDef.give_boss(TIER, BossDef.from_row(row))
	Knob.give(OWNER)
	ALARM.enter(_run(), 0)
	check_near(OWNER.hp(OWNER.LEVEL_BOSS), Knob.default_of(OWNER.LEVEL_BOSS) * Knob.default_of(OWNER.FIRST_SHARE), "before the first win its own share")
	var won := ALARM.saved(TIER)
	won.beaten = true
	ALARM.keep(won)
	ALARM.enter(_run(), 0)
	check_near(OWNER.hp(OWNER.LEVEL_BOSS), Knob.default_of(OWNER.LEVEL_BOSS) * ALARM.boss_scale(Tiers.def(TIER), won), "past its shares the rungs")
	return true


## A run on the tier, past its door.
static func _run() -> RunState:
	var run := RunState.start(1)
	run.level = TIER
	ALARM.begin_run(run)
	return run
