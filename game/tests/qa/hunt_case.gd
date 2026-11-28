## Base of the hunt acceptance tests (QA, stage 6). The real res://main.tscn with
## the hunt sped up through Tuning, the way the soak bot does it.
##
## Most tests keep the floor "quiet": with a very long spawn telegraph the enemies
## of a wave stay under their spawn marks, alive (so the hunt runs) but harmless
## and standing still, and the test decides when they die.
## Rules: docs/features/hunt/design.md.
extends "res://tests/qa/run_case.gd"

const QA_SOURCE := &"qa"
const QUIET_TELEGRAPH := 600.0
## How far in front of a loudspeaker the player is put to shoot at it.
const STAND_DISTANCES: Array[float] = [3.0, 2.5, 2.0, 4.0, 1.5]
## No enemy may be this close to the line of a shot that is meant for a loudspeaker.
const LINE_CLEARANCE := 1.0

var hunt: HuntDirector
var audio: AudioDirector
## Tuning applied as SET modifiers before the scene loads. They survive R and N.
var presets: Dictionary[StringName, float] = {}
## What the hunt said through Events, in order:
## "call:<speaker>", "stopped:<speaker>", "wave:<speaker>:<count>", "off".
var journal: Array[String] = []

var _watching: bool = false


## Starts the run with the hunt tuned to `fill_sec` and `call_sec`.
func start_hunt(run_seed: int, fill_sec: float, call_sec: float, quiet: bool = true) -> bool:
	presets[&"hunt/fill_time"] = fill_sec
	presets[&"hunt/call_duration"] = call_sec
	if quiet:
		presets[&"wave/spawn_telegraph"] = QUIET_TELEGRAPH
	watch_hunt()
	return await start_run(run_seed)


func prepare() -> void:
	super.prepare()
	for key in presets:
		Tuning.add_modifier(QA_SOURCE, key, Tuning.Op.SET, presets[key])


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
	journal.clear()
	_watching = false
	hunt = null
	audio = null
	super.cleanup()


## Writes every hunt event into `journal` until the test ends.
func watch_hunt() -> void:
	if _watching:
		return
	_watching = true
	listen(Events.hunt_call_started, func(speaker: Node3D, _duration: float) -> void:
		journal.append("call:%d" % speaker_index(speaker)))
	listen(Events.hunt_call_interrupted, func(speaker: Node3D) -> void:
		journal.append("stopped:%d" % speaker_index(speaker)))
	listen(Events.hunt_reinforcements_called, func(speaker: Node3D, count: int) -> void:
		journal.append("wave:%d:%d" % [speaker_index(speaker), count]))
	listen(Events.hunt_stopped, func() -> void: journal.append("off"))


## How many journal entries start with `prefix` ("call", "stopped", "wave", "off").
func said(prefix: String) -> int:
	var count := 0
	for entry in journal:
		if entry.begins_with(prefix):
			count += 1
	return count


# --- loudspeakers ----------------------------------------------------------------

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


func other_speaker(speaker: Loudspeaker) -> Loudspeaker:
	for candidate in speakers():
		if candidate != speaker:
			return candidate
	return null


## Every Loudspeaker node that exists in the scene tree, whoever owns it.
func loudspeakers_in_tree() -> Array[Loudspeaker]:
	var out: Array[Loudspeaker] = []
	_collect_speakers(tree.root, out)
	return out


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
	if (speaker.get_node(^"Rail") as Node3D).visible:
		noise.append("the countdown rail is shown")
	if bool(speaker.hurtbox.get(&"open")):
		noise.append("the hurtbox takes bullets")
	return ", ".join(noise)


func free_point_in_front(speaker: Loudspeaker) -> Vector3:
	for distance in STAND_DISTANCES:
		var point := speaker.global_position + inward(speaker) * distance
		var local := arena.to_local(point)
		if arena.layout.is_free(Vector2(local.x, local.z), 0.5):
			return point
	return Vector3.INF


## Puts the player in front of the speaker with nothing between them.
func stand_in_front_of(speaker: Loudspeaker) -> bool:
	var point := free_point_in_front(speaker)
	if point == Vector3.INF:
		failures.append("no free floor in front of the loudspeaker at %s" % speaker.global_position)
		return false
	await place_player(point.x, point.z)
	for enemy in enemies():
		if _distance_to_segment(flat(enemy.global_position), flat(point), flat(speaker.global_position)) < LINE_CLEARANCE:
			failures.append("arrangement: %s stands on the line to the loudspeaker" % kind_of(enemy))
			return false
	return true


## Aims with the mouse and fires one round. True when a round left the gun.
func shoot_at(point: Vector3) -> bool:
	if not await aim_at(point):
		return false
	return await fire()


## Presses the trigger with the aim as it is. True when a round left the gun.
func fire() -> bool:
	var before := gun.ammo
	await tap(&"shoot")
	await physics_frames(2)
	return gun.ammo == before - 1


# --- time -------------------------------------------------------------------------

## Steps the game until `condition` is true. With `safe` the player is healed
## every tick, so active enemies cannot end the run.
func wait_for(condition: Callable, limit_ticks: int, safe: bool = false) -> bool:
	for tick in limit_ticks:
		if condition.call():
			return true
		if safe and is_instance_valid(player):
			player.health.heal(99.0)
		await physics_frames(1)
	return bool(condition.call())


## Waits for the next call. Null (and a failure) when none starts in time.
func wait_call(limit_ticks: int = 900, safe: bool = false) -> Loudspeaker:
	if not await wait_for(func() -> bool: return calling() != null, limit_ticks, safe):
		failures.append("no loudspeaker called in %d ticks (hunt state %s, level %.2f, alive %d)" % [
			limit_ticks, hunt.state, hunt.level, waves.alive_count(),
		])
		return null
	return calling()


## Waits until the call in progress is over, whichever way.
func wait_call_end(limit_ticks: int = 900, safe: bool = false) -> bool:
	if not await wait_for(func() -> bool: return calling() == null, limit_ticks, safe):
		failures.append("the call did not end in %d ticks" % limit_ticks)
		return false
	return true


# --- enemies ------------------------------------------------------------------------

## Kills every enemy on the floor, also the ones still under a spawn mark.
func kill_all() -> int:
	var killed := 0
	for enemy in enemies():
		enemy.health.invulnerable = false
		if kill(enemy):
			killed += 1
	return killed


## "Raider@x,z" for every living enemy that is not in `known` (instance ids), sorted;
## adds them to `known`.
func new_enemies(known: Dictionary[int, bool]) -> Array[String]:
	var out: Array[String] = []
	for enemy in enemies():
		if known.has(enemy.get_instance_id()):
			continue
		known[enemy.get_instance_id()] = true
		out.append("%s@%s" % [kind_of(enemy), _point_text(enemy.global_position)])
	out.sort()
	return out


## The planner id ("raider", ...) of an enemy node.
func planner_id(enemy: Node) -> StringName:
	return StringName(kind_of(enemy).to_lower())


func _collect_speakers(node: Node, out: Array[Loudspeaker]) -> void:
	if node is Loudspeaker and not node.is_queued_for_deletion():
		out.append(node)
	for child in node.get_children():
		_collect_speakers(child, out)


func _distance_to_segment(point: Vector2, from: Vector2, to: Vector2) -> float:
	var span := to - from
	var length_squared := span.length_squared()
	if length_squared < 0.000001:
		return point.distance_to(from)
	var along := clampf((point - from).dot(span) / length_squared, 0.0, 1.0)
	return point.distance_to(from + span * along)
