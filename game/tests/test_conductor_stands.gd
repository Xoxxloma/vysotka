## The Conductor stands on the floor whatever he does, and his hands stand still while he holds a pose: a sole over
## the floor reads as hovering, a machine arm that sways reads as broken.
extends TestCase

const SCENE := preload("res://enemies/conductor.tscn")
const LOOK := preload("res://art/conductor_look.gd")
## The supporting sole is no further from the floor than this (m).
const GAP := 0.02
## A run's flight: the highest his lower sole goes between two steps (m).
const FLIGHT := 0.18
## A hand that stands still goes no further than this in some seconds (m).
const STILL := 0.05
const RUN := 6.5
const SETTLE := 0.8
const POSES: Dictionary[LOOK.Pose, float] = {
	LOOK.Pose.LUNGE: 0.3, LOOK.Pose.CADENZA: 0.8, LOOK.Pose.FORTE: 0.4, LOOK.Pose.WAVE: 0.3, LOOK.Pose.FANFARE: 0.4,
	LOOK.Pose.TIMPANI: 0.4, LOOK.Pose.OPEN: 0.0, LOOK.Pose.BOW: 0.0,
}

var _soles: Array[Dictionary] = []


func _stage() -> LOOK:
	var enemy := SCENE.instantiate() as Conductor
	enemy.set_physics_process(false)
	add_node(enemy)
	await seconds(SETTLE)
	var look := enemy.get_node(^"Visual/Look") as LOOK
	# The waltz stands on one bar: he keeps one figure.
	var lead := MusicLead.new()
	lead.place = 1.0
	look.hear(lead, 1)
	await seconds(SETTLE)
	_soles = _skin_under_the_knees(look)
	return look


## Every point his shins and feet lead: {point, bones, weights}.
func _skin_under_the_knees(look: LOOK) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mesh in look.body_meshes():
		if mesh.skin == null:
			continue
		var arrays := mesh.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := floori(float(bones.size()) / points.size())
		for index in points.size():
			var held: Dictionary[int, float] = {}
			var under := 0.0
			for step in each:
				var weight := weights[index * each + step]
				var bind := bones[index * each + step]
				if weight > 0.0:
					held[bind] = weight
					under += weight * float(_is_under_the_knee(mesh.skin.get_bind_name(bind)))
			if under > 0.5:
				out.append({"mesh": mesh, "point": points[index], "held": held})
	return out


func _is_under_the_knee(bone_name: String) -> bool:
	return bone_name.contains("Foot") or bone_name.contains("Toe") or (bone_name.contains("Leg") and not bone_name.contains("UpLeg"))


## His lowest point under the knees over the floor (m).
func _low(look: LOOK) -> float:
	var skeleton := look.skeleton
	var frames_of: Dictionary[int, Transform3D] = {}
	var lowest := INF
	for sole in _soles:
		var skin := (sole["mesh"] as MeshInstance3D).skin
		var held: Dictionary[int, float] = sole["held"]
		var high := 0.0
		for bind in held:
			if not frames_of.has(bind):
				var bone := skeleton.find_bone(skin.get_bind_name(bind))
				frames_of[bind] = skeleton.global_transform * skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(bind)
			high += (frames_of[bind] * (sole["point"] as Vector3)).y * held[bind]
		lowest = minf(lowest, high)
	return lowest


func _stands(look: LOOK, what: String) -> void:
	var low := _low(look)
	check(absf(low) <= GAP, "%s: his sole on the floor: %.3f m off" % [what, low])


func test_his_sole_is_on_the_floor_in_every_pose() -> bool:
	var look := await _stage()
	check(_soles.size() > 200, "control: his shins and feet read: %d points" % _soles.size())
	_stands(look, "at rest")
	look.set_conducting(true)
	await seconds(SETTLE)
	_stands(look, "conducting")
	look.set_conducting(false)
	for kind in POSES:
		look.pose(kind, SETTLE, 1)
		await seconds(SETTLE)
		_stands(look, "pose %d drawn" % kind)
		if POSES[kind] > 0.0:
			look.strike(POSES[kind])
			await seconds(POSES[kind])
			_stands(look, "pose %d struck" % kind)
		look.rest()
		await seconds(SETTLE)
		_stands(look, "at rest after pose %d" % kind)
	look.break_last(0.36)
	await seconds(2.0)
	_stands(look, "on his knees")
	return true


func test_he_runs_on_the_floor_and_stops_on_it() -> bool:
	var look := await _stage()
	(look.host as CharacterBody3D).velocity = Vector3(0.0, 0.0, RUN)
	await seconds(SETTLE)
	var down := 0
	var seen := 40
	for index in seen:
		await frames(1)
		var low := _low(look)
		down += int(absf(low) <= GAP)
		check(low >= -GAP and low <= FLIGHT, "a sole neither through the floor nor over a run's flight: %.3f m" % low)
	check(down >= seen / 3.0, "a foot carries him: %d frames of %d" % [down, seen])
	(look.host as CharacterBody3D).velocity = Vector3.ZERO
	await seconds(SETTLE)
	_stands(look, "stopped")
	return true


## How far the hand that goes furthest goes in `time` seconds (m).
func _hands_go(look: LOOK, time: float) -> float:
	var boxes: Array[AABB] = []
	for rod in look.batons.rods:
		boxes.append(AABB(rod.global_position, Vector3.ZERO))
	for index in roundi(time * 10.0):
		await seconds(0.1)
		for baton in boxes.size():
			boxes[baton] = boxes[baton].expand(look.batons.rods[baton].global_position)
	return boxes.reduce(func(far: float, box: AABB) -> float: return maxf(far, box.get_longest_axis_size()), 0.0)


func test_his_hands_stand_still_as_he_rests_and_as_he_runs() -> bool:
	var look := await _stage()
	await seconds(SETTLE)
	var rest := await _hands_go(look, 3.0)
	check(rest <= STILL, "at rest: the hands go %.3f m" % rest)
	(look.host as CharacterBody3D).velocity = Vector3(0.0, 0.0, RUN)
	await seconds(SETTLE * 3.0)
	var run := await _hands_go(look, 1.5)
	check(run <= STILL, "on the run: the hands go %.3f m" % run)
	(look.host as CharacterBody3D).velocity = Vector3.ZERO
	await seconds(SETTLE * 3.0)
	var stopped := await _hands_go(look, 2.0)
	check(stopped <= STILL, "stopped: nothing dangles, the hands go %.3f m" % stopped)
	return true
