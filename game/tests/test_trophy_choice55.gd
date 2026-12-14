## Rules §8яф.2 (task 55; the author: «сделать … отсеки под … перка от боссов (вне
## камор)»): the choice of a boss's trophy on the screen - her three cards, each
## with its icon, and the one chosen stands in its boss's slot at once: no choice of
## a chamber opens, the game goes on, the HUD's drum shows it in its slot. The
## director's part of it: test_trophies21; the slots themselves: test_trophy_slots55.
extends TestCase

const SOURCE := &"test_trophy_choice55"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const TROPHY := preload("res://ui/trophy_slots.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _hero: CharacterBody3D
var _drum: DrumController
var _overlay: RunOverlay


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 1.0)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run of two tiers with the rewards' drum and the screens over it (test_trophies21's stage).
func _build() -> void:
	tree.paused = false
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", float(DrumPresets.STEP_3))
	for pair: Array in [[&"run/rewards", 1.0], [&"meta/shop", 0.0], [&"wave/spawn_telegraph", 0.0], [&"wave/clear_beat", 0.0], [&"run/tiers", 2.0], [&"run/roof", 0.0], [&"trophy/drop", 1.0]]:
		_knob(pair[0], pair[1])
	MetaStore.reach_tier(3)
	_arena = Arena.new()
	add_node(_arena)
	_hero = CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	health.hp = 100.0
	_hero.add_child(health)
	add_node(_hero)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", LevelTable.JUMPER, LevelTable.KAMIKAZE, RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _hero, _waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_overlay = RunOverlay.new()
	add_node(_overlay)
	_overlay.bind(_director)
	_overlay.bind_drum(_drum)
	_director.begin(8055)
	await physics_frames(3)


func test_a_trophy_chosen_stands_in_its_slot_with_no_chamber_to_choose() -> bool:
	await _build()
	var chambers_before := _drum.drum.module_ids()
	_director.call(&"_enter_tier", 1, true)
	await physics_frames(4)
	check_eq(_director.room_type(), TierPlan.BOSS, "control: tier 1's boss room")
	Events.boss_fell.emit(null)
	await physics_frames(4)
	var trophy := _director.trophy_pickup()
	check(trophy != null, "control: her trophy lies")
	if trophy == null:
		return true
	trophy.taken.emit(trophy)
	await frames(2)
	var cards := _overlay.cards
	check(cards.is_open() and tree.paused, "§8щ.1 E: her three cards, the game still")
	var shown := cards.cards()
	check_eq(shown.size(), 3, "three")
	for index in shown.size():
		var id: StringName = shown[index]["id"]
		check(ModuleDb.is_trophy(id) and shown[index]["kind"] == CardFrame.ELITE, "card %d a trophy's, its gear" % (index + 1))
		var icon := cards.card_button(index).find_child("TrophyIcon", true, false) as TextureRect
		check(icon != null and icon.texture == TROPHY.texture_of(id, ""), "%s's card wears the icon its slot will" % id)
	# No word of a chamber on the screen: nothing is put into one.
	var text := cards.get_text().to_lower()
	check(not text.contains("занимает камору") and not text.contains("выберите камору"), "the cards say nothing of taking a chamber: %s" % text)
	var chosen: StringName = shown[1]["id"]
	check(cards.choose(1), "control: the second card chosen")
	await frames(2)
	check(not _overlay.chambers.is_open(), "§8яф.2 no choice of a chamber after a trophy")
	check(not cards.is_open(), "the cards shut")
	check_eq(_director.state, RunDirector.State.CLEARED, "the room goes on")
	check(not tree.paused, "the game goes on")
	check_eq(_drum.trophy_slots()[0], chosen, "it stands in the Trio's slot at once")
	check_eq(_drum.drum.module_ids(), chambers_before, "the chambers as they were")
	# The HUD's drum shows it there.
	var widget := _overlay.hud.drum_widget
	widget.advance(0.0)
	check_eq(widget.trophy_slot_icon(0), chosen, "the HUD's first slot wears its icon")
	check_eq(widget.trophy_slot_state(1), TROPHY.EMPTY, "the Brigade's slot still empty")
	return true
