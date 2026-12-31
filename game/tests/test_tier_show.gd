## The house between the tiers in a run (docs/tasks/139_tower_between_tiers.md): the boss, her trophy, the show, the
## stairs; the shelter (by the hall in a new game), the show, the first tier's room. Whole the first time that way up,
## short after; the game stands still under it and its press is no blow after it; it goes on till the next tier is in;
## `room/fade` 0 or nothing drawn - none.
extends TestCase

const SOURCE := &"test_tier_show"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const PASSAGE := preload("res://story/tower/tower_passage.gd")
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
const STAGE_CUE := preload("res://core/stage_cue.gd")
const TIER_SHOW := preload("res://run/tier_show.gd")
const STORY_LIVE := preload("res://core/story_live.gd")
const STEP := 1.0 / 60.0
const WAIT_MSEC := 30000
## A place on the show's first second: a press counts there.
const EARLY := 0.5

var _director: RunDirector
var _arena: Arena
var _player: Player
## What came, in its order: "trophy", "show", the type of each room begun.
var _order: Array[String] = []
var _cues: Array[STAGE_CUE] = []
var _passage: PASSAGE
var _swings: int = 0


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Input.action_release(&"punch")
	Upgrades.clear()
	Tiers.clear_numbers()
	PropPreload.take([])
	tree.paused = false


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run begun in the shelter; `played` - its calls for the house are played (headless the stage lets them pass).
func _build(played: bool = true) -> void:
	_knob(&"wave/spawn_telegraph", 0.0)
	_order = []
	_cues = []
	_passage = null
	_swings = 0
	_arena = Arena.new()
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, waves, scenes)
	var drum := DrumController.new()
	add_node(drum)
	_director.bind_drum(drum)
	(_player.get_node(^"WeaponMount/Fists") as Fists).swing_resolved.connect(func(_hits: int, _kills: int) -> void: _swings += 1)
	_director.trophy_dropped.connect(func(_pickup: AugmentPickup) -> void: _order.append("trophy"))
	_director.room_started.connect(func(info: RoomInfo) -> void: _order.append(String(info.type)))
	_director.stage_due.connect(_on_stage_due.bind(played))
	_director.begin(4242)
	await physics_frames(3)


func _on_stage_due(cue: STAGE_CUE, played: bool) -> void:
	if cue.kind != STAGE_CUE.TOWER:
		return
	_order.append("show")
	_cues.append(cue)
	if not played:
		return
	_passage = PASSAGE.new()
	add_node(_passage)
	_passage.play(cue)


## A save with a return behind it: the shelter's door leads to room 1, no hall.
func _begin_after_a_return(played: bool = true) -> void:
	MetaStore.add_story_return()
	await _build(played)


## The hero out of the shelter by E, the run's chamber chosen.
func _leave_the_shelter() -> void:
	_director.basement_talk().exit_asked.emit()
	RunSteps.pick_chamber(_director)


## The boss of tier 1 down, her trophy lying.
func _boss_down() -> void:
	_director.services.rooms.enter_tier(1, true)
	await physics_frames(4)
	check_eq(_director.room_type(), Tiers.BOSS, "control: the boss's room")
	Events.boss_fell.emit(null)
	await physics_frames(2)
	_order.erase(String(Tiers.BOSS))


func _through_the_door() -> void:
	RunSteps.answer_finds(_director)
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			return
	failures.append("no open door")


func _until(done: Callable, what: String) -> void:
	var until := Time.get_ticks_msec() + WAIT_MSEC
	var over: bool = done.call()
	while not over and Time.get_ticks_msec() < until:
		await frames(1)
		over = done.call()
	check(over, what)


## The show on the screen, its own clock stopped: the test calls its seconds.
func _show_on() -> TowerShow:
	await _until(func() -> bool: return is_instance_valid(_passage) and _passage.show.dark.color.a < 1.0, "the show began")
	_passage.show.set_process(false)
	return _passage.show


## `show` played to its end by the clock of the test.
func _play_out(show: TowerShow) -> void:
	while show.is_running():
		show.advance(STEP)


## `show` past a skip just pressed, by a frame more: its clock began by the real one, and SKIP_SEC alone added to it may
## round to a hair under the whole skip.
func _skip_out(show: TowerShow) -> void:
	show.advance(TowerShow.SKIP_SEC + STEP)


func _room_begun(count: int) -> Callable:
	return func() -> bool: return _order.size() >= count


static func _press(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func test_the_boss_the_trophy_the_show_the_stairs() -> bool:
	# A save of a player who knows the tiers but has seen no show: whole for him.
	MetaStore.reach_tier(3)
	Settings.last_device = &"keyboard"
	var cursor := add_node(FightCursor.new()) as FightCursor
	await _begin_after_a_return()
	_order = []
	await _boss_down()
	check_eq(_order, ["trophy"] as Array[String], "her trophy first, no show yet")
	_through_the_door()
	var show := await _show_on()
	check_eq(_order, ["trophy", "show"] as Array[String], "then the show, no stairs yet")
	check_eq([_cues[0].from_level, _cues[0].to_level], [1, 2], "the way from the first tier to the second")
	check(_cues[0].full, "whole: he has not seen it, whatever tier he has reached")
	check(tree.paused, "the game stands still under it")
	check(STORY_LIVE.film_in(tree), "a film")
	check_eq([cursor.state_now()["kind"], cursor.state_now()["system"]], [FightCursor.Kind.NONE, false], "no cursor over it")
	check(_director.room_fade().is_dark(), "the door's dark is under it")
	check(show.layer > RoomFade.LAYER, "and it is over that dark")
	check(tree.root.disable_3d, "the room under it is not drawn")
	check_eq(_director.run.level, 1, "the next tier has not begun")
	var psychosis := _director.ctx.drum.psychosis_total()
	_play_out(show)
	check_near(_director.ctx.drum.psychosis_total(), psychosis, "his psychosis stood still")
	await _until(_room_begun(3), "the stairs after it")
	check_eq(_order, ["trophy", "show", String(Tiers.STAIRWAY)] as Array[String], "the boss, the trophy, the show, the stairs")
	check_eq(_director.run.level, 2, "the second tier")
	check(not tree.paused, "the game goes on")
	check(not tree.root.disable_3d, "and is drawn again")
	await _until(func() -> bool: return not _director.room_fade().is_on(), "the dark lifted")
	check(not is_instance_valid(_passage), "the show gone")
	var back: FightCursor.Kind = cursor.state_now()["kind"]
	check(not STORY_LIVE.film_in(tree) and back != FightCursor.Kind.NONE, "the cursor is back")
	return true


func test_out_of_the_shelter_the_show_then_room_1() -> bool:
	await _begin_after_a_return()
	_order = []
	_leave_the_shelter()
	var show := await _show_on()
	check_eq(_order, ["show"] as Array[String], "the show before room 1")
	check_eq([_cues[0].from_level, _cues[0].to_level], [TIER_SHOW.SHELTER, 1], "up from the shelter")
	_play_out(show)
	await _until(_room_begun(2), "room 1 after it")
	check_eq(_cues.size(), 1, "one show")
	check_eq([_director.run.level, _director.run.room], [1, 1], "the first tier's room 1")
	return true


## A new game's first run: the class and the hall between - the show at the hall's door, the way to room 1.
func test_a_new_game_shows_it_after_the_hall() -> bool:
	await _build()
	_leave_the_shelter()
	await RunSteps.room_built(_director)
	await RunSteps.past_the_class(_director)
	check_eq(_director.state, RunDirector.State.HALL, "control: the hall")
	check(_cues.is_empty(), "no show on the way to it")
	_through_the_door()
	var show := await _show_on()
	check_eq([_cues[0].from_level, _cues[0].to_level], [TIER_SHOW.SHELTER, 1], "up to the first tier")
	_play_out(show)
	await _until(func() -> bool: return _director.state == RunDirector.State.FIGHT, "room 1's fight after it")
	return true


func test_the_roof_is_the_house_s_last_place() -> bool:
	check_eq(PASSAGE.place_of(TIER_SHOW.SHELTER), TowerShow.BASEMENT, "the shelter: the bottom")
	check_eq(PASSAGE.place_of(Tiers.count()), Tiers.count(), "a tier: its own number")
	check_eq(PASSAGE.place_of(Tiers.roof_level()), PASSAGE.PLACES.ROWS.size() - 1, "the roof: the top")
	_knob(&"run/tiers", 2.0)
	check_eq(PASSAGE.place_of(Tiers.roof_level()), PASSAGE.PLACES.ROWS.size() - 1, "after two tiers the top too")
	return true


func test_the_second_time_it_is_short_and_a_new_game_begins_anew() -> bool:
	await _begin_after_a_return()
	_leave_the_shelter()
	var whole := (await _show_on()).seconds()
	check(_cues[0].full, "control: the first time")
	_passage.queue_free()
	_director.queue_free()
	await frames(3)
	check(not tree.paused, "the scene left in the middle of it: the game is not left standing")
	check(not tree.root.disable_3d, "nor undrawn")
	await _build()
	_leave_the_shelter()
	var short := (await _show_on()).seconds()
	check(not _cues[0].full and short < whole, "the same way again: %.1f s after %.1f" % [short, whole])
	check(not TIER_SHOW.is_seen(2), "the way to the second tier is unseen yet")
	MetaStore.new_game()
	check(not TIER_SHOW.is_seen(1), "a new game: whole again")
	return true


## The punch held since the fight skips nothing; pressed anew it skips, and is no blow in the room after.
func test_a_press_that_skips_it_is_no_blow_after_it() -> bool:
	await _begin_after_a_return()
	_press(&"punch", true)
	await physics_frames(2)
	_leave_the_shelter()
	var show := await _show_on()
	_swings = 0
	show.advance(EARLY)
	await physics_frames(2)
	show.advance(EARLY)
	check(show.is_running() and show.dark.color.a < 1.0, "held since before it: the show goes on")
	_press(&"punch", false)
	await frames(1)
	_press(&"punch", true)
	await frames(1)
	_skip_out(show)
	check(not show.is_running(), "pressed anew: over")
	check(tree.paused, "the game waits for the press to be past")
	await _until(func() -> bool: return _director.state == RunDirector.State.FIGHT, "room 1's fight")
	await physics_frames(20)
	check_eq(_swings, 0, "the key still held: no blow")
	_press(&"punch", false)
	await physics_frames(2)
	_press(&"punch", true)
	await physics_frames(20)
	check(_swings > 0, "control: a new press is a blow")
	return true


func test_it_goes_on_till_the_first_tier_is_ready() -> bool:
	await _begin_after_a_return()
	_order = []
	_leave_the_shelter()
	var show := await _show_on()
	_director.services.rooms.warming = true
	show.advance(show.seconds())
	show.advance(1.0)
	check(show.is_running() and is_zero_approx(show.dark.color.a), "the first tier not ready: its picture stays, no dark")
	await frames(20)
	check_eq(_order, ["show"] as Array[String], "nothing built meanwhile")
	_director.services.rooms.warming = false
	_play_out(show)
	await _until(_room_begun(2), "ready: room 1")
	return true


## The stairs are built of what every tier holds: a show skipped with the next tier still loading leads to them at
## once, no dark with a bar; one played out waits for nothing either.
func test_the_stairs_wait_for_no_load() -> bool:
	var show := await _show_over_a_load()
	show.advance(TowerShow.SKIP_FROM)
	_press(&"punch", true)
	await frames(1)
	_skip_out(show)
	check(not show.is_running(), "skipped: over")
	await _stairs_at_once()
	_press(&"punch", false)
	return true


func test_played_out_it_waits_for_no_load_of_the_stairs() -> bool:
	var show := await _show_over_a_load()
	show.advance(show.seconds())
	check(not show.is_running(), "its length and no more")
	await _stairs_at_once()
	return true


## The show on the way up from tier 1's boss, the next tier not ready for all of it.
func _show_over_a_load() -> TowerShow:
	await _begin_after_a_return()
	await _boss_down()
	_order = []
	_through_the_door()
	var show := await _show_on()
	_director.services.rooms.warming = true
	return show


func _stairs_at_once() -> void:
	var bar_seen := false
	for i in 30:
		if _order.size() >= 2:
			break
		bar_seen = bar_seen or _director.room_fade().bar.visible
		await frames(1)
	check(not bar_seen, "no bar over the dark")
	check_eq(_order, ["show", String(Tiers.STAIRWAY)] as Array[String], "the stairs at once")


## The next tier's art is asked of the loader once the show's own pictures are in - they do not wait behind it.
func test_the_next_tier_loads_under_it() -> bool:
	await _begin_after_a_return()
	var begun: Array[TowerShow] = []
	_director.stage_due.connect(func(cue: STAGE_CUE) -> void:
		if cue.kind == STAGE_CUE.TOWER:
			cue.began.connect(func() -> void: begun.append(_passage.show)))
	_leave_the_shelter()
	await _until(func() -> bool: return is_instance_valid(_passage), "the show called")
	check(begun.is_empty(), "its own pictures first")
	var show := await _show_on()
	check(begun.size() == 1 and show.view != null, "then the word for the tier's")
	return true


## The enemies the shelter has not warmed yet are warmed under the show, by being drawn: the room is drawn for them.
func test_the_room_is_drawn_for_the_bodies_warmed_under_it() -> bool:
	await _begin_after_a_return()
	_leave_the_shelter()
	var show := await _show_on()
	check(tree.root.disable_3d, "control: nothing warmed, no room")
	var held := EnemyWarmup.forget()
	var scenes: Array[PackedScene] = [Roles.packed_scene_of(&"creep")]
	EnemyWarmup.warm(_director, scenes, _player.global_position)
	EnemyWarmup.remember(held)
	await frames(1)
	check(not tree.root.disable_3d, "a body warmed: the room is drawn")
	await frames(EnemyWarmup.WARM_FRAMES + 2)
	check(tree.root.disable_3d, "it is gone: no room again")
	_play_out(show)
	await _until(_room_begun(1), "room 1 after it")
	return true


## The room left behind is not heard under it: its ambience goes with the door's dark, the next room brings its own.
func test_the_room_s_ambience_is_not_heard_under_it() -> bool:
	var audio := add_node(AudioDirector.new()) as AudioDirector
	await _begin_after_a_return()
	await _until(func() -> bool: return not audio.files.ambience().is_empty(), "control: the shelter's ambience")
	await seconds(SfxPlayer.AMBIENCE_FADE + 0.2)
	var left := _loops(audio)
	check(not left.is_empty(), "control: it is heard")
	_leave_the_shelter()
	await _until(func() -> bool: return is_instance_valid(_passage), "the show called")
	check(audio.files.ambience().is_empty() and _loops(audio) == left, "in the door's dark it goes out, no cut")
	await seconds(PASSAGE.HUSH_SEC + 0.1)
	check(_loops(audio).is_empty(), "gone, the picture still coming out of the dark")
	_play_out(await _show_on())
	check(_loops(audio).is_empty(), "none till its end")
	await _until(func() -> bool: return not audio.files.ambience().is_empty(), "room 1 brings its own")
	return true


## The loops of the ambience there are, the ones going out too.
static func _loops(audio: AudioDirector) -> Array[Node]:
	return audio.files.find_children("Ambience_*", "AudioStreamPlayer", true, false)


func test_room_fade_0_shows_none() -> bool:
	_knob(&"room/fade", 0.0)
	await _begin_after_a_return()
	await _boss_down()
	_order = []
	_through_the_door()
	await frames(2)
	check_eq(_order, [String(Tiers.STAIRWAY)] as Array[String], "the stairs at once, no show")
	check(not TIER_SHOW.is_seen(2), "and it counts as unseen")
	return true


## The stage of the game with nothing drawn: the call passes, the way up as ever.
func test_with_nothing_drawn_the_call_passes() -> bool:
	await _begin_after_a_return(false)
	var stage := STAGE_SHOWS.new()
	add_node(stage)
	stage.setup(_director)
	await _boss_down()
	_order = []
	_through_the_door()
	await RunSteps.room_built(_director)
	check_eq(_order, ["show", String(Tiers.STAIRWAY)] as Array[String], "called, not played: the stairs")
	check(not _cues[0].taken() and not tree.paused, "nobody took it, nothing stood still")
	check(not TIER_SHOW.is_seen(2), "unseen: he is shown it whole when there is a picture")
	return true


## The pause menu opened while the door's dark comes: no show under it, its keys stay its own.
func test_a_pause_in_the_door_s_dark_shows_none() -> bool:
	await _begin_after_a_return()
	await _boss_down()
	_order = []
	_through_the_door()
	tree.paused = true
	await _until(_room_begun(1), "the stairs")
	check_eq(_order, [String(Tiers.STAIRWAY)] as Array[String], "no show on the way")
	check(not TIER_SHOW.is_seen(2), "and it counts as unseen")
	return true


func test_a_death_shows_nothing() -> bool:
	await _begin_after_a_return()
	_leave_the_shelter()
	_play_out(await _show_on())
	await _until(func() -> bool: return _director.state == RunDirector.State.FIGHT, "control: room 1's fight")
	_cues = []
	_player.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
	await physics_frames(3)
	check_eq(_director.state, RunDirector.State.DEAD, "control: he fell")
	await frames(30)
	_director.begin(4243)
	await frames(30)
	check(_cues.is_empty(), "neither his death nor the shelter after it shows the house")
	return true
