## The Conductor's poses of his duel and his leading of the orchestra (art/conductor_look.gd): each is drawn within its
## warning, a pair of batons shows the section he leads, a cadenza turns him as its wedges go.
extends TestCase

const SCENE := preload("res://enemies/conductor.tscn")
const LOOK := preload("res://art/conductor_look.gd")
## The poses and their warnings (docs/tasks/121_conductor_rework.md, «Атаки»; caught in the chandelier - at once).
const WARNED: Dictionary[LOOK.Pose, float] = {
	LOOK.Pose.UPBEAT: 0.7, LOOK.Pose.SWEEP: 0.35, LOOK.Pose.CADENZA_BACK: 0.6, LOOK.Pose.CADENZA_TWO: 0.6,
	LOOK.Pose.STUCK: 0.35,
}
## Reached this near by the warning's end (m), his breath and his tugs in it.
const NEAR := 0.3
const UNLIKE := 0.5
## No hand further than this in a frame of 1/60 s (m): the quickest, the sweep, is drawn in a third of a second.
const STEP := 0.22
const SETTLE := 1.2
## A baton is off the way to what it shows by no more than this (degrees), seen from above.
const SHOWS := 40.0

var _body: Conductor
var _look: LOOK
var _was: Array[Vector3] = []
var _longest: float = 0.0


func _stage() -> void:
	_body = SCENE.instantiate() as Conductor
	_body.set_physics_process(false)
	add_node(_body)
	_look = _body.get_node(^"Visual/Look") as LOOK
	await seconds(SETTLE)


func _tips() -> Array[Vector3]:
	return _places(_look.batons.tips)


func _hands() -> Array[Vector3]:
	return _places(_look.batons.rods)


## The six `parts` in his own frame.
func _places(parts: Array[MeshInstance3D]) -> Array[Vector3]:
	var frame := (_look.get_parent() as Node3D).global_transform.affine_inverse()
	var out: Array[Vector3] = []
	for part in parts:
		out.append(frame * part.global_position)
	return out


static func _furthest(one: Array[Vector3], two: Array[Vector3]) -> float:
	var out := 0.0
	for index in one.size():
		out = maxf(out, one[index].distance_to(two[index]))
	return out


func test_each_pose_is_drawn_within_its_warning() -> bool:
	await _stage()
	for kind: LOOK.Pose in WARNED:
		_look.pose(kind, 2.0, 1)
		await seconds(2.0)
		var drawn := _hands()
		_look.rest()
		await seconds(SETTLE)
		check(_furthest(drawn, _hands()) > UNLIKE, "control: pose %d is unlike how he stands" % kind)
		_look.pose(kind, WARNED[kind], 1)
		await seconds(WARNED[kind])
		var off := _furthest(drawn, _hands())
		check(off < NEAR, "pose %d in %.2f s: %.2f m off" % [kind, WARNED[kind], off])
		_look.rest()
		await seconds(SETTLE)
	return true


func test_no_hand_jumps_into_a_pose() -> bool:
	await _stage()
	_was = _hands()
	_longest = 0.0
	tree.process_frame.connect(_watch)
	for kind: LOOK.Pose in WARNED:
		_look.pose(kind, WARNED[kind], -1)
		await seconds(WARNED[kind])
		_look.rest()
		await seconds(0.3)
	tree.process_frame.disconnect(_watch)
	check(_longest < STEP, "the longest step of a hand in a frame: %.3f m" % _longest)
	return true


func _watch() -> void:
	var hands := _hands()
	_longest = maxf(_longest, _furthest(hands, _was))
	_was = hands


func test_the_sweep_goes_from_its_side_to_the_other() -> bool:
	await _stage()
	for side: int in [-1, 1]:
		_look.pose(LOOK.Pose.SWEEP, WARNED[LOOK.Pose.SWEEP], side)
		await seconds(WARNED[LOOK.Pose.SWEEP])
		var drawn := _middle(_tips()).x
		_look.strike(0.3)
		await seconds(0.25)
		var gone := _middle(_tips()).x
		check(signf(drawn) == float(side), "drawn on its side: %.2f for %d" % [drawn, side])
		check(signf(gone) == -float(side), "gone through to the other: %.2f" % gone)
		_look.rest()
		await seconds(SETTLE)
	return true


static func _middle(places: Array[Vector3]) -> Vector3:
	var sum := Vector3.ZERO
	for place in places:
		sum += place
	return sum / places.size()


func test_a_cadenza_there_and_back_turns_him_both_ways() -> bool:
	await _stage()
	_look.pose(LOOK.Pose.CADENZA_BACK, 0.4, 1)
	await seconds(0.4)
	_look.strike(1.2)
	var steps := Vector2.ZERO
	var was := _look.model.rotation.y
	for frame in 80:
		await tree.process_frame
		var step := angle_difference(was, _look.model.rotation.y)
		was = _look.model.rotation.y
		steps += Vector2(maxf(step, 0.0), maxf(-step, 0.0))
	check(steps.x > PI and steps.y > PI, "round one way and back: %.1f and %.1f rad" % [steps.x, steps.y])
	return true


func test_a_pair_shows_the_section_he_leads() -> bool:
	await _stage()
	_look.set_conducting(true)
	# To his left, to his right, behind him: where his sections sit (his file's space, +X his left).
	var ways: Array[Vector3] = [Vector3(1.0, 0.0, 0.4), Vector3(-1.0, 0.0, 0.4), Vector3(0.1, 0.0, -1.0)]
	for pair in LOOK.PAIRS:
		_look.arms.point_at(pair, ways[pair])
		await seconds(0.6)
		for index: int in [pair * 2, pair * 2 + 1]:
			var baton := _look.model.global_basis.inverse() * (_look.batons.tips[index].global_position - _look.batons.rods[index].global_position)
			var off := rad_to_deg(Flat.of(baton).angle_to(ways[pair]))
			check(off < SHOWS, "the pair %d, the baton %d shows it: %.0f degrees off" % [pair, index, off])
		_look.arms.point_at(pair, Vector3.ZERO)
	return true


func test_any_pair_may_go_out_alone() -> bool:
	await _stage()
	_look.set_conducting(true)
	await seconds(SETTLE)
	for out in LOOK.PAIRS:
		for index in _look.arms.lit.size():
			_look.arms.lit[index] = floori(index / 2.0) != out
		await seconds(SETTLE)
		var hung := _hands()
		await seconds(4.5)
		var now := _hands()
		for index in now.size():
			var moved := now[index].distance_to(hung[index])
			check((moved < NEAR) == (floori(index / 2.0) == out), "the pair %d out: the hand %d goes %.2f m with the next figure" % [out, index, moved])
	return true
