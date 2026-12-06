## Acceptance, rules 8s.5 with the critic's 8s.12 (task 21, idea 3, D-060; game-developer's
## slice B f58f8b4): the workshops' machines in the rooms of tier 2, as the game lays them.
## Belt: whoever stands on it rides along at t2/belt_speed 4 m/s - the hero, an enemy; it
##   hurts nobody; the dash over it as over the floor; things never on it (no free point for
##   upgrades, an elite's container, an enemy's way in).
## Press: on its own timer only - a blow every t2/press_period 4 s, t2/press_damage 40 to
##   everyone in its 2 x 2 m zone, the hero and the enemies alike, not scaled by
##   t2/enemy_dmg; lit t2/press_warn 0.8 s before (red outline: test_qa_colors); a brute's
##   armour broken by it.
## The rooms: a belt or a press in every second fighting room of tier 2; a press with a belt
##   over the belt's last 2 m.
## The code by name: Conveyor (group conveyors: rect, along, direction()), MachinePress (group
## machine_presses: rect, clock, strikes, is_warning(), covers()), RoomLayout belts / presses.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name MachinePress"
const KNOBS := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
	# No defence of psychosis on the hero: the press's 40 as it lands.
	&"psychosis/bonus_max": 0.0,
	# The drum's loop as the game comes (its brutes armoured, §8в.13), not the old drum.
	&"drum/preset": 7.0,
}
## §8г.13: the dash 3.5 m (0.2 s at 17.5 m/s).
const DASH := 3.5
const BELT_SPEED := 4.0
const PERIOD := 4.0
const WARN := 0.8
const PRESS_DAMAGE := 40.0
## 8s.12: a press paired with a belt covers its last 2 m.
const PAIR_COVER := 2.0
const FIGHTS: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]


func _fresh_meta() -> void:
	MetaStore.path = qa_meta_path("workshops21")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_story_return()
	MetaStore.reach_tier(2)


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _machines(group: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(group):
		if node is Node3D and main.is_ancestor_of(node) and not node.is_queued_for_deletion():
			out.append(node)
	return out


func _a_door() -> StringName:
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
		if door_of(kind) != null:
			return kind
	return &""


## Up the stairs (E at the way up) to tier 2's room 1.
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1


## Tier 2 walked from its room 1 till a room with `group`'s machine (its fight stopped:
## no enemy); seeds tried in turn. True when one is reached.
func _to_a_room_with(group: StringName, first_seed: int) -> bool:
	for attempt in 6:
		await start_main(first_seed + attempt, KNOBS)
		no_hit_stop()
		await physics_frames(5)
		if not await _up_the_stairs():
			await finish()
			continue
		for room in 6:
			await physics_frames(3)
			if not _machines(group).is_empty():
				await stage()
				return true
			await clear_room(120.0)
			await physics_frames(5)
			var kind := _a_door()
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	return false


func _flat(point: Vector3) -> Vector2:
	var local := arena.to_local(point)
	return Vector2(local.x, local.z)


## The belt's middle in the world, at floor height.
func _middle_of(belt: Node3D) -> Vector3:
	var rect: Rect2 = belt.get(&"rect")
	return arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))


## 5: the belt carries the hero standing on it at 4 m/s along its way; it does not hurt.
func test_the_belt_carries_the_hero_and_an_enemy() -> bool:
	if not awaits_text(MARK, "rules 8s.5: the workshops' machines"):
		return true
	_fresh_meta()
	check(await _to_a_room_with(Conveyor.GROUP, 21501), "control: a room of tier 2 with a belt")
	var belts := _machines(Conveyor.GROUP)
	if belts.is_empty():
		await _done()
		return true
	var belt := belts[0]
	var way: Vector3 = belt.call(&"direction")
	var length := float(belt.call(&"length"))
	# Upstream of its middle, a third of its length to ride.
	var start := _middle_of(belt) - way * length * 0.3
	place_player(start)
	await physics_frames(2)
	var hp := player.health.hp
	var from := player.global_position
	await game_seconds(0.5)
	var moved := player.global_position - from
	check_near(moved.dot(way) / 0.5, BELT_SPEED, "§8с.12 the belt carries the hero at 4 m/s along it: %.2f m/s" % (moved.dot(way) / 0.5), 0.3)
	check(absf(moved.dot(way.cross(Vector3.UP))) <= 0.15, "§8с.5 along it, not aside: %.2f m" % moved.dot(way.cross(Vector3.UP)))
	check_eq(player.health.hp, hp, "§8с.5 the belt hurts nobody")
	# An enemy standing on it (no target: it stands) rides as well.
	place_player(_middle_of(belt) + way.cross(Vector3.UP) * 4.0)
	var creep := spawn(&"creep", start)
	await physics_frames(5)
	var creep_from := creep.global_position
	var creep_hp := (creep.get_node(^"Health") as Health).hp
	await game_seconds(0.5)
	if is_instance_valid(creep):
		var rode := creep.global_position - creep_from
		check_near(rode.dot(way) / 0.5, BELT_SPEED, "§8с.5 the belt carries an enemy at 4 m/s: %.2f m/s" % (rode.dot(way) / 0.5), 0.4)
		check_eq((creep.get_node(^"Health") as Health).hp, creep_hp, "§8с.5 the belt hurts no enemy")
	await _done()
	return true


## 5: the dash over the belt as over the floor - against its way and along it, the dash's own
## 3.5 m (§8г.13), the belt not carrying him while he dashes.
func test_the_dash_over_the_belt_as_over_the_floor() -> bool:
	if not awaits_text(MARK, "rules 8s.5: the dash over the belt"):
		return true
	_fresh_meta()
	check(await _to_a_room_with(Conveyor.GROUP, 21511), "control: a room of tier 2 with a belt")
	var belts := _machines(Conveyor.GROUP)
	if belts.is_empty():
		await _done()
		return true
	var belt := belts[0]
	var way: Vector3 = belt.call(&"direction")
	var length := float(belt.call(&"length"))
	# Against its way from near its end, along it from near its start: the whole dash on it.
	var against := await _dash_from(_middle_of(belt) + way * (length * 0.5 - 0.6), -way)
	var along := await _dash_from(_middle_of(belt) - way * (length * 0.5 - 0.6), way)
	check(against > 0.0 and along > 0.0, "control: both dashes ran: %.2f, %.2f m" % [against, along])
	check_near(against, DASH, "§8с.5 the dash against the belt as on the floor: %.2f m" % against, 0.4)
	check_near(along, DASH, "§8с.5 the dash along the belt as on the floor: %.2f m" % along, 0.4)
	await _done()
	return true


## A dash from `at` toward `toward` (the move key held, the dash pressed): how far it went
## from its first frame to its last, along `toward`; -1 when no dash came.
func _dash_from(at: Vector3, toward: Vector3) -> float:
	place_player(at)
	aim(toward)
	await game_seconds(1.0)
	place_player(at)
	await physics_frames(1)
	var from := player.global_position
	var action := move_action(toward)
	hold(action)
	Input.action_press(&"dash")
	var steps := 0
	while not player.is_dashing() and steps < 20:
		await physics_frames(1)
		steps += 1
	Input.action_release(&"dash")
	if not player.is_dashing():
		release(action)
		return -1.0
	while player.is_dashing() and steps < 80:
		await physics_frames(1)
		steps += 1
	var went := (player.global_position - from).dot(toward)
	release(action)
	await physics_frames(10)
	return went


## 5 with 12: the press on its own timer - a blow every 4 s, lit 0.8 s before each; 40 to
## the hero and an enemy in its zone, not x1.2; none outside it; a brute's armour broken.
func test_the_press_strikes_on_its_timer_everyone_in_its_zone() -> bool:
	if not awaits_text(MARK, "rules 8s.5: the press"):
		return true
	_fresh_meta()
	check(await _to_a_room_with(MachinePress.GROUP, 21521), "control: a room of tier 2 with a press")
	var presses := _machines(MachinePress.GROUP)
	if presses.is_empty():
		await _done()
		return true
	var press := presses[0]
	var rect: Rect2 = press.get(&"rect")
	var middle := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	# The hero and a brute in its zone, a creep outside it.
	place_player(middle + Vector3(-0.5, 0.0, 0.0))
	player.set_casing(0)
	var brute := spawn(&"brute", middle + Vector3(0.5, 0.0, 0.3))
	var outside := spawn(&"creep", middle + Vector3(rect.size.x * 0.5 + 2.5, 0.0, 0.0))
	await physics_frames(3)
	var blows: Array[float] = []
	var lit_from: Array[float] = []
	var hero_hits: Array[float] = []
	var was_lit := false
	var strikes := int(press.get(&"strikes"))
	var hero_hp := player.health.hp
	var outside_hp := (outside.get_node(^"Health") as Health).hp
	var armor: Node = brute.call(&"armor") if brute.has_method(&"armor") else null
	var armoured := armor != null and bool(armor.call(&"is_intact"))
	var until := clock.now + PERIOD * 2.0 + 0.5
	while clock.now < until:
		await physics_frames(1)
		var lit := bool(press.call(&"is_warning"))
		if lit and not was_lit:
			lit_from.append(clock.now)
		was_lit = lit
		if int(press.get(&"strikes")) > strikes:
			strikes = int(press.get(&"strikes"))
			blows.append(clock.now)
			hero_hits.append(hero_hp - player.health.hp)
			hero_hp = player.health.hp
			# The hero stays in the zone (he would be pushed out by the blow's knock).
			place_player(middle + Vector3(-0.5, 0.0, 0.0))
	check(blows.size() >= 2, "control: two blows in 8.5 s: %s" % [blows])
	if blows.size() >= 2:
		check_near(blows[1] - blows[0], PERIOD, "§8с.5 a blow every t2/press_period 4 s: %.2f s" % (blows[1] - blows[0]), 2.0 * TICK)
	for i in blows.size():
		var lit_at := -1.0
		for t: float in lit_from:
			if t <= blows[i] + 0.0001:
				lit_at = t
		check(lit_at >= 0.0 and absf((blows[i] - lit_at) - WARN) <= 2.0 * TICK, "§8с.5 lit t2/press_warn 0.8 s before blow %d: %.2f s" % [i + 1, blows[i] - lit_at if lit_at >= 0.0 else -1.0])
	for i in hero_hits.size():
		check_near(hero_hits[i], PRESS_DAMAGE, "§8с.5, §8с.12 blow %d: 40 to the hero in its zone, not x1.2" % (i + 1), 0.5)
	if is_instance_valid(outside):
		check_eq((outside.get_node(^"Health") as Health).hp, outside_hp, "§8с.5 none to an enemy outside its zone")
	check(not is_instance_valid(brute) or (brute.get_node(^"Health") as Health).hp < (brute.get_node(^"Health") as Health).max_hp, "§8с.5 the press hits the enemies in its zone too")
	check(armoured, "control: the brute's armour intact before the blow")
	if armoured and is_instance_valid(armor):
		check(not bool(armor.call(&"is_intact")), "§8с.12 the press breaks the brute's armour")
	await _done()
	return true


## 12: the press strikes only by its timer - an enemy knocked into its zone by the hero's
## fists (1 s after a blow, its outline dark) does not bring the next blow on: it comes 4 s
## after the last.
func test_an_enemy_knocked_into_its_zone_does_not_bring_the_blow() -> bool:
	if not awaits_text(MARK, "rules 8s.12: the press by its timer"):
		return true
	_fresh_meta()
	check(await _to_a_room_with(MachinePress.GROUP, 21531), "control: a room of tier 2 with a press")
	var presses := _machines(MachinePress.GROUP)
	if presses.is_empty():
		await _done()
		return true
	var press := presses[0]
	var rect: Rect2 = press.get(&"rect")
	var middle := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	# The way in: from the side of the zone with more free floor (east or west).
	var way := Vector3.LEFT if rect.get_center().x > 0.0 else Vector3.RIGHT
	var edge := middle - way * (rect.size.x * 0.5)
	place_player(edge - way * 2.2)
	var strikes := int(press.get(&"strikes"))
	var until := clock.now + PERIOD + 0.5
	while int(press.get(&"strikes")) == strikes and clock.now < until:
		await physics_frames(1)
	var blow_0 := clock.now
	strikes = int(press.get(&"strikes"))
	await game_seconds(0.5)
	# A creep at its edge, outside (tough: the fists knock, not kill); the hero's fists knock it in.
	knob(&"creep/hp", 5000.0)
	var creep := spawn(&"creep", edge - way * 0.7)
	place_player(edge - way * 1.6)
	aim(way)
	var knocked_in := false
	for punch in 6:
		await tap(&"punch")
		await game_seconds(0.25)
		if not is_instance_valid(creep) or bool(press.call(&"covers", creep.global_position)):
			knocked_in = is_instance_valid(creep)
			break
	check(knocked_in, "control: the creep knocked into the zone, the outline dark: %.2f s after the blow" % (clock.now - blow_0))
	check(not bool(press.call(&"is_warning")) or not knocked_in, "control: knocked in before the outline lit")
	until = blow_0 + PERIOD + 0.5
	while int(press.get(&"strikes")) == strikes and clock.now < until:
		await physics_frames(1)
	check_near(clock.now - blow_0, PERIOD, "§8с.12 an enemy knocked into its zone does not bring the blow on: the next %.2f s after the last" % (clock.now - blow_0), 2.0 * TICK)
	await _done()
	return true


## 12: no thing lies on a machine - a module dropped by an enemy killed on the belt lies off
## it; an upgrade aimed at the belt's middle lies off it.
func test_nothing_lies_on_a_machine() -> bool:
	if not awaits_text(MARK, "rules 8s.12: no free point on a machine"):
		return true
	_fresh_meta()
	var knobs := {&"loot/module_chance": 1.0}
	check(await _to_a_room_with(Conveyor.GROUP, 21551), "control: a room of tier 2 with a belt")
	var belts := _machines(Conveyor.GROUP)
	if belts.is_empty():
		await _done()
		return true
	for key: StringName in knobs:
		knob(key, knobs[key])
	var belt := belts[0]
	var rect: Rect2 = belt.get(&"rect")
	var on_belt := _middle_of(belt)
	place_player(on_belt + (belt.call(&"direction") as Vector3).cross(Vector3.UP) * 3.0)
	var before := (director.call(&"get_pickups") as Array).size()
	# An elite: its drop (a module, §8а) where it dies.
	var creep := spawn(&"creep", on_belt, false, true)
	await physics_frames(2)
	kill(creep)
	await physics_frames(10)
	var pickups: Array = director.call(&"get_pickups")
	check(pickups.size() > before, "control: a module dropped (loot/module_chance 1): %d" % pickups.size())
	for i in range(before, pickups.size()):
		var at := _flat((pickups[i] as Node3D).global_position)
		check(not rect.grow(0.1).has_point(at), "§8с.12 a module dropped on the belt lies off it: %s, belt %s" % [at, rect])
	var spot: Vector2 = director.call(&"upgrade_spot", rect.get_center())
	check(not rect.grow(0.1).has_point(spot), "§8с.12 an upgrade aimed at the belt's middle lies off it: %s, belt %s" % [spot, rect])
	await _done()
	return true


## 12: the rooms of tier 2 - a belt or a press in every second fighting room; a press with a
## belt over the belt's last 2 m (the sure pair from the second room with machines on, where it
## fits, before the Brigade - 8s.13 as amended); no enemy comes in on a machine.
func test_the_machines_in_every_second_fighting_room() -> bool:
	if not awaits_text(MARK, "rules 8s.12: every second fighting room"):
		return true
	_fresh_meta()
	var with_machines: Array[bool] = []
	var pairs := 0
	var on_machine: Array[String] = []
	for run_seed: int in [21541, 21542]:
		await start_main(run_seed, KNOBS)
		no_hit_stop()
		await physics_frames(5)
		check(await _up_the_stairs(), "control: tier 2's room 1 (seed %d)" % run_seed)
		check(not _machines(Conveyor.GROUP).is_empty(), "§8с.13 seed %d: room 1 of tier 2 has a belt" % run_seed)
		var pattern: Array[bool] = []
		var machine_rooms: Array[bool] = []
		for room in 9:
			await physics_frames(3)
			var type := StringName(director.room_info().get("type", &""))
			var belts := _machines(Conveyor.GROUP)
			var presses := _machines(MachinePress.GROUP)
			if FIGHTS.has(type):
				pattern.append(not belts.is_empty() or not presses.is_empty())
			var paired := false
			for press in presses:
				for belt in belts:
					var b: Rect2 = belt.get(&"rect")
					var p: Rect2 = press.get(&"rect")
					if b.intersects(p):
						pairs += 1
						paired = true
						var along: Vector2 = belt.get(&"along")
						var end := b.get_center() + along * float(belt.call(&"length")) * 0.5
						# §8с.13 (the critic's play-review): the plate centred on the belt's end - 1 m
						# over the belt, 1 m past it.
						check(p.get_center().distance_to(end) <= 0.15, "§8с.13 seed %d room %d: the press's plate centred on the belt's end: plate %s, the end %s" % [run_seed, int(director.run.room), p.get_center(), end])
			if FIGHTS.has(type) and (not belts.is_empty() or not presses.is_empty()):
				machine_rooms.append(paired)
			# The enemies coming in: none on a machine.
			if director.state == RunDirector.State.FIGHT:
				var until := clock.now + 150.0
				while director.state == RunDirector.State.FIGHT and clock.now < until:
					for enemy in waves.get_enemies():
						if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
							var at := _flat(enemy.global_position)
							for machine in belts + presses:
								if (machine.get(&"rect") as Rect2).has_point(at) and on_machine.size() < 5:
									on_machine.append("seed %d room %d at %s" % [run_seed, int(director.run.room), at])
							kill(enemy)
					await physics_frames(1)
			await physics_frames(5)
			if int(director.state) == int(RunDirector.State.VICTORY):
				break
			var kind := _a_door()
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
		var alternate := not pattern.is_empty() and pattern[0]
		for i in range(1, pattern.size()):
			alternate = alternate and pattern[i] != pattern[i - 1]
		check(pattern.size() >= 4 and alternate, "§8с.12, §8с.13 seed %d: machines in the odd fighting rooms (1, 3, 5): %s" % [run_seed, pattern])
		# §8с.13 as the lead amended it (6 Dec, task 24's first stretch): the sure pair in the first
		# room with machines from the second on where it fits - and there before the Brigade.
		check(machine_rooms.size() >= 2 and machine_rooms.slice(1).has(true), "§8с.13 seed %d: the sure pair in a room with machines from the second on, before the Brigade: %s" % [run_seed, machine_rooms])
		with_machines.append_array(pattern)
	check(on_machine.is_empty(), "§8с.12 no enemy comes in on a machine: %s" % [on_machine])
	print("NOTE §8с.12 belt-and-press pairs seen: %d" % pairs)
	await _done()
	return true
