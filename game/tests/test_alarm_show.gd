## Rules §8яю.2, the tiers' alarms as the player sees them: one talk in the shelter after a rise. The rule itself:
## test_alarm.gd.
extends TestCase

const ALARM := preload("res://run/alarm.gd")


## Tier `tier`'s alarm in the save: its level, its boss won before or not, the change not told yet.
func _keep(tier: int, level: int, beaten: bool = true, wins: int = 0, news: AlarmChange = null) -> void:
	var alarm := ALARM.saved(tier)
	alarm.level = level
	alarm.beaten = beaten
	alarm.wins = wins
	alarm.news = news
	ALARM.keep(alarm)


func test_no_word_of_it_before_the_first_win() -> bool:
	_keep(1, 1, false)
	check(not ShelterTalks.conditions(ShelterTalks.facts()).has(ShelterTalks.RISEN), "the talk")
	return true


func test_the_three_speak_of_a_rise_once() -> bool:
	MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SAID_FIRST, 1)
	_keep(1, 1)
	_check_entry(true, "a rise")
	_check_entry(false, "said")
	_keep(2, 1)
	_check_entry(true, "another tier's")
	_keep(1, 0)
	_check_entry(false, "a fall is the plate's")
	_keep(1, 1)
	_check_entry(true, "a rise again")
	return true


## A line that ranks higher first: the rise waits for the next return.
func test_a_rise_waits_for_a_greater_news() -> bool:
	_keep(1, 1)
	var said := ShelterTalks.entry()
	check_eq(said[0]["cond"], ShelterTalks.FIRST, "control: the first meeting first")
	_check_entry(true, "the rise after it")
	return true


func _check_entry(of_alarm: bool, told: String) -> void:
	var said := ShelterTalks.entry()
	var cond: StringName = said[0]["cond"] if not said.is_empty() else &""
	check(cond != &"" and (cond == ShelterTalks.RISEN) == of_alarm, "%s: %s" % [told, said])
