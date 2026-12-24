## Rules §8яэ.3 «Ответственное лицо», seen: he is out of the frame - his mark presses to the screen's edge toward him
## with an arrow, off the HUD's panels (the dial, the room's line, the controls' line, the decree's plate) and the
## room's boards; in the frame it stands over him with none.
extends TestCase

const LOOK := preload("res://art/duty_look.gd")
const POINTER := preload("res://art/edge_pointer.gd")
const DECREE_HUD := preload("res://ui/decree_hud.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const DUTY := &"duty"

var _camera: Camera3D
var _look: LOOK
var _body: StubEnemy
var _hud: GameHud
var _plate: DECREE_HUD


## The game's frame over an empty floor: the camera high and tilted, the HUD with its lines, a board on the far wall.
func _frame() -> void:
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 14.0, 10.0)
	_camera.rotation.x = deg_to_rad(-55.0)
	add_node(_camera)
	_camera.make_current()
	_hud = GameHud.new()
	add_node(_hud)
	_hud.set_room(3, 3, 11)
	_plate = DECREE_HUD.new()
	add_node(_plate)
	_plate.begin(DUTY)
	_body = StubEnemy.new()
	add_node(_body)
	_look = LOOK.new()
	add_node(_look)
	await frames(2)


func _screen() -> Rect2:
	return _camera.get_viewport().get_visible_rect()


## The mark's middle on the screen with the body at `at`.
func _mark_at(at: Vector3) -> Vector2:
	_body.global_position = at
	_look.stand_over(_body)
	await seconds(LOOK.NAMED.y + 0.1)
	return _camera.unproject_position(_look.global_position)


func _arrow() -> Node3D:
	return _look.get_node(^"Arrow") as Node3D


## The way the arrow points on the screen (its y down).
func _way() -> Vector2:
	return Vector2.from_angle(-_arrow().rotation.z)


func _panels() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for node in tree.get_nodes_in_group(Groups.KEEP_CLEAR):
		var panel := node as Control
		if panel.is_visible_in_tree() and panel.get_global_rect().has_area():
			out.append(panel.get_global_rect())
	return out


func test_in_the_frame_it_stands_over_him() -> bool:
	await _frame()
	var at: Vector2 = await _mark_at(Vector3(2.0, 0.0, 0.0))
	check_near(_look.global_position.x, 2.0, "over him", 0.01)
	check(not _arrow().visible, "no arrow")
	check(_screen().has_point(at), "control: in the frame")
	return true


func test_out_of_the_frame_it_points_to_him() -> bool:
	await _frame()
	check(_panels().size() >= 3, "control: the HUD's panels are out (%d)" % _panels().size())
	for row: Array in [
		["left", Vector3(-40.0, 0.0, 0.0)], ["right", Vector3(40.0, 0.0, 0.0)], ["far", Vector3(0.0, 0.0, -60.0)],
		["behind the camera", Vector3(0.0, 0.0, 40.0)], ["left and near", Vector3(-30.0, 0.0, 8.0)],
		["right and near", Vector3(30.0, 0.0, 8.0)],
	]:
		var way: String = row[0]
		var him: Vector3 = row[1]
		var at: Vector2 = await _mark_at(him)
		check(_arrow().visible, way + ": an arrow")
		var tall := _screen().size.y
		check(_screen().grow(-tall * LOOK.EDGE_RADIUS).has_point(at), "%s: whole on the screen (%s)" % [way, at])
		var mark := Rect2(at, Vector2.ZERO).grow(tall * LOOK.EDGE_RADIUS)
		for panel in _panels():
			check(not mark.intersects(panel), "%s: off the panel %s (the mark %s)" % [way, panel, mark])
		var local := _camera.global_transform.affine_inverse() * (him + Vector3.UP * LOOK.PLAIN_HEIGHT)
		var toward := Vector2(local.x, -local.y) if local.z >= 0.0 else _camera.unproject_position(him + Vector3.UP * LOOK.PLAIN_HEIGHT) - at
		check(_way().dot(toward.normalized()) > 0.8, "%s: the arrow toward him (%s for %s)" % [way, _way(), toward.normalized()])
	return true


## He walks in: the arrow goes and the mark is over him again.
func test_back_in_the_frame() -> bool:
	await _frame()
	await _mark_at(Vector3(-40.0, 0.0, 0.0))
	check(_arrow().visible, "control: out of the frame")
	_body.global_position = Vector3.ZERO
	await frames(2)
	check(not _arrow().visible, "no arrow")
	check_near(_look.global_position.x, 0.0, "over him", 0.01)
	return true


## The spot alone: the nearest free one of the track, two panels side by side stepped over together.
func test_the_spot_is_the_nearest_free() -> bool:
	var track := Rect2(0.0, 0.0, 1000.0, 600.0)
	var none: Array[Rect2] = []
	check_eq(POINTER.spot(Vector2(-50.0, 300.0), track, 10.0, none), Vector2(0.0, 300.0), "nothing in the way: the edge")
	var panels: Array[Rect2] = [Rect2(-10.0, 400.0, 110.0, 210.0), Rect2(-10.0, 300.0, 60.0, 110.0)]
	check_eq(POINTER.spot(Vector2(-50.0, 550.0), track, 10.0, panels), Vector2(110.0, 550.0), "past the nearer side")
	check_eq(POINTER.spot(Vector2(-50.0, 320.0), track, 10.0, panels), Vector2(0.0, 290.0), "over the upper one")
	var wall: Array[Rect2] = [Rect2(-100.0, -100.0, 1300.0, 900.0)]
	check_eq(POINTER.spot(Vector2(500.0, -20.0), track, 10.0, wall), Vector2(500.0, 0.0), "all shut: the edge itself")
	return true
