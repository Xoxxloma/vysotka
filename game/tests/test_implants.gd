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
	for model: String in ["chip_keeper", "deputy"]:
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
