## Rules §8ш.2: a neighbour's chip blinks a small patch of static at his temple - every neighbour's, no enemy's, in
## short blinks with long dark between, by the knobs fx/chip_*; psychosis never turns it.
extends TestCase

const SOURCE := &"test_chip_fault"
const NEIGHBOUR_LOOK := preload("res://art/neighbour_look.gd")
const STATIC := preload("res://art/static_look.gd")
const PATCHES := "Patch"
## The patch from the head bone at most, metres: on his head whatever the model.
const HEAD_REACH := 0.3
const FPS := 60.0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	STATIC.set_power(0.0)
	super()


func _neighbour(model: String) -> CharacterVisual:
	var look := NEIGHBOUR_LOOK.make(model)
	add_node(look)
	return look


static func _patches(root: Node) -> Array[Node]:
	return root.find_children(PATCHES, "Sprite3D", true, false)


static func _power_of(material: ShaderMaterial) -> float:
	var power: float = material.get_shader_parameter(&"power")
	return power


## `patch` watched for `long` seconds: [the share of it lit, the times it lit up].
func _watch(patch: Sprite3D, long: float) -> Array[float]:
	var lit := 0
	var times := 0
	var was := false
	var steps := roundi(long * FPS)
	for i in steps:
		(patch.get_parent() as Node)._process(1.0 / FPS)
		lit += 1 if patch.visible else 0
		times += 1 if patch.visible and not was else 0
		was = patch.visible
	return [float(lit) / float(steps), float(times)]


func test_every_neighbour_wears_it_at_his_temple() -> bool:
	var models: Array[String] = []
	for id in ResidentEvents.ids():
		var one := ResidentEvents.def(id)
		for model: String in [one.model] + one.companions:
			if model != "" and not models.has(model):
				models.append(model)
	for model in models:
		var look := _neighbour(model)
		await frames(2)
		if not look.has_model():
			check(false, "control: %s has his model" % model)
			continue
		var found := _patches(look)
		if NEIGHBOUR_LOOK.NO_CHIP_PATCH.has(model):
			check_eq(found.size(), 0, "§8ш.2 %s: his implants show the fault, no patch over them" % model)
			look.queue_free()
			continue
		check_eq(found.size(), 1, "§8ш.2 %s: one patch" % model)
		if found.is_empty():
			continue
		var skeleton := look.skeleton
		var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_Head"))
		var off := (found[0] as Sprite3D).global_position - head.origin
		check(off.length() > 0.05 and off.length() < HEAD_REACH, "§8ш.2 %s: on his head, %.2f m off its bone" % [model, off.length()])
		look.queue_free()
	return true


func test_no_enemy_wears_it() -> bool:
	for scene: String in ["creep", "courier"]:
		var enemy := (load("res://enemies/%s.tscn" % scene) as PackedScene).instantiate()
		add_node(enemy)
		await frames(2)
		check_eq(_patches(enemy).size(), 0, "§8ш.2 the %s's chip works: no patch" % scene)
		enemy.queue_free()
	return true


func test_short_blinks_long_dark_by_the_knobs() -> bool:
	var look := _neighbour("granny")
	await frames(2)
	var patch := _patches(look)[0] as Sprite3D
	var usual := _watch(patch, 60.0)
	check(usual[1] > 0.0, "it blinks")
	check(usual[0] < 0.3, "dark most of the time: lit %.0f %%" % (usual[0] * 100.0))
	Tuning.add_modifier(SOURCE, &"fx/chip_pause", Tuning.Op.MUL, 3.0)
	_watch(patch, 10.0)
	var rare := _watch(patch, 60.0)
	check(rare[1] > 0.0 and rare[1] < usual[1] * 0.7, "a longer fx/chip_pause: %d blinks a minute after %d" % [int(rare[1]), int(usual[1])])
	var wide := patch.pixel_size
	Tuning.add_modifier(SOURCE, &"fx/chip_size", Tuning.Op.MUL, 2.0)
	_watch(patch, 20.0)
	check_near(patch.pixel_size, wide * 2.0, "fx/chip_size twice: twice as wide", 0.0001)
	Tuning.add_modifier(SOURCE, &"fx/chip_size", Tuning.Op.SET, 0.0)
	_watch(patch, 20.0)
	check_eq(_watch(patch, 30.0)[1], 0.0, "fx/chip_size 0: none")
	return true


func test_its_grain_its_own_its_shader_the_warmed_one() -> bool:
	var look := _neighbour("granny")
	await frames(2)
	var worn := (_patches(look)[0] as Sprite3D).material_override as ShaderMaterial
	var before := _power_of(worn)
	var hero_s := STATIC.picture_material(PlaceholderTexture2D.new())
	STATIC.set_power(100.0)
	check(_power_of(hero_s) > before, "control: the hero's static harsher at psychosis 100")
	check_eq(_power_of(worn), before, "§8ш.2 the chip's never by psychosis")
	check_eq(worn.shader, hero_s.shader, "§11.1 the shader the run's start warms")
	return true
