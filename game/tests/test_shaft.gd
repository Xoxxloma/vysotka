## The open lift shaft (rules, section 2.12-2.14).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
## A 20 x 20 m room with the shaft in the middle of its far wall: x -1.5..1.5, z -10..-7.
const SHAFT := Rect2(-1.5, -10.0, 3.0, 3.0)

var _arena: Arena
## Instance ids: the bodies are freed by the time they are compared.
var _fell: Array[int] = []
var _deaths: Array[HitInfo] = []


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	return OLD_PRESETS


func _begin() -> void:
	Tuning.remove_modifiers(&"test")
	var layout := RoomLayout.new()
	layout.id = &"shaft_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.shaft = SHAFT
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_fell = []
	_deaths = []
	Events.enemy_fell.connect(_on_fell)
	Events.enemy_died.connect(_on_died)


func _end() -> void:
	Events.enemy_fell.disconnect(_on_fell)
	Events.enemy_died.disconnect(_on_died)
	for action: StringName in [&"move_up", &"dash", &"grab"]:
		Input.action_release(action)


func _on_fell(enemy: Node3D, _at: Vector3) -> void:
	_fell.append(enemy.get_instance_id())


func _on_died(_enemy: Node3D, hit: HitInfo) -> void:
	_deaths.append(hit)


func _enemy(scene: PackedScene, at: Vector3, target: Node3D = null, nav: RoomNav = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, nav)
	enemy.position = at
	add_node(enemy)
	return enemy


func _player(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = at
	add_node(player)
	player.set_aim_override(Vector3.FORWARD)
	return player


func test_arena_knows_where_the_shaft_is() -> bool:
	_begin()
	check(_arena.shaft_at(Vector3(0.0, 0.0, -8.5)), "the middle of the shaft")
	check(_arena.shaft_at(Vector3(1.4, 0.0, -7.1)), "just inside its corner")
	check(not _arena.shaft_at(Vector3(1.6, 0.0, -8.5)), "just beside it")
	check(not _arena.shaft_at(Vector3(0.0, 0.0, -6.9)), "just in front of it")
	check(not _arena.shaft_at(Vector3(0.0, 0.0, 0.0)), "the middle of the room")
	check_eq(_arena.get_shaft(), SHAFT, "get_shaft() gives the rectangle")
	check(_arena.is_in_group(&"arena"), "enemies find the room by its group")
	var plain := Arena.new()
	add_node(plain)
	check(not plain.shaft_at(Vector3.ZERO), "a room without a shaft has none anywhere")
	check(not plain.get_shaft().has_area(), "and no rectangle")
	_end()
	return true


func test_shaft_is_built_on_the_rail_layer() -> bool:
	_begin()
	await physics_frames(2)
	var space := tree.root.get_world_3d().direct_space_state
	var across := PhysicsRayQueryParameters3D.create(Vector3(-5.0, 1.0, -8.5), Vector3(5.0, 1.0, -8.5), Layers.RAIL)
	var hit := space.intersect_ray(across)
	check(not hit.is_empty(), "a body on the rail layer stands where the shaft is")
	if not hit.is_empty():
		check_near((hit["position"] as Vector3).x, -1.5, "its edge is the edge of the shaft", 0.01)
	var as_wall := PhysicsRayQueryParameters3D.create(Vector3(-5.0, 1.0, -8.5), Vector3(5.0, 1.0, -8.5), Layers.WORLD)
	check(space.intersect_ray(as_wall).is_empty(), "it is not a wall: a thrown body is not stopped by it")
	var shaft := _arena.get_node_or_null(^"Geometry/Shaft")
	check(shaft != null and shaft.get_node_or_null(^"Pit") != null and shaft.get_node_or_null(^"Rail") != null, "the pit and its edge are drawn")
	_end()
	return true


func test_routes_and_free_floor_go_round_the_shaft() -> bool:
	_begin()
	check(not _arena.layout.is_free(Vector2(0.0, -8.5), 0.4), "the shaft is not free floor")
	check(not _arena.layout.is_free(Vector2(1.7, -8.5), 0.4), "nor is the floor a body would overhang it from")
	check(_arena.layout.is_free(Vector2(2.2, -8.5), 0.4), "beside it the floor is free")
	var from := Vector3(-6.0, 0.0, -8.5)
	var to := Vector3(6.0, 0.0, -8.5)
	check(not _arena.nav.is_walkable_line(from, to), "the straight line across the shaft is not walkable")
	var path := _arena.nav.find_path(from, to)
	check(not path.is_empty(), "there is a route round it")
	var previous := from
	for point in path:
		for step in 21:
			var sample := previous.lerp(point, float(step) / 20.0)
			if _arena.shaft_at(sample):
				failures.append("the route crosses the shaft at %s" % sample)
		previous = point
	check(true, "the route was walked")
	_end()
	return true


func test_player_cannot_enter_the_shaft() -> bool:
	_begin()
	var player := _player(Vector3(0.0, 0.0, -4.0))
	await physics_frames(3)
	Input.action_press(&"move_up")
	await seconds(0.8)
	check(not _arena.shaft_at(player.global_position), "walking: the edge holds the player, at z = %.2f" % player.global_position.z)
	Input.action_press(&"dash")
	await seconds(0.4)
	Input.action_release(&"dash")
	check(not _arena.shaft_at(player.global_position), "in a dash it holds too")
	Input.action_release(&"move_up")
	player.launch(Vector3.FORWARD, 7.0, 0.27)
	await seconds(0.4)
	check(not _arena.shaft_at(player.global_position), "and in the flight of the ram")
	check(player.global_position.z > -7.0 and player.global_position.z < -6.0, "the player stands at the edge, z = %.2f" % player.global_position.z)
	check(not player.health.is_dead(), "alive")
	_end()
	return true


func test_walking_enemy_is_held_by_the_edge() -> bool:
	_begin()
	# The target stands behind the shaft and the creep has no route grid: it walks straight at it.
	var bait := Node3D.new()
	bait.position = Vector3(0.0, 0.0, -9.5)
	add_node(bait)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.0), bait)
	for i in 120:
		await physics_frames(1)
		if _arena.shaft_at(creep.global_position):
			failures.append("the walking creep got over the shaft at %s" % creep.global_position)
			break
	check(not creep.health.is_dead(), "it is alive")
	check(creep.global_position.z < -6.0, "control: it did walk up to the edge, z = %.2f" % creep.global_position.z)
	check_eq(_fell.size(), 0, "nobody fell")
	_end()
	return true


func test_thrown_enemy_falls_when_its_flight_crosses_the_shaft() -> bool:
	_begin()
	var player := _player(Vector3(0.0, 0.0, -3.0))
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.5))
	var creep_id := creep.get_instance_id()
	await physics_frames(3)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	grab.try_grab()
	await physics_frames(2)
	grab.try_grab()
	await seconds(0.5)
	check_eq(_fell, [creep_id] as Array[int], "Events.enemy_fell names the thrown one")
	check_eq(_deaths.size(), 1, "it died")
	if _deaths.size() == 1:
		check_eq(_deaths[0].kind, HitInfo.KIND_THROW, "the kill belongs to the throw")
		check_eq(_deaths[0].tag, &"shaft", "and is marked as a fall down the shaft")
		check(_deaths[0].true_damage, "nothing defends from the fall")
		check(_deaths[0].source == player, "the player is its source")
	await frames(2)
	check(not is_instance_valid(creep), "the body is gone")
	_end()
	return true


func test_thrown_elite_falls_like_anybody_else() -> bool:
	_begin()
	var player := _player(Vector3(0.0, 0.0, -3.0))
	var elite := CREEP_SCENE.instantiate() as Enemy
	elite.setup(null, null)
	elite.make_elite()
	elite.position = Vector3(0.0, 0.0, -4.5)
	add_node(elite)
	await physics_frames(3)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	grab.try_grab()
	await physics_frames(2)
	grab.try_grab()
	await seconds(0.5)
	check_eq(_fell.size(), 1, "60 hp do not save from the shaft")
	check_eq(_deaths.size(), 1, "the elite is dead")
	_end()
	return true


func test_knocked_back_enemy_falls_only_when_fast_enough() -> bool:
	_begin()
	var player := _player(Vector3(8.0, 0.0, 8.0))
	# 0.7 m from the edge. The third punch knocks back at 12 m/s: over the edge.
	var fast := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -6.0))
	var fast_id := fast.get_instance_id()
	await physics_frames(3)
	fast.hurtbox.take_hit(HitInfo.make(15.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 12.0))
	await seconds(0.5)
	check_eq(_fell, [fast_id] as Array[int], "knocked into the shaft at 12 m/s, it falls")
	check_eq(_deaths.size(), 1, "and dies")
	if _deaths.size() == 1:
		check_eq(_deaths[0].kind, HitInfo.KIND_MELEE, "the kill belongs to the punch that sent it there")
		check_eq(_deaths[0].tag, &"shaft", "marked as a fall")
	# A push of 3 m/s (the first punches) is under shaft/min_speed (6): the edge holds.
	var slow := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -6.5))
	await physics_frames(3)
	for i in 3:
		slow.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 3.0))
		await seconds(0.3)
	check(is_instance_valid(slow) and not slow.health.is_dead(), "pushed at 3 m/s, an enemy stays up")
	check(not _arena.shaft_at(slow.global_position), "and out of the shaft")
	check_eq(_fell.size(), 1, "nobody else fell")
	check_near(Tuning.default_of(&"shaft/min_speed"), 6.0, "shaft/min_speed")
	_end()
	return true


func test_fall_is_blamed_on_what_sent_the_enemy_flying() -> bool:
	_begin()
	var player := _player(Vector3(8.0, 0.0, 8.0))
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -6.0))
	await physics_frames(3)
	# A punch first, then the shock wave of the drum throws it over the edge.
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 0.0))
	creep.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_DRUM, player, Vector3.FORWARD, 14.0, &"wave"))
	await seconds(0.5)
	check_eq(_deaths.size(), 1, "it fell and died")
	if _deaths.size() == 1:
		check_eq(_deaths[0].kind, HitInfo.KIND_DRUM, "the kill belongs to the drum")
		check_eq(_deaths[0].tag, &"shaft", "marked as a fall")
	_end()
	return true


func test_brute_is_too_heavy_to_be_knocked_in() -> bool:
	_begin()
	var player := _player(Vector3(8.0, 0.0, 8.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -6.0))
	await physics_frames(3)
	# 12 m/s x 0.25 = 3 m/s: under the 6 m/s that takes a body over the edge.
	brute.hurtbox.take_hit(HitInfo.make(15.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 12.0))
	await seconds(0.6)
	check(not brute.health.is_dead(), "the finisher does not send a brute down the shaft")
	check(not _arena.shaft_at(brute.global_position), "it stays on the floor")
	check_eq(_fell.size(), 0, "nobody fell")
	_end()
	return true


func test_fight_rooms_have_a_shaft_at_the_far_wall() -> bool:
	# Rules: one open shaft of 3 x 3 m at the wall far from the entrance.
	for id in RoomTemplates.FIGHT_IDS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := String(layout.id)
			check(layout.has_shaft(), "%s has a shaft" % label)
			check(layout.shaft.size.is_equal_approx(Vector2(3.0, 3.0)), "%s: 3 x 3 m" % label)
			check_near(layout.shaft.position.y, -layout.size.y * 0.5, "%s: it touches the far wall" % label)
			check(layout.player_spawn.y > 0.0, "%s: the entrance is at the other side" % label)
			check(layout.bounds().encloses(layout.shaft), "%s: it is inside the room" % label)
			check(layout.shaft.position.x >= 1.5 or layout.shaft.end.x <= -1.5, "%s: the middle of the far wall is left for the doors" % label)
			for obstacle in layout.obstacles:
				check(not obstacle.intersects(layout.shaft), "%s: it does not lie on an obstacle" % label)
			check(layout.is_free(layout.player_spawn, 0.5), "%s: the player's spawn is free" % label)
			# No slot in front of the shaft that the player fits into and a brute does not.
			for step in 7:
				var x := layout.shaft.position.x + 0.25 + 0.4 * step
				if layout.is_free(Vector2(x, layout.shaft.end.y + 0.5), 0.1):
					check(layout.is_free(Vector2(x, layout.shaft.end.y + 1.3), 0.1), "%s: the floor in front of the shaft at x = %.2f is deeper than a metre" % [label, x])
			for point in layout.enemy_spawns:
				check(layout.is_free(point, 0.7), "%s: the spawn point %s is free of it, even for a brute" % [label, point])
				check(layout.shaft.grow(1.0).has_point(point) == false, "%s: nobody appears within a metre of the edge (%s)" % [label, point])
	for id: StringName in [&"hall", &"split"]:
		check(not RoomTemplates.make(id).has_shaft(), "%s is no fight room and has no shaft" % id)
	return true
