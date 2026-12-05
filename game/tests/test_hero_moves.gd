## Rules §8г.22 (task 12, the author: «добавляй анимации»): the hero's boxing
## stance standing; a light hurt as a layer over his body (the legs run on, a
## blow of his not broken by it), a heavy one (a brute, the boss, a blast) with
## the whole body; his death on a knee, from a heavy blow flying back - its
## last frame held, his hips down to the floor.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")


func cleanup() -> void:
	Input.action_release(&"move_right")
	super.cleanup()


func _hero() -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	return player


func _look(player: Player) -> HeroLook:
	return player.get_node(^"Look") as HeroLook


func test_standing_he_keeps_his_boxing_stance() -> bool:
	var player := _hero()
	await physics_frames(3)
	var look := _look(player)
	if not look.has_model():
		return true
	check_eq(look.idle_animation, "mixamo/idle", "§8г.22 his stance: idle_boxing")
	check_eq(String(look.animation_player.assigned_animation), "mixamo/idle", "standing: the stance")
	check(look.animation_player.is_playing(), "it plays, not a held frame")
	check_eq(look.animation_player.get_animation("mixamo/idle").loop_mode, Animation.LOOP_LINEAR, "round")
	var at := look.animation_player.current_animation_position
	await seconds(0.3)
	check(absf(look.animation_player.current_animation_position - at) > 0.1, "it bounces on")
	Input.action_press(&"move_right")
	await seconds(0.4)
	check_eq(String(look.animation_player.assigned_animation), look.run_animation, "running: the run")
	Input.action_release(&"move_right")
	await seconds(0.6)
	check_eq(String(look.animation_player.assigned_animation), "mixamo/idle", "and the stance again")
	return true


func test_a_light_hit_is_a_layer_a_heavy_one_the_whole_body() -> bool:
	var player := _hero()
	await physics_frames(3)
	var look := _look(player)
	if not look.has_model():
		return true
	player.health.apply_hit(HitInfo.make(3.0, HitInfo.KIND_MELEE, null, Vector3.BACK, 0.0))
	await frames(1)
	check_eq(look.current_action(), "mixamo/hurt_small", "§8г.22 a light hit: the light hurt")
	# Running, the legs go on under it.
	Input.action_press(&"move_right")
	await seconds(0.15)
	player.health.apply_hit(HitInfo.make(3.0, HitInfo.KIND_MELEE, null, Vector3.BACK, 0.0))
	await frames(3)
	if look.current_action() == "mixamo/hurt_small":
		check(look.legs().weight > 0.0, "§8г.22 a light hurt: the legs run on")
	# A blow of his is not broken by a light hit.
	await seconds(0.6)
	var fists := player.weapon_mount.get_node(^"Fists") as Fists
	check(fists.try_swing(), "a jab")
	await frames(1)
	var blow := look.current_action()
	player.health.apply_hit(HitInfo.make(3.0, HitInfo.KIND_MELEE, null, Vector3.BACK, 0.0))
	await frames(1)
	check_eq(look.current_action(), blow, "§8г.22 a light hit does not break his blow")
	# A heavy one does, with the whole body: the legs' layer off.
	player.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.BACK, 12.0, Kamikaze.BLAST_TAG))
	await frames(4)
	check_eq(look.current_action(), "mixamo/hurt_large", "§8г.22 a blast: the heavy hurt")
	check(look.legs().weight < 1.0, "§8г.22 with the whole body: no legs' layer under it")
	check(HeroLook.is_heavy(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.BACK, HeroLook.HEAVY_KNOCKBACK)), "a hard push is heavy")
	check(not HeroLook.is_heavy(HitInfo.make(9.0, HitInfo.KIND_MELEE, null, Vector3.BACK, 3.0)), "a creep's blow is light")
	Input.action_release(&"move_right")
	return true


func test_his_death_on_a_knee_or_flying_back() -> bool:
	for heavy: bool in [false, true]:
		var player := _hero()
		await physics_frames(3)
		var look := _look(player)
		if not look.has_model():
			return true
		var hit := HitInfo.make(1000.0, HitInfo.KIND_AREA if heavy else HitInfo.KIND_MELEE, null, Vector3.BACK, 14.0 if heavy else 2.0)
		hit.true_damage = true
		player.health.apply_hit(hit)
		await frames(2)
		var clip := "mixamo/death_flyback" if heavy else "mixamo/death_knee"
		check_eq(look.current_action(), clip, "§8г.22 %s" % ("from a heavy blow he flies back" if heavy else "he falls on a knee"))
		check(look.is_dead_look(), "dead")
		var length := look.animation_player.get_animation(clip).length
		var hips := look.skeleton.find_bone("mixamorig_Hips")
		var rest := look.skeleton.get_bone_global_rest(hips).origin.y
		var end := MixamoClip.pose_at(look.animation_player.get_animation(clip), look.skeleton, length)
		check((end[hips] as Transform3D).origin.y < rest - 0.35, "§8г.22 down to the floor: his hips %.2f from %.2f" % [(end[hips] as Transform3D).origin.y, rest])
		await seconds(length + 0.3)
		check_eq(look.current_action(), clip, "its last frame held")
		player.queue_free()
		await frames(2)
	return true


## The lead (R-65): from the slam on he moves - a step while he lies gets him up
## at once, the model never slides over the floor lying.
func test_a_step_while_he_lies_gets_him_up() -> bool:
	var player := _hero()
	player.global_position = Vector3.ZERO
	var holder := Node3D.new()
	add_node(holder)
	holder.global_position = Vector3(-1.2, 0.0, 0.0)
	await physics_frames(3)
	var look := _look(player)
	if not look.has_model():
		return true
	check(player.seize(holder, 0.05), "control: seized")
	await seconds(CharacterVisual.BLEND_SEC + 0.05)
	player.release_seized(Vector3.ZERO)
	player.health.apply_hit(HitInfo.make(5.0, HitInfo.KIND_AREA, null, Vector3.LEFT, 0.0, Brute.GRAB_TAG))
	await frames(2)
	check_eq(look.current_action(), "mixamo/grab_fall", "control: slammed, down")
	Input.action_press(&"move_right")
	var up := false
	for i in 8:
		await physics_frames(1)
		up = up or look.is_rising()
	check(up, "R-65 a step while he lies: up at once (%s)" % look.current_action())
	Input.action_release(&"move_right")
	return true


## The eye pass (task 12): a heavy blow turns him to it and he flies along it,
## not through a wall behind him - with one there he falls on a knee; the body
## stays where the blow found it; the aim's arrow goes with his life and comes
## back with it (the playground stands him up).
func test_his_death_flies_along_the_blow_never_through_a_wall() -> bool:
	for walled: bool in [false, true]:
		var player := _hero()
		player.global_position = Vector3(0.0, Player.FLOOR_Y, 0.0)
		var wall: StaticBody3D = null
		if walled:
			wall = StaticBody3D.new()
			wall.collision_layer = Layers.WORLD
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.3, 2.0, 4.0)
			shape.shape = box
			wall.add_child(shape)
			add_node(wall)
			# The blow comes from the west (pushes east; not his own facing at
			# rest, so his turn shows): the wall 0.8 m east.
			wall.global_position = Vector3(0.8, 1.0, 0.0)
		await physics_frames(3)
		var look := _look(player)
		if not look.has_model():
			return true
		var hit := HitInfo.make(1000.0, HitInfo.KIND_AREA, null, Vector3.RIGHT, 14.0)
		hit.true_damage = true
		player.health.apply_hit(hit)
		await physics_frames(10)
		var clip := "mixamo/death_knee" if walled else "mixamo/death_flyback"
		check_eq(look.current_action(), clip, "a wall 0.8 m behind: a knee; open: the flight" if walled else "open behind him: he flies back")
		check(absf(angle_difference(look.rotation.y, atan2(Vector3.RIGHT.x, Vector3.RIGHT.z))) < 0.01, "he turned to the blow: %.2f" % look.rotation.y)
		check(Vector2(player.global_position.x, player.global_position.z).length() < 0.05, "the body stays where the blow found it: %s" % player.global_position)
		var arrow := player.get_node(DashVanish.ARROW) as Node3D
		check(not arrow.visible, "the aim's arrow gone with his life")
		player.health.reset()
		await frames(2)
		check(not look.is_dead_look() and look.current_action().is_empty(), "stood up: alive again")
		check(arrow.visible, "the arrow back")
		player.queue_free()
		if wall != null:
			wall.queue_free()
		await frames(2)
	return true


## The lead (rules §8г.22, R-65): seized, he hangs in its hands turned to it,
## thrown back (the flight's frame 0.14 s, 31-43 degrees); the slam drops him to
## the floor, no death, he lies 0.15 s and is up in his stance 0.4 s after; let go
## unhurt (the holder killed and freed that very frame too) - the stance.
func test_in_the_brute_s_hands_he_hangs_thrown_back() -> bool:
	for slammed: bool in [true, false]:
		var player := _hero()
		player.global_position = Vector3.ZERO
		var holder := Node3D.new()
		# Not add_node: freed here at the let-go, as a killed brute is.
		tree.root.add_child(holder)
		holder.global_position = Vector3(-1.2, 0.0, 0.0)
		await physics_frames(3)
		var look := _look(player)
		if not look.has_model():
			return true
		var clip := "mixamo/grab_fall"
		var held := HeroLook.GRAB_HELD_SEC
		var fall := look.animation_player.get_animation(clip)
		var hips := look.skeleton.find_bone("mixamorig_Hips")
		var head := look.skeleton.find_bone("mixamorig_Head")
		var pose := MixamoClip.pose_at(fall, look.skeleton, held)
		var spine: Vector3 = (pose[head] as Transform3D).origin - (pose[hips] as Transform3D).origin
		var lean := rad_to_deg(atan2(-spine.z, spine.y))
		check(lean >= 25.0, "§8г.22 his body thrown back in the held frame: %d degrees" % roundi(lean))
		var touch := look.touch_second()
		var rest_y := look.skeleton.get_bone_global_rest(hips).origin.y
		var down: Transform3D = MixamoClip.pose_at(fall, look.skeleton, touch)[hips]
		check(touch > held and down.origin.y < rest_y * 0.5, "down on the floor at %.2f s: his hips %.2f of %.2f" % [touch, down.origin.y, rest_y])
		var start: Transform3D = MixamoClip.pose_at(fall, look.skeleton, 0.0)[hips]
		check(Vector2(down.origin.x - start.origin.x, down.origin.z - start.origin.z).length() < 0.05, "he lands where he is slammed: the fall keeps its height only")
		check(player.seize(holder, 3.0), "control: seized")
		await seconds(CharacterVisual.BLEND_SEC + 0.05)
		check_eq(look.current_action(), clip, "§8г.22 in its hands: thrown back")
		check(not look.animation_player.is_playing(), "held, not played")
		check_near(look.animation_player.current_animation_position, held, "at the held frame", 0.02)
		check(absf(angle_difference(look.rotation.y, atan2(1.0, 0.0))) < 0.05, "turned to the one holding him: %.2f" % look.rotation.y)
		# On the drawn skeleton (not the clip's numbers): his head behind his hips,
		# away from the one holding him (who stands to the west).
		var world_hips := look.skeleton.global_transform * look.skeleton.get_bone_global_pose(hips).origin
		var world_head := look.skeleton.global_transform * look.skeleton.get_bone_global_pose(head).origin
		var drawn := world_head - world_hips
		var drawn_lean := rad_to_deg(atan2(drawn.x, drawn.y))
		check(drawn_lean >= 20.0, "§8г.22 drawn thrown back, away from it: %d degrees" % roundi(drawn_lean))
		# A hit while he hangs keeps the pose.
		player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 0.0))
		await frames(2)
		check(not look.animation_player.is_playing() and look.current_action() == clip, "a hit while held: the pose stays")
		if slammed:
			player.release_seized(Vector3.ZERO)
			player.health.apply_hit(HitInfo.make(5.0, HitInfo.KIND_AREA, null, Vector3.LEFT, 0.0, Brute.GRAB_TAG))
			await frames(2)
			check_eq(look.current_action(), clip, "§8г.22 the slam: the fall plays on")
			check(look.animation_player.current_animation_position >= held - 0.01, "from the held frame: %.2f" % look.animation_player.current_animation_position)
			check(not look.is_dead_look(), "no death")
			await seconds(HeroLook.GRAB_DROP_SEC + 0.03)
			check_near(look.animation_player.current_animation_position, touch, "down on the floor in %.2f s" % HeroLook.GRAB_DROP_SEC, 0.02)
			await seconds(HeroLook.GRAB_DOWN_SEC - HeroLook.GRAB_DROP_SEC)
			check(look.is_rising(), "R-65 lies 0.15 s, then gets up (%s)" % look.current_action())
			await seconds(HeroLook.GRAB_RISE_SEC)
		else:
			# The holder killed and freed: the player lets go on his own.
			holder.free()
			await frames(3)
		check(look.current_action().is_empty(), "then his stance (%s)" % ("after the slam" if slammed else "let go unhurt"))
		if slammed:
			check_eq(String(look.animation_player.assigned_animation), "mixamo/idle", "he rises into his stance")
		check(look.holder() == null, "no one holds him")
		player.queue_free()
		if is_instance_valid(holder):
			holder.queue_free()
		await frames(2)
	return true
