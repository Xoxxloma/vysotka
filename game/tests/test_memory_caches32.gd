## Tech pass T5b (docs/tasks/32_tech_pass.md; the lead): the game's caches of
## materials kept every model they ever met. PropLight's lifted and dimmed copies
## were kept by the source material's id - a prop's model read again (its scene
## let go) made a new copy each time, the old one holding its pictures for the
## run; Toon kept every toon it made (for the knobs) and with it the mipmapped
## pictures. Now PropLight keys a copy by the material's slot (the model's file,
## the mesh's path in it, the surface) while the surface wears its model's own,
## and ArtToon holds its toons weakly; EnemyLine (polish backlog 26) its lined
## toons too, each one's copy in its metadata. The look the same: the lifted and the
## dimmed apart, a material put on at run time its own copy, the knobs reach
## every toon still worn.
extends TestCase

const SOURCE := &"test_memory_caches32"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## A prop's model wearing its own material, not read yet: [its path, the scene]
## (the props of art/props/; the obstacles' few are read by the time the test runs).
func _prop() -> Array:
	for name in DirAccess.get_directories_at("res://art/props"):
		var path := "res://art/props/%s/model.glb" % name
		if not ResourceLoader.exists(path) or ResourceLoader.has_cached(path):
			continue
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		var model := scene.instantiate()
		var mesh := _first_mesh(model)
		var own := mesh != null and mesh.mesh.surface_get_material(0) == mesh.get_active_material(0) and not model.scene_file_path.is_empty()
		model.free()
		if own:
			return [path, scene]
	return []


func _first_material(model: Node) -> StandardMaterial3D:
	var mesh := _first_mesh(model)
	return mesh.get_active_material(0) as StandardMaterial3D if mesh != null else null


func _first_mesh(model: Node) -> MeshInstance3D:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.mesh.get_surface_count() > 0 and mesh.get_active_material(0) is StandardMaterial3D:
			return mesh
	return null


func test_a_model_read_again_finds_its_lifted_copy() -> bool:
	var found := _prop()
	check(not found.is_empty(), "control: a prop's model wearing its own material")
	if found.is_empty():
		return true
	var path: String = found[0]
	var first := (found[1] as PackedScene).instantiate()
	var source_id := _first_material(first).get_instance_id()
	PropLight.lift(first)
	var lifted := _first_mesh(first).get_surface_override_material(0)
	var kept := PropLight._lifted.size()
	first.free()
	found.clear()
	check(not ResourceLoader.has_cached(path), "control: its scene let go")
	# Read again: its materials new instances, their slots the same.
	var again := (load(path) as PackedScene).instantiate()
	check(_first_material(again).get_instance_id() != source_id, "control: read again, a new material")
	PropLight.lift(again)
	check_eq(_first_mesh(again).get_surface_override_material(0), lifted, "T5b the model read again wears the copy it had (one copy a material)")
	check_eq(PropLight._lifted.size(), kept, "T5b no new copy kept")
	again.free()
	return true


## A material put on one copy of a model at run time (another colour) - its own
## lifted copy, not the model's own material's.
func test_a_material_put_on_at_run_time_keeps_its_own_copy() -> bool:
	var found := _prop()
	check(not found.is_empty(), "control: a prop's model")
	if found.is_empty():
		return true
	var plain := (found[1] as PackedScene).instantiate()
	var tinted := (found[1] as PackedScene).instantiate()
	var tint := _first_material(tinted).duplicate() as StandardMaterial3D
	tint.albedo_color = Color(0.2, 0.4, 0.3)
	_first_mesh(tinted).set_surface_override_material(0, tint)
	PropLight.lift(plain)
	PropLight.lift(tinted)
	var plain_copy := _first_mesh(plain).get_surface_override_material(0) as StandardMaterial3D
	var tinted_copy := _first_mesh(tinted).get_surface_override_material(0) as StandardMaterial3D
	check(plain_copy != tinted_copy, "T5b two materials of one slot: two copies")
	check(tinted_copy.albedo_color.is_equal_approx(Color(0.2 * PropLight.LIFT, 0.4 * PropLight.LIFT, 0.3 * PropLight.LIFT, 1.0)), "the run time's one lifted from its own colour: %s" % tinted_copy.albedo_color)
	plain.free()
	tinted.free()
	return true


## The dimmed and the lifted of one material stay two copies, each its own colour.
func test_lifted_and_dimmed_of_one_material_stay_apart() -> bool:
	var found := _prop()
	check(not found.is_empty(), "control: a prop's model")
	if found.is_empty():
		return true
	var lifted_model := (found[1] as PackedScene).instantiate()
	var dimmed_model := (found[1] as PackedScene).instantiate()
	var source := _first_material(lifted_model)
	PropLight.lift(lifted_model)
	PropLight.dim(dimmed_model)
	var lifted := _first_mesh(lifted_model).get_surface_override_material(0) as StandardMaterial3D
	var dimmed := _first_mesh(dimmed_model).get_surface_override_material(0) as StandardMaterial3D
	check(lifted != null and dimmed != null and lifted != dimmed, "T5b two copies, not one")
	check(lifted.albedo_color.is_equal_approx(Color(source.albedo_color.r * PropLight.LIFT, source.albedo_color.g * PropLight.LIFT, source.albedo_color.b * PropLight.LIFT, source.albedo_color.a)), "the lifted one lifted")
	check(dimmed.albedo_color.is_equal_approx(Color(source.albedo_color.r * PropLight.DIM, source.albedo_color.g * PropLight.DIM, source.albedo_color.b * PropLight.DIM, source.albedo_color.a)), "the dimmed one dimmed")
	# The lifted one dimmed again (a kit of the flats next door): from the lift, to DIM in all.
	PropLight.dim(lifted_model)
	var both := _first_mesh(lifted_model).get_surface_override_material(0) as StandardMaterial3D
	check(both != lifted and both != dimmed, "the dimmed lifted one a third copy")
	check(both.albedo_color.is_equal_approx(dimmed.albedo_color), "dimmed to DIM all the same")
	lifted_model.free()
	dimmed_model.free()
	return true


## A toon goes with what wears it; the knobs still reach every toon worn.
func test_toons_go_with_their_models_and_the_knobs_reach_the_rest() -> bool:
	var worn_source := StandardMaterial3D.new()
	var worn := ArtToon.toon_material(worn_source, ArtToon.Mode.BANDS)
	var gone_id := 0
	if true:
		var gone_source := StandardMaterial3D.new()
		var gone := ArtToon.toon_material(gone_source, ArtToon.Mode.BANDS)
		gone_id = gone.get_instance_id()
		check(ArtToon.made().has(gone), "control: made and kept while worn")
	check(not is_instance_id_valid(gone_id), "T5b its source gone: the toon gone (nothing else holds it)")
	check(ArtToon.made().has(worn), "the worn one kept")
	Tuning.add_modifier(SOURCE, ArtToon.KEY_ENERGY_KEY, Tuning.Op.SET, 0.77)
	check_near(float(worn.get_shader_parameter(&"key_energy")), 0.77, "the knob reaches the worn one", 0.0001)
	var copy := worn.duplicate() as ShaderMaterial
	ArtToon.adopt(copy)
	ArtToon.adopt(copy)
	check_eq(ArtToon.made().count(copy), 1, "an adopted copy once")
	Tuning.add_modifier(SOURCE, ArtToon.KEY_ENERGY_KEY, Tuning.Op.SET, 0.66)
	check_near(float(copy.get_shader_parameter(&"key_energy")), 0.66, "and the knob reaches it", 0.0001)
	check(worn_source != null, "control: held to the end")
	return true


## Polish backlog 26: an enemy's lined copy one a toon, kept on the toon; the
## toon and its copy go with the model's material that keeps them.
func test_the_enemy_line_keeps_no_model_gone() -> bool:
	var source := StandardMaterial3D.new()
	var toon := ArtToon.toon_material(source, ArtToon.Mode.INK)
	var copy := EnemyLine.lined(toon)
	check(copy != toon and (copy as ShaderMaterial).next_pass == EnemyLine.passes(), "control: the toon lined")
	check_eq(EnemyLine.lined(toon), copy, "one lined copy a toon")
	check(EnemyLine.toons().has(toon), "the toon among the lined")
	var id := toon.get_instance_id()
	source = null
	toon = null
	copy = null
	check(not is_instance_id_valid(id), "26: the model's material gone, its toon and copy with it")
	check(not EnemyLine.toons().any(func(each: ShaderMaterial) -> bool: return each.get_instance_id() == id), "26: no gone toon among the lined")
	return true
