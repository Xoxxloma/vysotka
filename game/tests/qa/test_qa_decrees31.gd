## Acceptance, rules 8yam (task 31, D-081; tasks/31_roomds.md): the decrees - fighting rooms with a condition.
## game-developer-3's frame (2f4a558: Decree, the plan's field, the knobs) - its parts by the rules as they
## come; each decree's own (8yam.6-11), the layout (8yam.1), the fork's sign (8yam.2), the board and the
## plate (8yam.3), the record (8yam.5) switched on by their markers.
## 8yam.4 - F1: decree/force 0-7 (the decree in the room, 0 none; the order of 8yam.6-11, 12a), decree/per_tier 2,
##   decree/enabled 1; TestCase decree/enabled 0.
## 8yam.1 - the ordinary fighting rooms: fight, skirmish, horde; never an elite room, a rest, an event, a
##   boss, the stairs. Open on tier 1: Капремонт, Уплотнение, Очередь, Тяжёлое решение; from tier 2 all.
## 8yam.12a (57042578): the seventh, «Тяжёлое решение» (heavy, decree/force 7, from tier 1) - in the lists once
##   the game gives it for decree/force 7 (game-developer2's slice; six before it).
## 8yam.3 - the strings (the scriptwriter's, abc0cec): DECREE_<ID>_NAME, DECREE_<ID>_RULE (one line),
##   DECREE_<ID>_BOARD_<N> 2-3 of them; the queue's QUEUE_WAIT_<N> and QUEUE_NEXT_<N>.
extends "res://tests/qa/qa_base.gd"

## §8ям.6-11, 12а in order: decree/force 1-7.
const ORDER: Array[StringName] = [&"capital", &"crowding", &"queue", &"flood", &"roulette", &"jog", &"heavy", &"appointment", &"audit", &"silence", &"rush", &"overtime"]
## §8яэ.3 (task 71): tier 3's own, open from tier 3 only.
const TIER_3: Array[StringName] = [&"appointment", &"audit", &"silence", &"rush", &"overtime"]
const NAMES: Array[String] = ["Капремонт", "Уплотнение", "Очередь", "Затопление", "Русская рулетка", "Бег трусцой", "Тяжёлое решение", "Приём по записи", "Внеплановая проверка", "Тишина в зале", "Аврал", "Сверхурочные"]
const TIER_1: Array[StringName] = [&"capital", &"crowding", &"queue", &"heavy"]
const FITS: Array[StringName] = [&"skirmish", &"fight", &"horde"]
const NOT_FITS: Array[StringName] = [&"elite", &"rest", &"rest_boss", &"event", &"boss", &"stairway"]


func test_the_decrees_knobs_order_and_tiers() -> bool:
	await start_main(31901, {})
	# The game's own defaults (F1) - the keys as the game registered them (never read here first).
	for pair: Array in [[&"decree/enabled", 1.0], [&"decree/force", 0.0], [&"decree/per_tier", 2.0]]:
		check(Tuning.has_key(pair[0]), "control: the game has read %s" % pair[0])
		check_near(Tuning.default_of(pair[0]), float(pair[1]), "§8ям.4 %s %s in the game" % [pair[0], pair[1]], 0.001)
	check_near(game_knob(&"decree/enabled"), 0.0, "§8ям.4 a test's decree/enabled 0 (TestCase)", 0.001)
	# decree/force N: the N-th of 8yam.6-11, 12a; 0 and past the last none.
	var order := _order()
	for n in range(0, order.size() + 2):
		knob(&"decree/force", float(n))
		var want: StringName = order[n - 1] if n >= 1 and n <= order.size() else &""
		check_eq(Decree.forced(), want, "§8ям.4 decree/force %d: %s" % [n, want if want != &"" else "none"])
	unknob(&"decree/force")
	# Open on tier 1: four (three before the seventh); from tier 2: all.
	for decree in order:
		check_eq(Decree.opens_on(decree, 1), TIER_1.has(decree), "§8ям.1 %s open on tier 1: %s" % [decree, TIER_1.has(decree)])
		if TIER_3.has(decree):
			check(not Decree.opens_on(decree, 2) and Decree.opens_on(decree, 3), "§8яэ.3 %s open from tier 3" % decree)
			continue
		check(Decree.opens_on(decree, 2) and Decree.opens_on(decree, 3), "§8ям.1 %s open from tier 2" % decree)
	# Only the ordinary fighting rooms take a decree.
	for type in FITS:
		check(Decree.fits(type), "§8ям.1 a %s takes a decree" % type)
	for type in NOT_FITS:
		check(not Decree.fits(type), "§8ям.1 a %s takes none" % type)
	await finish()
	return true


## The decrees the game has, in the rules' order: heavy once it came (8yam.12a), «Очередь» till it went (8yap.1,
## task 35.2) - by Decree.exists().
func _order() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ORDER:
		if Decree.exists(id):
			out.append(id)
	return out


func test_the_decrees_strings() -> bool:
	var order := _order()
	for n in order.size():
		var decree := order[n]
		var part := String(decree).to_upper()
		var name := ui_text(StringName("DECREE_%s_NAME" % part))
		var rule := ui_text(StringName("DECREE_%s_RULE" % part))
		var named: String = NAMES[ORDER.find(decree)]
		check_eq(name.to_lower(), named.to_lower(), "§8ям.3 DECREE_%s_NAME «%s»" % [part, named])
		check(not rule.is_empty() and rule != "DECREE_%s_RULE" % part and not rule.contains("\n"), "§8ям.3 DECREE_%s_RULE one line: «%s»" % [part, rule])
		var boards := 0
		for k in range(1, 6):
			var key := "DECREE_%s_BOARD_%d" % [part, k]
			if ui_text(StringName(key)) != key and not ui_text(StringName(key)).is_empty():
				boards += 1
		check(boards >= 2 and boards <= 3, "§8ям.3 %s: 2-3 board lines, %d" % [decree, boards])
	# The queue's own lines while it is in the game (8yap.1 took it out).
	for pattern: String in (["QUEUE_WAIT_%d", "QUEUE_NEXT_%d"] if Decree.exists(&"queue") else []):
		var key := pattern % 1
		check(ui_text(StringName(key)) != key and not ui_text(StringName(key)).is_empty(), "§8ям.8 %s in the table" % key)
	return true
