## Base of the snitch acceptance tests (QA, stage 8). The real res://main.tscn on
## a big floor that has a snitch: the tenant who runs to a loudspeaker and calls
## the house for reinforcements.
## Rules: docs/features/hunt/design.md.
extends "res://tests/qa/big_floor_case.gd"

## Seed 42, floor 49: the snitch stands in the north-east hall and has a clean
## run to a loudspeaker in another hall.
const SNITCH_SEED := 42
const SNITCH_FLOOR := 49

var hunt: HuntDirector
var audio: AudioDirector
var snitch: Snitch
## What the hunt said through Events, in order: "run:<speaker>", "call:<speaker>",
## "stopped:<speaker>", "wave:<speaker>:<count>", "off".
var hunt_log: Array[String] = []

## Tuning applied as SET modifiers before the scene loads. They survive R and N.
var presets: Dictionary[StringName, float] = {}

var _hunt_watched: bool = false


func prepare() -> void:
	super.prepare()
	for key in presets:
		Tuning.add_modifier(&"qa", key, Tuning.Op.SET, presets[key])


## Starts the run on a floor with a snitch. The floors below 50 are entered the
## way the command line does it (floor=NN).
func start_snitch_floor(run_seed: int = SNITCH_SEED, floor_number: int = SNITCH_FLOOR) -> bool:
	watch_hunt()
	if not await start_run(run_seed):
		return false
	if floor_number != RunPlanner.FIRST_FLOOR:
		director.begin(run_seed, floor_number)
		await physics_frames(3)
	journal.clear()
	hunt_log.clear()
	find_snitch()
	if snitch == null:
		failures.append("arrangement: seed %d floor %d has no snitch (%s)" % [run_seed, floor_number, plan().describe()])
		return false
	return true


func bind() -> bool:
	if not super.bind():
		return false
	hunt = _first_child_of_type(main, "HuntDirector") as HuntDirector
	audio = _first_child_of_type(main, "AudioDirector") as AudioDirector
	if hunt == null or audio == null:
		failures.append("run scene is missing the hunt director or the audio director")
		return false
	return true


func cleanup() -> void:
	presets.clear()
	hunt_log.clear()
	_hunt_watched = false
	hunt = null
	audio = null
	snitch = null
	super.cleanup()


func watch_hunt() -> void:
	if _hunt_watched:
		return
	_hunt_watched = true
	listen(Events.hunt_runner_started, func(_runner: Node3D, speaker: Node3D) -> void:
		hunt_log.append("run:%d" % speaker_index(speaker)))
	listen(Events.hunt_call_started, func(speaker: Node3D, _duration: float) -> void:
		hunt_log.append("call:%d" % speaker_index(speaker)))
	listen(Events.hunt_call_interrupted, func(speaker: Node3D) -> void:
		hunt_log.append("stopped:%d" % speaker_index(speaker)))
	listen(Events.hunt_reinforcements_called, func(speaker: Node3D, count: int) -> void:
		hunt_log.append("wave:%d:%d" % [speaker_index(speaker), count]))
	listen(Events.hunt_stopped, func() -> void: hunt_log.append("off"))


## How many hunt_log entries start with `prefix`.
func heard(prefix: String) -> int:
	var count := 0
	for entry in hunt_log:
		if entry.begins_with(prefix):
			count += 1
	return count


# --- the snitch ---------------------------------------------------------------------

## The snitch of the floor, or null. Sets `snitch`.
func find_snitch() -> Snitch:
	snitch = null
	for enemy in enemies():
		if enemy is Snitch:
			snitch = enemy
	return snitch


## Height of an enemy's body, metres.
func body_height(enemy: Enemy) -> float:
	for child in enemy.get_children():
		var collider := child as CollisionShape3D
		if collider != null and collider.shape is CapsuleShape3D:
			return (collider.shape as CapsuleShape3D).height
	return 0.0


func snitch_alive() -> bool:
	return is_instance_valid(snitch) and not snitch.health.is_dead()


## The hall the snitch's group lives in.
func snitch_hall() -> int:
	for index in halls().size():
		if plan().groups[index].has(RunPlanner.SNITCH):
			return index
	return -1


## Wakes the snitch's group without the player going there: one of its fighters
## is scratched (a hurt sleeper wakes its whole group).
func wake_snitch_group() -> bool:
	var index := snitch_hall()
	for enemy in group(index):
		if enemy != snitch:
			enemy.hurtbox.take_hit(HitInfo.make(0.01, HitInfo.KIND_BULLET, player))
			await physics_frames(2)
			return waves.is_garrison_awake(index)
	failures.append("arrangement: the snitch stands alone in hall %d" % index)
	return false


## A hall that is neither the start hall nor the hall of the snitch: its sleepers
## can be left alive so the floor is not over when the snitch dies.
func spare_hall() -> int:
	for index in halls().size():
		if index != start_hall() and index != snitch_hall():
			return index
	return -1


## Leaves the snitch alone on the floor: everybody else is killed. Its own group
## dies hurt, so the group wakes and the snitch sets off. With `keep` the sleepers
## of that hall are left alive (and asleep). Returns how many died.
func isolate_snitch(keep: int = -1) -> int:
	var spared: Array[Enemy] = group(keep) if keep >= 0 else ([] as Array[Enemy])
	var killed := 0
	for enemy in enemies():
		if enemy != snitch and not spared.has(enemy):
			enemy.health.invulnerable = false
			if kill(enemy):
				killed += 1
	await physics_frames(2)
	return killed


## Kills the snitch the plain way, through its Health.
func kill_snitch() -> bool:
	snitch.health.invulnerable = false
	return kill(snitch)


## Waits until a call is running. Null (and a failure) when none starts in time.
func wait_call(limit_ticks: int = 1800) -> Loudspeaker:
	if not await wait_for(func() -> bool: return calling() != null, limit_ticks):
		failures.append("no loudspeaker called in %d ticks (snitch state %s at %s, hunt log %s)" % [
			limit_ticks, snitch.state if snitch_alive() else -1,
			_point_text(snitch.global_position) if snitch_alive() else "dead", hunt_log,
		])
		return null
	return calling()


# --- loudspeakers --------------------------------------------------------------------

func speakers() -> Array[Loudspeaker]:
	var out: Array[Loudspeaker] = []
	if not is_instance_valid(hunt):
		return out
	for node in hunt.get_speakers():
		if is_instance_valid(node) and node is Loudspeaker:
			out.append(node)
	return out


func speaker_index(speaker: Node3D) -> int:
	if not is_instance_valid(hunt):
		return -1
	return hunt.get_speakers().find(speaker)


func calling() -> Loudspeaker:
	if not is_instance_valid(hunt):
		return null
	return hunt.calling_speaker() as Loudspeaker


## Unit vector from the speaker's wall into the room.
func inward(speaker: Loudspeaker) -> Vector3:
	var into := -speaker.global_basis.z
	into.y = 0.0
	return into.normalized()


## The floor point under the speaker's hurtbox: where a shot at it is aimed.
func mouth(speaker: Loudspeaker) -> Vector3:
	var at := speaker.hurtbox.global_position
	return Vector3(at.x, 0.0, at.z)


## What a quiet loudspeaker still shows or accepts, "" when it is truly quiet.
func speaker_noise(speaker: Loudspeaker) -> String:
	var noise := PackedStringArray()
	if speaker.is_calling():
		noise.append("is calling")
	if (speaker.get_node(^"Bar") as Node3D).visible:
		noise.append("the countdown bar is shown")
	if bool(speaker.hurtbox.get(&"open")):
		noise.append("the hurtbox takes bullets")
	return ", ".join(noise)


## A free floor point straight in front of the loudspeaker, `distance` away.
func in_front_of(speaker: Loudspeaker, distance: float = 4.0) -> Vector3:
	for reach: float in [distance, distance - 1.0, distance + 1.0, distance - 2.0]:
		var point := speaker.global_position + inward(speaker) * reach
		var local := arena.to_local(point)
		if arena.layout.is_free(Vector2(local.x, local.z), 0.5):
			return point
	return speaker.global_position + inward(speaker) * distance


## Plays the snitch's run on twelve floors of other seeds, in the scene that is
## loaded: one floor for each room of the pool a snitch can start in, then four
## more. `alone`: everybody else is killed first; otherwise the group of the
## snitch is woken with everybody alive and in the way. A snitch that does not
## get its call in 25 s is a failure. Returns the longest time from waking to
## the call, seconds (0 when no floor was played).
func run_many_floors(alone: bool) -> float:
	var floors: Array[Vector2i] = []
	var rooms: Dictionary[StringName, bool] = {}
	for run_seed in range(100, 200):
		for floor_plan in RunPlanner.plan(run_seed, 1.0, true):
			if floors.size() >= 12 or not floor_plan.is_big():
				continue
			for index in floor_plan.groups.size():
				if floor_plan.groups[index].has(RunPlanner.SNITCH) and (not rooms.has(floor_plan.hall_templates[index]) or rooms.size() >= RoomTemplates.IDS.size()):
					rooms[floor_plan.hall_templates[index]] = true
					floors.append(Vector2i(run_seed, floor_plan.number))
	check_eq(floors.size(), 12, "control: twelve floors with a snitch were found")
	check_eq(rooms.size(), RoomTemplates.IDS.size(), "control: the snitch starts in every room of the pool (%s)" % [rooms.keys()])
	var slowest := 0.0
	for pair in floors:
		director.begin(pair.x, pair.y)
		await physics_frames(3)
		hunt_log.clear()
		journal.clear()
		var label := "seed %d floor %d" % [pair.x, pair.y]
		if find_snitch() == null:
			failures.append("arrangement: no snitch on the scene (%s)" % label)
			continue
		if alone:
			await isolate_snitch()
		elif not await wake_snitch_group():
			continue
		var woken_at := director.elapsed
		var called := await wait_for(func() -> bool: return calling() != null or not snitch_alive(), 1500)
		var blockers: Array[String] = []
		if snitch_alive():
			for enemy in enemies():
				if enemy != snitch and flat(enemy.global_position).distance_to(flat(snitch.global_position)) < 1.5:
					blockers.append("%s%s" % [kind_of(enemy), " asleep" if enemy.is_dormant() else ""])
		check(called and snitch_alive() and calling() != null, "3: the snitch reaches a loudspeaker and calls (%s: after %.0f s it is at %s, state %s, next to %s)" % [
			label, director.elapsed - woken_at, _point_text(snitch.global_position) if snitch_alive() else "dead",
			snitch.state if snitch_alive() else -1, blockers,
		])
		slowest = maxf(slowest, director.elapsed - woken_at)
	return slowest
