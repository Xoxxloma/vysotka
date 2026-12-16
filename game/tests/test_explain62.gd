## Task 62.3 (the author, 15 Dec 2026: «у нас отсутствую пояснения и некоторые важные
## подписи / допустим у нас нет разогнанных имплантов и я пикаю карточку с эффектом
## импланта - она сразу разгоняет имплант (но нигде это не указано) / что такое дно
## нигде не рассказывается»; the drafts of the scriptwriter, .logs/scriptwriter/t62):
## - the card that overclocks as it is taken says it before: «сразу перепрошьёт «…»»
##   («Перепрошивка» always, «перепрошивать нечего» with no plain module; the style's
##   first card with no source in the drum), nothing changed by saying; taken -
##   «ПЕРЕПРОШИТ: «…»» after the card's caption;
## - the floor is «кобальт в крови» to the player: its rise by a tier «КОБАЛЬТ В КРОВИ: N»,
##   the prick's and the breakdown's «… · кобальт +N», at its cap «… · кобальт на пределе»;
##   the breakdown says as it begins that the drum is silent;
## - six more first meetings (FirstHints): an overclocked module, the floor over 0, a
##   breakdown, a step of the ladder, a style's rung, a blow on the hero's armour.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_explain62"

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
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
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
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/start_accumulated", 0.0],
			[&"psychosis/floor_mode", 1.0], [&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0]]:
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
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, float(DrumPresets.LOOP))
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	return [_scene.get(&"drum"), _scene.get(&"overlay")]


func _overclocked(drum: Drum) -> Array[int]:
	var out: Array[int] = []
	for chamber in drum.chamber_count():
		if drum.is_overclocked_chamber(chamber):
			out.append(chamber)
	return out


func _name(drum: Drum, chamber: int) -> String:
	return ModuleDb.get_def(drum.module_at(chamber)).title


## The note the choice's card `index` shows ("" none).
func _note(overlay: RunOverlay, index: int) -> String:
	var button := overlay.cards.card_button(index)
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
	overlay.call(&"_on_upgrade_offered", [&"overload", &"n7", &"karepin"] as Array[StringName])
	await frames(2)
	var says := Strings.of(&"CARD_NOTE_OVERCLOCK") % _name(drum, due)
	check_eq(_note(overlay, 0), says, "«Перепрошивка»: «сразу перепрошьёт «…»» the one under the hammer")
	check_eq(_note(overlay, 1), says, "§8яц.4 the style's first card with no source: the same")
	check_eq(_note(overlay, 2), "", "a card of another style: no note")
	check(_overclocked(drum).is_empty(), "saying overclocks nothing")
	var note := overlay.cards.card_button(0).find_child("Note", true, false) as Label
	check_eq(note.get_theme_color(&"font_color"), preload("res://ui/overclock_look.gd").NOTE_COLOR, "in the static's cold white (the overclock's)")
	overlay.cards.visible = false
	# Taken: the module named overclocked, its caption after the card's.
	_listen()
	_director.state = RunDirector.State.CHOOSE
	_director.set(&"_upgrade_offer", [&"n7"] as Array[StringName])
	check(_director.take_upgrade(&"n7"), "control: «Препарат Н-7» taken")
	check_eq(_overclocked(drum), [due] as Array[int], "the one the card named")
	await seconds(ShotCaption.SHOW_SEC + 0.2)
	check(_captions.has(Strings.of(&"RUN_CAPTION_OVERCLOCKED") % _name(drum, due)), "«ПЕРЕПРОШИТ: «…»» after: %s" % [_captions])
	check(_captions.find(Strings.of(RunDirector.CAPTION_UPGRADE) % Upgrades.title_of(&"n7")) < _captions.size() - 1, "after the card's own caption: %s" % [_captions])
	# A source now: the style's next card says nothing; «Перепрошивка» names the next plain one.
	var next := Upgrades.PSYCH_CARDS.overload_target(drum)
	var card := Upgrades.PSYCH_CARDS.noted(Upgrades.card(&"nobrakes"), _director.run, drum)
	check(not card.has("note"), "a source in the drum: the style's card says nothing")
	card = Upgrades.PSYCH_CARDS.noted(Upgrades.card(&"overload"), _director.run, drum)
	check_eq(str(card.get("note", "")), Strings.of(&"CARD_NOTE_OVERCLOCK") % _name(drum, next) if next >= 0 else Strings.of(&"CARD_NOTE_OVERCLOCK_NONE"), "«Перепрошивка»: the next plain one")
	for chamber in drum.chamber_count():
		if drum.module_at(chamber) != ModuleDb.NONE:
			drum.overclock(drum.module_at(chamber))
	card = Upgrades.PSYCH_CARDS.noted(Upgrades.card(&"overload"), _director.run, drum)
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
	Tuning.add_modifier(SOURCE, &"psychosis/ladder", Tuning.Op.SET, 1.0)  # Task 58's ladder (TestCase pins it off).
	var arena := Arena.new()
	add_node(arena)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	_director.setup(arena, _player, waves)
	_director.set(&"state", RunDirector.State.FIGHT)
	var hints := add_node(FirstHints.new().setup(_director, _controller)) as FirstHints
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
	# The six of plan 26 seen (test_hints26's): the queue here the six of task 62.3 alone.
	for id: StringName in [FirstHints.DRUM_FULL, FirstHints.MISFIRE, FirstHints.AIM_CHAMBER, FirstHints.ARMORED_BRUTE, FirstHints.AMPOULE, FirstHints.REST_ROOM]:
		MetaStore.set_hint_seen(id)
	await frames(2)
	for id: StringName in [FirstHints.OVERCLOCK, FirstHints.FLOOR, FirstHints.BREAKDOWN, FirstHints.PSY_STEP, FirstHints.RUNG, FirstHints.HERO_ARMOR]:
		check(FirstHints.IDS.has(id), "%s among the hints" % id)
		check(not MetaStore.hint_seen(id), "control: %s not seen" % id)
	var drum := _controller.drum
	var plain := Upgrades.PSYCH_CARDS.overload_target(drum)
	check(plain >= 0, "control: a module in the drum")
	drum.overclock(drum.module_at(plain))
	check(await _seen_within(FirstHints.OVERCLOCK, 1.0), "the first overclocked module")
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


## The drafts' §5: the floor of psychosis is «кобальт» in every word the player reads
## (the tier «Дно» is a place: its name stays).
func test_the_floor_is_cobalt_to_the_player() -> bool:
	for key: StringName in [&"PSY_FLOOR", &"PSY_AMPOULE_USED", &"PSY_BREAKDOWN_FLOOR", &"PSY_AT_FLOOR", &"PSY_REST_FLOOR",
			&"HINT_AMPOULE", &"FIRST_AMPOULE", &"FIRST_REST_ROOM", &"STATS_PSYCHOSIS_FLOOR", &"PSY_FLOOR_RAISED", &"FIRST_FLOOR"]:
		var words := Strings.of(key).to_lower()
		check(words.contains("кобальт"), "%s says cobalt: %s" % [key, words])
		for old: String in [" дно", "дна", "дне ", "дном"]:
			check(not (" " + words + " ").contains(old), "%s: no «дно»: %s" % [key, words])
	# Task 67.4: the psychosis' cards' one formula - «+3% за каждые 4 над кобальтом».
	for id: StringName in [&"sweep", &"numb", &"nobrakes", &"n7", &"tremor"]:
		var line := Upgrades.line(id)
		check(line.contains("над кобальтом") and not line.contains("дном"), "«%s»: %s" % [Upgrades.title_of(id), line])
	check(not Upgrades.line(&"resonance").contains("дно"), "«Резонанс»: %s" % Upgrades.line(&"resonance"))
	for id: StringName in [&"booster", &"clock", &"stabilizer"]:
		check(not MetaPerks.line(id, 1).contains("дно") and MetaPerks.line(id, 1).contains("кобальт"), "the shop's «%s»: %s" % [id, MetaPerks.line(id, 1)])
	# The fixed lines (the drafts' §1.3): no misfire on an empty chamber; the test at 60.
	check(not Strings.of(&"FIRST_MISFIRE").contains("пустая"), "FIRST_MISFIRE: an empty chamber is skipped, no misfire")
	check(Strings.of(&"TASK_NOTE_TEST_BOSS70").contains("шестидесяти"), "the teacher's test at 60 (task 58)")
	return true
