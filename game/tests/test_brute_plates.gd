## Rules §8г.7 (task 12, the author: «пластины отдельно да», «с ржавчиной»;
## R-63: five): the brute's armour is five steel plates of their own model on
## its bones - the chest and the belly on its spine, the pads on its arms, the
## bracer on its left forearm (none on the right: the piston); a blow of the
## fists flashes them; broken, they leave its bones, fly as wreckage, lie, and
## are gone in 3-4 s. The sheen that stood in for them is gone (§8г.8).
extends TestCase

const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_brute_plates"
const BONES: Array[String] = ["mixamorig_Spine2", "mixamorig_Spine1", "mixamorig_RightArm", "mixamorig_LeftArm", "mixamorig_LeftForeArm"]


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func _brute() -> Brute:
	Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET))
	Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 0.0)
	Guards.new_run()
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
	check(armor.is_word_shown(), "«БРОНЯ» stays")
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
	await seconds(BruteArmor.FLY_SEC)
	check(plates.all(func(plate: Variant) -> bool: return not is_instance_valid(plate) or not (plate as Node3D).is_visible_in_tree()), "§8г.7 the wreckage gone in 3-4 s")
	check_eq(armor.flying(), 0, "nothing left flying")
	return true
