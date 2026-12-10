## Task 40 (the author on the second tour, docs/tasks/40_playtest_tour2.md):
## 40.8 «модели стоят мертво руки по швам ... нужны разные анимации стояния и
## возможно какие-то движения время от времени», «стукач ... чтобы озирался по
## сторонам» - each standing neighbour on a stand of his own (the queue three on
## three, from three points of them), now and then a gesture of his and back, the
## arm that holds his thing still through it, his soles on the floor;
## 40.9 «чемодан почему-то развернут параллельно передней половине тела а должен
## идти вдоль» - the case hangs along his leg, its handle in his fist (40.10);
## 40.11 «руки почти не касаются кота и не держат его» - her palms on the cat.
extends TestCase

const SOURCE := &"test_neighbour_moves40"
const MAIN_SCENE := preload("res://main.tscn")
const NEIGHBOUR_LOOK := preload("res://art/neighbour_look.gd")
## The planted foot's band (QA's test_qa_tour39 FOOT_BAND) and a free foot's top
## (its FREE_FOOT, the lead's 10 Dec).
const FOOT_BAND := 0.02
const FREE_FOOT := 0.035

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


## The real scene on the neighbours' tour, in the room of `event`.
func _in_the_room(event: StringName) -> Resident:
	if _scene == null:
		Tuning.add_modifier(SOURCE, &"event/tour", Tuning.Op.SET, 1.0)
		(load("res://main.gd") as GDScript).set(&"pending_seed", 4001)
		_scene = MAIN_SCENE.instantiate()
		add_node(_scene)
		await physics_frames(4)
		_director = _scene.get(&"director")
	for tier in [1, 2]:
		var stops: Array = NeighbourTour.STOPS[tier]
		if stops.has(event):
			(_director.get(&"_f1_part") as Node).call(&"start_tour", tier, 1)
			await physics_frames(2)
			_director.run.room = stops.find(event) + 1
			_director.call(&"_start_tier_room")
			await physics_frames(4)
	return _director.resident()


func _looks(who: Node) -> Array[CharacterVisual]:
	var looks: Array[CharacterVisual] = []
	for node in who.find_children("*", "CharacterVisual", true, false):
		if (node as CharacterVisual).has_model():
			looks.append(node)
	return looks


func _bone_at(look: CharacterVisual, bone_name: String) -> Vector3:
	var bone := look.skeleton.find_bone(bone_name)
	return look.skeleton.global_transform * look.skeleton.get_bone_global_pose(bone).origin if bone >= 0 else Vector3.INF


func test_each_stands_his_own_the_queue_three_apart() -> bool:
	var who := await _in_the_room(ResidentEvents.QUEUE)
	var looks := _looks(who)
	check(looks.size() == 3, "control: the queue three drawn (%d)" % looks.size())
	# Three clips of their own: never in step (their gestures each by his own time).
	var stands := {}
	for look in looks:
		stands[look.current_animation()] = true
	check(stands.size() == 3, "40.8 the queue three on three stands: %s" % [stands.keys()])
	for pair: Array in [[ResidentEvents.SNITCH, "idle_look_around"], [ResidentEvents.STOREKEEPER, "idle_warden"], [ResidentEvents.RED_CORNER, "talk_general"]]:
		var him := await _in_the_room(pair[0])
		var look := him.get_node_or_null(^"Look") as CharacterVisual if him != null else null
		check(look != null and look.current_animation() == "%s/%s" % [NEIGHBOUR_LOOK.LIBRARY, pair[1]], "40.8 %s on %s: %s" % [pair[0], pair[1], look.current_animation() if look != null else "-"])
	return true


## The moonshiner (his jug in his right hand) wipes his sweat with his left: his
## gesture comes (its time brought to now) as his stand begins a new round, his
## right hand stays where his stand has it, his left goes up to his brow, his soles
## stay; then his stand again.
func test_a_gesture_now_and_then_the_held_arm_still() -> bool:
	var who := await _in_the_room(ResidentEvents.MOONSHINE)
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	check(look != null and not (look.call(&"gestures") as PackedStringArray).is_empty(), "control: the moonshiner's gestures")
	if look == null:
		return true
	var stand := look.current_animation()
	check(float(look.get(&"_gesture_left")) >= NEIGHBOUR_LOOK.GESTURE_SEC.x - 0.5, "40.8 his first gesture seconds away (%.1f s)" % float(look.get(&"_gesture_left")))
	look.set(&"_rng", _seeded(0))
	look.set(&"_gesture_left", 0.0)
	await physics_frames(2)
	check(look.current_action().is_empty(), "40.8 his gesture waits for his stand's new round")
	look.animation_player.seek(look.animation_player.current_animation_length - 0.05, true)
	await physics_frames(10)
	var gesture := look.current_action()
	check(gesture.ends_with("wiping_sweat_left") or gesture.ends_with("idle_look_around"), "40.8 his gesture now: %s" % gesture)
	var length := look.animation_player.get_animation(gesture).length if not gesture.is_empty() else 0.0
	var right_from := _relative(look, "mixamorig_RightHand")
	var right_most := 0.0
	var left_most := 0.0
	var left_from := _relative(look, "mixamorig_LeftHand")
	var feet := _feet_reads(look)
	for step in roundi(length * 20.0):
		await physics_frames(3)
		right_most = maxf(right_most, _relative(look, "mixamorig_RightHand").distance_to(right_from))
		left_most = maxf(left_most, _relative(look, "mixamorig_LeftHand").distance_to(left_from))
		_feet_read(look, feet)
	check(right_most <= 0.04, "40.8 the hand with his jug kept still through it: %.1f cm" % (right_most * 100.0))
	if gesture.ends_with("wiping_sweat_left"):
		check(left_most >= 0.25, "40.8 his left hand up to his brow: %.0f cm" % (left_most * 100.0))
	_check_feet(feet, "40.8 the moonshiner's gesture")
	await physics_frames(60)
	check_eq(look.current_animation(), stand, "40.8 back on his stand after it")
	return true


func _seeded(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng


## `bone_name` in his own frame (his node's), not the world's.
func _relative(look: CharacterVisual, bone_name: String) -> Vector3:
	return look.global_transform.affine_inverse() * _bone_at(look, bone_name)


func _feet_reads(_look: CharacterVisual) -> Dictionary:
	return {}


## His ankles now, in his own frame.
func _feet_read(look: CharacterVisual, feet: Dictionary) -> void:
	for bone_name in ["mixamorig_LeftFoot", "mixamorig_RightFoot"]:
		if not feet.has(bone_name):
			feet[bone_name] = []
		(feet[bone_name] as Array).append(_relative(look, bone_name))


## Each ankle put within FOOT_BAND of its mean on the floor, risen no more than FREE_FOOT.
func _check_feet(feet: Dictionary, what: String) -> void:
	check(not feet.is_empty(), "control: %s's feet read" % what)
	for bone_name: String in feet:
		var points: Array = feet[bone_name]
		var mean := Vector3.ZERO
		for p: Vector3 in points:
			mean += p
		mean /= float(points.size())
		var slide := 0.0
		var low := INF
		var high := -INF
		for p: Vector3 in points:
			slide = maxf(slide, Vector2(p.x - mean.x, p.z - mean.z).length())
			low = minf(low, p.y)
			high = maxf(high, p.y)
		check(slide <= FOOT_BAND, "%s: %s stays put (≤ 2 cm): %.1f cm" % [what, bone_name, slide * 100.0])
		check(high - low <= FREE_FOOT, "%s: %s rises ≤ 3.5 cm: %.1f cm" % [what, bone_name, (high - low) * 100.0])


## 40.9: the queue man's case hangs along his leg - its broad side along his front
## (the briefcase's model is broad along X: hung as it came, it faced his front).
func test_the_case_hangs_along_his_leg() -> bool:
	var who := await _in_the_room(ResidentEvents.QUEUE)
	var man: CharacterVisual = null
	for look in _looks(who):
		if String(look.model_name) == "queue_man":
			man = look
	var case := man.get_node_or_null(^"Held_case") as Node3D if man != null else null
	check(case != null and case.has_meta(NEIGHBOUR_LOOK.HELD_THINGS.MODEL_META), "control: the queue man's case, its model")
	if case == null:
		return true
	await physics_frames(10)
	var to_him := man.global_transform.affine_inverse()
	var box := AABB()
	var seen := false
	for node in case.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var part := (to_him * mesh.global_transform) * mesh.get_aabb()
		box = box.merge(part) if seen else part
		seen = true
	check(box.size.z > box.size.x * 1.8, "40.9 its broad side along his front: %.2f m along, %.2f across" % [box.size.z, box.size.x])
	# 40.10 with the queue (the lead after the frame «до»: the case under his open
	# fingers): his hand a fist round its handle, its top just over the fist's hole.
	var grip := man.skeleton.find_bone("mixamorig_RightGrip")
	check(grip >= 0, "40.10 his right hand a fist round its handle (its grip bone)")
	if grip >= 0:
		var drawn := [Vector3.INF]
		var read := func() -> void:
			drawn[0] = man.skeleton.global_transform * man.skeleton.get_bone_global_pose(grip).origin
		man.skeleton.skeleton_updated.connect(read)
		await physics_frames(3)
		man.skeleton.skeleton_updated.disconnect(read)
		var hole: Vector3 = drawn[0]
		var off := case.global_position.distance_to(hole + Vector3.UP * float(NEIGHBOUR_LOOK.HANG_IN_FIST[&"case"]))
		check(off <= 0.005, "40.10 its handle in his fist: %.1f cm off" % (off * 100.0))
	return true


## 40.11 «руки почти не касаются кота и не держат его»: her palms (each wrist the
## cat's share of the way to her middle finger's end) on the cat - its nearest
## vertex within PALM_ON of each (her right one was 7.5 cm off it), the cat before
## her, not in her (its nearest to her spine's line past her belly's ~10 cm).
const PALM_ON := 0.025


func test_the_granny_s_palms_on_her_cat() -> bool:
	var who := await _in_the_room(ResidentEvents.GRANNY)
	var look := who.get_node_or_null(^"Look") as CharacterVisual if who != null else null
	var cat := look.get_node_or_null(^"Held_cat") as Node3D if look != null else null
	var mesh := cat.get_node_or_null(^"Body/Skeleton/Mesh") as MeshInstance3D if cat != null else null
	check(mesh != null, "control: the granny's cat drawn")
	if mesh == null:
		return true
	await physics_frames(10)
	var points := PackedVector3Array()
	for surface in mesh.mesh.get_surface_count():
		for p: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			points.append(mesh.global_transform * p)
	for side in ["Left", "Right"]:
		var wrist := _bone_at(look, "mixamorig_%sHand" % side)
		var palm := wrist.lerp(_bone_at(look, "mixamorig_%sHandMiddle4" % side), NEIGHBOUR_LOOK.CAT_PALM)
		var near := INF
		for p in points:
			near = minf(near, p.distance_to(palm))
		check(near <= PALM_ON, "40.11 her %s palm on the cat: %.1f cm off" % [side.to_lower(), near * 100.0])
	var low := _bone_at(look, "mixamorig_Spine")
	var high := _bone_at(look, "mixamorig_Spine2")
	var into := INF
	for p in points:
		into = minf(into, p.distance_to(Geometry3D.get_closest_point_to_segment(p, low, high)))
	check(into >= 0.09, "40.11 the cat before her, not in her: %.1f cm from her spine's line" % (into * 100.0))
	return true
