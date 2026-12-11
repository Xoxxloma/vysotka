## Rules §2.13 (QA's soak, 11 Dec: the bot 180 s in the gallery's landing, out of
## every creep's reach): the hero's safe point - where a fall puts him back - only
## on the room's open floor (Arena.open_floor: his middle in no body by
## OPEN_FLOOR_MARGIN). A dash through a thing at a pit's edge wrote it inside the
## thing; the fall put him there and the push out wedged him in the wall. Now
## the point stays where he stood before the thing, and a point in a body sends
## him to the open floor nearest it (Arena.safe_back).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
## A 20 x 20 m room: the shaft 3 x 3 at the middle of the far wall, its near edge at z -7.
const SHAFT := Rect2(-1.5, -10.0, 3.0, 3.0)

var _arena: Arena
var _player: Player
var _fell: Array[Vector3] = []
## Where each fall put him back (as Events.player_fell comes: he is there by then).
var _back: Array[Vector3] = []


func _begin(at: Vector3, thing: Rect2) -> void:
	var layout := RoomLayout.new()
	layout.id = &"safe_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.shaft = SHAFT
	layout.obstacles = [thing] as Array[Rect2]
	layout.obstacle_kinds = [&"junk"] as Array[StringName]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = at
	add_node(_player)
	_fell = []
	_back = []
	Events.player_fell.connect(_on_fell)


func _end() -> void:
	Events.player_fell.disconnect(_on_fell)
	for action: StringName in [&"move_up", &"dash"]:
		Input.action_release(action)
	_arena.queue_free()
	_player.queue_free()


func _on_fell(at: Vector3) -> void:
	_fell.append(at)
	_back.append(_player.global_position)


func _inside(thing: Rect2, at: Vector3, margin: float) -> bool:
	return thing.grow(margin).has_point(Vector2(at.x, at.z))


## QA's room: a thing at the shaft's near edge (0.8 m deep as a cover, 2.4 as a
## machine), the hero dashing north through it to the shaft - he falls and is
## back on open floor, his safe point never in the thing.
func test_a_dash_through_a_thing_into_the_shaft_leaves_no_point_in_it() -> bool:
	# QA's machine too: 5 m wide, 2.4 deep, from 0.6 m off it.
	for row: Array in [[0.8, -4.0, 2.0], [2.4, -3.6, 2.0], [2.4, -4.0, 5.0]]:
		var deep: float = row[0]
		var thing := Rect2(-float(row[2]) * 0.5, -7.0, float(row[2]), deep)
		_begin(Vector3(0.0, 0.0, row[1]), thing)
		await physics_frames(3)
		var label := "a thing %.1f m deep, %.0f m wide" % [deep, float(row[2])]
		var points: Array[Vector3] = []
		Input.action_press(&"move_up")
		await physics_frames(1)
		Input.action_press(&"dash")
		for i in 30:
			await physics_frames(1)
			if i == 1:
				Input.action_release(&"dash")
			points.append(_player.safe_point())
		Input.action_release(&"move_up")
		await physics_frames(20)
		check_eq(_fell.size(), 1, "control %s: the dash ended over the shaft, he fell" % label)
		check(not points.any(func(point: Vector3) -> bool: return point.is_finite() and _inside(thing, point, Player.BODY_RADIUS)), "§2.13 %s: no safe point with his body in the thing as the dash went through it" % label)
		var at := _player.global_position
		check(not _inside(thing, at, Player.BODY_RADIUS), "§2.13 %s: after the fall his body in nothing: %s" % [label, at])
		if _back.size() == 1:
			check(_arena.open_floor(_back[0]), "§2.13 %s: the fall put him on open floor: %s" % [label, _back[0]])
		check(not _arena.over_pit(at, Player.BODY_RADIUS), "%s: clear of the shaft: %s" % [label, at])
		_end()
		await physics_frames(2)
	return true


## Arena.open_floor: a body's middle, a wall's line - no; the floor beside it, a
## broken thing - yes. Arena.safe_back: a point in a body or out of the room the
## open floor nearest it, a point on open floor itself.
func test_open_floor_and_the_way_back() -> bool:
	var thing := Rect2(-3.0, -2.0, 6.0, 4.0)
	_begin(Vector3(0.0, 0.0, 6.0), thing)
	await physics_frames(2)
	check(not _arena.open_floor(Vector3(0.0, 0.0, 0.0)), "the thing's middle: no open floor")
	check(not _arena.open_floor(Vector3(0.0, 0.0, 2.3)), "his body would touch its edge: no")
	check(_arena.open_floor(Vector3(0.0, 0.0, 2.5)), "beside it, his body clear: open floor")
	check(not _arena.open_floor(Vector3(0.0, 0.0, -10.1)), "past the north wall's line: no")
	var back := _arena.safe_back(Vector3(0.0, 0.0, 1.5), Player.BODY_RADIUS)
	check(not _inside(thing, back, 0.0) and _arena.open_floor(back), "§2.13 a point in the thing: back on the open floor nearest it: %s" % back)
	check(back.distance_to(Vector3(0.0, 0.0, 1.5)) < 2.0, "and near it: %s" % back)
	var out := _arena.safe_back(Vector3(5.0, 0.0, -10.2), Player.BODY_RADIUS)
	check(_arena.open_floor(out), "a point past the wall: back on open floor: %s" % out)
	check_eq(_arena.safe_back(Vector3(5.0, 0.0, 5.0), Player.BODY_RADIUS), Vector3(5.0, 0.0, 5.0), "a point on open floor: itself")
	_arena.layout.broken = [true] as Array[bool]
	check(_arena.open_floor(Vector3(0.0, 0.0, 0.0)), "a broken thing: open floor")
	_end()
	return true
