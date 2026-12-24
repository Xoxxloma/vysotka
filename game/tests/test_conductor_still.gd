## The Conductor stands still: between his blows, on the floor and on his podium, his arms alone move; open to blows he
## droops once and stays so. Measured where he is drawn: in the world, after every modifier of his skeleton.
extends TestCase

const SCENE := preload("res://enemies/conductor.tscn")
const LOOK := preload("res://art/conductor_look.gd")
const COAT := preload("res://art/conductor_coat.gd")
const BODY: Array[String] = ["Hips", "Spine2", "Head", "LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]
## No part of him leaves its place by more (m), nor turns by more (degrees).
const GONE := 0.01
const TURNED := 0.5
const STAND_SEC := 20.0
const SETTLE := 1.5

var _look: LOOK
## Bone -> where it was at the watch's beginning; the furthest any has gone since, and which.
var _was: Dictionary[int, Transform3D] = {}
var _gone: float = 0.0
var _turned: float = 0.0
var _worst: String = ""


func _stage() -> void:
	var enemy := SCENE.instantiate() as Conductor
	enemy.set_physics_process(false)
	add_node(enemy)
	_look = enemy.get_node(^"Visual/Look") as LOOK
	_look.skeleton.skeleton_updated.connect(_watch)
	await seconds(SETTLE)


func _watch() -> void:
	for bone in _was:
		var now := _look.skeleton.global_transform * _look.skeleton.get_bone_global_pose(bone)
		if _was[bone] == Transform3D():
			_was[bone] = now
		var gone := now.origin.distance_to(_was[bone].origin)
		var turned := rad_to_deg(now.basis.get_rotation_quaternion().angle_to(_was[bone].basis.get_rotation_quaternion()))
		if maxf(gone / GONE, turned / TURNED) > maxf(_gone / GONE, _turned / TURNED):
			_worst = _look.skeleton.get_bone_name(bone)
		_gone = maxf(_gone, gone)
		_turned = maxf(_turned, turned)


func _stands_still(time: float, what: String) -> void:
	_was.clear()
	_gone = 0.0
	_turned = 0.0
	for short in BODY:
		_was[_look.skeleton.find_bone(MixamoClip.BONE_PREFIX + short)] = Transform3D()
	for column in COAT.COLUMNS:
		_was[_look.skeleton.find_bone(COAT.bone_name(column, COAT.SEGMENTS - 1))] = Transform3D()
	await seconds(time)
	check(_gone <= GONE and _turned <= TURNED, "%s: he stands still: %.3f m, %.1f degrees (%s)" % [what, _gone, _turned, _worst])


func test_his_body_stands_still_while_his_arms_dance() -> bool:
	await _stage()
	var figure := _look.arms.figures.figure
	await _stands_still(STAND_SEC, "on the floor")
	_look.set_conducting(true)
	await _stands_still(STAND_SEC, "on his podium")
	for pairs: int in [2, 1]:
		_look.set_pairs(pairs)
		await _stands_still(STAND_SEC * 0.5, "%d pairs burn" % pairs)
	check(_look.arms.figures.figure != figure, "control: his arms went on dancing")
	return true


func test_open_to_blows_he_droops_once_and_stays() -> bool:
	await _stage()
	var head := _look.skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	var held: Array[float] = []
	var note := func() -> void: held.append((_look.skeleton.global_transform * _look.skeleton.get_bone_global_pose(head)).origin.y)
	_look.skeleton.skeleton_updated.connect(note)
	await frames(2)
	_look.set_batons(0)
	_look.pose(LOOK.Pose.OPEN, 4.0)
	await seconds(SETTLE)
	var down := held[0] - held[held.size() - 1]
	check(down > 0.1, "his head goes down: by %.2f m" % down)
	await _stands_still(3.0, "open")
	return true
