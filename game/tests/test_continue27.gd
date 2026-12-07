## Task 27, §8: «Продолжить» froze the menu's picture 4 s (the game's scene built at
## once: its props' models and pictures read on the main thread) and in the first
## moments in the shelter health bars showed - EnemyWarmup's enemies under the
## shelter's floor, their bars (no depth test) through it. Now: a warm-up's build
## carries no bar (EnemyBars); the menu's way in goes through a loading screen (the
## props' loads, begun with the menu, a bar showing them); a run's start under the
## dark till all is ready (RoomFade.cover; none headless or with `room/fade` 0 - the
## tests -, none with `room/start_cover` 0); a restart through the dark.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_continue27"

var _director: RunDirector
var _player: Player
var _ready_flag: bool = false
var _share: float = 0.0


func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func _start() -> void:
	(load("res://main.gd") as GDScript).set(&"pending_seed", 27)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	_director = scene.get(&"director")
	_player = scene.get(&"player")


## The warm-up's enemies built in the shelter: none with a bar, frame after frame;
## control: an enemy of the room gets its bar.
func test_a_warm_up_build_carries_no_bar() -> bool:
	await _start()
	check(_director.in_basement(), "control: the shelter")
	var scenes: Array[PackedScene] = []
	for path in ["res://enemies/creep.tscn", "res://enemies/brute.tscn", "res://enemies/shooter.tscn"]:
		scenes.append(load(path) as PackedScene)
	var warmed: Dictionary = (EnemyWarmup as GDScript).get(&"_warmed")
	var kept := warmed.duplicate()
	for packed in scenes:
		warmed.erase(packed.resource_path)
	var built := EnemyWarmup.warm(_director, scenes, _player.global_position)
	check_eq(built, 3, "control: three warm-up builds")
	var seen := 0
	var bars := 0
	for i in EnemyWarmup.WARM_FRAMES + 1:
		await frames(1)
		for child in _director.get_children():
			if String(child.name).begins_with("Warmup_"):
				seen += 1
				check(EnemyWarmup.is_warmup(child), "§8 marked a warm-up: %s" % child.name)
				if child.get_node_or_null(EnemyHealthBar.NODE_NAME) != null:
					bars += 1
		for bar: Node in tree.get_nodes_in_group(EnemyHealthBar.GROUP):
			check(not (bar as Node3D).is_visible_in_tree(), "§8 no bar shown in the shelter: %s" % bar.get_parent().name)
	check(seen > 0, "control: the builds seen")
	check_eq(bars, 0, "§8 no bar on a warm-up's build")
	warmed.clear()
	warmed.merge(kept)
	# Control: an enemy of a room gets its bar as before.
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(_player, null)
	_director.add_child(creep)
	creep.global_position = _player.global_position + Vector3(3.0, 0.0, 0.0)
	await frames(3)
	check(creep.get_node_or_null(EnemyHealthBar.NODE_NAME) != null, "control: a room's enemy has its bar")
	check(not EnemyWarmup.is_warmup(creep), "control: not a warm-up")
	creep.queue_free()
	return true


## The covered start: the full dark while not ready, then SETTLED_FRAMES smooth
## frames, then it lifts; nothing paused.
func test_the_start_dark_holds_till_ready() -> bool:
	var fade := RoomFade.new()
	add_node(fade)
	_ready_flag = false
	fade.cover(func() -> bool: return _ready_flag, 0.1, 5.0)
	await frames(20)
	check(fade.is_covering() and fade.is_on(), "§8 held while the scene is not ready")
	check_eq(fade.dark.color.a, 1.0, "the full dark")
	check(not tree.paused, "nothing paused")
	_ready_flag = true
	await frames(1)
	check(fade.is_covering() and fade.dark.color.a > 0.99, "still dark the frames it settles")
	await frames(RoomFade.SETTLED_FRAMES + 2)
	check(not fade.is_covering(), "§8 ready and settled: it lets go")
	await frames(12)
	check(not fade.is_on() and fade.dark.color.a < 0.01, "lifted over its lift time")
	return true


func test_the_start_dark_never_holds_past_its_max() -> bool:
	var fade := RoomFade.new()
	add_node(fade)
	fade.cover(func() -> bool: return false, 0.05, 0.3)
	await frames(12)
	check(fade.is_covering(), "control: holding")
	await frames(20)
	check(not fade.is_on(), "§8 never past its max: lifted at 0.3 s")
	return true


## A door taken while it holds: the door's dark as before.
func test_a_door_drops_the_start_dark() -> bool:
	var fade := RoomFade.new()
	add_node(fade)
	fade.cover(func() -> bool: return false, 0.05, 5.0)
	await frames(2)
	var went := [false]
	fade.through(func() -> void: went[0] = true, 0.1)
	check(not fade.is_covering(), "the cover dropped")
	await frames(20)
	check(went[0], "the door's build ran")
	return true


## The menu's way in: the dark, the loads' bar, `done` only once they are done.
func test_the_loading_screen_waits_for_the_loads() -> bool:
	var screen := LoadingScreen.new()
	add_node(screen)
	_ready_flag = false
	_share = 0.4
	var done := [0]
	screen.done.connect(func() -> void: done[0] += 1)
	screen.open(func() -> bool: return _ready_flag, func() -> float: return _share)
	await frames(roundi(LoadingScreen.FADE_SEC * 60.0) + 4)
	check_eq(screen.dark.color.a, 1.0, "§8 the menu gone dark")
	check(screen.bar.visible and screen.bar_back.visible, "the loads' bar shown")
	await frames(30)
	check_eq(done[0], 0, "§8 not done while the loads go on")
	check(screen.shown() > 0.3 and screen.shown() <= 0.4 + 0.001, "the bar at the loads' share: %.2f" % screen.shown())
	_ready_flag = true
	await frames(LoadingScreen.DRAWN_FRAMES + 2)
	check_eq(done[0], 1, "§8 done once the loads are")
	check_eq(screen.shown(), 1.0, "the bar full")
	check(not screen.is_open(), "closed")
	return true


## Headless (the tests) and with the knobs off, as before: no dark at the start,
## a restart asked at once.
func test_headless_starts_and_restarts_as_before() -> bool:
	await _start()
	check(_director.room_fade() == null or not _director.room_fade().is_on(), "§8 no start dark headless")
	check_eq(RunDirector.TUNING[&"room/start_cover"], 1.0, "the knob on by default")
	var asked := [0]
	var bare := RunDirector.new()
	bare.restart_requested.connect(func(_seed: int) -> void: asked[0] += 10)
	bare.request_restart(true)
	check_eq(asked[0], 10, "§8 headless the restart asked at once")
	bare.free()
	return true
