## Rules §8г.17 (task 12): the Triple-Faced's change of persona is a glitch, not
## the library's whole-body clips (Head_Hold_in_Pain, Electrocution_Reaction,
## Angry_Ground_Stomp; the finale's Zombie_Scream): the pose she was caught in
## sticks and jumps back and forth by chunks of 2-3 frames as a video that
## hangs, violet noise on her body alone, the tool goes and comes in the noise,
## at anim_eyes_end the reboot into the new persona's stance. The mechanics and
## the times are as they were (§7а.5, §7а.7): QA's tests and test_boss keep them.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_boss_glitch"
const HERO := Vector3(0.0, 0.0, 6.0)
const AT := Vector3(0.0, 0.0, 2.0)
const OLD_CLIPS: Array[String] = ["extra2/Head_Hold_in_Pain", "extra/Electrocution_Reaction", "Angry_Ground_Stomp", "Zombie_Scream"]

var _player: Player
var _played: Array[String] = []


func _begin() -> Boss:
	Tuning.remove_modifiers(SOURCE)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.hatches = [Rect2(-1.0, -9.0, 2.0, 1.2)] as Array[Rect2]
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, arena.nav)
	boss.position = AT
	add_node(boss)
	return boss


func _look(boss: Boss) -> BossLook:
	return boss.look as BossLook


func _run(seconds: float) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = HERO
		_player.health.heal(1000.0)


func _listen(look: BossLook) -> void:
	_played.clear()
	look.animation_player.animation_started.connect(func(clip: StringName) -> void: _played.append(String(clip)))


func _old_clips() -> Array[String]:
	var out: Array[String] = []
	for clip in _played:
		if OLD_CLIPS.has(clip):
			out.append(clip)
	return out


func test_her_pose_sticks_and_stutters_through_the_change() -> bool:
	var boss := _begin()
	await _run(0.6)
	var look := _look(boss)
	check(look != null and look.has_model(), "her model is in")
	if look == null or not look.has_model():
		return true
	boss.become(Boss.COOK)
	await _run(0.3)
	_listen(look)
	boss.change_now(Boss.CLEANER)
	await frames(1)
	check(boss.is_glitching(), "control: the change begins")
	check(look.is_stuttering(), "§8г.17 her pose sticks")
	var stuck: Array = look.stuck_pose()
	check_eq(look.current_action(), stuck[0], "in the clip she was caught in")
	# A chunk of the stuck video every 2-3 frames: back and forth round that second.
	var seen: Array[float] = []
	var runs: Array[int] = []
	var last := -1.0
	# QA (the eye pass's hold_pose): the drawn skeleton jumps with the clip's
	# second - a frozen self-blend kept the drawn pose still while it jumped.
	var thigh := look.skeleton.find_bone("mixamorig_LeftUpLeg")
	var drawn: Array[Quaternion] = []
	for i in 30:
		await frames(1)
		var at := snappedf(look.animation_player.current_animation_position, 0.001)
		if at != last:
			seen.append(at)
			runs.append(1)
			last = at
			drawn.append(look.skeleton.get_bone_global_pose(thigh).basis.get_rotation_quaternion())
		else:
			runs[runs.size() - 1] += 1
	check(seen.size() >= 6, "§8г.17 the pose jumps, chunk after chunk: %s" % [seen])
	var moved := 0
	for i in range(1, drawn.size()):
		if drawn[i].angle_to(drawn[i - 1]) > deg_to_rad(0.5):
			moved += 1
	check(moved * 2 >= drawn.size() - 1, "§8г.17 the drawn thigh jumps with it: %d of %d chunks" % [moved, drawn.size() - 1])
	var back := 0
	var forth := 0
	for i in range(1, seen.size()):
		if seen[i] < seen[i - 1]:
			back += 1
		elif seen[i] > seen[i - 1]:
			forth += 1
	check(back >= 2 and forth >= 2, "§8г.17 back and forth: %d back, %d forth" % [back, forth])
	for value in seen:
		check(absf(value - float(stuck[1])) <= 0.14, "near the second she stuck at: %.3f of %.3f" % [value, stuck[1]])
	var middle := runs.slice(1, runs.size() - 1)
	for run in middle:
		check(run >= BossLook.STUTTER_FRAMES_MIN and run <= BossLook.STUTTER_FRAMES_MAX + 1, "§8г.17 each chunk held 2-3 frames: %s" % [runs])
	check(not look.animation_player.is_playing(), "the clip does not run on")
	return true


## Rules §8г.17 (4557348): caught standing still in her stance (the concierge's
## idle), the hanging video takes her persona's walk - chunk after chunk of 2-3
## frames, the drawn thigh jumping with them.
func test_caught_standing_the_video_hangs_in_her_walk() -> bool:
	var boss := _begin()
	await _run(0.6)
	var look := _look(boss)
	if look == null or not look.has_model():
		return true
	boss.become(Boss.CONCIERGE)
	await _run(0.3)
	if look.idle_animation.is_empty() or not look.animation_player.has_animation(look.idle_animation):
		return true
	look.animation_player.play(look.idle_animation, 0.0)
	boss.change_now(Boss.COOK)
	await frames(1)
	var stuck: Array = look.stuck_pose()
	check_eq(String(stuck[0]), look.walk_animation, "§8г.17 caught standing: her walk's frames, not her stance")
	var thigh := look.skeleton.find_bone("mixamorig_LeftUpLeg")
	var runs: Array[int] = []
	var drawn: Array[Quaternion] = []
	var last := -1.0
	for i in 30:
		await frames(1)
		var at := snappedf(look.animation_player.current_animation_position, 0.001)
		if at != last:
			runs.append(1)
			last = at
			drawn.append(look.skeleton.get_bone_global_pose(thigh).basis.get_rotation_quaternion())
		else:
			runs[runs.size() - 1] += 1
	for run in runs.slice(1, runs.size() - 1):
		check(run >= BossLook.STUTTER_FRAMES_MIN and run <= BossLook.STUTTER_FRAMES_MAX + 1, "§8г.17 each chunk 2-3 frames, through the walk's blend too: %s" % [runs])
	var moved := 0
	for i in range(2, drawn.size()):
		if drawn[i].angle_to(drawn[i - 1]) > deg_to_rad(0.5):
			moved += 1
	check(moved * 2 >= drawn.size() - 2, "§8г.17 the drawn thigh jumps in her walk: %d of %d chunks" % [moved, drawn.size() - 2])
	return true


## QA Q-27: caught at the very start of her clip, the steps back stay inside it -
## chunk after chunk of 2-3 frames, no pose standing still for 18.
func test_caught_at_her_clip_s_start_she_still_stutters() -> bool:
	var boss := _begin()
	await _run(0.6)
	var look := _look(boss)
	if look == null or not look.has_model():
		return true
	boss.become(Boss.COOK)
	await _run(0.3)
	look.animation_player.seek(0.0, true)
	boss.change_now(Boss.CLEANER)
	await frames(1)
	var stuck: Array = look.stuck_pose()
	check(float(stuck[1]) >= BossLook.STUTTER_ROOM.x - 0.001, "Q-27 room behind the stuck second: %.3f" % stuck[1])
	var runs: Array[int] = []
	var last := -1.0
	for i in 30:
		await frames(1)
		var at := snappedf(look.animation_player.current_animation_position, 0.001)
		if at != last:
			runs.append(1)
			last = at
		else:
			runs[runs.size() - 1] += 1
	for run in runs.slice(1, runs.size() - 1):
		check(run >= BossLook.STUTTER_FRAMES_MIN and run <= BossLook.STUTTER_FRAMES_MAX + 1, "Q-27 each chunk 2-3 frames at the clip's start too: %s" % [runs])
	return true


## The lead (task 12's eye pass): her hit flashes as a white rim round her
## outline, not her whole body white - under a series her colours stay seen.
func test_her_hit_flashes_a_rim_not_her_whole_body() -> bool:
	var boss := _begin()
	await _run(0.6)
	var look := _look(boss)
	if look == null or not look.has_model():
		return true
	look.flash()
	await frames(1)
	var overlay := look.body_meshes()[0].material_overlay
	check(overlay != null and overlay == look.rim_flash(), "her hit: the rim")
	check((look.rim_flash().shader.code as String).contains("rim"), "a rim of her outline, her surface clear where it faces the camera")
	await _run(CharacterVisual.FLASH_SEC + 0.1)
	check(look.body_meshes()[0].material_overlay != look.rim_flash(), "gone after the flash")
	return true


func test_static_on_her_body_alone_and_the_tools_in_it() -> bool:
	var boss := _begin()
	await _run(0.6)
	var look := _look(boss)
	if look == null or not look.has_model():
		return true
	boss.become(Boss.COOK)
	await _run(0.3)
	var ladle: Node3D = boss.find_child("Tool_Ladle", true, false)
	var mop: Node3D = boss.find_child("Tool_Mop", true, false)
	boss.change_now(Boss.CLEANER)
	await _run(0.1)
	var body := look.body_meshes()[0]
	var noise := body.material_overlay as ShaderMaterial
	check(noise != null and noise.shader.code.contains("FRAGCOORD"), "§8г.17 the noise over her body")
	if noise != null:
		check_eq(noise.get_shader_parameter(&"color"), BossLook.COLOR_GLITCH, "§8г.17, task 57: the glitch's white static")
		check_near(float(noise.get_shader_parameter(&"strength")), BossLook.NOISE_BURST, "the lead: a burst at the start")
		var head := float(noise.get_shader_parameter(&"head_y"))
		check(head > boss.global_position.y + 1.2 and head < boss.global_position.y + 3.2, "the lead: half as dense over her head-drum, above %.2f" % head)
	for mesh in _player.find_children("*", "MeshInstance3D", true, false):
		check((mesh as MeshInstance3D).material_overlay != noise, "§8г.17 her body alone: not on the hero (%s)" % mesh.name)
	# The ladle goes from her hand in the noise, the mop comes into it in the noise.
	var went := false
	var came := false
	var calm_seen := false
	var burst_seen := false
	var densities: Array[float] = []
	for i in 120:
		await _run(1.0 / 60.0)
		if look.noisy_tools().has(ladle):
			went = true
		if look.noisy_tools().has(mop):
			came = true
		if not boss.is_glitching():
			continue
		var now := look.noise_density()
		densities.append(snappedf(now, 0.01))
		if absf(now - BossLook.NOISE_CALM) < 0.01:
			calm_seen = true
		elif absf(now - BossLook.NOISE_BURST) < 0.01 and calm_seen:
			burst_seen = true
	check(went, "§8г.17 the ladle goes in the noise")
	check(came, "§8г.17 the mop comes into her hand in the noise")
	check(calm_seen and burst_seen, "the lead: the noise pulses, bursts and calm between: %s" % [densities])
	await _run(0.6)
	check(not boss.is_glitching(), "control: the change is over")
	check(look.body_meshes()[0].material_overlay == null, "the noise gone off her")
	check(look.noisy_tools().is_empty(), "and off the tools")
	return true


func test_the_reboot_and_no_clip_of_the_library() -> bool:
	var boss := _begin()
	await _run(0.6)
	var look := _look(boss)
	if look == null or not look.has_model():
		return true
	boss.become(Boss.COOK)
	await _run(0.3)
	_listen(look)
	boss.change_now(Boss.CONCIERGE)
	var eyes_end := boss.tune(&"boss/anim_eyes_end") * boss.glitch_seconds() / Boss.ANIM_SEC
	await _run(eyes_end - 0.1)
	check(look.is_stuttering(), "§8г.17 stuck till the new eyes")
	await _run(0.2)
	check(boss.is_glitching(), "control: still in the change")
	check(not look.is_stuttering(), "§8г.17 the reboot at anim_eyes_end: into her stance")
	await _run(boss.glitch_seconds())
	check_eq(boss.persona, Boss.CONCIERGE, "control: the concierge now")
	check_eq(_old_clips(), [] as Array[String], "§8г.17 no whole-body clip of the library in the change: %s" % [_played])
	# The finale (§7а.4): the same glitch in its time.
	_listen(look)
	boss.fall_now()
	await _run(0.2)
	check(look.is_stuttering(), "§8г.17 the finale's glitch: her pose stuck")
	check_eq(_old_clips(), [] as Array[String], "§8г.17 no scream clip: %s" % [_played])
	return true


## Rules §8г.22: each persona her own walk (the cook heavy, the cleaner quick
## short steps, the concierge shuffling and standing old), its pace from her
## feet's stride; the walk changes at the reboot of the change, with the tool.
func test_each_persona_walks_her_own_walk() -> bool:
	var boss := _begin()
	await _run(0.6)
	var look := _look(boss)
	if look == null or not look.has_model():
		return true
	var speeds := {}
	for persona: StringName in [Boss.COOK, Boss.CLEANER, Boss.CONCIERGE]:
		boss.become(persona)
		await _run(0.1)
		var file: String = BossLook.WALK_FILES[persona]
		check_eq(look.walk_animation, "mixamo/walk_%s" % persona, "§8г.22 %s walks her own walk (%s)" % [persona, file])
		check(look.natural_walk_speed > 0.2, "%s: her clip's pace from its stride: %.2f m/s" % [persona, look.natural_walk_speed])
		speeds[persona] = look.natural_walk_speed
		check_eq(look.idle_animation, "mixamo/idle_concierge" if persona == Boss.CONCIERGE else "", "§8г.22 %s stands %s" % [persona, "as an old woman" if persona == Boss.CONCIERGE else "on a frame of her walk"])
	check(speeds[Boss.CLEANER] != speeds[Boss.COOK] and speeds[Boss.CONCIERGE] != speeds[Boss.COOK], "three walks, three strides: %s" % [speeds])
	# The walk changes at the reboot, not before.
	boss.become(Boss.COOK)
	await _run(0.2)
	boss.change_now(Boss.CLEANER)
	var eyes_end := boss.tune(&"boss/anim_eyes_end") * boss.glitch_seconds() / Boss.ANIM_SEC
	await _run(eyes_end - 0.15)
	check_eq(look.walk_animation, "mixamo/walk_cook", "§8г.22 in the glitch still the cook's walk")
	await _run(0.3)
	check_eq(look.walk_animation, "mixamo/walk_cleaner", "§8г.22 at the reboot the cleaner's walk, with her mop")
	return true
