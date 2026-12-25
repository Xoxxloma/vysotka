## Rules §8ш, the upper tiers' residents with implants of their own meshes (art/implants.gd): their lights and the
## deputy's failing signal a neutral white, whatever toon the scene puts on them; the signal still with the screen's
## glitches off; the accountant's chip held up before her through her stand; a light of his own no signal's colour, its
## axes the room's; the hologram's shader drawn before anybody meets him.
extends TestCase

const NEIGHBOUR_LOOK := preload("res://art/neighbour_look.gd")
const IMPLANTS := preload("res://art/implants.gd")
const FIGURE_LIGHT := preload("res://art/figure_light.gd")
const SOURCE := &"test_implants"
## A white with more colour than this reads as a signal (teal the hero's, red the enemies').
const NEUTRAL := 0.04
## A lamp's or a key's: barely cold.
const COLD := 0.1
const CAMERA_VIEW := preload("res://core/camera_view.gd")
## The figures of this file: tier 3's.
const OWN: Array[String] = ["chip_keeper", "deputy", "window_seven", "overtime_sleeper", "delivery_man"]
const BODY := "Mesh_0"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _look(model: String) -> CharacterVisual:
	var look := NEIGHBOUR_LOOK.make(model)
	add_node(look)
	await frames(3)
	return look


static func _meshes(look: Node, part: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in look.find_children(part, "MeshInstance3D", true, false):
		out.append(node as MeshInstance3D)
	return out


## `bone` as it is drawn, his modifiers' work in it (a modifier's pose is not in Skeleton3D's own after it).
func _worn(look: CharacterVisual, bone: String) -> Node3D:
	var mark := BoneAttachment3D.new()
	look.skeleton.add_child(mark)
	mark.bone_name = MixamoClip.BONE_PREFIX + bone
	return mark


func test_the_lights_and_the_hologram_stay_white_through_the_toons() -> bool:
	for model in OWN:
		var look := await _look(model)
		check(look.has_model(), "control: %s has a model of his own" % model)
		for mode: ArtToon.Mode in [ArtToon.Mode.BANDS, ArtToon.Mode.INK]:
			ArtToon.apply(look.model, mode)
			var lights := _meshes(look, "*Light")
			check(not lights.is_empty(), "%s: lights on the implants" % model)
			for mesh in lights:
				var paint := mesh.material_override as BaseMaterial3D
				check(paint != null and paint.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "%s %s: lit by itself" % [model, mesh.name])
				check(paint != null and paint.albedo_color.s < NEUTRAL, "%s %s: a neutral white" % [model, mesh.name])
			for mesh in _meshes(look, "Holo*"):
				var holo := mesh.material_override as ShaderMaterial
				check(holo != null and holo.shader == IMPLANTS.HOLO_SHADER, "%s %s: the hologram, no toon" % [model, mesh.name])
		look.queue_free()
	return true


func test_the_deputy_s_left_arm_and_half_face_are_the_hologram() -> bool:
	var look := await _look("deputy")
	var parts := _meshes(look, "Holo*")
	check(parts.size() >= 2, "§8ш: the arm and the face, %d parts" % parts.size())
	for mesh in parts:
		# His left at rest is the model's +X (Meshy's figures face +Z).
		check(mesh.mesh.get_aabb().get_center().x > 0.0, "%s: on his left" % mesh.name)
	return true


func test_the_chip_is_held_up_before_her_all_through_her_stand() -> bool:
	var look := await _look("chip_keeper")
	var hand := _worn(look, "RightHand")
	var elbow := _worn(look, "RightForeArm")
	var chest := _worn(look, "Spine2")
	for i in 5:
		await frames(12)
		var wrist := hand.global_position
		check(wrist.y > elbow.global_position.y, "her hand over her elbow, %.2f m" % wrist.y)
		check(wrist.y > look.global_position.y + look.height * 0.65, "at her chest or higher, %.2f m" % wrist.y)
		check((wrist - chest.global_position).dot(-look.global_basis.z) > 0.1, "before her")
	return true


func test_the_signal_is_still_with_the_glitches_off() -> bool:
	Tuning.add_modifier(SOURCE, &"psychosis/screen_glitch", Tuning.Op.SET, 0.0)
	var look := await _look("deputy")
	for mesh in _meshes(look, "Holo*"):
		var power: float = (mesh.material_override as ShaderMaterial).get_shader_parameter(&"power")
		check_eq(power, 0.0, "%s: nothing breaks nor runs" % mesh.name)
	return true


func test_a_light_of_his_own_is_no_signal() -> bool:
	for rig: StringName in FIGURE_LIGHT.RIGS:
		var light := FIGURE_LIGHT.make(rig)
		add_node(light)
		var lamps := light.find_children("*", "Light3D", true, false)
		check(not lamps.is_empty(), "%s: lamps" % rig)
		for lamp: Light3D in lamps:
			check(lamp.light_color.s < COLD, "%s: a neutral lamp" % rig)
		var toon: Dictionary[StringName, Variant] = {}
		FIGURE_LIGHT.set_toon(toon, rig)
		var key: Color = toon[&"key_color"]
		check(key.s < COLD, "%s: a neutral key" % rig)
	return true


func test_his_light_keeps_the_room_s_axes_as_he_turns() -> bool:
	var look := await _look("deputy")
	var lamp := look.find_children("*", "SpotLight3D", true, false)[0] as SpotLight3D
	var before := lamp.global_position - look.global_position
	look.rotation.y += PI * 0.5
	await frames(2)
	check((lamp.global_position - look.global_position).distance_to(before) < 0.01, "the lamp where it was")
	return true


func test_the_hologram_is_drawn_under_the_floor_before_he_is_met() -> bool:
	var holder := Node3D.new()
	add_node(holder)
	IMPLANTS.warm(holder, Vector3.ZERO)
	IMPLANTS.warm(holder, Vector3.ZERO)
	var shown := holder.find_children("*", "MeshInstance3D", true, false)
	check(shown.size() <= 1, "§11: once a game")
	for node in shown:
		check((node as MeshInstance3D).global_position.y < -1.0, "under the floor")
	await tree.create_timer(0.4, true, false, true).timeout
	check_eq(holder.find_children("*", "MeshInstance3D", true, false).size(), 0, "and gone")
	return true


## The highest point of `mesh` along `up`, each point by the bone that holds it most.
static func _top(mesh: MeshInstance3D, skeleton: Skeleton3D, up: Vector3) -> float:
	var held: Array[Transform3D] = []
	for bind in mesh.skin.get_bind_count():
		var bone := mesh.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
		held.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
	var arrays := mesh.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := roundi(float(bones.size()) / points.size())
	var top := -INF
	for i in points.size():
		var most := i * each
		for k in range(i * each, (i + 1) * each):
			most = k if weights[k] > weights[most] else most
		top = maxf(top, (held[bones[most]] * points[i]).dot(up))
	return top


func test_his_height_is_his_body_s_whatever_stands_over_it() -> bool:
	for model in OWN:
		var look := await _look(model)
		var body := _meshes(look, BODY)[0]
		var tall := (ArtModel.skin_offset(body) * body.mesh.get_aabb()).size.y * look.model.scale.y
		check_near(tall, look.height, "%s: his body his height, his implants over it" % model, 0.03)
		look.queue_free()
	return true


func test_the_talk_s_hint_stands_over_his_implants() -> bool:
	# Up on the game's screen: the camera looks down from the south.
	var up := Vector3.UP.rotated(Vector3.RIGHT, -deg_to_rad(CAMERA_VIEW.PITCH_DEG))
	for model in OWN:
		var him := Resident.new().setup(StringName(model), model, [], null)
		add_node(him)
		var look := him.get_node(^"Look") as CharacterVisual
		look.face(Vector3.BACK)
		await frames(20)
		var hint := him.get_node(^"Hint") as Label3D
		var foot := hint.global_position.dot(up) - hint.font_size * hint.pixel_size * 0.5
		var top := -INF
		# As he is drawn: his modifiers' work is in the bones only while their skeleton tells of it.
		await look.skeleton.skeleton_updated
		for mesh in _meshes(look, "*"):
			if String(mesh.name) != BODY and mesh.skin != null:
				top = maxf(top, _top(mesh, look.skeleton, up))
		check(foot > top, "%s: the hint's foot at %.2f m over his top at %.2f m on the screen" % [model, foot, top])
		check((him.get_node(^"Name") as Label3D).position.y > hint.position.y, "%s: his name over it" % model)
		him.queue_free()
	return true


func test_the_young_face_on_the_screen_is_a_picture_without_colour() -> bool:
	var look := await _look("window_seven")
	ArtToon.apply(look.model, ArtToon.Mode.INK)
	var screens := _meshes(look, "*Screen")
	check_eq(screens.size(), 1, "§8ш: one screen over her")
	var paint := screens[0].material_override as BaseMaterial3D
	check(paint != null and paint.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "lit by itself")
	check(paint != null and paint.albedo_texture != null, "her picture on it")
	if paint == null or paint.albedo_texture == null:
		return true
	var picture := paint.albedo_texture.get_image()
	if picture.is_compressed():
		picture.decompress()
	var most := 0.0
	for x in range(0, picture.get_width(), 16):
		for y in range(0, picture.get_height(), 16):
			var dot := picture.get_pixel(x, y)
			most = maxf(most, maxf(dot.r, maxf(dot.g, dot.b)) - minf(dot.r, minf(dot.g, dot.b)))
	check(most < 0.08, "white and grey only, %.2f of colour" % most)
	return true


func test_the_sleeper_types_in_the_air_his_head_fallen_aside() -> bool:
	var look := await _look("overtime_sleeper")
	var hips := _worn(look, "Hips")
	var neck := _worn(look, "Neck")
	var crown := _worn(look, "HeadTop_End")
	var calls := _meshes(look, "*Call?Light")
	check(calls.size() > 1, "control: a row of call lights")
	var lit: Dictionary[String, bool] = {}
	for side: String in ["Left", "Right"]:
		var hand := _worn(look, side + "Hand")
		var elbow := _worn(look, side + "ForeArm")
		var low := INF
		var high := -INF
		for i in 60:
			await frames(2)
			low = minf(low, hand.global_position.y)
			high = maxf(high, hand.global_position.y)
			lit[str(calls.map(func(one: MeshInstance3D) -> bool: return one.visible))] = true
		check(low > hips.global_position.y - 0.05, "%s hand held up, %.2f m" % [side, low])
		check((hand.global_position - elbow.global_position).dot(-look.global_basis.z) > 0.1, "%s forearm before him" % side)
		check(high - low > 0.01, "%s hand types, %.3f m" % [side, high - low])
	var aside := absf((crown.global_position - neck.global_position).normalized().dot(look.global_basis.x))
	check(aside > 0.25, "his head aside, %.2f" % aside)
	check(lit.size() > 1, "the calls wink")
	return true


func test_the_delivery_man_s_legs_step_by_themselves_and_come_back() -> bool:
	var look := await _look("delivery_man")
	var feet: Array[Node3D] = [_worn(look, "LeftFoot"), _worn(look, "RightFoot")]
	var low: Array[float] = [INF, INF]
	var high: Array[float] = [-INF, -INF]
	var both := 0
	var rest: Array[float] = []
	await frames(2)
	for i in 150:
		await frames(2)
		for k in 2:
			low[k] = minf(low[k], feet[k].global_position.y)
			high[k] = maxf(high[k], feet[k].global_position.y)
		rest.append(minf(feet[0].global_position.y, feet[1].global_position.y))
	for k in 2:
		check(high[k] - low[k] > 0.08, "§8ш: foot %d lifted, %.2f m" % [k, high[k] - low[k]])
	for at in rest:
		both += 1 if at > maxf(low[0], low[1]) + 0.05 else 0
	check_eq(both, 0, "one foot always on the floor")
	return true
