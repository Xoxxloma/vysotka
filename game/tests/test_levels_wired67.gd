## Task 67 (the lead's brief of 16.12, item 1): the levels' data reach the screens in the
## real scene (game-developer-3's contract, ui/card_level.gd: "level", "level_from",
## "level_cap", "level_top", "line_from").
## - «Перемена» on a rest: the exchange's rows wear the held level; the card given up at 3,
##   the choice in its place brings its new cards at 2 («новая, сразу ур. 2», ●●○ - design
##   §8яу.62: a level under the one given up); one given up at 1 - new cards at 1.
## - The moonshiner's exchange (§8яу.64): the same.
## - An augmentations' choice: a held module «ур. N+1» from N, a new one «новая».
## - «Утилизатор» level 3 (levels.csv «+1 лома»): its kill pays the run 1 scrap.
extends TestCase

const SOURCE := &"test_levels_wired67"
const MAIN_SCENE := preload("res://main.tscn")
const PIPS := preload("res://ui/level_pips.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const META := "user://test_levels_wired67_meta.cfg"

var _scene: Node
var _director: RunDirector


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


func _overlay() -> RunOverlay:
	return _scene.get(&"overlay") as RunOverlay


## The shown card `index` of the open choice: its marks (●●○) and its words.
func _level_of(index: int) -> Array:
	var button := _overlay().cards.card_button(index)
	var pips := button.find_child("Pips", true, false) if button != null else null
	var word := button.find_child("Word", true, false) as Label if button != null else null
	return [PIPS.glyphs(pips.call(&"marks")) if pips != null else "", word.text if word != null else ""]


## «Перемена» through the overlay: the rows, the pick, the choice's cards.
func test_a_swap_s_cards_come_a_level_under() -> bool:
	for pair: Array in [[&"run/tiers", 2.0], [&"run/start_tier", 2.0], [&"run/rewards", 1.0], [&"drum/preset", 7.0], [&"player/max_hp", 100000.0]]:
		_knob(pair[0], pair[1])
	MetaPerks.open_tier(2)
	await _main(6741)
	check(_director.on_stairs() and _director.is_rest_room(), "control: the stairs, a rest room")
	_director.run.upgrades[Upgrades.KAREPIN] = 3
	Upgrades.apply(_director.run.upgrades)
	var overlay := _overlay()
	check(overlay.open_swap(), "the exchange's list open")
	var row := overlay.swap_screen.row(Upgrades.KAREPIN)
	var pips := row.find_child("Pips", true, false) if row != null else null
	check(pips != null and PIPS.glyphs(pips.call(&"marks")) == "●●●", "the row: «Карепин» held at 3, ●●●")
	overlay.swap_screen.choose(Upgrades.KAREPIN)
	await physics_frames(2)
	check(overlay.cards.is_open(), "the choice of three in its place")
	var shown := overlay.cards.cards()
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
	_knob(&"drum/preset", float(DrumPresets.LOOP))
	await _main(6742)
	var room := 0
	for index in _director.run.tier.size():
		if _director.run.tier.type_of(index + 1) == TierPlan.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = ResidentEvents.MOONSHINE
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	check(_director.resident() != null, "control: the moonshiner")
	_director.run.upgrades[Upgrades.KAREPIN] = 2
	Upgrades.apply(_director.run.upgrades)
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	health.heal(health.max_hp)
	check(_director.choose_event(&"opt_2"), "his exchange chosen")
	await physics_frames(2)
	var overlay := _overlay()
	check(overlay.swap_screen.is_open(), "his list open")
	overlay.swap_screen.choose(Upgrades.KAREPIN)
	await physics_frames(2)
	var shown := overlay.cards.cards()
	check(overlay.cards.is_open() and not shown.is_empty(), "his choice of three")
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
	_knob(&"drum/preset", 3.0)
	await _main(6743)
	var drum: DrumController = _scene.get(&"drum")
	check(drum != null and drum.is_enabled(), "control: the rewards' drum")
	drum.install(2, &"kinetic")
	var overlay := _overlay()
	overlay.call(&"_on_augment_offered", [&"kinetic", &"chain"] as Array[StringName])
	await physics_frames(2)
	var shown := overlay.cards.cards()
	check_eq(shown.size(), 2, "control: two cards")
	if shown.size() == 2:
		check_eq([int(shown[0].get("level", -1)), int(shown[0].get("level_from", -1)), int(shown[0].get("level_top", -1))], [2, 1, 3], "§8яу.57 the held one «ур. 2» from 1, of 3")
		check_eq(_level_of(0), ["●●○", "ур. 1 → 2"], "its card says the rise")
		check_eq([int(shown[1].get("level", -1)), int(shown[1].get("level_from", -1))], [1, 0], "a new one at 1")
		check_eq(_level_of(1)[1], "новая", "its card «новая»")
	overlay.cards.close()
	return true


## «Утилизатор» level 3: a creep the hero's blow sent into the shaft - the run's scrap +1;
## at level 2 none.
func test_the_utilizer_s_scrap_goes_to_the_run() -> bool:
	_knob(&"run/rewards", 1.0)
	_knob(&"drum/preset", 3.0)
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
		var fall := HitInfo.make(foe.health.hp + 1000.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 0.0, Enemy.SHAFT_TAG)
		fall.true_damage = true
		check(foe.hurtbox.take_hit(fall), "control: the fall lands")
		await physics_frames(3)
		check_eq(_director.run.scrap - before, 1 if level == 3 else 0, "levels.csv «Утилизатор» level %d: +%d scrap" % [level, 1 if level == 3 else 0])
	return true
