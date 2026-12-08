## Task 28, §5: the inspector of quality control on its model (assets/characters/
## inspector, fixed_t28.glb by game-developer-3: its claw cut off, the stamp «БРАК»
## on its right hand in the claw's place, the clipboard in its left, its goggles'
## red a map of its own; 2.7 m). Its clips are Mixamo ones put on its skeleton
## (MixamoClip), each from its own folder (CLIPS): it runs on the Trio warden's
## run (the runs' table, dev1), stands breathing, a stun, a throw and a hold are
## the hero's hurt_small, death his death_knee. The stamp is its own clip, an axe's
## blow from above (melee_downward, the lead from the author's Mixamo; on the
## sheet the stamp over its head, read from the game's camera): the windup plays it
## up to the hand's highest point over the windup's time and holds it there
## (Inspector.is_stamping); the stamp itself is the way down from there, quick
## (STRIKE_SEC). The model's own walk (Meshy's) slides its planted foot 23 cm:
## never played.
class_name InspectorLook
extends CharacterVisual

enum Mode { MOVE, RAISE, STRIKE, STUN, HELD, THROWN }

const LIBRARY := &"inspector"
const CLIP_DIR := "res://art/characters/%s/anims/mixamo/%s.fbx"
## The clips by their part, and whose folder each is in.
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
const THROWN_SEC := 0.45
## A hurt played to this share of its clip (its flinch, not its recovery).
const HURT_BY := 0.6
const RIGHT_HAND := "mixamorig_RightHand"

var mode: Mode = Mode.MOVE
## The stamp clip's moments on this skeleton: the hand at its highest, then lowest.
var stamp_top: float = -1.0
var stamp_low: float = -1.0
var _strike_left: float = 0.0


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	var library := AnimationLibrary.new()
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
		library.add_animation(clip_name, clip)
	animation_player.add_animation_library(LIBRARY, library)
	if library.has_animation(RUN_CLIP):
		walk_animation = _named(RUN_CLIP)
		run_animation = _named(RUN_CLIP)
		# Its pace measured on the clip as it plays here (MixamoClip.planted_pace,
		# the foot flat on the floor - dev1's a56d360: 7.38 m/s at 2.7 m against his
		# frames' 7.54; a borrowed clip has no travel of its own for
		# ArtModel.natural_speed, dev2's dd56d71).
		var pace := MixamoClip.planted_pace(library.get_animation(RUN_CLIP), skeleton, to_model)
		natural_walk_speed = (pace if pace > 0.01 else RUN_FALLBACK) * model_scale
		natural_run_speed = natural_walk_speed
	if library.has_animation(IDLE_CLIP):
		idle_animation = _named(IDLE_CLIP)
	if library.has_animation(DEATH_CLIP):
		death_animation = _named(DEATH_CLIP)
		# Task 30.5: from its fall to lying in t2/death_sec (the tier 1 creep's).
		fit_death(DEATH_CLIP)
	if library.has_animation(STAMP_CLIP):
		_find_stamp(library.get_animation(STAMP_CLIP))
	_apply_movement(true)


func _named(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


## The right hand's highest moment in the stamp clip, then its lowest after it.
func _find_stamp(clip: Animation) -> void:
	var hand := skeleton.find_bone(RIGHT_HAND)
	if hand < 0:
		return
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
		stamp_top = clip.length * top / steps
		stamp_low = clip.length * low / steps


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
	if inspector.is_thrown():
		return Mode.THROWN
	if inspector.is_held():
		return Mode.HELD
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
		Mode.THROWN:
			play_action(hurt, THROWN_SEC, 0.0, _hurt_by(), INF)
		Mode.HELD:
			hold_pose(hurt, _hurt_by() * 0.5)
		_:
			end_action()


func _hurt_by() -> float:
	var clip_name := _named(HURT_CLIP)
	if not animation_player.has_animation(clip_name):
		return 0.0
	return animation_player.get_animation(clip_name).length * HURT_BY
