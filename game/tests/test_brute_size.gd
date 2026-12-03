## Task 14 (rules §8ж.4): every brute as big as the elite one was (D-043,
## `brute/scale` 1.2), the elite brute `elite/brute_scale` 1.15 more. Its model,
## body radius, the capsules of its body and hurtbox, its route grid and the zones
## of its blows grow with it; its health and damage do not. The others' elites
## grow only their model, as before. The elite brute's body passes every way in,
## door and way between assemblies of the tier's places, plain and mirrored.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_brute_size"
const SEEDS := 4
## The scene's brute (brute.tscn): its capsule.
const SCENE_RADIUS := 0.65
const SCENE_HEIGHT := 2.4
## A way in or a door is reached when a route ends this near it (the grid's
## nearest open cell for the wide body by a wall).
const ENTRY_SNAP := 0.6

var _arena: Arena
var _player: Player


func _begin() -> void:
	Tuning.remove_modifiers(SOURCE)
	var layout := RoomLayout.new()
	layout.id = &"brute_size"
	layout.size = Vector2(24.0, 24.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 8.0)
	add_node(_player)


func _enemy(scene: PackedScene, elite: bool) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	if elite:
		enemy.make_elite()
	enemy.setup(_player, _arena.nav)
	enemy.position = Vector3(0.0, 0.0, -4.0)
	add_node(enemy)
	return enemy


static func _capsule(holder: Node) -> CapsuleShape3D:
	var shape_node := holder.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	return shape_node.shape as CapsuleShape3D if shape_node != null else null


func test_the_knobs_are_the_rules() -> bool:
	check_near(Brute.TUNING[&"brute/scale"], 1.2, "§8ж.4 brute/scale: as big as the elite one was")
	check_near(Brute.TUNING[&"brute/scale"], Enemy.BASE_TUNING[&"elite/size_scale"], "D-043 the elite's size")
	check_near(Brute.TUNING[&"elite/brute_scale"], 1.15, "§8ж.4 elite/brute_scale: 1.15 more")
	return true


func test_the_brute_grows_whole_and_hits_as_before() -> bool:
	_begin()
	for elite: bool in [false, true]:
		var brute := _enemy(BRUTE_SCENE, elite) as Brute
		await physics_frames(2)
		var size := 1.2 * (1.15 if elite else 1.0)
		var label := "the elite brute" if elite else "the brute"
		check_near(brute.body_size, size, "§8ж.4 %s: %.2f times the scene's" % [label, size])
		check_near(brute.body_radius, SCENE_RADIUS * size, "%s: its body radius" % label)
		check(brute.visual.scale.is_equal_approx(Vector3.ONE * size), "%s: its model %s" % [label, brute.visual.scale])
		for holder: Node in [brute, brute.get_node(^"Hurtbox")]:
			var capsule := _capsule(holder)
			check(capsule != null, "%s: a capsule in %s" % [label, holder.name])
			if capsule != null:
				check_near(capsule.radius, SCENE_RADIUS * size, "%s: the capsule of %s as wide" % [label, holder.name])
				check_near(capsule.height, SCENE_HEIGHT * size, "and as tall")
			var shape_node := holder.get_node(^"CollisionShape3D") as CollisionShape3D
			check_near(shape_node.position.y, SCENE_HEIGHT * 0.5 * size, "%s: its capsule stands on the floor" % label)
		check(brute.nav != null and brute.nav.agent_radius >= brute.body_radius, "%s: routes for its body: %.2f" % [label, brute.nav.agent_radius if brute.nav != null else 0.0])
		var hp := Brute.TUNING[&"brute/hp"] * (Enemy.BASE_TUNING[&"elite/hp_scale"] if elite else 1.0)
		check_near(brute.health.max_hp, hp, "§8ж.4 %s: its health as before" % label)
		var damage := Brute.TUNING[&"brute/damage"] * (Enemy.BASE_TUNING[&"elite/damage_scale"] if elite else 1.0)
		check_near(brute.tune(&"brute/damage"), damage, "and its damage")
		var grab := brute.grab_outline()
		check_near(grab[0].distance_to(grab[3]), Brute.TUNING[&"brute/grab_range"] * size, "§8ж.4 %s: the grab reaches as far grown" % label)
		check_near(grab[0].distance_to(grab[1]), Brute.GRAB_ZONE_WIDTH * size, "and its zone as wide")
		var front := brute.global_position + brute.facing * (Brute.TUNING[&"brute/grab_range"] * size - 0.05)
		check(brute.in_grab_reach(front, brute.facing), "%s: the hero at the grown reach is in it" % label)
		brute.queue_free()
		await physics_frames(1)
	return true


func test_the_slam_and_the_piston_grow_with_it() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, false) as Brute
	await physics_frames(2)
	var size := brute.body_size
	check_near(size, 1.2, "control: the brute's size")
	check_near(brute.call(&"_zone", &"brute/slam_radius"), Brute.TUNING[&"brute/slam_radius"] * size, "§8ж.4 the slam's radius grown")
	brute.set(&"_piston_from", Brute.flat(brute.global_position))
	brute.set(&"_piston_direction", Vector3.FORWARD)
	var strip := brute.piston_outline()
	check_near(strip[0].distance_to(strip[1]), Brute.TUNING[&"brute/piston_width"] * size, "§8ж.4 the piston's strip as wide grown")
	check_near(strip[1].distance_to(strip[2]), Brute.TUNING[&"brute/piston_length"], "its run as long: a reach, not the body")
	var side := Brute.flat(brute.global_position) + Vector3.RIGHT * (Brute.TUNING[&"brute/piston_width"] * size * 0.5 - 0.05) + Vector3.FORWARD * 2.0
	check(brute.in_piston_strip(side), "the hero at the grown strip's edge is in it")
	Tuning.add_modifier(SOURCE, &"brute/scale", Tuning.Op.SET, 1.0)
	var plain := _enemy(BRUTE_SCENE, false) as Brute
	await physics_frames(2)
	check_near(plain.body_radius, SCENE_RADIUS, "the knob at 1: the scene's brute")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_the_others_elites_grow_only_their_model() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, false)
	var elite := _enemy(CREEP_SCENE, true)
	await physics_frames(2)
	check_near(elite.body_radius, creep.body_radius, "D-043 an elite creep's body as a creep's")
	check_near(elite.body_size, 1.0, "nothing grown whole")
	check(elite.visual.scale.is_equal_approx(Vector3.ONE * Enemy.BASE_TUNING[&"elite/size_scale"]), "its model elite/size_scale: %s" % elite.visual.scale)
	check(creep.visual.scale.is_equal_approx(Vector3.ONE), "a creep as its scene")
	return true


## The elite brute's routes (its radius and the route margin) in every place of
## the tier, plain and mirrored: from every way in to the hero, from the hero to
## every door and round every assembly wherever the hero walks and its body fits.
func test_the_elite_brute_passes_the_doors_and_the_ways_between_assemblies() -> bool:
	var radius := SCENE_RADIUS * Brute.TUNING[&"brute/scale"] * Brute.TUNING[&"elite/brute_scale"] + Enemy.NAV_MARGIN
	for id in PlaceRooms.IDS:
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, null, seed)
				var label := "%s%s seed %d" % [id, " mirrored" if mirrored else "", seed]
				var nav := RoomNav.new(layout, radius)
				var walk := RoomNav.new(layout)
				var hero := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
				for at in layout.entry_points:
					var start := at + layout.inward_normal(at) * EntryPoint.DEPTH
					check(_reaches(nav, Vector3(start.x, 0.0, start.y), hero), "§8ж.4 %s: from the way in %s to the hero" % [label, at])
				for door in layout.doors:
					var front := door + layout.inward_normal(door) * 0.9
					check(_reaches(nav, hero, Vector3(front.x, 0.0, front.y)), "§8ж.4 %s: from the hero to the door %s" % [label, door])
				var room := Rect2(-layout.size * 0.5, layout.size)
				for row: Dictionary in layout.assemblies:
					var rect: Rect2 = row["rect"]
					var middle := rect.get_center()
					var out := radius + 0.15
					for spot: Vector2 in [
						Vector2(middle.x, rect.position.y - out), Vector2(middle.x, rect.end.y + out),
						Vector2(rect.position.x - out, middle.y), Vector2(rect.end.x + out, middle.y),
					]:
						var at := Vector3(spot.x, 0.0, spot.y)
						if not room.has_point(spot) or not layout.is_free(spot, radius) or not _reaches(walk, hero, at):
							continue
						check(_reaches(nav, hero, at), "§8ж.4 %s: round %s to %s" % [label, row["name"], spot])
	return true


## A route of `nav` from `from` ends within ENTRY_SNAP of `to`.
static func _reaches(nav: RoomNav, from: Vector3, to: Vector3) -> bool:
	var path := nav.find_path(from, to)
	return not path.is_empty() and Brute.flat(path[-1]).distance_to(Brute.flat(to)) <= ENTRY_SNAP
