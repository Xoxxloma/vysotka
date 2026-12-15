## Task 28, §5: the fused on his own model (FusedLook) - the model's file 1.7 m
## with its cart, his body the author's table's (§3: radius 0.55, the cart 1.05 m
## wide); his clips move only his arms, neck and head (the cart rigid: its root
## Cart and his hips untouched by any clip); the cart as he was put (§8як.9
## since question 41: no rail) and his torso turned to the hero in its socket; the claw drawn back over the telegraph
## and through its blow; switched off, his torso bowed on the cart (not the whole
## look tilted); none of the old primitives on the model.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")

var _arena: Arena


func _room() -> Arena:
	_arena = Arena.new()
	add_node(_arena)
	_arena.build(Arena.default_layout())
	return _arena


func _player_at(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(at)
	return player


func _fused(at: Vector3, target: Node3D) -> Fused:
	var fused := FUSED_SCENE.instantiate() as Fused
	fused.setup(target, _arena.nav)
	fused.position = at
	add_node(fused)
	return fused


func _look(fused: Fused) -> FusedLook:
	return fused.get_node(^"Visual/Look") as FusedLook


func test_his_model_his_body_his_clips() -> bool:
	_room()
	var player := _player_at(Vector3(0.0, 0.0, 0.0))
	var fused := _fused(Vector3(0.0, 0.0, -5.0), player)
	await physics_frames(2)
	var capsule := (fused.get_node(^"CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	check(is_equal_approx(capsule.radius, 0.55) and is_equal_approx(fused.body_radius, 0.55), "§3 his body's radius 0.55 (the cart 1.05 m wide): %.2f" % capsule.radius)
	check(is_equal_approx(capsule.height, 1.7), "§3 1.7 m with his cart: %.2f" % capsule.height)
	var look := _look(fused)
	check(look != null, "control: FusedLook")
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"fused")), "the model's file is there: it loads")
		return true
	check_eq(look.model_name, &"fused", "§5 on his own model")
	check(is_equal_approx(look.height, 1.7), "1.7 m with the cart")
	for clip_name: String in FusedLook.CLIPS:
		var name := "%s/%s" % [FusedLook.LIBRARY, clip_name]
		check(look.animation_player.has_animation(name), "his clip %s" % clip_name)
		if not look.animation_player.has_animation(name):
			continue
		var clip := look.animation_player.get_animation(name)
		var strays: Array[String] = []
		for track in clip.get_track_count():
			var bone := String(clip.track_get_path(track).get_concatenated_subnames())
			if not FusedLook.TRACKS.any(func(part: String) -> bool: return bone.contains(part)):
				strays.append(bone)
		check(strays.is_empty() and clip.get_track_count() > 0, "§2 %s moves only his arms, neck and head: %s" % [clip_name, strays])
	check(look.claw_blow > 0.0, "the claw's blow found on his skeleton: %.2f s" % look.claw_blow)
	check(look.skeleton.find_bone("Cart") >= 0 and look.skeleton.find_bone("Claw") >= 0, "dev2's rig: Cart and Claw")
	for old: String in ["Cart", "Cabinet", "Arm"]:
		check(fused.visual.get_node_or_null(NodePath(old)) == null, "no old %s on the model" % old)
	return true


func test_the_cart_as_he_was_put_his_torso_to_the_hero() -> bool:
	_room()
	var player := _player_at(Vector3(6.0, 0.0, -5.0))
	var fused := _fused(Vector3(0.0, 0.0, -5.0), player)
	await physics_frames(1)
	var look := _look(fused)
	if look == null or not look.has_model():
		return true
	var put := look.cart_yaw
	check(put != INF, "control: his cart's yaw fixed")
	# The hero moves round to his south: he faces him, his cart as it was put.
	player.teleport(Vector3(0.0, 0.0, -1.0))
	await physics_frames(40)
	check(is_equal_approx(look.cart_yaw, put), "§8як.9 the cart as he was put (no rail): %.2f, was %.2f" % [look.cart_yaw, put])
	check(absf(angle_difference(look.global_rotation.y, look.cart_yaw)) < 0.01, "the cart stays so as he faces the hero")
	check(fused.global_position.distance_to(Vector3(0.0, 0.0, -5.0)) < 0.01, "§8як.9 he never moves")
	check(absf(look.torso.turn) > deg_to_rad(60.0), "his torso turned to the hero: %.0f°" % rad_to_deg(look.torso.turn))
	var cart := look.skeleton.find_bone("Cart")
	check(look.skeleton.get_bone_pose(cart).is_equal_approx(look.skeleton.get_bone_rest(cart)), "§2 the cart rigid: its bone at rest")
	return true


func test_the_claw_drawn_back_then_through() -> bool:
	_room()
	var player := _player_at(Vector3(0.0, 0.0, -3.0))
	var fused := _fused(Vector3(0.0, 0.0, -5.0), player)
	var look := _look(fused)
	if look == null or not look.has_model():
		return true
	var raised := false
	var struck := false
	var cart := look.skeleton.find_bone("Cart")
	var rigid := true
	for i in 400:
		await physics_frames(1)
		raised = raised or (fused.is_winding_up() and look.mode == FusedLook.Mode.RAISE)
		struck = struck or (raised and look.mode == FusedLook.Mode.STRIKE)
		rigid = rigid and look.skeleton.get_bone_pose(cart).is_equal_approx(look.skeleton.get_bone_rest(cart))
		if struck:
			break
	check(raised, "the telegraph: his claw drawn back")
	check(struck and fused.strikes >= 1, "the blow: through it (%d)" % fused.strikes)
	check(rigid, "§2 the cart rigid through it")
	return true


func test_switched_off_his_torso_bows() -> bool:
	_room()
	var player := _player_at(Vector3(0.0, 0.0, -1.0))
	var fused := _fused(Vector3(0.0, 0.0, -5.0), player)
	await physics_frames(5)
	var look := _look(fused)
	if look == null or not look.has_model():
		return true
	fused.power_off()
	await physics_frames(int(FusedLook.SLUMP_SEC * 60.0) + 10)
	check_eq(look.mode, FusedLook.Mode.LIMP, "§8т.7 switched off: limp")
	check(look.torso.slump > 0.99, "his torso bowed: %.2f" % look.torso.slump)
	check(is_zero_approx(fused.visual.rotation.x), "the cart on the floor: the look not tilted whole")
	return true
