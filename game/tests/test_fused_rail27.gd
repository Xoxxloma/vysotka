## Rules §8як.9 (the author: «рельс, по которому он ездит»): the fused rides a
## rail; he rides to the point of it opposite the hero at fused/rail_speed, never
## strikes riding, strikes standing as before; never off his rail, not moved by
## a knock-back; the rail drawn - two runners, yellow-black stops at its ends.
## Task 30.3 (dev2's diagnosis of the author's run, seed 891722: the kits along
## the walls left no wall a free 6 m - no rail in any room of the «Цех» and
## «Склад» paths, only the vents', where no tier 2 role comes): the rails run
## along the row of machines he grew into on its aisle side (Workshops.fused_lines:
## FUSED_LINE_OFF off their face, FUSED_LINE_MIN 4 m), his spot on one nearest the room's
## middle - every lathe hall and foundry lays a rail and a spot.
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
	var halls := {}
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_FLATS]:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			for mirrored: bool in [false, true]:
				for seed in 4:
					var layout := RoomTemplates.make(id, mirrored, null, seed)
					Workshops.lay(layout, 3, seed, false)
					var machines := Workshops.fused_machines(layout)
					if machines.is_empty():
						continue
					rooms += 1
					var label := "%s%s s%d" % [id, " mirrored" if mirrored else "", seed]
					var runs := Workshops.fused_lines(layout)
					check(runs.size() % 2 == 0 and runs.size() <= Workshops.FUSED_LINE_MOST * 2, "%s: 0-%d rails, by pairs" % [label, Workshops.FUSED_LINE_MOST])
					for index in range(0, runs.size(), 2):
						var from := runs[index]
						var to := runs[index + 1]
						check(from.distance_to(to) >= Workshops.FUSED_LINE_MIN - 0.01, "%s: a rail %.1f m long" % [label, from.distance_to(to)])
						var along := true
						var fits := true
						var free_out := [0, 0]
						var out_way := (to - from).orthogonal().normalized()
						for step in 11:
							var at := from.lerp(to, step / 10.0)
							fits = fits and Workshops._line_fits(layout, at)
							var near := INF
							for rect in machines:
								near = minf(near, Assemblies.apart(Rect2(at, Vector2.ZERO), rect))
							along = along and near <= Workshops.FUSED_LINE_ALONG + 0.01
							for side in 2:
								for ahead in Workshops.FUSED_LINE_FRONT:
									if Workshops._bare_free(layout, at + out_way * (ahead if side == 0 else -ahead), 0.3):
										free_out[side] += 1
						check(fits, "%s: the cart's floor free all along %s-%s" % [label, from, to])
						check(Geometry2D.get_closest_point_to_segment(layout.player_spawn, from, to).distance_to(layout.player_spawn) >= Workshops.FUSED_LINE_FROM_SPAWN - 0.01, "%s: the rail off the hero's way in" % label)
						check(along, "%s: along his machines all along %s-%s" % [label, from, to])
						var share := float(maxi(free_out[0], free_out[1])) / (11.0 * Workshops.FUSED_LINE_FRONT.size())
						check(share >= Workshops.FUSED_LINE_FRONT_FREE - 0.1, "%s: on the aisle's side (its floor out free): %.2f" % [label, share])
						for proxy in MeatProxies.of(layout):
							var centre := layout.obstacles[proxy].get_center()
							check(Geometry2D.get_closest_point_to_segment(centre, from, to).distance_to(centre) >= Workshops.FUSED_CLEAR, "%s: no meat proxy on the rail" % label)
					var rng := RandomNumberGenerator.new()
					rng.seed = seed
					var spots := Workshops.fused_spots(layout, 3, rng)
					check(spots.size() <= runs.size() / 2, "%s: one a rail" % label)
					var on := Workshops.rails_for(layout, spots)
					check_eq(on.size(), spots.size() * 2, "%s: each on a rail of his own" % label)
					for spot in spots:
						check(spot.distance_to(layout.player_spawn) >= Workshops.FUSED_FROM_SPAWN, "%s: off the hero's way in" % label)
						for other in spots:
							check(other == spot or other.distance_to(spot) >= Workshops.FUSED_APART, "%s: apart" % label)
					spotted += spots.size()
					if id in [&"t2_lathe_hall", &"t2_foundry"]:
						check(not runs.is_empty() and not spots.is_empty(), "task 30.3 %s: a rail and a spot (rails %s)" % [label, runs])
						halls[id] = true
	check(halls.size() == 2, "control: the lathe hall and the foundry seen: %s" % [halls.keys()])
	check(rooms >= 24 and spotted >= 24, "control: rooms with machines %d, fused on rails %d" % [rooms, spotted])
	return true
