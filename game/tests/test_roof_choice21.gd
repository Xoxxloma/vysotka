## §8х.4-6 with §8х.10 the choice on the roof: after the fourth breakthrough the core's fall opens two ways, north the
## light and south the hatch, each with its prompt; a touch of E lights its path, held 1.5 s it decides: «в свет» -
## white, the wake, the credits, the ending wake; «вниз» - the dark, the shelter, the ending stay.
extends TestCase

const SOURCE := &"test_roof_choice21"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const Pad := preload("res://tests/stubs/pad.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: CharacterBody3D
var _ended: Array[RunSummary] = []


## The story's run ends (TestCase pins the end screen of before).
func pinned() -> Dictionary:
	return {}


func cleanup() -> void:
	Input.action_release(&"interact")
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	StoryDirector.menu_scene = Scenes.MENU
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run on the roof with the four breakthroughs shown, its core down: the
## choice open.
func _at_the_choice(seed: int) -> StoryDirector:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_knob(&"roof/fall_sec", 0.2)
	MetaPerks.open_tier(3)
	MetaStore.set_breakthroughs(4)
	StoryDirector.menu_scene = ""
	_arena = Arena.new()
	add_node(_arena)
	var stub := HeroStub.new()
	_player = stub
	add_node(stub)
	stub.position = Vector3(0.0, 0.0, 6.0)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", Roles.JUMPER, Roles.KAMIKAZE, Roles.SHOCK, Roles.FIXER]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)
	# The story and the stage beside the director, as the scene's root makes them (the pass, the roof's entrance).
	var story := StoryDirector.new()
	add_node(story)
	story.setup(_director)
	var stage := STAGE_SHOWS.new()
	add_node(stage)
	stage.setup(_director)
	_ended = []
	_director.run_ended.connect(func(summary: RunSummary) -> void: _ended.append(summary))
	_director.begin(seed)
	await physics_frames(3)
	RunSteps.answer_finds(_director)
	_director.basement_talk().exit_asked.emit()
	await RunSteps.room_built(_director)
	var core := _director.house_core()
	check(core != null, "control: the roof's core")
	if core == null:
		return StoryDirector.of(tree)
	for antenna in core.standing():
		antenna.hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(3)
	core.hurtbox.take_hit(HitInfo.make(99999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(3)
	return StoryDirector.of(tree)


## The stand-in hero at the way `end`'s spot.
func _go_to(story: StoryDirector, end: StringName) -> void:
	var spot: Vector3 = story.roof_choice.spots[end]
	_player.global_position = Vector3(spot.x, _player.global_position.y, spot.z)
	await physics_frames(2)


func test_the_two_ways_open_a_touch_lights_its_path_only() -> bool:
	var story := await _at_the_choice(2101)
	var choice := story.roof_choice
	check(choice.is_open(), "§8х.4 with 4 breakthroughs the core's fall opens the choice")
	await seconds(0.5)
	check_eq(_director.state, RunDirector.State.CLEARED, "§8х.4 no time: the run held, not won")
	check(_ended.is_empty(), "no run's end")
	# North, the light: the headlights' column up from below the gap.
	var gap := _arena.find_child(RoofRoom.LIGHT_GAP_NODE, true, false) as Node3D
	var beams := choice.world.find_children("Beam*", "", true, false)
	check_eq(beams.size(), 2, "§8х.10 the headlights' two beams")
	for beam: Node in beams:
		var cone := beam.get_node(^"Cone") as Node3D
		check(cone.global_position.z < gap.global_position.z and cone.global_basis.y.y < -0.9, "§8х.10 a column up from beyond the gap (north)")
	# South, the hatch open: its lid up, the warm light, the three's shapes.
	check(choice.hatch != null and (choice.hatch.get_node(^"Lid") as Node3D).position.y > 0.6, "§8х.10 the hatch's lid open")
	check_eq(choice.hatch.find_children("Shape*", "", true, false).size(), 6, "§8х.10 the three's shapes down there")
	check(choice.spots[RoofChoice.WAKE].z < choice.spots[RoofChoice.STAY].z, "the light north, the hatch south")
	# A touch of E at the light: its path lit, nothing decided.
	await _go_to(story, RoofChoice.WAKE)
	check(choice.hint_text().contains("в свет"), "§8х.4 its prompt: %s" % choice.hint_text())
	var dim := choice.path_glow(RoofChoice.WAKE)
	Input.action_press(&"interact")
	await seconds(0.5)
	Input.action_release(&"interact")
	await physics_frames(2)
	check(choice.path_glow(RoofChoice.WAKE) > dim and choice.lit.get(RoofChoice.WAKE, false), "§8х.10 the first touch lights its path")
	check(choice.is_open() and MetaStore.ending().is_empty(), "§8х.10 a short E decides nothing")
	await _go_to(story, RoofChoice.STAY)
	check(choice.hint_text().contains("вниз"), "§8х.4 the hatch's prompt: %s" % choice.hint_text())
	return true


func test_into_the_light_the_wake_the_credits_the_ending() -> bool:
	var story := await _at_the_choice(2102)
	var started: Array[StringName] = []
	story.scene_started.connect(func(id: StringName) -> void: started.append(id))
	await _go_to(story, RoofChoice.WAKE)
	Input.action_press(&"interact")
	await seconds(RoofChoice.HOLD_SEC + 0.2)
	check_eq(story.roof_choice.chosen, RoofChoice.WAKE, "§8х.10 held 1.5 s: into the light")
	check_eq(MetaStore.ending(), MetaStore.ENDING_WAKE, "§8х.5 the ending saved: wake")
	# The white flood, then the run won with it; E kept held skips the wake and the credits.
	for i in 900:
		if story.credits != null and not story.credits.is_running() and not _ended.is_empty():
			break
		await physics_frames(1)
	Input.action_release(&"interact")
	check(not _ended.is_empty() and _director.roof_end() == RoofChoice.WAKE, "§8х.5 the run won by the choice")
	check_eq(started, [WakeScene.WAKE_ID] as Array[StringName], "§8х.5 the wake played")
	check(story.credits != null, "§8х.5 then the credits")
	check_eq(CreditsRoll.lines().size(), 10, "CREDITS_1..10")
	check_eq(StoryDirector.next_pass(), StoryDirector.PASS_NONE, "§8х.10 no more passes")
	return true


func test_down_the_hatch_the_dark_the_shelter_the_ending() -> bool:
	var story := await _at_the_choice(2103)
	await _go_to(story, RoofChoice.STAY)
	Input.action_press(&"interact")
	await seconds(RoofChoice.HOLD_SEC + RoofChoice.FLOOD_SEC + 0.4)
	Input.action_release(&"interact")
	await physics_frames(3)
	# The comic «Остаться» first (docs/features/comics/storyboards.md, 6; the comics on), skipped as the player does.
	await RunSteps.past_the_comic(tree)
	check_eq(MetaStore.ending(), MetaStore.ENDING_STAY, "§8х.6 the ending saved: stay")
	check(not _ended.is_empty() and _director.roof_end() == RoofChoice.STAY, "§8х.6 the run won by the choice")
	check(story.noise.rect.visible and is_equal_approx(float(story.noise.material.get_shader_parameter(&"amount")), 0.0), "§8х.6 the dark, no noise of static (no death)")
	check(StoryDirector.pending_summary != null, "back in the shelter with the summary over it")
	check_eq(StoryDirector.next_pass(), StoryDirector.PASS_NONE, "§8х.6 no light any more, no breakthroughs")
	StoryDirector.pending_summary = null
	return true


func test_the_way_chosen_and_the_credits_passed_by_the_gamepad() -> bool:
	var story := await _at_the_choice(2104)
	var choice := story.roof_choice
	var pad := Pad.new(tree)
	await _go_to(story, RoofChoice.WAKE)
	check(not choice.hint_text().contains("Y"), "control: the keyboard's prompt: %s" % choice.hint_text())
	await pad.tap(JOY_BUTTON_Y)
	check(choice.hint_text().contains("Y"), "§8э.3 a touch of the gamepad: its prompt: %s" % choice.hint_text())
	var lit: bool = choice.lit.get(RoofChoice.WAKE, false)
	check(choice.is_open() and lit, "§8х.10 a short Y lights the path only")
	await pad.hold(JOY_BUTTON_Y, 15.0, func() -> bool: return story.credits != null and not story.credits.is_running())
	check_eq(MetaStore.ending(), MetaStore.ENDING_WAKE, "§8х.5 Y held: into the light")
	check(story.credits != null and not story.credits.is_running(), "§8х.5 and held on: the wake and the credits passed")
	Settings.last_device = &"keyboard"
	return true


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
