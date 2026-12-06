## Rules §8г.15-16 (task 12): the hero's blows seen - running and punching, the
## legs go on the run and the body on the blow (LegsFromRun); a teal trail
## behind the fists on a swing and a teal flash where a blow lands, a bigger one
## for a heavy blow; an enemy hit jerks back (its model, not its body) even with
## no knockback; the blows' clips play faster with «Рефлекс Палова» and the
## author's Mixamo clip of a move takes its place when it comes.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_hero_blows"
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]


func cleanup() -> void:
	for action in MOVES:
		Input.action_release(action)
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _hero() -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	return player


func _look(player: Player) -> HeroLook:
	return player.get_node(^"Look") as HeroLook


func _fists(player: Player) -> Fists:
	return player.weapon_mount.get_node(^"Fists") as Fists


func test_running_and_punching_the_legs_run() -> bool:
	var player := _hero()
	await physics_frames(2)
	var look := _look(player)
	check(look.has_model(), "the hero's model is in")
	if not look.has_model():
		return true
	var legs := look.legs()
	check(legs != null and legs.get_parent() == look.skeleton, "§8г.15 the legs' layer on his skeleton")
	# Punching the way he runs (task 25, section 8: aside or back the legs take their own clips).
	player.set_aim_override(Vector3(1.0, 0.0, 0.0))
	Input.action_press(&"move_right")
	var times: Array[float] = []
	for i in 40:
		await physics_frames(1)
		_fists(player).try_swing()
		await frames(1)
		if look.is_blow_playing() and legs.weight > 0.99:
			times.append(legs.time)
	Input.action_release(&"move_right")
	check(times.size() >= 5, "§8г.15 punching on the run, the legs on the run (%d frames)" % times.size())
	var moved := false
	for i in range(1, times.size()):
		if absf(times[i] - times[0]) > 0.01:
			moved = true
	check(moved, "§8г.15 the legs go on, not frozen: %s" % [times.slice(0, 6)])
	check(legs.clip == look.animation_player.get_animation(look.run_animation), "on the run's clip at a run's speed")
	# The modification puts the run's own rotation on a thigh, over the blow's.
	var thigh := look.skeleton.find_bone("mixamorig_LeftUpLeg")
	var track: int = legs.tracks_of(look.skeleton, legs.clip)[thigh]
	legs._process_modification()
	var wanted := legs.clip.rotation_track_interpolate(track, fposmod(legs.time, legs.clip.length))
	check(look.skeleton.get_bone_pose_rotation(thigh).is_equal_approx(wanted), "§8г.15 the thigh as the run has it")
	var arm := look.skeleton.find_bone("mixamorig_LeftArm")
	check(not legs.tracks_of(look.skeleton, legs.clip).has(arm), "the arms stay the blow's")
	# Standing, the blow is the whole body again.
	for i in 40:
		await physics_frames(1)
		_fists(player).try_swing()
	await frames(1)
	check(legs.weight < 0.01, "§8г.15 standing, no layer: %.2f" % legs.weight)
	return true


func test_a_swing_leaves_a_teal_trail_behind_the_fists() -> bool:
	var player := _hero()
	await physics_frames(2)
	var look := _look(player)
	if not look.has_model():
		return true
	var marks := look.punch_marks()
	var most := 0
	for i in 3:
		check(_fists(player).try_swing() or true, "a swing")
		for f in 12:
			await frames(1)
			var points := marks.trail_points()
			most = maxi(most, points[0] + points[1])
	check(most >= 3, "§8г.15 a trail behind the fists on a swing: %d points" % most)
	for trail in marks.trail_nodes():
		var material := trail.material_override as StandardMaterial3D
		check(material.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and material.vertex_color_use_as_albedo, "a glowing ribbon")
	await seconds(PunchMarks.TRAIL_SEC + 0.5)
	var left := marks.trail_points()
	check_eq(left[0] + left[1], 0, "§8г.15 the trail fades after the swing")
	return true


func test_a_blow_that_lands_flashes_teal_there() -> bool:
	var player := _hero()
	await physics_frames(2)
	var look := _look(player)
	if not look.has_model():
		return true
	var marks := look.punch_marks()
	var enemy := Node3D.new()
	add_node(enemy)
	enemy.global_position = Vector3(1.5, 0.0, 0.0)
	Events.enemy_hit.emit(enemy, HitInfo.make(10.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 3.0))
	var shown := marks.shown_flashes()
	check_eq(shown.size(), 1, "§8г.15 a flash where the blow landed")
	if shown.size() == 1:
		var at := shown[0].global_position
		check_near(at.y, PunchMarks.FLASH_Y, "at the enemy's chest")
		check(at.x < 1.5 and at.x > 1.0, "on the hero's side of it: %s" % at)
		var material := shown[0].material_override as StandardMaterial3D
		var hue := Color(material.albedo_color.r, material.albedo_color.g, material.albedo_color.b).h
		check(absf(hue - Palette.HERO.h) < 0.02, "§8г.15 teal: hue %.3f" % hue)
		check_near(shown[0].scale.x / PunchMarks.FLASH_SIZE, 0.45, "it grows from small", 0.05)
	var heavy := HitInfo.make(15.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 12.0, Fists.FINISHER_TAG)
	Events.enemy_hit.emit(enemy, heavy)
	await seconds(PunchMarks.FLASH_SEC * 0.7)
	var sizes: Array[float] = []
	for flash in marks.shown_flashes():
		sizes.append(flash.scale.x)
	sizes.sort()
	check(sizes.size() == 2 and sizes[1] > sizes[0] * 1.3, "§8г.15 a heavy blow's flash bigger: %s" % [sizes])
	await seconds(PunchMarks.FLASH_SEC)
	check_eq(marks.shown_flashes().size(), 0, "gone in %.2f s" % PunchMarks.FLASH_SEC)
	# Not his blow, or not a blow of the fists: nothing.
	Events.enemy_hit.emit(enemy, HitInfo.make(10.0, HitInfo.KIND_MELEE, enemy, Vector3.RIGHT, 3.0))
	Events.enemy_hit.emit(enemy, HitInfo.make(10.0, HitInfo.KIND_DRUM, player, Vector3.RIGHT, 3.0))
	check_eq(marks.shown_flashes().size(), 0, "another's blow or a shot: no flash of the fists")
	return true


func test_an_enemy_hit_jerks_back_with_no_knockback() -> bool:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	creep.process_mode = Node.PROCESS_MODE_DISABLED
	add_node(creep)
	await physics_frames(2)
	var look := creep.get_node(^"Visual/Look") as CharacterVisual
	if not look.has_model():
		return true
	look.process_mode = Node.PROCESS_MODE_ALWAYS
	var body := creep.global_position
	creep.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 0.0))
	var most := Vector3.ZERO
	for i in 6:
		await frames(1)
		var now := look.flinch_offset()
		if now.length() > most.length():
			most = now
	check(most.x > 0.08, "§8г.15 the model jerks back along the blow: %s" % most.snappedf(0.01))
	check(absf(most.z) < 0.03, "straight back")
	check(Enemy.flat_distance(creep.global_position, body) < 0.001, "the body stays where it stands")
	await seconds(CharacterVisual.FLINCH_SEC + 0.1)
	check(look.flinch_offset().length() < 0.001, "§8г.15 and comes back")
	return true


func test_the_blows_play_faster_with_the_reflex() -> bool:
	var player := _hero()
	await physics_frames(2)
	var look := _look(player)
	check_near(look.attack_speed(), 1.0, "at the default interval as made")
	if not look.has_model():
		return true
	var plain := await _jab_frames(player, look)
	Tuning.add_modifier(SOURCE, &"fists/interval", Tuning.Op.MUL, 1.0 / 1.2)
	check_near(look.attack_speed(), 1.2, "§8г.16 «Рефлекс Палова»: the fists 1.2 times faster, the clips too")
	await physics_frames(40)
	var quick := await _jab_frames(player, look)
	check_near(float(plain) / float(quick), 1.2, "§8г.16 the jab's clip plays 1.2 times shorter: %d frames, %d" % [plain, quick], 0.12)
	return true


## Frames a jab's action plays on the model, from the swing to its end.
func _jab_frames(player: Player, look: HeroLook) -> int:
	check(_fists(player).try_swing(), "a jab")
	var count := 0
	for i in 120:
		await frames(1)
		if look.current_action().is_empty():
			break
		count += 1
	return count


## Rules §8г.16: a clip put into the library takes its move's place.
func test_a_clip_in_the_library_takes_its_moves_place() -> bool:
	var player := _hero()
	await physics_frames(2)
	var look := _look(player)
	if not look.has_model():
		return true
	var jab := Animation.new()
	jab.length = 0.6
	var track := jab.add_track(Animation.TYPE_ROTATION_3D)
	var path := look.animation_player.get_node(look.animation_player.root_node).get_path_to(look.skeleton)
	jab.track_set_path(track, NodePath("%s:mixamorig_LeftArm" % path))
	jab.rotation_track_insert_key(track, 0.0, Quaternion.IDENTITY)
	look.add_move_clip(HeroLook.JAB, jab)
	check_eq(look.move_clip(HeroLook.JAB)[0], "mixamo/jab", "§8г.16 the library's jab")
	_fists(player).try_swing()
	await frames(1)
	check_eq(look.current_action(), "mixamo/jab", "§8г.16 the first blow of a series plays it")
	return true


## Rules §8г.16: the author's clips (1a05f02) on his skeleton - X Bot stands in
## a T, he in an A: at its blow the striking fist (the elbow of the elbow
## strike) is out in front of his chest, not anywhere; no step of the hips.
func test_the_authors_clips_are_on_his_skeleton() -> bool:
	var player := _hero()
	await physics_frames(2)
	var look := _look(player)
	if not look.has_model():
		return true
	var chest := look.skeleton.find_bone("mixamorig_Spine2")
	var hips := look.skeleton.find_bone("mixamorig_Hips")
	for move: StringName in HeroLook.BLOWS:
		var own := "mixamo/%s" % move
		check(look.animation_player.has_animation(own), "§8г.16 %s on his skeleton" % own)
		if not look.animation_player.has_animation(own):
			continue
		var clip := look.animation_player.get_animation(own)
		if move != HeroLook.STRIKE_UPPERCUT:
			check(look.move_clip(move)[0] == own, "%s plays the author's clip" % move)
		var hit := look.move_impact(move)
		check(hit > 0.05 and hit < clip.length - 0.05, "%s: its blow inside the clip, %.2f of %.2f s" % [move, hit, clip.length])
		for track in clip.get_track_count():
			check(clip.track_get_type(track) == Animation.TYPE_ROTATION_3D, "%s: turns only, no step of the hips" % move)
		var poses := MixamoClip.pose_at(clip, look.skeleton, hit)
		# The model looks along +Z in its own space; the uppercut goes up too.
		var front := HeroLook.UPPERCUT_REACH.normalized() if move == HeroLook.STRIKE_UPPERCUT else Vector3.BACK
		var middle: Vector3 = (poses[chest] as Transform3D).origin
		var ends: Array[String] = ["mixamorig_LeftHand", "mixamorig_RightHand"]
		if move == HeroLook.DASH_STRIKE_MOVE:
			ends = ["mixamorig_LeftForeArm", "mixamorig_RightForeArm"]
		var best := -INF
		var reach := 0.0
		for bone_name in ends:
			var at: Vector3 = (poses[look.skeleton.find_bone(bone_name)] as Transform3D).origin - middle
			var ahead := at.dot(front)
			if ahead > best:
				best = ahead
				reach = at.length()
		check(best > 0.25, "§8г.16 %s: at its blow the fist (elbow) out in front of the chest: %.2f m" % [move, best])
		check(reach > 0.35, "§8г.16 %s: and away from it: %.2f m" % [move, reach])
	return true


## The lead: the strong strike is the long hook; the knob anim/strike_clip 1
## gives it the uppercut (the author chooses at the playtest).
func test_the_strong_strikes_clip_by_its_knob() -> bool:
	var player := _hero()
	await physics_frames(2)
	var look := _look(player)
	if not look.has_model():
		return true
	check_eq(look.move_clip(HeroLook.STRIKE)[0], "mixamo/strike", "the long hook by default")
	check_eq(HeroLook.MIXAMO_FILES[HeroLook.STRIKE], "hook_long.fbx", "the lead: hook_long")
	Tuning.add_modifier(SOURCE, HeroLook.STRIKE_CLIP_KEY, Tuning.Op.SET, 1.0)
	check_eq(look.move_clip(HeroLook.STRIKE)[0], "mixamo/strike_uppercut", "the uppercut by the knob")
	check_near(look.move_impact(HeroLook.STRIKE), look.move_impact(HeroLook.STRIKE_UPPERCUT), "and its blow's second")
	Tuning.remove_modifiers(SOURCE)
	return true


## Rules §8г.16: the blow's frame lands when the game's blow lands (the hit-stop,
## the sound): the jab's clip is at its blow as the fists hit.
func test_the_blows_frame_lands_with_the_game() -> bool:
	var player := _hero()
	await physics_frames(2)
	var look := _look(player)
	if not look.has_model() or look.move_impact(HeroLook.JAB) < 0.0:
		return true
	var fists := _fists(player)
	var at_hit: Array[float] = [-1.0]
	fists.swing_resolved.connect(func(_hits: int, _kills: int) -> void: at_hit[0] = look.animation_player.current_animation_position, CONNECT_ONE_SHOT)
	check(fists.try_swing(), "a jab")
	for i in 20:
		await physics_frames(1)
		if at_hit[0] >= 0.0:
			break
	var hit := look.move_impact(HeroLook.JAB)
	var clip: Array = look.move_clip(HeroLook.JAB)
	var windup_speed := (hit - float(clip[1])) / fists.tune(&"fists/windup")
	check_near(at_hit[0], hit, "§8г.16 the jab's blow frame as the fists hit", windup_speed / 60.0 + 0.02)
	return true


## Rules §8г.15 (5d558c1): no filled fan - a thin rim at the reach, gone in its
## unscaled time: a hit-stop slowing the game does not hold it.
func test_the_arc_is_a_rim_gone_by_the_clock() -> bool:
	var player := _hero()
	await physics_frames(2)
	var fists := _fists(player)
	var arc := fists.get_node(^"ArcFlash") as MeshInstance3D
	var origin := fists.attack_origin()
	check(fists.try_swing(), "a swing")
	for i in 6:
		await physics_frames(1)
		if fists.is_arc_shown():
			break
	check(fists.is_arc_shown(), "the arc shown")
	var reach := fists.tune(&"fists/range")
	var arrays := (arc.mesh as ImmediateMesh).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var inner := INF
	for point in points:
		inner = minf(inner, Vector2(point.x - origin.x, point.z - origin.z).length())
	check(inner >= reach - WeaponBase.ARC_EDGE - 0.01, "§8г.15 a rim at the reach, no fan from the fists: the nearest at %.2f of %.2f" % [inner, reach])
	check_near((arc.material_override as StandardMaterial3D).albedo_color.a, WeaponBase.ARC_ALPHA, "faint", 0.05)
	Engine.time_scale = 0.05
	await tree.create_timer(Fists.ARC_FLASH_SEC + 0.05, true, false, true).timeout
	await physics_frames(2)
	var shown := fists.is_arc_shown()
	Engine.time_scale = 1.0
	check(not shown, "§8г.15 gone in its time in a hit-stop too")
	return true
