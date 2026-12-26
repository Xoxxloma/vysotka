## The way out through a door: the hero runs into the open doorway without a stop, the door stays open till the full
## dark, he is out of sight past the wall as it comes; nothing hurts him in it. A door that lets nobody through leaves
## him in the room; a pushed hero, an enemy and a shot never leave by it.
extends "res://tests/qa/qa_base.gd"

const PLAYER_SCENE := preload("res://player/player.tscn")
const TICKS := 120
## No enemy of the room strikes the hero before the door: its rule is the walk, not the fight.
const CALM := {&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0}

var _entered: Array[StringName] = []


## A room alone, its first door open; the hero `from` (aside, off the wall) in the door's frame.
func _at_door(id: StringName, from: Vector2) -> Door:
	release_all()
	_entered = []
	# One room and one hero at a time: a door asks the hero of the tree.
	if is_instance_valid(player):
		player.free()
	if is_instance_valid(arena):
		arena.free()
	arena = Arena.new()
	arena.layout = RoomTemplates.make(id)
	add_node(arena)
	var door := arena.get_doors()[0]
	door.entered.connect(func(kind: StringName) -> void: _entered.append(kind))
	player = PLAYER_SCENE.instantiate() as Player
	player.position = door.to_global(Vector3(from.x, 0.0, from.y))
	add_node(player)
	door.open(Door.KIND_NEXT, "ДАЛЬШЕ")
	await physics_frames(3)
	return door


func _into(door: Door) -> StringName:
	return move_action(-door.global_basis.z)


## The run's room 1 cleared, the hero 2 m off its open door, the key held; every tick till the next room is built:
## x - how far off the wall, y - his speed into it, z - 1 with the door open.
func _out_of_room_1(dash: bool) -> Array[Vector3]:
	_entered = []
	await start_main(12101, CALM)
	no_hit_stop()
	await clear_room(60.0)
	await physics_frames(5)
	var door := door_of(next_door())
	check(door != null, "control: a door open after room 1")
	var seen: Array[Vector3] = []
	if door == null:
		return seen
	var into := -door.global_basis.z
	place_player(door.global_position - into * (Door.DEPTH + 1.6))
	door.entered.connect(func(kind: StringName) -> void: _entered.append(kind))
	hold(move_action(into))
	await physics_frames(8)
	if dash:
		check(player.dash_toward(into), "control: the dash starts")
	for i in TICKS:
		await physics_frames(1)
		if not is_instance_valid(door) or door.is_queued_for_deletion():
			break
		seen.append(Vector3(door.to_local(player.global_position).z, player.velocity.dot(into), 1.0 if door.is_open() else 0.0))
		if not _entered.is_empty():
			player.health.apply_hit(HitInfo.make(5.0, HitInfo.KIND_AREA))
	release_all()
	return seen


func _check_the_way_out(dash: bool) -> void:
	var seen := await _out_of_room_1(dash)
	var least := INF
	var shut := 0
	for tick in seen:
		# From the doorway's edge till he is past the wall's face: his run up and his end in the passage are his own.
		if tick.x > 0.0 and tick.x < Door.DEPTH + Hero.BODY_RADIUS:
			least = minf(least, tick.y)
		shut += 0 if tick.z > 0.0 else 1
	check(seen.size() > 5 and seen.size() < TICKS, "the next room built: %d ticks" % seen.size())
	if not seen.is_empty():
		check(seen[-1].x < 0.0, "past the wall's face before the dark is full: %.2f m off it" % seen[-1].x)
	check(least >= Tuning.f(&"player/speed", 7.0) * 0.95, "never slower than his run: %.2f m/s" % least)
	check_eq(shut, 0, "the door open every tick till the next room")
	check_eq(_entered.size(), 1, "entered once")
	await room_built()
	check_eq(director.run.room, 2, "one room on")
	check_near(player.health.hp, player.health.max_hp, "nothing hurt him on the way out")
	check(player.collision_layer != 0 and not player.is_launching() and not player.way_out.is_on(), "in the next room his body is his own again")
	var at := player.global_position
	hold(&"move_left")
	await physics_frames(20)
	release_all()
	check(player.global_position.distance_to(at) > 0.5, "and he walks where he is told")
	await finish()


func test_he_runs_out_without_a_stop_the_door_open_till_the_dark() -> bool:
	await _check_the_way_out(false)
	return true


## Was red on 025b9587: a dash took his body off the area's layer and the door never took him.
func test_a_dash_goes_out_the_same() -> bool:
	await _check_the_way_out(true)
	return true


## A faster run (cards, purchases) reaches the wall sooner than PUSH_SEC: through all the same.
func test_a_faster_run_does_not_stop_at_the_wall_either() -> bool:
	Tuning.add_modifier(&"test_door_way_out", &"player/speed", Tuning.Op.MUL, 1.6)
	var door := await _at_door(&"open", Vector2(0.0, 4.0))
	hold(_into(door))
	for i in TICKS:
		await physics_frames(1)
		if not _entered.is_empty():
			break
	check_eq(_entered.size(), 1, "the door took him")
	check(player.velocity.length() > Tuning.f(&"player/speed", 7.0) * 0.95, "at his full run: %.2f m/s" % player.velocity.length())
	release_all()
	Tuning.remove_modifiers(&"test_door_way_out")
	return true


## The decision first: refused, he stays before the wall, the door open; the push over, the next one asks again.
func test_a_door_that_lets_nobody_through_leaves_him_in_the_room() -> bool:
	var door := await _at_door(&"open", Vector2(0.0, 3.0))
	door.entered.connect(func(_kind: StringName) -> void: door.refuse())
	hold(_into(door))
	await seconds(1.0)
	check_eq(_entered.size(), 1, "one push asks once, however long it is held")
	check(door.is_open(), "the door open yet")
	check(not player.way_out.is_on() and door.to_local(player.global_position).z >= Hero.BODY_RADIUS - 0.05, "he is in the room: %.2f m off the wall" % door.to_local(player.global_position).z)
	release_all()
	await physics_frames(3)
	hold(_into(door))
	await seconds(0.4)
	release_all()
	check_eq(_entered.size(), 2, "pushed into again, it asks again")
	# Nobody let him go: still in the room.
	check(door.to_local(player.global_position).z >= Hero.BODY_RADIUS - 0.05, "taken and not let go, he stays")
	return true


## Flung at the open door with no key toward it he hits the wall as anywhere, dashing past it is no way out either.
func test_a_push_of_another_s_is_no_way_out() -> bool:
	var door := await _at_door(&"open", Vector2(0.0, 2.0))
	player.apply_knockback(-door.global_basis.z * 25.0)
	await seconds(0.6)
	check_eq(_entered.size(), 0, "a blow does not send him out")
	check(door.to_local(player.global_position).z >= Hero.BODY_RADIUS - 0.05, "the wall holds him")
	player.teleport(door.to_global(Vector3(-2.5, 0.0, 0.6)))
	hold(move_action(door.global_basis.x))
	await physics_frames(2)
	player.dash_toward(door.global_basis.x)
	await seconds(0.4)
	release_all()
	check_eq(_entered.size(), 0, "a dash along the wall past the doorway is no way out")
	return true


## Every tick out: through the opening, not through the wall by it. `deep` - how far past the wall's face at most.
func _seen_out(id: StringName, aside: float, deep: float) -> void:
	var door := await _at_door(id, Vector2(aside, 2.0))
	door.entered.connect(func(_kind: StringName) -> void: door.see_out())
	hold(_into(door))
	var clipped := 0
	var least := INF
	for i in 60:
		await physics_frames(1)
		var at := door.to_local(player.global_position)
		least = minf(least, at.z)
		if at.z < Hero.BODY_RADIUS - 0.05 and absf(at.x) + Hero.BODY_RADIUS > door.opening * 0.5 + 0.01:
			clipped += 1
	release_all()
	check_eq(_entered.size(), 1, "%s: the door took him from %.1f m aside" % [id, aside])
	check(least < 0.0, "%s: he went in: %.2f" % [id, least])
	check(least >= -deep, "%s: no farther than %.1f m past the wall's face: %.2f" % [id, deep, least])
	check_eq(clipped, 0, "%s: never through the wall beside the opening" % id)
	check(door.is_open(), "%s: the door open behind him" % id)


func test_he_goes_through_the_opening_not_the_wall_by_it() -> bool:
	for aside: float in [0.0, 1.1, -1.4]:
		await _seen_out(&"open", aside, Door.WAY_THROUGH + 0.01)
	return true


## A doorway not cut through its wall (a duct's grate, a resident's door): he is gone behind its dark, inside the wall,
## never out of its far side.
func test_with_no_opening_cut_he_stops_inside_the_wall() -> bool:
	for id: StringName in [&"vent_ducts", &"event_queue"]:
		await _seen_out(id, 0.0, Arena.WALL_THICKNESS - Hero.BODY_RADIUS)
	return true


## The hero leaving opens no hole: an enemy flung at the doorway and a shot stop at the wall.
func test_the_wall_holds_everyone_else_while_he_leaves() -> bool:
	var door := await _at_door(&"open", Vector2(0.0, 1.8))
	door.entered.connect(func(_kind: StringName) -> void: door.see_out())
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(null, null)
	creep.position = door.to_global(Vector3(0.0, 0.0, 3.2))
	add_node(creep)
	hold(_into(door))
	var nearest := INF
	for i in 60:
		await physics_frames(1)
		if not _entered.is_empty() and i % 5 == 0 and is_instance_valid(creep):
			creep.apply_knockback(-door.global_basis.z * 20.0)
		if is_instance_valid(creep):
			nearest = minf(nearest, door.to_local(creep.global_position).z)
	release_all()
	check(player.way_out.is_on() and door.to_local(player.global_position).z < 0.0, "control: the hero is out")
	check(nearest < 1.5, "control: the creep flew to the doorway: %.2f" % nearest)
	check(nearest > 0.0, "the creep stops at the wall: %.2f" % nearest)
	var shot := PhysicsRayQueryParameters3D.create(door.to_global(Vector3(0.0, 1.0, 2.0)), door.to_global(Vector3(0.0, 1.0, -2.0)), Layers.WORLD)
	check(not arena.get_world_3d().direct_space_state.intersect_ray(shot).is_empty(), "a shot meets the wall in the doorway")
	return true


## A dash begun before the door opened (the class's pit, the last enemy down) does not carry him out by itself.
func test_a_dash_begun_before_the_door_opened_stays_in_the_room() -> bool:
	var door := await _at_door(&"open", Vector2(0.0, 3.4))
	door.close()
	await physics_frames(2)
	hold(_into(door))
	await physics_frames(1)
	check(player.dash_toward(-door.global_basis.z), "control: the dash starts")
	await physics_frames(3)
	door.open(Door.KIND_NEXT, "ДАЛЬШЕ")
	while player.is_dashing():
		await physics_frames(1)
	check_eq(_entered.size(), 0, "the dash ends in the room")
	await seconds(0.3)
	release_all()
	check_eq(_entered.size(), 1, "pushing on, he leaves as by any push")
	return true
