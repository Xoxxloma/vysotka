## The kamikaze's model (the author's choice 3, assets/characters/kamikaze, the
## lead after 6ec6ddf): the capsule and its tanks give way to the model; its
## own Idle and the author's Mixamo clips on its skeleton - the boss's heavy
## walk, the creep's weighted run, the hero's hurt_body; running at the hero it
## runs; lit, it stands and shakes, harder as the fuse burns; it leaves no
## corpse (it blows); its picture keeps none of the hero's teal and the
## glitch's violet; its detonator, wire and blinking lights (game-developer2's
## draft, game-developer's props).
extends TestCase

const KAMIKAZE_SCENE := preload("res://enemies/kamikaze.tscn")
const MODEL := "res://art/characters/kamikaze/fixed.glb"
const COLORS := preload("res://tests/qa/test_qa_colors.gd")


func _kamikaze(at: Vector3, target: Node3D) -> Kamikaze:
	var kamikaze := KAMIKAZE_SCENE.instantiate() as Kamikaze
	kamikaze.setup(target, null)
	kamikaze.position = at
	add_node(kamikaze)
	return kamikaze


func _art() -> bool:
	return ResourceLoader.exists(MODEL) and ArtModel.models_on()


func _look(kamikaze: Kamikaze) -> KamikazeLook:
	return kamikaze.get_node_or_null(^"Visual/Look") as KamikazeLook


func test_it_wears_its_model_and_the_mixamo_clips() -> bool:
	var kamikaze := _kamikaze(Vector3.ZERO, null)
	await physics_frames(3)
	var look := _look(kamikaze)
	check(look != null, "the kamikaze has its look")
	if look == null or not _art():
		check(not ResourceLoader.exists(MODEL), "the model is there: the look must take it")
		return true
	check(look.has_model(), "the model is in")
	for clip: String in [KamikazeLook.IDLE, KamikazeLook.WALK, KamikazeLook.RUN, KamikazeLook.HURT]:
		check(look.animation_player.has_animation(clip), "its clip %s" % clip)
	check_eq(look.walk_animation, KamikazeLook.WALK, "it walks the boss's heavy walk")
	check_eq(look.run_animation, KamikazeLook.RUN, "it runs the creep's weighted run")
	check(look.death_animation.is_empty(), "no death of its own: it blows")
	for part: NodePath in [^"Visual/Mesh", ^"Visual/TankLeft", ^"Visual/TankRight", ^"Visual/Visor"]:
		check(not (kamikaze.get_node(part) as Node3D).visible, "the capsule's %s hidden" % part)
	return true


func test_it_runs_at_the_hero_and_lit_it_stands_and_shakes() -> bool:
	var hero := Node3D.new()
	hero.position = Vector3(0.0, 0.0, -12.0)
	add_node(hero)
	var health := Health.new()
	health.name = "Health"
	hero.add_child(health)
	var kamikaze := _kamikaze(Vector3.ZERO, hero)
	await physics_frames(20)
	var look := _look(kamikaze)
	if look == null or not look.has_model():
		check(not _art(), "the model is there: the look must take it")
		return true
	check(Vector2(kamikaze.velocity.x, kamikaze.velocity.z).length() > look.run_from, "control: it runs at the hero")
	check_eq(look.animation_player.assigned_animation, KamikazeLook.RUN, "in its weighted run")
	kamikaze.light()
	await physics_frames(3)
	check_eq(look.mode, KamikazeLook.Mode.LIT, "lit")
	check_eq(look.animation_player.assigned_animation, KamikazeLook.IDLE, "it stands in its Idle")
	var early := 0.0
	for i in 10:
		await physics_frames(1)
		early = maxf(early, Vector2(look.model.position.x, look.model.position.z).length())
	check(early > 0.0 and early <= KamikazeLook.SHAKE_TO * 1.5, "it shakes: %.3f m" % early)
	var late := 0.0
	while is_instance_valid(kamikaze) and kamikaze.is_lit() and kamikaze.fuse_left() > 0.1:
		await physics_frames(1)
	for i in 4:
		if not is_instance_valid(kamikaze) or not is_instance_valid(look) or not kamikaze.is_lit():
			break
		late = maxf(late, Vector2(look.model.position.x, look.model.position.z).length())
		await physics_frames(1)
	check(late > early, "harder as the fuse burns down: %.3f m after %.3f m" % [late, early])
	await physics_frames(10)
	check(tree.get_nodes_in_group(CharacterVisual.CORPSES_GROUP).is_empty(), "blown, no corpse")
	return true


func test_a_stun_is_the_hero_s_hurt() -> bool:
	var kamikaze := _kamikaze(Vector3.ZERO, null)
	await physics_frames(3)
	var look := _look(kamikaze)
	if look == null or not look.has_model():
		check(not _art(), "the model is there: the look must take it")
		return true
	kamikaze.stun(0.5)
	await physics_frames(2)
	check_eq(look.mode, KamikazeLook.Mode.STUN, "stunned")
	check(look.sway.swaying and look.current_action() == "", "81.5: a stun alone - it stands and sways")
	await seconds(0.6)
	kamikaze.apply_knockback(Vector3(8.0, 0.0, 0.0))
	kamikaze.stun(0.5)
	await physics_frames(2)
	check_eq(look.current_action(), KamikazeLook.HURT, "knocked down: hurt_body plays")
	return true


func test_its_picture_has_no_teal_or_violet() -> bool:
	if not _art():
		return true
	var file := ArtModel.load_scene(MODEL)
	add_node(file)
	var checked := 0
	for node in file.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as BaseMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			var image := material.albedo_texture.get_image()
			if image.is_compressed():
				image.decompress()
			image.resize(256, 256, Image.INTERPOLATE_NEAREST)
			var bad := 0
			for y in image.get_height():
				for x in image.get_width():
					var color := image.get_pixel(x, y)
					if ((color.h > 0.42 and color.h < 0.56) or (color.h > 0.70 and color.h < 0.88)) and color.s > 0.3 and color.v > 0.25:
						bad += 1
			check(bad == 0, "no teal or violet: %d pixels" % bad)
			checked += 1
	check(checked > 0, "control: its picture checked")
	return true


## The lead's: the detonator in its right hand, the wire to the bomb; the bomb's
## red lights blink, fast once lit; a hit on it is the hero's hurt_body.
func test_its_detonator_wire_lights_and_a_hit() -> bool:
	var kamikaze := _kamikaze(Vector3.ZERO, null)
	await physics_frames(3)
	var look := _look(kamikaze)
	if look == null or not look.has_model():
		check(not _art(), "the model is there: the look must take it")
		return true
	var hand := look.skeleton.global_transform * look.skeleton.get_bone_global_pose(look.skeleton.find_bone(KamikazeLook.RIGHT_HAND)).origin
	# The hand's drawn place (HoldOut on it): read on the skeleton's update.
	await look.skeleton.skeleton_updated
	hand = look.skeleton.global_transform * look.skeleton.get_bone_global_pose(look.skeleton.find_bone(KamikazeLook.RIGHT_HAND)).origin
	check(look.detonator != null and look.detonator.global_position.distance_to(hand) < 0.2, "the detonator in its right hand: %.2f m off it" % (look.detonator.global_position.distance_to(hand) if look.detonator != null else INF))
	var ahead := look.model.global_basis.z.normalized()
	var before := (look.detonator.global_position - kamikaze.global_position).dot(ahead)
	check(before > 0.15, "held out before its belly (the camera sees it): %.2f m before its middle" % before)
	check(look.wire != null and (look.wire.mesh as ImmediateMesh).get_surface_count() == 1, "a wire drawn")
	var bomb := look.bomb_at()
	check(bomb.is_finite() and bomb.y > 0.7 and bomb.y < 1.4, "the bomb on its belly: %.2f m up" % bomb.y)
	check_eq(look.lights.size(), KamikazeLook.LIGHTS.size(), "its bomb's lights")
	for light in look.lights:
		check(light.global_position.distance_to(bomb) < 0.25, "a light on the bomb")
		check(COLORS.signal_of((light.material_override as StandardMaterial3D).albedo_color) == COLORS.RED, "a red light: an enemy's")
	# Calm: each light on and off over BLINK_CALM; lit, over BLINK_LIT.
	var flips := 0
	var was := look.lights[0].visible
	for i in 60:
		await physics_frames(1)
		if look.lights[0].visible != was:
			flips += 1
			was = look.lights[0].visible
	check(flips >= 1 and flips <= 3, "calm: a slow blink, %d flips a second" % flips)
	kamikaze.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 0.0))
	await physics_frames(2)
	check_eq(look.current_action(), KamikazeLook.HURT, "a hit on it: hurt_body")
	check_eq(look.mode, KamikazeLook.Mode.LIT, "and it is lit")
	flips = 0
	for i in 30:
		await physics_frames(1)
		if not is_instance_valid(look):
			break
		if look.lights[0].visible != was:
			flips += 1
			was = look.lights[0].visible
	check(flips >= 4, "lit: a fast blink, %d flips in half a second" % flips)
	return true
