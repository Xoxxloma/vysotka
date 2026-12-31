## §8ю.4 (the rooms' transitions after §8н.6): a door taken, the screen goes dark (RoomFade, `room/fade` s), the next
## room built in the dark, the dark held over its first two frames, then lifted; meanwhile another door leads
## nowhere; `room/fade` 0 (pinned()) - the room at once, nothing made.
extends TestCase

const SOURCE := &"test_room_fade"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const C := &"creep"
const B := &"brute"
const S := &"support"
const T := &"shooter"
const FADE := 0.4
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: HeroStub
## Each tier room's start: the dark's alpha and whether it was on as it began.
var _starts: Array[Dictionary] = []


## No door's dark (room/fade 0) till a test turns it on; put back after each.
func pinned() -> Dictionary:
	return {&"room/fade": 0.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	if Events.tier_room_started.is_connected(_on_tier_room):
		Events.tier_room_started.disconnect(_on_tier_room)
	tree.paused = false


func _build() -> void:
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = HeroStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		C: StubEnemy.make_scene(C, "Крип"),
		B: StubEnemy.make_scene(B, "Громила"),
		S: StubEnemy.make_scene(S, "Поддержка"),
		T: StubEnemy.make_scene(T, "Стрелок"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(_arena, _player, _waves, scenes)
	_starts = []
	if not Events.tier_room_started.is_connected(_on_tier_room):
		Events.tier_room_started.connect(_on_tier_room)


func _on_tier_room(_info: RoomInfo) -> void:
	var fade := _director.room_fade() if _director != null else null
	_starts.append({"alpha": fade.dark.color.a if fade != null else 0.0, "on": fade != null and fade.is_on()})


## Kills every enemy as it comes till the room is no longer fought: 30 s at most.
func _clear_room() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			var health := enemy.get_node(^"Health") as Health
			health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	failures.append("room %d was never cleared" % _director.run.room)


func _open_doors() -> Array[Door]:
	RunSteps.answer_finds(_director)
	var out: Array[Door] = []
	for door in _arena.get_doors():
		if door.is_open():
			out.append(door)
	return out


## Room 1 cleared, its doors open: the starts so far.
func _to_the_doors() -> int:
	_build()
	_director.begin(4242)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	await _clear_room()
	for step in 60:
		if not _open_doors().is_empty():
			break
		await physics_frames(1)
	check(not _open_doors().is_empty(), "control: room 1 cleared, a door open")
	return _starts.size()


func test_the_next_room_is_built_in_the_dark_held_two_frames_then_lifted() -> bool:
	Tuning.set_value(&"room/fade", FADE)
	var before := await _to_the_doors()
	var doors := _open_doors()
	if doors.is_empty():
		return true
	doors[0].entered.emit(doors[0].kind)
	var fade := _director.room_fade()
	check(fade != null and fade.is_on() and fade.coming, "§8ю.4 a door taken: the dark comes")
	if fade == null:
		return true
	check_eq(fade.layer, RoomFade.LAYER, "over the HUD, under the pause")
	check_eq(fade.dark.mouse_filter, Control.MOUSE_FILTER_IGNORE, "never a click")
	check_eq(Color(fade.dark.color, 1.0), Color.BLACK, "black, no signal colour")
	# A tween's first step comes a frame after it is made.
	for step in 5:
		await frames(1)
		if fade.dark.color.a > 0.0:
			break
	check_eq(_starts.size(), before, "the old room still there while the dark comes")
	check(fade.dark.color.a > 0.0 and fade.dark.color.a < 1.0, "half-way dark: %.2f" % fade.dark.color.a)
	# Another door of the old room (or the same push again) while it comes: nowhere.
	var room := _director.run.room
	_director.services.doors.on_door_entered(doors[-1].kind)
	check_eq(_director.run.room, room, "a second door while the dark comes leads nowhere")
	var until := Time.get_ticks_msec() + 10000
	while _starts.size() == before and Time.get_ticks_msec() < until:
		await frames(1)
	check_eq(_starts.size(), before + 1, "the next room built once")
	if _starts.size() != before + 1:
		return true
	check(_starts[-1]["on"] and is_equal_approx(float(_starts[-1]["alpha"]), 1.0), "built in the full dark: %s" % [_starts[-1]])
	check(not fade.coming, "the old room left")
	# The build's frame and the new room's two frames drawn in the dark.
	for i in RoomFade.DRAWN_FRAMES:
		await frames(1)
		check(is_equal_approx(fade.dark.color.a, 1.0), "frame %d of the new room: still dark" % (i + 1))
	until = Time.get_ticks_msec() + 10000
	while fade.is_on() and Time.get_ticks_msec() < until:
		await frames(1)
	check(not fade.is_on() and is_zero_approx(fade.dark.color.a), "the dark lifted")
	return true


func test_room_fade_0_builds_the_room_at_once_and_makes_no_dark() -> bool:
	check_eq(Tuning.f(&"room/fade", 1.0), 0.0, "control: pinned room/fade 0")
	var before := await _to_the_doors()
	var doors := _open_doors()
	if doors.is_empty():
		return true
	doors[0].entered.emit(doors[0].kind)
	await frames(1)
	check_eq(_starts.size(), before + 1, "the next room at the end of the door's frame, as before")
	check(_director.room_fade() == null, "no dark made")
	check(_director.find_children("*", "RoomFade", true, false).is_empty(), "no node of it")
	return true


func test_room_fade_defaults_to_0_35_seconds() -> bool:
	check_eq(RunDirector.TUNING[&"room/fade"], 0.35, "§8ю.4 room/fade 0.35 s")
	return true


## A tier's art still loading as its stairs are left: the full dark waits with its bar, then the room is built.
func test_the_dark_waits_for_the_loads_before_the_build() -> bool:
	var fade := RoomFade.new()
	add_node(fade)
	var seen := {"ready": false, "built": 0}
	fade.through(func() -> void: seen["built"] += 1, 0.1, func() -> bool: return seen["ready"])
	for i in 30:
		await frames(1)
	check_eq(seen["built"], 0, "nothing built before the loads are done")
	check(is_equal_approx(fade.dark.color.a, 1.0) and fade.bar.visible, "the full dark, its bar shown")
	check(not fade.is_covering(), "no covered start of a run")
	seen["ready"] = true
	await frames(2)
	check_eq(seen["built"], 1, "built once they are")
	check(not fade.bar.visible, "the bar gone")
	for i in 60:
		if not fade.is_on():
			break
		await frames(1)
	check(not fade.is_on(), "and the dark lifted")
	check_eq(seen["built"], 1, "built once")
	return true


## The stairs' dark waits for their warm-up, never longer than its most.
func test_the_dark_holds_till_the_room_is_settled_but_not_for_ever() -> bool:
	var fade := RoomFade.new()
	add_node(fade)
	var seen := {"settled": false, "built": 0}
	var build := func() -> void: seen["built"] += 1
	fade.through(build, 0.1, Callable(), func() -> bool: return seen["settled"])
	await frames(20)
	check_eq(seen["built"], 1, "built once")
	check(fade.is_dark(), "built, still dark: its warm-up goes on")
	seen["settled"] = true
	await frames(20)
	check(not fade.is_on(), "warmed: the dark lifted")
	seen["settled"] = false
	fade.through(build, 0.1, Callable(), func() -> bool: return seen["settled"])
	await frames(ceili((RoomFade.SETTLE_MAX_SEC + 0.5) * 60.0))
	check(not fade.is_on(), "a warm-up without end: the dark lifts all the same")
	return true
