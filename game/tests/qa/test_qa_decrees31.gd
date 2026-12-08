## Acceptance, rules 8yam (task 31, D-081; tasks/31_roomds.md): the decrees - fighting rooms with a condition.
## game-developer-3's frame (2f4a558: Decree, the plan's field, the knobs) - its parts by the rules as they
## come; each decree's own (8yam.6-11), the layout (8yam.1), the fork's sign (8yam.2), the board and the
## plate (8yam.3), the record (8yam.5) switched on by their markers.
## 8yam.4 - F1: decree/force 0-6 (the decree in the room, 0 none; the order of 8yam.6-11), decree/per_tier 2,
##   decree/enabled 1; TestCase decree/enabled 0.
## 8yam.1 - the ordinary fighting rooms: fight, skirmish, horde; never an elite room, a rest, an event, a
##   boss, the stairs. Open on tier 1: Капремонт, Уплотнение, Очередь; from tier 2 all six.
## 8yam.3 - the strings (the scriptwriter's, abc0cec): DECREE_<ID>_NAME, DECREE_<ID>_RULE (one line),
##   DECREE_<ID>_BOARD_<N> 2-3 of them; the queue's QUEUE_WAIT_<N> and QUEUE_NEXT_<N>.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name Decree"
## §8ям.6-11 in order: decree/force 1-6.
const ORDER: Array[StringName] = [&"capital", &"crowding", &"queue", &"flood", &"roulette", &"jog"]
const NAMES: Array[String] = ["Капремонт", "Уплотнение", "Очередь", "Затопление", "Русская рулетка", "Бег трусцой"]
const TIER_1: Array[StringName] = [&"capital", &"crowding", &"queue"]
const FITS: Array[StringName] = [&"skirmish", &"fight", &"horde"]
const NOT_FITS: Array[StringName] = [&"elite", &"rest", &"rest_boss", &"event", &"boss", &"stairway"]


func test_the_decrees_knobs_order_and_tiers() -> bool:
	if not awaits_text(MARK, "rules 8ям.4: the decrees"):
		return true
	await start_main(31901, {})
	# The game's own defaults (F1) - the keys as the game registered them (never read here first).
	for pair: Array in [[&"decree/enabled", 1.0], [&"decree/force", 0.0], [&"decree/per_tier", 2.0]]:
		check(Tuning.has_key(pair[0]), "control: the game has read %s" % pair[0])
		check_near(Tuning.default_of(pair[0]), float(pair[1]), "§8ям.4 %s %s in the game" % [pair[0], pair[1]], 0.001)
	check_near(game_knob(&"decree/enabled"), 0.0, "§8ям.4 a test's decree/enabled 0 (TestCase)", 0.001)
	# decree/force N: the N-th of 8yam.6-11; 0 and past 6 none.
	for n in range(0, ORDER.size() + 2):
		knob(&"decree/force", float(n))
		var want: StringName = ORDER[n - 1] if n >= 1 and n <= ORDER.size() else &""
		check_eq(Decree.forced(), want, "§8ям.4 decree/force %d: %s" % [n, want if want != &"" else "none"])
	unknob(&"decree/force")
	# Open on tier 1: three; from tier 2: all six.
	for decree in ORDER:
		check_eq(Decree.opens_on(decree, 1), TIER_1.has(decree), "§8ям.1 %s open on tier 1: %s" % [decree, TIER_1.has(decree)])
		check(Decree.opens_on(decree, 2) and Decree.opens_on(decree, 3), "§8ям.1 %s open from tier 2" % decree)
	# Only the ordinary fighting rooms take a decree.
	for type in FITS:
		check(Decree.fits(type), "§8ям.1 a %s takes a decree" % type)
	for type in NOT_FITS:
		check(not Decree.fits(type), "§8ям.1 a %s takes none" % type)
	await finish()
	return true


func test_the_decrees_strings() -> bool:
	if not awaits_text(MARK, "rules 8ям.3: the decrees' strings"):
		return true
	for n in ORDER.size():
		var decree := ORDER[n]
		var part := String(decree).to_upper()
		var name := ui_text(StringName("DECREE_%s_NAME" % part))
		var rule := ui_text(StringName("DECREE_%s_RULE" % part))
		check_eq(name.to_lower(), NAMES[n].to_lower(), "§8ям.3 DECREE_%s_NAME «%s»" % [part, NAMES[n]])
		check(not rule.is_empty() and rule != "DECREE_%s_RULE" % part and not rule.contains("\n"), "§8ям.3 DECREE_%s_RULE one line: «%s»" % [part, rule])
		var boards := 0
		for k in range(1, 6):
			var key := "DECREE_%s_BOARD_%d" % [part, k]
			if ui_text(StringName(key)) != key and not ui_text(StringName(key)).is_empty():
				boards += 1
		check(boards >= 2 and boards <= 3, "§8ям.3 %s: 2-3 board lines, %d" % [decree, boards])
	for pattern: String in ["QUEUE_WAIT_%d", "QUEUE_NEXT_%d"]:
		var key := pattern % 1
		check(ui_text(StringName(key)) != key and not ui_text(StringName(key)).is_empty(), "§8ям.8 %s in the table" % key)
	return true
