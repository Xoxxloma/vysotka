## Acceptance, rules 8yu.4 (task 21, idea 14, ef880c1; game-developer2's 81c361f): a door's
## dark in the assembled game (main.tscn, a tier's real doors). `room/fade` 0.35 s: the dark
## comes in half of it, the next room is built in the full dark, the dark held while the new
## room draws its first two frames (the build's frame and two more), then lifted in the other
## half; black - no signal colour. While it comes, another door of the old room leads
## nowhere. 0 - none: the room at once, as before (TestCase pins 0 for the old acceptance).
## Frames are counted at the start of each (the state the frame before left): with
## --fixed-fps 60 a frame is 1/60 s.
## Mutations (the lead): the room built before the dark is full; the dark lifted before the
## new room's two frames after its build.
## The code by name: director.room_fade() (RoomFade: dark, a ColorRect), room/fade.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name RoomFade"
const FADE := 0.35
const FRAME := 1.0 / 60.0
## The build's frame and the two the new room draws after it, in the full dark.
const HELD := 3
const TIER := {
	&"run/structure": 1.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
	&"player/max_hp": 100000.0,
}

## The frame (of the count) the next room was built in, and the dark's alpha then.
var _built_at: int = -1
var _alpha_at_build: float = -1.0
var _frame: int = 0


func _dark() -> ColorRect:
	var fade: Variant = director.call(&"room_fade") if director.has_method(&"room_fade") else null
	if fade is Node and is_instance_valid(fade):
		var dark: Variant = (fade as Node).get(&"dark")
		if dark is ColorRect:
			return dark
	return null


func _alpha() -> float:
	var dark := _dark()
	if dark == null or not dark.is_visible_in_tree():
		return 0.0
	return dark.color.a


## The dark at the end of the frame labelled `label` (alphas[label - 1]; 0 off the ends).
static func _at(alphas: Array, label: int) -> float:
	if label < 1 or label > alphas.size():
		return 0.0
	return float(alphas[label - 1])


func _on_room_started(_info: Dictionary) -> void:
	if _built_at < 0:
		_built_at = _frame + 1
		_alpha_at_build = _alpha()


func _a_door() -> StringName:
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
		if door_of(kind) != null:
			return kind
	return &""


## Into the open door of `kind` with real input, each frame's dark kept: [alpha at the start
## of frame n] from the frame the move began; the frame the door took him in `taken`.
func _through(kind: StringName, frames_after: int = 50) -> Dictionary:
	_built_at = -1
	_alpha_at_build = -1.0
	_frame = 0
	var out := {"alphas": [], "taken": -1}
	var door := door_of(kind)
	if door == null:
		return out
	if not director.room_started.is_connected(_on_room_started):
		director.room_started.connect(_on_room_started)
	var inward := door.global_basis.z
	place_player(door.get_entry_point() + inward * 1.5)
	await frames(1)
	var before := doors_taken.size()
	var action := move_action(-inward)
	hold(action)
	var left := 120
	while left > 0:
		await frames(1)
		_frame += 1
		(out["alphas"] as Array).append(_alpha())
		if int(out["taken"]) < 0 and doors_taken.size() > before:
			out["taken"] = _frame
			release(action)
			left = frames_after
		left -= 1
	release(action)
	director.room_started.disconnect(_on_room_started)
	return out


## The run on the tier, its room 1 cleared.
func _cleared_room_1(run_seed: int, fade: float) -> void:
	var knobs := TIER.duplicate()
	knobs[&"room/fade"] = fade
	await start_main(run_seed, knobs)
	no_hit_stop()
	await clear_room(60.0)
	await physics_frames(5)


## The rule's number: room/fade 0.35 s by default.
func test_the_dark_s_knob() -> bool:
	if not awaits_text(MARK, "rules 8yu.4: the door's dark"):
		return true
	var table: Dictionary = (RunDirector as Script).get_script_constant_map().get("TUNING", {})
	check_near(float(table.get(&"room/fade", -1.0)), FADE, "§8ю.4 room/fade 0.35 s by default", 0.0001)
	return true


## 4: a door with room/fade 0.35 - the dark comes in half of it; the room built in the full
## dark (M1); the full dark over the build's frame and two more (M2); lifted in the other
## half; black.
func test_the_next_room_is_built_in_the_full_dark_and_held_two_frames() -> bool:
	if not awaits_text(MARK, "rules 8yu.4: the door's dark"):
		return true
	await _cleared_room_1(21401, FADE)
	var kind := _a_door()
	check(kind != &"", "control: a door open after room 1")
	var seen := await _through(kind)
	var alphas: Array = seen["alphas"]
	var taken := int(seen["taken"])
	check(taken > 0, "control: the door took him")
	check(_built_at > 0, "control: the next room built")
	if taken <= 0 or _built_at <= 0:
		await finish()
		return true
	# M1: the room built in the full dark.
	check(_alpha_at_build >= 0.999, "§8ю.4 (M1) the next room built in the full dark: alpha %.3f" % _alpha_at_build)
	var coming := float(_built_at - taken) * FRAME
	check(absf(coming - FADE * 0.5) <= 3.0 * FRAME, "§8ю.4 the dark comes in half of room/fade (%.3f s): %.3f s" % [FADE * 0.5, coming])
	# The dark rises from the door on, never down before the build.
	var rising := true
	for label in range(taken + 1, _built_at + 1):
		if _at(alphas, label) + 0.0001 < _at(alphas, label - 1):
			rising = false
	check(rising, "§8ю.4 the dark only comes before the build: %s" % [alphas.slice(maxi(taken - 2, 0), _built_at)])
	# M2: full dark at the end of the build's frame and of the new room's two after it.
	var held := 0
	for label in range(_built_at, _built_at + 10):
		if _at(alphas, label) >= 0.999:
			held += 1
		else:
			break
	check(held >= HELD, "§8ю.4 (M2) the full dark over the build's frame and the new room's two after it: %d frames: %s" % [held, alphas.slice(_built_at - 2, _built_at + 5)])
	# Lifted in the other half.
	var lifted := -1
	for label in range(_built_at, alphas.size() + 1):
		if _at(alphas, label) <= 0.001:
			lifted = label
			break
	check(lifted > 0, "§8ю.4 the dark lifted: %s" % [alphas.slice(_built_at - 1, alphas.size())])
	if lifted > 0:
		var going := float(lifted - (_built_at + held)) * FRAME
		check(absf(going - FADE * 0.5) <= 3.0 * FRAME, "§8ю.4 the dark goes in the other half (%.3f s): %.3f s" % [FADE * 0.5, going])
	var dark := _dark()
	check(dark != null, "control: the dark is there")
	if dark != null:
		check(is_zero_approx(dark.color.r) and is_zero_approx(dark.color.g) and is_zero_approx(dark.color.b), "§8ю.4, the colours' rule: the dark is black: %s" % dark.color)
		check_eq(dark.mouse_filter, Control.MOUSE_FILTER_IGNORE, "§8ю.4 (game-developer2) the dark never takes a click")
	await finish()
	return true


## 4: while the dark comes, another door of the old room leads nowhere - at a fork, the second
## door taken in the dark: the room after the first, one room on.
func test_another_door_in_the_coming_dark_leads_nowhere() -> bool:
	if not awaits_text(MARK, "rules 8yu.4: the door's dark"):
		return true
	var knobs := TIER.duplicate()
	knobs[&"room/fade"] = FADE
	await start_main(21402, knobs)
	no_hit_stop()
	var kinds: Array[StringName] = []
	for room in 8:
		await clear_room(60.0)
		await physics_frames(5)
		kinds = []
		for kind: StringName in [Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT]:
			if door_of(kind) != null:
				kinds.append(kind)
		if kinds.size() >= 2:
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind, 3.0):
			break
		# The dark lifted before the next room is fought.
		await physics_frames(40)
	check(kinds.size() >= 2, "control: a fork reached: %s" % [kinds])
	if kinds.size() < 2:
		await finish()
		return true
	var room_before := int(director.run.room)
	var first := door_of(kinds[0])
	var second := door_of(kinds[1])
	var taken := doors_taken.size()
	var inward := first.global_basis.z
	place_player(first.get_entry_point() + inward * 1.5)
	await physics_frames(1)
	var action := move_action(-inward)
	hold(action)
	var steps := 0
	while doors_taken.size() == taken and steps < 120:
		await physics_frames(1)
		steps += 1
	release(action)
	check(doors_taken.size() > taken, "control: the first door took him")
	# In the coming dark: into the second door.
	await physics_frames(2)
	check(_alpha() > 0.0 and _alpha() < 1.0, "control: the dark coming: alpha %.2f" % _alpha())
	var inward_2 := second.global_basis.z
	place_player(second.get_entry_point() + inward_2 * 0.6)
	var action_2 := move_action(-inward_2)
	hold(action_2)
	await physics_frames(20)
	release(action_2)
	await physics_frames(60)
	check_eq(int(director.run.room), room_before + 1, "§8ю.4 one room on, not two")
	check_eq(StringName(director.run.path), kinds[0], "§8ю.4 the room of the first door's path, not the second's")
	await finish()
	return true


## 4: room/fade 0 (TestCase's pin) - no dark: the room built at once, as before.
func test_with_room_fade_0_the_room_at_once() -> bool:
	if not awaits_text(MARK, "rules 8yu.4: the door's dark"):
		return true
	await _cleared_room_1(21403, 0.0)
	var kind := _a_door()
	var seen := await _through(kind, 10)
	var taken := int(seen["taken"])
	check(taken > 0 and _built_at > 0, "control: the door taken, the room built")
	if taken > 0 and _built_at > 0:
		check(_built_at - taken <= 1, "§8ю.4 room/fade 0: the room at once (%d frames after the door)" % (_built_at - taken))
	var dark_seen := false
	for alpha: float in seen["alphas"]:
		dark_seen = dark_seen or alpha > 0.0
	check(not dark_seen, "§8ю.4 room/fade 0: no dark")
	await finish()
	return true
