## Rules §8яяг.26-27: a card says what its thing gives and takes, a word on a plate while the build has its other half; a hero's
## card that changes the shot says it in the numbers of this run's chamber - those the shot then has (the hero's other
## numbers: test_now_then.gd). Each card holds all
## its lines.
extends TestCase

## Six passives: every place of the drum taken.
const SIX: Array[StringName] = [&"nozzle", &"vent", &"counter", &"screen", &"whisper", &"thorns"]
const Rig := preload("res://tests/stubs/chamber_rig.gd")
const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const CARD_WORDS := preload("res://ui/card_words.gd")
const BUILD_SCREEN := preload("res://ui/pause_build_screen.gd")
const PAUSE_KIT := preload("res://ui/pause_kit.gd")
const CIRCLE := preload("res://ui/chamber_choice_screen.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const DirectorStub := preload("res://tests/stubs/director_stub.gd")
const ARROW := " → "
## The canister's flight and a margin.
const LANDED := 0.7
const AHEAD := Vector3(0.0, 0.0, -4.0)

var _rig: Rig
var _screen: CardChoiceScreen


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	_screen = null
	Upgrades.clear()
	super.cleanup()


## A drum of `layout`: the run's own chamber, then its places in order, the rest of them empty.
func _drum(layout: Array[StringName]) -> Drum:
	var drum := Drum.new()
	drum.setup_augments(layout[0], layout.slice(1))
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


## The words of a card as it is drawn: the word -> on its plate; {} with no row of them.
func _words(card: Dictionary, key: String) -> Dictionary:
	var out := {}
	var row := _shown(card).find_child(CARD_WORDS.NODE, true, false)
	var group := row.get_node_or_null(key.capitalize()) if row != null else null
	if group != null:
		for index in range(1, group.get_child_count()):
			var label := group.get_child(index) as Label
			out[StringName(label.name)] = _on_plate(label, UiStyle.COLOR_TEXT)
	return out


## True for a word on its plate; plated or bare it is in the card's own `ink`.
func _on_plate(word: Label, ink: Color) -> bool:
	check_eq(word.get_theme_color(&"font_color"), ink, "«%s» in the ink of the card's text" % word.text)
	var plate := word.get_theme_stylebox(&"normal") as StyleBoxFlat
	check(plate == null or plate.border_color == Palette.UI_HEAD, "a plate of the interface's ochre")
	return plate != null


func _takes(id: StringName, cards: Dictionary[StringName, int], layout: Array[StringName]) -> Dictionary:
	return _words(_hero_card(id, _run(cards), _drum(layout)), "takes")


func test_a_word_has_its_plate_while_the_build_has_its_other_half() -> bool:
	const DASH := BuildWords.DASH
	check_eq(_takes(&"tupolin", {}, [&"rail"]), {DASH: false}, "nothing gives a dash: the word is bare")
	check_eq(_takes(&"tupolin", {}, [&"lunge"]), {DASH: true}, "a chamber gives it")
	check_eq(_takes(&"tupolin", {&"synapse": 1}, [&"rail"]), {DASH: true}, "a card gives it")
	check_eq(_takes(&"tupolin", {}, [&"harpoon", &"harpoon_sling"]), {DASH: true}, "a passive gives it")
	check_eq(_takes(&"tupolin", {&"karepin": 1}, [&"rail"]), {DASH: false}, "gone from the build: bare again")
	var drum := _drum([&"rail", &"rail_back"])
	check_eq(_words(_hero_card(&"synapse", _run({}), drum), "gives"), {DASH: true}, "and the other way: a passive takes what it gives")
	return true


func test_a_trophy_is_of_the_build_and_nothing_is_its_own_half() -> bool:
	const CRIT := BuildWords.CRIT
	var drum := _drum([&"wave"])
	var alone := _module_card(&"thermo_loop", drum)
	check_eq(_words(alone, "takes"), {CRIT: false}, "its own crit does not plate its own word")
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
		check(not words.values().has(true), "%s: no build yet - no plates" % def.id)
	return true


# --- a passive one's level and note -----------------------------------------------------------------------------------

## [«новая» or its rise, the marks shown, «откроется позже», the note] of the card of passive `id` for `drum`.
func _told(id: StringName, drum: Drum) -> Array:
	var button := _shown(_module_card(id, drum))
	var level := button.find_child("Level", true, false) as Control
	var note := button.find_child("Note", true, false) as Label
	return [(level.find_child("Word", true, false) as Label).text, (level.find_child("Pips", true, false) as Control).visible,
		not (level.find_child("Locked", true, false) as Label).text.is_empty(), note.text.replace("\u00a0", " ") if note.visible else ""]


## §8б.21: no line of what a passive is, on any chamber's; a flashed one's price stands right under its words.
func test_no_chamber_s_passive_says_its_kind() -> bool:
	for chamber in ModuleDb.start_chambers():
		for id in ModuleDb.own_passives(chamber):
			var card := _module_card(id, _drum([chamber]))
			check(not (_shown(card).find_child("Note", true, false) as Label).visible, "%s: no note" % id)
			card["flashed"] = true
			var button := _shown(card)
			var lines := (button.find_child("Line", true, false).get_parent().get_children() as Array[Node]).filter(func(node: Node) -> bool: return (node as Control).visible)
			var at := lines.find(button.find_child("Flashed", true, false))
			check(at > 0 and lines[at - 1].name in [&"Line", &"NowThen"], "%s flashed: its price under its words" % id)
	return true


func test_a_passive_says_what_it_replaces() -> bool:
	var replaces := Strings.of(&"CARD_NOTE_REPLACES")
	check_eq(_told(&"chain_rod", _drum([&"chain"])), ["новая", true, true, ""], "a free chamber: its level alone")
	check_eq(_told(&"chain_rod", _drum(([&"chain"] as Array[StringName]) + SIX)), ["новая", false, false, replaces], "a full drum: the one it replaces gives its level")
	var held := _drum([&"chain", &"chain_rod", &"vent"])
	held.open_levels(Tiers.def(2).drum_level)
	check_eq(_told(&"chain_rod", held), ["ур. 1 → 2", true, true, ""], "a rise of a held one: its level alone")
	return true


# --- the numbers of this run's chamber --------------------------------------------------------------------------------

## The line of card `id` (at `level`, the levels under it held) for the chamber of the rig's drum; the card then taken.
func _take(id: StringName, level: int = 1) -> String:
	var run := _rig.run
	if level > 1:
		run.upgrades[id] = level - 1
	Upgrades.apply(run.upgrades)
	Upgrades.offer_levels(run, {id: level})
	var said := str(_hero_card(id, run, _rig.rig.drum.drum).get("now_then", ""))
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
		var numbers := Strings.decimal(held, 0.1) + ARROW + Strings.decimal(after, 0.1)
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
	check(_take(&"long_range").contains("волна 5" + ARROW + "5,8 м"), "what the card says")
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


func test_with_no_drum_the_shot_s_card_has_no_number() -> bool:
	check(not _hero_card(&"caliber", _run({}), null).has("now_then"), "no shot - no number of it")
	check(_hero_card(&"karepin", _run({}), null).has("now_then"), "control: the fists' card has its own")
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


## The place it flashes («сразу прошьёт «…»») is a name of any length: the longest of a drum's passives.
func test_a_card_that_flashes_the_longest_name_holds_its_lines() -> bool:
	var longest := ModuleDb.start_chambers()[0]
	var own := longest
	for chamber in ModuleDb.start_chambers():
		for id in ModuleDb.own_passives(chamber):
			if ModuleDb.get_def(id).title.length() > ModuleDb.get_def(longest).title.length():
				longest = id
				own = chamber
	var drum := _drum([own, longest])
	drum.flash(own)
	for id in StyleCards.all_ids():
		var offer := REWARD_CARDS.upgrades(_run({}), drum, [id], 0)
		if str(offer.cards[0].get("note", "")).contains(ModuleDb.get_def(longest).title):
			await _check_fits(offer, "%s flashes %s" % [id, longest])
			check_eq((_screen.find_child("Note", true, false) as Label).get_line_count(), 1, "%s: in one line" % id)
	check(_screen != null, "control: some card flashes a place")
	return true


func test_every_module_s_card_holds_its_lines() -> bool:
	for chamber in ModuleDb.start_chambers():
		for id in ModuleDb.own_passives(chamber):
			await _check_fits(_modules([id], _drum([chamber])), "%s new" % id)
			await _check_fits(_modules([id], _drum(([chamber] as Array[StringName]) + SIX)), "%s in place of another" % id)
			for level: int in [2, 3]:
				var held := _drum([chamber, id])
				held.open_levels(level)
				check(level == 2 or held.raise_level(id, 2), "control: held at %d" % (level - 1))
				await _check_fits(_modules([id], held), "%s to %d" % [id, level])
	for row in ModuleDb.TROPHY_ROWS:
		var id: StringName = row["id"]
		await _check_fits(_modules([id], _drum([&"wave"])), String(id))
	await _check_fits(REWARD_CARDS.start_chambers(ModuleDb.start_chambers()), "a chamber before the run")
	return true


func test_the_chambers_before_a_run_stand_in_two_rows_at_the_size_of_any_card() -> bool:
	_screen = add_node(CardChoiceScreen.new()) as CardChoiceScreen
	_screen.show_offer(REWARD_CARDS.start_chambers(ModuleDb.start_chambers()))
	await frames(2)
	check_eq((_screen.find_child("Room", true, false) as Control).get_child(0).get(&"scale"), Vector2.ONE, "not drawn smaller")
	var view := _screen.get_viewport_rect()
	for index in _screen.cards().size():
		check(view.encloses(_screen.card_button(index).get_global_rect()), "card %d on the screen" % (index + 1))
	var first := _screen.card_button(0)
	check_eq(first.find_valid_focus_neighbor(SIDE_BOTTOM), _screen.card_button(3), "down: the card under it")
	check_eq(_screen.card_button(2).find_valid_focus_neighbor(SIDE_RIGHT), _screen.card_button(3), "right past the row's end: the next row")
	check_eq(_screen.card_button(3).find_valid_focus_neighbor(SIDE_LEFT), _screen.card_button(2), "and back")
	return true


func test_the_pause_says_the_same_words() -> bool:
	_rig = Rig.new(self, &"rail", [&"rail_prey"])
	var director := DirectorStub.new()
	director.run.upgrades = {&"synapse": 1, &"tupolin": 1, &"karepin": 1}
	add_node(director)
	var screen := BUILD_SCREEN.new()
	add_node(screen)
	screen.refresh(director, _rig.rig.drum)
	screen.open()
	for row: Array in [[&"Card_synapse", "Gives", BuildWords.DASH], [&"Chamber_0", "Gives", BuildWords.WEAK], [&"Chamber_1", "Takes", BuildWords.WEAK]]:
		(screen.find_child(str(row[0]), true, false) as Button).grab_focus()
		await frames(2)
		var label := screen.find_child(CARD_WORDS.NODE, true, false).get_node(NodePath("%s/%s" % [row[1], row[2]])) as Label
		check(_on_plate(label, PAUSE_KIT.PAPER), "%s's word on its plate" % row[0])
	var cell := screen.find_child("Chamber_1", true, false) as Button
	var marks := (cell.find_child("Pips", true, false) as Control).get_global_rect()
	check(not marks.intersects((cell.find_child("Icon", true, false) as Control).get_global_rect()), "a passive one's marks clear of its letters")
	check(not marks.intersects((cell.find_child("Name", true, false) as Control).get_global_rect()), "and of its name")
	(screen.find_child("Card_karepin", true, false) as Button).grab_focus()
	await frames(2)
	check(screen.find_child(CARD_WORDS.NODE, true, false) == null, "none under a card of no words")
	return true


func test_the_names_round_the_circle_are_clear_of_its_ring() -> bool:
	var circle := add_node(CIRCLE.new()) as ChamberChoiceScreen
	var drum := _drum([&"chain", &"nozzle", &"vent"])
	circle.show_offer(CHAMBER_OFFER.new(&"chain_heir", drum, [1, 2] as Array[int], true, 0, false))
	await frames(2)
	var rects: Array[Rect2] = []
	var labels: Array[String] = ["Own"]
	for index in drum.slots().size():
		labels.append("Chamber%d" % (index + 1))
	for label in labels:
		var name_label := circle.find_child(label, true, false) as Label
		var rect := name_label.get_rect()
		var middle := (name_label.get_parent() as Control).size * 0.5
		check(middle.distance_to(middle.clamp(rect.position, rect.end)) >= CIRCLE.RING_RADIUS, "«%s» outside the ring" % name_label.text)
		check(not rects.any(func(other: Rect2) -> bool: return other.intersects(rect)), "«%s» apart from the others" % name_label.text)
		rects.append(rect)
	return true
