## Task 47.5 (the author on the Triple-Faced: «некоторые пятна… просто белые
## круги; у нас есть же структура воды»): every puddle of hers - the cleaner's
## wet zones, the cook's boiling water - is the game's water (art/water.gdshader,
## the flood's: ripples, glints), its edge soft and its size the disc's own; one
## material a kind, shared; the boiling one murky, its steam a wisp; no signal
## colour in any (§10.8). The flood's water the same shader, its whole floor.
extends TestCase

const SOURCE := &"test_water47"


func _puddle(kind: StringName) -> WaterPuddle:
	var puddle := WaterPuddle.new().setup(null, Vector3(1.0, 0.0, 2.0), 1.5, 30.0)
	match kind:
		&"wet":
			puddle.wets(0.6)
		&"boil":
			puddle.burns(2.0, 1.0, &"test")
	add_node(puddle)
	return puddle


func test_her_puddles_are_the_games_water() -> bool:
	var seen := {}
	for kind: StringName in [&"wet", &"boil", &"water"]:
		var a := _puddle(kind)
		var b := _puddle(kind)
		await physics_frames(1)
		var water := a.get_node(^"Water") as MeshInstance3D
		var material := water.material_override as ShaderMaterial
		check(material != null and material.shader == WaterPuddle.WATER, "47.5 %s: the game's water shader" % kind)
		check(water.mesh is CylinderMesh and is_equal_approx((water.mesh as CylinderMesh).top_radius, 1.5), "%s: its disc the puddle's size (QA's §8ян.8)" % kind)
		check_eq(material, (b.get_node(^"Water") as MeshInstance3D).material_override, "%s: one material a kind, shared" % kind)
		check_near(float(water.get_instance_shader_parameter(&"puddle_radius")), 1.5, "%s: its edge by its own radius" % kind, 0.001)
		check(float(material.get_shader_parameter(&"edge")) > 0.0, "%s: a soft edge" % kind)
		var colour: Color = material.get_shader_parameter(&"water_color")
		seen[kind] = colour
		check(colour.s < 0.3, "§10.8 %s: dull water, no signal colour: %s" % [kind, colour])
		a.queue_free()
		b.queue_free()
	check((seen[&"boil"] as Color).v < 0.45, "47.5 the boiling water murky, not the pale disc it was: %s" % seen[&"boil"])
	check((seen[&"boil"] as Color).v > (seen[&"wet"] as Color).v, "boiling paler than the cleaner's wet floor")
	var boil := _puddle(&"boil")
	await physics_frames(1)
	var steam := boil.get_node_or_null(^"Steam") as CPUParticles3D
	check(steam != null and steam.mesh is QuadMesh and steam.color_ramp.get_color(0).a <= 0.45, "47.5 its steam soft puffs turned to the camera, not white balls: %s" % (steam.mesh if steam != null else "none"))
	check(steam != null and steam.material_override == (_puddle(&"boil").get_node_or_null(^"Steam") as CPUParticles3D).material_override, "one steam material for all")
	boil.queue_free()
	return true


func test_the_flood_the_same_water() -> bool:
	var flood: Object = (load("res://run/decrees/flood.gd") as GDScript).new()
	var material: ShaderMaterial = flood.call(&"_water_material")
	check(material.shader == WaterPuddle.WATER, "47.5 the flood's water the same shader")
	check_near(float(material.get_shader_parameter(&"edge") if material.get_shader_parameter(&"edge") != null else 0.0), 0.0, "its whole floor: no edge", 0.001)
	flood.free()
	return true


## Task 47 (a window's probe: a material kind's first draw 30-190 ms, get_rid()
## not enough): the water and the steam drawn once a game under the floor at a
## fighting room's build - the shared materials themselves, gone after; once.
func test_water_and_steam_warmed_once_drawn() -> bool:
	WaterPuddle._warmed = false
	var parent := Node3D.new()
	add_node(parent)
	WaterPuddle.warm(parent, Vector3(1.0, 0.0, 2.0))
	var holder := parent.get_node_or_null(^"WaterWarmup") as Node3D
	check(holder != null and holder.global_position.y < -3.0, "47 drawn under the floor")
	if holder != null:
		var disc: MeshInstance3D = null
		for child in holder.get_children():
			if child is MeshInstance3D:
				disc = child
		var puffs := holder.get_node_or_null(^"Steam") as CPUParticles3D
		check(disc != null and disc.material_override == WaterPuddle.water_of(&"boil"), "the water's own material")
		check(puffs != null and puffs.emitting and puffs.material_override == WaterPuddle._steam_look, "the steam's, drawn as particles")
	WaterPuddle.warm(parent, Vector3.ZERO)
	check_eq(parent.get_child_count(), 1, "once a game")
	await seconds(0.3)
	check(not is_instance_valid(holder), "gone after")
	return true
