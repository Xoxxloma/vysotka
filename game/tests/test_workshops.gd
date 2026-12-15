## Rules §8с.5 with §8с.12 (task 21, idea 3): the machines of the workshops.
## The belt carries whoever stands on it along at t2/belt_speed (the hero, an
## enemy), the hero's dash over it is as over the floor, nobody in the air; the
## press strikes on its timer only - t2/press_damage to every enemy in its zone (the
## hero none: task 44, §2.17), not before t2/press_warn of its red outline, a brute's
## armour broken; an enemy thrown into the zone under the outline lies there
## till the blow. The generator: in every second fighting room of tier 2, off
## the room's things, ways in and spawn points; the room's hazards 2-4 in all;
## the belt no free point (RoomLayout.on_machine).
extends TestCase

const SOURCE := &"test_workshops"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")

var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _floor() -> Arena:
	_arena = Arena.new()
	add_node(_arena)
	_arena.build(Arena.default_layout())
	return _arena


func _player_at(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(at)
	return player


func _creep_at(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	add_node(creep)
	creep.global_position = at
	creep.set_physics_process(false)
	return creep


# --- the belt --------------------------------------------------------------------

func test_the_belt_carries_the_hero_and_an_enemy() -> bool:
	var arena := _floor()
	var belt := Conveyor.new().setup(Rect2(-4.0, -1.0, 8.0, 2.0), Vector2.RIGHT)
	arena.add_child(belt)
	var player := _player_at(Vector3(-3.0, 0.0, 0.0))
	var creep := _creep_at(Vector3(-3.0, 0.0, 0.6))
	await physics_frames(2)
	var hero_from := player.global_position.x
	var creep_from := creep.global_position.x
	await seconds(0.5)
	var speed := Tiers.tuned(&"t2/belt_speed")
	check_near(speed, 4.0, "§8с.12 4 m/s")
	check(player.global_position.x - hero_from > speed * 0.5 * 0.7, "§8с.5 the hero carried along: %.2f m" % (player.global_position.x - hero_from))
	check(creep.global_position.x - creep_from > speed * 0.5 * 0.7, "§8с.5 an enemy carried along: %.2f m" % (creep.global_position.x - creep_from))
	# Off the belt nothing moves.
	player.teleport(Vector3(0.0, 0.0, 3.0))
	await physics_frames(2)
	var off := player.global_position
	await seconds(0.3)
	check(player.global_position.distance_to(off) < 0.05, "off the belt: still")
	return true


func test_a_dash_over_the_belt_is_as_over_the_floor() -> bool:
	var arena := _floor()
	var belt := Conveyor.new().setup(Rect2(-4.0, -1.0, 8.0, 2.0), Vector2.RIGHT)
	arena.add_child(belt)
	var player := _player_at(Vector3(0.0, 0.0, 2.5))
	await physics_frames(2)
	# The same dash with no belt (a floor) and across the belt: the same way.
	var dashes: Array[Vector3] = []
	for on_belt: bool in [false, true]:
		belt.process_mode = Node.PROCESS_MODE_INHERIT if on_belt else Node.PROCESS_MODE_DISABLED
		player.teleport(Vector3(0.0, 0.0, 2.5))
		await physics_frames(2)
		var from := player.global_position
		Input.action_press(&"move_up")
		Input.action_press(&"dash")
		await physics_frames(2)
		Input.action_release(&"dash")
		while player.is_dashing():
			await physics_frames(1)
		Input.action_release(&"move_up")
		dashes.append(player.global_position - from)
	check(dashes[0].length() > 1.0, "control: a dash")
	check(absf(dashes[1].x - dashes[0].x) < 0.15, "§8с.5 the dash over the belt not carried aside: %s vs %s" % [dashes[1], dashes[0]])
	return true


# --- the press -------------------------------------------------------------------

func test_the_press_strikes_everyone_in_its_zone_after_its_outline() -> bool:
	var arena := _floor()
	var press := MachinePress.new().setup(Rect2(-1.0, -1.0, 2.0, 2.0), 0.0)
	arena.add_child(press)
	var player := _player_at(Vector3(0.3, 0.0, 0.2))
	var creep := _creep_at(Vector3(-0.4, 0.0, -0.3))
	var outside := _creep_at(Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	var hero_hp := player.health.hp
	var creep_hp := creep.health.hp
	var period := MachinePress.period()
	var warn := MachinePress.warn_sec()
	check_near(period, 4.0, "§8с.5 every 4 s")
	check_near(warn, 0.8, "§8с.5 0.8 s of outline")
	check_near(MachinePress.damage(), 40.0, "§8с.5 40")
	# Just before the outline: nothing yet.
	press.clock = period - warn - 0.1
	await physics_frames(2)
	check(not press.is_warning(), "no outline yet")
	check_eq(press.strikes, 0, "no blow before its time")
	await seconds(0.15)
	check(press.is_warning(), "§8с.5 the outline lit 0.8 s before")
	check_eq(press.strikes, 0, "§8с.12 not before 0.8 s of outline")
	await seconds(warn)
	check_eq(press.strikes, 1, "the blow on its timer")
	check_near(hero_hp - player.health.hp, 0.0, "§2.17 (task 44: «убрать урон от окружения по ГГ») the hero in the zone not hurt", 0.01)
	# A creep (30) dies of it and is gone.
	check(not is_instance_valid(creep) or creep.health.is_dead() or creep.health.hp < creep_hp, "§8с.5 the enemy in the zone too")
	check_near(outside.health.hp, outside.health.max_hp, "outside the zone nobody")
	return true


func test_the_press_damage_is_not_tier_two_scaled() -> bool:
	Tiers.apply_numbers(2)
	check_near(MachinePress.damage(), 40.0, "§8с.12 40 whatever t2/enemy_dmg")
	Tiers.clear_numbers()
	return true


func test_an_enemy_thrown_in_under_the_outline_lies_till_the_blow() -> bool:
	var arena := _floor()
	var press := MachinePress.new().setup(Rect2(-1.0, -1.0, 2.0, 2.0), 0.0)
	arena.add_child(press)
	var creep := CREEP_SCENE.instantiate() as Enemy
	add_node(creep)
	creep.global_position = Vector3(3.5, 0.0, 0.0)
	await physics_frames(2)
	press.clock = MachinePress.period() - MachinePress.warn_sec() + 0.05
	# Knocked into the zone under the outline - by the strong strike (§8яа.8а).
	creep.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.LEFT, 14.0, Strike.TAG))
	for frame in 30:
		await physics_frames(1)
		if press.covers(creep.global_position) and creep.is_stunned():
			break
	check(press.covers(creep.global_position), "control: in the zone")
	check(creep.is_stunned(), "§8с.12 it lies there")
	var max_hp := creep.health.max_hp
	while press.strikes == 0:
		await physics_frames(1)
	check(not is_instance_valid(creep) or creep.health.is_dead() or creep.health.hp < max_hp, "§8с.12 the blow finds it")
	return true


# --- the generator -------------------------------------------------------------

func test_the_odd_fighting_rooms_of_tier_two_have_machines() -> bool:
	var with := 0
	var rooms := 0
	var pairs := 0
	var seconds := 0
	for template: StringName in [&"t2_shop_hall", &"t2_pillar_hall_v2", &"t2_kitchen_v2", &"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor", &"t2_corridor_t", &"t2_corridor_l", &"t2_gallery_v2"]:
		for ordinal in [1, 2, 3, 4, 5]:
			var layout := RoomTemplates.make(template, false, null, hash([template, ordinal]))
			var laid := Workshops.lay(layout, ordinal, hash([template, ordinal, &"m"]))
			var machines := layout.belts.size() + layout.presses.size()
			if ordinal % 2 == 0:
				check_eq(machines, 0, "§8с.13 %s #%d: an even room has none" % [template, ordinal])
				continue
			rooms += 1
			if ordinal == 1:
				check_eq(layout.belts.size(), 1, "§8с.13 %s: room 1 a belt" % template)
			if ordinal == 3:
				seconds += 1
				if laid.get("pair", false):
					pairs += 1
			if machines > 0:
				with += 1
			check(machines <= 2, "1-2 machines")
			var hazards := layout.panels.size() + layout.pipes.size() + layout.barrels.size() + layout.hatches.size() + layout.drops.size() + machines
			check(hazards <= roundi(EnvTargets.tuned(&"env/count_max")), "%s: 2-4 hazards in all, %d" % [template, hazards])
			for belt: Dictionary in layout.belts:
				var rect: Rect2 = belt["rect"]
				check(not rect.has_point(layout.player_spawn), "the hero's way in off the belt")
				for point in layout.entry_points:
					check(not rect.grow(1.0).has_point(point), "§8с.12 no enemy's way in on it")
				for point in layout.enemy_spawns:
					check(not rect.has_point(point), "no spawn point on it")
				check(layout.on_machine(rect.get_center()), "§8с.12 no free point")
				var length := rect.size.x if absf((belt["along"] as Vector2).x) > 0.5 else rect.size.y
				check(length >= 6.0 and length <= 10.0, "§8с.5 6-10 m long: %.1f" % length)
			if laid.get("pair", false):
				var plate := Workshops.press_on_belt(layout.belts[0])
				check_eq(layout.presses[0], plate, "§8с.13 the pair's plate on the belt's end")
				var belt: Dictionary = layout.belts[0]
				var rect: Rect2 = belt["rect"]
				var along: Vector2 = belt["along"]
				var end := rect.get_center() + along * ((rect.size.x if absf(along.x) > 0.5 else rect.size.y) * 0.5)
				check(plate.get_center().distance_to(end) < 0.01, "§8с.13 centred on the end: a metre over the belt, a metre past it")
	check(with * 10 >= rooms * 8, "§8с.13 a machine in (nearly) every odd room: %d of %d" % [with, rooms])
	check(pairs * 3 >= seconds * 2, "§8с.13 the second machine room a pair where it has the room: %d of %d" % [pairs, seconds])
	# The sure pair handed on: a room with no room for it, the next one lays it.
	var handed := 0
	for template: StringName in [&"t2_shop_hall", &"t2_pillar_hall_v2", &"t2_kitchen_v2", &"t2_vent_box", &"t2_gallery_v2"]:
		var layout := RoomTemplates.make(template, false, null, hash([template, 5]))
		if Workshops.lay(layout, 5, hash([template, 5, &"m"]), true).get("pair", false):
			handed += 1
	check(handed >= 4, "§8с.13 the pair due in a later machine room: %d of 5" % handed)
	return true


## §8с.13 (the critic: 30 of 30 missed): what the belt carries to its end stops
## in the middle of the pair's plate - the blow finds it.
func test_the_belt_brings_a_body_under_the_pairs_press() -> bool:
	var arena := _floor()
	var belt := {"rect": Rect2(-4.0, -0.875, 6.0, 1.75), "along": Vector2.RIGHT}
	arena.add_child(Conveyor.new().setup(belt["rect"], belt["along"]))
	var plate := Workshops.press_on_belt(belt)
	var press := MachinePress.new().setup(plate, 0.0)
	arena.add_child(press)
	var creep := _creep_at(Vector3(-3.0, 0.0, 0.0))
	await physics_frames(2)
	press.clock = 0.0
	await seconds(2.5)
	check(press.covers(creep.global_position), "§8с.13 the body on the plate: %s" % creep.global_position)
	return true


## §8с.13: a shove of 16 m/s from a metre off the plate (the PKM's) - the press
## holds the body, its slide stopped: it lies on the plate till the blow.
func test_a_shove_into_the_press_stays_on_the_plate() -> bool:
	var arena := _floor()
	var press := MachinePress.new().setup(Rect2(-1.0, -1.0, 2.0, 2.0), 0.0)
	arena.add_child(press)
	var creep := CREEP_SCENE.instantiate() as Enemy
	add_node(creep)
	creep.global_position = Vector3(-2.0 - creep.body_radius, 0.0, 0.0)
	await physics_frames(2)
	press.clock = MachinePress.period() - MachinePress.warn_sec() + 0.05
	creep.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 16.0, Strike.TAG))
	for frame in 120:
		await physics_frames(1)
		if press.strikes > 0:
			break
	check(press.strikes > 0, "control: the blow")
	check(not is_instance_valid(creep) or creep.health.is_dead() or press.covers(creep.global_position), "§8с.13 still on the plate at the blow, not carried across")
	return true
