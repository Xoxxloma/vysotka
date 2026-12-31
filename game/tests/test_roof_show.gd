## §8ф.4-5 the roof's entrance and fall: with roof/intro 1 the spire's board, the Housekeeper's line (another after,
## never the same twice), the core held and no wave till it ends; the fall puts the city's lights out from the
## spire, the board types «ПОРЯДОК…» cut short and goes dark. The record has the roof's fight.
extends TestCase

const SOURCE := &"test_roof_show"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const PlayerStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _log: RunLog


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	Input.action_release(&"interact")
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run on the roof's stairs (run/start_tier 3), its E taken: the roof.
func _on_the_roof(seed: int, intro: bool, logged: bool = false) -> void:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"roof/intro", 1.0 if intro else 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	MetaPerks.open_tier(3)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	add_node(_player)
	_player.position = Vector3(0.0, 0.0, 6.0)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", Roles.JUMPER, Roles.KAMIKAZE, Roles.SHOCK, Roles.FIXER]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	# The story and the stage beside the director, as the scene's root makes them (the pass, the roof's entrance).
	var story := StoryDirector.new()
	add_node(story)
	story.setup(_director)
	var stage := STAGE_SHOWS.new()
	add_node(stage)
	stage.setup(_director)
	if logged:
		_log = RunLog.new()
		add_node(_log)
		_log.setup(_director, null, _player, _waves)
	_director.begin(seed)
	await physics_frames(3)
	RunSteps.answer_finds(_director)
	_director.basement_talk().exit_asked.emit()
	await RunSteps.room_built(_director)


func test_the_entrance_holds_the_fight_till_its_line_ends() -> bool:
	MetaStore.set_talk_value(RoofIntro.WHO, RoofIntro.MET_KEY, 0)
	await _on_the_roof(2401, true)
	var intro := _roof_intro()
	check(intro != null, "§8ф.5 the entrance")
	if intro == null:
		return true
	check(intro.first, "the first meeting")
	check_eq(intro.key, &"ROOF_INTRO_1", "its first line")
	check(RoofIntro.met(), "§8ф.5 roof_met")
	var core := _director.house_core()
	check(core != null and core.held, "the core held")
	check(not _player.control_enabled, "the hero still")
	check_eq(_waves.alive_count(), 0, "no wave, nothing in the count yet")
	var board := RoofLook.board_of(_director.ctx.arena)
	check(board != null, "§8ф.3 the spire's board")
	if board != null:
		check_eq(board.shown, Strings.of(RoofIntro.ENTRY), "«ПОСТОРОННИЙ НА КРЫШЕ»")
	await seconds(RoofIntro.FIRST_SEC + 1.5)
	check(_roof_intro() == null, "over")
	check(not core.held, "the core let go")
	check(_player.control_enabled, "the hero free")
	check(_waves.alive_count() >= 4, "§8ф.7 the fight: the core, the antennas and the first wave in the count: %d" % _waves.alive_count())
	if board != null:
		check(not board.still, "the board back to its notices")
	return true


func test_the_next_entrance_is_one_short_line_never_the_same_twice() -> bool:
	MetaStore.set_talk_value(RoofIntro.WHO, RoofIntro.MET_KEY, 1)
	MetaStore.set_talk_value(RoofIntro.WHO, RoofIntro.LAST_KEY, 1)
	await _on_the_roof(2402, true)
	var intro := _roof_intro()
	check(intro != null and not intro.first, "§8ф.5 met before: the short one")
	if intro != null:
		check(intro.key != &"ROOF_INTRO_1" and intro.key != &"ROOF_INTRO_2", "another line than the first and the last said: %s" % intro.key)
		check_near(intro.seconds(), RoofIntro.SHORT_SEC, "short")
	# E held: the fight at once.
	Input.action_press(&"interact")
	await seconds(RoofIntro.HOLD_SEC + 0.2)
	Input.action_release(&"interact")
	await physics_frames(2)
	check(_roof_intro() == null, "E held: skipped")
	check(not _director.house_core().held, "the fight")
	return true


func test_the_core_s_fall_darkens_the_city_and_cuts_the_board() -> bool:
	_knob(&"roof/fall_sec", 1.0)
	await _on_the_roof(2403, false, true)
	var core := _director.house_core()
	var look := _arena.find_child(RoofLook.ROOT_NAME, true, false)
	var bands := look.get_meta(RoofLook.BANDS_META, []) as Array if look != null else []
	check(not bands.is_empty(), "control: the city's bands")
	for band: Array in bands:
		for material: StandardMaterial3D in band:
			check_near(material.emission_energy_multiplier, 1.0, "control: lit")
	for antenna in core.standing():
		antenna.hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(3)
	# §8х.1: an ending chosen - the story's next pass brings nothing and holds no roof, so the roof's
	# time wins the run (a breakthrough's scene holds it: test_passes21, test_qa_cutscene19).
	MetaStore.set_ending(MetaStore.ENDING_WAKE)
	core.hurtbox.take_hit(HitInfo.make(99999.0, HitInfo.KIND_DRUM, _player))
	await seconds(0.3)
	var board := RoofLook.board_of(_director.ctx.arena)
	check(board != null and board.shown.begins_with("ПОР"), "§8ф.4 the board types «ПОРЯДОК…»: %s" % (board.shown if board != null else "none"))
	var lit := bands.filter(func(band: Array) -> bool: return not band.is_empty())
	if lit.size() >= 2:
		check((lit[0][0] as StandardMaterial3D).emission_energy_multiplier < 1.0, "the near band going out first")
		check_near((lit[-1][0] as StandardMaterial3D).emission_energy_multiplier, 1.0, "the far one still lit")
	await seconds(1.4)
	for band: Array in bands:
		for material: StandardMaterial3D in band:
			check_near(material.emission_energy_multiplier, 0.0, "§8ф.4 the city dark", 0.01)
	if board != null:
		check(not board.visible, "the board dark")
		check(not board.shown.contains(Strings.of(RoofLook.ORDER_KEY)), "cut short: %s" % board.shown)
	var record := _log.tier_snapshot()
	var roof: Dictionary = record.get("roof", {})
	check(bool(roof.get("won", false)), "the record: won")
	check_eq(int(roof.get("antennas_broken", 0)), 3, "the record: three antennas")
	check(float(roof.get("fight_sec", -1.0)) > 0.0, "the record: its seconds")
	check_eq(int(roof.get("passes", 0)), MetaStore.passes(), "the record: the pass")
	# Lit again for the next roof.
	var again := RoofLook._windows_of(0, 0)
	check_near(again.emission_energy_multiplier, 1.0, "a roof built again: lit")
	return true


## The roof's entrance playing now (the stage's; null outside it).
func _roof_intro() -> RoofIntro:
	var shows := STAGE_SHOWS.of(tree)
	return shows.entrance() as RoofIntro if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
