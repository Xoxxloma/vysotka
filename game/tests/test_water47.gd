## The cleaner's wet zones are the game's water (art/water.gdshader: ripples, glints), soft-edged at the disc's size; the
## flood's whole floor is the same shader. Boiling water is its own (enemies/boil_look.gd): the cook's with a froth at its
## edge, «Термоконтур»'s calmer with none, both under the blows' red zones and over the flood. One shared material a kind,
## no signal colour (§10.8).
extends TestCase

const BOIL_LOOK := WaterPuddle.BOIL_LOOK
const SOURCE := &"test_water47"


func _puddle(kind: StringName) -> WaterPuddle:
	var puddle := WaterPuddle.new().setup(null, Vector3(1.0, 0.0, 2.0), 1.5, 30.0)
	match kind:
		&"wet":
			puddle.wets(0.6)
		&"boil":
			puddle.burns(2.0, 1.0, &"test")
		&"thermo":
			puddle.burns_enemies(2.0, 1.0, &"test")
	add_node(puddle)
	return puddle


## The number `key` of `material`, 0 when it is not set.
func _number(material: ShaderMaterial, key: StringName) -> float:
	var value: Variant = material.get_shader_parameter(key)
	return value if value is float else 0.0


## The radius the puddle's `water` is drawn by.
func _radius_drawn(water: MeshInstance3D) -> float:
	var value: Variant = water.get_instance_shader_parameter(&"puddle_radius")
	return value if value is float else 0.0


func test_her_puddles_are_the_games_water() -> bool:
	for kind: StringName in [&"wet", &"water"]:
		var a := _puddle(kind)
		var b := _puddle(kind)
		await physics_frames(1)
		var water := a.get_node(^"Water") as MeshInstance3D
		var material := water.material_override as ShaderMaterial
		check(material != null and material.shader == WaterPuddle.WATER, "47.5 %s: the game's water shader" % kind)
		check(water.mesh is CylinderMesh and is_equal_approx((water.mesh as CylinderMesh).top_radius, 1.5), "%s: its disc the puddle's size (QA's §8ян.8)" % kind)
		check_eq(material, (b.get_node(^"Water") as MeshInstance3D).material_override, "%s: one material a kind, shared" % kind)
		check_near(_radius_drawn(water), 1.5, "%s: its edge by its own radius" % kind, 0.001)
		check(_number(material, &"edge") > 0.0, "%s: a soft edge" % kind)
		var colour: Color = material.get_shader_parameter(&"water_color")
		check(colour.s < 0.3, "§10.8 %s: dull water, no signal colour: %s" % [kind, colour])
		a.queue_free()
		b.queue_free()
	return true


## The water of a puddle of `kind`, once it lies: its material.
func _boiling(kind: StringName) -> ShaderMaterial:
	var a := _puddle(kind)
	var b := _puddle(kind)
	await physics_frames(1)
	var water := a.get_node(^"Water") as MeshInstance3D
	var material := water.material_override as ShaderMaterial
	check_eq(material, (b.get_node(^"Water") as MeshInstance3D).material_override, "%s: one material a kind, shared" % kind)
	check_near(_radius_drawn(water), 1.5, "%s: its edge by its own radius" % kind, 0.001)
	for key: StringName in [&"body_color", &"foam_color"]:
		var colour: Color = material.get_shader_parameter(key)
		check(colour.s < 0.4 and colour.b > colour.r and colour.h > 0.55, "§10.8 %s: cool dull water, no signal and no sand: %s" % [kind, colour])
	var red := Telegraph.shared_material().render_priority
	check(material.render_priority < red, "%s: the blows' red zones lie over it" % kind)
	var steam := a.get_node_or_null(^"Steam") as CPUParticles3D
	check(steam != null and steam.mesh is QuadMesh, "%s: its steam soft puffs turned to the camera, not white balls" % kind)
	if steam != null:
		for i in steam.color_ramp.get_point_count():
			check(steam.color_ramp.get_color(i).a <= 0.45, "%s: its steam see-through" % kind)
		check_eq(steam.material_override, (_puddle(&"boil").get_node(^"Steam") as CPUParticles3D).material_override, "one steam material for all")
	a.queue_free()
	b.queue_free()
	return material


func test_his_boiling_water_calmer_than_hers() -> bool:
	var hers: ShaderMaterial = await _boiling(&"boil")
	var his: ShaderMaterial = await _boiling(&"thermo")
	check(hers != his and hers.shader == his.shader, "one water, two settings")
	check(_number(hers, &"rim") > 0.0, "the froth at the edge of hers: it burns him")
	check_near(_number(his, &"rim"), 0.0, "none at the edge of his")
	check(_number(his, &"calm") > _number(hers, &"calm"), "his boils here and there only")
	var a := _puddle(&"boil").get_node(^"Steam") as CPUParticles3D
	var b := _puddle(&"thermo").get_node(^"Steam") as CPUParticles3D
	check(b.amount < a.amount, "and steams less")
	return true


func test_the_flood_the_same_water() -> bool:
	var flood: Object = (load("res://run/decrees/flood.gd") as GDScript).new()
	var material: ShaderMaterial = flood.call(&"_water_material")
	check(material.shader == WaterPuddle.WATER, "47.5 the flood's water the same shader")
	check(material.render_priority < BOIL_LOOK.water(BOIL_LOOK.HERO).render_priority, "a puddle on the flooded floor lies over its water")
	check_near(_number(material, &"edge"), 0.0, "its whole floor: no edge", 0.001)
	flood.free()
	return true


## The water and the steam drawn once a game under the floor at a fighting room's build (a material kind's first
## draw costs 30-190 ms, get_rid() is not enough) - the shared materials themselves, gone after; once.
func test_water_and_steam_warmed_once_drawn() -> bool:
	WaterPuddle.reset_warm()
	var parent := Node3D.new()
	add_node(parent)
	WaterPuddle.warm(parent, Vector3(1.0, 0.0, 2.0))
	var holder := parent.get_node_or_null(^"WaterWarmup") as Node3D
	check(holder != null and holder.global_position.y < -3.0, "47 drawn under the floor")
	if holder != null:
		var drawn: Array[Material] = []
		for child in holder.get_children():
			if child is MeshInstance3D:
				drawn.append((child as MeshInstance3D).material_override)
		var puffs := holder.get_node_or_null(^"Steam") as CPUParticles3D
		for water: ShaderMaterial in [WaterPuddle.water_of(&"wet"), BOIL_LOOK.water(BOIL_LOOK.COOK), BOIL_LOOK.water(BOIL_LOOK.HERO)]:
			check(drawn.has(water), "each water's own material: %s" % water.shader.resource_path)
		check(puffs != null and puffs.emitting and puffs.material_override == BOIL_LOOK.steam_material(), "the steam's, drawn as particles")
	WaterPuddle.warm(parent, Vector3.ZERO)
	check_eq(parent.get_child_count(), 1, "once a game")
	await seconds(0.3)
	check(not is_instance_valid(holder), "gone after")
	return true
