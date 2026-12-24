## The Conductor on his model (docs/tasks/115_conductor_fight.md): six batons in three pairs that go out from the
## top down and light one by one for the forte, a dark hand hangs, each blow has a pose of its own, a wave is shown by
## the hand it comes from, the tailcoat hangs on no hand and no shin, his end snaps the last baton.
extends TestCase

const LOOK := preload("res://art/conductor_look.gd")
const QA := preload("res://tests/qa/test_qa_colors.gd")
const SCENE := preload("res://enemies/conductor.tscn")
const BLOWS: Array[LOOK.Pose] = [
	LOOK.Pose.LUNGE, LOOK.Pose.CADENZA, LOOK.Pose.FORTE, LOOK.Pose.WAVE, LOOK.Pose.FANFARE, LOOK.Pose.TIMPANI,
]
const TOP_LEFT := 0
const TOP_RIGHT := 1
## As tall as he is in his scene: over the other bosses (the Trio 2.9 m).
const HEIGHT := 3.2
## The distances below are said at 2 m of height.
const GROWN := HEIGHT / 2.0
## A pose is reached well inside the shortest warning (the lunge's 0.6 s).
const WARNING := 0.6


func _stage() -> LOOK:
	var enemy := SCENE.instantiate() as Conductor
	enemy.set_physics_process(false)
	add_node(enemy)
	await frames(3)
	return enemy.get_node(^"Visual/Look") as LOOK


## The baton's end of each of the six, in his own frame: x to his right, y up, z behind him.
func _ends(look: LOOK) -> Array[Vector3]:
	var frame := (look.get_parent() as Node3D).global_transform.affine_inverse()
	var out: Array[Vector3] = []
	for tip in look.batons.tips:
		out.append(frame * tip.global_position)
	return out


func _burning(look: LOOK) -> Array[bool]:
	var out: Array[bool] = []
	for tip in look.batons.tips:
		var burning := tip.material_override as ShaderMaterial
		out.append(burning != null and QA.signal_of(burning.get_shader_parameter(&"color") as Color) == QA.RED)
	return out


func test_he_stands_on_his_model_lined_red() -> bool:
	var look := await _stage()
	check(look.has_model(), "on his model")
	check(EnemyLine.is_lined(look.model), "lined red")
	var fresh := (load(ArtModel.character_path(&"conductor")) as PackedScene).instantiate() as Node3D
	check_near(ArtModel.bounds(fresh).size.y * look.model.scale.y, HEIGHT, "his height, his raised arms no part of it", 0.1)
	fresh.free()
	check(look.arms != null and look.batons != null and look.coat != null, "his arms, his batons, his coat")
	check_eq(look.batons.tips.size(), 6, "six batons")
	for rod in look.batons.rods:
		check(rod.material_override != null and rod.material_override.next_pass == null, "%s: no red line on a baton" % rod.name)
	return true


func test_the_pairs_go_out_from_the_top_down() -> bool:
	var look := await _stage()
	for pairs: int in [3, 2, 1, 0]:
		look.set_pairs(pairs)
		var burning := _burning(look)
		for index in burning.size():
			check_eq(burning[index], floori(index / 2.0) >= 3 - pairs, "%d pairs burn: baton %d" % [pairs, index])
	return true


func test_a_hand_with_its_light_out_hangs() -> bool:
	var look := await _stage()
	look.set_pairs(3)
	await seconds(WARNING)
	var before := _ends(look)
	look.set_pairs(2)
	await seconds(WARNING)
	var after := _ends(look)
	for index: int in [TOP_LEFT, TOP_RIGHT]:
		check(after[index].y < before[index].y - 0.8 * GROWN, "the top baton %d down: %.2f from %.2f" % [index, after[index].y, before[index].y])
	return true


func test_the_forte_lights_them_one_by_one() -> bool:
	var look := await _stage()
	look.pose(LOOK.Pose.FORTE, 1.4)
	for count in 7:
		look.set_batons(count)
		check_eq(_burning(look).count(true), count, "%d batons burn" % count)
	await seconds(WARNING)
	for end in _ends(look):
		check(end.y > HEIGHT * 0.75, "every baton up: %.2f" % end.y)
	return true


func test_each_blow_has_a_pose_of_its_own() -> bool:
	var look := await _stage()
	var seen: Dictionary[LOOK.Pose, Array] = {}
	for kind in BLOWS:
		look.pose(kind, WARNING, 1)
		await seconds(WARNING)
		seen[kind] = _ends(look)
	for index in BLOWS.size():
		for other in range(index + 1, BLOWS.size()):
			var apart := 0.0
			for baton in 6:
				var one: Vector3 = seen[BLOWS[index]][baton]
				var two: Vector3 = seen[BLOWS[other]][baton]
				apart = maxf(apart, one.distance_to(two))
			check(apart > 0.5 * GROWN, "poses %d and %d differ: %.2f m" % [BLOWS[index], BLOWS[other], apart])
	return true


func test_a_wave_is_shown_by_the_hand_it_comes_from() -> bool:
	var look := await _stage()
	look.pose(LOOK.Pose.WAVE, 1.0, -1)
	await seconds(WARNING)
	check(_ends(look)[TOP_LEFT].x < -0.9 * GROWN, "from his left: the left hand out: %.2f" % _ends(look)[TOP_LEFT].x)
	check(_ends(look)[TOP_RIGHT].x < 0.9 * GROWN, "the right one is not")
	look.pose(LOOK.Pose.WAVE, 1.0, 1)
	await seconds(WARNING)
	check(_ends(look)[TOP_RIGHT].x > 0.9 * GROWN, "from his right: the right hand out: %.2f" % _ends(look)[TOP_RIGHT].x)
	check(_ends(look)[TOP_LEFT].x > -0.9 * GROWN, "the left one is not")
	return true


func test_the_lunge_puts_every_baton_to_one_point_ahead() -> bool:
	var look := await _stage()
	look.pose(LOOK.Pose.LUNGE, WARNING)
	await seconds(WARNING)
	look.strike(0.3)
	await seconds(0.2)
	var ends := _ends(look)
	var middle := Vector3.ZERO
	for end in ends:
		middle += end / 6.0
	check(middle.z < -0.6 * GROWN, "ahead of him: %.2f" % middle.z)
	for end in ends:
		check(end.distance_to(middle) < 0.35 * GROWN, "to one point: %.2f m off" % end.distance_to(middle))
	return true


func test_the_coat_hangs_on_no_hand_and_no_shin() -> bool:
	var look := await _stage()
	var held := 0
	for mesh in look.body_meshes():
		if mesh.skin == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			held += _coat_points(mesh, surface)
	check(held > 500, "control: the coat's points read: %d" % held)
	return true


## The points of a surface the coat's bones hold; none of them is held by an arm or a leg under the knee too.
func _coat_points(mesh: MeshInstance3D, surface: int) -> int:
	var arrays := mesh.mesh.surface_get_arrays(surface)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := floori(float(bones.size()) / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	var coat := 0
	var torn := 0
	for start in range(0, bones.size(), each):
		var names := ""
		for step in each:
			if weights[start + step] > 0.01:
				names += " " + mesh.skin.get_bind_name(bones[start + step])
		if not names.contains("Coat"):
			continue
		coat += 1
		if names.contains("Hand") or names.contains("Arm") or names.contains("Foot") or names.contains("Leg"):
			torn += int(not names.contains("UpLeg") or names.contains("Hand") or names.contains("Arm"))
	check_eq(torn, 0, "%s: the coat's points a hand or a shin draws" % mesh.name)
	return coat


func test_his_end_breaks_the_last_baton_and_he_sinks() -> bool:
	var look := await _stage()
	look.set_pairs(1)
	var head := look.skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	var stood := (look.skeleton.global_transform * look.skeleton.get_bone_global_pose(head)).origin.y
	look.break_last(0.3)
	check_eq(_burning(look).count(true), 0, "every light out")
	check_eq(look.batons.tips.filter(func(tip: MeshInstance3D) -> bool: return not tip.visible).size(), 1, "one baton snapped")
	await seconds(1.6)
	var now := (look.skeleton.global_transform * look.skeleton.get_bone_global_pose(head)).origin.y
	check(now < stood - 0.3 * GROWN, "he sinks: %.2f from %.2f" % [now, stood])
	return true
