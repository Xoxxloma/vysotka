## Explanations: a card that overclocks as it is taken says so before and after («сразу перепрошьёт «…»»,
## «ПЕРЕПРОШИТ: «…»»); the floor of psychosis is «кобальт в крови» to the player in every caption; six more
## first meetings (FirstHints).
extends TestCase

const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_explain62"
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _player: Player
var _controller: DrumController
var _director: RunDirector
var _scene: Node
var _captions: Array[String] = []


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	Tiers.clear_numbers()
	Settings.set_hints(true)
	for each: Signal in [Events.caption_requested, Events.caption_requested_for]:
		if each.is_connected(_on_caption):
			each.disconnect(_on_caption)
	if tree != null:
		tree.paused = false
	super()


func _on_caption(text: String, _kind: StringName, _seconds: float = 0.0) -> void:
	_captions.append(text)


func _listen() -> void:
	_captions.clear()
	Events.caption_requested.connect(_on_caption)
	Events.caption_requested_for.connect(_on_caption)


## The loop's drum with the floor, as test_ampoule stages it.
func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	for row: Array in [[&"psychosis/start_accumulated", 0.0],
			[&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true


## The real scene in tier 1's first room, the drum's loop (test_psych59's way).
func _start(seed: int) -> Array:
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	return [_scene.get(&"drum"), _scene.get(&"overlay")]


func _overclocked(drum: Drum) -> Array[int]:
	var out: Array[int] = []
	for chamber in drum.places():
		if drum.is_overclocked_chamber(chamber):
			out.append(chamber)
	return out


func _name(drum: Drum, chamber: int) -> String:
	return ModuleDb.get_def(drum.module_at(chamber)).title


## The note the choice's card `index` shows ("" none).
func _note(overlay: RunOverlay, index: int) -> String:
	var button := (overlay.screen(&"cards") as CardChoiceScreen).card_button(index)
	var note := button.find_child("Note", true, false) as Label if button != null else null
	return note.text if note != null and note.visible else ""


func test_the_card_says_it_overclocks_before_it_is_taken() -> bool:
	var started: Array = await _start(6201)
	var controller: DrumController = started[0]
	var overlay: RunOverlay = started[1]
	var drum := controller.drum
	check(_overclocked(drum).is_empty(), "control: no source of psychosis at the start")
	var due := Upgrades.PSYCH_CARDS.overload_target(drum)
	check(due >= 0, "control: a plain module to overclock")
	# The choice's cards as the run builds them (no reroll), on the overlay's screen of cards.
	overlay.screen(&"cards").show_offer(REWARD_CARDS.upgrades(_director.run, drum, [&"overload", &"n7", &"karepin"] as Array[StringName], 0))
	await frames(2)
	var says := Strings.of(&"CARD_NOTE_OVERCLOCK") % _name(drum, due)
	check_eq(_note(overlay, 0), says, "«Перепрошивка»: «сразу перепрошьёт «…»» the one under the hammer")
	check_eq(_note(overlay, 1), Strings.of(&"CARD_NOTE_FLASH") % _name(drum, Drum.OWN), "another card of the style: «сразу прошьёт «…»» the run's chamber")
	check_eq(_note(overlay, 2), "", "a card of another style: no note")
	check(_overclocked(drum).is_empty() and drum.flashed_total() == 0, "saying changes nothing")
	var note := (overlay.screen(&"cards") as CardChoiceScreen).card_button(0).find_child("Note", true, false) as Label
	check_eq(note.get_theme_color(&"font_color"), preload("res://ui/overclock_look.gd").NOTE_COLOR, "in the static's cold white (the overclock's)")
	(overlay.screen(&"cards") as CardChoiceScreen).visible = false
	# Taken: the module named overclocked, its caption after the card's.
	_listen()
	_director.state = RunDirector.State.CHOOSE
	_director.services.rewards.offer_upgrades([&"overload"] as Array[StringName])
	check(_director.services.rewards.take_upgrade(&"overload"), "control: «Перепрошивка» taken")
	check_eq(_overclocked(drum), [due] as Array[int], "the one the card named")
	await seconds(Events.CAPTION_SEC + 0.2)
	check(_captions.has(Strings.of(&"RUN_CAPTION_OVERCLOCKED") % _name(drum, due)), "«ПЕРЕПРОШИТ: «…»» after: %s" % [_captions])
	check(_captions.find(Strings.of(RunDirector.Services.RewardsPart.CAPTION_UPGRADE) % Upgrades.title_of(&"overload")) < _captions.size() - 1, "after the card's own caption: %s" % [_captions])
	# Overclocked now: «Перепрошивка» finds none.
	var card := Upgrades.PSYCH_CARDS.noted(Upgrades.card(null, &"overload"), drum, 0)
	check_eq(str(card.get("note", "")), Strings.of(&"CARD_NOTE_OVERCLOCK_NONE"), "none plain: «перепрошивать нечего»")
	return true


func test_the_cobalt_s_captions() -> bool:
	_stage()
	await physics_frames(3)
	_listen()
	_controller.raise_floor_to(10.0)
	check(_captions.has(Strings.of(&"PSY_FLOOR_RAISED") % 10), "a tier's rise: «КОБАЛЬТ В КРОВИ: 10»: %s" % [_captions])
	_captions.clear()
	_controller.raise_floor_to(10.0)
	check(_captions.is_empty(), "no rise: no caption")
	_controller.set_psychosis_total(50.0)
	# The prick's caption: the game gives no ampoule of itself.
	Tuning.add_modifier(SOURCE, &"psychosis/ampoules", Tuning.Op.SET, 1.0)
	check(_controller.use_ampoule(), "control: the prick")
	check(_captions.has(Strings.of(&"PSY_AMPOULE_USED") % 5), "«УКОЛ · кобальт +5»: %s" % [_captions])
	check(Strings.of(&"PSY_AMPOULE_USED").contains("кобальт"), "the word is cobalt: %s" % Strings.of(&"PSY_AMPOULE_USED"))
	# At the cap: the rise none - «на пределе».
	var cap := PsychosisLoop.tuned(&"psychosis/floor_max")
	_controller.raise_floor_to(cap)
	check_eq(_controller.floor_words(&"PSY_AMPOULE_USED", &"PSY_AMPOULE_USED_MAX", 0.0), Strings.of(&"PSY_AMPOULE_USED_MAX"), "the prick at the cap")
	check_eq(_controller.floor_words(&"PSY_BREAKDOWN_FLOOR", &"PSY_BREAKDOWN_FLOOR_MAX", 0.0), Strings.of(&"PSY_BREAKDOWN_FLOOR_MAX"), "the breakdown at the cap")
	# The breakdown: as it begins, the drum silent so long; over, the floor's words.
	_captions.clear()
	_controller.set_psychosis_total(100.0)
	await physics_frames(2)
	check(PsychosisLoop.breaking(tree), "control: a breakdown")
	check(_controller.is_silenced(), "control: the drum silent (psychosis/break_silent 1)")
	check(_captions.has(Strings.of(&"PSY_BREAKDOWN_START") % roundi(PsychosisLoop.tuned(&"psychosis/breakdown_sec"))), "«СРЫВ · барабан молчит 5 с»: %s" % [_captions])
	PsychosisLoop.of(tree).advance(PsychosisLoop.tuned(&"psychosis/breakdown_sec") + 0.1)
	check(_captions.has(Strings.of(&"PSY_BREAKDOWN_FLOOR_MAX")), "over at the cap: «СРЫВ · кобальт на пределе»: %s" % [_captions])
	return true


func _hints() -> FirstHints:
	_stage()
	Tuning.add_modifier(SOURCE, &"psychosis/ladder", Tuning.Op.SET, 1.0)  # The ladder (TestCase pins it off).
	var arena := Arena.new()
	add_node(arena)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	_director.setup(arena, _player, waves)
	_director.set(&"state", RunDirector.State.FIGHT)
	var hints := add_node(FirstHints.new().setup(_director, _controller)) as FirstHints
	# The director's word the hints wait out, wired as main.gd wires it.
	_director.house_plate.connect(hints.on_house_plate)
	_director.decree_started.connect(hints.on_decree_started)
	_director.style_rung.connect(hints.on_style_rung)
	hints.show_sec = 0.1
	return hints


func _seen_within(id: StringName, seconds_max: float) -> bool:
	var waited := 0.0
	while waited < seconds_max and not MetaStore.hint_seen(id):
		await frames(1)
		waited += 1.0 / 60.0
	return MetaStore.hint_seen(id)


func test_six_more_first_meetings() -> bool:
	var hints := _hints()
	# The older first hints seen (test_hints26's): the queue here the six new ones alone.
	for id: StringName in [FirstHints.DRUM_FULL, FirstHints.MISFIRE, FirstHints.AIM_CHAMBER, FirstHints.ARMORED_BRUTE, FirstHints.AMPOULE, FirstHints.REST_ROOM]:
		MetaStore.set_hint_seen(id)
	await frames(2)
	for id: StringName in [FirstHints.OVERCLOCK, FirstHints.FLOOR, FirstHints.BREAKDOWN, FirstHints.PSY_STEP, FirstHints.RUNG, FirstHints.HERO_ARMOR]:
		check(FirstHints.IDS.has(id), "%s among the hints" % id)
		check(not MetaStore.hint_seen(id), "control: %s not seen" % id)
	var drum := _controller.drum
	var plain := Upgrades.PSYCH_CARDS.overload_target(drum)
	check(plain >= 0, "control: a module in the drum")
	drum.flash(drum.module_at(plain))
	check(await _seen_within(FirstHints.OVERCLOCK, 1.0), "the first flashed card")
	_controller.raise_floor_to(10.0)
	check(await _seen_within(FirstHints.FLOOR, 1.0), "the cobalt's first rise")
	_controller.set_psychosis_total(35.0)
	check(await _seen_within(FirstHints.PSY_STEP, 2.0), "the ladder's first step (20)")
	_controller.set_psychosis_total(100.0)
	check(await _seen_within(FirstHints.BREAKDOWN, 2.0), "the first breakdown")
	_director.style_rung.emit(&"psych", &"psych_rung")
	check(await _seen_within(FirstHints.RUNG, 1.0), "a style's first rung")
	var plain_hit := HitInfo.make(5.0, HitInfo.KIND_CONTACT)
	Events.player_hit.emit(plain_hit)
	await seconds(0.4)
	check(not MetaStore.hint_seen(FirstHints.HERO_ARMOR), "a blow with no armour: nothing")
	var hit := HitInfo.make(5.0, HitInfo.KIND_CONTACT)
	hit.armor_taken = 5.0
	Events.player_hit.emit(hit)
	check(await _seen_within(FirstHints.HERO_ARMOR, 1.0), "the first blow on the hero's armour")
	for id: StringName in [FirstHints.OVERCLOCK, FirstHints.FLOOR, FirstHints.BREAKDOWN, FirstHints.PSY_STEP, FirstHints.RUNG, FirstHints.HERO_ARMOR]:
		check(hints.words_of(id).length() > 40 and not hints.words_of(id).contains("{"), "%s: its words: %s" % [id, hints.words_of(id)])
	return true


## The hint of the flashed cards: a clean taking brings none, the first flashed one brings it, the next none again.
func test_the_first_flashed_card_is_told_once() -> bool:
	var hints := _hints()
	for id: StringName in FirstHints.IDS:
		if id != FirstHints.OVERCLOCK:
			MetaStore.set_hint_seen(id)
	var shown: Array[StringName] = []
	hints.card.visibility_changed.connect(func() -> void:
		if hints.card.visible:
			shown.append(hints.current))
	var drum := _controller.drum
	var free: Array[int] = []
	free.assign(range(drum.chamber_count()).filter(func(place: int) -> bool: return drum.module_at(place) == ModuleDb.NONE))
	var clean := ModuleDb.own_passives(&"rail")
	check(free.size() >= 2, "control: two places free")
	_controller.install(free[0], clean[0])
	check(drum.module_ids().has(clean[0]) and drum.flashed_total() == 0, "control: a clean one taken")
	await seconds(0.6)
	check(shown.is_empty(), "a clean one: no hint: %s" % [shown])
	check(drum.flash(clean[0]), "control: its level taken flashed")
	check(await _seen_within(FirstHints.OVERCLOCK, 1.0), "the first flashed taking: the hint")
	_controller.install(free[1], clean[1])
	check(drum.flash(clean[1]), "control: another one flashed")
	await seconds(FirstHints.GAP_SEC + 0.8)
	check_eq(shown, [FirstHints.OVERCLOCK] as Array[StringName], "told once")
	return true


## The floor of psychosis is «кобальт» in every word the player reads (the tier «Дно» is a place: its name
## stays).
func test_the_floor_is_cobalt_to_the_player() -> bool:
	for key: StringName in [&"PSY_FLOOR", &"PSY_AMPOULE_USED", &"PSY_BREAKDOWN_FLOOR", &"PSY_AT_FLOOR",
			&"HINT_AMPOULE", &"FIRST_AMPOULE", &"STATS_PSYCHOSIS_FLOOR", &"PSY_FLOOR_RAISED", &"FIRST_FLOOR"]:
		var words := Strings.of(key).to_lower()
		check(words.contains("кобальт"), "%s says cobalt: %s" % [key, words])
		for old: String in [" дно", "дна", "дне ", "дном"]:
			check(not (" " + words + " ").contains(old), "%s: no «дно»: %s" % [key, words])
	# The psychosis' cards say «психоз» alone.
	for id: StringName in [&"sweep", &"numb", &"nobrakes", &"n7", &"tremor", &"resonance"]:
		var line := Upgrades.line(id)
		check(line.contains("психоз") and not line.contains("кобальт") and not line.contains("дно"), "«%s»: %s" % [Upgrades.title_of(id), line])
	for id: StringName in [&"booster", &"clock", &"stabilizer"]:
		check(not MetaPerks.line(id, 1).contains("дно") and MetaPerks.line(id, 1).contains("кобальт"), "the shop's «%s»: %s" % [id, MetaPerks.line(id, 1)])
	# The fixed lines: no misfire on an empty chamber; the test at 60.
	check(not Strings.of(FirstHints.text_key(FirstHints.MISFIRE)).contains("пустая"), "the misfire's first hint: an empty chamber is skipped, no misfire")
	check(Strings.of(&"TASK_NOTE_TEST_BOSS70").contains("шестидесяти"), "the teacher's test at 60 (task 58)")
	return true
