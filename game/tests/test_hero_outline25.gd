## Rules §8яд.5г (task 25, section 9; the author: «давай контур только по
## силуэту»): in a fight the hero wears a thin teal line round his silhouette
## only - his toon (TOON_SHADER, no ink inside), then his mask in the stencil,
## then the line drawn off the mask; his see-through copies off his mask too;
## a thin ring with a dark edge under his feet, not the soft spot; the aim's
## arrow a small triangle at the ring. The enemies keep their ink.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")


func _look_of(player: Node) -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


func _toons(look: HeroLook) -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	for node in look.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or look.xray_meshes().has(mesh):
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				found.append(toon)
	return found


func test_his_line_round_the_silhouette_only() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await frames(3)
	var look := _look_of(player)
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	var toons := _toons(look)
	check(not toons.is_empty(), "control: he wears the toon")
	for toon in toons:
		check(toon.next_pass == HeroLook.silhouette_passes(), "§8яд.5г after his toon: his mask, then the line")
		check_near(float(toon.get_shader_parameter(&"ink_rim")), 0.0, "no ink on his inner edges", 0.001)
		check_near(float(toon.get_shader_parameter(&"ink_lines")), 0.0, "nor the paint's strokes", 0.001)
	var mask := HeroLook.silhouette_passes()
	check(mask.shader.code.contains("stencil_mode write, compare_always, %d" % HeroLook.MASK_REF), "his mask: his pixels marked")
	check(mask.shader.code.contains("ALPHA = 0.0"), "and nothing drawn by it")
	var line := mask.next_pass as ShaderMaterial
	check(line != null, "then the line")
	if line == null:
		return true
	check(line.shader.code.contains("stencil_mode read, compare_not_equal, %d" % HeroLook.MASK_REF), "§8яд.5г the line only off his mask: never across his body")
	check(line.shader.code.contains("cull_front"), "an inverted hull: round him")
	var colour: Color = line.get_shader_parameter(&"line_color")
	check(Color(colour, 1.0).is_equal_approx(Color(Palette.HERO, 1.0)), "in his teal: %s" % colour)
	check_near(float(line.get_shader_parameter(&"width_px")), 2.0, "thin: 2 px", 0.001)
	check(mask.render_priority < line.render_priority and line.render_priority < HeroLook.XRAY_PRIORITY, "his mask, then the line, then the x-ray")
	check(look.is_outlined(), "outlined in a fight")
	for ghost in look.xray_meshes():
		var ghost_material := ghost.material_override as ShaderMaterial
		check(ghost_material.shader.code.contains("stencil_mode read, compare_not_equal, %d" % HeroLook.MASK_REF), "§8яд.5г %s only where something not his hides him" % ghost.name)
	# §8як.13 (the author's word, 7 December): the enemies' line on the same rule, red (EnemyLine).
	var creep := CREEP_SCENE.instantiate() as Node3D
	add_node(creep)
	await frames(3)
	var lined := false
	for node in creep.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				lined = lined or toon.next_pass == EnemyLine.passes()
	check(lined or not ArtModel.models_on(), "§8як.13 the creep's line its red one round its silhouette")
	return true


## QA's --verbose of chunk 2 on 4fa7801 (the ring an orphan: its mesh, its two
## materials, the ERROR lines at the exit): freed in the frame he is built,
## before his ring is under him, he leaves no ring behind.
func test_freed_as_he_is_built_he_leaves_no_ring() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var look := _look_of(player)
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	var ring := look.ring()
	check(ring != null and ring.get_parent() == null, "control: his ring not under him yet (a frame later)")
	if ring == null:
		return true
	var id := ring.get_instance_id()
	player.get_parent().remove_child(player)
	player.free()
	check(not is_instance_id_valid(id), "his ring freed with him")
	await frames(2)
	check(not is_instance_id_valid(id), "and nothing left a frame later")
	return true


func test_a_ring_under_his_feet_and_the_arrow_at_it() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await frames(3)
	var look := _look_of(player)
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	check(look.spot != null and not look.spot.visible, "§8яд.5г no soft spot")
	var ring := look.ring()
	check(ring != null and ring.visible and ring.get_parent() == player, "§8яд.5г a ring under him, going with him")
	if ring == null:
		return true
	check_near(ring.position.y, HeroLook.RING_HEIGHT, "just over the floor", 0.001)
	var mesh := ring.mesh as ArrayMesh
	check_eq(mesh.get_surface_count(), 2, "its dark edge and its teal line")
	var edge := mesh.surface_get_material(0) as StandardMaterial3D
	var teal := mesh.surface_get_material(1) as StandardMaterial3D
	check(edge.albedo_color.v < 0.1, "a dark edge")
	check(teal.albedo_color.is_equal_approx(Palette.HERO), "a teal line")
	var box := mesh.get_aabb()
	check_near(box.size.x, (HeroLook.RING_RADIUS + HeroLook.RING_EDGE * 0.5) * 2.0, "%.2f m across" % box.size.x, 0.02)
	var arrow := player.get_node(DashVanish.ARROW) as MeshInstance3D
	var tip := arrow.mesh as ArrayMesh
	check(tip != null and tip.get_surface_count() == 2, "§8яд.5г the aim's arrow: a triangle with a dark edge")
	if tip == null:
		return true
	var tip_box := tip.get_aabb()
	check(tip_box.position.z > -(HeroLook.ARROW_FROM + HeroLook.ARROW_LENGTH + 0.1) and tip_box.end.z < -HeroLook.RING_RADIUS, "at the ring, ahead along the aim: %s" % tip_box)
	check(arrow.visible, "shown in a fight")
	# §8яд.7 (the lead after 21f93d2: an enemy's telegraph over him laid its red
	# over the ring): drawn after the telegraphs, the teal over its edge, on the
	# characters' layer (the decals, mask 1, paint nothing of it). The frame's
	# pixels: look25/look_shots.gd diag=1 (a telegraph put under him).
	var telegraph := Telegraph.new()
	var red := telegraph.material_override as BaseMaterial3D
	for drawn: ArrayMesh in [mesh, tip]:
		for surface in 2:
			var material := drawn.surface_get_material(surface) as BaseMaterial3D
			check(material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and material.render_priority > red.render_priority,
				"§8яд.7 after the telegraphs (%d over %d)" % [material.render_priority, red.render_priority])
			check(material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and is_equal_approx(material.albedo_color.a, 1.0), "solid, unlit")
			check(not material.no_depth_test, "bodies still hide it")
		check((drawn.surface_get_material(1) as BaseMaterial3D).render_priority > (drawn.surface_get_material(0) as BaseMaterial3D).render_priority, "its teal over its edge")
	telegraph.free()
	for node: VisualInstance3D in [ring, arrow]:
		check(node.layers & 1 == 0 and node.layers == 1 << (CharacterVisual.CHARACTER_LAYER - 1), "§8яд.7 %s on the characters' layer: no decal paints it" % node.name)
	return true


## The plan 26 A1 sheet (the author's first find: his feet walking back): his
## legs' layer under a blow's stance puts the walk's legs and the walk's hips'
## height - his feet as high as the walk itself has them (they went 5 cm into
## the floor under the stance's crouched hips); his see-through never under his
## own floor (a foot dipping in flickered teal through it).
## A held pose's blend over (CharacterVisual.is_settling), not a count of frames:
## with no fixed fps two frames were too few under load (0.169 for 0.202 at the
## stance, the night of 7 December).
func _settled(look: CharacterVisual) -> void:
	for i in 60:
		await frames(1)
		if not look.is_settling():
			break
	await frames(1)


func test_walking_back_his_feet_keep_the_walk_s_height() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await frames(3)
	var look := _look_of(player)
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	var back := String(look.call(&"_clip_name", HeroLook.WALK_BACK))
	check(look.animation_player.has_animation(back) and look.animation_player.has_animation(look.idle_animation), "control: his walk back and his stance")
	if not look.animation_player.has_animation(back):
		return true
	var skeleton := look.skeleton
	var feet: Array[int] = [skeleton.find_bone("mixamorig_LeftFoot"), skeleton.find_bone("mixamorig_RightFoot")]
	var lowest := func() -> float:
		var low := INF
		for bone in feet:
			low = minf(low, (skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin).y)
		return low
	for at: float in [0.2, 0.5, 0.8]:
		look.hold_pose(back, at)
		await _settled(look)
		var walking: float = lowest.call()
		look.hold_pose(look.idle_animation, 0.0)
		await _settled(look)
		var legs := look.legs()
		legs.clip = look.animation_player.get_animation(back)
		legs.time = at
		legs.weight = 1.0
		legs._process_modification()
		var layered: float = lowest.call()
		check_near(layered, walking, "§8яд A1: at %.1f s walking back under the stance his feet as the walk has them (%.3f, the walk %.3f)" % [at, layered, walking], 0.03)
		legs.weight = 0.0
	await frames(2)
	var ghost := look.xray_meshes()[0].material_override as ShaderMaterial
	check(ghost.shader.code.contains("floor_y"), "§8яд A1: his see-through cut at his floor")
	check_near(float(ghost.get_shader_parameter(&"floor_y")), player.global_position.y + HeroLook.XRAY_FLOOR, "its floor follows his", 0.001)
	return true
