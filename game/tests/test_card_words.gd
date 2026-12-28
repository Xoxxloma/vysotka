## Rules §8яяг.26-27: a card says what its thing gives and takes, a word lit while the build has its other half; a hero's
## card that changes the shot says it in the numbers of this run's chamber - those the shot then has. Each card holds all
## its lines.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const CARD_WORDS := preload("res://ui/card_words.gd")
const BUILD_SCREEN := preload("res://ui/pause_build_screen.gd")
const PAUSE_KIT := preload("res://ui/pause_kit.gd")
const DirectorStub := preload("res://tests/stubs/director_stub.gd")
const ARROW := " → "
## The canister's flight and a margin.
const LANDED := 0.7
const AHEAD := Vector3(0.0, 0.0, -3.0)

var _rig: Rig
var _screen: CardChoiceScreen


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	_screen = null
	Upgrades.clear()
	super.cleanup()


func _drum(layout: Array[StringName]) -> Drum:
	var drum := Drum.new()
	drum.setup_augments(layout)
	return drum


func _run(cards: Dictionary[StringName, int]) -> RunState:
	var run := RunState.new()
	run.upgrades = cards
	return run


func _shown(card: Dictionary) -> Button:
	var button := CardChoiceScreen.card_view(card, 0)
	add_node(button)
	return button


func _hero_card(id: StringName, run: RunState, drum: Drum) -> Dictionary:
	return REWARD_CARDS.upgrades(run, drum, [id], 0).cards[0]


func _modules(ids: Array[StringName], drum: Drum) -> REWARD_CARDS.CARD_OFFER:
	return REWARD_CARDS.augments(_run({}), drum, ids, &"", false)


func _module_card(id: StringName, drum: Drum) -> Dictionary:
	return _modules([id], drum).cards[0]


## The words of a card as it is drawn: the word -> lit; {} with no row of them.
func _words(card: Dictionary, key: String) -> Dictionary:
	var out := {}
	var row := _shown(card).find_child(CARD_WORDS.NODE, true, false)
	var group := row.get_node_or_null(key.capitalize()) if row != null else null
	if group != null:
		for index in range(1, group.get_child_count()):
			var label := group.get_child(index) as Label
			out[StringName(label.name)] = label.get_theme_color(&"font_color") == UiStyle.COLOR_TEXT
	return out


func _takes(id: StringName, cards: Dictionary[StringName, int], layout: Array[StringName]) -> Dictionary:
	return _words(_hero_card(id, _run(cards), _drum(layout)), "takes")


func test_a_word_is_lit_while_the_build_has_its_other_half() -> bool:
	const DASH := BuildWords.DASH
	check_eq(_takes(&"tupolin", {}, [&"rail"]), {DASH: false}, "nothing gives a dash: the word is dim")
	check_eq(_takes(&"tupolin", {}, [&"lunge"]), {DASH: true}, "a chamber gives it")
	check_eq(_takes(&"tupolin", {&"synapse": 1}, [&"rail"]), {DASH: true}, "a card gives it")
	check_eq(_takes(&"tupolin", {}, [&"harpoon", &"harpoon_sling"]), {DASH: true}, "a passive gives it")
	check_eq(_takes(&"tupolin", {&"karepin": 1}, [&"rail"]), {DASH: false}, "gone from the build: dim again")
	var drum := _drum([&"rail", &"rail_back"])
	check_eq(_words(_hero_card(&"synapse", _run({}), drum), "gives"), {DASH: true}, "and the other way: a passive takes what it gives")
	return true


func test_a_trophy_is_of_the_build_and_nothing_is_its_own_half() -> bool:
	const CRIT := BuildWords.CRIT
	var drum := _drum([&"wave"])
	var alone := _module_card(&"thermo_loop", drum)
	check_eq(_words(alone, "takes"), {CRIT: false}, "its own crit does not light its own word")
	check_eq(_words(_hero_card(&"keen_eye", _run({}), drum), "gives"), {CRIT: false}, "control: nothing takes a crit")
	check(drum.take_trophy(&"thermo_loop") >= 0, "control: the trophy in its slot")
	check_eq(_words(_hero_card(&"keen_eye", _run({}), drum), "gives"), {CRIT: true}, "the trophy takes it")
	return true


func test_a_thing_with_no_words_has_no_row() -> bool:
	var row := _shown(_hero_card(&"karepin", _run({}), _drum([&"wave"]))).find_child(CARD_WORDS.NODE, true, false)
	check(row == null, "no empty row on it")
	return true


func test_the_chambers_before_a_run_say_what_they_give() -> bool:
	for card in REWARD_CARDS.start_chambers(ModuleDb.start_chambers()).cards:
		var id: StringName = card["id"]
		var def := ModuleDb.get_def(id)
		var words := _words(card, "gives")
		check(not words.is_empty() and words.keys() == def.gives, "%s: %s" % [def.id, words])
	return true


# --- the numbers of this run's chamber --------------------------------------------------------------------------------

## The line of card `id` (at `level`, the levels under it held) for the chamber of the rig's drum; the card then taken.
func _take(id: StringName, level: int = 1) -> String:
	var run := _rig.run
	if level > 1:
		run.upgrades[id] = level - 1
	Upgrades.apply(run.upgrades)
	Upgrades.offer_levels(run, {id: level})
	var said := str(_hero_card(id, run, _rig.rig.drum.drum).get("shot", ""))
	run.upgrades[id] = level
	Upgrades.apply(run.upgrades)
	return said


## The rig's drum with `chamber` alone, no card held.
func _next(chamber: StringName) -> void:
	_rig.hold(chamber, [])
	_rig.run.upgrades = {}
	Upgrades.clear()


## What a shot of `chamber` takes off the dummy `aimed` at its hardest blow.
func _blow(chamber: StringName, aimed: Dummy) -> float:
	_rig.hits.clear()
	_rig.hero.global_position = Vector3.ZERO  # A flight took him off.
	aimed.global_position = AHEAD
	aimed.clear_knockback()
	await physics_frames(2)
	_rig.fire(chamber)
	await _rig.wait(LANDED)
	return (_rig.blows(aimed, chamber) as Array[float]).max()


func test_the_damage_said_is_the_shot_s() -> bool:
	_rig = Rig.new(self, ModuleDb.NONE, [])
	for chamber in ModuleDb.start_chambers():
		_next(chamber)
		var aimed := _rig.dummy(AHEAD)
		var before := await _blow(chamber, aimed)
		var said := _take(&"caliber")
		var after := await _blow(chamber, aimed)
		check(after > before, "control: the card strengthens %s" % chamber)
		var numbers := "%d%s%d" % [roundi(before), ARROW, roundi(after)]
		check(said.contains(numbers) and said.contains(ModuleDb.get_def(chamber).short), "%s: «%s» for %s" % [chamber, said, numbers])
		aimed.free()
	return true


func test_the_metres_said_are_the_shot_s() -> bool:
	_rig = Rig.new(self, ModuleDb.NONE, [])
	for chamber in ModuleDb.start_chambers():
		_next(chamber)
		await physics_frames(2)
		var key := ModuleDb.get_def(chamber).size
		var of := func() -> float: return _rig.rig.effects.shot_of(chamber).tune(key, Tuning.default_of(key))
		var before: float = of.call()
		var said := _take(&"long_range", 3)
		var held := _at_level(&"long_range", 2, of)
		var after: float = of.call()
		check(after > held and held > before, "control: the card lengthens %s" % chamber)
		var numbers := Strings.decimal(held, 0.01) + ARROW + Strings.decimal(after, 0.01)
		check(said.contains(numbers), "%s: «%s» for %s" % [chamber, said, numbers])
	return true


## What `of` counts with the card `id` held at `level`; the card back as it was.
func _at_level(id: StringName, level: int, of: Callable) -> float:
	var was := _rig.run.upgrades.duplicate()
	was[id] = level
	Upgrades.apply(was)
	var out: float = of.call()
	Upgrades.apply(_rig.run.upgrades)
	return out


func test_the_wave_reaches_as_far_as_the_card_says() -> bool:
	_rig = Rig.new(self, &"wave", [])
	var edge := _rig.dummy(Vector3(0.0, 0.0, 5.4))
	await physics_frames(2)
	_rig.fire(&"wave")
	check(_rig.blows(edge, &"wave").is_empty(), "control: out of its reach")
	check(_take(&"long_range").contains("волна 5" + ARROW + "5,75 м"), "what the card says")
	await physics_frames(2)
	_rig.fire(&"wave")
	check_eq(_rig.blows(edge, &"wave").size(), 1, "the wave comes to him now")
	return true


func test_the_recharge_said_is_the_drum_s() -> bool:
	_rig = Rig.new(self, &"wave", [])
	# «Керогаз» recharges by a share of its own (§8яб.7а).
	for chamber: StringName in [&"wave", &"arson"]:
		_next(chamber)
		await physics_frames(2)
		_rig.rig.drum.start_cooldown(0.0)
		check(_rig.rig.drum.fire(), "control: a shot")
		var before := _rig.rig.drum.cooldown_total()
		var said := _take(&"tsiatim")
		_rig.rig.drum.start_cooldown(0.0)
		check(_rig.rig.drum.fire(), "control: and again")
		var after := _rig.rig.drum.cooldown_total()
		check(after < before, "control: the card shortens it")
		check(said.contains(Strings.decimal(before, 0.01) + ARROW + Strings.decimal(after, 0.01) + " с"), "%s: «%s» for %.2f, %.2f" % [chamber, said, before, after])
	return true


func test_the_ricochet_and_the_repeat_say_their_blows() -> bool:
	_rig = Rig.new(self, &"rail", [])
	var said := _take(ShooterEffects.RICOCHET)
	_rig.dummy(AHEAD, 1.0)
	var next := _rig.dummy(AHEAD + Vector3(3.0, 0.0, 0.0))
	await _rig.wait(ShooterEffects.FLAGS_SEC + 0.1)
	_rig.fire(&"rail")
	await _rig.wait(0.2)
	var bounced := _rig.blows(next, ShooterEffects.RICOCHET_TAG)
	check(bounced.size() == 1 and said.contains("%d урона" % roundi(bounced[0])), "«%s» for %s" % [said, bounced])
	check(not said.contains(ARROW), "a new card has no number before it")
	next.free()
	said = _take(ShooterEffects.DOUBLER)
	var aimed := _rig.dummy(AHEAD)
	await _rig.wait(ShooterEffects.FLAGS_SEC + 0.1)
	_rig.rig.effects.repeat(_rig.rig.effects.shot_of(&"rail"), ShooterEffects.tuned(&"doubler/scale"))
	await physics_frames(2)
	var again := _rig.blows(aimed, &"rail")
	check(not again.is_empty() and said.contains("%d урона" % roundi(again[0])), "«%s» for %s" % [said, again])
	return true


## Three levels of the card and the shop's three times the damage: past the whole's ×3 nothing is added.
func test_at_the_cap_the_card_says_so() -> bool:
	const SOURCE := &"test_card_words"
	_rig = Rig.new(self, &"rail", [])
	Tuning.add_modifier(SOURCE, &"overclock/area", Tuning.Op.SET, 1.75)
	_rig.rig.drum.drum.overclock(&"rail")
	var said := _take(&"long_range")
	Tuning.remove_modifiers(SOURCE)
	check(said.contains("это предел") and not said.contains(ARROW), "«%s»" % said)
	return true


func test_a_card_that_leaves_the_shot_alone_has_no_number() -> bool:
	_rig = Rig.new(self, &"rail", [])
	check_eq(_take(&"karepin"), "", "the fists' card")
	check(not _hero_card(&"caliber", _run({}), null).has("shot"), "no drum - no number")
	return true


# --- the room for them ------------------------------------------------------------------------------------------------

## Every line of `button`'s card within it; what sticks out.
func _outside(button: Button) -> PackedStringArray:
	var out := PackedStringArray()
	var room := Rect2(Vector2.ZERO, button.size).grow(-4.0)
	for node in button.find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and not room.encloses(button.get_global_transform().affine_inverse() * label.get_global_rect()):
			out.append("%s «%s»" % [label.name, label.text])
	return out


## Each card of `offer` holds its lines, on the screen of the choice.
func _check_fits(offer: Offer, about: String) -> void:
	if _screen == null:
		_screen = add_node(CardChoiceScreen.new()) as CardChoiceScreen
	_screen.show_offer(offer)
	await frames(2)
	for index in _screen.cards().size():
		check_eq(_outside(_screen.card_button(index)), PackedStringArray(), about)
	_screen.close()


func test_every_hero_s_card_holds_its_lines() -> bool:
	for id in StyleCards.all_ids():
		for level: int in [1, 2, 3] if Upgrades.LEVELS.has_levels(id) else [1]:
			var run := _run({})
			if level > 1:
				run.upgrades[id] = level - 1
			Upgrades.offer_levels(run, {id: level})
			for chamber: StringName in ModuleDb.start_chambers() if StyleCards.style_of(id) == Styles.SHOOTER else [&"rail"]:
				await _check_fits(REWARD_CARDS.upgrades(run, _drum([chamber]), [id], 0), "%s at %d, %s" % [id, level, chamber])
	return true


func test_every_module_s_card_holds_its_lines() -> bool:
	for chamber in ModuleDb.start_chambers():
		for id in ModuleDb.own_passives(chamber):
			await _check_fits(_modules([id], _drum([chamber, &"", &"", &""])), "%s new" % id)
			await _check_fits(_modules([id], _drum([chamber, &"nozzle", &"vent"])), "%s in place of another" % id)
	for row in ModuleDb.TROPHY_ROWS:
		var id: StringName = row["id"]
		await _check_fits(_modules([id], _drum([&"wave"])), String(id))
	await _check_fits(REWARD_CARDS.start_chambers(ModuleDb.start_chambers()), "a chamber before the run")
	return true


func test_the_pause_says_the_same_words() -> bool:
	_rig = Rig.new(self, &"lunge", [&"lunge_after"])
	var director := DirectorStub.new()
	director.run.upgrades = {&"synapse": 1, &"karepin": 1}
	add_node(director)
	var screen := BUILD_SCREEN.new()
	add_node(screen)
	screen.refresh(director, _rig.rig.drum)
	screen.open()
	for row: Array in [[&"Card_synapse", "Gives", BuildWords.DASH], [&"Chamber_0", "Gives", BuildWords.DASH], [&"Chamber_1", "Takes", BuildWords.DASH]]:
		(screen.find_child(str(row[0]), true, false) as Button).grab_focus()
		await frames(2)
		var label := screen.find_child(CARD_WORDS.NODE, true, false).get_node(NodePath("%s/%s" % [row[1], row[2]])) as Label
		check_eq(label.get_theme_color(&"font_color"), PAUSE_KIT.PAPER, "%s's word lit" % row[0])
	(screen.find_child("Card_karepin", true, false) as Button).grab_focus()
	await frames(2)
	check(screen.find_child(CARD_WORDS.NODE, true, false) == null, "none under a card of no words")
	return true
