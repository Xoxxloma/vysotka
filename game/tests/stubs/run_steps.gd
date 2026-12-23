## A run's steps as the game takes them, through the director's public API (docs/engineering.md §8.3): out of
## the basement into the tier's first room (rules §8з.3), the next room built after a door (§8ю.4, the door's
## dark). For the tests on the game's defaults (§8.2). No class_name (as loop_drum.gd):
## `const RunSteps := preload("res://tests/stubs/run_steps.gd")`.
extends RefCounted

## The longest wait for a room behind a door's dark, in seconds of frames: `room/fade` is a fraction of it.
const DARK_LIMIT := 3.0
## The build's own deferred calls after the room is in.
const SETTLE_FRAMES := 3


## Rules §8з.3: a run begins in the basement (`run/basement` 1) and E at its way up takes the hero into the
## tier's first room (the purchases laid at the shelter's door, §8л.1). Nothing when the run is not there.
static func out_of_basement(director: RunDirector) -> void:
	if not director.in_basement() or director.basement_talk() == null:
		return
	director.basement_talk().exit_asked.emit()
	await room_built(director)


## Rules §8ю.4: after a door the next room is built in its dark, half of `room/fade` on (at the end of the frame
## with 0); then SETTLE_FRAMES physics frames.
static func room_built(director: RunDirector) -> void:
	var tree := director.get_tree()
	var left := DARK_LIMIT
	# A test gone (its nodes freed) while this still waits: the wait ends with it.
	while is_instance_valid(director) and director.room_fade() != null and director.room_fade().coming and left > 0.0:
		await tree.process_frame
		left -= 1.0 / 60.0
	for i: int in SETTLE_FRAMES:
		await tree.physics_frame
