## The inspector of quality control on its model (the stamp «БРАК» in its right hand, the clipboard in its left) on
## borrowed Mixamo clips (CLIPS). The stamp is an axe's blow from above: the windup holds it at the hand's highest
## point (Inspector.is_stamping), STRIKE_SEC brings it down.
class_name InspectorLook
extends CharacterVisual

enum Mode { MOVE, RAISE, STRIKE, STUN }

const LIBRARY := &"inspector"
const CLIP_DIR := "res://art/characters/%s/anims/mixamo/%s.fbx"
## The clips by their part, and whose folder each is in (the run borrowed: the model's own walk slides its
## planted foot 23 cm).
const RUN_CLIP := "run_warden"
const IDLE_CLIP := "idle_breathing"
const STAMP_CLIP := "melee_downward"
const HURT_CLIP := "hurt_small"
const DEATH_CLIP := "death_knee"
const CLIPS: Dictionary[String, String] = {
	RUN_CLIP: "boss_triple",
	IDLE_CLIP: "hero",
	STAMP_CLIP: "inspector",
	HURT_CLIP: "hero",
	DEATH_CLIP: "hero",
}
## run_warden's pace (its file's metres a second) when its clip shows none.
const RUN_FALLBACK := 5.0
## The stamp coming down, and held at its lowest a moment.
const STRIKE_SEC := 0.25
const STRIKE_HOLD := 0.15
const STUN_SEC := 0.35
## A hurt played to this share of its clip (its flinch, not its recovery).
const HURT_BY := 0.6
const RIGHT_HAND := "mixamorig_RightHand"

var mode: Mode = Mode.MOVE
## The stamp clip's moments on this skeleton: the hand at its highest, then lowest.
var stamp_top: float = -1.0
var stamp_low: float = -1.0
var _strike_left: float = 0.0

## What its model makes of the clips, once a process - every inspector's the same (one model, one
## skeleton): model's scene -> {"clips": name -> Animation (put on the skeleton, hips pinned),
## "pace": the run's planted pace (m/s at scale 1, 0 none), "stamp": [top, low]}. Built on each
## spawn it cost 35-47 ms of the spawn's frame (engineering §11).
static var _built: Dictionary = {}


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
	if library.has_animation(RUN_CLIP):
		walk_animation = _named(RUN_CLIP)
		run_animation = _named(RUN_CLIP)
		var pace: float = built["pace"]
		natural_walk_speed = (pace if pace > 0.01 else RUN_FALLBACK) * model_scale
		natural_run_speed = natural_walk_speed
	if library.has_animation(IDLE_CLIP):
		idle_animation = _named(IDLE_CLIP)
	if library.has_animation(DEATH_CLIP):
		death_animation = _named(DEATH_CLIP)
		# From its fall to lying in t2/death_sec.
		fit_death(DEATH_CLIP)
	stamp_top = float(built["stamp"][0])
	stamp_low = float(built["stamp"][1])
	_apply_movement(true)


## The clips on its skeleton, the run's pace and the stamp's moments: made by the
## first inspector of `key`'s model, the same objects for the rest (_built).
func _build(key: String) -> Dictionary:
	if _built.has(key):
		return _built[key]
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	var clips: Dictionary = {}
	for clip_name: String in CLIPS:
		var path := CLIP_DIR % [CLIPS[clip_name], clip_name]
		if not ResourceLoader.exists(path):
			push_warning("art: the inspector's clip %s is missing" % path)
			continue
		var clip := MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
		if clip == null:
			continue
		var looping := clip_name == RUN_CLIP or clip_name == IDLE_CLIP
		clip.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
		ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
		clips[clip_name] = clip
	# Its pace measured on the clip as it plays here (MixamoClip.planted_pace, the foot flat on
	# the floor): a borrowed clip has no travel of its own for ArtModel.natural_speed. Each body
	# scales it by its model_scale.
	var pace := MixamoClip.planted_pace(clips[RUN_CLIP], skeleton, to_model) if clips.has(RUN_CLIP) else 0.0
	var stamp: Array[float] = _find_stamp(clips[STAMP_CLIP]) if clips.has(STAMP_CLIP) else [-1.0, -1.0] as Array[float]
	_built[key] = {"clips": clips, "pace": pace, "stamp": stamp}
	return _built[key]


func _named(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


## The right hand's highest moment in the stamp clip, then its lowest after it:
## [top, low] seconds ([-1, -1] none).
func _find_stamp(clip: Animation) -> Array[float]:
	var hand := skeleton.find_bone(RIGHT_HAND)
	if hand < 0:
		return [-1.0, -1.0]
	var steps := maxi(int(clip.length * 60.0), 2)
	var heights: Array[float] = []
	for i in steps + 1:
		var pose := MixamoClip.pose_at(clip, skeleton, clip.length * i / steps)
		heights.append((pose[hand] as Transform3D).origin.y)
	var top := 0
	for i in heights.size():
		if heights[i] > heights[top]:
			top = i
	var low := top
	for i in range(top, heights.size()):
		if heights[i] < heights[low]:
			low = i
	if low > top:
		return [clip.length * top / steps, clip.length * low / steps]
	return [-1.0, -1.0]


func _drive(delta: float) -> void:
	var inspector := host as Inspector
	if inspector != null and has_model():
		if _strike_left > 0.0:
			_strike_left -= delta
		var next := _mode_of(inspector)
		if next != mode:
			var was := mode
			mode = next
			_enter(was, inspector)
	super._drive(delta)


func _mode_of(inspector: Inspector) -> Mode:
	if inspector.is_stunned():
		return Mode.STUN
	if inspector.is_stamping():
		return Mode.RAISE
	# The windup over and nothing broke it: the stamp comes down.
	if mode == Mode.RAISE or (mode == Mode.STRIKE and _strike_left > 0.0):
		return Mode.STRIKE
	return Mode.MOVE


func _enter(_was: Mode, inspector: Inspector) -> void:
	var stamp := _named(STAMP_CLIP)
	var hurt := _named(HURT_CLIP)
	match mode:
		Mode.RAISE:
			if stamp_top > 0.0:
				play_action(stamp, inspector.tune(&"inspector/warn"), 0.0, stamp_top, INF)
		Mode.STRIKE:
			_strike_left = STRIKE_SEC + STRIKE_HOLD
			if stamp_low > stamp_top and stamp_top > 0.0:
				play_action(stamp, STRIKE_SEC, stamp_top, stamp_low, STRIKE_HOLD)
		Mode.STUN:
			play_action(hurt, STUN_SEC, 0.0, _hurt_by(), INF)
		_:
			end_action()


func _hurt_by() -> float:
	var clip_name := _named(HURT_CLIP)
	if not animation_player.has_animation(clip_name):
		return 0.0
	return animation_player.get_animation(clip_name).length * HURT_BY
