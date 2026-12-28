## Extension probe «a new card» (docs/tasks/112_target_plan.md §1.3; docs/engineering.md §14 П2, П5, П8): a stand-in
## card is offered, taken and levelled through the extension point alone. Green means, with no file of the game edited:
## 1. the card is one row of its style (its style, its line's numbers, its knobs' modifiers by level), added at run time
##    through the cards' registry's own entry and taken out after, and its words two rows of the strings table by its
##    id (UPGRADE_<ID>_TITLE and _LINE); a knob it grows by level carries a Knob.CARD_* trait, no list
##    of names in the cards' levels;
## 2. on the game's defaults a room's choice of cards may offer it; taken, the run holds it (RunState: run.has_card(),
##    its level), its modifiers lie on its knobs (Tuning) and come off when the run ends; taken again, the level's;
## 3. a card with a behaviour is one more file under tests/extension/ that listens and asks run.has_card() - no flag
##    knob (*/on), no static state of the cards, no branch by its id in upgrades.gd.
## Owner: step 2 (cards as rows with modifiers; their holding in RunState with step 3).
extends TestCase

const TABLE := preload("res://tests/extension/probe_card_table.gd")
const RULE := preload("res://tests/extension/probe_card_rule.gd")
const CARD := TABLE.ID
const SOURCE := &"test_extension_card"
const WORDS: Dictionary[StringName, String] = {
	&"UPGRADE_PROBE_CARD_TITLE": "Пробная карта", &"UPGRADE_PROBE_CARD_LINE": "Шанс крита +{share}%.",
}
const Words := preload("res://tests/stubs/words.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _table: CardTable
var _words := Words.new()
var _director: RunDirector


func cleanup() -> void:
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	if _table != null:
		StyleCards.register_table(_table, false)
	_words.drop()
	super()


## A run director with the rewards on, its run begun, the hero a stub (as the cards' tests build it).
func _build() -> void:
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(arena, player, waves, scenes)
	_director.begin(1120)
	await physics_frames(3)


## A choice of `ids` open, their levels rolled as the director rolls them, `id` taken from it.
func _take(id: StringName) -> bool:
	var ids: Array[StringName] = [id]
	_director.services.rewards.offer_upgrades(ids)
	_director.services.rewards.roll_levels(ids)
	_director.set_state(RunDirector.State.CHOOSE)
	return _director.services.rewards.take_upgrade(id)


func test_a_new_card_is_offered_taken_and_levelled_by_its_row() -> bool:
	_words.put(WORDS)
	_table = TABLE.new()
	StyleCards.register_table(_table)
	# 1. One row of its style, its knob's trait, its line by level - through the registry alone.
	check(StyleCards.has(CARD), "the registry holds the stand-in card")
	check_eq(Upgrades.title_of(CARD), "Пробная карта", "its title by its id")
	check_eq(Styles.style_of(CARD), Styles.AGILE, "its style from its row")
	check_eq(StyleCards.trait_of(TABLE.KEY), Knob.CARD_ADD, "its knob grows with the power by its trait")
	check(Upgrades.LEVELS.has_levels(CARD), "a card with levels, no list names it")
	var power := CardMarks.power()
	for level in range(1, 4):
		var share := TABLE.TUNING[Upgrades.level_key(TABLE.KEY, level)] * power
		check_eq(Upgrades.line(CARD, level), "Шанс крита +%d%%." % Strings.percent(share), "its line at level %d" % level)
	# 2. A room's choice may offer it, on the game's defaults.
	await _build()
	var run := _director.run
	check(Upgrades.candidates(run.upgrades).has(CARD), "in the bag of a choice")
	var offered := false
	for seed_index in range(1, 400):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_index
		if Styles.draw_upgrades(run, rng).has(CARD):
			offered = true
			break
	check(offered, "a choice's draw offers it")
	run.crossings_shown.clear()
	# 3. Its behaviour: its own file that listens and asks the run.
	var rule := RULE.new()
	rule.setup(func() -> RunState: return _director.run)
	add_node(rule)
	Events.player_swung.emit()
	check_eq(rule.acted, 0, "not held: its rule does nothing")
	var before := Tuning.f(&"crit/chance", 0.0)
	check(_take(CARD), "taken from a choice")
	check(run.has_card(CARD) and run.card_level(CARD) == 1, "the run holds it at level 1")
	check_near(Tuning.f(&"crit/chance", 0.0) - before, TABLE.TUNING[TABLE.KEY] * power, "its modifier on its knob at level 1")
	Events.player_swung.emit()
	check_eq(rule.acted, 1, "held: its rule acts")
	check(_take(CARD), "taken again")
	check_eq(run.card_level(CARD), 2, "a level up")
	check_near(Tuning.f(&"crit/chance", 0.0) - before, TABLE.TUNING[&"upgrade/probe_card_l2"] * power, "the level's number on its knob")
	# The run ends: a new one holds nothing, the knob as before.
	_director.begin(1121)
	await physics_frames(2)
	check(not _director.run.has_card(CARD), "a new run holds it not")
	check_near(Tuning.f(&"crit/chance", 0.0), before, "its modifier off the knob")
	Events.player_swung.emit()
	check_eq(rule.acted, 1, "and its rule does nothing")
	StyleCards.register_table(_table, false)
	_table = null
	check(not StyleCards.has(CARD), "out of the registry after")
	return true


## What a card does to the drum as it is taken is its table's answer too (CardTable.on_drum).
func test_a_card_may_change_the_drum_as_it_is_taken() -> bool:
	_table = TABLE.new()
	StyleCards.register_table(_table)
	var drum := Drum.new()
	drum.setup_augments([&"wave"] as Array[StringName])
	check_eq(StyleCards.on_drum(CARD, drum), 0, "the chamber it overclocked")
	check(drum.is_overclocked(&"wave"), "its deed done")
	check_eq(StyleCards.on_drum(&"karepin", drum), -1, "a card with nothing for the drum")
	check_eq(StyleCards.on_drum(CARD, null), -1, "no drum in the scene")
	return true
