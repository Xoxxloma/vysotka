## The look of the Triple-Faced (rules §7а.6, the model of the author's design,
## assets/characters/boss_triple, notes.md «Правки по замечаниям автора»): the
## model on her capsule, its clips (fixed.glb and the libraries of EXTRAS), her
## head-drum turned about its own axis over the animation (drum_angle), her
## upper arms spread off her body (arm_spread), the black-and-white static of the glitch (task 57; was violet)
## over her (glitch_alpha) and her pose stuck in it (stutter(), §8г.17), the
## places on her body her tools and eyes hang from
## (attachment()), and where a tool sits in her fist or in its place
## (tool_transform()), her fingers closed into fists (the rig has finger bones,
## notes.md «Кулаки и оружие»). The lead's viewer game/art_test/boss_view.gd is
## the model.
class_name BossLook
extends CharacterVisual

const HEAD := "mixamorig_Head"
const HAND := "mixamorig_RightHand"
const FOREARM := "mixamorig_RightForeArm"
const HIPS := "mixamorig_Hips"
const BACK := "mixamorig_Spine2"
const ARMS: Array[String] = ["mixamorig_LeftArm", "mixamorig_RightArm"]
const PLACES: Dictionary[StringName, String] = {
	&"head": HEAD, &"hand": HAND, &"belt": HIPS, &"back": BACK, &"left_hand": "mixamorig_LeftHand",
}
## The other files of clips, by the library they become ("extra2/Head_Hold_in_Pain").
const EXTRAS: Dictionary[StringName, String] = {
	&"extra": "fixed_extra.glb", &"extra2": "fixed_extra2.glb", &"extra3": "fixed_extra3.glb",
}
## The drum (even_drum_faces.py: three faces 120 degrees apart, each looking
## outwards): its axis in the file's space (x, z; the model looks along +Z), the
## height of the eyes and how far they are from the axis, in the file's units.
const DRUM_AXIS := Vector2(-0.0195, -0.0735)
const EYE_Y := 1.64
const EYES_AT := 0.2
const EYE_APART := 0.032
## The upper arms off the body: the clips are made for a slim body (degrees).
const ARM_SPREAD_DEG := 16.0
## The tools (the lead's viewer, notes.md): the models of the props measured
## on their meshes, in the space of each file - the tip of the handle (the top
## of the keys' ring), the middle of the far end, the length along that line;
## the length in the world, m; how far the tip sits behind the middle of the fist.
const HELD: Dictionary[StringName, Dictionary] = {
	&"ladle": {"prop": "boss_ladle", "tip": Vector3(0.0, 0.324, -0.461), "far": Vector3(0.006, -0.249, 0.247), "file_length": 1.045, "length": 0.6, "behind": 0.05},
	&"keys": {"prop": "boss_keys", "tip": Vector3(0.02, 0.466, -0.1), "far": Vector3(0.005, -0.295, 0.048), "file_length": 0.963, "length": 0.45, "behind": 0.03},
	&"mop": {"prop": "mop", "tip": Vector3(0.008, 0.474, 0.0), "far": Vector3(0.001, -0.409, 0.002), "file_length": 0.95, "length": 1.6, "behind": 0.12},
}
## The author: what is not in her hand lies across her back, side by side and
## parallel, from the left shoulder down to the right hip (on the belt they
## floated off her hips). Three places, in the model's own space (the file's
## units, +Z ahead, her right is -X): the middle of each, side by side across
## the line, clear of her back (it stands out more at the hip); the line.
## (The author: a little too far off her back at z -0.33; at -0.29 no tool goes
## into her body in any of the three places.)
const BACK_PLACES: Array[Vector3] = [Vector3(0.072, 1.246, -0.29), Vector3(0.0, 1.3, -0.29), Vector3(-0.072, 1.354, -0.29)]
const BACK_LINE := Vector3(-0.6, -0.8, -0.105)
## From the grip to the far end, m (how low a hanging tool reaches).
const TOOL_LENGTH: Dictionary[StringName, float] = {&"keys": 0.45, &"ladle": 0.6, &"mop": 1.6}
## The fists: the turns of the finger bones in this clip at this second (both
## hands hold the hammer's handle the whole move), set over every clip (a bend
## of our own broke the fingers, notes.md «Кулаки из хвата анимации»).
const FIST_FROM := "Heavy_Hammer_Swing"
const FIST_AT := 0.0
## Task 57: the glitch's white - her noise black-and-white static (was violet).
const COLOR_GLITCH := Palette.GLITCH
const COLOR_GLITCH_DARK := Palette.GLITCH_DEEP
## Rules §8г.22 (task 12, the author: «кухарке / вахтёрше / уборщице под каждый
## стиль свой»): each persona her own walk - the cook heavy and rough, the
## cleaner quick short steps, the concierge shuffling (and standing as an old
## woman) - the author's Mixamo clips (In Place), put on her skeleton by
## MixamoClip into the library MIXAMO_LIBRARY as "walk_<persona>",
## "idle_<persona>". The walk changes with the persona (set_persona(): at the
## reboot of the change). The clip's pace follows her speed: its natural speed
## is its planted foot's (MixamoClip.planted_pace, §8яд.6's measure).
##
## The plan 26 A1 sheet (the author: «наверное клипы бега»): each persona moves
## at a share of the hero's 7 m/s - the cook 7.0, the cleaner 4.2, the
## concierge 5.6 - and her walk played x2.5 (its cap) and slid. Each her own
## run (the lead's pick of nine Mixamo runs by their planted foot on her
## skeleton): the cook Fast Run 4.87 m/s (x1.44 - 3 % past the window, the lead
## takes it), the cleaner Slow Run 3.09 (x1.36), the concierge Female Run
## Forward 4.76 (x1.18). The walk under run_from, the run over it: where the
## two clips' windows meet (_handover).
const MIXAMO_DIR := "res://art/characters/boss_triple/anims/mixamo"
const MIXAMO_LIBRARY := &"mixamo"
const WALK_FILES: Dictionary[StringName, String] = {
	&"cook": "walk_cook.fbx", &"cleaner": "walk_cleaner.fbx", &"concierge": "walk_warden.fbx",
}
const RUN_FILES: Dictionary[StringName, String] = {
	&"cook": "run_cook.fbx", &"cleaner": "run_cleaner.fbx", &"concierge": "run_warden.fbx",
}
## §8яд.6: a clip plays within x0.8-1.4 of its own pace.
const PACE_LO := 0.8
const PACE_HI := 1.4
const IDLE_FILES: Dictionary[StringName, String] = {&"concierge": "idle_warden.fbx"}
## Task 54 (the author, 14 Dec: «она просто умирает на месте, добавим ей анимацию
## смерти»): her death - dying_backwards of Meshy's library (No. 189, bought for
## the healer, the shooter and the jumper; nothing bought for her), put on her
## skeleton by MixamoClip with its hips' way (HIPS_ALL) as "mixamo/death". Of the
## six free clips tried on her figure (.logs/game-developer-3/t54/d54) the one she
## ends flat on her back in, her three faces up. Measured on her: she stands and
## sways to DEATH_WINDOW.x; her soles stay where she stood, her hips are down at
## 1.2 s (1.2 m behind her spot), her head and hands at 1.4, her legs settle
## till DEATH_WINDOW.y. The file is read anew, past the cache (_death_clip): a
## healer's look made before her pins the hips of the cached clip over their
## spot (ArtModel.pin_hips changes the shared Animation) - her soles slid 0.5 m
## and her lying body was dragged 0.5 m back, in a run but not in her room alone.
const DEATH_FILE := "res://art/characters/healer/fixed.glb"
const DEATH_SOURCE := "dying_backwards"
const DEATH_CLIP := "mixamo/death"
const DEATH_WINDOW := Vector2(0.3, 1.75)
## Her arms' spread off her body goes in this long as she falls: about her own
## front it would lift both arms off the floor she lies on.
const DEATH_ARMS_SEC := 0.4
## Task 59 (rules §8яц.6, the author: «не хватает … наскока на гг»): the cook's
## «Выпад» her own clip, no more the cleaner's run - LUNGE_SOURCE of LUNGE_FILE put
## on her skeleton by MixamoClip (its hips' rise kept, the game carries her), read
## past the cache as the death's; a blow of the left mirrored onto her right, the
## ladle's. Its draw (LUNGE_DRAW of the way to its blow: the hand furthest back)
## over her windup, held; the rest to the blow over her flight; the blow held
## LUNGE_HOLD into her window. Of five clips tried on her figure in her room
## (.logs/game-developer-3/t59-polish) the shock worker's long jab: the ladle drawn
## up by her head, thrust at him as she lands (the others: a thrust low at her
## feet, a slash that spins her, a blow from above as her other one, an elbow).
const LUNGE_FILE := "res://art/characters/shock/anims/mixamo/lead_jab_long.fbx"
const LUNGE_SOURCE := ""
const LUNGE_CLIP := "mixamo/lunge"
const LUNGE_DRAW := 0.66
const LUNGE_HOLD := 0.45
## The clips put on her skeleton once a process: "walk_<persona>" -> [Animation,
## its natural speed in the model's units a second]; "lunge" -> [Animation, its blow].
static var _clips: Dictionary = {}
## Rules §8г.17 (task 12): her change of persona is a glitch, no clip of the
## library - the pose she was caught in sticks and jumps back and forth by
## chunks of STUTTER_FRAMES_MIN..MAX frames, as a video that hangs (the clip's
## seconds off where she stuck: STUTTER_STEPS); static on her body alone
## (NOISE_SHADER over her while glitch_alpha is on: blocks of pixels, scan bands,
## the bands torn sideways). The lead: it pulses - NOISE_BURST of her body in a
## burst (the start, each click of the drum, the reboot: noise_burst()),
## NOISE_CALM between, her shape and colours seen; over the head-drum and its
## faces half as dense, so its turn and the new face read. A tool going or
## coming wrapped in it whole for TOOL_NOISE_SEC (noise_tool).
const STUTTER_STEPS: Array[float] = [0.0, -0.09, -0.04, -0.13, 0.03, -0.07, -0.02, -0.11]
## QA Q-27: the second she sticks at keeps this much of her clip behind it and
## ahead (the steps' furthest back, furthest ahead) - caught at its start, every
## step back hit second 0 and she stood 18 frames still, no video hanging.
const STUTTER_ROOM := Vector2(0.13, 0.03)
## Caught standing still: the second of her walk the video hangs round (a share of
## its length - a stride, the legs apart).
const STUTTER_WALK_AT := 0.25
const STUTTER_FRAMES_MIN := 2
const STUTTER_FRAMES_MAX := 3
const NOISE_BURST := 0.7
## Her hit's flash: white where her surface turns away from the camera (her
## outline), clear where it faces it.
const RIM_SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back;
uniform float power = 2.2;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
	ALBEDO = vec3(1.0);
	ALPHA = clamp(rim * 1.8, 0.0, 0.95);
}
"""
const NOISE_CALM := 0.25
## A click's burst; the noise falls back to calm in NOISE_FALL_SEC after a burst.
const BURST_SEC := 0.14
const NOISE_FALL_SEC := 0.08
const TOOL_NOISE_SEC := 0.25
## Above the head bone's root less this (the world) the noise is the drum's: half.
const HEAD_DROP := 0.05
const NOISE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 color : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform vec4 dark : source_color = vec4(0.025, 0.03, 0.045, 1.0);
// The share of the body the noise covers; above head_y (the world) half of it.
uniform float strength = 0.0;
uniform float head_y = 1000.0;
varying float world_y;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_y = world.y;
	float band = floor(world.y * 7.0);
	float step_now = floor(TIME * 18.0);
	float tear = (hash(vec2(band, step_now)) - 0.5) * step(0.7, hash(vec2(band * 1.7, step_now + 3.0)));
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (INV_VIEW_MATRIX[0].xyz * tear * 0.35 * strength);
}
void fragment() {
	float here = world_y > head_y ? strength * 0.5 : strength;
	vec2 block = floor(FRAGCOORD.xy / 8.0);
	float lit = step(1.0 - here, hash(block + floor(TIME * 20.0)));
	float scan = step(0.5, fract(FRAGCOORD.y / 4.0));
	// Task 57: each lit block black or white by its grain (static, not violet).
	float grain = hash(floor(FRAGCOORD.xy / 2.0) + floor(TIME * 26.0) * 1.31);
	ALBEDO = mix(dark.rgb, color.rgb * 1.1, step(0.45, grain));
	ALPHA = clamp(here * 0.12 * scan + lit * 0.8, 0.0, 0.9);
}
"""

## The turn of her head-drum about its axis, radians (Boss sets it).
var drum_angle: float = 0.0
## 1: her upper arms spread off her body; 0: as the clip has them.
var arm_spread: float = 1.0
## True while a long tool is in her fist: the hand turns at the wrist so the
## tool does not go into her body.
var guard_wrist: bool = false
## Which tool lies in each place on her back (&"": free).
var _back: Array[StringName] = [&"", &"", &""]
## The static over her body, 0..1 (0: none).
var glitch_alpha: float = 0.0

var _places: Dictionary[StringName, BoneAttachment3D] = {}
## The file's space to the skeleton's (and back), and the head's rest in the file's space.
var _file_to_skeleton := Transform3D.IDENTITY
var _skeleton_to_file := Transform3D.IDENTITY
var _head_rest := Transform3D.IDENTITY
## The fist (in the hand bone's space): where a tool is held, the way it goes
## out of the fist (the thumb's side), the palm's side.
var _grip_at := Vector3.ZERO
var _grip_out := Vector3.UP
var _grip_palm := Vector3.FORWARD
var _glitch_material: ShaderMaterial
## §8г.17: the stuck pose - its clip, the second it stuck at, the step of the
## stutter and the frames it holds yet; the tools in noise and their seconds.
var _stuck: bool = false
var _stuck_clip: String = ""
var _stuck_at: float = 0.0
var _rim_flash: ShaderMaterial
var _stutter_step: int = 0
var _stutter_frames: int = 0
var _tool_noise: ShaderMaterial
var _noisy: Dictionary[Node3D, float] = {}
## The burst of the noise now: seconds left of it and since it ended.
var _burst_left: float = 0.0
var _since_burst: float = INF


func _ready() -> void:
	super._ready()
	if not has_model() or skeleton == null:
		return
	var to_file := _chain(skeleton, model)
	_skeleton_to_file = to_file
	_file_to_skeleton = to_file.affine_inverse()
	_add_extra_clips()
	var up := (_file_to_skeleton.basis * Vector3.UP).normalized()
	var forward := (_file_to_skeleton.basis * Vector3.BACK).normalized()
	var spread := ArmSpread.new()
	spread.name = "ArmSpread"
	spread.look = self
	spread.forward = forward
	for arm in ARMS:
		spread.bones.append(skeleton.find_bone(arm))
	skeleton.add_child(spread)
	_build_fists()
	_load_walks()
	var head := skeleton.find_bone(HEAD)
	var drum := HeadTurn.new()
	drum.name = "HeadTurn"
	drum.look = self
	drum.bone = head
	if head >= 0:
		var rest := skeleton.get_bone_global_rest(head)
		_head_rest = to_file * rest
		drum.axis = (rest.basis.inverse() * up).normalized()
		drum.pivot = rest.affine_inverse() * (_file_to_skeleton * Vector3(DRUM_AXIS.x, EYE_Y, DRUM_AXIS.y))
	skeleton.add_child(drum)
	for place: StringName in PLACES:
		var attachment := BoneAttachment3D.new()
		attachment.name = "At_%s" % String(place).capitalize()
		attachment.bone_name = PLACES[place]
		skeleton.add_child(attachment)
		_places[place] = attachment
	_find_grip(fist_poses())
	var guard := WristGuard.new()
	guard.name = "WristGuard"
	guard.look = self
	guard.hand = skeleton.find_bone(HAND)
	guard.hips = skeleton.find_bone(HIPS)
	guard.out = _grip_out
	guard.fist = _grip_at
	guard.up = up
	skeleton.add_child(guard)
	var noise := Shader.new()
	noise.code = NOISE_SHADER
	_glitch_material = ShaderMaterial.new()
	_glitch_material.shader = noise
	_glitch_material.set_shader_parameter(&"color", COLOR_GLITCH)
	_glitch_material.set_shader_parameter(&"dark", COLOR_GLITCH_DARK)
	_tool_noise = ShaderMaterial.new()
	_tool_noise.shader = noise
	_tool_noise.set_shader_parameter(&"color", COLOR_GLITCH)
	_tool_noise.set_shader_parameter(&"dark", COLOR_GLITCH_DARK)
	_tool_noise.set_shader_parameter(&"strength", 1.0)


## The lead (§8г.17): a burst of the noise for `seconds` (the start of the
## change, a click of the drum, the reboot): NOISE_BURST of her body.
func noise_burst(seconds: float = BURST_SEC) -> void:
	_burst_left = maxf(_burst_left, seconds)
	_since_burst = 0.0


## The share of her body the noise covers now (0 with no glitch on).
func noise_density() -> float:
	if glitch_alpha <= 0.0:
		return 0.0
	if _burst_left > 0.0:
		return NOISE_BURST
	return lerpf(NOISE_BURST, NOISE_CALM, clampf(_since_burst / NOISE_FALL_SEC, 0.0, 1.0))


## Where the noise thins to the drum's (the world's y).
func head_line() -> float:
	var head := skeleton.find_bone(HEAD) if skeleton != null else -1
	if head < 0:
		return 1000.0
	return (skeleton.global_transform * skeleton.get_bone_global_pose(head).origin).y - HEAD_DROP


## The walks and the stances of the personas onto her skeleton (once a process).
func _load_walks() -> void:
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	var library := AnimationLibrary.new()
	for kind: String in ["walk", "idle", "run"]:
		var files: Dictionary = WALK_FILES if kind == "walk" else (RUN_FILES if kind == "run" else IDLE_FILES)
		for persona: StringName in files:
			var key := "%s_%s" % [kind, persona]
			if not _clips.has(key):
				var path := MIXAMO_DIR.path_join(files[persona])
				if not ResourceLoader.exists(path):
					continue
				var clip := MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
				if clip == null:
					continue
				clip.loop_mode = Animation.LOOP_LINEAR
				_clips[key] = [clip, MixamoClip.planted_pace(clip, skeleton, to_model)]
			library.add_animation(key, _clips[key][0])
	if not _clips.has("death"):
		var death := _death_clip(to_model, to_skeleton)
		if death != null:
			_clips["death"] = [death, 0.0]
	if _clips.has("death"):
		library.add_animation("death", _clips["death"][0])
	if not _clips.has("lunge"):
		var lunge := _lunge_clip(to_model, to_skeleton)
		if not lunge.is_empty():
			_clips["lunge"] = lunge
	if _clips.has("lunge"):
		library.add_animation("lunge", _clips["lunge"][0])
	if not library.get_animation_list().is_empty():
		animation_player.add_animation_library(MIXAMO_LIBRARY, library)


## Task 54: her death's clip on her skeleton (see DEATH_FILE): the file's own
## clip, never the cached one a look may have pinned; her hips at DEATH_WINDOW.x
## over their rest spot (the library's clip stands 0.16 m beside it: a hop
## sideways as it began). Null without the file.
func _death_clip(to_model: Transform3D, to_skeleton: NodePath) -> Animation:
	if not ResourceLoader.exists(DEATH_FILE):
		return null
	var scene := ResourceLoader.load(DEATH_FILE, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var clip := MixamoClip.retarget(scene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_ALL, DEATH_SOURCE)
	if clip == null:
		return null
	clip.loop_mode = Animation.LOOP_NONE
	var bone := skeleton.find_bone(HIPS)
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_POSITION_3D or not String(clip.track_get_path(track)).ends_with(HIPS):
			continue
		# The track's space in the model (ArtModel._pin's): the skeleton's own place
		# and the rest of the hips' parent bone.
		var space := to_model
		if bone >= 0 and skeleton.get_bone_parent(bone) >= 0:
			space = space * skeleton.get_bone_global_rest(skeleton.get_bone_parent(bone))
		var off: Vector3 = space * clip.position_track_interpolate(track, DEATH_WINDOW.x) - space * skeleton.get_bone_rest(bone).origin
		off.y = 0.0
		for key in clip.track_get_key_count(track):
			var at: Vector3 = space * (clip.track_get_key_value(track, key) as Vector3)
			clip.track_set_key_value(track, key, space.affine_inverse() * (at - off))
	return clip


## Task 59: «Выпад»'s clip on her skeleton and its blow (the second her right hand
## is furthest out before her); empty without the file.
func _lunge_clip(to_model: Transform3D, to_skeleton: NodePath) -> Array:
	if not ResourceLoader.exists(LUNGE_FILE):
		return []
	var scene := ResourceLoader.load(LUNGE_FILE, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var clip := MixamoClip.retarget(scene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT, LUNGE_SOURCE)
	if clip == null:
		return []
	var hands: Array[String] = ["LeftHand"]
	var left := MixamoClip.impact_of_hands(clip, skeleton, hands)
	hands = ["RightHand"]
	if _reach_at(clip, left, "LeftHand") > _reach_at(clip, MixamoClip.impact_of_hands(clip, skeleton, hands), "RightHand"):
		clip = MixamoClip.mirrored(clip, skeleton)
	clip.loop_mode = Animation.LOOP_NONE
	return [clip, MixamoClip.impact_of_hands(clip, skeleton, hands)]


## How far `hand` of `clip` is out before her chest at `second` (her skeleton's frame).
func _reach_at(clip: Animation, second: float, hand: String) -> float:
	var pose := MixamoClip.pose_at(clip, skeleton, second)
	var chest := skeleton.find_bone(MixamoClip.BONE_PREFIX + MixamoClip.CHEST)
	var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + hand)
	if chest < 0 or bone < 0 or not pose.has(chest) or not pose.has(bone):
		return 0.0
	var front := MixamoClip.frame_of(skeleton) * Vector3.BACK
	return ((pose[bone] as Transform3D).origin - (pose[chest] as Transform3D).origin).dot(front)


## Task 59: «Выпад»'s blow (seconds of its clip; 0 without it).
func lunge_blow() -> float:
	return float(_clips["lunge"][1]) if _clips.has("lunge") else 0.0


## «Выпад»'s windup: its clip drawn back over `seconds`, held LUNGE_HOLD past it
## (her flight takes it on). False without it.
func play_lunge_draw(seconds: float) -> bool:
	if not _clips.has("lunge"):
		return false
	return play_action(LUNGE_CLIP, seconds, 0.0, lunge_blow() * LUNGE_DRAW, LUNGE_HOLD)


## «Выпад»'s flight: from its draw to its blow in `seconds`, the blow held LUNGE_HOLD.
func play_lunge(seconds: float) -> bool:
	if not _clips.has("lunge"):
		return false
	return play_action(LUNGE_CLIP, seconds, lunge_blow() * LUNGE_DRAW, lunge_blow(), LUNGE_HOLD)


## Task 54: her death - DEATH_WINDOW of its clip in `seconds`, its last pose
## held from then on; no glitch on her. False without the clip.
func play_death(seconds: float) -> bool:
	if not has_model() or not animation_player.has_animation(DEATH_CLIP):
		return false
	stutter(false)
	glitch_alpha = 0.0
	guard_wrist = false
	_dying = true
	return play_action(DEATH_CLIP, seconds, DEATH_WINDOW.x, DEATH_WINDOW.y, INF)


## Task 54: the model lies as her body from now on - her death's last pose kept;
## no overlay, no enemy's red line nor red silhouette behind a column (§8як.11,
## §8як.13: the dead are no danger), no spot; nothing driven: its host goes.
func lie_still() -> void:
	if not has_model():
		return
	arm_spread = 0.0
	glitch_alpha = 0.0
	_flash_left = 0.0
	_set_overlay(null)
	SeeThrough.drop_body_copies(model)
	EnemyLine.drop(model)
	if animation_player.has_animation(DEATH_CLIP):
		animation_player.play(DEATH_CLIP)
		animation_player.seek(DEATH_WINDOW.y, true)
		animation_player.pause()
	if spot != null:
		spot.visible = false
	host = null
	set_process(false)


## The speed the walk (natural `slow` m/s) hands over to the run (`fast`): the
## middle of their windows' overlap, or of the gap between them (ShooterLook's).
static func _handover(slow: float, fast: float) -> float:
	return (slow * PACE_HI + fast * PACE_LO) * 0.5


## Rules §8г.22: the walk and the stance of `persona` from now on (her own
## clip, its pace by her speed); a persona with no clip keeps the old walk.
func set_persona(persona: StringName) -> void:
	if not has_model():
		return
	var walk := "%s/walk_%s" % [MIXAMO_LIBRARY, persona]
	var run := "%s/run_%s" % [MIXAMO_LIBRARY, persona]
	if animation_player.has_animation(walk):
		walk_animation = walk
		run_animation = walk
		var natural: float = _clips["walk_%s" % persona][1] * model_scale
		if natural > 0.05:
			natural_walk_speed = natural
			natural_run_speed = natural
		var running: float = _clips["run_%s" % persona][1] * model_scale if _clips.has("run_%s" % persona) else 0.0
		if animation_player.has_animation(run) and running > 0.05 and natural > 0.05:
			run_animation = run
			natural_run_speed = running
			run_from = _handover(natural, running)
	var idle := "%s/idle_%s" % [MIXAMO_LIBRARY, persona]
	idle_animation = idle if animation_player.has_animation(idle) else ""
	if current_action().is_empty():
		_apply_movement(true)


## §8г.17: `on` - the pose she is in now sticks and stutters; off - the clip
## goes on as the boss plays it (the reboot into the new persona's stance).
func stutter(on: bool) -> void:
	if not has_model():
		_stuck = false
		return
	if on == _stuck:
		return
	_stuck = on
	if not on:
		end_action()
		# The reboot: a burst of the noise as she jerks into her stance.
		noise_burst(BURST_SEC * 1.8)
		return
	_stuck_clip = String(animation_player.assigned_animation)
	if _stuck_clip.is_empty() or not animation_player.has_animation(_stuck_clip):
		_stuck_clip = walk_animation
	_stuck_at = animation_player.current_animation_position if animation_player.assigned_animation == StringName(_stuck_clip) else 0.0
	if not idle_animation.is_empty() and _stuck_clip == idle_animation and animation_player.has_animation(walk_animation):
		# §8г.17 (4557348): caught standing still, the hanging video takes her
		# persona's walk - in her stance nothing moved in a jump of the steps.
		_stuck_clip = walk_animation
		_stuck_at = animation_player.get_animation(walk_animation).length * STUTTER_WALK_AT
	var length := animation_player.get_animation(_stuck_clip).length
	_stuck_at = clampf(_stuck_at, minf(STUTTER_ROOM.x, length), maxf(length - STUTTER_ROOM.y, minf(STUTTER_ROOM.x, length)))
	_stutter_step = 0
	_stutter_frames = STUTTER_FRAMES_MIN
	hold_pose(_stuck_clip, _stuck_at)


## True while her pose is stuck in the glitch (§8г.17).
func is_stuttering() -> bool:
	return _stuck


## The clip her pose stuck in and the second (§8г.17).
func stuck_pose() -> Array:
	return [_stuck_clip, _stuck_at]


## §8г.17: `tool` goes or comes wrapped in the static for TOOL_NOISE_SEC.
func noise_tool(tool: Node3D) -> void:
	if tool == null or not has_model():
		return
	_noisy[tool] = TOOL_NOISE_SEC
	for mesh in tool.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = _tool_noise
	if tool is MeshInstance3D:
		(tool as MeshInstance3D).material_overlay = _tool_noise


## The tools wrapped in the noise now.
func noisy_tools() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for tool: Node3D in _noisy:
		if is_instance_valid(tool):
			out.append(tool)
	return out


func _drive(delta: float) -> void:
	_tick_stutter()
	_tick_tool_noise(delta)
	if _burst_left > 0.0:
		_burst_left -= delta
	elif _since_burst < INF:
		_since_burst += delta
	super._drive(delta)


## A chunk of the stuck video: every 2-3 frames the pose jumps to the next of
## STUTTER_STEPS off where it stuck. Another clip played over it ends the stutter.
func _tick_stutter() -> void:
	if not _stuck:
		return
	if current_action() != _stuck_clip:
		_stuck = false
		return
	_stutter_frames -= 1
	if _stutter_frames > 0:
		return
	_stutter_step += 1
	_stutter_frames = STUTTER_FRAMES_MIN + _stutter_step % (STUTTER_FRAMES_MAX - STUTTER_FRAMES_MIN + 1)
	var length := animation_player.get_animation(_stuck_clip).length
	var at := clampf(_stuck_at + STUTTER_STEPS[_stutter_step % STUTTER_STEPS.size()], 0.0, length)
	# Through the walk's blend in too (caught standing): the held second moves.
	seek_held(at)


func _tick_tool_noise(delta: float) -> void:
	for tool: Node3D in _noisy.keys():
		var left: float = _noisy[tool] - delta
		if left > 0.0 and is_instance_valid(tool):
			_noisy[tool] = left
			continue
		_noisy.erase(tool)
		if not is_instance_valid(tool):
			continue
		for mesh in tool.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_overlay = null
		if tool is MeshInstance3D:
			(tool as MeshInstance3D).material_overlay = null


## The node on her body for `place` (&"head", &"hand", &"belt", &"back"); null
## without the model.
func attachment(place: StringName) -> Node3D:
	return _places.get(place)


## Where an eye of the face that looks `face_deg` (degrees from the file's +Z
## towards +X) is, in the head bone's space: on the drum, EYES_AT out from its
## axis, `side` (-1, 1) of the pair.
func eye_position(face_deg: float, side: float, out: float = EYES_AT) -> Vector3:
	var angle := deg_to_rad(face_deg)
	var outward := Vector3(sin(angle), 0.0, cos(angle))
	var across := Vector3(cos(angle), 0.0, -sin(angle))
	var centre := Vector3(DRUM_AXIS.x, EYE_Y, DRUM_AXIS.y) + outward * out
	return _head_rest.affine_inverse() * (centre + across * EYE_APART * side)


## The transform of `tool` (&"keys", &"ladle", &"mop") under attachment(place):
## in the fist (&"hand"), held at the end of its handle, going out of the fist
## (the keys hang, their ring in the fist); on her back (&"back"), its middle
## in the first free place, along BACK_LINE. A tool is built in metres of the
## world, its grip at the origin, going out along +Y; `scale` its model's
## (held_model: §8ян.8, the cook's ladle x1.5) - its middle on her back by it.
func tool_transform(tool: StringName, place: StringName, scale: float = 1.0) -> Transform3D:
	var unscale := 1.0 / maxf(model_scale, 0.001)
	var basis := Basis.IDENTITY
	var at := Vector3.ZERO
	var slot := _back.find(tool)
	if place == &"hand":
		if slot >= 0:
			_back[slot] = &""
		var y := _grip_out if tool != &"keys" else _grip_palm
		var z := _grip_palm.cross(y).normalized() if tool != &"keys" else _grip_out
		basis = Basis(y.cross(z).normalized(), y, z)
		at = _grip_at
	else:
		if slot < 0:
			slot = maxi(_back.find(&""), 0)
			_back[slot] = tool
		var bone := skeleton.find_bone(BACK) if skeleton != null else -1
		if bone >= 0:
			var to_bone := (_skeleton_to_file * skeleton.get_bone_global_rest(bone)).affine_inverse()
			var along := (to_bone.basis * BACK_LINE).normalized()
			var side := along.cross(Vector3.FORWARD).normalized()
			basis = Basis(side, along, side.cross(along).normalized())
			var held: Dictionary = HELD.get(tool, {"length": 0.0, "behind": 0.0})
			var half := (float(held["length"]) * scale * 0.5 - float(held["behind"])) * unscale
			at = to_bone * BACK_PLACES[slot] - along * half
	return Transform3D(basis.scaled(Vector3.ONE * unscale), at)


## Task 33.10b (the lead): her blow from above - her clip from the ladle past her
## shoulder to its touch of the floor (SLAM_CLIP, s) in her windup, held there
## through the stuck window: the hit lands with the ladle (0.36 s before it,
## before). The clip brings the ladle down at her right (105 degrees off her
## aim): her model turns SLAM_TURN_DEG in SLAM_TURN_SEC as the windup begins and
## back as the window ends, so it lands before her in the blow's circle; her
## aim, the circle and §7а as they were. Any other action of hers turns it back.
const SLAM_CLIP := Vector2(0.95, 1.75)
const SLAM_TURN_DEG := 105.0
const SLAM_TURN_SEC := 0.1
var _slam_hold: float = 0.0
var _slam_turn: float = 0.0
## Task 54: her death's clip plays or has played (play_death).
var _dying: bool = false


## Her blow from above: `clip`'s SLAM_CLIP part in `windup`, its last pose
## held `stuck`, her model turned meanwhile.
func play_slam(clip: String, windup: float, stuck: float) -> void:
	play_action(clip, windup, SLAM_CLIP.x, SLAM_CLIP.y, stuck)
	_slam_hold = windup + stuck


## Her model's turn for the blow from above now, radians (0 at rest).
func slam_turn() -> float:
	return _slam_turn


func play_action(action_name: String, duration: float = -1.0, from_sec: float = 0.0, to_sec: float = -1.0, hold_sec: float = 0.0) -> bool:
	_slam_hold = 0.0
	return super(action_name, duration, from_sec, to_sec, hold_sec)


func _process(delta: float) -> void:
	super(delta)
	if _dying:
		arm_spread = move_toward(arm_spread, 0.0, delta / DEATH_ARMS_SEC)
	var want := deg_to_rad(SLAM_TURN_DEG) if _slam_hold > 0.0 else 0.0
	_slam_hold = maxf(_slam_hold - delta, 0.0)
	if is_equal_approx(_slam_turn, want):
		return
	_slam_turn = move_toward(_slam_turn, want, deg_to_rad(SLAM_TURN_DEG) / SLAM_TURN_SEC * delta)
	if model != null:
		model.rotation.y = PI + _slam_turn


## The model of `tool` in its frame: the grip (the middle of the fist) at the
## origin, going out along +Y, the tip of its handle `behind` m behind the
## grip, `length` x `size` m along its line (§8ян.8: the cook's ladle x1.5 -
## held at its handle's end as ever). Null without the model.
static func held_model(tool: StringName, size: float = 1.0) -> Node3D:
	if not HELD.has(tool):
		return null
	var held: Dictionary = HELD[tool]
	var scene := ObstacleLook.scene_of(String(held["prop"]))
	if scene == null:
		return null
	var model_node := scene.instantiate() as Node3D
	var tip: Vector3 = held["tip"]
	var line: Vector3 = (held["far"] as Vector3) - tip
	var scale := float(held["length"]) * size / float(held["file_length"])
	var turn := Basis(Quaternion(line.normalized(), Vector3.UP))
	model_node.transform = Transform3D(turn.scaled(Vector3.ONE * scale), Vector3(0.0, -float(held["behind"]), 0.0) - turn * tip * scale)
	return model_node


## The point in the fist a tool is held at, in the hand bone's space.
func grip_at() -> Vector3:
	return _grip_at


## The place a tool rests in when not in her hand: her back, whatever it is.
static func rest_place(_tool: StringName) -> StringName:
	return &"back"


## The fist from the bones of the fingers in the fist's pose, in the hand's
## space: the curled middle finger rings the handle (the middle of its joints);
## the handle goes through the fist from the little finger's side.
func _find_grip(poses: Dictionary[int, Quaternion]) -> void:
	var hand := skeleton.find_bone(HAND)
	if hand < 0 or skeleton.find_bone(HAND + "Middle4") < 0 or skeleton.find_bone(HAND + "Pinky4") < 0:
		return
	var middle := Vector3.ZERO
	var pinky := Vector3.ZERO
	for joint in range(1, 5):
		middle += _in_hand(HAND + "Middle%d" % joint, hand, poses) / 4.0
		pinky += _in_hand(HAND + "Pinky%d" % joint, hand, poses) / 4.0
	_grip_at = middle
	_grip_out = (middle - pinky).normalized()
	_grip_palm = _grip_out.cross(_grip_at.normalized()).normalized()


## Where `bone_name` is in the space of the bone `hand`, its chain turned as
## `poses` has it (else as at rest).
func _in_hand(bone_name: String, hand: int, poses: Dictionary[int, Quaternion]) -> Vector3:
	var bone := skeleton.find_bone(bone_name)
	var t := Transform3D.IDENTITY
	while bone >= 0 and bone != hand:
		var rest := skeleton.get_bone_rest(bone)
		var turn: Quaternion = poses.get(bone, rest.basis.get_rotation_quaternion())
		t = Transform3D(Basis(turn).scaled(rest.basis.get_scale()), rest.origin) * t
		bone = skeleton.get_bone_parent(bone)
	return t.origin


## The turns of the finger bones (thumb, middle, little finger of both hands)
## in the fist: FIST_FROM at FIST_AT.
func fist_poses() -> Dictionary[int, Quaternion]:
	var poses: Dictionary[int, Quaternion] = {}
	if animation_player == null or not animation_player.has_animation(FIST_FROM):
		return poses
	var grip := animation_player.get_animation(FIST_FROM)
	for track in grip.get_track_count():
		if grip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone_name := String(grip.track_get_path(track).get_concatenated_subnames())
		if not bone_name.contains("Hand") or not (bone_name.contains("Thumb") or bone_name.contains("Middle") or bone_name.contains("Pinky")):
			continue
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			poses[bone] = grip.rotation_track_interpolate(track, FIST_AT)
	return poses


## Fists of both hands: every finger bone takes its turn from the grip of FIST_FROM.
func _build_fists() -> void:
	var fists := FingerFists.new()
	fists.name = "FingerFists"
	fists.poses = fist_poses()
	skeleton.add_child(fists)


## The lead (task 12's eye pass): under a series of blows the white flash over
## her whole body washed her persona's colours and tool out most of the fight;
## her hit flashes as a white rim round her outline (RIM_SHADER), her colours on.
func flash() -> void:
	if not has_model():
		return
	if _rim_flash == null:
		var shader := Shader.new()
		shader.code = RIM_SHADER
		_rim_flash = ShaderMaterial.new()
		_rim_flash.shader = shader
	_flash_now = _rim_flash
	_flash_left = FLASH_SEC
	_set_overlay(_wanted_overlay())


## Her hit's flash (a rim, never her whole body white); null before the first.
func rim_flash() -> ShaderMaterial:
	return _rim_flash


## The hit's flash first, then the static of the glitch.
func _wanted_overlay() -> Material:
	var wanted := super._wanted_overlay()
	if wanted != null or glitch_alpha <= 0.0 or _glitch_material == null:
		return wanted
	_glitch_material.set_shader_parameter(&"strength", noise_density())
	_glitch_material.set_shader_parameter(&"head_y", head_line())
	return _glitch_material


## The clips of the other files as their libraries ("extra/falling_down").
func _add_extra_clips() -> void:
	var folder := ArtModel.character_path(model_name).get_base_dir()
	for library: StringName in EXTRAS:
		var extra := ArtModel.load_scene(folder.path_join(EXTRAS[library]))
		if extra == null:
			continue
		var player := ArtModel.animation_player_of(extra)
		if player != null and animation_player != null:
			# A file whose armature stands otherwise than the model's (fixed_extra3:
			# no turn, the model's -90 degrees about X): its root bone's keys are in
			# another space - she lay down and ran off in the charge (the author).
			var extra_skeleton := ArtModel.skeleton_of(extra)
			var to_model := Transform3D.IDENTITY
			if extra_skeleton != null:
				to_model = _skeleton_to_file.affine_inverse() * _chain(extra_skeleton, extra)
			var clips := AnimationLibrary.new()
			for clip in player.get_animation_list():
				var animation := player.get_animation(clip).duplicate() as Animation
				animation.loop_mode = Animation.LOOP_NONE
				if not to_model.is_equal_approx(Transform3D.IDENTITY):
					_root_into(animation, to_model)
				ArtModel.pin_hips(animation, skeleton, model, ArtModel.Pin.DRIFT)
				clips.add_animation(clip, animation)
			animation_player.add_animation_library(library, clips)
		extra.free()


## The transform from `node` up to `root` (`root`'s own not counted).
static func _chain(node: Node, root: Node) -> Transform3D:
	var out := Transform3D.IDENTITY
	var at := node
	while at != null and at != root:
		if at is Node3D:
			out = (at as Node3D).transform * out
		at = at.get_parent()
	return out


## The keys of the skeleton's root bones in `animation` moved by `turn` (from
## the space of another file's skeleton into the model's); the other bones are
## local to their parents and stay.
func _root_into(animation: Animation, turn: Transform3D) -> void:
	var rotation := turn.basis.get_rotation_quaternion()
	for track in animation.get_track_count():
		var bone := skeleton.find_bone(String(animation.track_get_path(track).get_concatenated_subnames()))
		if bone < 0 or skeleton.get_bone_parent(bone) >= 0:
			continue
		for key in animation.track_get_key_count(track):
			var value: Variant = animation.track_get_key_value(track, key)
			match animation.track_get_type(track):
				Animation.TYPE_POSITION_3D:
					animation.track_set_key_value(track, key, turn * (value as Vector3))
				Animation.TYPE_ROTATION_3D:
					animation.track_set_key_value(track, key, rotation * (value as Quaternion))


## The drum turned over whatever the clip does with the head: about the drum's
## axis (a point fixed on the head), along the head's own vertical.
class HeadTurn:
	extends SkeletonModifier3D

	var look: BossLook
	var bone: int = -1
	## The head's vertical and the drum's axis, in the head's own space.
	var axis: Vector3 = Vector3.UP
	var pivot: Vector3 = Vector3.ZERO

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or look == null or bone < 0 or absf(look.drum_angle) < 0.0001:
			return
		var pose := skeleton.get_bone_global_pose(bone)
		var turn := Basis((pose.basis * axis).normalized(), look.drum_angle)
		var centre := pose * pivot
		skeleton.set_bone_global_pose(bone, Transform3D(turn * pose.basis, centre + turn * (pose.origin - centre)))


## The fingers held in the fist of FIST_FROM whatever the clip does with them.
class FingerFists:
	extends SkeletonModifier3D

	## bone -> its turn in the fist.
	var poses: Dictionary[int, Quaternion] = {}

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null:
			return
		for bone: int in poses:
			skeleton.set_bone_pose_rotation(bone, poses[bone])


## A long tool never goes into her body: when the line out of the fist points
## into the body, the hand turns at the wrist until it points out and a little
## down (the clips were made with no tool in the hand).
class WristGuard:
	extends SkeletonModifier3D

	## A bigger turn twists the skin of the wrist.
	const MAX_TURN_DEG := 35.0

	var look: BossLook
	var hand: int = -1
	var hips: int = -1
	## The line out of the fist and the fist, in the hand's own space; the
	## vertical, in the skeleton's.
	var out: Vector3 = Vector3.UP
	var fist: Vector3 = Vector3.ZERO
	var up: Vector3 = Vector3.UP

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or look == null or not look.guard_wrist or hand < 0 or hips < 0:
			return
		var pose := skeleton.get_bone_global_pose(hand)
		var line := (pose.basis * out).normalized()
		var at := pose * fist
		var to_body := skeleton.get_bone_global_pose(hips).origin - at
		to_body -= up * to_body.dot(up)
		if to_body.length() < 0.001:
			return
		to_body = to_body.normalized()
		var into := line.dot(to_body)
		if into <= 0.0:
			return
		# The part of the line that goes into the body mirrored, a little down;
		# no more than MAX_TURN_DEG, and smoothly by how far it points in.
		var wanted := (line - to_body * into * 2.0 - up * 0.3).normalized()
		var full := Quaternion(line, wanted)
		var share := minf(1.0, deg_to_rad(MAX_TURN_DEG) / maxf(full.get_angle(), 0.001)) * smoothstep(0.0, 0.35, into)
		var turn := Quaternion.IDENTITY.slerp(full, share)
		skeleton.set_bone_global_pose(hand, Transform3D(Basis(turn) * pose.basis, pose.origin))


## Both upper arms a little off the body, about the body's forward axis.
class ArmSpread:
	extends SkeletonModifier3D

	var look: BossLook
	var forward: Vector3 = Vector3.FORWARD
	var bones: Array[int] = []

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or look == null or look.arm_spread <= 0.0:
			return
		for i in bones.size():
			if bones[i] < 0:
				continue
			# The left arm (+X side) turns to +X, the right one to -X.
			var angle := deg_to_rad(ARM_SPREAD_DEG) * look.arm_spread * (1.0 if i == 0 else -1.0)
			var pose := skeleton.get_bone_global_pose(bones[i])
			skeleton.set_bone_global_pose(bones[i], Transform3D(Basis(forward, angle) * pose.basis, pose.origin))
