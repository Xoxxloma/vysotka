## Task 25, section 8 (rules §8яд, the animations by frames): the hero's legs under
## a blow walk the way he goes (Mixamo's backwards walk and run, side steps); the
## brute's piston and ram windups reach their pose at a blow's speed and hold it,
## trembling, the piston hissing and steaming, and he stands on his stance; the
## three's wrists stay by their forearms (their hands' A pose turned onto the T by
## another finger's bone: they have no HandMiddle1).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_anim25"
## The most a hand bends off its forearm's line in any of their clips (degrees):
## 76 after the fix, 107-114 before it.
const WRIST_MOST := 80.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	for action: StringName in [&"move_right", &"move_left", &"punch"]:
		Input.action_release(action)
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _room() -> void:
	var layout := RoomLayout.new()
	layout.id = &"anim25_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 4.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 4.0)
	add_node(_player)


# --- the hero's legs ------------------------------------------------------------------

func test_the_legs_take_the_way_he_goes() -> bool:
	check_eq(HeroLook.legs_move_for(1.0, 0.0, false), &"", "within 45° of his front: his walk")
	check_eq(HeroLook.legs_move_for(0.75, 0.66, true), &"", "and his run")
	check_eq(HeroLook.legs_move_for(-1.0, 0.0, false), HeroLook.WALK_BACK, "§8яд.8 his back: the backwards walk")
	check_eq(HeroLook.legs_move_for(-0.9, 0.1, true), HeroLook.RUN_BACK, "running: the backwards run")
	check_eq(HeroLook.legs_move_for(0.0, 1.0, false), HeroLook.STRAFE_RIGHT, "to his right: a side step right")
	check_eq(HeroLook.legs_move_for(0.2, -0.98, true), HeroLook.STRAFE_LEFT, "to his left: a side step left")
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await physics_frames(2)
	var look := player.get_node(^"Look") as HeroLook
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	for move: StringName in HeroLook.LEGS_MOVES:
		var name := look._clip_name(move)
		check(look.animation_player.has_animation(name), "§8яд.8 the lead's clip on him: %s" % name)
		if not look.animation_player.has_animation(name):
			continue
		check_eq(look.animation_player.get_animation(name).loop_mode, Animation.LOOP_LINEAR, "%s round" % move)
		var own := look._legs_speed(name)
		check(own > 0.4 and own < 8.0, "%s: its own speed by its planted foot %.2f m/s" % [move, own])
	return true


## Punching to -X while going to +X: the legs on the backwards clip, played on.
func test_punching_back_while_going_on_the_legs_go_backwards() -> bool:
	_room()
	await physics_frames(2)
	var look := _player.get_node(^"Look") as HeroLook
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	_player.set_aim_override(Vector3(-1.0, 0.0, 0.0))
	Input.action_press(&"move_right")
	var fists := _player.weapon_mount.get_node(^"Fists") as Fists
	var clips := {}
	var times: Array[float] = []
	for i in 40:
		await physics_frames(1)
		fists.try_swing()
		await frames(1)
		var legs := look.legs()
		if look.is_blow_playing() and legs.weight > 0.99 and legs.clip != null:
			clips[legs.clip.resource_name if legs.clip.resource_name != "" else str(legs.clip.get_instance_id())] = legs.clip
			times.append(legs.time)
	Input.action_release(&"move_right")
	var backs := [look.animation_player.get_animation(look._clip_name(HeroLook.RUN_BACK)), look.animation_player.get_animation(look._clip_name(HeroLook.WALK_BACK))]
	check(times.size() >= 5, "punching while going back (%d frames)" % times.size())
	var on_back := not clips.is_empty()
	for clip: Animation in clips.values():
		on_back = on_back and backs.has(clip)
	check(on_back, "§8яд.8 the legs on the backwards clip, not the forward one reversed")
	var moved := false
	for i in range(1, times.size()):
		if absf(times[i] - times[0]) > 0.01:
			moved = true
	check(moved, "and played on, not frozen")
	return true


# --- the brute's windups --------------------------------------------------------------

func _brute() -> Brute:
	Tuning.add_modifier(SOURCE, &"brute/speed", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"brute/damage", Tuning.Op.SET, 0.0)
	# No blow of his own choice: the test enters the windups.
	Tuning.add_modifier(SOURCE, &"brute/leap_length", Tuning.Op.SET, 0.0)  # Task 60.9: no «Наскок».
	Tuning.add_modifier(SOURCE, &"brute/slam_close", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"brute/charge_min_range", Tuning.Op.SET, 100.0)
	_room()
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(_player, _arena.nav)
	brute.position = Vector3(0.0, 0.0, -1.0)
	add_node(brute)
	return brute


func _seconds(seconds: float) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = Vector3(0.0, 0.0, 4.0)
		_player.health.heal(1000.0)


func test_the_brute_s_windups_reach_their_pose_and_hold_it() -> bool:
	var brute := _brute()
	await _seconds(0.3)
	var look := SkinShell.look_of(brute) as BruteLook
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	var hisses := [0]
	var count := func(_who: Node3D) -> void: hisses[0] += 1
	Events.brute_piston_windup.connect(count)
	for move: Array in [[Brute.State.PISTON, BruteLook.LEAN_BACK, "the piston's lean back", &"brute/piston_windup"], [Brute.State.CHARGE_WINDUP, BruteLook.HUNCH, "the ram's hunch", &"brute/charge_windup"]]:
		brute.global_position = Vector3(0.0, 0.0, -1.0)
		brute._enter(move[0])
		await _seconds(0.1)
		var early := look.pose
		check(early.distance_to(move[1]) > BruteLook.TREMBLE * 2.0, "§8яд.8 %s on its way at 0.1 s" % move[2])
		await _seconds(BruteLook.WINDUP_TO_POSE + 0.05 - 0.1)
		check(look.pose.distance_to(move[1]) <= BruteLook.TREMBLE + 0.005, "§8яд.8 %s reached in %.2f s at a blow's speed: %s" % [move[2], BruteLook.WINDUP_TO_POSE, look.pose])
		var steam := look.steam()
		check(steam != null and steam.emitting, "§8яд.8 the piston steams while %s holds" % move[2])
		# Task 79.2: the windups 0.6 / 0.7 s now (were 0.8 / 1) - held to 0.05 s before their end.
		await _seconds(brute.tune(move[3]) - BruteLook.WINDUP_TO_POSE - 0.1)
		check(look.pose.distance_to(move[1]) <= BruteLook.TREMBLE + 0.005, "held to the windup's end: %s" % look.pose)
		await _seconds(2.5)
	Events.brute_piston_windup.disconnect(count)
	check_eq(hisses[0], 1, "§8яд.8 the piston's windup hisses (Events.brute_piston_windup)")
	brute._enter(Brute.State.IDLE)
	await _seconds(0.4)
	check(look.steam() == null or not look.steam().emitting, "no steam out of a windup")
	return true


func test_the_brute_stands_on_his_stance() -> bool:
	var brute := _brute()
	await _seconds(0.6)
	var look := SkinShell.look_of(brute) as BruteLook
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	var stance := "%s/%s" % [BruteLook.GRAB_LIBRARY, BruteLook.STANCE]
	check(look.animation_player.has_animation(stance), "§8яд.8 his stance: the grab clip's first frame")
	check_eq(look.idle_animation, stance, "standing, his stance - not a walk's frame frozen")
	brute._enter(Brute.State.PISTON)
	await _seconds(0.2)
	check_eq(String(look.animation_player.current_animation), stance, "§8яд.8 under the piston's windup he stands on it")
	return true


# --- the three's wrists ---------------------------------------------------------------

func test_the_three_s_wrists_stay_by_their_forearms() -> bool:
	for name: String in MixamoClip.HANDS:
		check(MixamoClip.POINTS_TO_ELSE.has(name), "§8яд.8 the hand's direction by another finger's bone: %s" % name)
	for who: String in ["doctor", "engineer", "teacher"]:
		var figure := (load("res://allies/%s.tscn" % who) as PackedScene).instantiate() as Node3D
		add_node(figure)
		await frames(12)
		var look: Node = figure.find_child("Look", true, false)
		var skeleton: Skeleton3D = look.get(&"skeleton") if look != null else null
		if skeleton == null:
			check(not ArtModel.models_on(), "control: the %s's model there with the art on" % who)
			continue
		var anim: AnimationPlayer = look.get(&"animation_player")
		var worst := 0.0
		var worst_at := ""
		for side in ["Left", "Right"]:
			var fore := skeleton.find_bone("mixamorig_%sForeArm" % side)
			var hand := skeleton.find_bone("mixamorig_%sHand" % side)
			var tip := -1
			for finger in ["HandMiddle1", "HandMiddle4", "HandIndex1"]:
				tip = skeleton.find_bone("mixamorig_%s%s" % [side, finger])
				if tip >= 0:
					break
			if fore < 0 or hand < 0 or tip < 0:
				continue
			for library_name in anim.get_animation_library_list():
				var library := anim.get_animation_library(library_name)
				for clip_name in library.get_animation_list():
					var clip := library.get_animation(clip_name)
					for k in 24:
						var pose := MixamoClip.pose_at(clip, skeleton, clip.length * k / 23.0)
						var a := ((pose[hand] as Transform3D).origin - (pose[fore] as Transform3D).origin).normalized()
						var b := ((pose[tip] as Transform3D).origin - (pose[hand] as Transform3D).origin).normalized()
						var bend := rad_to_deg(a.angle_to(b))
						if bend > worst:
							worst = bend
							worst_at = "%s %s" % [clip_name, side]
		check(worst > 0.0 and worst <= WRIST_MOST, "§8яд.8 the %s's hands by their forearms: at most %.0f° (%s)" % [who, worst, worst_at])
		figure.queue_free()
	return true


## game-developer-3's find (task 25): soft dust, smoke and steam sprites keep the
## particle's scale - without it the slots not yet emitted drew as full-size black
## squares at the emitter, and the scale curves did nothing.
func test_soft_puffs_keep_their_scale() -> bool:
	var material := ChamberFx._soft_particles()
	check_eq(material.billboard_mode, BaseMaterial3D.BILLBOARD_PARTICLES, "turned to the camera")
	check(material.billboard_keep_scale, "§8яд.5в their scale kept: no black squares, the curves work")
	return true
