## The levels' data (ui/card_level.gd) reach the screens in the real scene: «Перемена» and the moonshiner's exchange
## bring new cards a level under the one given up (§8яу.62, §8яу.64), an augmentations' choice says «ур. N+1» or
## «новая», «Утилизатор» level 3 pays the run 1 scrap a kill.
extends TestCase

const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const SOURCE := &"test_levels_wired67"
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
const PIPS := preload("res://ui/level_pips.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const META := "user://test_levels_wired67_meta.cfg"

var _scene: Node
var _director: RunDirector


## §8яь.5: the cards' and the modules' levels grow up to the opening's stage - the test's levels 1-3 and
## crossings at stage 4, every one open.
func pinned() -> Dictionary:
	return {&"meta/unlock_stage": 4.0}


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(LEVELS.SOURCE)
	Tiers.clear_numbers()
	Upgrades.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META))
	MetaStore.path = ""
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _main(seed: int) -> void:
	MetaStore.path = META
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	await RunSteps.out_of_basement(_director)


func _overlay() -> RunOverlay:
	return _scene.get(&"overlay") as RunOverlay


## The shown card `index` of the open choice: its marks (●●○) and its words.
func _level_of(index: int) -> Array:
	var button := (_overlay().screen(&"cards") as CardChoiceScreen).card_button(index)
	var pips: PIPS = button.find_child("Pips", true, false) as PIPS if button != null else null
	var word := button.find_child("Word", true, false) as Label if button != null else null
	return [PIPS.glyphs(pips.marks()) if pips != null else "", word.text if word != null else ""]


## «Перемена» through the overlay: the rows, the pick, the choice's cards.
func test_a_swap_s_cards_come_a_level_under() -> bool:
	for pair: Array in [[&"run/tiers", 2.0], [&"run/start_tier", 2.0], [&"run/rewards", 1.0], [&"player/max_hp", 100000.0]]:
		_knob(pair[0], pair[1])
	MetaPerks.open_tier(2)
	await _main(6741)
	check(_director.on_stairs() and _director.is_rest_room(), "control: the stairs, a rest room")
	_director.run.upgrades[&"karepin"] = 3
	Upgrades.apply(_director.run.upgrades)
	var overlay := _overlay()
	check(_director.ask_rest(), "the exchange's list open")
	var swap := overlay.screen(SWAP_OFFER.KIND) as UpgradeSwapScreen
	var row := swap.row(&"karepin")
	var pips: PIPS = row.find_child("Pips", true, false) as PIPS if row != null else null
	check(pips != null and PIPS.glyphs(pips.marks()) == "●●●", "the row: «Карепин» held at 3, ●●●")
	swap.choose(&"karepin")
	await physics_frames(2)
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open(), "the choice of three in its place")
	var shown := (overlay.screen(&"cards") as CardChoiceScreen).cards()
	check(not shown.is_empty(), "control: cards on the choice")
	for index in shown.size():
		var card: Dictionary = shown[index]
		var id := StringName(card.get("id", &""))
		var held := int(_director.run.upgrades.get(id, 0))
		if held > 0 or not Upgrades.LEVELS.has_levels(id):
			continue
		check_eq([int(card.get("level", -1)), int(card.get("level_from", -1))], [mini(2, Upgrades.LEVELS.cap(id)), 0], "§8яу.62 «%s» new at a level under the given up 3" % id)
		check_eq(_level_of(index), ["●●○", "новая, сразу ур. 2"], "§8яу.62 the card says it: «%s»" % id)
	return true


## The moonshiner's exchange: the card given up at 2 - its choice's new cards at 1, «новая».
func test_the_moonshiner_s_cards_too() -> bool:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	await _main(6742)
	var room := 0
	for index in _director.plan().size():
		if _director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = ResidentEvents.MOONSHINE
	_director.start_room()
	await physics_frames(3)
	check(_director.resident() != null, "control: the moonshiner")
	_director.run.upgrades[&"karepin"] = 2
	Upgrades.apply(_director.run.upgrades)
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	health.heal(health.max_hp)
	check(_director.services.events.choose_event(&"opt_2"), "his exchange chosen")
	await physics_frames(2)
	var overlay := _overlay()
	var swap := overlay.screen(SWAP_OFFER.KIND) as UpgradeSwapScreen
	check(swap.is_open(), "his list open")
	swap.choose(&"karepin")
	await physics_frames(2)
	var shown := (overlay.screen(&"cards") as CardChoiceScreen).cards()
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open() and not shown.is_empty(), "his choice of three")
	for index in shown.size():
		var card: Dictionary = shown[index]
		var id := StringName(card.get("id", &""))
		if int(_director.run.upgrades.get(id, 0)) > 0 or not Upgrades.LEVELS.has_levels(id):
			continue
		check_eq([int(card.get("level", -1)), int(card.get("level_from", -1))], [1, 0], "§8яу.64 given up at 2: «%s» new at 1" % id)
		check_eq(_level_of(index)[1], "новая", "the card says «новая»")
	return true


## An augmentations' choice: «Кинетик» held at 1 comes «ур. 1 → 2», a module not held «новая».
func test_an_augment_s_card_says_its_level() -> bool:
	_knob(&"run/rewards", 1.0)
	await _main(6743)
	var drum: DrumController = _scene.get(&"drum")
	check(drum != null and drum.is_enabled(), "control: the rewards' drum")
	drum.install(2, &"kinetic")
	var overlay := _overlay()
	# The choice's cards as the run builds them, on the overlay's screen of cards.
	var director: RunDirector = _scene.get(&"director")
	overlay.screen(&"cards").show_offer(REWARD_CARDS.augments(director.run, drum.drum, [&"kinetic", &"chain"] as Array[StringName], [] as Array[StringName], director.house_guard(), false))
	await physics_frames(2)
	var shown := (overlay.screen(&"cards") as CardChoiceScreen).cards()
	check_eq(shown.size(), 2, "control: two cards")
	if shown.size() == 2:
		check_eq([int(shown[0].get("level", -1)), int(shown[0].get("level_from", -1)), int(shown[0].get("level_top", -1))], [2, 1, 3], "§8яу.57 the held one «ур. 2» from 1, of 3")
		check_eq(_level_of(0), ["●●○", "ур. 1 → 2"], "its card says the rise")
		check_eq([int(shown[1].get("level", -1)), int(shown[1].get("level_from", -1))], [1, 0], "a new one at 1")
		check_eq(_level_of(1)[1], "новая", "its card «новая»")
	(overlay.screen(&"cards") as CardChoiceScreen).close()
	return true


## «Утилизатор» level 3: a creep the hero's blow sent into the shaft - the run's scrap +1;
## at level 2 none.
func test_the_utilizer_s_scrap_goes_to_the_run() -> bool:
	_knob(&"run/rewards", 1.0)
	_knob(&"reward/scavenger", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	await _main(6744)
	var waves: WaveDirector = _scene.get(&"waves")
	var waited := 0
	while _director.state != RunDirector.State.FIGHT and waited < 120:
		await physics_frames(1)
		waited += 1
	check_eq(_director.state, RunDirector.State.FIGHT, "control: a fight")
	var drum: DrumController = _scene.get(&"drum")
	var player := _scene.get(&"player") as Node
	drum.install(2, &"utilizer")
	for level in [2, 3]:
		while drum.drum.level_of(&"utilizer") < level:
			drum.drum.raise_level(&"utilizer", LEVELS.TOP)
		Events.drum_changed.emit()
		var foe: Enemy = null
		var wait := 0
		while foe == null and wait < 600:
			for each in waves.get_enemies():
				if each is Enemy and not (each as Enemy).health.is_dead() and not (each as Enemy).health.invulnerable and (each as Enemy).hurtbox != null:
					foe = each
					break
			if foe == null:
				await physics_frames(1)
				wait += 1
		check(foe != null, "control: a live enemy")
		if foe == null:
			return true
		var before := _director.run.scrap
		# The shaft's fall as the game deals it: the hero's blow sent it there, all its health.
		var fall := HitInfo.make(foe.health.hp + 1000.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 0.0, HitInfo.TAG_SHAFT)
		fall.true_damage = true
		check(foe.hurtbox.take_hit(fall), "control: the fall lands")
		await physics_frames(3)
		check_eq(_director.run.scrap - before, 1 if level == 3 else 0, "levels.csv «Утилизатор» level %d: +%d scrap" % [level, 1 if level == 3 else 0])
	return true
