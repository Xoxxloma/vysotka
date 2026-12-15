## Acceptance, rules 8g.17 (task 12, 78ea5df): the boss's change of persona is a glitch,
## not the library's body clips (she held her head, was shocked, stamped). The times of
## 7a.7 (phase 1): 0-0.3 s she freezes in the pose the change caught her in, the pose
## jerking back and forth in pieces of 2-3 frames like a stuck video, violet noise on
## her body only; 0.3-1.1 s the drum-head turns, the tool goes in noise; 1.1-1.4 s the
## new face's eyes; 1.4-1.75 s the «reboot» into the new persona's stance, the tool
## comes into her hand out of the noise. Phase 2, phase 3 (0.9 s) and the finale: the
## same glitch in their time. (Its mechanics - stunned, open x1.5, 1.75 / 1.5 / 0.9 s:
## test_qa_boss.)
##
## The code (game-developer's piece G): BossLook.is_stuttering(), stuck_pose(),
## noisy_tools(), body_meshes() with a material_overlay (&"color", &"strength").
## (game-developer's 5f33705.)
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const HERO := Vector3(-3.0, 0.0, 0.75)
const CALM := {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0}
## The library's clips of the old change and finale (the author: «плохая анимация всего тела»).
const OLD_CLIPS: Array[String] = ["head_hold_in_pain", "electrocution_reaction", "angry_ground_stomp", "zombie_scream"]

var _b: Enemy
var _clips: Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> BossLook:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	_b = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	_b.setup(player, arena.nav)
	_b.position = HERO + Vector3(4.0, 0.0, 0.0)
	waves.add_child(_b)
	waves.call(&"_track", _b)
	var until := clock.now + 3.0
	while clock.now < until and not _b.is_active():
		await physics_frames(1)
	_clips = []
	for anim_player: Node in _b.find_children("*", "AnimationPlayer", true, false):
		(anim_player as AnimationPlayer).animation_started.connect(func(clip: StringName) -> void: _clips.append([clock.now, String(clip)]))
	for node in _b.find_children("*", "", true, false):
		if node is BossLook:
			return node
	return null


func _old_clips_since(from: float) -> Array:
	return _clips.filter(func(c: Array) -> bool:
		if float(c[0]) < from:
			return false
		var low := String(c[1]).to_lower()
		return OLD_CLIPS.any(func(old: String) -> bool: return low.contains(old)))


## The strongest violet the noise on her body shows now (0: none).
func _noise(look: BossLook) -> float:
	var strongest := 0.0
	for mesh: Node in look.call(&"body_meshes"):
		var overlay := (mesh as GeometryInstance3D).material_overlay as ShaderMaterial
		if overlay == null:
			continue
		var color: Variant = overlay.get_shader_parameter(&"color")
		var strength := float(overlay.get_shader_parameter(&"strength")) if overlay.get_shader_parameter(&"strength") != null else 0.0
		if color is Color and (color as Color).is_equal_approx(Palette.GLITCH):
			strongest = maxf(strongest, strength)
	return strongest


## Watches her next switch tick by tick: {span, stutter_end, poses (the stuck pose's
## second each tick while stuttering), noise_in, noise_after, tools_noisy (the times
## a tool was in noise), old (the library clips started in it)}.
func _watch(look: BossLook, limit: float) -> Dictionary:
	var until := clock.now + limit
	while clock.now < until and not bool(_b.call(&"is_glitching")):
		await physics_frames(1)
	if not bool(_b.call(&"is_glitching")):
		return {"span": -1.0}
	var from := clock.now
	var stutter_end := -1.0
	var seconds: Array[float] = []
	# The drawn skeleton too, not the clip alone: her body's bones (legs, spine, neck,
	# head - no arm, the fists' modifiers move those) each tick of the stutter.
	var skeleton := look.skeleton
	var body: Array[int] = []
	if skeleton != null:
		for bone in skeleton.get_bone_count():
			var name := skeleton.get_bone_name(bone).to_lower()
			if ["upleg", "leg", "foot", "spine", "neck", "head", "hips"].any(func(part: String) -> bool: return name.ends_with(part)):
				body.append(bone)
	var drawn: Array[Dictionary] = []
	var stuck_clip: Animation = null
	var clips: Dictionary = {}
	var noise_in := 0.0
	var tools_noisy: Array[float] = []
	while clock.now < from + 3.0 and bool(_b.call(&"is_glitching")):
		await physics_frames(1)
		var t := clock.now - from
		if bool(look.call(&"is_stuttering")):
			var pose: Array = look.call(&"stuck_pose")
			if pose.size() >= 2:
				clips[String(pose[0])] = true
				var anim := _player_of(look)
				seconds.append(anim.current_animation_position if anim != null else float(pose[1]))
				if stuck_clip == null and anim != null and anim.has_animation(String(pose[0])):
					stuck_clip = anim.get_animation(String(pose[0]))
				var bones: Dictionary = {}
				for bone in body:
					bones[skeleton.get_bone_name(bone)] = skeleton.get_bone_pose_rotation(bone)
				drawn.append(bones)
		elif stutter_end < 0.0 and not seconds.is_empty():
			stutter_end = t
		noise_in = maxf(noise_in, _noise(look))
		if not (look.call(&"noisy_tools") as Array).is_empty():
			tools_noisy.append(t)
	var span := clock.now - from
	await physics_frames(6)
	# After it, while no next switch has begun (-1: one has).
	var after := _noise(look) if not bool(_b.call(&"is_glitching")) else -1.0
	return {
		"span": span, "stutter_end": stutter_end, "seconds": seconds, "drawn": drawn, "stuck_clip": stuck_clip, "clips": clips.keys(),
		"noise_in": noise_in, "noise_after": after, "tools_noisy": tools_noisy,
		"old": _old_clips_since(from),
	}


## The pieces of a stuck video: how many ticks each pose's second held, the first
## (cut by the watch's start) and the last (cut by its end) left out.
static func _pieces(seconds: Array) -> Array[int]:
	var run := 0
	var runs: Array[int] = []
	for i in range(1, seconds.size()):
		run += 1
		if not is_equal_approx(float(seconds[i]), float(seconds[i - 1])):
			runs.append(run)
			run = 0
	return runs.slice(1)


func _player_of(look: BossLook) -> AnimationPlayer:
	var found := look.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null


## The stutter drawn: of her body's bones the one her stuck clip turns most between
## the pieces' ends; where the clip turns it 1° or more from one piece to the next,
## the drawn bone turns half that at least - on half such jerks at least. A clip that
## turns no bone of her body so between its pieces (a stance) cannot show it: skipped,
## said so.
func _check_drawn(seen: Dictionary, label: String) -> void:
	var seconds: Array = seen["seconds"]
	var drawn: Array = seen.get("drawn", [])
	var clip: Animation = seen.get("stuck_clip")
	if clip == null or drawn.size() != seconds.size():
		check(false, "control: %s: the stuck clip and the drawn bones" % label)
		return
	var ends: Array[int] = []
	for i in range(1, seconds.size()):
		if not is_equal_approx(float(seconds[i]), float(seconds[i - 1])):
			ends.append(i - 1)
	var tracks: Dictionary = {}
	for t in clip.get_track_count():
		if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			tracks[String(clip.track_get_path(t).get_concatenated_subnames())] = t
	var best := ""
	var best_turn := 0.0
	for bone: String in (drawn[0] as Dictionary).keys():
		if not tracks.has(bone):
			continue
		var turn := 0.0
		for k in range(1, ends.size()):
			turn += rad_to_deg(clip.rotation_track_interpolate(tracks[bone], float(seconds[ends[k]])).angle_to(clip.rotation_track_interpolate(tracks[bone], float(seconds[ends[k - 1]]))))
		if turn > best_turn:
			best_turn = turn
			best = bone
	var jerks := 0
	var followed := 0
	for k in range(1, ends.size()):
		if best.is_empty():
			break
		var want := rad_to_deg(clip.rotation_track_interpolate(tracks[best], float(seconds[ends[k]])).angle_to(clip.rotation_track_interpolate(tracks[best], float(seconds[ends[k - 1]]))))
		if want < 1.0:
			continue
		jerks += 1
		var got := rad_to_deg(((drawn[ends[k]] as Dictionary)[best] as Quaternion).angle_to((drawn[ends[k - 1]] as Dictionary)[best] as Quaternion))
		if got >= want * 0.5:
			followed += 1
	if jerks < 3:
		print("NOTE %s: her stuck clip turns no bone of her body 1° between its pieces (%s, %.1f° in all) - the drawn jerks not checked" % [label, best, best_turn])
		return
	check(followed * 2 >= jerks, "§8g.17 %s: the drawn skeleton jerks with the clip - %s followed %d of %d jerks of 1° or more" % [label, best, followed, jerks])


func _check_glitch(seen: Dictionary, span: float, label: String) -> void:
	check_near(float(seen["span"]), span, "control: %s, a switch of %s s" % [label, span], 3.0 * TICK)
	check((seen["old"] as Array).is_empty(), "§8g.17 %s: none of the library's body clips: %s" % [label, seen["old"]])
	var seconds: Array = seen["seconds"]
	check(not seconds.is_empty(), "§8g.17 %s: she freezes in a stuck pose" % label)
	check((seen["clips"] as Array).size() <= 1, "§8g.17 %s: one pose, the one the change caught her in: %s" % [label, seen["clips"]])
	# 4557348: caught standing, the video hangs in her persona's walk, not her stance
	# (no jerk is seen in a stance) - from game-developer's line on.
	check((seen["clips"] as Array).all(func(c: String) -> bool: return not c.to_lower().contains("idle")), "§8g.17 %s: the video hangs in a clip that moves, not her stance: %s" % [label, seen["clips"]])
	if seconds.size() >= 6:
		# Back and forth in pieces of 2-3 frames: the pose's second changes every 2-3 ticks
		# and goes both ways, within a few tenths of a second.
		var changes := 0
		var back := 0
		var forth := 0
		var run := 0
		var runs: Array[int] = []
		for i in range(1, seconds.size()):
			run += 1
			if not is_equal_approx(seconds[i], seconds[i - 1]):
				changes += 1
				runs.append(run)
				run = 0
				if seconds[i] < seconds[i - 1]:
					back += 1
				else:
					forth += 1
		check(back > 0 and forth > 0, "§8g.17 %s: the pose jerks back and forth (%d back, %d forth)" % [label, back, forth])
		var held := runs.slice(1)
		check(held.all(func(r: int) -> bool: return r >= 2 and r <= 3), "§8g.17 %s: each piece 2-3 frames (caught %.2f s into her clip): %s" % [label, seconds[0], held])
		var spread: float = seconds.max() - seconds.min()
		check(spread < 0.3, "§8g.17 %s: a stuck video, not a clip running: %.2f s of it" % [label, spread])
		# Drawn: the skeleton jerks with the clip (the lead: a held frame of another
		# clip was once not drawn while the clip's second was right; on 1c15079 her
		# thigh moved at 0 of 32 jerks - CharacterVisual.hold_pose's blend never ended
		# on the pause). Checked from game-developer's fix of it on (`func is_settling(`).
		_check_drawn(seen, label)
	# The reboot: the stutter ends 1.4/1.75 of the way in (1.4 s in phase 1).
	check_near(float(seen["stutter_end"]), span * 1.4 / 1.75, "§8g.17 %s: the reboot at 1.4 of 1.75" % label, 3.0 * TICK)
	check(float(seen["noise_in"]) > 0.2, "§8g.17 %s: the glitch's static on her body: %.2f" % [label, seen["noise_in"]])
	check(float(seen["noise_after"]) >= 0.0 and float(seen["noise_after"]) < 0.05, "§8g.17 %s: the noise gone after (-1: the next switch came at once): %.2f" % [label, seen["noise_after"]])


## Phase 1: the cook to the cleaner - the stuck pose, the noise, the tools in noise
## (the ladle going, the mop coming), no library clip; then phase 2 and phase 3 the same
## in their times.
func test_the_change_is_a_glitch_in_every_phase() -> bool:
	# Turns of 3 s: a turn of 1 s brought the next switch 0.1 s after the last one ended.
	var look := await _setup(12801, {&"boss/switch_sec_1": 3.0, &"boss/switch_sec_2": 3.0})
	check(look != null, "control: her look")
	if look == null:
		await finish()
		return true
	var first := await _watch(look, 6.0)
	_check_glitch(first, 1.75, "phase 1")
	var noisy: Array = first.get("tools_noisy", [])
	check(noisy.any(func(t: float) -> bool: return t >= 0.3 and t <= 1.1), "§8g.17 phase 1: the old tool goes in noise between 0.3 and 1.1 s")
	check(noisy.any(func(t: float) -> bool: return t >= 1.4 and t <= 1.75 + TICK), "§8g.17 phase 1: the new tool comes out of the noise between 1.4 and 1.75 s")
	# Phase 2: a switch inside it.
	var inside: Dictionary = {}
	var until := clock.now + 30.0
	while clock.now < until and inside.is_empty():
		var seen := await _watch(look, until - clock.now)
		if float(seen["span"]) < 0.0:
			break
		if int(_b.get(&"phase")) == 2 and absf(float(seen["span"]) - 1.5) < 3.0 * TICK:
			inside = seen
	check(not inside.is_empty(), "control: a switch inside phase 2")
	if not inside.is_empty():
		_check_glitch(inside, 1.5, "phase 2")
	# Phase 3 (under 35 % in phase 2's second turn), then its next switch.
	_b.hurtbox.take_hit(HitInfo.make(_b.health.hp - _b.health.max_hp * 0.30, HitInfo.KIND_MELEE, player))
	until = clock.now + 4.0
	while clock.now < until and int(_b.get(&"phase")) != 3:
		await physics_frames(1)
	while bool(_b.call(&"is_glitching")):
		await physics_frames(1)
	var third := await _watch(look, 14.0)
	_check_glitch(third, 0.9, "phase 3")
	await finish()
	return true


## Q-27 (8g.17; game-developer2's gate on 31e6185, phase 3: «[2, 18, 2]»; fixed in
## c63ae4a): caught at the very start of her clip she must jerk all the same, in
## pieces of 2-3 frames - not stand still while the steps back stop at the clip's
## second 0.
func test_caught_at_her_clips_start_she_jerks_all_the_same() -> bool:
	# Her own moves off (boss/own_moves 0, 44.3 c8e7c285: it was boss/cook/speed 0, and her combos' steps and
	# blows now break the stutter off): she stands in her pause, her clip caught at its start.
	var look := await _setup(12803, {&"boss/switch_sec_1": 1000.0, &"boss/own_moves": 0.0})
	if look == null:
		check(false, "control: her look")
		await finish()
		return true
	await game_seconds(0.5)
	var anim := _player_of(look)
	check(anim != null and not String(anim.assigned_animation).is_empty(), "control: a clip of hers plays")
	if anim == null:
		await finish()
		return true
	anim.seek(0.0, true)
	check(anim.current_animation_position < 0.02, "control: her clip at its start when the glitch catches her: %.3f s" % anim.current_animation_position)
	look.stutter(true)
	var seconds: Array[float] = []
	for t in 60:
		await physics_frames(1)
		if not look.is_stuttering():
			break
		seconds.append(anim.current_animation_position)
	look.stutter(false)
	check(seconds.size() >= 40, "control: stuck for 40 ticks at least: %d" % seconds.size())
	var held := _pieces(seconds)
	check(not held.is_empty() and held.all(func(r: int) -> bool: return r >= 2 and r <= 3), "§8g.17 (Q-27) caught at her clip's start she jerks in pieces of 2-3 frames: %s" % [held])
	await finish()
	return true


## The finale: her fall is the same stuck pose, no scream of the library.
func test_her_fall_is_the_glitch_too() -> bool:
	var look := await _setup(12802, {&"boss/switch_sec_1": 1000.0})
	if look == null:
		check(false, "control: her look")
		await finish()
		return true
	await game_seconds(0.5)
	var from := clock.now
	kill(_b)
	# Watched through her whole fall: the stuck pose, then what she plays as it ends
	# (dragged to the chute first - seconds; 30 ticks missed the clip after it).
	var stuck := false
	var released := -1.0
	var until := clock.now + 12.0
	while clock.now < until and is_instance_valid(look):
		await physics_frames(1)
		if not is_instance_valid(look):
			break
		var now_stuck := bool(look.call(&"is_stuttering"))
		stuck = stuck or now_stuck
		if stuck and not now_stuck and released < 0.0:
			released = clock.now
		if released >= 0.0 and clock.now - released > 0.5:
			break
	check(stuck, "§8g.17 the finale: she freezes in the stuck pose")
	check(released >= 0.0 or not is_instance_valid(look), "control: her fall watched past the stuck pose")
	check(_old_clips_since(from).is_empty(), "§8g.17 the finale: none of the library's clips: %s" % [_old_clips_since(from)])
	await finish()
	return true
