## Rules §8х.4-6 with §8х.10 (task 21, idea 7), slice C: the choice on the
## roof. After the fourth breakthrough the core's fall holds the run and opens
## two ways: north the light (the headlights' column up from below the
## parapet's gap, a path to it), south the hatch (its lid open, the basement's
## light and the three's shapes in it, a path). Near each its prompt; a touch of
## E lights its path only, held 1.5 s it decides: «в свет» - the screen white,
## the wake, the credits, the ending wake; «вниз» - the dark (no noise of static),
## the shelter, the ending stay.
extends TestCase

const SOURCE := &"test_roof_choice21"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: CharacterBody3D
var _ended: Array[Dictionary] = []


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


## The story's run ends (TestCase pins the end screen of before).
func pinned() -> Dictionary:
	return {&"run/end_screen": 0.0}


func cleanup() -> void:
	Input.action_release(&"interact")
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	StoryDirector.menu_scene = Boot.SCENE
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run on the roof with the four breakthroughs shown, its core down: the
## choice open.
func _at_the_choice(seed: int) -> StoryDirector:
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_knob(&"roof/fall_sec", 0.2)
	MetaPerks.open_tier(3)
	MetaStore.set_breakthroughs(4)
	StoryDirector.menu_scene = ""
	_arena = Arena.new()
	add_node(_arena)
	var stub := PlayerStub.new()
	_player = stub
	add_node(stub)
	stub.position = Vector3(0.0, 0.0, 6.0)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", LevelTable.JUMPER, LevelTable.KAMIKAZE, Tiers.SHOCK, Tiers.FIXER]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)
	_ended = []
	_director.run_ended.connect(func(summary: Dictionary) -> void: _ended.append(summary))
	_director.begin(seed)
	await physics_frames(3)
	_director.basement_talk().exit_asked.emit()
	await physics_frames(4)
	var core := _director.house_core()
	check(core != null, "control: the roof's core")
	if core == null:
		return _director.story()
	for antenna in core.standing():
		antenna.hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(3)
	core.hurtbox.take_hit(HitInfo.make(99999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(3)
	return _director.story()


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
	check_eq(MetaStore.ending(), MetaStore.ENDING_STAY, "§8х.6 the ending saved: stay")
	check(not _ended.is_empty() and _director.roof_end() == RoofChoice.STAY, "§8х.6 the run won by the choice")
	check(story.noise.rect.visible and is_equal_approx(float(story.noise.material.get_shader_parameter(&"amount")), 0.0), "§8х.6 the dark, no noise of static (no death)")
	check(not StoryDirector.pending_summary.is_empty(), "back in the shelter with the summary over it")
	check_eq(StoryDirector.next_pass(), StoryDirector.PASS_NONE, "§8х.6 no light any more, no breakthroughs")
	StoryDirector.pending_summary = {}
	return true
