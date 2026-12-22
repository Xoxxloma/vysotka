## The welder on its own model (assets/characters/welder; tanks light steel with red caps, §8як.14), Mixamo
## clips on its skeleton (MixamoClip). Its torch burns a cold white-blue (§8як.14: the welding arc's own
## exception, far from the hero's teal), brighter while it welds; the beam starts at the nozzle on screen.
class_name WelderLook
extends CharacterVisual

enum Mode { MOVE, AIM, STAND, STUN }

const LIBRARY := &"welder"
const RUN_PATH := "res://art/characters/creep_blades/anims/mixamo/run_fast.fbx"
const RUN_CLIP := "run_fast"
## (Its run's own pace: MixamoClip.planted_pace on this model.)
const AIM_PATH := "res://art/characters/welder/anims/mixamo/rifle_aiming_idle.fbx"
const AIM_CLIP := "rifle_aiming_idle"
const HERO_DIR := "res://art/characters/hero/anims/mixamo/%s.fbx"
const IDLE_CLIP := "idle_breathing"
const HURT_CLIP := "hurt_small"
const DEATH_CLIP := "death_flyback"
## The aim reached this fast, then held.
const AIM_SEC := 0.25
const HURT_SEC := 0.3
const HURT_BY := 0.6
## The torch: its node in the model, its flame and light.
const TORCH_TIP := "TorchTip"
const FLAME_COLOR := Color(0.78, 0.88, 1.0)
## welder/torch_light (F1) its brightness's multiplier: its pool on the floor seen even from behind; a cold
## light on a cold floor shows little, so the flame is bigger to read as a spark; no pool decal under it: a
## light spot under a figure is the hero's teal one's place.
const FLAME_RADIUS := 0.07
const LIGHT_IDLE := 2.7
const LIGHT_BEAM := 5.0
const LIGHT_RANGE := 2.6
const LIGHT_KEY := &"welder/torch_light"

var mode: Mode = Mode.MOVE
## A stun that did not knock it down - it stands and sways (art/stun_sway.gd).
const STUN_SWAY := preload("res://art/stun_sway.gd")
var sway: STUN_SWAY = STUN_SWAY.new(self)
var torch: Node3D
var torch_light: OmniLight3D

static var _made: Dictionary = {}


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	var library := AnimationLibrary.new()
	for clip_name: String in [RUN_CLIP, AIM_CLIP, IDLE_CLIP, HURT_CLIP, DEATH_CLIP]:
		var clip := _clip(clip_name)
		if clip != null:
			library.add_animation(clip_name, clip)
	animation_player.add_animation_library(LIBRARY, library)
	if library.has_animation(RUN_CLIP):
		walk_animation = library_clip(RUN_CLIP)
		run_animation = library_clip(RUN_CLIP)
		natural_walk_speed = _pace_of(RUN_CLIP) * model_scale
		natural_run_speed = natural_walk_speed
	if library.has_animation(IDLE_CLIP):
		idle_animation = library_clip(IDLE_CLIP)
	if library.has_animation(DEATH_CLIP):
		death_animation = library_clip(DEATH_CLIP)
		# From its fall to lying in t2/death_sec (the tier 1 creep's).
		fit_death(DEATH_CLIP)
	_light_torch()
	_apply_movement(true)


## The clip `clip_name` by its full name in the look's library (as the player knows it).
func library_clip(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


func _clip(clip_name: String) -> Animation:
	if _made.has(clip_name):
		return _made[clip_name]
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	var path := RUN_PATH if clip_name == RUN_CLIP else (AIM_PATH if clip_name == AIM_CLIP else HERO_DIR % clip_name)
	var clip: Animation = null
	if ResourceLoader.exists(path):
		var hips := MixamoClip.HIPS_HEIGHT if clip_name == DEATH_CLIP else MixamoClip.HIPS_NONE
		clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton, hips)
	if clip == null:
		push_warning("art: the welder's clip %s is missing" % path)
	else:
		var looping := clip_name == RUN_CLIP or clip_name == IDLE_CLIP or clip_name == AIM_CLIP
		clip.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
		ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
	_made[clip_name] = clip
	return clip


## `clip_name`'s own pace (model units a second), measured once for them all.
func _pace_of(clip_name: String) -> float:
	var key := "pace|" + clip_name
	if not _made.has(key):
		var clip := animation_player.get_animation(library_clip(clip_name))
		_made[key] = MixamoClip.planted_pace(clip, skeleton, ArtModel.to_root(skeleton, model))
	return float(_made[key])


## The flame at the nozzle and its light (on the floor and the things, not the figures: a plain lamp's cull).
func _light_torch() -> void:
	torch = model.find_child(TORCH_TIP, true, false) as Node3D
	if torch == null:
		return
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var ball := SphereMesh.new()
	ball.radius = FLAME_RADIUS / maxf(model_scale, 0.001)
	ball.height = ball.radius * 2.0
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = FLAME_COLOR
	ball.material = hot
	flame.mesh = ball
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torch.add_child(flame)
	torch_light = OmniLight3D.new()
	torch_light.name = "TorchLight"
	torch_light.light_color = FLAME_COLOR
	torch_light.light_energy = LIGHT_IDLE * Tuning.f(LIGHT_KEY, 1.0)
	torch_light.omni_range = LIGHT_RANGE
	torch_light.shadow_enabled = false
	torch_light.light_cull_mask = RoomLook.PLAIN_LAMP_CULL
	torch.add_child(torch_light)


## Where the torch's nozzle is now (INF without the model's torch).
func torch_tip() -> Vector3:
	return torch.global_position if torch != null and torch.is_inside_tree() else Vector3.INF


func _drive(delta: float) -> void:
	sway.tick(delta)
	var welder := host as Welder
	if welder != null and has_model():
		var next := _mode_of(welder)
		if next != mode:
			mode = next
			_enter()
		if torch_light != null:
			var bright := Tuning.f(LIGHT_KEY, 1.0)
			torch_light.light_energy = (LIGHT_BEAM if welder.is_beaming() else LIGHT_IDLE) * bright
	super._drive(delta)


func _mode_of(welder: Welder) -> Mode:
	if welder.is_stunned():
		return Mode.STUN
	if welder.is_warning() or welder.is_beaming():
		return Mode.AIM
	if welder.stand_left() > 0.0:
		return Mode.STAND
	return Mode.MOVE


func _enter() -> void:
	match mode:
		Mode.AIM:
			play_action(library_clip(AIM_CLIP), AIM_SEC, 0.0, AIM_SEC, INF)
		Mode.STUN:
			if not sway.begin():
				play_action(library_clip(HURT_CLIP), HURT_SEC, 0.0, _length(HURT_CLIP) * HURT_BY, INF)
		Mode.STAND:
			play_action(library_clip(HURT_CLIP), HURT_SEC, 0.0, _length(HURT_CLIP) * HURT_BY, INF)
		_:
			end_action()


func _length(clip_name: String) -> float:
	var full := library_clip(clip_name)
	return animation_player.get_animation(full).length if animation_player.has_animation(full) else 0.0
