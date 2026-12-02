## Rules §8г.8 (task 12, the author's playtest: «броня выглядит плохо»): till
## the plates' models (§8г.7) the stub's plates are hidden and the armoured
## brute shines as steel - its model drawn once more in a sheen (SkinShell); a
## blow of the fists flashes it, broken it goes out. The flash, «БРОНЯ» and the
## hint stay (test_guards).
extends TestCase

const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_brute_sheen"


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


func test_the_stub_hidden_and_the_body_in_steel() -> bool:
	var brute := _brute()
	await frames(BruteArmor.SHEEN_WAIT_FRAMES + 4)
	var armor := brute.armor()
	check(armor != null and armor.is_intact(), "control: armoured in the loop")
	check(not BruteArmor.SHOW_PLATES, "§8г.8 the stub's plates are not shown")
	check_eq(armor.plates().size(), 4, "they stay, for the plates' models")
	check(armor.plates().all(func(plate: MeshInstance3D) -> bool: return not plate.is_visible_in_tree()), "§8г.8 none of them seen")
	var sheen := armor.sheen()
	check(not sheen.is_empty(), "§8г.8 the sheen of steel on it")
	check(armor.is_shining(), "shining")
	check_near(armor.sheen_power(), 1.0, "as it holds", 0.0001)
	var look := SkinShell.look_of(brute)
	if look != null and look.has_model():
		var own := look.model.find_children("*", "MeshInstance3D", true, false).filter(func(mesh: Node) -> bool: return not SkinShell.is_shell(mesh))
		check_eq(sheen.size(), own.size(), "a copy of each mesh of the model, none of a plate")
		for mesh in sheen:
			check(mesh.skin != null or mesh.skeleton != NodePath(), "%s skinned to the model's bones" % mesh.name)
	for mesh in sheen:
		check(mesh.has_meta(BruteArmor.SHEEN_META) and SkinShell.is_shell(mesh), "marked")
		var material := mesh.material_override as ShaderMaterial
		check(material != null, "its own material")
		if material != null:
			var steel: Color = material.get_shader_parameter(&"steel")
			check(steel.is_equal_approx(BruteArmor.COLOR), "the steel's grey, no signal colour")
	return true


func test_a_blow_flashes_it_and_broken_it_goes_out() -> bool:
	var brute := _brute()
	await frames(BruteArmor.SHEEN_WAIT_FRAMES + 4)
	var armor := brute.armor()
	_hit(brute, 4.0, HitInfo.KIND_MELEE)
	check_near(armor.sheen_power(), BruteArmor.SHEEN_FLASH, "a blow of the fists: the flash", 0.0001)
	check(armor.is_word_shown(), "«БРОНЯ» stays")
	await seconds(Guards.FLASH_SEC + 0.1)
	check_near(armor.sheen_power(), 1.0, "and back", 0.0001)
	_hit(brute, 10.0, HitInfo.KIND_DRUM, &"wave")
	check(not armor.is_intact(), "control: a shot breaks it")
	await seconds(BruteArmor.SHEEN_FADE_SEC * 0.5)
	var half := armor.sheen_power()
	check(half > 0.0 and half < 1.0, "going out: %.2f" % half)
	await seconds(BruteArmor.SHEEN_FADE_SEC)
	check(not armor.is_shining() and armor.sheen().is_empty(), "§8г.8 broken: the sheen gone")
	return true


func test_no_sheen_out_of_the_loop_nor_on_a_creep() -> bool:
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(null, null)
	add_node(brute)
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(3.0, 0.0, 0.0)
	add_node(creep)
	await frames(BruteArmor.SHEEN_WAIT_FRAMES + 4)
	check(brute.armor() == null, "control: out of the loop no armour")
	for enemy: Node in [brute, creep]:
		var shells := enemy.find_children("*", "MeshInstance3D", true, false).filter(func(mesh: Node) -> bool: return mesh.has_meta(BruteArmor.SHEEN_META))
		check(shells.is_empty(), "%s: no sheen" % enemy.name)
	return true
