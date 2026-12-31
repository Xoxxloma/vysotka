## Rules §8г.7, §8г.8: the brute's armour is five steel plates of their own model on its bones (none on the right forearm: the piston);
## a fists' blow flashes them; broken, they leave its bones, fly as wreckage, lie, and are gone in 3-4 s. Steel by its
## glints, never a fill (§8г.7), its cracks (§8яд.5) steady: nothing on them blinks.
extends TestCase

const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_brute_plates"
const BONES: Array[String] = ["mixamorig_Spine2", "mixamorig_Spine1", "mixamorig_RightArm", "mixamorig_LeftArm", "mixamorig_LeftForeArm"]


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func _brute() -> Brute:
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(null, null)
	brute.position = Vector3(0.0, 0.0, -3.0)
	add_node(brute)
	return brute


func _hit(enemy: Enemy, amount: float, kind: StringName, tag: StringName = &"") -> void:
	enemy.hurtbox.take_hit(HitInfo.make(amount, kind, null, Vector3.ZERO, 0.0, tag))


func test_five_plates_on_its_bones() -> bool:
	check(ResourceLoader.exists(BruteArmor.PLATES_MODEL), "§8г.7 the plates' model is there")
	var brute := _brute()
	await frames(BruteArmor.MODEL_WAIT_FRAMES + 4)
	var armor := brute.armor()
	check(armor != null and armor.is_intact(), "control: armoured in the loop")
	var plates := armor.plates()
	check_eq(plates.size(), 5, "R-63 five plates")
	check(armor.on_bones(), "§8г.7 on the bones of its model")
	var bones: Array[String] = []
	for plate in plates:
		check(plate.is_visible_in_tree(), "%s seen" % plate.name)
		var place := plate.get_parent() as BoneAttachment3D
		check(place != null, "%s on a bone" % plate.name)
		if place != null:
			bones.append(place.bone_name)
		check(not plate.find_children("*", "MeshInstance3D", true, false).is_empty() or plate is MeshInstance3D, "%s has its mesh" % plate.name)
	for bone in BONES:
		check(bones.has(bone), "§8г.7 a plate on %s" % bone)
	check(not bones.has("mixamorig_RightForeArm") and not bones.has("mixamorig_RightHand"), "none on the piston's arm")
	check(armor.sheen().is_empty() and not armor.is_shining(), "§8г.8 the sheen gone with the plates")
	# As the body: on the characters' layer (the spot never paints them) and culled
	# by the drawn body (test_character_visual's rules for every mesh of a model).
	for plate in plates:
		for mesh: MeshInstance3D in plate.find_children("*", "MeshInstance3D", true, false) + ([plate] if plate is MeshInstance3D else []):
			check_eq(mesh.layers, 1 << (CharacterVisual.CHARACTER_LAYER - 1), "%s on the characters' layer" % plate.name)
			check(mesh.custom_aabb.has_volume(), "%s culled by the body's box" % plate.name)
	return true


func test_a_blow_flashes_them_and_broken_they_fly_and_go() -> bool:
	var brute := _brute()
	await frames(BruteArmor.MODEL_WAIT_FRAMES + 4)
	var armor := brute.armor()
	var plates: Array = armor.plates()
	_hit(brute, 4.0, HitInfo.KIND_MELEE)
	check(armor.is_flashing(), "a blow of the fists: the plates flash")
	await seconds(Guards.FLASH_SEC + 0.1)
	check(not armor.is_flashing(), "and back")
	var model := SkinShell.look_of(brute).model if SkinShell.look_of(brute) != null else null
	_hit(brute, 10.0, HitInfo.KIND_DRUM, &"wave")
	check(not armor.is_intact(), "control: a shot breaks it")
	check(armor.plates().is_empty(), "off the bones at once")
	await seconds(0.6)
	var flown := plates.filter(func(plate: Variant) -> bool: return is_instance_valid(plate) and not brute.is_ancestor_of(plate) and (plate as Node3D).is_visible_in_tree())
	check_eq(flown.size(), plates.size(), "§8г.7 every plate off its bones, flying, seen")
	if model != null:
		check(is_instance_valid(model) and SkinShell.look_of(brute).model == model, "§8г.7 the brute stays in its own model")
	await seconds(3.5)
	check(plates.all(func(plate: Variant) -> bool: return not is_instance_valid(plate) or not (plate as Node3D).is_visible_in_tree()), "§8г.7 the wreckage gone in 3-4 s")
	return true


## The rim and the steel's light go by the plates' normals: without them a plate is one flat grey patch.
func test_the_plates_have_their_normals() -> bool:
	var brute := _brute()
	await frames(BruteArmor.MODEL_WAIT_FRAMES + 4)
	for plate in brute.armor().plates():
		for mesh in _meshes(plate):
			for surface: int in mesh.mesh.get_surface_count():
				var normals: Variant = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_NORMAL]
				check(normals is PackedVector3Array, "%s has its normals" % plate.name)
				if normals is PackedVector3Array:
					var bad := Array(normals as PackedVector3Array).filter(func(normal: Vector3) -> bool: return absf(normal.length() - 1.0) > 0.05)
					check(bad.is_empty(), "%s: every normal of length 1, not so %d" % [plate.name, bad.size()])
	return true


## Two see-through sheets over one plate at one priority swap from frame to frame: whatever lies over the steel (the
## flash, the cracks of each stage) is drawn after its rim, on him and on the floor.
func test_the_cracks_never_blink_through_the_rim() -> bool:
	var brute := _brute()
	await frames(BruteArmor.MODEL_WAIT_FRAMES + 4)
	var armor := brute.armor()
	var plates := armor.plates()
	_check_over_the_rim(plates, "", false)
	_hit(brute, 0.1, HitInfo.KIND_MELEE)
	check(armor.is_flashing(), "control: the plates flash")
	_check_over_the_rim(plates, "the flash", true)
	for stage: int in [1, 2]:
		while armor.is_intact() and armor.crack_stage() < stage:
			_hit(brute, 0.1, HitInfo.KIND_MELEE)
		await seconds(Guards.FLASH_SEC + 0.1)
		check_eq(armor.crack_stage(), stage, "control: cracked")
		_check_over_the_rim(plates, "the cracks %d" % stage, true)
	_hit(brute, 0.1, HitInfo.KIND_DRUM, &"wave")
	check(not armor.is_intact(), "control: broken")
	_check_over_the_rim(plates, "the wreckage's cracks", true)
	return true


## On him the armour is as light as its rim (told from his dark body); on the floor it is dark steel, light at its edges.
func test_off_him_a_plate_is_dark_steel_with_a_light_edge() -> bool:
	var brute := _brute()
	await frames(BruteArmor.MODEL_WAIT_FRAMES + 4)
	var plates := brute.armor().plates()
	for mesh in _all_meshes(plates):
		check_near(_fill(mesh), 1.0, "worn: light all over", 0.001)
	_hit(brute, 0.1, HitInfo.KIND_DRUM, &"wave")
	for mesh in _all_meshes(plates):
		check_near(_fill(mesh), 0.0, "off him: light at the edges alone", 0.001)
	return true


func _meshes(plate: Node3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	found.assign(plate.find_children("*", "MeshInstance3D", true, false))
	if plate is MeshInstance3D:
		found.append(plate as MeshInstance3D)
	return found


func _all_meshes(plates: Array[Node3D]) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for plate in plates:
		found.append_array(_meshes(plate))
	return found


func _rim_of(mesh: MeshInstance3D) -> ShaderMaterial:
	return mesh.get_active_material(0).next_pass as ShaderMaterial


func _fill(mesh: MeshInstance3D) -> float:
	var fill: Variant = _rim_of(mesh).get_shader_parameter(&"fill")
	if fill is float:
		return fill
	return -1.0


func _check_over_the_rim(plates: Array[Node3D], what: String, covered: bool) -> void:
	for mesh in _all_meshes(plates):
		var rim := _rim_of(mesh)
		check(rim != null, "%s has its rim" % mesh.name)
		check_eq(mesh.material_overlay != null, covered, "control: %s over %s" % [what, mesh.name])
		if rim != null and mesh.material_overlay != null:
			check(mesh.material_overlay.render_priority > rim.render_priority, "%s drawn after the rim on %s" % [what, mesh.name])
