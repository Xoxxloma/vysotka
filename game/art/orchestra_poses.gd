## What the Conductor's musicians do beyond their fight looks' clips, posed off those clips: raised (a warning), lowered
## (their section broken), the trumpeter's playing, the fall onto the stands. One library a model, made once a process.
## No class_name: preload("res://art/orchestra_poses.gd").
extends RefCounted

const VIOLINIST := preload("res://art/violinist_look.gd")
const TRUMPETER := preload("res://art/trumpeter_look.gd")
const PIANIST := preload("res://art/pianist_look.gd")
const RINGS := preload("res://art/sound_rings.gd")
const LIBRARY := &"orchestra"
const RAISE := "raise"
const REST := "rest"
const FALL := "fall"
const PLAY := "play"
const BREATH_CLIP := "res://art/characters/hero/anims/mixamo/idle_breathing.fbx"
const FALL_CLIP := "res://art/characters/hero/anims/mixamo/death_knee.fbx"
## Two bars of the waltz: a trumpeter's breath in and his blowing.
const BLOW_SEC := RINGS.BAR * 2.0
const BREATH_SEC := 3.4
## Where in his playing a violinist, a pianist is posed from (its share).
const POSED_AT := 0.5
## Model -> the bones turned off how he plays (MixamoClip.still): his instrument thrown up.
const RAISED: Dictionary[StringName, Dictionary] = {
	VIOLINIST.MODEL: {
		"Spine": Vector3(-7.0, 0.0, 0.0), "Spine1": Vector3(-7.0, 0.0, 0.0), "Spine2": Vector3(-6.0, 0.0, 0.0),
		"LeftArm": Vector3(-34.0, 0.0, 0.0), "RightArm": Vector3(-78.0, 0.0, 26.0), "RightForeArm": Vector3(-34.0, 0.0, 0.0),
	},
	TRUMPETER.MODEL: {
		"Spine": Vector3(-11.0, 0.0, 0.0), "Spine1": Vector3(-11.0, 0.0, 0.0), "Spine2": Vector3(-9.0, 0.0, 0.0),
		"Head": Vector3(-8.0, 0.0, 0.0),
		"LeftArm": Vector3(24.0, 0.0, -58.0), "RightArm": Vector3(24.0, 0.0, 58.0),
		"LeftForeArm": Vector3(-30.0, 0.0, 0.0), "RightForeArm": Vector3(-30.0, 0.0, 0.0),
	},
	PIANIST.MODEL: {
		"Spine": Vector3(-8.0, 0.0, 0.0), "Spine1": Vector3(-8.0, 0.0, 0.0), "Head": Vector3(-14.0, 0.0, 0.0),
		"LeftArm": Vector3(-74.0, 0.0, -12.0), "RightArm": Vector3(-74.0, 0.0, 12.0),
	},
}
## Broken: his arms and his head hang - as he breathes out and in.
const LOWERED: Array[Dictionary] = [
	{"Spine": Vector3(9.0, 0.0, 0.0), "Spine1": Vector3(9.0, 0.0, 0.0), "Neck": Vector3(16.0, 0.0, 0.0), "Head": Vector3(20.0, 0.0, 0.0)},
	{"Spine": Vector3(7.0, 0.0, 0.0), "Spine1": Vector3(6.0, 0.0, 0.0), "Neck": Vector3(14.0, 0.0, 0.0), "Head": Vector3(18.0, 0.0, 0.0)},
]
## The pianist, seated at his keys: down on them.
const SUNK: Array[Dictionary] = [
	{"Spine": Vector3(20.0, 0.0, 0.0), "Spine1": Vector3(16.0, 0.0, 0.0), "Head": Vector3(26.0, 0.0, 0.0)},
	{"Spine": Vector3(18.0, 0.0, 0.0), "Spine1": Vector3(13.0, 0.0, 0.0), "Head": Vector3(24.0, 0.0, 0.0)},
]
const FALLEN: Dictionary[String, Vector3] = {
	"Spine": Vector3(34.0, 0.0, 0.0), "Spine1": Vector3(24.0, 0.0, 0.0), "Head": Vector3(30.0, 0.0, 14.0),
	"LeftArm": Vector3(-30.0, 0.0, -20.0), "RightArm": Vector3(-24.0, 0.0, 24.0),
}
## A trumpeter's round: breath in, blowing low, breath in, blowing high.
const BLOWING: Array[Dictionary] = [
	{"Spine": Vector3(-7.0, 0.0, 0.0), "Spine1": Vector3(-6.0, 0.0, 0.0), "LeftArm": Vector3(8.0, 0.0, -14.0), "RightArm": Vector3(8.0, 0.0, 14.0)},
	{"Spine": Vector3(9.0, 6.0, 0.0), "Spine1": Vector3(8.0, 4.0, 0.0), "LeftArm": Vector3(-6.0, 0.0, -34.0), "RightArm": Vector3(-6.0, 0.0, 34.0)},
	{"Spine": Vector3(-7.0, 0.0, 0.0), "Spine1": Vector3(-6.0, 0.0, 0.0), "LeftArm": Vector3(8.0, 0.0, -14.0), "RightArm": Vector3(8.0, 0.0, 14.0)},
	{"Spine": Vector3(-2.0, -8.0, 0.0), "Spine1": Vector3(-2.0, -5.0, 0.0), "LeftArm": Vector3(-14.0, 0.0, -46.0), "RightArm": Vector3(-14.0, 0.0, 46.0)},
]

## Model -> its library.
static var _built: Dictionary[StringName, AnimationLibrary] = {}


## The clips given to `look`, in the tree with its model in; false without a model.
static func give(look: Tier4Look) -> bool:
	if not look.has_model() or look.skeleton == null or not look.animation_player.has_animation(look.idle_animation):
		return false
	if not _built.has(look.model_name):
		_built[look.model_name] = _library(look)
	look.animation_player.add_animation_library(LIBRARY, _built[look.model_name])
	return true


static func named(clip: String) -> String:
	return "%s/%s" % [LIBRARY, clip]


static func _library(look: Tier4Look) -> AnimationLibrary:
	var skeleton := look.skeleton
	var player := look.animation_player
	var to_model := ArtModel.to_root(skeleton, look.model)
	var to_skeleton := player.get_node(player.root_node).get_path_to(skeleton)
	var playing := player.get_animation(look.idle_animation)
	var seated := look.model_name == PIANIST.MODEL
	var posed := MixamoClip.pose_at(playing, skeleton, playing.length * POSED_AT)
	var standing := posed
	if not seated:
		var breath := MixamoClip.retarget(load(BREATH_CLIP) as PackedScene, skeleton, to_model, to_skeleton)
		if breath != null:
			standing = MixamoClip.pose_at(breath, skeleton, 0.0)
	var still := func(turns: Dictionary, poses: Dictionary) -> Animation:
		var typed: Dictionary[String, Vector3] = {}
		typed.assign(turns)
		return MixamoClip.still(skeleton, to_model, to_skeleton, typed, poses)
	var loop := func(rows: Array[Dictionary], length: float) -> Animation:
		var stills: Array[Animation] = []
		for row in rows:
			stills.append(still.call(row, standing))
		return MixamoClip.rounds(stills, length)
	var out := AnimationLibrary.new()
	var raised: Animation = still.call(RAISED[look.model_name], posed)
	out.add_animation(RAISE, raised)
	var resting: Animation = loop.call(SUNK if seated else LOWERED, BREATH_SEC)
	out.add_animation(REST, resting)
	if look.model_name == TRUMPETER.MODEL:
		var blowing: Animation = loop.call(BLOWING, BLOW_SEC)
		out.add_animation(PLAY, blowing)
	var fall: Animation = still.call(FALLEN, posed) if seated else MixamoClip.retarget(load(FALL_CLIP) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
	if fall != null:
		out.add_animation(FALL, fall)
	return out
