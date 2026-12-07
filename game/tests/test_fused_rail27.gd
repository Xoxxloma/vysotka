## Rules §8як.9 (the author: «рельс, по которому он ездит»): the fused rides a
## rail along a wall - the workshops' rooms lay 1-2 (Workshops.rails: RAIL_OFF
## off the north, west or east wall, on free floor all along, RAIL_MIN long),
## one fused a rail, at its point nearest his machines; he rides to the point
## of it opposite the hero at fused/rail_speed, never strikes riding, strikes
## standing as before; never off his rail, not moved by a knock-back; the rail
## drawn - two runners, yellow-black stops at its ends.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const RAIL := [Vector2(-6.0, -5.0), Vector2(6.0, -5.0)]
const DT := 1.0 / 60.0

var _arena: Arena


func _room() -> Arena:
	_arena = Arena.new()
	add_node(_arena)
	var layout := Arena.default_layout()
	layout.rails = PackedVector2Array(RAIL)
	_arena.build(layout)
	return _arena


func _player_at(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(at)
	return player


func _fused(at: Vector3, target: Node3D) -> Fused:
	var fused := FUSED_SCENE.instantiate() as Fused
	fused.setup(target, _arena.nav)
	fused.position = at
	add_node(fused)
	return fused


func test_he_rides_to_the_hero_and_strikes_standing() -> bool:
	_room()
	var player := _player_at(Vector3(4.0, 0.0, -2.6))
	var fused := _fused(Vector3(-3.0, 0.0, -5.0), player)
	await physics_frames(2)
	check(fused.on_rail(), "control: on his rail")
	var start := fused.global_position
	var struck_riding := false
	var rode := 0
	for i in roundi(1.0 / DT):
		await physics_frames(1)
		if fused.riding:
			rode += 1
			if fused.is_winding_up():
				struck_riding = true
	var moved := fused.global_position.x - start.x
	check(rode > 40, "§8як.9 he rides: %d frames" % rode)
	check_near(moved, Fused.TUNING[&"fused/rail_speed"], "§8як.9 %.1f m a second" % Fused.TUNING[&"fused/rail_speed"], 0.2)
	check_near(fused.global_position.z, -5.0, "on his rail", 0.02)
	# The author («злее»): his period runs while he rides - there, his telegraph at once.
	var stopped_at := -1
	var warned_at := -1
	for i in roundi(5.0 / DT):
		await physics_frames(1)
		if fused.riding and fused.is_winding_up():
			struck_riding = true
		if stopped_at < 0 and not fused.riding:
			stopped_at = i
		if warned_at < 0 and fused.is_winding_up():
			warned_at = i
	check(not struck_riding, "§8як.9 no blow riding")
	check(stopped_at >= 0 and warned_at >= stopped_at and warned_at - stopped_at <= 12, "§8як.9 his period ran riding: the telegraph %d frames after he stopped" % (warned_at - stopped_at))
	await seconds(1.0)
	check_near(fused.global_position.x, 4.0, "§8як.9 stopped opposite the hero", 0.1)
	check(fused.strikes >= 1, "§8як.9 standing, he strikes as before: %d" % fused.strikes)
	return true


func test_never_off_his_rail_nor_moved_by_a_knock_back() -> bool:
	_room()
	# The hero past the rail's east end: he stops at its end.
	var player := _player_at(Vector3(10.0, 0.0, 2.0))
	var fused := _fused(Vector3(2.0, 0.0, -5.0), player)
	await physics_frames(2)
	for i in roundi(4.0 / DT):
		await physics_frames(1)
	check_near(fused.global_position.x, RAIL[1].x, "§8як.9 at his rail's end, no further", 0.1)
	check_near(fused.global_position.z, -5.0, "never off it", 0.02)
	var at := fused.global_position
	fused.apply_knockback(Vector3(0.0, 0.0, 9.0))
	fused.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3.BACK, 30.0))
	await physics_frames(10)
	check(fused.global_position.distance_to(at) < 0.02, "§8як.9 a knock-back does not move him")
	return true


func test_without_a_rail_he_stands() -> bool:
	_arena = Arena.new()
	add_node(_arena)
	_arena.build(Arena.default_layout())
	var player := _player_at(Vector3(4.0, 0.0, 3.0))
	var fused := _fused(Vector3(-3.0, 0.0, -5.0), player)
	await physics_frames(2)
	var at := fused.global_position
	for i in roundi(1.5 / DT):
		await physics_frames(1)
	check(not fused.on_rail(), "control: no rail")
	check(fused.global_position.distance_to(at) < 0.02, "§8т.2 he stands as before")
	return true


func test_the_rail_is_drawn() -> bool:
	_room()
	await physics_frames(1)
	var rail := _arena.get_node_or_null(^"Geometry/Rail0")
	check(rail != null, "§8як.9 the rail")
	if rail == null:
		return true
	check(rail.get_node_or_null(^"Runner0") != null and rail.get_node_or_null(^"Runner1") != null, "two runners")
	# The critic after 2a484bb: their bright steel tops; the stops tall enough to be seen.
	check(rail.get_node_or_null(^"Top0") != null and rail.get_node_or_null(^"Top1") != null, "their bright tops")
	var stop_mesh := rail.get_node_or_null(^"Stop0") as MeshInstance3D
	check(stop_mesh != null and (stop_mesh.mesh as BoxMesh).size.y >= 0.45, "the stops seen from the camera: tall")
	for stop: String in ["Stop0", "Stop1"]:
		var node := rail.get_node_or_null(NodePath(stop))
		check(node != null and node.is_in_group(ShaftLook.MARKINGS_GROUP), "%s: yellow-black, the workshops' markings" % stop)
	check(rail.find_children("*", "CollisionObject3D", true, false).is_empty(), "no body: walked over")
	return true


func test_the_workshops_lay_their_rails_and_one_fused_a_rail() -> bool:
	var rooms := 0
	var spotted := 0
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			for seed in 4:
				var layout := RoomTemplates.make(id, false, null, seed)
				if Workshops.fused_machines(layout).is_empty():
					continue
				rooms += 1
				var runs := Workshops.rails(layout)
				check(runs.size() % 2 == 0 and runs.size() <= 6, "%s: 0-3 rails, by pairs" % id)
				var half := layout.size * 0.5
				for index in range(0, runs.size(), 2):
					var from := runs[index]
					var to := runs[index + 1]
					check(from.distance_to(to) >= Workshops.RAIL_MIN - 0.01, "%s: a rail %.1f m long" % [id, from.distance_to(to)])
					var along_wall := absf(from.y + half.y - Workshops.RAIL_OFF) < 0.01 and absf(to.y - from.y) < 0.01
					along_wall = along_wall or (absf(absf(from.x) - (half.x - Workshops.RAIL_OFF)) < 0.01 and absf(to.x - from.x) < 0.01)
					check(along_wall, "%s: along a wall %.1f m off it: %s %s" % [id, Workshops.RAIL_OFF, from, to])
					for step in 11:
						check(Workshops._rail_fits(layout, from.lerp(to, step / 10.0)), "%s: free all along" % id)
				var rng := RandomNumberGenerator.new()
				rng.seed = seed
				var spots := Workshops.fused_spots(layout, 3, rng)
				check(spots.size() <= runs.size() / 2, "%s: one a rail" % id)
				var on := Workshops.rails_for(layout, spots)
				check_eq(on.size(), spots.size() * 2, "%s: each on a rail of his own" % id)
				for spot in spots:
					check(spot.distance_to(layout.player_spawn) >= Workshops.FUSED_FROM_SPAWN, "%s: off the hero's way in" % id)
				spotted += spots.size()
	check(rooms >= 3 and spotted >= 3, "control: rooms with machines %d, fused on rails %d" % [rooms, spotted])
	return true
