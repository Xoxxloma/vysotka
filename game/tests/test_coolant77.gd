## Task 77.6 (docs/tasks/77_playtest_task76.md; the author: «проп охлаждения в игре увы
## смотрится плохо, толи жидкость внутри не видна толи ее и нет и она запеклась на этапе 3д -
## но все такие же водопроводные трубы»): the coolant's model has its liquid only painted, so
## the game draws it - its tubes glass round a glowing liquid with bubbles (art/coolant_look.gd).
## Its light the institution's cold white, no hue of a signal (tier3.md §4: saturation no more
## than 0.05; art bible §2: no blue, no teal, no red on the world's things).
extends TestCase

const SHADER := preload("res://art/coolant.gdshader")


func _kit() -> Node3D:
	var kit: Node3D = Kit.make("bureau_coolant", 7706)
	add_node(kit)
	return kit


func test_its_tubes_hold_a_liquid() -> bool:
	var kit := _kit()
	await frames(1)
	var drawn := 0
	var plain := 0
	var tubes: MeshInstance3D = null
	for node in kit.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not String(kit.get_path_to(mesh)).begins_with("Tubes"):
			continue
		tubes = mesh
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			if material is ShaderMaterial and (material as ShaderMaterial).shader == SHADER:
				drawn += 1
			else:
				plain += 1
	check(tubes != null, "control: the coolant's model")
	check(drawn > 0, "its tubes drawn with the liquid: %d surfaces" % drawn)
	check_eq(plain, 0, "no surface of it left as painted")
	return true


func test_its_liquid_is_cold_white() -> bool:
	var kit := _kit()
	await frames(1)
	var colours: Array[Color] = []
	for node in kit.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as ShaderMaterial
			if material != null and material.shader == SHADER:
				colours.append(material.get_shader_parameter(&"liquid"))
	check(not colours.is_empty(), "control: its liquid")
	for colour in colours:
		check(colour.s <= 0.05, "cold white, no hue: saturation %.3f" % colour.s)
		check(colour.v >= 0.8, "a light: value %.2f" % colour.v)
	return true
