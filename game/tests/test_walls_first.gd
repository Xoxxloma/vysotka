## Rules §8г.9 (his body among the others), §2.13: the walls win for the hero as they do for an enemy
## (core/walls_first.gd) - a big body come down on him or run into by him presses him along a wall, never into it nor
## into a thing; a wall alone does not twitch him.
extends TestCase

const FIGHT := preload("res://tests/stubs/fight_room.gd")
## The walls' faces: the far one and the left one; a machine off every wall and a duct's knee (two things in a corner).
const WALL_Z := -8.0
const WALL_X := -10.0
const MACHINE := Rect2(-2.0, -2.0, 4.0, 1.6)
const KNEE: Array[Rect2] = [Rect2(4.0, -1.0, 2.0, 7.4), Rect2(4.0, 6.4, 5.0, 1.6)]
const SIZE := Vector2(20.0, 16.0)
## A boss's body, m.
const BIG := 1.2
## How long a wall may have him, and how deep a touch of it is.
const TICKS := 2
const TOUCH := 0.1

var _room: FIGHT


func cleanup() -> void:
	super()
	Input.action_release(&"move_up")
	Input.action_release(&"move_right")
	if _room != null:
		_room.close()
		_room = null


func _stage(at: Vector3) -> Player:
	var layout := RoomLayout.new()
	layout.id = &"walls_first"
	layout.size = SIZE
	layout.obstacles.append(MACHINE)
	layout.obstacles.append_array(KNEE)
	_room = FIGHT.new(self, at, SIZE, layout)
	await physics_frames(2)
	return _room.hero


## A body that stands where it is put: a boss come down there.
func _big_body(at: Vector3) -> void:
	var body := CharacterBody3D.new()
	body.collision_layer = Layers.ENEMY_BODY
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BIG
	capsule.height = 3.0
	shape.shape = capsule
	shape.position.y = 1.5
	body.add_child(shape)
	body.position = at
	add_node(body)


## How deep his body is in the two walls, the machine or the duct, m.
func _deep(hero: Player) -> float:
	var at := Vector2(hero.global_position.x, hero.global_position.z)
	var deep := maxf(WALL_Z - (at.y - Hero.BODY_RADIUS), WALL_X - (at.x - Hero.BODY_RADIUS))
	for thing: Rect2 in KNEE + ([MACHINE] as Array[Rect2]):
		deep = maxf(deep, Hero.BODY_RADIUS - at.distance_to(at.clamp(thing.position, thing.end)))
	return deep


## The most ticks in a row a wall had him, in `ticks` of them.
func _longest_in_a_wall(hero: Player, ticks: int) -> int:
	var run := 0
	var longest := 0
	for tick in ticks:
		await physics_frames(1)
		run = run + 1 if _deep(hero) > TOUCH else 0
		longest = maxi(longest, run)
	return longest


## A big body comes down on him, `off` from where he stands.
func _pressed(at: Vector3, off: Vector3) -> void:
	var hero := await _stage(at)
	_big_body(at + off)
	var held := await _longest_in_a_wall(hero, 40)
	check(held <= TICKS, "he is in it %d ticks in a row, %d at most (%.2f m deep at the end)" % [held, TICKS, _deep(hero)])


func test_a_big_body_over_him_in_a_corner_holds_him_in_no_wall() -> bool:
	await _pressed(Vector3(WALL_X + 0.52, 0.0, WALL_Z + 0.88), Vector3(0.76, 0.0, 0.26))
	return true


func test_a_big_body_over_him_holds_him_in_no_machine() -> bool:
	await _pressed(Vector3(0.5, 0.0, MACHINE.end.y + 0.45), Vector3(0.1, 0.0, 0.5))
	return true


func test_a_big_body_over_him_in_a_duct_s_knee_holds_him_in_neither_side() -> bool:
	await _pressed(Vector3(KNEE[0].end.x + 0.95, 0.0, KNEE[1].position.y - 0.52), Vector3(0.34, 0.0, -0.08))
	return true


func test_walking_and_lunging_into_a_big_body_by_a_wall_he_stays_out_of_the_wall() -> bool:
	var start := Vector3(0.0, 0.0, WALL_Z + 0.45)
	var hero := await _stage(start)
	hero.control_enabled = true
	_big_body(start + Vector3(1.7, 0.0, 0.7))
	Input.action_press(&"move_right")
	check(await _longest_in_a_wall(hero, 40) <= TICKS, "walking: out of the wall")
	Input.action_release(&"move_right")
	hero.teleport(start)
	hero.lunge(Vector3.RIGHT, 2.0, 0.1)
	check(await _longest_in_a_wall(hero, 40) <= TICKS, "lunging: out of the wall")
	return true


func test_a_wall_alone_does_not_twitch_him() -> bool:
	var hero := await _stage(Vector3(3.0, 0.0, WALL_Z + 1.0))
	hero.control_enabled = true
	Input.action_press(&"move_up")
	await seconds(0.4)
	var stood := hero.global_position
	for tick in 30:
		await physics_frames(1)
		check(hero.global_position.distance_to(stood) < 0.01, "pressed to the wall by his own walk he stands still")
	return true
