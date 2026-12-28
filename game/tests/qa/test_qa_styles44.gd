## Acceptance, rules §8яс, step 1 of the styles: every card's style the catalog's «Стили» (1), the card says its style
## and count (2), the leading style by the cards taken (3), a choice holds one of the leading style on a place of its
## own (4-5), off at upgrade/styles 0 (6), the record (7). The four styles: §8яу.17.
extends "res://tests/qa/qa_base.gd"

## docs/catalog.md's «Стили».
const CATALOG := preload("res://tests/qa/catalog_table.gd")

## A run with its rewards (the drum's loop as the game comes), no harm;
## an upgrade after every fighting room (reward/upgrade_every 1: three choices in three rooms).
const RUN := {
	&"upgrade/styles": 1.0,
	&"reward/upgrade_every": 1.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0,
	&"shooter/bottle_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}
## The catalog's names of the styles (§8яс.1, the player's names) and its list of none.
const CATALOG_STYLES := {"Тяжеловес": &"heavy", "Проныра": &"agile", "Стрелок": &"shooter", "Любитель хрома": &"psych"}
const CATALOG_NONE: Array[String] = ["Нейтральные"]
## §8яу.17: the four styles.
const STYLES: Array[StringName] = [&"heavy", &"agile", &"shooter", &"psych"]
const STEP := 3
## Draws of the 4-5 checks (each its own seed).
const DRAWS := 60

var _dir := ""


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, RUN.merged(knobs, true))
	no_hit_stop()
	keyboard_device()
	_dir = OS.get_user_data_dir().path_join("qa_styles44_%d" % OS.get_process_id())
	(main.get(&"run_log") as RunLog).directory = _dir
	await physics_frames(3)


func _cleanup() -> void:
	if _dir.is_empty():
		return
	for file in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(file))
	DirAccess.remove_absolute(_dir)


# --- 1: the marks ---------------------------------------------------------------------------------------------

## 1: the catalog's «Стили» - each name a card, each card's style the catalog's; every card of the game in it once.
## At step 2 of the styles (§8яс.11) the catalog lists its cards too - the step's pool of upgrades and of passives;
## its rungs and crossings stand apart in their own lines («- Ступени …», «- Пересечения …», not «- **»).
func test_the_marks_are_the_catalog_s() -> bool:
	await _start(44501)
	knob(&"upgrade/styles_step", 2.0)
	var titles := _titles()
	var named: Dictionary = {}
	for head: String in CATALOG.STYLES:
		var style := &""
		var listed := false
		for name: String in CATALOG_STYLES:
			if head.begins_with(name):
				style = CATALOG_STYLES[name]
				listed = true
		for none: String in CATALOG_NONE:
			listed = listed or head.begins_with(none)
		check(listed, "control: a list of the catalog's «Стили»: %s" % head)
		for title: String in CATALOG.STYLES[head]:
			check(titles.has(title), "§8яс.1 «%s» of the catalog is a card of the game" % title)
			check(not named.has(title), "§8яс.1 «%s» in one list of the catalog only" % title)
			named[title] = style
			if titles.has(title):
				check_eq(Styles.style_of(titles[title]), style, "§8яс.1 «%s» (%s): the catalog's style" % [title, titles[title]])
	for title: String in titles:
		check(named.has(title), "§8яс.1 the card «%s» (%s) is in the catalog's «Стили»" % [title, titles[title]])
	# §8яу.17: the psychosis cards wear the mark of «Псих».
	for title: String in ["Без тормозов", "Препарат Н-7", "Эффект Неверова", "Синтез Корчатова", "Конспект"]:
		check(titles.has(title) and Styles.style_of(titles[title]) == &"psych", "§8яу.17 the psychosis card «%s» is the psych's" % title)
	await finish()
	_cleanup()
	return true


## Every card's title -> its id: the upgrades of the step's pool, the augmentations, the trophies, the teacher's
## perks.
func _titles() -> Dictionary:
	var out := {}
	for id: StringName in Upgrades.pool():
		out[String(Upgrades.title_of(id))] = id
	for id: StringName in ModuleDb.augment_actives() + ModuleDb.passive_ids():
		out[String(ModuleDb.get_def(id).title)] = id
	for row: Dictionary in ModuleDb.TROPHY_ROWS:
		out[ModuleDb.get_def(row["id"]).title] = StringName(row["id"])
	for id: StringName in TeacherTasks.PERKS:
		out[String(TeacherTasks.perk_title(id))] = id
	return out


# --- 2, 3, 7: a run's choices ---------------------------------------------------------------------------------

## 2, 3, 7 in a run of the game: before the first choice (the drum's starting module in) no leading style; each
## upgrade's cards say their style and its count; a card of a style taken leads; a second of another style - a
## tie, the last leads; each choice after the first holds a card of the leading style. The record: each card
## taken with its style; the run's result - the cards of each style and the leading one at its end.
func test_the_choices_of_a_run_lead_by_the_cards_taken() -> bool:
	await _start(44502)
	var run: RunState = director.run
	check(not drum.drum.module_ids().is_empty(), "control: the drum's starting module in (%s)" % [drum.drum.module_ids()])
	check(run.cards_taken.is_empty(), "§8яс.3 the starting module not counted: no card taken: %s" % [run.cards_taken])
	check_eq(Styles.leading(run), &"", "§8яс.3 no leading style before the first card of one")
	var taken: Array[StringName] = []
	var choices := 0
	var seen := 0
	var rooms: PackedStringArray = []
	for step in 14:
		if choices >= 3:
			break
		rooms.append("%s %s" % [room_label(), director.room_type()])
		await clear_room(120.0)
		await physics_frames(5)
		for pickup: Node3D in director.get_upgrade_pickups():
			if choices >= 3 or not is_instance_valid(pickup):
				continue
			seen += 1
			var lead := Styles.leading(run)
			if not await _open(pickup):
				failures.append("§8яс %s: E by the upgrade opened no choice" % room_label())
				continue
			check((overlay.screen(&"cards") as CardChoiceScreen).is_open(), "control: the upgrade's cards on the screen")
			var cards: Array[Dictionary] = (overlay.screen(&"cards") as CardChoiceScreen).cards()
			_check_labels(cards, run)
			var styles: Array[StringName] = []
			for card in cards:
				styles.append(Styles.style_of(StringName(card.get("id", &""))))
			if lead != &"":
				check(styles.has(lead), "§8яс.4 a choice holds a card of the leading %s: %s" % [lead, styles])
			# The first: a card of a style; the second: one of another style than the first's if offered (a tie).
			var index := -1
			var first_style := Styles.style_of(taken[0]) if not taken.is_empty() else &""
			for i in cards.size():
				if index < 0 and styles[i] != &"" and choices == 1 and styles[i] != first_style:
					index = i
			for i in cards.size():
				if index < 0 and styles[i] != &"":
					index = i
			index = maxi(index, 0)
			var id := StringName(cards[index].get("id", &""))
			await press_key([KEY_1, KEY_2, KEY_3, KEY_4][mini(index, 3)])
			await physics_frames(3)
			check(run.cards_taken.has(id), "control: «%s» taken by its key" % id)
			taken.append(id)
			choices += 1
			_check_leading(run)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
	check(choices >= 2, "control: two choices of upgrades at least in the run: %d (upgrades seen %d; rooms %s)" % [choices, seen, rooms])
	await _check_record(run, taken)
	await finish()
	_cleanup()
	return true


## 7: the record of the tier - each upgrade taken with its style; then the run ended (the hero killed), its
## result - the cards of each style, the leading one at its end (and at the first boss).
func _check_record(run: RunState, taken: Array[StringName]) -> void:
	var record: Array = ((main.get(&"run_log") as RunLog).tier_snapshot().get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return c.get("kind") == "upgrade" and str(c.get("taken", "")) != "")
	check_eq(record.size(), taken.size(), "§8яс.7 every upgrade taken in the record")
	for item: Dictionary in record:
		check_eq(String(item.get("style", "?")), String(Styles.style_of(StringName(item["taken"]))), "§8яс.7 «%s» taken with its style" % item["taken"])
	var log := main.get(&"run_log") as RunLog
	var killer := spawn(&"creep", player.global_position + Vector3(0.0, 0.0, -2.0))
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(1.0e9, HitInfo.KIND_CONTACT, killer))
	await physics_frames(3)
	log.flush()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(log.file_path())) if FileAccess.file_exists(log.file_path()) else null
	var styles: Dictionary = (data as Dictionary).get("result", {}).get("styles", {}) if data is Dictionary else {}
	var counts := {&"heavy": 0, &"agile": 0, &"shooter": 0, &"psych": 0}
	for id in run.cards_taken:
		var style := Styles.style_of(id)
		if style != &"":
			counts[style] = int(counts[style]) + 1
	for style: StringName in counts:
		check_eq(int(styles.get(String(style), -1)), int(counts[style]), "§8яс.7 the result: the cards of %s" % style)
	check_eq(String(styles.get("leading_at_end", "?")), String(_leading_by_rule(run.cards_taken)), "§8яс.7 the result: the leading style at the end")
	check(styles.has("leading_at_first_boss"), "§8яс.7 the result: the leading style at the first boss: %s" % [styles])


## E by `pickup`: true when its choice opened (the director in CHOOSE).
func _open(pickup: Node3D) -> bool:
	place_player(pickup.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)
	return director.state == RunDirector.State.CHOOSE


## 2: each card of a style says «Style n/3» (n of it taken), «Style n» from the third; none on a card of none.
func _check_labels(cards: Array[Dictionary], run: RunState) -> void:
	for card in cards:
		var id := StringName(card.get("id", &""))
		var style := Styles.style_of(id)
		var said := String(card.get("style", ""))
		if style == &"":
			check(said.is_empty(), "§8яс.2 «%s», of no style, says none: «%s»" % [id, said])
			continue
		var n := run.cards_taken.filter(func(t: StringName) -> bool: return Styles.style_of(t) == style).size()
		var name := String(Styles.name_of(style))
		var want := "%s %d" % [name, n] if n >= STEP else "%s %d/%d" % [name, n, STEP]
		check(said.ends_with(want), "§8яс.2 «%s» says «%s»: «%s»" % [id, want, said])


## 3: the game's leading style is the rule's of the cards taken.
func _check_leading(run: RunState) -> void:
	check_eq(Styles.leading(run), _leading_by_rule(run.cards_taken), "§8яс.3 the leading style of %s" % [run.cards_taken])


## The rule's own count (§8яс.3): the most cards; a tie to the style taken last; none before the first.
static func _leading_by_rule(ids: Array[StringName]) -> StringName:
	var counts := {}
	var last := {}
	for i in ids.size():
		var style := Styles.style_of(ids[i])
		if style == &"":
			continue
		counts[style] = int(counts.get(style, 0)) + 1
		last[style] = i
	var best := &""
	for style: StringName in counts:
		if best == &"" or int(counts[style]) > int(counts[best]) or (int(counts[style]) == int(counts[best]) and int(last[style]) > int(last[best])):
			best = style
	return best


## 3: the rule by cards set in the order they were taken - the most, the tie to the last, none at first, the
## cards of no style not counted (the starting module's: test_the_choices_of_a_run_lead_by_the_cards_taken).
func test_the_leading_style_by_its_rule() -> bool:
	await _start(44503)
	var run: RunState = director.run
	var rows: Array = [
		[[], &""],
		[[&"reflex"], &"agile"],
		[[&"reflex", &"karepin"], &"heavy"],
		[[&"reflex", &"karepin", &"synapse"], &"agile"],
		[[&"reflex", &"karepin", &"synapse", &"tsiatim", &"chain"], &"shooter"],
		# §8яу.17: «Без тормозов» the psych's.
		[[&"serum", &"nobrakes"], &"psych"],
		[[&"tsiatim", &"n7"], &"psych"],
		[[&"serum", &"scavenger"], &""],
		[[&"tsiatim", &"serum"], &"shooter"],
	]
	for row: Array in rows:
		var ids: Array[StringName] = []
		ids.assign(row[0])
		run.cards_taken = ids
		check_eq(Styles.leading(run), row[1] as StringName, "§8яс.3 %s leads %s" % [ids, row[1]])
		check_eq(_leading_by_rule(ids), row[1] as StringName, "control: the rule's own count of %s" % [ids])
	await finish()
	_cleanup()
	return true


# --- 4, 5, 6: the draws -----------------------------------------------------------------------------------------

## 4: a choice of upgrades holds a card of the leading style while the bag has one, on a place of its own;
## 6: at upgrade/styles 0 the draw as before, roll for roll.
func test_a_choice_of_upgrades_holds_the_leading_style_on_a_place_of_its_own() -> bool:
	await _start(44504)
	for style: StringName in STYLES:
		var places := {}
		for n in DRAWS:
			var rng := RandomNumberGenerator.new()
			rng.seed = 44504 + n
			var ids := Upgrades.draw({}, rng, [], [], style)
			var at := -1
			for i in ids.size():
				if at < 0 and Styles.style_of(ids[i]) == style:
					at = i
			check(at >= 0, "§8яс.4 a choice of upgrades holds a card of the leading %s: %s" % [style, ids])
			places[at] = true
		check(places.size() >= 2, "§8яс.4 the card of %s on a place of its own, not always the first: %s" % [style, places.keys()])
	# 6: off - no leading style, the draw as with none, no mark on the card.
	knob(&"upgrade/styles", 0.0)
	var run: RunState = director.run
	var ids_taken: Array[StringName] = [&"reflex", &"synapse"]
	run.cards_taken = ids_taken
	check_eq(Styles.leading(run), &"", "§8яс.6 upgrade/styles 0: no leading style")
	check_eq(Styles.label(&"reflex", run), "", "§8яс.6 upgrade/styles 0: no mark on a card")
	for n in 20:
		var a := RandomNumberGenerator.new()
		a.seed = 4450400 + n
		var b := RandomNumberGenerator.new()
		b.seed = 4450400 + n
		check_eq(Upgrades.draw({}, a, [], [], Styles.leading(run)), Upgrades.draw({}, b), "§8яс.6 upgrade/styles 0: the draw as before, roll for roll (seed %d)" % n)
	await finish()
	_cleanup()
	return true


## 5: a choice of augmentations holds one of the leading style while one fits the drum, on a place of its own.
func test_a_choice_of_augments_holds_the_leading_style_on_a_place_of_its_own() -> bool:
	await _start(44505)
	for style: StringName in STYLES:
		# §8яяг.6: the commons left are of the agile alone, the others' are cards of the hero (§8яяд.1) or off the choices.
		if not AugmentDraw.commons().any(func(id: StringName) -> bool: return Styles.style_of(id) == style):
			check(style != &"agile", "§8яяг.6 a style with no common passive to bring")
			continue
		var places := {}
		for n in DRAWS:
			var rng := RandomNumberGenerator.new()
			rng.seed = 44505 + n
			var ids := AugmentDraw.offer(drum.drum, rng, 3, style)
			var at := -1
			for i in ids.size():
				if at < 0 and Styles.style_of(ids[i]) == style:
					at = i
			check(at >= 0, "§8яс.5 a choice of augmentations holds one of the leading %s: %s" % [style, ids])
			places[at] = true
		check(places.size() >= 2, "§8яс.5 its place its own, not always the first: %s" % [places.keys()])
	await finish()
	_cleanup()
	return true
