## The first meeting's hints (FirstHints): a card at the top, the game not paused, once a save, F1's reset,
## off in the settings, queued; each of the six met by the game itself in a fight; words in the strings
## table with the game's keys.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const Contracts := preload("res://tests/stubs/contracts.gd")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_hints26"
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _player: Player
var _controller: DrumController
var _director: RunDirector


## Вариант без вертушки (§8в п.48, `drum/wheel` 0): курок идёт по каморам, пассивная осекается (§8в.8),
## Q тянет камору (§8яу.12) - под вертушкой этого нет (п.49-52).
func pinned() -> Dictionary:
	return {&"drum/wheel": 0.0}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Settings.set_hints(true)
	super()


func _hints(director: RunDirector = null, drum: DrumController = null) -> FirstHints:
	var hints := add_node(FirstHints.new().setup(director, drum)) as FirstHints
	if director != null:
		# The director's word the hints wait out, wired as main.gd wires it.
		director.house_plate.connect(hints.on_house_plate)
		director.decree_started.connect(hints.on_decree_started)
		director.style_rung.connect(hints.on_style_rung)
	return hints


func test_a_hint_once_a_save_the_game_going_on() -> bool:
	var hints := _hints()
	hints.show_sec = 0.6
	await frames(1)
	check(hints.notice(FirstHints.MISFIRE), "met: queued")
	await frames(3)
	check_eq(hints.current, FirstHints.MISFIRE, "shown")
	check(hints.card.visible, "its card on")
	check_eq(hints.text.text, Settings.hint(Strings.of(&"FIRST_MISFIRE"), false), "its words")
	check(not tree.paused, "the game not paused")
	check(MetaStore.hint_seen(FirstHints.MISFIRE), "seen in the save")
	var card := hints.card.get_global_rect()
	var screen := hints.get_viewport().get_visible_rect()
	# §8яч.3: a narrow strip at the top left, away from the fight in the middle.
	check(card.position.x < screen.size.x * 0.05 and card.position.y < screen.size.y * 0.1, "§8яч.3 at the top left: %s" % card)
	check(card.end.x < screen.size.x * 0.35, "§8яч.3 short of the middle: %s" % card)
	check(screen.encloses(card), "on the screen")
	check(not hints.notice(FirstHints.MISFIRE), "met again while shown: nothing")
	await seconds(1.0)
	check(not hints.card.visible and hints.current == &"", "gone after its seconds")
	check(not hints.notice(FirstHints.MISFIRE), "seen: never again")
	FirstHints.reset_seen()
	check(not MetaStore.hint_seen(FirstHints.MISFIRE), "F1: new again")
	check(hints.notice(FirstHints.MISFIRE), "met after F1: queued")
	return true


func test_off_in_the_settings() -> bool:
	var hints := _hints()
	Settings.set_hints(false)
	await frames(1)
	check(not hints.notice(FirstHints.REST_ROOM), "off: not queued")
	await frames(3)
	check(not hints.card.visible and not MetaStore.hint_seen(FirstHints.REST_ROOM), "off: nothing shown, nothing seen")
	Settings.set_hints(true)
	check(hints.notice(FirstHints.REST_ROOM), "on again: queued")
	return true


func test_met_at_once_they_queue() -> bool:
	var hints := _hints()
	hints.show_sec = 0.5
	await frames(1)
	hints.notice(FirstHints.MISFIRE)
	hints.notice(FirstHints.REST_ROOM)
	var order: Array[StringName] = []
	hints.shown.connect(func(id: StringName) -> void: order.append(id))
	await frames(3)
	check_eq(order, [FirstHints.MISFIRE] as Array[StringName], "one at a time")
	await seconds(1.3)
	check_eq(order, [FirstHints.MISFIRE, FirstHints.REST_ROOM] as Array[StringName], "then the next")
	return true


func test_every_hint_has_its_words() -> bool:
	for id in FirstHints.IDS:
		var key: StringName = FirstHints.TEXT_KEYS[id]
		var words := Strings.of(key)
		check(words != String(key) and not words.is_empty(), "%s: %s in the strings table" % [id, key])
		for gamepad: bool in [false, true]:
			var shown := Settings.hint(words, gamepad)
			check(not shown.contains("{"), "%s: the game's keys in it (%s): %s" % [id, "pad" if gamepad else "keys", shown])
	check(Strings.of(FirstHints.TITLE_KEY) != String(FirstHints.TITLE_KEY), "the card's title")
	return true


## A fight with the loop's drum (as test_ampoule stages it) and a director in it.
func _fight() -> FirstHints:
	Tuning.set_value(&"drum/enabled", 1.0)
	for row: Array in [[&"psychosis/start_accumulated", 0.0], 
			[&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	var arena := Arena.new()
	add_node(arena)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	_director.setup(arena, _player, waves)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	_director.set(&"state", RunDirector.State.FIGHT)
	var hints := _hints(_director, _controller)
	hints.show_sec = 0.1
	# The explain hints (test_explain62) seen: the queue here the six first-meeting hints alone.
	for id: StringName in [FirstHints.OVERCLOCK, FirstHints.FLOOR, FirstHints.BREAKDOWN, FirstHints.PSY_STEP, FirstHints.RUNG, FirstHints.HERO_ARMOR]:
		MetaStore.set_hint_seen(id)
	return hints


func _seen_within(id: StringName, seconds_max: float) -> bool:
	var waited := 0.0
	while waited < seconds_max and not MetaStore.hint_seen(id):
		await frames(1)
		waited += 1.0 / 60.0
	return MetaStore.hint_seen(id)


func test_the_fight_meets_all_six() -> bool:
	var hints := _fight()
	# Out of a fight (the loop's drum may start charged): nothing.
	_director.set(&"state", RunDirector.State.IDLE)
	_controller.cut_cooldown(999.0)
	check(_controller.is_ready(), "control: charged")
	await seconds(0.5)
	check(not MetaStore.hint_seen(FirstHints.DRUM_FULL), "no fight: no hint")
	_director.set(&"state", RunDirector.State.FIGHT)
	check(await _seen_within(FirstHints.DRUM_FULL, 1.0), "§А9 the drum's first full charge")
	# A throw chamber under the hammer, charged (into an empty chamber, §8б.9).
	var drum := _controller.drum
	var chamber := -1
	for index in drum.chamber_count():
		if drum.can_install(index, &"heartburst"):
			chamber = index
			break
	check(chamber >= 0, "control: a chamber takes «Синтез»")
	drum.install(chamber, &"heartburst")
	drum.hammer = chamber
	var under := ModuleDb.get_def(_controller.shot_under_hammer())
	check(under != null and under.thrown, "control: «Синтез» under the hammer: %s" % _controller.shot_under_hammer())
	check(await _seen_within(FirstHints.AIM_CHAMBER, 1.0), "§А9 the first throw chamber")
	# An ampoule that may be pricked.
	_controller.set_psychosis_total(60.0)
	check(_controller.can_use_ampoule(), "control: an ampoule may be pricked")
	check(await _seen_within(FirstHints.AMPOULE, 1.0), "§А9 the first ampoule")
	# An armoured brute (the loop's brutes wear their armour, §8в.13).
	Tuning.add_modifier(SOURCE, &"brute/speed", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"brute/damage", Tuning.Op.SET, 0.0)
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(_player, (_director.ctx.arena as Arena).nav)
	brute.position = Vector3(0.0, 0.0, -4.0)
	add_node(brute)
	check(await _seen_within(FirstHints.ARMORED_BRUTE, 2.0), "§А9 the first armoured brute (armour %s)" % [brute.call(&"armor")])
	# A misfire, a rest room - by the game's events.
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MISFIRE}))
	check(await _seen_within(FirstHints.MISFIRE, 1.0), "§А9 the first misfire")
	Events.tier_room_started.emit(Contracts.room({"type": Tiers.REST}))
	_director.set(&"state", RunDirector.State.CLEARED)
	check(await _seen_within(FirstHints.REST_ROOM, 1.0), "§А9 the first rest room")
	check(not tree.paused, "the game never stood for them")
	return true


func test_none_over_a_screen_of_choice_or_the_house_s_plate() -> bool:
	var hints := _fight()
	await frames(2)
	_director.set(&"state", RunDirector.State.CHOOSE)
	hints.notice(FirstHints.MISFIRE)
	await seconds(0.4)
	check(not hints.card.visible and not MetaStore.hint_seen(FirstHints.MISFIRE), "a screen of choice: it waits")
	# The house's plate at the top (§8ц.8): it waits too.
	_director.house_plate.emit(["дом помнит"] as Array[String], false)
	_director.set(&"state", RunDirector.State.CLEARED)
	await seconds(0.4)
	check(not MetaStore.hint_seen(FirstHints.MISFIRE), "the house's plate up: it waits")
	_director.house_plate.emit([] as Array[String], false)
	check(await _seen_within(FirstHints.MISFIRE, 1.0), "the screen and the plate gone: shown")
	return true


## §8яч.3: every card a strip at most 1/6 of the screen high, its words whole, under the room's line,
## off the middle.
func test_every_card_a_narrow_strip_off_the_fight() -> bool:
	var hints := _hints()
	await frames(1)
	var screen := hints.get_viewport().get_visible_rect()
	var middle := Rect2(screen.size * Vector2(0.35, 0.3), screen.size * Vector2(0.3, 0.4))
	for id: StringName in FirstHints.IDS:
		hints.call(&"_show", id)
		await frames(2)
		var card := hints.card.get_global_rect()
		check(card.size.y <= screen.size.y / 6.0 + 0.5, "§8яч.3 %s: at most 1/6 of the screen high: %s" % [id, card])
		check(screen.encloses(card) and not card.intersects(middle), "§8яч.3 %s: on the screen, off the middle: %s" % [id, card])
		check(card.position.y >= 50.0, "§8яч.3 %s: under the room's line: %s" % [id, card])
		var text_box := hints.text.get_global_rect()
		check(card.encloses(text_box), "§8яч.3 %s: its words inside: %s in %s" % [id, text_box, card])
		hints.call(&"_hide")
	FirstHints.reset_seen()
	return true

