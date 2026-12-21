## Task 71: the look of tier 3's six (the Institution's: «Отдел», Машинистка,
## Номенклатурщик, Копировальщица, Шредер, Курьер) on their hand-made models
## (assets/characters/<name>, Blender, tools/models/*.py; skeletons with Mixamo
## names). No behaviour here: the enemy's script (game/enemies) calls the look's
## attack (windup, strike, attack, stop_attack); a stun, a hold and a throw by the
## hero, a hit's flash and jerk and the death come from Enemy and CharacterVisual
## as for every enemy (the toon, the red line, the spot under its feet).
##
## Each model brings its own attack clip (Department_Strike, Typist_Typing,
## Nomenklatura_Spin, Copier_Scan, Shredder_Draw; the courier's Courier_Stride is
## its run). The rest are the project's Mixamo clips put on its skeleton
## (MixamoClip): a run (_run_path), the hero's idle_breathing, hurt_small (a
## stun), hurt_large (thrown), hurt_body (held), death_flyback. Their hands hold
## their things (a terminal, a typewriter, a stylus, a stack of files): in the run
## and the idle the arms, the hands, the jaw and every bone of a thing keep the
## attack clip's first pose (HELD), only the hips, the spine, the head and the
## legs run. Every clip is completed with a key for each bone it leaves alone
## (the run's legs would freeze mid-stride under an attack that keys only the
## arms). Built once a process for each model (InspectorLook's _built: a retarget
## costs tens of ms in a spawn's frame).
##
## The mouths (the author, 17 Dec: only the shredder and the nomenklatura need
## them, the others' «так себе, не понадобятся»): talk() and shout() play the
## model's <Name>_Talk / <Name>_Shout on a player of their own («Mouth») over any
## clip - their keys are the mouth's bones only.
class_name Tier3Look
extends CharacterVisual

enum Mode { MOVE, ATTACK, STUN, HELD, THROWN }

const LIBRARY := &"t3"
const HERO_DIR := "res://art/characters/hero/anims/mixamo/%s.fbx"
const RUN_FAST := "res://art/characters/creep_blades/anims/mixamo/run_fast.fbx"
const RUN_WARDEN := "res://art/characters/boss_triple/anims/mixamo/run_warden.fbx"

## The clips' names in its library (LIBRARY/<name>).
const RUN := "run"
const IDLE := "idle"
const ATTACK := "attack"
const HURT := "hurt"
const THROWN := "thrown"
const HELD := "held"
const DEATH := "death"
## Task 81.5: the stun's sway (StunSway's dizzy idle) - its legs, hips, spine and head,
## its hands holding its things as in the idle; none for a seated one (_upper_only).
const DIZZY := "dizzy"
## The Mixamo clip of each (the hero's folder).
const HERO_CLIPS: Dictionary[String, String] = {
	IDLE: "idle_breathing", HURT: "hurt_small", THROWN: "hurt_large", HELD: "hurt_body", DEATH: "death_flyback",
}
## The bones a run moves; the rest keep the attack clip's first pose in the run and the idle.
const RUNNING_BONES: Array[String] = [
	"Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase",
]
## The upper body (a seated one's hurt and death: _upper_only()).
const UPPER_BONES: Array[String] = [
	"Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand",
]
## A run's pace when its clip shows none (m/s at the model's height).
const RUN_FALLBACK := 4.5
const HURT_SEC := 0.3
const HURT_BY := 0.6
const THROWN_SEC := 0.45
const MOUTH_PLAYER := "Mouth"

var mode: Mode = Mode.MOVE
## Task 81.5: a stun that did not knock it down - it stands and sways (art/stun_sway.gd).
const STUN_SWAY := preload("res://art/stun_sway.gd")
var sway: STUN_SWAY = STUN_SWAY.new(self)
## The second of its attack clip the blow lands (the windup ends, the strike begins).
var hit_second: float = 0.0
## The mouth's player (talk, shout); null for a look without one.
var mouth: AnimationPlayer
var _attack_left: float = 0.0
## False until its clips are in (CharacterVisual's _take_model moves it on the
## scene's default walk, a clip these models do not have).
var _clips_in: bool = false

## Model's scene path -> {"clips": name -> Animation, "pace": m/s at scale 1, "hit": s, "mouth": name -> Animation}.
static var _built: Dictionary = {}


# --- what a subclass says of its model ---------------------------------------

## The Mixamo run on its legs; empty: the model's own (_own_run()).
func _run_path() -> String:
	return RUN_WARDEN


## The model's own clip it moves on (the courier's stride); empty: _run_path()'s.
func _own_run() -> String:
	return ""


## The model's own attack clip; empty: _attack_path()'s Mixamo one.
func _own_attack() -> String:
	return ""


## A Mixamo attack (a look whose model has none of its own).
func _attack_path() -> String:
	return ""


## The second of the attack clip a blow lands (its design: tools/models/<name>.py).
func _hit_at(_clip: Animation) -> float:
	return 0.0


## True: its hurts and death move the upper body only (a seated one).
func _upper_only() -> bool:
	return false


## The clip whose first pose its arms and things keep in the run and the idle.
func _held_from() -> String:
	return ATTACK


## Task 105.2: false - its arms swing in the run and the idle as the clips have them
## (tier 4's Meshy models hold nothing of their own, or a thing on a bone of Godot's).
func _holds_things() -> bool:
	return true


## The clip of `part` (one of HERO_CLIPS'), a path; task 105.2: a look of its own may
## stand or die on another.
func _clip_path(part: String) -> String:
	return HERO_DIR % HERO_CLIPS[part]


## Clips of its own beyond the standard ones (name -> Animation, its loop set).
func _extra_clips(_to_model: Transform3D, _to_skeleton: NodePath) -> Dictionary:
	return {}


## The prefix of its <Prefix>_Talk / <Prefix>_Shout; empty: no mouth.
func _mouth_prefix() -> String:
	return ""


# --- the public face: what the enemy's script calls --------------------------

## The full name of its attack clip in its player.
func attack_name() -> String:
	return _named(ATTACK)


## The attack clip's length (s; 0 without the model).
func attack_length() -> float:
	return _length(ATTACK)


## The windup: the attack clip up to the blow (hit_second) in `seconds`, held there
## until strike() or stop_attack().
func windup(seconds: float) -> void:
	_attack(seconds, 0.0, hit_second, INF)


## The blow: from hit_second to the clip's end in `seconds` (<= 0: its own pace).
func strike(seconds: float = -1.0) -> void:
	_attack(seconds, hit_second, -1.0, 0.0)


## The attack clip whole (or `from_sec`..`to_sec` of it) in `seconds` (<= 0: its own
## pace), its last frame held `hold_sec`.
func attack(seconds: float = -1.0, from_sec: float = 0.0, to_sec: float = -1.0, hold_sec: float = 0.0) -> void:
	_attack(seconds, from_sec, to_sec, hold_sec)


## Back to moving now (an attack broken off).
func stop_attack() -> void:
	_attack_left = 0.0
	if mode == Mode.ATTACK:
		mode = Mode.MOVE
		end_action()


func is_attacking() -> bool:
	return mode == Mode.ATTACK


## Talks `seconds` (its Talk round and round); false without a mouth.
func talk(seconds: float) -> bool:
	return _say("Talk", seconds)


## One shout (its Shout clip, 1.2 s); false without a mouth.
func shout() -> bool:
	return _say("Shout", -1.0)


# --- the model ---------------------------------------------------------------

func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	var built := _build(scene.scene_file_path)
	var library := AnimationLibrary.new()
	var clips: Dictionary = built["clips"]
	for clip_name: String in clips:
		library.add_animation(clip_name, clips[clip_name])
	animation_player.add_animation_library(LIBRARY, library)
	if library.has_animation(RUN):
		walk_animation = _named(RUN)
		run_animation = _named(RUN)
		var pace: float = built["pace"]
		natural_walk_speed = (pace if pace > 0.01 else RUN_FALLBACK) * model_scale
		natural_run_speed = natural_walk_speed
	if library.has_animation(IDLE):
		idle_animation = _named(IDLE)
	sway.generic = false
	if library.has_animation(DIZZY):
		sway.clip = _named(DIZZY)
	if library.has_animation(DEATH):
		death_animation = _named(DEATH)
		fit_death(HERO_CLIPS[DEATH])
	hit_second = float(built["hit"])
	_make_mouth(built["mouth"])
	_clips_in = true
	_apply_movement(true)


func _apply_movement(force: bool) -> void:
	if _clips_in:
		super._apply_movement(force)


func _build(key: String) -> Dictionary:
	if _built.has(key):
		return _built[key]
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	var raw := {}
	var attack_clip := _own_clip(_own_attack())
	if attack_clip == null and not _attack_path().is_empty():
		attack_clip = _retarget(_attack_path(), MixamoClip.HIPS_NONE, to_model, to_skeleton)
	if attack_clip != null:
		raw[ATTACK] = attack_clip
	var own_run := _own_clip(_own_run())
	var run := own_run if own_run != null else _make_run(to_model, to_skeleton)
	if run != null:
		raw[RUN] = run
	for part: String in HERO_CLIPS:
		var hips := MixamoClip.HIPS_HEIGHT if part == DEATH or part == THROWN else MixamoClip.HIPS_NONE
		var clip := _retarget(_clip_path(part), hips, to_model, to_skeleton)
		if clip != null and _upper_only():
			_keep_only(clip, UPPER_BONES)
		if clip != null:
			raw[part] = clip
	if not _upper_only():
		var dizzy := _retarget(STUN_SWAY.CLIP_PATH, MixamoClip.HIPS_NONE, to_model, to_skeleton)
		if dizzy != null:
			raw[DIZZY] = dizzy
	var extra := _extra_clips(to_model, to_skeleton)
	raw.merge(extra)
	# The first pose of the clip its hands hold the things in.
	var first := _pose_of(raw.get(_held_from()) as Animation)
	var clips := {}
	for part: String in raw:
		var clip: Animation = raw[part]
		if _holds_things() and ((part == RUN and own_run == null) or part == IDLE or part == DIZZY):
			_hold(clip)
		_complete(clip, first, to_skeleton)
		if not extra.has(part):
			clip.loop_mode = Animation.LOOP_LINEAR if part in [RUN, IDLE, DIZZY] else Animation.LOOP_NONE
		ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
		clips[part] = clip
	var pace := _pace(clips.get(RUN), to_model)
	_built[key] = {"clips": clips, "pace": pace, "hit": _hit_at(clips.get(ATTACK)), "mouth": _mouth_clips()}
	return _built[key]


## The run on its legs (a subclass of its own: NomenklaturaLook rolls).
func _make_run(to_model: Transform3D, to_skeleton: NodePath) -> Animation:
	return _retarget(_run_path(), MixamoClip.HIPS_NONE, to_model, to_skeleton)


## Its run's pace (model units a second at scale 1); 0: unknown.
func _pace(run: Variant, to_model: Transform3D) -> float:
	return MixamoClip.planted_pace(run as Animation, skeleton, to_model) if run is Animation else 0.0


## A copy of the model's own clip `clip_name` (its library's), null without it.
func _own_clip(clip_name: String) -> Animation:
	if clip_name.is_empty() or not animation_player.has_animation(clip_name):
		return null
	return animation_player.get_animation(clip_name).duplicate(true) as Animation


func _retarget(path: String, hips: int, to_model: Transform3D, to_skeleton: NodePath) -> Animation:
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("art: %s's clip %s is missing" % [model_name, path])
		return null
	return MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton, hips)


## Each bone's local turn in `clip`'s first frame (its rest where the clip keys none).
func _pose_of(clip: Animation) -> Dictionary:
	var out := {}
	for bone in skeleton.get_bone_count():
		out[bone] = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	if clip == null:
		return out
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := _bone_of(clip, track)
		if bone >= 0:
			out[bone] = clip.rotation_track_interpolate(track, 0.0)
	return out


func _bone_of(clip: Animation, track: int) -> int:
	return skeleton.find_bone(String(clip.track_get_path(track).get_concatenated_subnames()))


## Every bone but the running ones keeps the held pose: its tracks out (_complete
## puts one key of the pose in).
func _hold(clip: Animation) -> void:
	var running: Array[String] = []
	for short in RUNNING_BONES:
		running.append(MixamoClip.BONE_PREFIX + short)
	for track in range(clip.get_track_count() - 1, -1, -1):
		var bone := _bone_of(clip, track)
		if bone >= 0 and not running.has(skeleton.get_bone_name(bone)) and clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			clip.remove_track(track)
	# The held keys are put in by _complete().


## Only `bones`' rotation tracks stay (and no hips' way).
func _keep_only(clip: Animation, bones: Array[String]) -> void:
	var kept: Array[String] = []
	for short in bones:
		kept.append(MixamoClip.BONE_PREFIX + short)
	for track in range(clip.get_track_count() - 1, -1, -1):
		var bone := _bone_of(clip, track)
		var keep := bone >= 0 and kept.has(skeleton.get_bone_name(bone)) and clip.track_get_type(track) == Animation.TYPE_ROTATION_3D
		if not keep:
			clip.remove_track(track)


## A key of `pose` for each bone `clip` leaves alone, and the hips' rest place if
## it never moves them: whatever played before never shows through it.
func _complete(clip: Animation, pose: Dictionary, to_skeleton: NodePath) -> void:
	var turned := {}
	var placed := {}
	for track in clip.get_track_count():
		var bone := _bone_of(clip, track)
		if bone < 0:
			continue
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			turned[bone] = true
		elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			placed[bone] = true
	for bone in skeleton.get_bone_count():
		var path := NodePath("%s:%s" % [to_skeleton, skeleton.get_bone_name(bone)])
		if not turned.has(bone):
			var track := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, path)
			clip.rotation_track_insert_key(track, 0.0, pose[bone])
		if not placed.has(bone) and skeleton.get_bone_parent(bone) < 0:
			var track := clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(track, path)
			clip.position_track_insert_key(track, 0.0, skeleton.get_bone_rest(bone).origin)


func _named(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


func _length(clip_name: String) -> float:
	var full := _named(clip_name)
	return animation_player.get_animation(full).length if has_model() and animation_player.has_animation(full) else 0.0


# --- the attack and the modes ------------------------------------------------

func _attack(seconds: float, from_sec: float, to_sec: float, hold_sec: float) -> void:
	if not has_model() or not animation_player.has_animation(_named(ATTACK)):
		return
	var end := attack_length() if to_sec < 0.0 else minf(to_sec, attack_length())
	if end <= from_sec:
		# Nothing to play (a windup to a blow at 0): the pose held.
		hold_pose(_named(ATTACK), from_sec)
		_attack_left = INF
	else:
		play_action(_named(ATTACK), seconds, from_sec, end, hold_sec)
		var played := seconds if seconds > 0.0 else end - from_sec
		_attack_left = played + hold_sec
	mode = Mode.ATTACK


func _drive(delta: float) -> void:
	sway.tick(delta)
	var enemy := host as Enemy
	if enemy != null and has_model():
		if _attack_left > 0.0 and _attack_left < INF:
			_attack_left = maxf(_attack_left - delta, 0.0)
		var next := _mode_of(enemy)
		if next != mode:
			mode = next
			_enter()
	super._drive(delta)


func _mode_of(enemy: Enemy) -> Mode:
	if enemy.is_thrown():
		return Mode.THROWN
	if enemy.is_held():
		return Mode.HELD
	if enemy.is_stunned():
		return Mode.STUN
	if mode == Mode.ATTACK and _attack_left > 0.0:
		return Mode.ATTACK
	return Mode.MOVE


func _enter() -> void:
	_attack_left = 0.0
	match mode:
		Mode.STUN:
			if not sway.begin():
				play_action(_named(HURT), HURT_SEC, 0.0, _length(HURT) * HURT_BY, INF)
		Mode.THROWN:
			play_action(_named(THROWN), THROWN_SEC, 0.0, _length(THROWN) * HURT_BY, INF)
		Mode.HELD:
			hold_pose(_named(HELD), _length(HELD) * 0.5)
		_:
			end_action()


# --- the mouth -----------------------------------------------------------------

## Its Talk (round) and Shout, copies of the model's: {"Talk": Animation, "Shout": ...}.
func _mouth_clips() -> Dictionary:
	var out := {}
	var prefix := _mouth_prefix()
	if prefix.is_empty():
		return out
	for part: String in ["Talk", "Shout"]:
		var clip := _own_clip("%s_%s" % [prefix, part])
		if clip != null:
			clip.loop_mode = Animation.LOOP_LINEAR if part == "Talk" else Animation.LOOP_NONE
			out[part] = clip
	return out


## A player of its own beside the model's, after it in the tree (its keys win the jaw).
func _make_mouth(clips: Dictionary) -> void:
	if clips.is_empty():
		return
	mouth = AnimationPlayer.new()
	mouth.name = MOUTH_PLAYER
	var library := AnimationLibrary.new()
	for part: String in clips:
		library.add_animation(part, clips[part])
	mouth.add_animation_library(&"", library)
	animation_player.get_parent().add_child(mouth)
	mouth.root_node = mouth.get_path_to(animation_player.get_node(animation_player.root_node))


func _say(part: String, seconds: float) -> bool:
	if mouth == null or not mouth.has_animation(part):
		return false
	mouth.stop()
	mouth.play(part)
	if seconds > 0.0:
		var stop_at := seconds
		get_tree().create_timer(stop_at, false).timeout.connect(_hush.bind(part))
	return true


func _hush(part: String) -> void:
	if is_instance_valid(mouth) and mouth.current_animation == part:
		# The talk's loop ends on a closed mouth: played to its round's end.
		mouth.play(part)
		mouth.seek(mouth.current_animation_length - 0.001, true)
		mouth.stop(true)
