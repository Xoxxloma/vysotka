## Rules §8яю.2, the tiers' alarms as the player sees them, on the game's own scene and defaults: nowhere before the
## first win over the first tier's boss; after it on the plate at the shelter's door, the instrument's lamp, the rooms' boards,
## the boss's boards, the run's summary and in one talk after a rise; a level lost is told once; a preset's run tells no
## change. The rule itself: test_alarm.gd.
extends TestCase

const ALARM := preload("res://run/alarm.gd")
const META_PRESETS := preload("res://run/meta_presets.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const MAIN := preload("res://main.gd")
const ALARM_LAMP := preload("res://ui/alarm_lamp.gd")
const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_alarm_show"
const RUN_SEED := 1131
## The word of every line of it.
const WORD := "ТРЕВОГ"
## The longest wait for the beaten boss's words, in physics frames.
const WORDS_FRAMES := 1200

var _scene: MAIN


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	_drop_scene()
	MetaStore.lay_preset(null, {})
	ALARM.clear()
	Tiers.clear_numbers()
	tree.paused = false
	super()


func _drop_scene() -> void:
	if is_instance_valid(_scene):
		_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null


## Tier `tier`'s alarm in the save: its level, its boss won before or not, the change not told yet.
func _keep(tier: int, level: int, beaten: bool = true, wins: int = 0, news: AlarmChange = null) -> void:
	var alarm := ALARM.saved(tier)
	alarm.level = level
	alarm.beaten = beaten
	alarm.wins = wins
	alarm.news = news
	ALARM.keep(alarm)


## The game from its start to the shelter, as after a return.
func _shelter() -> void:
	_drop_scene()
	MetaStore.add_story_return()
	MAIN.pending_seed = RUN_SEED
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	await RunSteps.past_the_intro(_scene.director)


## The hero to the shelter's door; the plate's words there.
func _plate_at_the_door() -> String:
	_scene.player.teleport(_scene.director.basement_talk().exit().exit_from())
	await physics_frames(4)
	check(_scene.director.basement_talk().is_exit_hinted(), "control: at the shelter's door")
	return _scene.overlay.hud.house_text()


func _lamp() -> ALARM_LAMP:
	return _scene.overlay.hud.find_child("AlarmLamp", true, false) as ALARM_LAMP


## Every line the room's boards have shown or will.
func _on_boards() -> String:
	var lines := PackedStringArray()
	for board: LedBoard in _scene.arena.find_children("*", "LedBoard", true, false):
		lines.append(board.shown)
		lines.append_array(PackedStringArray(board.queue))
	return "\n".join(lines)


## The first of the run's fighting rooms from `from` on that has a board, entered; false none.
func _to_a_board() -> bool:
	var director := _scene.director
	for room in range(director.run.room, director.plan().size()):
		director.run.room = room
		director.start_room()
		await physics_frames(3)
		var info := director.room_info()
		if info.fight and info.type != Tiers.BOSS and not _on_boards().is_empty():
			return true
	return false


## The boss's room, its boss won - its last word on the boards by then with `word`.
func _win(word: bool = false) -> void:
	_scene.director.run.room = _scene.director.plan().size()
	_scene.director.start_room()
	await physics_frames(3)
	check(not _on_boards().is_empty(), "control: his room has a board")
	if word:
		for board: LedBoard in _scene.arena.find_children("*", "LedBoard", true, false):
			board.last_word("ПРИЁМ ОКОНЧЕН", 0.0)
	_scene.director.services.bosses.win_tier()


func _summary_shown() -> String:
	var plate := SummaryPlate.new()
	add_node(plate)
	var summary := RunSummary.new()
	summary.tier = 1
	summary.level = 1
	plate.show_summary(summary)
	return plate.alarm.text()


static func _is_on_alarm(text: String) -> bool:
	return text.to_upper().contains(WORD)


## The lamp seen with `level` of its parts lit, as many of them as the alarm has levels.
func _check_lamp(level: int, told: String) -> void:
	check(_lamp().is_visible_in_tree(), "%s: seen" % told)
	check_eq([_lamp().level, _lamp().cap], [level, ALARM.cap()], "%s: the parts lit, all of them" % told)


func test_no_word_of_it_before_the_first_win() -> bool:
	_keep(1, 0, false)
	await _shelter()
	check(not ShelterTalks.conditions(ShelterTalks.facts()).has(ShelterTalks.RISEN), "the talk")
	check(not _is_on_alarm(_summary_shown()), "the summary")
	check(not _is_on_alarm(await _plate_at_the_door()), "the plate at the door")
	await RunSteps.out_of_basement(_scene.director)
	check(not _lamp().is_visible_in_tree(), "the lamp, unlit too")
	check(await _to_a_board(), "control: a room with a board")
	check(not _is_on_alarm(_on_boards()), "the rooms' boards: %s" % _on_boards())
	return true


func test_after_the_first_win_every_place_says_the_level() -> bool:
	_keep(1, 1)
	await _shelter()
	check_eq(_summary_shown().split("\n")[1], Strings.fill(&"ALARM_SUMMARY", {"tier": 1, "level": 1, "top": ALARM.cap(), "wins": ALARM.saved(1).to_next}), "the summary: the level, the wins to the next")
	check_eq(await _plate_at_the_door(), Strings.fill(&"ALARM_DOOR", {"tier": 1, "level": 1, "top": ALARM.cap()}), "the plate: the first tier alone, no other was won")
	await RunSteps.out_of_basement(_scene.director)
	_check_lamp(1, "the lamp")
	check(await _to_a_board(), "control: a room with a board")
	check(_is_on_alarm(_on_boards()), "a room's boards: %s" % _on_boards())
	return true


## No level yet, but the player knows of it: the marks are empty, the rooms calm.
func test_a_known_alarm_of_no_level() -> bool:
	_keep(1, 0)
	_keep(2, ALARM.cap())
	await _shelter()
	var plate := await _plate_at_the_door()
	check(plate.contains(Strings.fill(&"ALARM_DOOR", {"tier": 1, "level": 0, "top": ALARM.cap()})), "the first tier's: %s" % plate)
	check(plate.contains(Strings.fill(&"ALARM_DOOR", {"tier": 2, "level": ALARM.cap(), "top": ALARM.cap()})), "a won tier's: %s" % plate)
	check(_summary_shown().contains(Strings.of(&"ALARM_SUMMARY_FULL") % 2), "the whole alarm: no wins to the next")
	await RunSteps.out_of_basement(_scene.director)
	_check_lamp(0, "the lamp unlit")
	check(await _to_a_board(), "control: a room with a board")
	check(not _is_on_alarm(_on_boards()), "no alarm on the tier: %s" % _on_boards())
	return true


func test_the_boss_s_boards_say_why_it_rose() -> bool:
	await _shelter()
	await RunSteps.out_of_basement(_scene.director)
	await _win()
	check(_on_boards().contains(Strings.of(&"ALARM_FIRST_WIN")), "the first win: %s" % _on_boards())
	check(ALARM.saved(1).news == null, "told")
	var rises: Dictionary[int, StringName] = {0: &"ALARM_UP_1", ALARM.cap() - 1: &"ALARM_UP_2"}
	for level in rises:
		_keep(1, level, true, ALARM.saved(1).to_next + ALARM.saved(1).wins - 1)
		await _shelter()
		await RunSteps.out_of_basement(_scene.director)
		await _win()
		check_eq(ALARM.saved(1).level, level + 1, "control: it rose")
		check(_on_boards().contains(Strings.of(rises[level]) % 1), "to %d: %s" % [level + 1, _on_boards()])
	return true


## On the instrument, which the shelter has not; each tier's own alarm; none on the roof.
func test_the_lamp_has_the_alarm_of_the_tier_he_is_on() -> bool:
	Tuning.add_modifier(SOURCE, &"alarm/cap", Tuning.Op.SET, 3.0)
	_keep(1, 1)
	_keep(2, 3)
	await _shelter()
	check(not _lamp().is_visible_in_tree(), "none in the shelter")
	await RunSteps.out_of_basement(_scene.director)
	_check_lamp(1, "tier 1")
	for level: int in [2, 3]:
		_scene.director.services.rooms.enter_tier(level)
		await physics_frames(3)
		_check_lamp(ALARM.saved(level).level, "tier %d" % level)
	_scene.director.services.rooms.enter_tier(Tiers.roof_level())
	await physics_frames(3)
	check(not _lamp().is_visible_in_tree(), "none on the roof")
	return true


## The level the win raised is lit in the same tick: he may leave the boss's room within seconds.
func test_a_rise_lights_the_lamp_at_once_in_a_flash() -> bool:
	for level: int in ALARM.cap():
		_keep(1, level, true, ALARM.saved(1).to_next + ALARM.saved(1).wins - 1)
		await _shelter()
		await RunSteps.out_of_basement(_scene.director)
		_check_lamp(level, "before")
		check_eq(_lamp().beat, 1.0, "no flash as the tier begins")
		await _win()
		_check_lamp(level + 1, "risen")
		check(_lamp().beat < 1.0, "flashing")
		await seconds(1.0)
		check_eq(_lamp().beat, 1.0, "over within a second")
		_check_lamp(level + 1, "stays")
	return true


## The first win tells him of the alarm, its level still none; a win that raises nothing changes nothing.
func test_a_win_that_raises_nothing_does_not_flash() -> bool:
	await _shelter()
	await RunSteps.out_of_basement(_scene.director)
	await _win()
	_check_lamp(0, "the first win")
	check_eq(_lamp().beat, 1.0, "the first win: no flash")
	await _shelter()
	await RunSteps.out_of_basement(_scene.director)
	await _win()
	check_eq(ALARM.saved(1).level, 1, "control: the second raises it")
	check(_lamp().beat < 1.0, "control: a flash")
	_keep(1, 1, true, 0)
	await _shelter()
	await RunSteps.out_of_basement(_scene.director)
	await _win()
	check_eq(ALARM.saved(1).level, 1, "control: no rise")
	_check_lamp(1, "no rise")
	check_eq(_lamp().beat, 1.0, "no rise: no flash")
	return true


func test_a_level_lost_is_told_at_the_door_once() -> bool:
	_keep(1, 1, true, 0, AlarmChange.of(1, 2, 1, AlarmChange.Cause.FALL))
	var down := Strings.of(&"ALARM_DOWN") % 1
	await _shelter()
	var plate := await _plate_at_the_door()
	check(plate.begins_with(down), "before the levels: %s" % plate)
	check(plate.contains(Strings.fill(&"ALARM_DOOR", {"tier": 1, "level": 1, "top": ALARM.cap()})), "the level now: %s" % plate)
	await _shelter()
	plate = await _plate_at_the_door()
	check(not plate.contains(down), "the next time the level alone: %s" % plate)
	return true


## The levels are the shelter's: in the run the lamp has the tier's.
func test_the_plate_leaves_the_levels_in_the_shelter() -> bool:
	_keep(1, 1)
	await _shelter()
	check(_is_on_alarm(await _plate_at_the_door()), "control: the plate at the door")
	await RunSteps.out_of_basement(_scene.director)
	check_eq(_scene.overlay.hud.house_text(), "", "none in the first room")
	_check_lamp(1, "the lamp there")
	return true


## He leaves while the boss's last word stands: the rise is the door's level - and the level lost after it is said.
func test_a_rise_left_unseen_is_the_door_s_level() -> bool:
	_keep(1, 0, true, ALARM.saved(1).to_next - 1)
	await _shelter()
	await RunSteps.out_of_basement(_scene.director)
	await _win(true)
	check_eq(ALARM.saved(1).level, 1, "control: it rose")
	check(not _on_boards().contains(Strings.of(&"ALARM_UP_1") % 1), "the last word stands: %s" % _on_boards())
	check(ALARM.saved(1).news != null, "not seen: not told")
	await _shelter()
	check(ALARM.saved(1).news != null, "nor in the shelter before its door")
	var plate := await _plate_at_the_door()
	check(plate.contains(Strings.fill(&"ALARM_DOOR", {"tier": 1, "level": 1, "top": ALARM.cap()})), "the door has the level: %s" % plate)
	check(ALARM.saved(1).news == null, "told there")
	var run := RunState.new()
	run.writes_progress = true
	for death in roundi(ALARM.tuned(&"alarm/decay_deaths")):
		ALARM.new().death(run)
	check_eq(ALARM.saved(1).level, 0, "control: lost again")
	await _shelter()
	plate = await _plate_at_the_door()
	check(plate.contains(Strings.of(&"ALARM_DOWN") % 1), "the loss is said: %s" % plate)
	return true


func test_a_level_lost_goes_on_in_the_first_room_till_it_is_read() -> bool:
	var down := Strings.of(&"ALARM_DOWN") % 1
	var fall := AlarmChange.of(1, 2, 1, AlarmChange.Cause.FALL)
	_keep(1, 1, true, 0, fall)
	await _shelter()
	await _plate_at_the_door()
	await RunSteps.out_of_basement(_scene.director)
	check_eq(_scene.overlay.hud.house_text(), down, "left at once: it alone, no levels")
	_keep(1, 1, true, 0, fall)
	await _shelter()
	await _plate_at_the_door()
	await seconds(RunDirector.Services.TalksPart.HOUSE_SUMMARY_SEC + 0.5)
	check(_scene.overlay.hud.house_text().contains(down), "it stands while he does")
	await RunSteps.out_of_basement(_scene.director)
	check_eq(_scene.overlay.hud.house_text(), "", "read in the shelter: not again")
	return true


## The beaten boss's words and «ЯРУС ПРОЙДЕН» to their end.
func _words_over() -> void:
	var over: Array[bool] = [false]
	_scene.director.services.bosses.tier_done_told.connect(func() -> void: over[0] = true, CONNECT_ONE_SHOT)
	for step in WORDS_FRAMES:
		if over[0]:
			break
		await physics_frames(1)
	check(over[0], "control: his words over")
	await physics_frames(2)


## The plate comes after the boss's words, with the line of his boards.
func test_the_change_is_on_the_plate_after_the_boss_s_words() -> bool:
	await _shelter()
	await RunSteps.out_of_basement(_scene.director)
	await _win()
	check_eq(_scene.overlay.hud.house_text(), "", "not over his words")
	await _words_over()
	check_eq(_scene.overlay.hud.house_text(), Strings.of(&"ALARM_FIRST_WIN"), "after them")
	await seconds(RunDirector.Services.TalksPart.HOUSE_SUMMARY_SEC + 0.5)
	check_eq(_scene.overlay.hud.house_text(), "", "for its time")
	return true


func test_a_win_that_raises_nothing_lights_no_plate() -> bool:
	_keep(1, 0, true, 0)
	await _shelter()
	await RunSteps.out_of_basement(_scene.director)
	await _win()
	check_eq(ALARM.saved(1).level, 0, "control: no rise yet")
	await _words_over()
	check_eq(_scene.overlay.hud.house_text(), "", "no change: no plate")
	return true


## He leaves the boss's room before the words are over: the line does not follow him, nor wait for the next boss.
func test_the_change_is_gone_with_the_boss_s_room() -> bool:
	await _shelter()
	await RunSteps.out_of_basement(_scene.director)
	await _win()
	_scene.director.run.room = 1
	_scene.director.start_room()
	await physics_frames(3)
	_scene.director.services.talks.tell_alarm()
	await physics_frames(2)
	check_eq(_scene.overlay.hud.house_text(), "", "none past his room")
	return true


## A preset stands on its own levels: the plate has them, a change of the save's waits for a run on the save.
func test_a_preset_s_run_tells_no_change() -> bool:
	_keep(1, 1, true, 0, AlarmChange.of(1, 2, 1, AlarmChange.Cause.FALL))
	Tuning.add_modifier(SOURCE, MetaPerks.START_PRESET, Tuning.Op.SET, float(META_PRESETS.RUNS_15_KNOB))
	await _shelter()
	var plate := await _plate_at_the_door()
	check(not plate.contains(Strings.of(&"ALARM_DOWN") % 1), "no change: %s" % plate)
	check(plate.contains(Strings.fill(&"ALARM_DOOR", {"tier": 1, "level": META_PRESETS.ALARMS[0], "top": ALARM.cap()})), "the preset's level: %s" % plate)
	check(ALARM.saved(1).news != null, "the save's change waits")
	await RunSteps.out_of_basement(_scene.director)
	await _win()
	check(not _is_on_alarm(_on_boards()), "its win says nothing: %s" % _on_boards())
	_check_lamp(META_PRESETS.ALARMS[0], "the preset's level")
	check_eq(_lamp().beat, 1.0, "no flash")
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


## A sign no board has is a hole in the line.
func test_the_boards_have_every_sign_of_the_lines() -> bool:
	var keys: Array[StringName] = [&"ALARM_FIRST_WIN", &"ALARM_UP_1", &"ALARM_UP_2", &"ALARM_DOOR"]
	keys.append_array(LedBoard.numbered("ALARM_ROOM_%d"))
	for key in keys:
		for sign_at in Strings.fill(key, {"tier": 1, "level": 0, "top": ALARM.cap()}).replace("%d", "0"):
			check(LedBoard.DOTS.has(sign_at), "%s: «%s»" % [key, sign_at])
	return true
