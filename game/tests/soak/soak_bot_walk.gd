## Soak bot, its walk: the real input (move, aim, the keys), the room's route, getting unstuck by a
## detour, and the way out of a cleared room through the door it chose.
extends "res://tests/soak/soak_bot_choice.gd"

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const PULSE_ACTIONS: Array[StringName] = [&"punch", &"dash", &"drum_fire", &"interact", &"grab"]
## Close enough to a module to press the key.
const PICKUP_DISTANCE := 1.0
const TICK := 1.0 / 60.0
## The bot is as wide as the player's body, so wherever the player can stand a route starts.
const BODY_RADIUS := 0.42
## A waypoint nearer than this is where the bot stands already.
const WAYPOINT_SKIP := 0.2
## A body of BODY_RADIUS can stand nowhere inside the square corner of an
## obstacle grown by this much (0.4 / sqrt(2) is 0.28).
const LINE_RADIUS := 0.25
## A direction key is held when the step has at least this share along its axis.
const AXIS_PRESS := 0.22
## A door takes only a push into the wall, from its doorway. The bot walks along
## the room's route to this far in front of the door (the floor there is free:
## the room templates are tested for it) and pushes straight in once it stands
## in the doorway: no further out than Door.DEPTH and no more than DOOR_LANE aside.
## Lining up further out on the door's line once pushed it into an obstacle on
## that line (seed 36, the middle block of `block`).
const DOOR_APPROACH := 0.9
const DOOR_LANE := 0.7
## Rules §8к.5 (task 16): the shelter's door is shut and takes E - the bot
## walks to within this of its point (BasementTalk.REACH is 1.6) and presses E.
const EXIT_NEAR := 0.8
## A cleared room (the lead, step 7's flake on 038f3ae: 180 s against a pit's edge
## at (-8.7, 2.7) of gallery_v2_mirrored): no STUCK_GAIN nearer the goal for
## STUCK_SEC - the bot walks DETOUR_SEC to a free point DETOUR_RADIUS off and
## tries again; a pickup after PICKUP_TRIES such is out of reach: its door must
## let the bot go then (§8б.13а).
const STUCK_SEC := 2.0
const STUCK_GAIN := 0.3
const DETOUR_SEC := 1.2
const DETOUR_RADIUS := 3.0
const PICKUP_TRIES := 3
var _tree: SceneTree
## Out of being stuck in a cleared room (_stuck_on, _detour): the goal watched,
## its best distance, how long no nearer; the times it stuck on each pickup; the detour now.
var _stuck_goal: int = 0
var _stuck_best: float = INF
var _stuck_for: float = 0.0
var _stuck_times: Dictionary[int, int] = {}
var _detour_left: float = 0.0
var _detour_to: Vector3 = Vector3.ZERO
var _detours: int = 0
## What the bot did about it, for the run's line.
var _stuck_notes: PackedStringArray = []
## Rules §8з (task 15): the basement - the bot buys nothing and leaves by its door
## (up to it and E, §8к.5); the hall (§8н.7) once open. Polish backlog 27 (dev1): a
## story's film (the tree paused) is waited out - no room's time, no being stuck.
func _walk_out(frame: int, player: Node3D, arena: Arena, director: RunDirector, run_seed: int, step: float) -> float:
	var story := _tree.get_first_node_in_group(Groups.STORY_DIRECTOR) as StoryDirector
	if story != null and story.in_film():
		_release_all()
		return 0.0
	_leave(frame, player, arena, director, run_seed)
	return step


## A cleared room: what lies there first, then a door.
func _leave(frame: int, player: Node3D, arena: Arena, director: RunDirector, run_seed: int) -> void:
	_set_action(&"punch", false)
	_set_action(&"dash", false)
	_set_action(&"drum_fire", false)
	_set_action(&"grab", false)
	var pickups: Array[Node3D] = []
	# §8б.13 the upgrades, §8б.7 the augments' containers (a tier's rewards it leaves).
	pickups.append_array(director.get_upgrade_pickups())
	pickups.append_array(director.get_augment_pickups())
	# One that the bot could not get near is left (a container over a pit).
	pickups = pickups.filter(func(pickup: Node3D) -> bool: return _stuck_times.get(pickup.get_instance_id(), 0) < PICKUP_TRIES)
	var step := TICK * Engine.time_scale
	# Rules §8ш.5 (task 21): a resident's event - up to him, E through his lines,
	# «Уйти» on his deals (the bot takes no deal); then the room as any.
	var who := director.resident()
	if who != null and not who.talked and _detour_left <= 0.0:
		if _leave_deals():
			_set_move(Vector3.ZERO)
			return
		var to_him := _flat(who.global_position - player.global_position)
		if _resident_talk() == null and to_him.length() > Resident.TALK_REACH - 0.4:
			if _stuck_on(who.get_instance_id(), to_him.length(), step):
				who.talked = true
				_stuck_notes.append("%d.%d: the resident out of reach, left" % [director.run.level, director.run.room])
				return
			_walk_to(player, arena, who.global_position)
			_set_action(&"interact", false)
		else:
			_set_move(Vector3.ZERO)
			_set_action(&"interact", frame % 12 < 3)
		return
	if _detour_left > 0.0:
		# Out of a corner it stood in: to a free point near, then the goal again.
		_detour_left -= step
		_walk_to(player, arena, _detour_to)
		_set_action(&"interact", false)
		return
	if not pickups.is_empty():
		_to_pickup(frame, player, arena, director, pickups[0])
		return
	# Rules §8к.5 (task 16): the shelter's door is shut - up to its point and E.
	var way_out := director.basement_exit()
	if way_out != null:
		var to_exit := _flat(way_out.exit_from() - player.global_position)
		if to_exit.length() > EXIT_NEAR:
			_set_action(&"interact", false)
			if _stuck_on(way_out.get_instance_id(), to_exit.length(), step):
				_stuck_notes.append("%d.%d: %s" % [director.run.level, director.run.room, _detour(player, arena, way_out.exit_from())])
				return
			_walk_to(player, arena, way_out.exit_from())
		else:
			_set_move(Vector3.ZERO)
			_set_action(&"interact", frame % 2 == 0)
		return
	_set_action(&"interact", false)
	var door := _pick_door(arena, run_seed)
	if door == null:
		_set_move(Vector3.ZERO)
		return
	if _stuck_on(door.get_instance_id(), _flat(door.global_position - player.global_position).length(), step):
		_stuck_notes.append("%d.%d: %s" % [director.run.level, director.run.room, _detour(player, arena, door.global_position)])
		return
	var inward := door.global_basis.z
	var from_door := _flat(player.global_position - door.global_position)
	var aside := absf(from_door.dot(door.global_basis.x))
	var out := from_door.dot(inward)
	if aside <= DOOR_LANE and out <= Door.DEPTH:
		# In the doorway: straight into the wall, one key, until the door takes the push.
		_aim(player, -inward)
		_set_move(-inward)
	else:
		_walk_to(player, arena, door.global_position + inward * DOOR_APPROACH)


## Up to what lies there and E; stuck on the way - a detour, PICKUP_TRIES times.
func _to_pickup(frame: int, player: Node3D, arena: Arena, director: RunDirector, pickup: Node3D) -> void:
	var away := _flat(pickup.global_position - player.global_position).length()
	if away <= PICKUP_DISTANCE:
		_set_move(Vector3.ZERO)
		_set_action(&"interact", frame % 2 == 0)
		return
	if not _stuck_on(pickup.get_instance_id(), away, TICK * Engine.time_scale):
		_walk_to(player, arena, pickup.global_position)
		_set_action(&"interact", false)
		return
	var times: int = _stuck_times.get(pickup.get_instance_id(), 0) + 1
	_stuck_times[pickup.get_instance_id()] = times
	var note := _detour(player, arena, pickup.global_position) if times < PICKUP_TRIES else "out of reach, left"
	_stuck_notes.append("%d.%d: %s at %s: %s" % [director.run.level, director.run.room, pickup.name, pickup.global_position.snappedf(0.1), note])


## Whether the bot stands stuck on its way to `goal` (an instance id) in a
## cleared room: no STUCK_GAIN nearer to it for STUCK_SEC. A new goal starts over.
func _stuck_on(goal: int, distance: float, step: float) -> bool:
	if goal != _stuck_goal:
		_stuck_goal = goal
		_stuck_best = distance
		_stuck_for = 0.0
		return false
	if distance < _stuck_best - STUCK_GAIN:
		_stuck_best = distance
		_stuck_for = 0.0
		return false
	_stuck_for += step
	if _stuck_for < STUCK_SEC:
		return false
	_stuck_for = 0.0
	_stuck_best = distance
	return true


## Out of a corner (the lead, step 7's flake): DETOUR_SEC to a free point of the
## nav DETOUR_RADIUS aside of the way to `goal` and a metre back, left and right in
## turn as the room's detours go.
func _detour(player: Node3D, arena: Arena, goal: Vector3) -> String:
	_detours += 1
	var here := _flat(player.global_position)
	var along := _flat(goal) - here
	along = along.normalized() if along.length() > 0.05 else Vector3.FORWARD
	var side := along.cross(Vector3.UP) * (1.0 if _detours % 2 == 1 else -1.0)
	var wanted := here + side * DETOUR_RADIUS * (1.0 + float((_detours - 1) / 2) * 0.5) - along
	var open: Vector2 = arena.nav.nearest_open(Vector2(wanted.x, wanted.z)) if arena.nav != null else Vector2(wanted.x, wanted.z)
	_detour_to = Vector3(open.x, 0.0, open.y)
	_detour_left = DETOUR_SEC
	return "stood %.0f s at %s on the way, a detour to %s" % [STUCK_SEC, _flat(player.global_position).snappedf(0.1), _detour_to.snappedf(0.1)]


## A new room: what was out of reach and the detours are forgotten.
func _forget_stuck() -> void:
	_stuck_times.clear()
	_stuck_goal = 0
	_stuck_for = 0.0
	_detour_left = 0.0
	_detours = 0


func _walk_to(player: Node3D, arena: Arena, goal: Vector3) -> void:
	var move := _next_step(player, arena, _route(arena, player.global_position, goal))
	if move == Vector3.ZERO:
		move = _flat(goal - player.global_position)
	_aim(player, move)
	_set_move(move)


## True when nothing of `world` stands between the bot and `target` at the height
## a punch is cast at: the punch and the grab do not reach through it. Standing
## within reach behind the corner of an obstacle and punching the wall held the
## grabbing bot in a room for minutes (the lab, 2·6 of the mirrored `block`: a
## support 1.6 m away round the corner of the middle block).
func _clear_line(player: Node3D, target: Node3D) -> bool:
	var from := Vector3(player.global_position.x, WeaponBase.ATTACK_HEIGHT, player.global_position.z)
	var to := Vector3(target.global_position.x, WeaponBase.ATTACK_HEIGHT, target.global_position.z)
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Which way to walk along a route: towards the farthest of its waypoints the bot
## can walk to in a straight line from where it stands; failing that, towards the
## first one that is not underfoot. A route starts at the middle of a grid cell,
## which may lie behind the bot: heading there first, then along the route found
## from the new spot, rocked the bot on the spot at the corner of a pillar
## (seed 32 played after 31, room 1.2). The straight line is checked with the
## body's radius, and when no waypoint passes, with LINE_RADIUS: the room grows an
## obstacle by a square, so a round body at its corner stands "inside" it.
func _next_step(player: Node3D, arena: Arena, path: PackedVector3Array) -> Vector3:
	for radius: float in [BODY_RADIUS, LINE_RADIUS]:
		var nav := arena.nav.with_radius(radius)
		for index in range(path.size() - 1, -1, -1):
			var step := _flat(path[index] - player.global_position)
			if step.length() > WAYPOINT_SKIP and nav.is_walkable_line(player.global_position, path[index]):
				return step
	for index in path.size():
		var step := _flat(path[index] - player.global_position)
		if step.length() > WAYPOINT_SKIP or index == path.size() - 1:
			return step
	return Vector3.ZERO


func _route(arena: Arena, from: Vector3, to: Vector3) -> PackedVector3Array:
	return arena.nav.with_radius(BODY_RADIUS).find_path(from, to)


func _aim(player: Node3D, direction: Vector3) -> void:
	var flat := _flat(direction)
	if flat.length() > 0.01 and player is Player:
		(player as Player).set_aim_override(flat.normalized())


func _set_move(direction: Vector3) -> void:
	var flat := Vector2(direction.x, direction.z)
	if flat.length() > 0.05:
		flat = flat.normalized()
	else:
		flat = Vector2.ZERO
	# A low threshold: a step that is mostly along one axis still leans to the
	# side it needs, so the bot slides off a corner and does not push into it.
	_set_action(&"move_left", flat.x < -AXIS_PRESS)
	_set_action(&"move_right", flat.x > AXIS_PRESS)
	_set_action(&"move_up", flat.y < -AXIS_PRESS)
	_set_action(&"move_down", flat.y > AXIS_PRESS)


func _set_action(action: StringName, pressed: bool) -> void:
	if pressed:
		if not Input.is_action_pressed(action):
			Input.action_press(action)
	elif Input.is_action_pressed(action):
		Input.action_release(action)


func _release_all() -> void:
	for action in MOVE_ACTIONS + PULSE_ACTIONS:
		if Input.is_action_pressed(action):
			Input.action_release(action)


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(_tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
