## The polish tail (the lead after task 43; report 2026-12-10_autonomous: «Первый
## выход волны в комнате — 35–55 мс»; engineering.md §7): each wave's first enemy
## compiled the shaders its body's own materials wanted - its telegraph's, its
## flashes', the creep's danger red - since the wave before took the last of their
## kind with it; and every healer's aura ring a Shader of its own, compiled on its
## spawn. One of each now, kept for the game: two enemies share them, and they
## outlive every enemy (a window showed it; here a weakref proves it).
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")


## A creep built as EnemyWarmup builds one: its own _ready, no AI (no target here).
func _creep() -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.process_mode = Node.PROCESS_MODE_DISABLED
	add_node(creep)
	return creep


func test_a_wave_s_bodies_share_their_materials_and_keep_them() -> bool:
	var first := _creep()
	var second := _creep()
	await frames(2)
	var pairs := {
		"the telegraph's": [(first.get(&"telegraph") as Telegraph).material_override, (second.get(&"telegraph") as Telegraph).material_override],
		"the flash's": [first.get(&"_flash_material"), second.get(&"_flash_material")],
		"the danger red's": [first.get(&"_danger_material"), second.get(&"_danger_material")],
	}
	# The polish tail's second step: their spawn marks (spawn_in) one material too.
	first.spawn_in(1.0)
	second.spawn_in(1.0)
	var marks: Array = [first.find_child("SpawnMark", true, false), second.find_child("SpawnMark", true, false)]
	if marks[0] != null and marks[1] != null:
		pairs["the spawn mark's"] = [((marks[0] as MeshInstance3D).mesh as PrimitiveMesh).material, ((marks[1] as MeshInstance3D).mesh as PrimitiveMesh).material]
	else:
		check(false, "control: their spawn marks")
	marks.clear()
	var looks: Array = [first.find_child("Look", true, false), second.find_child("Look", true, false)]
	if looks[0] != null and looks[1] != null and (looks[0] as CharacterVisual).has_model():
		pairs["the look's flash"] = [looks[0].get(&"_flash_material"), looks[1].get(&"_flash_material")]
	else:
		check(false, "control: the creeps' looks drawn (models on)")
	var kept: Dictionary = {}
	for what: String in pairs:
		var pair: Array = pairs[what]
		check(pair[0] != null, "control: %s material" % what)
		check(pair[0] == pair[1], "§7 two creeps share %s material" % what)
		if pair[0] != null:
			kept[what] = weakref(pair[0])
	pairs.clear()
	looks.clear()
	first.free()
	second.free()
	await frames(2)
	for what: String in kept:
		check((kept[what] as WeakRef).get_ref() != null, "§7 %s material outlives the wave (its shader with it)" % what)
	return true


func test_the_aura_rings_share_their_shader() -> bool:
	var one := AuraLook.ring_mesh(2.0)
	var two := AuraLook.ring_mesh(3.0)
	var a := one.material_override as ShaderMaterial
	var b := two.material_override as ShaderMaterial
	check(a != null and b != null, "control: the rings' materials")
	if a == null or b == null:
		one.free()
		two.free()
		return true
	check(a != b, "each ring its own material (its radius, its cut)")
	check(a.shader == b.shader, "§7 one shader for every ring: compiled once, not on each healer's spawn")
	check_near(float(a.get_shader_parameter(&"radius_m")), 2.0, "its own radius")
	check_near(float(b.get_shader_parameter(&"radius_m")), 3.0, "the other's own")
	var shader: WeakRef = weakref(a.shader)
	one.free()
	two.free()
	a = null
	b = null
	check(shader.get_ref() != null, "§7 the ring's shader outlives the rings")
	return true
