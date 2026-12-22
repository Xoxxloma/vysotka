## Rules §8яс.10-15 (task 44.5, step 2; matrix v3, the author's answers 8842f021; the
## lead's): the framework - `upgrade/styles_step` 2 brings the new cards (StyleCards'
## tables) into the pool, no caps (§8б.15 / §8ян.7 gone), a crossing at 2 + 2 on a
## place of its own once (counted to no style); step 1 (the default, the tests' pin)
## as before. Task 67: the «Раз» gone (the cards' levels: test_card_levels67), the rung
## on the stairs after a boss, «Заявка» gone.
extends TestCase

const SOURCE := &"test_styles_step2"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _step(step: int) -> void:
	Tuning.add_modifier(SOURCE, CardMarks.STEP_KEY, Tuning.Op.SET, float(step))
	Tuning.add_modifier(SOURCE, Styles.KEY, Tuning.Op.SET, 1.0)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _run(ids: Array[StringName]) -> RunState:
	var run := RunState.new()
	for id in ids:
		Styles.take(run, id)
	return run


func test_the_knob_and_its_pin() -> bool:
	check_near(CardMarks.TUNING[CardMarks.STEP_KEY], 2.0, "§8яс.14 step 2 by default (the author's since task-85)")
	check_eq(CardMarks.step(), 1, "§8яс.14 the tests pin step 1")
	_step(2)
	check_eq(CardMarks.step(), 2, "control: step 2 by the knob")
	return true


## §8яс.10: no caps - the fists' none, the drum's floor none; «Циатим» ×2 whole.
func test_no_caps_at_step_two() -> bool:
	# A floor «Циатим» twice meets at step 1: 5 s of the drum's base.
	Tuning.add_modifier(SOURCE, &"reward/drum_cooldown_min", Tuning.Op.SET, Upgrades.drum_base() * 0.9)
	var capped_punch := TierRewards.punch_cap()
	var capped_drum := Upgrades.drum_factor(2)
	check(capped_punch < INF and TierRewards.drum_floor() > 0.0, "control: step 1's caps: %.2f, %.2f s" % [capped_punch, TierRewards.drum_floor()])
	_step(2)
	check_eq(TierRewards.punch_cap(), INF, "§8яс.10 the fists' cap gone")
	check_near(TierRewards.drum_floor(), 0.0, "§8яс.10 the drum's floor gone")
	check_near(Upgrades.drum_factor(2), Upgrades.powered_at(&"upgrade/tsiatim", 2), "«Циатим» ур. 2 whole: %.3f (capped %.3f)" % [Upgrades.drum_factor(2), capped_drum])
	check(Upgrades.drum_factor(2) < capped_drum, "control: the floor cut it at step 1")
	return true


## §8яс.11: the new cards in the pool at step 2 only; neither a rung nor a crossing there.
func test_the_new_cards_in_the_pool_at_step_two() -> bool:
	var fresh: Array[StringName] = [&"hammer", &"payback", &"keen_eye", &"opening", &"caliber", &"clip", &"bolt", &"long_range", &"recoil", &"cover", &"scavenger"]
	for id in fresh:
		check(not Upgrades.candidates({}).has(id), "§8яс.14 step 1: no «%s»" % id)
	_step(2)
	var pool := Upgrades.candidates({})
	for id in fresh:
		check(pool.has(id), "§8яс.11 step 2: «%s» in the pool" % Upgrades.title_of(id))
		check(not Upgrades.line(id).is_empty(), "its line: %s" % Upgrades.line(id))
	for id: StringName in [&"heavy_hand", &"second_wind", &"belt"]:
		check(not pool.has(id), "§8яс.11 a rung never offered: %s" % id)
	for id in StyleCards.crossings():
		check(not pool.has(id), "§8яс.11 a crossing not before 2 + 2: %s" % id)
	check_eq(Upgrades.card(&"caliber").get("title"), "Накал Корчатова", "its card's name (the scriptwriter, task 46)")
	return true


func test_the_styles_know_the_new_cards() -> bool:
	var marks := {&"hammer": Styles.HEAVY, &"tumbler": Styles.HEAVY, &"keen_eye": Styles.AGILE, &"dodge": Styles.AGILE,
		&"caliber": Styles.SHOOTER, &"cover": Styles.SHOOTER, &"doubler": Styles.SHOOTER, &"ricochet": Styles.SHOOTER,
		&"scavenger": &"", &"spark": &""}
	for id: StringName in marks:
		check_eq(Styles.style_of(id), marks[id], "§8яс.11 «%s»'s mark" % id)
	check_eq(Styles.log_style(&"spark"), "crossing", "the lead: a crossing in the record as «crossing»")
	check_eq(StyleCards.rung_of(Styles.HEAVY), &"heavy_hand", "the heavyweight's rung")
	check_eq(StyleCards.rung_of(Styles.AGILE), &"second_wind", "the agile's")
	check_eq(StyleCards.rung_of(Styles.SHOOTER), &"belt", "the shooter's")
	check_eq(StyleCards.rung_of(Styles.PSYCH), &"resonance", "§8яу.18 the fourth's")
	check_eq(StyleCards.crossings().size(), 12, "§8яс.11 six crossings, §8яу.20 six more with the fourth style")
	return true


## §8яс.11 (the lead): at 2 + 2 a crossing comes into the next choice of upgrades on a
## place of its own, once; then it lies in the bag as any; it counts to no style.
func test_a_crossing_at_two_and_two() -> bool:
	_step(2)
	var run := _run([&"karepin", &"reflex", &"damper"] as Array[StringName])
	check(Styles.open_crossings(run).is_empty(), "2 + 1: none open")
	Styles.take(run, &"synapse")
	var open := Styles.open_crossings(run)
	check_eq(open, [&"dash_ram", &"armored"] as Array[StringName], "§8яс.11 2 + 2: the heavyweight's and the agile's pair")
	var first := Styles.draw_upgrades(run, _rng(3))
	check(first.has(&"dash_ram"), "the lead: the first of them in the next choice: %s" % [first])
	check_eq(run.crossings_shown, [&"dash_ram"] as Array[StringName], "once shown")
	var second := Styles.draw_upgrades(run, _rng(3))
	check(second.has(&"armored"), "the other one in the choice after: %s" % [second])
	var later := 0
	for seed_value in 150:
		if Styles.draw_upgrades(run, _rng(100 + seed_value)).has(&"dash_ram"):
			later += 1
	check(later > 0 and later < 150, "then in the bag as any: %d of 150" % later)
	var before := Styles.count(run.cards_taken)
	run.upgrades[&"dash_ram"] = 1  # As the director's take_upgrade, before Styles.take.
	Styles.take(run, &"dash_ram")
	check_eq(Styles.count(run.cards_taken), before, "the lead: it counts to no style")
	check(not Styles.open_crossings(run).has(&"dash_ram"), "taken: no more open")
	return true


## Step 1 (the default): the choice the very one of step 1 (85a95b56), roll for roll.
func test_step_one_as_before() -> bool:
	_step(1)
	var run := _run([&"karepin", &"reflex", &"damper", &"synapse"] as Array[StringName])
	for seed_value in 30:
		check_eq(Styles.draw_upgrades(run, _rng(seed_value)), Upgrades.draw(run.upgrades, _rng(seed_value), [], [], Styles.leading(run)), "§8яс.14 step 1 as before (seed %d)" % seed_value)
	check(run.crossings_shown.is_empty(), "no crossing at step 1")
	return true


## docs/catalog.md's table `section`: the name -> its cells after it.
static func _table(section: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var out := {}
	var inside := false
	for line in text.split("\n"):
		if line.begins_with("## "):
			inside = line.strip_edges() == "## " + section
		elif inside and line.begins_with("| «"):
			var cells := line.split("|")
			var rest: Array[String] = []
			for index in range(2, cells.size() - 1):
				rest.append(cells[index].strip_edges())
			out[cells[1].strip_edges().trim_prefix("«").trim_suffix("»")] = rest
	return out


## §8яс.11 (the catalog, the critic's patch): each step-2 card's line in the game
## (power 1.5) word for word; task 67 at each of its levels (the catalog's «Ур. 1»,
## «Ур. 2», «Ур. 3»); the rungs' and the crossings' theirs.
func test_the_new_cards_as_the_catalog() -> bool:
	_step(2)
	Tuning.add_modifier(SOURCE, &"upgrade/power", Tuning.Op.SET, 1.5)
	var upgrades := _table("Улучшения")
	var rungs := _table("Ступени стилей")
	var crossings := _table("Пересечения")
	check(upgrades.size() >= Upgrades.pool().size(), "control: the catalog's upgrades read (%d)" % upgrades.size())
	for id in StyleCards.all_ids():
		var title := Upgrades.title_of(id)
		if StyleCards.is_rung(id):
			check_eq(Upgrades.line(id), (rungs.get(title, ["", "?"]) as Array)[1], "§8яс.11 the rung «%s» as the catalog" % title)
		elif not StyleCards.pair(id).is_empty():
			var row: Array = crossings.get(title, ["", "?"])
			check_eq(Upgrades.line(id), row[1], "§8яс.11 the crossing «%s» as the catalog" % title)
		else:
			_check_levels(id, upgrades)
	for id in Upgrades.ALL:
		_check_levels(id, upgrades)
	return true


## Task 67: card `id`'s line at each level as the catalog's row (its «Ур. 1-3» after the effect).
func _check_levels(id: StringName, upgrades: Dictionary) -> void:
	var title := Upgrades.title_of(id)
	var row: Array = upgrades.get(title, ["?", "?", "?", "?"])
	for level in [1, 2, 3]:
		check_eq(Upgrades.line(id, level), row[level] if row.size() > level else "?", "task 67 «%s» ур. %d in the game as the catalog" % [title, level])


## §8яс, task 53 (the author took the 43 posters: «оставить так и вносить в игру»):
## each step-2 card of a choice (a rung never in one: its caption) its poster - its
## name and its line, whole on the card, at 1600 x 900.
func test_the_new_cards_with_their_posters_fit() -> bool:
	_step(2)
	var root := tree.root
	var before := root.size
	root.size = Vector2i(1600, 900)
	var view := Rect2(Vector2.ZERO, Vector2(1600.0, 900.0))
	var ids := StyleCards.offered_ids()
	ids.append_array(StyleCards.crossings())
	for start in range(0, ids.size(), 3):
		var some: Array[StringName] = ids.slice(start, mini(start + 3, ids.size()))
		var cards: Array[Dictionary] = []
		for id in some:
			cards.append(Upgrades.card(id))
		var screen := CardChoiceScreen.new()
		add_node(screen)
		screen.open("УЛУЧШЕНИЕ", cards)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await frames(3)
		for index in some.size():
			var button := screen.card_button(index)
			check(screen.card_poster(index) != null and screen.card_frame(index) == null, "task 53: its poster, no frame: %s" % some[index])
			check(view.encloses(button.get_global_rect()), "%s's card on the screen: %s" % [some[index], button.get_global_rect()])
			var title := Upgrades.title_of(some[index])
			check(_texts(button).any(func(text: String) -> bool: return text.contains(title)), "%s: its name «%s» on the card" % [some[index], title])
			var line := button.find_child("Line", true, false) as Label
			check(line != null and line.text == CardChoiceScreen.typeset(Upgrades.line(some[index])), "%s: its line on the card" % some[index])
			if line != null:
				check(button.get_global_rect().grow(0.5).encloses(line.get_global_rect()), "%s: its line inside its card: %s in %s" % [some[index], line.get_global_rect(), button.get_global_rect()])
		screen.queue_free()
		await frames(1)
	root.size = before
	return true


## The texts of `node`'s labels, deep.
static func _texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	for label: Node in node.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return out
