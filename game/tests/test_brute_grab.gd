## Rules §8г.22: the brute's grab is the author's Mixamo «Grab And Slam» on its
## skeleton - to its catch through the windup (0.7 s), the piston's arm held
## down; from the catch to the slam through the hold (0.5 s), the whole clip,
## its dip cut and its turn taken out (one slam, before the brute, §7); the
## hero in its hands.
extends TestCase

const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")


func test_the_clip_on_it_catches_and_slams_before_it() -> bool:
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(null, null)
	add_node(brute)
	var look := _look(brute)
	check(look != null, "control: its look")
	if look == null or not look.has_model():
		return true
	check(not look.grab_clip.is_empty(), "§8г.22 the author's grab_slam on it")
	check(look.grab_catch > 0.0 and look.grab_slam > look.grab_catch, "its catch %.2f, then its slam %.2f" % [look.grab_catch, look.grab_slam])
	var clip := look.animation_player.get_animation(look.grab_clip)
	var skeleton := look.skeleton
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	var head := skeleton.find_bone(BruteLook.HEAD)
	var at_catch: Dictionary = MixamoClip.pose_at(clip, skeleton, look.grab_catch)
	var from := BruteLook._yaw_of((at_catch[hips] as Transform3D).basis.get_rotation_quaternion())
	var turn := 0.0
	for i in 21:
		var at := lerpf(look.grab_catch, look.grab_slam, float(i) / 20.0)
		var pose: Dictionary = MixamoClip.pose_at(clip, skeleton, at)
		turn = maxf(turn, absf(angle_difference(from, BruteLook._yaw_of((pose[hips] as Transform3D).basis.get_rotation_quaternion()))))
	check(turn < deg_to_rad(50.0), "the lead: no spin through the hold (as made, some 120°): %.0f°" % rad_to_deg(turn))
	var at_slam: Dictionary = MixamoClip.pose_at(clip, skeleton, look.grab_slam)
	var bend := (at_slam[head] as Transform3D).origin - (at_slam[hips] as Transform3D).origin
	check(absf(atan2(bend.x, bend.z)) < deg_to_rad(10.0), "§7 the slam before it: bent %.0f° off its front" % rad_to_deg(atan2(bend.x, bend.z)))
	check(bend.z > 0.2, "bent forward over him: %.2f" % bend.z)
	var windup := look.animation_player.get_animation(look.grab_windup_clip)
	for track in windup.get_track_count():
		if BruteLook.PISTON_BONES.has(String(windup.track_get_path(track).get_concatenated_subnames())):
			check(windup.track_get_key_count(track) <= 1, "the lead: the piston's arm held still through the windup")
	return true


func test_the_hero_is_in_its_hands_and_slammed_before_it() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"open")
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, -1.3)
	add_node(player)
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(player, arena.nav)
	add_node(brute)
	var look := _look(brute)
	if look == null or not look.has_model() or look.grab_clip.is_empty():
		return true
	var waited := 0
	while brute.state != Brute.State.GRAB_WINDUP and waited < 60:
		await physics_frames(1)
		waited += 1
	check_eq(brute.state, Brute.State.GRAB_WINDUP, "control: up close in front, it winds up the grab")
	await physics_frames(3)
	check_eq(look.current_action(), look.grab_windup_clip, "§8г.22 the windup is the clip without the piston's arm")
	check(look.animation_player.current_animation_position <= look.grab_catch + 0.02, "to its catch: %.2f" % look.animation_player.current_animation_position)
	check(look.arms_raise() == null or is_zero_approx(look.arms_raise().amount), "the arms the clip's, ArmsRaise at rest")
	waited = 0
	while brute.state != Brute.State.GRAB_HOLD and waited < 90:
		await physics_frames(1)
		waited += 1
	check_eq(brute.state, Brute.State.GRAB_HOLD, "control: caught")
	if brute.state != Brute.State.GRAB_HOLD:
		return true
	var front: Vector3 = brute.get(&"_grab_direction")
	var across := front.cross(Vector3.UP)
	check(brute.get_collision_exceptions().has(player), "held close: their bodies do not push apart")
	# He is put by the hands of the frame before (the look poses after physics).
	var hands_before := look.grab_hands()
	var frames := 0
	var off_hands := 0.0
	var nearest := INF
	var highest := 0.0
	var aside := 0.0
	var last_height := 0.0
	var up := false
	var downs := 0
	await physics_frames(1)
	while brute.state == Brute.State.GRAB_HOLD and frames < 40:
		check(look.current_action() == look.grab_clip, "the whole clip from the catch")
		var hero := player.global_position - brute.global_position
		var hands := hands_before - brute.global_position
		off_hands = maxf(off_hands, absf(hero.dot(across) - hands.dot(across)))
		off_hands = maxf(off_hands, absf(hero.y - maxf(hands.y - Brute.HELD_CHEST, 0.0)))
		nearest = minf(nearest, hero.dot(front))
		highest = maxf(highest, hero.y)
		aside = maxf(aside, absf(hero.dot(across)))
		last_height = hero.y
		if hero.y > 0.6:
			up = true
		elif up and hero.y < 0.15:
			up = false
			downs += 1
		hands_before = look.grab_hands()
		await physics_frames(1)
		frames += 1
	check(off_hands < 0.05, "the lead: in its hands, across and up: %.2f m off" % off_hands)
	check(nearest >= brute.body_radius + Brute.HELD_CLEAR - 0.01, "a little off its chest: %.2f m" % nearest)
	check(highest > 0.8, "lifted: %.2f m" % highest)
	check(aside < 0.7, "before it, not beside it: %.2f m aside" % aside)
	check(last_height < 0.15, "down by the slam: %.2f m" % last_height)
	check_eq(downs, 1, "the lead: one slam - lifted, heaved and down once (the clip's dip cut)")
	check(not player.is_seized(), "let go")
	check(not brute.get_collision_exceptions().has(player), "their bodies collide again")
	var landed := player.global_position - brute.global_position
	check(landed.dot(front) >= brute.body_radius, "§7 down before it: %.2f m" % landed.dot(front))
	return true


func _look(brute: Brute) -> BruteLook:
	for node in brute.find_children("*", "Node3D", true, false):
		if node is BruteLook:
			return node as BruteLook
	return null
