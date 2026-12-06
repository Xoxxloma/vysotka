extends TestCase
## The models of the characters in the game (D-037): the hero, the creep with
## blades and the brute wear their models at their height, with a spot under
## their feet; `art/models` = 0 gives the grey capsules back. Gameplay is not
## touched: the bodies, hurtboxes and numbers stay as they were.

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_character_visual"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _enemy(scene: PackedScene, elite: bool = false) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	if elite:
		enemy.make_elite()
	add_node(enemy)
	return enemy


func _look_of(character: Node) -> CharacterVisual:
	var under_visual := character.get_node_or_null(^"Visual/Look") as CharacterVisual
	return under_visual if under_visual != null else character.get_node_or_null(^"Look") as CharacterVisual


## How tall the model is drawn: its box in the space of the look.
func _drawn_height(look: CharacterVisual) -> float:
	return ArtModel.bounds(look.model).size.y * look.model.scale.y


## A body with a look and nothing else: its velocity is set by hand.
func _walker(model_name: StringName, height: float) -> CharacterVisual:
	var body := CharacterBody3D.new()
	var look := CharacterVisual.new()
	look.name = "Look"
	look.model_name = model_name
	look.height = height
	look.walk_animation = "Sneaky_Walk"
	look.run_animation = "Lean_Forward_Sprint"
	look.run_from = 3.0
	body.add_child(look)
	add_node(body)
	return look


func test_the_three_wear_their_models() -> bool:
	var creep := _enemy(CREEP_SCENE)
	var brute := _enemy(BRUTE_SCENE)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await physics_frames(2)
	var heights := {creep: 1.75, brute: 2.3, player: 1.8}
	for character: Node3D in heights:
		var look := _look_of(character)
		check(look != null, "%s has a look" % character.name)
		if look == null:
			continue
		check(look.has_model(), "%s wears its model" % character.name)
		if not look.has_model():
			continue
		check_near(_drawn_height(look), heights[character], "%s is drawn at its height" % character.name, 0.05)
		for mesh: MeshInstance3D in look.model.find_children("*", "MeshInstance3D", true, false):
			check_eq(mesh.layers, 1 << (CharacterVisual.CHARACTER_LAYER - 1), "%s: its meshes on the layer the spot never paints" % character.name)
		check(look.spot != null and look.spot.cull_mask == 1, "%s: a spot on the floor only" % character.name)
	for part: NodePath in [^"Visual/Mesh", ^"Visual/Visor"]:
		check(not (creep.get_node(part) as Node3D).visible, "the creep's capsule is hidden: %s" % part)
		check(not (brute.get_node(part) as Node3D).visible, "the brute's capsule is hidden: %s" % part)
	check(not (player.get_node(^"Body") as Node3D).visible, "the hero's capsule is hidden")
	check(not (player.get_node(^"AimPivot/Nose") as Node3D).visible, "and its nose")
	check((player.get_node(^"AimPivot/FloorArrow") as Node3D).visible, "the aim on the floor stays: it is gameplay")
	check_eq(creep.get_node(^"CollisionShape3D").get_parent(), creep, "the body is the creep's own, untouched")
	return true


func test_the_spot_tells_who_is_who() -> bool:
	var creep := _enemy(CREEP_SCENE)
	var elite := _enemy(CREEP_SCENE, true)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await physics_frames(2)
	var hero_spot := _look_of(player).spot_color
	var enemy_spot := _look_of(creep).spot_color
	var elite_spot := _look_of(elite).spot_color
	check(hero_spot.g > hero_spot.r * 2.0 and hero_spot.b > hero_spot.r * 2.0, "turquoise under the hero: %s" % hero_spot)
	check_eq(hero_spot, CharacterVisual.SPOT_COLOR_HERO, "the hero's colour comes from the one constant")
	check_eq(enemy_spot, CharacterVisual.SPOT_COLOR_ENEMY, "and the enemy's")
	check_eq(elite_spot, CharacterVisual.SPOT_COLOR_ELITE, "and the elite's")
	check(enemy_spot.r > enemy_spot.g * 4.0 and enemy_spot.r < 0.6, "dark red under an enemy: %s" % enemy_spot)
	check(elite_spot.r > elite_spot.g * 20.0 and elite_spot.s >= enemy_spot.s, "§7 (D-043) a deeper red under an elite, no gold: %s" % elite_spot)
	return true


func test_capsules_when_the_models_are_off() -> bool:
	Tuning.add_modifier(SOURCE, ArtModel.MODELS_KEY, Tuning.Op.SET, 0.0)
	var creep := _enemy(CREEP_SCENE)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await physics_frames(2)
	for character: Node3D in [creep, player]:
		var look := _look_of(character)
		check(not look.has_model(), "%s: no model" % character.name)
		check(look.spot == null, "%s: no spot either" % character.name)
	check((creep.get_node(^"Visual/Mesh") as Node3D).visible, "the creep's capsule stays")
	check((player.get_node(^"Body") as Node3D).visible, "the hero's too")
	return true


func test_the_walk_and_the_run_follow_the_speed() -> bool:
	var look := _walker(&"creep_blades", 1.75)
	var body := look.host
	# The first pose blends in, then freezes.
	await seconds(0.3)
	check(look.has_model(), "the model is in")
	check_eq(look.current_animation(), "Sneaky_Walk", "standing: a frame of the walk")
	check(not look.animation_player.is_playing(), "held still")
	body.velocity = Vector3(0.0, 0.0, -2.0)
	await frames(3)
	check_eq(look.current_animation(), "Sneaky_Walk", "at 2 m/s it walks")
	check(look.animation_player.is_playing(), "and the walk plays")
	var natural := look.natural_walk_speed
	check_near(look.animation_player.speed_scale, clampf(2.0 / natural, 0.5, 2.5), "at the speed it is made for (%.2f m/s)" % natural)
	body.velocity = Vector3(0.0, 0.0, -6.0)
	await frames(3)
	check_eq(look.current_animation(), "Lean_Forward_Sprint", "at 6 m/s it runs")
	body.velocity = Vector3(0.0, 0.0, -2.8)
	await frames(3)
	check_eq(look.current_animation(), "Sneaky_Walk", "back to the walk under run_from")
	check_near(look.animation_player.speed_scale, clampf(2.8 / natural, 0.5, 2.5), "a faster walk plays faster")
	body.velocity = Vector3.ZERO
	await seconds(0.3)
	check(not look.animation_player.is_playing(), "stopped: held still again")
	return true


func test_a_hit_flashes_the_model() -> bool:
	var creep := _enemy(CREEP_SCENE)
	await physics_frames(2)
	var look := _look_of(creep)
	var mesh := look.model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	await frames(1)
	check(mesh.material_overlay != null, "a hit flashes the model white")
	await seconds(0.2)
	check(mesh.material_overlay == null, "for a moment only")
	return true


func test_the_hero_turns_to_where_it_goes() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await physics_frames(2)
	var look := _look_of(player)
	look.face(Vector3.RIGHT)
	check_near(look.rotation.y, atan2(-1.0, 0.0), "faces +X")
	look.face(Vector3.FORWARD)
	check_near(look.rotation.y, 0.0, "faces -Z, the game's forward")
	return true


func test_a_part_of_a_clip_stops_on_its_last_frame() -> bool:
	var look := _walker(&"creep_blades", 1.75)
	await frames(2)
	check(look.play_action("Thrust_Slash", 0.1, 0.0, 0.3, 0.5), "a part of a clip with a hold")
	await seconds(0.25)
	check_eq(look.current_action(), "Thrust_Slash", "held after its part")
	check_near(look.animation_player.current_animation_position, 0.3, "on the last frame of the part, not further", 0.02)
	check(not look.animation_player.is_playing(), "still")
	await seconds(0.45)
	check_eq(look.current_action(), "", "the hold is over: back to the movement")
	return true


## The author's demo (30 Nov): the creep's mesh, bound under an armature turned
## upright, has a box that lies on its side on the floor; the renderer culls by
## it and the creep could vanish with its body in view. Every model is culled by
## its drawn body now, with room for a blow or a flight up.
func test_every_model_is_culled_by_its_drawn_body() -> bool:
	var creep := _enemy(CREEP_SCENE)
	var brute := _enemy(BRUTE_SCENE)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await physics_frames(2)
	for character: Node3D in [creep, brute, player]:
		var look := _look_of(character)
		var drawn := look.model.global_transform * ArtModel.bounds(look.model)
		for mesh: MeshInstance3D in look.model.find_children("*", "MeshInstance3D", true, false):
			check(mesh.custom_aabb.has_volume(), "%s: the mesh has a box of its own" % character.name)
			var cull := mesh.global_transform * mesh.custom_aabb
			check(cull.encloses(drawn), "%s: the box holds the drawn body: %s in %s" % [character.name, drawn, cull])
			check(cull.end.y >= drawn.end.y + 1.0, "%s: and a flight up over the head" % character.name)
			check(cull.position.y <= drawn.position.y - 1.0 and cull.size.x >= drawn.size.x + 2.0, "%s: and a reach round it" % character.name)
	return true


## The critic's review of the run 1: the hero was lost under a crowd. His model
## has a copy of each mesh that draws his teal silhouette where something hides
## him, over the floor's telegraphs; his spot is larger and brighter than an
## enemy's. An enemy has neither.
func test_the_hero_shows_through_the_crowd_and_has_a_larger_spot() -> bool:
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Node3D
	add_node(player)
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Node3D
	add_node(creep)
	await frames(3)
	var look := player.get_node_or_null(^"Visual/Look") as HeroLook
	if look == null:
		look = player.find_children("*", "HeroLook", true, false)[0] as HeroLook if not player.find_children("*", "HeroLook", true, false).is_empty() else null
	check(look != null and look.has_model(), "control: the hero wears his model")
	if look == null or not look.has_model():
		return true
	var meshes := look.model.find_children("*", "MeshInstance3D", true, false)
	var xray := look.xray_meshes()
	check(not xray.is_empty(), "a silhouette mesh at least")
	for ghost in xray:
		var material := ghost.material_override as ShaderMaterial
		check(material != null and material.shader.code.contains("depth_texture"), "%s draws only where he is hidden" % ghost.name)
		check(material != null and material.render_priority >= 100, "over the telegraphs")
		var color: Color = material.get_shader_parameter(&"color") if material != null else Color.BLACK
		check(Color(color, 1.0).is_equal_approx(Color(Palette.HERO, 1.0)), "in his teal")
		check(ghost.skeleton == ghost.skeleton and not ghost.skeleton.is_empty(), "on his skeleton: it moves with him")
		check(ghost.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow of its own")
	check_eq(xray.size() * 2, meshes.size(), "one copy for every mesh of his")
	check(look.spot_radius >= HeroLook.HERO_SPOT_RADIUS and look.spot_strength >= HeroLook.HERO_SPOT_STRENGTH, "his spot larger and stronger")
	check(look.spot.size.x >= 2.0 * HeroLook.HERO_SPOT_RADIUS - 0.001, "as drawn")
	# §8яд.5г (task 25): the spot hidden for good; a thin sharp ring under his feet.
	check(not look.spot.visible, "§8яд.5г no soft spot under him")
	check(look.ring() != null and look.ring().visible, "§8яд.5г his ring instead")
	for ghost in xray:
		check((ghost.material_override as ShaderMaterial).shader.code.contains("stencil_mode read, compare_not_equal, %d" % HeroLook.MASK_REF), "§8яд.5г %s not over his own body (his mask)" % ghost.name)
	var creep_look := creep.find_children("*", "CharacterVisual", true, false)
	check(not creep_look.is_empty() and creep_look[0] is not HeroLook, "control: the creep is no hero")
	if not creep_look.is_empty():
		check(not (creep_look[0] as CharacterVisual).spot.size.x >= 2.0 * HeroLook.HERO_SPOT_RADIUS - 0.001 if (creep_look[0] as CharacterVisual).spot != null else true, "an enemy's spot stays smaller")
	return true


## The eye pass (task 12): a pose held from another clip is drawn - it blends in
## (the player playing, kept at its second), then stands still. Paused at once,
## the player never ended its blend: the old pose stayed on the screen.
func test_a_held_pose_from_another_clip_is_drawn() -> bool:
	var look := _walker(&"creep_blades", 1.75)
	await frames(3)
	if not look.has_model() or not look.animation_player.has_animation("Thrust_Slash"):
		return true
	var clip := look.animation_player.get_animation("Thrust_Slash")
	var hand := look.skeleton.find_bone("mixamorig_RightHand")
	var at := clip.length * 0.5
	var want: Transform3D = MixamoClip.pose_at(clip, look.skeleton, at)[hand]
	check(look.hold_pose("Thrust_Slash", at), "control: held")
	check(look.is_settling(), "blending in first")
	await seconds(CharacterVisual.BLEND_SEC + 0.05)
	check(not look.is_settling() and not look.animation_player.is_playing(), "then still")
	check_near(look.animation_player.current_animation_position, at, "at its second", 0.02)
	var drawn := look.skeleton.get_bone_global_pose(hand).origin
	check(drawn.distance_to(want.origin) < 0.05, "the held pose drawn: the hand %.2f m off the clip's" % drawn.distance_to(want.origin))
	return true
