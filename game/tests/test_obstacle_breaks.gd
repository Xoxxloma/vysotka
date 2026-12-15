## Task 5 §3, the room's side of breaking (agreed with game-developer): an
## obstacle's break class (RoomLayout.obstacle_breaks), Arena.break_obstacle -
## out of every body's and route's way, Events.obstacle_broken once - and the
## shooter going to the next cover when its own breaks.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_obstacle_breaks"
const HERO := Vector3(0.0, 0.0, 6.0)
## A long block across the room and, off to the left, a second one.
const WALL := Rect2(-6.0, -1.0, 12.0, 1.0)
const OTHER := Rect2(-8.0, 0.5, 1.5, 1.5)

var _arena: Arena
var _broken: Array = []


func _begin(breaks: Array[StringName]) -> void:
	var layout := RoomLayout.new()
	layout.id = &"breaks_room"
	layout.size = Vector2(30.0, 24.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.obstacles = [WALL, OTHER] as Array[Rect2]
	layout.obstacle_breaks = breaks
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_broken.clear()
	Events.obstacle_broken.connect(_on_broken)


func _end() -> void:
	Events.obstacle_broken.disconnect(_on_broken)
	Tuning.remove_modifiers(SOURCE)


func _on_broken(index: int, break_class: StringName) -> void:
	_broken.append([index, break_class])


func test_an_obstacle_not_said_is_bearing_and_never_breaks() -> bool:
	_begin([] as Array[StringName])
	check_eq(_arena.layout.obstacle_break(0), RoomLayout.BREAK_BEARING, "§3 not said: bearing")
	_arena.break_obstacle(0)
	check(not _arena.layout.is_broken(0), "§3 a bearing obstacle never breaks")
	check(not _arena.layout.is_free(WALL.get_center(), 0.4), "it stays in the way")
	check(_broken.is_empty(), "nothing is told")
	_end()
	return true


func test_a_broken_cover_is_in_nobody_s_way_and_is_told_once() -> bool:
	_begin([RoomLayout.BREAK_COVER] as Array[StringName])
	var body := _arena.get_node("Geometry/Obstacle0") as CollisionObject3D
	var wide := _arena.nav.with_radius(0.9)
	var around := _arena.nav.find_path(Vector3(0.0, 0.0, -3.0), Vector3(0.0, 0.0, 2.0))
	check(around.size() > 1, "control: whole, the route goes round the block: %s" % around)
	check(body.collision_layer != 0, "control: whole, it is solid")
	_arena.break_obstacle(0)
	check(_arena.layout.is_broken(0), "§3 it is broken")
	check_eq(body.collision_layer, 0, "§3 bodies, punches, throws and rivets go through it")
	check(_arena.layout.is_free(WALL.get_center(), 0.4), "§3 its floor is free")
	var through := _arena.nav.find_path(Vector3(0.0, 0.0, -3.0), Vector3(0.0, 0.0, 2.0))
	check_eq(through.size(), 1, "§3 the route goes straight over it: %s" % through)
	var wide_through := wide.find_path(Vector3(0.0, 0.0, -3.0), Vector3(0.0, 0.0, 2.0))
	check_eq(wide_through.size(), 1, "§3 so does a brute's wider route: %s" % wide_through)
	check(not wide._grid.is_point_solid(wide._to_cell(WALL.get_center())), "the wider nav's cells are open too")
	_arena.break_obstacle(0)
	check_eq(_broken, [[0, RoomLayout.BREAK_COVER]], "§3 told once, with its class")
	check(not _arena.layout.is_broken(1), "the other one stays whole")
	# A room built again has it whole (what broke stays broken till the room ends).
	_arena.build(_arena.layout)
	check(not _arena.layout.is_broken(0), "built again, it is whole")
	_end()
	return true


func test_its_cover_broken_the_shooter_goes_to_the_next_one() -> bool:
	_begin([RoomLayout.BREAK_COVER, RoomLayout.BREAK_COVER] as Array[StringName])
	Tuning.add_modifier(SOURCE, &"shooter/attack_mode", Tuning.Op.SET, float(Shooter.MODE_BOTTLES))
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = HERO
	add_node(player)
	var shooter := SHOOTER_SCENE.instantiate() as Shooter
	shooter.setup(player, _arena.nav)
	shooter.position = Vector3(2.0, 0.0, -3.0)
	add_node(shooter)
	# §8яз (2082a83): alone it is the room's last and keeps no cover - a creep far
	# off in the corner is its company (the cover is what this test is about).
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(13.0, 0.0, 10.0)
	add_node(creep)
	for i in 90:
		await physics_frames(1)
		player.global_position = HERO
		player.health.heal(1000.0)
	var first := shooter.cover()
	check(first != Vector3.INF and first.z < WALL.position.y, "control: it keeps behind the long block: %s" % first)
	_arena.break_obstacle(0)
	# Its throw or reload over, it goes behind the other block (it may stop on
	# the way to throw again): there within 6 s.
	var nearest := INF
	for i in 360:
		await physics_frames(1)
		player.global_position = HERO
		player.health.heal(1000.0)
		if shooter.cover() != Vector3.INF:
			nearest = minf(nearest, Shooter.flat_distance(shooter.global_position, shooter.cover()))
	var next := shooter.cover()
	check(next != Vector3.INF and next.x < OTHER.position.x and absf(next.z - OTHER.get_center().y) < 2.0, "§3 its cover broken, it goes behind the other block: %s" % next)
	check(nearest < 0.6, "§3 and gets there: %.2f m at the nearest" % nearest)
	_end()
	return true
