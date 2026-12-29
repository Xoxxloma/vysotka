## A run's steps as the game takes them, through the director's public API (docs/engineering.md §8.3): past a new
## game's intro comic (rules §8н.7, §8як.10), out of the basement into the tier's first room (§8з.3), through the
## hall on a new game's first run (§8н.7), the next room built after a door (§8ю.4, the door's dark). For the tests
## on the game's defaults (§8.2). No class_name (as loop_drum.gd):
## `const RunSteps := preload("res://tests/stubs/run_steps.gd")`.
extends RefCounted

## The longest wait for a room behind a door's dark, in seconds of frames: `room/fade` is a fraction of it.
const DARK_LIMIT := 3.0
## The build's own deferred calls after the room is in.
const SETTLE_FRAMES := 3
## The longest hold of E on a comic, in frames: its skip is HoldSkip.HOLD_SEC held.
const SKIP_FRAMES := 600


## Rules §8з.3: a run begins in the basement (`run/basement` 1) and E at its way up takes the hero into the
## tier's first room (the purchases laid at the shelter's door, §8л.1); on a new game's first run (`story/intro`
## 1, no return yet) the intro comic first, the class (§8яяв) and the hall (§8н.7) between. Nothing when the run is not there.
static func out_of_basement(director: RunDirector) -> void:
	await past_the_intro(director)
	if not director.in_basement() or director.basement_talk() == null:
		return
	# §8н.8: he comes to in the doctor's chair and the first move gets him up - a player walks to the way up.
	Input.action_press(&"move_down")
	for i: int in SETTLE_FRAMES:
		await director.get_tree().physics_frame
	Input.action_release(&"move_down")
	director.basement_talk().exit_asked.emit()
	await room_built(director)
	await through_the_hall(director)


## Rules §8яяг: the run's chamber asked at the shelter's door - `chamber` chosen, &"" the one the drum starts with.
## Nothing when it is not asked.
static func pick_chamber(director: RunDirector, chamber: StringName = &"") -> void:
	if director.services.talks.start_pick_open:
		director.install_carried(chamber, 0)


## Rules §8н.7, §8як.10: a new game's first run plays the intro comic over the shelter (the comics on, the tree
## paused under it); skipped as the player skips it. Nothing when none plays.
static func past_the_intro(director: RunDirector) -> void:
	var tree := director.get_tree()
	var story := StoryDirector.of(tree)
	if story == null:
		return
	# The intro starts deferred after the shelter is built.
	await tree.process_frame
	if story.comic == null:
		return
	await past_the_comic(tree)
	# The world and the interface back once it is gone (StoryDirector.play_intro).
	var left := SKIP_FRAMES
	while is_instance_valid(story) and story.comic != null and left > 0:
		await tree.process_frame
		left -= 1


## The comic playing now (StoryDirector's) skipped as the player skips it (§8н.10, §8як.10): E held till the skip
## takes, then let go; then its end, dark. Nothing when none plays.
static func past_the_comic(tree: SceneTree) -> void:
	var story := StoryDirector.of(tree)
	if story == null or story.comic == null or not story.comic.is_running():
		return
	var comic := story.comic
	Input.action_press(&"interact")
	var left := SKIP_FRAMES
	while is_instance_valid(comic) and comic.is_running() and not comic.skipped and left > 0:
		await tree.process_frame
		left -= 1
	Input.action_release(&"interact")
	left = SKIP_FRAMES
	while is_instance_valid(comic) and comic.is_running() and left > 0:
		await tree.process_frame
		left -= 1
	for i: int in SETTLE_FRAMES:
		await tree.physics_frame


## Rules §8о.4 (§8у.7, §8ф.5): a boss's entrance over her fight just begun (boss/intro 1; in a clean meta every
## fight is the first meeting, the full entrance) skipped as the player skips it - E held till it ends. It begins
## with the fight: waited for at most `wait_sec` seconds of frames; nothing when none plays.
static func past_the_entrance(director: RunDirector, wait_sec: float = 2.0) -> void:
	var tree := director.get_tree()
	var left := wait_sec
	while is_instance_valid(director) and not director.entrance_running() and left > 0.0:
		await tree.physics_frame
		left -= 1.0 / 60.0
	if not is_instance_valid(director) or not director.entrance_running():
		return
	Input.action_press(&"interact")
	var frames := SKIP_FRAMES
	while is_instance_valid(director) and director.entrance_running() and frames > 0:
		await tree.process_frame
		frames -= 1
	Input.action_release(&"interact")
	for i: int in SETTLE_FRAMES:
		await tree.physics_frame


## Rules §8яяв: the class before the hall left out - what the held E asks of it (its line is main.gd's, a director
## alone has none; the hold itself is test_practice_class's). Nothing outside the class.
static func past_the_class(director: RunDirector) -> void:
	if not is_instance_valid(director) or director.state != RunDirector.State.LESSON:
		return
	director.services.lessons.skip()
	await room_built(director)


## Rules §8н.7: on a new game's first run the hall stands between the shelter and room 1; its way on, open at
## once, entered as a fight room's door, then room 1 built; the class before it left
## out. Nothing outside both.
static func through_the_hall(director: RunDirector) -> void:
	await past_the_class(director)
	if not is_instance_valid(director) or director.state != RunDirector.State.HALL:
		return
	for door: Door in director.ctx.arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			break
	await room_built(director)


## Rules §8б.13а: what lies in the cleared room answered as a player answers it, so its doors open: a container goes to
## scrap, an upgrade and a trophy give their first card. All in this tick; nothing where nothing lies.
static func answer_finds(director: RunDirector) -> void:
	if director.state != RunDirector.State.CLEARED:
		return
	var rewards := director.services.rewards
	for container in director.get_augment_pickups():
		container.taken.emit(container)
		if container.trophy and not rewards.offered_augments().is_empty():
			rewards.take_augment(rewards.offered_augments()[0], -1)
		else:
			rewards.scrap_augments()
	for upgrade in director.get_upgrade_pickups():
		upgrade.taken.emit(upgrade)
		if not rewards.offered_upgrades().is_empty():
			rewards.take_upgrade(rewards.offered_upgrades()[0])


## Rules §8ю.4: after a door the next room is built in its dark, half of `room/fade` on (at the end of the frame
## with 0); then SETTLE_FRAMES physics frames. Out of the shelter the run's chamber is asked first (pick_chamber): the
## one the drum starts with kept.
static func room_built(director: RunDirector) -> void:
	var tree := director.get_tree()
	var left := DARK_LIMIT
	pick_chamber(director)
	# A test gone (its nodes freed) while this still waits: the wait ends with it.
	while is_instance_valid(director) and director.room_fade() != null and director.room_fade().coming and left > 0.0:
		await tree.process_frame
		left -= 1.0 / 60.0
	for i: int in SETTLE_FRAMES:
		await tree.physics_frame
