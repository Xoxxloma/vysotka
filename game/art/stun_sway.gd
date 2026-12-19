## Task 81.5 (the author, 19 Dec 2026: «оглушен и сбитый крип это ж разные вещи»): a
## stunned enemy stands and sways - Mixamo's dizzy_idle (the loader's, its head swimming,
## arms down, a step now and then) looped all its stun - while one knocked down falls as
## ever: thrown, held, struck by a thrown body, slammed into a wall, knocked away (a
## push of KNOCK_PUSH m/s or more) within KNOCK_WINDOW before its stun began.
## Knocked down and still stunned after DOWN_SEC on the floor: it rises (a RISE_SEC
## blend) and sways the rest. A stun on one already swaying keeps it swaying.
##
## A look keeps one (`STUN_SWAY.new(self)`): tick() at the start of its _drive, begin()
## as its STUN mode comes - false: play its own fall as before. The dizzy idle stands in
## for its idle while it sways (CharacterVisual.idle_animation), its own back after.
## One clip a model, put on its skeleton once a process - on its first frame (a room's
## warm-up build pays it, not a fight's first stun). No clip (no file, no Mixamo
## skeleton): begin() false, the look as before. No class_name: preload it.
extends RefCounted

const CLIP_PATH := "res://art/characters/loader/anims/mixamo/dizzy_idle.fbx"
const LIBRARY := "stun_sway"
const CLIP := "dizzy"
const NAME := LIBRARY + "/" + CLIP
## A push this fast (m/s) or a throw's, a wall's blow this recent (s): knocked down.
const KNOCK_PUSH := 4.0
const KNOCK_WINDOW := 0.2
## Knocked down: on the floor this long (s), then it rises over RISE_SEC if still stunned.
const DOWN_SEC := 0.9
const RISE_SEC := 0.45

## model's key -> its clip (null: none fits).
static var _clips: Dictionary = {}

var look: CharacterVisual
## Its dizzy clip's name on the look's player ("" none).
var clip: String = ""
var swaying: bool = false
## False: only a clip the look made itself (`clip` set by it) - Tier3Look's, its hands
## holding its things.
var generic: bool = true
var _idle_was: String = ""
var _down_left: float = -1.0
var _clock: float = 0.0
var _rough_at: float = -INF
var _connected: bool = false
var _tried: bool = false


func _init(owner: CharacterVisual) -> void:
	look = owner


## The look's model has its clip (made once a model); false without.
func ready_clip() -> bool:
	if not clip.is_empty():
		return true
	if not generic or look == null or not look.has_model() or look.skeleton == null or look.animation_player == null:
		return false
	var key := "%s|%s|%d" % [look.get_script().resource_path, look.model.scene_file_path, look.skeleton.get_bone_count()]
	if not _clips.has(key):
		_clips[key] = _made()
	var made: Animation = _clips[key]
	if made == null:
		return false
	var player := look.animation_player
	var library: AnimationLibrary
	if player.has_animation_library(LIBRARY):
		library = player.get_animation_library(LIBRARY)
	else:
		library = AnimationLibrary.new()
		player.add_animation_library(LIBRARY, library)
	if not library.has_animation(CLIP):
		library.add_animation(CLIP, made)
	clip = NAME
	return true


func _made() -> Animation:
	if not ResourceLoader.exists(CLIP_PATH) or look.skeleton.find_bone(MixamoClip.HIPS) < 0:
		return null
	var player := look.animation_player
	var to_skeleton := player.get_node(player.root_node).get_path_to(look.skeleton)
	var made := MixamoClip.retarget(load(CLIP_PATH) as PackedScene, look.skeleton, ArtModel.to_root(look.skeleton, look.model), to_skeleton, MixamoClip.HIPS_HEIGHT)
	if made == null:
		return null
	made.loop_mode = Animation.LOOP_LINEAR
	ArtModel.pin_hips(made, look.skeleton, look.model, ArtModel.Pin.DRIFT)
	return made


## Every frame, first in the look's _drive.
func tick(delta: float) -> void:
	_clock += delta
	var enemy := look.host as Enemy if look != null else null
	if enemy == null:
		return
	_listen(enemy)
	if not _tried:
		_tried = true
		ready_clip()
	if enemy.is_thrown() or enemy.is_held() or enemy.knockback_velocity().length() >= KNOCK_PUSH:
		_rough_at = _clock
	if not enemy.is_stunned():
		_down_left = -1.0
		_stop()
		return
	if _down_left > 0.0:
		_down_left -= delta
		if _down_left <= 0.0:
			look.blend_next(RISE_SEC)
			_sway()


## Its stun has come: true - it sways (the look plays nothing); false - knocked down
## (or no clip): the look plays its fall as before.
func begin() -> bool:
	if not ready_clip():
		return false
	if _clock - _rough_at <= KNOCK_WINDOW:
		_down_left = DOWN_SEC
		swaying = false
		return false
	_sway()
	return true


## True while it lies knocked down, waiting to rise (tests).
func is_down() -> bool:
	return _down_left > 0.0


func _sway() -> void:
	_down_left = -1.0
	if not swaying:
		_idle_was = look.idle_animation
		swaying = true
	look.idle_animation = clip
	look.end_action()
	look.call(&"_apply_movement", true)


func _stop() -> void:
	if not swaying:
		return
	swaying = false
	look.idle_animation = _idle_was


## A throw's hit (its landing, a thrown body) or a hard push's marks it knocked down; a
## wall's blow comes flying (its push seen by tick() the frames before).
func _listen(enemy: Enemy) -> void:
	if _connected or enemy.health == null:
		return
	_connected = true
	enemy.health.damaged.connect(_on_damaged)


func _on_damaged(hit: HitInfo) -> void:
	if hit != null and (hit.kind == HitInfo.KIND_THROW or hit.knockback >= KNOCK_PUSH):
		_rough_at = _clock
