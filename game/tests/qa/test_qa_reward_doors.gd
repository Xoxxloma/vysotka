## Acceptance, rules §8б.13а: a cleared room's doors wait for its upgrades, containers and trophy - and no reward ever
## locks the hero in. He plays as a player does: walks on the move keys, E, a card, the door pushed into. Rewards that
## fell into a pit, a wall, a thing or past the room in every room of the four tiers; the room of every boss; the runs
## begun by F1 on the stairs; «Сверхурочные», «Приём по записи», «Капиталка»; a card with nothing left to give; a life
## spent as the room clears.
extends "res://tests/qa/qa_base.gd"

const OVERTIME := preload("res://run/decrees/overtime.gd")
const RUN_SEED := 1323
## The hero takes a find within this (rules §8б.7, §8.9), m.
const REACH := 1.5
## The longest a player needs for what lies in a cleared room and its door, s.
const LEAVE_SEC := 60.0
const STANDING := {&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"boss/intro": 0.0, &"story/intro": 0.0}
## Where the hostile drops are tried: a grid over the room and a metre past its walls, m.
const DROP_STEP := 2.0
const PAST_WALLS := 1.0
## A way in a little wider than a brute's body, m.
const GAP := 1.6

## The walk: his body with a little over, the least of it that passes a thing's square corner, a point underfoot, m.
const BODY := 0.42
const AT_A_CORNER := 0.25
const UNDERFOOT := 0.2

var _opened: int = 0
## A door that stood open while a reward the hero could walk to lay (what lay).
var _early: PackedStringArray = []


func cleanup() -> void:
	tree.paused = false
	if MetaStore.path != "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
		MetaStore.path = ""
	super()


func _start(knobs: Dictionary = {}) -> void:
	MetaStore.path = qa_meta_path("reward_doors")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.reach_tier(4)
	await start_main(RUN_SEED, STANDING.merged(knobs, true))
	no_hit_stop()
	_opened = 0
	_early.clear()
	director.doors_opened.connect(func(_kinds: Array[StringName]) -> void: _on_opened())


func _on_opened() -> void:
	_opened += 1
	for find in _finds():
		_early.append("%s at %s" % [find.name, find.position])


func _finds() -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.append_array(director.get_upgrade_pickups())
	out.append_array(director.get_augment_pickups())
	return out


func _held() -> bool:
	return arena.get_doors().any(func(door: Door) -> bool: return door.is_held())


# --- a player's hands ------------------------------------------------------------------

## One tick of the walk to `goal` on the move keys by the room's floor.
func _step_to(goal: Vector3) -> void:
	var to := _next_leg(arena.to_local(goal))
	var dir := Vector2(to.x, to.z).normalized()
	_press(&"move_left", dir.x < -0.3)
	_press(&"move_right", dir.x > 0.3)
	_press(&"move_up", dir.y < -0.3)
	_press(&"move_down", dir.y > 0.3)
	aim(to)


## From where he stands to the farthest point of the way he can walk to straight, his body at a thing's corner too.
func _next_leg(goal: Vector3) -> Vector3:
	var here := arena.to_local(player.global_position)
	var way := arena.nav.with_radius(BODY).find_path(here, goal)
	for radius: float in [BODY, AT_A_CORNER]:
		var nav := arena.nav.with_radius(radius)
		for index in range(way.size() - 1, -1, -1):
			var leg := flat(way[index] - here)
			if leg.length() > UNDERFOOT and nav.is_walkable_line(here, way[index]):
				return leg
	return flat((way[0] if not way.is_empty() else goal) - here)


func _press(action: StringName, down: bool) -> void:
	if down and not Input.is_action_pressed(action):
		hold(action)
	elif not down and Input.is_action_pressed(action):
		release(action)


## Up to `goal` till `near` m off it: true there, false after `limit` s.
func _walk(goal: Vector3, near: float, limit: float = 20.0) -> bool:
	var left := limit
	var number := [director.run.level, director.run.room]
	while left > 0.0 and [director.run.level, director.run.room] == number:
		if flat_distance(player.global_position, goal) <= near:
			release_all()
			return true
		_step_to(goal)
		var was := clock.now
		await physics_frames(1)
		left -= maxf(wait_step(was), TICK * 0.1)
	release_all()
	return false


## E by `find`, its choice answered on the screen: a container «В ЛОМ», a card or a trophy the first.
func _take(find: Node3D) -> bool:
	await tap(&"interact")
	await frames(3)
	var cards := overlay.screen(&"cards") as CardChoiceScreen
	if director.state == RunDirector.State.CHOOSE:
		var container := find as AugmentPickup
		var answered := cards.choose_extra() if container != null and not container.trophy else cards.choose(0)
		check(answered, "control: the choice answered")
		await frames(3)
	return not is_instance_valid(find) or find.is_queued_for_deletion()


## What a player does in a cleared room: every reward he can get to, then the door. "" once he is out of the room, else
## why not.
func _leave() -> String:
	var from := clock.now
	var past_him: Array[Node3D] = []
	while clock.now - from < LEAVE_SEC:
		var finds := _finds().filter(func(lying: Node3D) -> bool: return not past_him.has(lying))
		if finds.is_empty():
			break
		var find: Node3D = finds[0]
		if not await _walk(find.global_position, REACH - 0.4) or not await _take(find):
			past_him.append(find)
	if await _out_by_the_door():
		return ""
	return "%d out of his reach and no door lets him go: %s" % [past_him.size(), _where()]


func _out_by_the_door() -> bool:
	var number := [director.run.level, director.run.room]
	if arena.get_doors().is_empty():
		return false
	var door := arena.get_doors()[0]
	if not open_doors().is_empty():
		door = open_doors()[0]
	await _walk(door.get_entry_point() + door.global_basis.z * 0.6, 0.5)
	await physics_frames(5)
	if director.basement_exit() != null:
		await _walk(director.basement_exit().exit_from(), 0.5)
		await tap(&"interact")
	else:
		hold(move_action(-door.global_basis.z))
		await seconds(1.5)
		release_all()
	await room_built()
	return [director.run.level, director.run.room] != number


func _where() -> String:
	var doors := arena.get_doors().map(func(door: Door) -> String:
		return "%s %s at %s" % [door.kind, "open" if door.is_open() else ("held" if door.is_held() else "shut"), door.global_position.snappedf(0.1)])
	return "%s, the hero at %s, %s; doors %s" % [arena.layout.id, player.global_position.snappedf(0.1), RunDirector.State.find_key(director.state), doors]


func _fight_room(room: int = 0) -> void:
	if room > 0:
		director.start_room(room)
		await room_built()
	check_eq(director.state, RunDirector.State.FIGHT, "control: a fight in %s" % room_label())


# --- where a reward falls -----------------------------------------------------------------

func _all_templates() -> Array[StringName]:
	var out: Array[StringName] = [RoomTemplates.TIER_BOSS, RoomTemplates.STAIRWAY, OPEN_ROOM]
	for tier in range(1, 5):
		for path: StringName in Tiers.def(tier).pools:
			for id in RoomTemplates.tier_pool(path, tier):
				if not out.has(id):
					out.append(id)
	return out


## True when nothing of the world stands in the hero's body on the way `points` from `from`.
func _body_passes(from: Vector3, points: PackedVector3Array) -> bool:
	var shape := CylinderShape3D.new()
	shape.radius = Hero.BODY_RADIUS - 0.08
	shape.height = 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var here := from
	for point in points:
		query.transform = Transform3D(Basis.IDENTITY, arena.to_global(Vector3(here.x, 0.9, here.z)))
		query.motion = arena.global_basis * flat(point - here)
		if space.cast_motion(query)[0] < 0.999:
			return false
		here = point
	return true


## The elite fell anywhere - over a pit, in a wall, behind a thing, past the room's walls: its container lies where the
## hero walks to it, by the room's floor and by its bodies, in every room of the tiers.
func test_a_container_fallen_anywhere_lies_in_his_way_in_every_room() -> bool:
	await _start()
	await stage()
	var fallen := add_node(Node3D.new()) as Node3D
	var tried := 0
	var bad: PackedStringArray = []
	for id in _all_templates():
		for mirrored: bool in ([false, true] if RoomTemplates.can_mirror(id) else [false]):
			arena.build(RoomTemplates.make(id, mirrored))
			place_player(arena.get_player_spawn())
			await physics_frames(2)
			var here := arena.to_local(player.global_position)
			var half := arena.layout.size * 0.5 + Vector2.ONE * PAST_WALLS
			var seen: Dictionary[Vector2i, bool] = {}
			var x := -half.x
			while x <= half.x:
				var z := -half.y
				while z <= half.y:
					fallen.global_position = arena.to_global(Vector3(x, 0.0, z))
					director.services.rewards.elite_drop(fallen, null)
					var container := director.get_augment_pickups()[0]
					var at := container.position
					tried += 1
					var cell := Vector2i((Vector2(at.x, at.z) * 4.0).round())
					if not seen.has(cell):
						seen[cell] = true
						var way := arena.nav.find_path(here, at)
						if way.is_empty() or flat_distance(way[-1], at) > REACH or not _body_passes(here, way):
							bad.append("%s%s (%.1f, %.1f) -> %s" % [id, " mirrored" if mirrored else "", x, z, at.snappedf(0.1)])
					director.services.rewards.drop_augments()
					z += DROP_STEP
				x += DROP_STEP
	print("  containers dropped: ", tried, " bad: ", bad.size())
	check(tried > 1000, "control: %d drops" % tried)
	check(bad.is_empty(), "§8б.13а every container within his walk: %d of %d not: %s" % [bad.size(), tried, "; ".join(bad.slice(0, 12))])
	await finish()
	return true


## Wherever a boss falls in his room, the trophy's spot (the rewards' own: free floor the camera sees, off the doors'
## signs) is one the hero walks to.
func test_a_trophys_spot_is_in_his_way_wherever_the_boss_falls() -> bool:
	await _start()
	await stage()
	var bad: PackedStringArray = []
	var tried := 0
	for boss in TierDef.bosses():
		if boss.trophies.is_empty():
			continue
		var id := boss.arena
		arena.build(RoomTemplates.make(id))
		place_player(arena.get_player_spawn())
		await physics_frames(2)
		var here := arena.to_local(player.global_position)
		var signs: Array[Rect2] = []
		signs.assign(arena.get_doors().map(func(door: Door) -> Rect2: return door.sign_floor()))
		var half := arena.layout.size * 0.5
		for x in range(-floori(half.x), ceili(half.x) + 1):
			for z in range(-floori(half.y), ceili(half.y) + 1):
				var at := director.services.rewards.upgrade_spot(Vector2(x, z), signs)
				var spot := Vector3(at.x, 0.0, at.y)
				var way := arena.nav.find_path(here, spot)
				tried += 1
				if way.is_empty() or flat_distance(way[-1], spot) > REACH or not _body_passes(here, way):
					bad.append("%s (%d, %d) -> %s" % [id, x, z, spot.snappedf(0.1)])
	print("  trophies' spots: ", tried, " bad: ", bad.size())
	check(tried > 1000, "control: %d spots" % tried)
	check(bad.is_empty(), "§8щ.1, §8б.13а every trophy within his walk: %d of %d not: %s" % [bad.size(), tried, "; ".join(bad.slice(0, 12))])
	await finish()
	return true


## The real thing by hand: an elite of the fight killed over the room's shaft, the room cleared - he takes what lies and
## goes out; the scrap and an easter's things on the floor (get_rewards) hold no door.
func test_an_elite_down_over_a_pit_never_locks_him_in() -> bool:
	for id: StringName in [&"open", &"gallery", &"block"]:
		await _start()
		await _fight_room()
		await stage()
		arena.build(RoomTemplates.make(id))
		place_player(arena.get_player_spawn())
		await physics_frames(2)
		var layout := arena.layout
		var pits: Array[Rect2] = layout.drops.duplicate()
		if layout.has_shaft():
			pits.append(layout.shaft)
		check(not pits.is_empty() or not layout.obstacles.is_empty(), "control: a pit or a thing in %s" % id)
		var into := (pits[0] if not pits.is_empty() else layout.obstacles[0]).get_center()
		var elite := spawn(&"creep", arena.to_global(Vector3(into.x, 0.0, into.y)), false, true)
		kill(elite)
		await physics_frames(2)
		director.end_room()
		await physics_frames(2)
		check_eq(director.state, RunDirector.State.CLEARED, "control: %s cleared" % id)
		check(director.get_augment_pickups().size() >= 1, "control: the elite's container in %s" % id)
		check(_held() and open_doors().is_empty(), "§8б.13а %s: shut with it lying" % id)
		var why := await _leave()
		check(why == "", "§8б.13а out of the room: %s" % why)
		check(_early.is_empty(), "§8б.13а no door before the last answer: %s" % [_early])
		await finish()
	return true


## The rooms as a run lays them - their assemblies, machines, kits, a tier's own things - at the moment each is cleared:
## what lies there and an elite's container fallen anywhere is within his walk, by his own body.
func test_every_room_of_a_run_lets_him_to_its_rewards() -> bool:
	var bad: PackedStringArray = []
	var rooms := 0
	var tried := 0
	for tier in range(1, 5):
		await _start({&"run/start_tier": float(tier)})
		var fallen := add_node(Node3D.new()) as Node3D
		for room in range(1, director.ctx.plan.size() + 1):
			if not Tiers.FIGHTING.has(director.ctx.plan.type_of(room)):
				continue
			director.start_room(room)
			await room_built()
			await stage()
			director.end_room()
			await physics_frames(2)
			rooms += 1
			var here := arena.to_local(player.global_position)
			var half := arena.layout.size * 0.5
			var x := -half.x
			while x <= half.x:
				var z := -half.y
				while z <= half.y:
					fallen.global_position = arena.to_global(Vector3(x, 0.0, z))
					director.services.rewards.elite_drop(fallen, null)
					z += DROP_STEP * 1.5
				x += DROP_STEP * 1.5
			for find in _finds():
				tried += 1
				var way := arena.nav.find_path(here, find.position)
				if way.is_empty() or flat_distance(way[-1], find.position) > REACH or not _body_passes(here, way):
					bad.append("%s %s: %s" % [room_label(), arena.layout.id, find.position.snappedf(0.1)])
			director.services.rewards.drop_augments()
			director.services.rewards.drop_upgrades()
		await finish()
	print("  rooms of the runs: ", rooms, ", rewards ", tried, ", bad ", bad.size())
	check(rooms >= 20, "control: %d rooms" % rooms)
	check(bad.is_empty(), "§8б.13а every reward within his walk: %d of %d not: %s" % [bad.size(), tried, "; ".join(bad.slice(0, 12))])
	return true


# --- what the room's grid does not see ----------------------------------------------------

## Room 1's fight over a room with a closed pocket whose only way in is GAP wide, a container in it. The gap.
func _pocket() -> Vector3:
	await _start()
	await _fight_room()
	await stage()
	var layout := RoomTemplates.make(OPEN_ROOM)
	layout.obstacles.clear()
	layout.shaft = Rect2()
	var walls: Array[Rect2] = [Rect2(3.0, -3.5, 6.5, 0.5), Rect2(3.0, 3.0, 6.5, 0.5), Rect2(9.0, -3.5, 0.5, 7.0),
		Rect2(3.0, -3.5, 0.5, 3.5 - GAP * 0.5), Rect2(3.0, GAP * 0.5, 0.5, 3.5 - GAP * 0.5)]
	layout.obstacles.assign(walls)
	arena.build(layout)
	place_player(arena.to_global(Vector3(-4.0, 0.0, 3.0)))
	await physics_frames(2)
	director.services.rewards.elite_drop(_at_spot(arena.to_global(Vector3(7.0, 0.0, 0.0))), null)
	var gap := arena.to_global(Vector3(3.25, 0.0, 0.0))
	return gap


## A thing with a body and no word of it in the room's layout, `at` of the room.
func _unknown_thing(at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 2.0, GAP)
	collision.shape = box
	body.add_child(collision)
	arena.room_node().add_child(body)
	body.global_position = arena.to_global(at + Vector3.UP)
	await physics_frames(2)


## Such a thing in the only gap: he cannot get to the container, he comes up to the door.
func test_a_container_behind_a_thing_the_grid_does_not_see() -> bool:
	var gap := await _pocket()
	director.end_room()
	await _unknown_thing(arena.to_local(gap))
	check(_held(), "control: held from the clear")
	var why := await _leave()
	check(why == "", "§8б.13а a container shut off by a thing never locks him in: %s" % why)
	await finish()
	return true


## The same thing past the gap, two metres free on both its sides: the container can be walked to, the door he comes up
## to stays shut till he has gone round and answered it.
func test_a_container_behind_a_thing_to_go_round() -> bool:
	await _pocket()
	director.end_room()
	await _unknown_thing(Vector3(5.2, 0.0, 0.0))
	var spot := arena.to_global(Vector3(7.0, 0.0, 0.0))
	for find in _finds():
		if flat_distance(find.global_position, spot) > REACH:
			check(await _walk(find.global_position, REACH - 0.4) and await _take(find), "control: the room's other find")
	check_eq(_finds().size(), 1, "control: the container alone is left")
	var door := arena.get_doors()[0]
	check(await _walk(door.get_entry_point() + door.global_basis.z * 0.6, 0.5), "control: up to the door")
	await seconds(1.0)
	check(_held() and open_doors().is_empty(), "§8б.13а a container he can go round to keeps the door shut")
	for at: Vector3 in [Vector3(4.2, 0.0, 0.0), Vector3(4.4, 0.0, 1.9), Vector3(6.2, 0.0, 1.9)]:
		check(await _walk(arena.to_global(at), 0.3), "round the thing: the hero at %s" % player.global_position.snappedf(0.1))
	check(await _walk(spot, REACH - 0.4) and await _take(_finds()[0]), "the container answered")
	check(not open_doors().is_empty(), "§8б.13а answered, the door opens")
	for at: Vector3 in [Vector3(4.4, 0.0, 1.9), Vector3(4.2, 0.0, 0.0)]:
		await _walk(arena.to_global(at), 0.3)
	var why := await _leave()
	check(why == "", "§8б.13а and he leaves: %s" % why)
	await finish()
	return true


## The last enemy, a brute, falls in the gap: his body lies there, he walks over it to the container and leaves.
func test_a_container_behind_a_dead_body() -> bool:
	var gap := await _pocket()
	var brute := spawn(&"brute", gap)
	await physics_frames(3)
	kill(brute)
	director.end_room()
	await physics_frames(3)
	var lying := director.get_augment_pickups()[0]
	check(flat_distance(lying.global_position, arena.to_global(Vector3(7.0, 0.0, 0.0))) < 0.5, "control: in the pocket")
	check(await _walk(lying.global_position, REACH - 0.4), "to it over the body: the hero at %s" % player.global_position.snappedf(0.1))
	var why := await _leave()
	check(why == "", "§8б.13а out past a dead body: %s" % why)
	check(_early.is_empty(), "§8б.13а no door before the last answer: %s" % [_early])
	await finish()
	return true


# --- what the run brings ------------------------------------------------------------------

## A whole tier walked by hand, no answers given by the harness: each room's rewards, each door.
func test_a_tier_by_hand() -> bool:
	await _start({&"player/damage_scale": 50.0})
	var steps := 0
	var held_rooms := 0
	while director.run.level == 1 and steps < 14 and director.state != RunDirector.State.DEAD:
		steps += 1
		if director.state == RunDirector.State.FIGHT:
			await past_the_entrance(0.2)
			await clear_room(120.0)
			await _wait_trophy()
		if director.resident() != null:
			director.resident().talked = true
		await physics_frames(3)
		held_rooms += 1 if _held() else 0
		var where := "%s %s" % [room_label(), director.room_type()]
		var why := await _leave()
		check(why == "", "§8б.13а %s: %s" % [where, why])
		if why != "":
			break
	check(director.run.level == 2, "the tier walked through: at %s after %d rooms" % [room_label(), steps])
	check(held_rooms >= 3, "control: doors that waited: %d" % held_rooms)
	check(_early.is_empty(), "§8б.13а no door before the last answer: %s" % [_early])
	await finish()
	return true


func _wait_trophy() -> void:
	if director.room_type() != Tiers.BOSS:
		return
	var from := clock.now
	while director.trophy_pickup() == null and clock.now - from < 15.0:
		await physics_frames(1)


func _boss_down() -> void:
	var from := clock.now
	while director.state == RunDirector.State.FIGHT and clock.now - from < 60.0:
		for enemy in waves.get_enemies():
			kill(enemy)
		await game_seconds(0.25)


## Every boss: from the fall his door is shut till his trophy is answered, wherever he fell; then it lets the hero go.
func test_every_bosss_trophy_holds_and_lets_go() -> bool:
	for tier in range(1, 5):
		await _start({&"run/start_tier": float(tier), &"run/start_at_boss": 1.0})
		await past_the_entrance()
		check_eq(director.room_type(), Tiers.BOSS, "control: tier %d's boss" % tier)
		await game_seconds(1.0)
		await _boss_down()
		check_eq(director.state, RunDirector.State.CLEARED, "control: tier %d's boss down" % tier)
		await physics_frames(2)
		check(open_doors().is_empty(), "§8б.13а tier %d: shut from the fall" % tier)
		await _wait_trophy()
		check(director.trophy_pickup() != null, "control: tier %d's trophy lies" % tier)
		check(open_doors().is_empty(), "§8б.13а tier %d: shut with the trophy lying" % tier)
		var why := await _leave()
		check(why == "", "§8б.13а tier %d's boss: %s" % [tier, why])
		check(_early.is_empty(), "§8б.13а tier %d: no door before the trophy's answer: %s" % [tier, _early])
		await finish()
	return true


## F1's starts: the stairs before tiers 2-4 - his card holds the way up, answered it lets him go on.
func test_the_starts_of_f1_let_him_go() -> bool:
	for tier in range(2, 5):
		await _start({&"run/start_tier": float(tier), &"run/start_draws": 2.0, &"run/start_augments": 1.0})
		check(director.on_stairs(), "control: tier %d's stairs" % tier)
		check_eq(director.get_upgrade_pickups().size(), 1, "control: the stairs' card")
		check(director.basement_exit() == null, "§8б.13а the way up waits for the card")
		var why := await _leave()
		check(why == "", "§8б.13а tier %d's stairs: %s" % [tier, why])
		check(not director.on_stairs(), "control: up the stairs")
		await finish()
	return true


# --- the decrees ----------------------------------------------------------------------------

func _tier_3_room(decree: StringName) -> Decree:
	await _start({&"run/start_tier": 3.0})
	director.start_room(1)
	await room_built()
	check_eq(director.state, RunDirector.State.FIGHT, "control: tier 3's first fight")
	return director.services.decrees.start_decree(decree)


## «Сверхурочные» taken with the rewards lying: the doors shut through the second fight, then wait for the old and the
## new ones, then open.
func test_overtime_with_the_rewards_lying() -> bool:
	var decree := await _tier_3_room(&"overtime") as OVERTIME
	check(decree != null, "control: «Сверхурочные» on")
	await clear_room(120.0)
	await physics_frames(3)
	var first := _finds().size()
	check(first > 0 and _held(), "§8б.13а cleared: %d lie, the doors wait" % first)
	check(await _walk(decree.spot(), 1.5), "control: at the board's spot")
	await tap(&"interact")
	await physics_frames(3)
	if director.state == RunDirector.State.CHOOSE:
		(overlay.screen(&"cards") as CardChoiceScreen).choose_extra()
		await frames(3)
		await tap(&"interact")
		await physics_frames(3)
	check_eq(director.state, RunDirector.State.FIGHT, "§8яэ.7 E at the board: the waves again")
	check(open_doors().is_empty() and not _held(), "shut as a fight's: nobody held for a reward in it")
	var door := arena.get_doors()[0]
	place_player(door.get_entry_point() + door.global_basis.z * 0.3)
	await physics_frames(10)
	check(open_doors().is_empty(), "come up to in the fight: shut")
	await clear_room(120.0)
	await physics_frames(3)
	check(_held() and _finds().size() >= first, "§8б.13а cleared again: the old and the new lie, the doors wait: %d" % _finds().size())
	var why := await _leave()
	check(why == "", "§8б.13а out of the overtime's room: %s" % why)
	check(_early.is_empty(), "§8б.13а no door before the last answer: %s" % [_early])
	await finish()
	return true


## «Приём по записи» lets its room go itself: the rewards hold the doors as after any fight.
func test_the_appointments_room_waits_too() -> bool:
	knob(&"decree/appointment_sec", 4.0)
	var decree := await _tier_3_room(&"appointment")
	check(decree != null, "control: «Приём по записи» on")
	var from := clock.now
	while director.state == RunDirector.State.FIGHT and clock.now - from < 30.0:
		if clock.now - from > 6.0:
			for enemy in waves.get_enemies():
				kill(enemy)
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.CLEARED, "control: let go")
	await physics_frames(3)
	check(not _finds().is_empty() and _held(), "§8б.13а its rewards lie, the doors wait")
	var why := await _leave()
	check(why == "", "§8б.13а out of the reception's room: %s" % why)
	await finish()
	return true


## «Капиталка»: a container on the floor that falls after it - a pit by the clear. He is let out all the same.
func test_the_floor_fallen_under_a_container() -> bool:
	await _start()
	await _fight_room()
	await stage()
	await open_room()
	var spot := open_spot_near(Vector3.ZERO, 1.2)
	director.services.rewards.elite_drop(_at_spot(spot), null)
	check_eq(director.get_augment_pickups().size(), 1, "control: a container lies in the fight")
	var at := arena.to_local(spot)
	var layout := RoomTemplates.make(OPEN_ROOM)
	layout.drops.append(Rect2(at.x - 2.5, at.z - 2.5, 5.0, 5.0))
	arena.build(layout)
	place_player(arena.get_player_spawn())
	await physics_frames(2)
	director.end_room()
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.CLEARED, "control: cleared")
	var why := await _leave()
	check(why == "", "§8б.13а the container over the fallen floor: %s" % why)
	check_eq(director.run.room, 2, "control: in the next room")
	await finish()
	return true


func _at_spot(at: Vector3) -> Node3D:
	var node := add_node(Node3D.new()) as Node3D
	node.global_position = at
	return node


## §8ы.5: the game shut in a cleared room with its reward lying - a run is not gone on with: the next start is the
## shelter's, and nothing of that room holds the new run's doors.
func test_the_game_shut_with_a_reward_lying() -> bool:
	await _start()
	await clear_room()
	await physics_frames(3)
	check(_held(), "control: held as the game is shut")
	check(not MetaStore.run_in_progress().is_empty(), "control: the run's mark")
	await reload(RUN_SEED + 1)
	check(director.in_basement() and _finds().is_empty() and not _held(), "§8ы.5 the shelter, nothing lies, nothing holds")
	await out_of_basement()
	_early.clear()
	await clear_room()
	await physics_frames(3)
	check(_held(), "§8б.13а the new run's own reward holds its door")
	var why := await _leave()
	check(why == "", "§8б.13а out of the new run's room 1: %s" % why)
	await finish()
	return true


# --- nothing to give, a life spent --------------------------------------------------------------

## The drum holds all it can and nothing goes up: E at the container answers it.
func test_a_container_with_nothing_to_give() -> bool:
	await _start()
	await clear_room()
	await physics_frames(3)
	check(_held(), "control: held by the container")
	var chamber := AugmentDraw.chamber_of(drum.drum)
	for id in ModuleDb.own_passives(chamber):
		for index in drum.drum.chamber_count():
			if drum.can_install(index, id) and drum.drum.module_at(index) == Drum.EMPTY:
				drum.install(index, id)
				break
		for _level in 5:
			drum.drum.raise_level(id, 5)
	var why := await _leave()
	check(why == "", "§8б.13а out with the drum full: %s" % why)
	await finish()
	return true


## «Вторая попытка»: the last enemy dies while the hero is getting up - the room cleared, he takes what lies and leaves.
func test_a_life_spent_as_the_room_clears() -> bool:
	await _start({&"player/max_hp": 120.0})
	player.revive.give(1, func() -> float: return 0.25)
	player.health.invulnerable = false
	var hit := HitInfo.make(player.health.hp + 1000.0, HitInfo.KIND_CONTACT, null, Vector3.FORWARD, 0.0)
	hit.true_damage = true
	player.health.apply_hit(hit)
	check(player.revive.is_playing() and not player.health.is_dead(), "control: he gets up")
	var from := clock.now
	while director.state == RunDirector.State.FIGHT and clock.now - from < 40.0:
		for enemy in waves.get_enemies():
			if (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)
	await game_seconds(3.0)
	check_eq(director.state, RunDirector.State.CLEARED, "control: cleared")
	check(player.has_control(), "control: up again")
	check(not _finds().is_empty() and _held(), "§8б.13а the reward lies, the doors wait")
	var why := await _leave()
	check(why == "", "§8б.13а out after the second wind: %s" % why)
	await finish()
	return true
