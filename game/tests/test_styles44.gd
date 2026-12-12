## Rules §8яс (task 44.5, step 1; the author: «нужно думать над типичными стилями»):
## every card's style mark (Styles.STYLE_OF - docs/catalog.md's «Стили» word for
## word), the leading style (§8яс.3: the most cards taken, a tie to the one taken
## last, none before the first), one card of it in each choice of upgrades and of
## augmentations with `upgrade/styles` 1 (§8яс.4-5) and the choice as before with 0
## (roll for roll), the card's «Стрелок 2/3» (§8яс.2), the run's record (§8яс.7).
extends TestCase

const SOURCE := &"test_styles44"
const SEEDS := 60


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _styles(on: bool) -> void:
	Tuning.add_modifier(SOURCE, Styles.KEY, Tuning.Op.SET, 1.0 if on else 0.0)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_the_knob_and_its_pin() -> bool:
	check_near(Styles.TUNING[Styles.KEY], 1.0, "§8яс.6 upgrade/styles 1 by default")
	check(not Styles.on(), "§8яс.6 the tests pin it 0")
	return true


## §8яс.3 on lists of cards taken in order.
func test_the_leading_style_by_its_rule() -> bool:
	var cases: Array = [
		[[], &"", "none before the first"],
		[[&"serum"], &"", "a neutral card leads nothing"],
		[[&"serum", &"nobrakes"], Styles.PSYCH, "§8яу.17 a psychosis card the fourth style's"],
		[[&"karepin"], Styles.HEAVY, "one heavyweight's"],
		[[&"karepin", &"reflex"], Styles.AGILE, "a tie: the one taken last"],
		[[&"reflex", &"karepin"], Styles.HEAVY, "a tie the other way"],
		[[&"karepin", &"reflex", &"damper"], Styles.HEAVY, "the most"],
		[[&"karepin", &"reflex", &"serum"], Styles.AGILE, "a tie: the last of a style, not the last card"],
		[[&"chain", &"stun", &"karepin", &"reflex", &"damper"], Styles.HEAVY, "2-2-1: the last of the two most"],
	]
	for row: Array in cases:
		var ids: Array[StringName] = []
		ids.assign(row[0])
		check_eq(Styles.leading_of(ids), row[1], "§8яс.3 %s: %s" % [row[2], ids])
	return true


## The marks as docs/catalog.md's «Стили» lists them (by the cards' titles): the
## catalog lists step 2's whole set (§8яс.11: its new cards and chambers, the rungs,
## the crossings) - the game's at upgrade/styles_step 2.
func test_the_marks_are_the_catalog_s() -> bool:
	Tuning.add_modifier(SOURCE, Styles.STEP_KEY, Tuning.Op.SET, 2.0)
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var start := text.find("## Стили")
	check(start >= 0, "control: the catalog's «Стили»")
	if start < 0:
		return true
	var end := text.find("\n## ", start + 4)
	var section := text.substr(start, (end - start) if end > 0 else -1)
	var titles := _titles()
	var wanted := {Styles.HEAVY: "**Тяжеловес:**", Styles.AGILE: "**Проныра:**", Styles.SHOOTER: "**Стрелок:**", Styles.PSYCH: "**Любитель хрома:**", &"": "**Нейтральные, без метки:**"}
	var psychosis := "**Психоз, без метки:**"
	var seen := 0
	for line: String in section.split("\n"):
		var style: Variant = null
		for key: StringName in wanted:
			if line.contains(wanted[key]):
				style = key
		if line.contains(psychosis):
			style = &""
		if style == null:
			continue
		for title: String in _quoted(line):
			check(titles.has(title), "control: «%s» is a card" % title)
			if titles.has(title):
				check_eq(Styles.style_of(titles[title]), style, "§8яс.1 «%s» (%s) as the catalog marks it" % [title, titles[title]])
				seen += 1
	check_eq(seen, titles.size(), "every card in the catalog's section, the game no more")
	# §8яс.11: the rungs and the crossings in their lines, as StyleCards has them.
	var rungs: Array[String] = []
	var crossings: Array[String] = []
	for line: String in section.split("
"):
		if line.begins_with("- Ступени"):
			rungs = _quoted(line)
			rungs.erase("Ступени стилей")  # The section's name, not a card's.
		elif line.begins_with("- Пересечения"):
			crossings = _quoted(line)
			crossings.erase("Пересечения")
	var want_rungs: Array[String] = []
	for style: StringName in Styles.ORDER:
		want_rungs.append(StyleCards.title(StyleCards.rung_of(style)))
	check_eq(rungs, want_rungs, "§8яс.11 the rungs, the styles' order")
	var want_crossings: Array[String] = []
	for id in StyleCards.crossings():
		want_crossings.append(StyleCards.title(id))
	check_eq(crossings, want_crossings, "§8яс.11 the crossings")
	return true


## Every card's title -> its id: the upgrades, the augmentations, the trophies, the teacher's perks.
func _titles() -> Dictionary:
	var out := {}
	for id: StringName in Upgrades.pool():
		out[Upgrades.title_of(id)] = id
	for id: StringName in ModuleDb.augment_actives() + ModuleDb.passive_ids():
		out[ModuleDb.get_def(id).title] = id
	for row: Dictionary in ModuleDb.TROPHY_ROWS:
		out[String(row["title"])] = row["id"]
	for id: StringName in TeacherTasks.PERKS:
		out[TeacherTasks.perk_title(id)] = id
	return out


## The «…» quoted in `line`.
static func _quoted(line: String) -> Array[String]:
	var out: Array[String] = []
	var at := line.find("«")
	while at >= 0:
		var close := line.find("»", at)
		if close < 0:
			break
		out.append(line.substr(at + 1, close - at - 1))
		at = line.find("«", close)
	return out


## §8яс.4: with a leading style each choice of upgrades holds one card of it while
## the bag has one; with none (&"": the knob 0, or before the first) the draw is the
## old one, roll for roll.
func test_a_choice_of_upgrades_holds_the_leading_style() -> bool:
	var taken := {Upgrades.KAREPIN: 1}
	for style: StringName in Styles.ORDER:
		var missing := 0
		for seed_value in SEEDS:
			var ids := Upgrades.draw(taken, _rng(seed_value), [], [], style)
			check_eq(ids.size(), Upgrades.choice_size(), "control: a full choice")
			if not ids.any(func(id: StringName) -> bool: return Styles.style_of(id) == style):
				missing += 1
		check_eq(missing, 0, "§8яс.4 every choice of %d holds a card of %s" % [SEEDS, style])
	var first_at := {}
	for seed_value in SEEDS:
		var ids := Upgrades.draw(taken, _rng(seed_value), [], [], Styles.SHOOTER)
		for index in ids.size():
			if Styles.style_of(ids[index]) == Styles.SHOOTER:
				first_at[index] = true
				break
	check(first_at.size() > 1, "§8яс.4 the leading card on a place of its own, not always first: %s" % [first_at.keys()])
	for seed_value in SEEDS:
		check_eq(Upgrades.draw(taken, _rng(seed_value)), _old_draw(taken, _rng(seed_value)), "§8яс.6 no leading style: the choice before §8яс (seed %d)" % seed_value)
	# None of the style left in the bag (the shooter's upgrades taken to their most): as ever.
	var every_shooter := {Upgrades.TSIATIM: Upgrades.TIMES[Upgrades.TSIATIM], Upgrades.RECUPERATOR: Upgrades.TIMES[Upgrades.RECUPERATOR]}
	var ids := Upgrades.draw(every_shooter, _rng(7), [], [], Styles.SHOOTER)
	check(not ids.any(func(id: StringName) -> bool: return Styles.style_of(id) == Styles.SHOOTER), "control: none of the shooter's left: %s" % [ids])
	check_eq(ids, _old_draw(every_shooter, _rng(7)), "§8яс.4 none of it in the bag: the choice as ever")
	return true


## Upgrades.draw as it was before §8яс (5af50b43).
static func _old_draw(taken: Dictionary, rng: RandomNumberGenerator) -> Array[StringName]:
	var bag := Upgrades.candidates(taken, [])
	var out: Array[StringName] = []
	while out.size() < Upgrades.choice_size() and not bag.is_empty():
		out.append(bag.pop_at(rng.randi_range(0, bag.size() - 1)))
	return out


## §8яс.5: an augmentation's choice the same - one of the leading style the drum may
## take, an active one and a passive one still.
func test_a_choice_of_augments_holds_the_leading_style() -> bool:
	var drum := Drum.new()
	for style: StringName in Styles.ORDER:
		var missing := 0
		for seed_value in SEEDS:
			var ids := Augments.draw_offer(drum, 3, _rng(seed_value), 3, [], style)
			check_eq(ids.size(), 3, "control: three")
			if not ids.any(func(id: StringName) -> bool: return Styles.style_of(id) == style):
				missing += 1
			check(ids.any(func(id: StringName) -> bool: return not ModuleDb.is_passive(id)) and ids.any(func(id: StringName) -> bool: return ModuleDb.is_passive(id)), "§8б.8 still an active and a passive: %s" % [ids])
		check_eq(missing, 0, "§8яс.5 every choice of %d holds an augmentation of %s" % [SEEDS, style])
	for seed_value in SEEDS:
		check_eq(Augments.draw_offer(drum, 3, _rng(seed_value)), Augments.draw_offer(drum, 3, _rng(seed_value), 3, [], &""), "§8яс.6 no leading style: as before")
	return true


## §8яс.2: «Стрелок 2/3», «Стрелок 3» from the third; nothing off or for a neutral card.
func test_the_card_says_its_style_and_the_path() -> bool:
	var run := RunState.new()
	check_eq(Styles.label(Upgrades.TSIATIM, run), "", "§8яс.6 the knob 0: no mark")
	_styles(true)
	check_eq(Styles.label(Upgrades.TSIATIM, run), "Стрелок 0/3", "§8яс.2 none taken yet")
	check_eq(Styles.label(Upgrades.SERUM, run), "", "a neutral card: no mark")
	check_eq(Styles.label(Upgrades.NOBRAKES, run), "Любитель хрома 0/3", "§8яу.17 a psychosis card: the fourth style's mark")
	for id: StringName in [&"chain", Upgrades.RECUPERATOR]:
		Styles.take(run, id)
	check_eq(Styles.label(Upgrades.TSIATIM, run), "Стрелок 2/3", "§8яс.2 two taken")
	check_eq(Styles.leading(run), Styles.SHOOTER, "§8яс.3 the shooter leads")
	Styles.take(run, &"stun")
	check_eq(Styles.label(&"five_year", run), "Стрелок 3", "§8яс.2 from the third: no fraction (no rung at step 1)")
	var card := Styles.marked(Upgrades.card(Upgrades.TSIATIM), run)
	check_eq(card.get("style", ""), "Стрелок 3", "the card carries it")
	check(not Styles.marked(Upgrades.card(Upgrades.SERUM), run).has("style"), "a neutral card none")
	# On the screen: under the emblem, pale.
	var screen := add_node(CardChoiceScreen.new()) as CardChoiceScreen
	screen.open("УЛУЧШЕНИЕ", [card, Styles.marked(Upgrades.card(Upgrades.SERUM), run)] as Array[Dictionary])
	await frames(1)
	var shown := screen.card_button(0).find_child("Style", true, false) as Label
	check(shown != null and shown.text == "Стрелок 3", "§8яс.2 the card shows it: %s" % (shown.text if shown != null else "none"))
	if shown != null:
		var colour := shown.get_theme_color(&"font_color")
		check(colour.s < 0.35, "no signal colour - pale: %s" % colour)
	check(screen.card_button(1).find_child("Style", true, false) == null, "the neutral card none")
	screen.close()
	return true


## §8яс.7: the record - each style's cards, the leading one at the first boss's room and at the end.
func test_the_run_s_record() -> bool:
	_styles(true)
	var run := RunState.new()
	for id: StringName in [Upgrades.KAREPIN, &"chain", Upgrades.DAMPER]:
		Styles.take(run, id)
	Styles.at_boss_room(run, {"type": TierPlan.FIGHT})
	check_eq(run.cards_at_boss, -1, "control: a fight's room is no boss's")
	Styles.at_boss_room(run, {"type": TierPlan.BOSS})
	for id: StringName in [&"chain", &"stun", &"five_year"]:
		Styles.take(run, id)
	Styles.at_boss_room(run, {"type": TierPlan.BOSS})
	check_eq(run.cards_at_boss, 3, "§8яс.7 the first boss's only")
	var summary := Styles.summary(run)
	check_eq([summary.get(Styles.HEAVY), summary.get(Styles.AGILE), summary.get(Styles.SHOOTER)], [2, 0, 4], "§8яс.7 each style's cards")
	check_eq(summary.get("leading_at_first_boss"), "heavy", "§8яс.7 the leading one at the first boss")
	check_eq(summary.get("leading_at_end"), "shooter", "§8яс.7 and at the end")
	return true
