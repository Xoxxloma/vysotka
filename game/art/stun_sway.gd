## A stunned enemy sways (Mixamo's dizzy_idle looped over its stun); one knocked down (a flung body, a wall, a push of
## KNOCK_PUSH within KNOCK_WINDOW before the stun, a stun that fells: Enemy.felled) falls, lies DOWN_SEC at most, rises
## and sways the rest. It rises in time to stand by the stun's end, however short: its next clip played into a rise not
## over throws it back on the floor for a frame - a new clip has no weight its first frame, the sway's share blends off
## fast, the lying pose under them blends off slowly and is all that is left.
## No class_name: a look keeps one (`STUN_SWAY.new(self)`) and calls tick() first in its _drive.
extends RefCounted

const CLIP_PATH := "res://art/characters/loader/anims/mixamo/dizzy_idle.fbx"
const LIBRARY := "stun_sway"
const CLIP := "dizzy"
const NAME := LIBRARY + "/" + CLIP
## A push this fast (m/s) or a throw's, a wall's blow this recent (s): knocked down.
const KNOCK_PUSH := 4.0
const KNOCK_WINDOW := 0.2
## Knocked down: on the floor this long at most (s), then it rises over RISE_SEC; on its feet STAND_SEC before the
## stun's end.
const DOWN_SEC := 0.9
const RISE_SEC := 0.45
const STAND_SEC := 0.05
## A short stun: down this long at least, up no faster than this; one too short for both is taken on its feet, swaying.
const DOWN_MIN_SEC := 0.15
const RISE_MIN_SEC := 0.25

## model's key -> its clip (null: none fits), put on its skeleton once a process on its first frame (a room's
## warm-up build pays it).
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
## Knocked down by a stun too short to fall and rise: it sways, and falls should that stun grow (falls_now).
var _too_short: bool = false
var _clock: float = 0.0
var _rough_at: float = -INF
var _connected: bool = false
var _tried: bool = false


func _init(owner: CharacterVisual) -> void:
	look = owner
	if owner != null:
		owner.warm_clips.append(func() -> String: return clip if ready_clip() else "")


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
	if enemy.knockback_velocity().length() >= KNOCK_PUSH:
		_rough_at = _clock
	if not enemy.is_stunned():
		_down_left = -1.0
		_stop()
		return
	if _down_left > 0.0:
		_down_left -= delta
		var rise := _stun_left(enemy) - STAND_SEC
		if _down_left <= 0.0 or (rise <= RISE_SEC and _down_left <= DOWN_SEC - DOWN_MIN_SEC):
			look.blend_next(clampf(rise, RISE_MIN_SEC, RISE_SEC))
			_sway()


## Its stun has come (the look's STUN mode): true - it sways, the dizzy idle standing in for its idle
## (CharacterVisual.idle_animation), and a stun on one already swaying keeps it; false - knocked down for long enough
## to fall and rise (or no clip): the look plays its own fall.
func begin() -> bool:
	if not ready_clip():
		return false
	var enemy := look.host as Enemy
	var knocked := _clock - _rough_at <= KNOCK_WINDOW or (enemy != null and enemy.felled)
	_too_short = knocked and not _long_enough(enemy)
	if knocked and not _too_short:
		_down_left = DOWN_SEC
		_stand_back()
		return false
	_sway()
	return true


## Knocked down by a stun too short for it, its stun has grown long enough (a strong strike cut its windup and flung it
## into a wall): its look enters its STUN mode anew.
func falls_now() -> bool:
	var enemy := look.host as Enemy
	return _too_short and enemy != null and enemy.is_stunned() and _long_enough(enemy)


func _long_enough(enemy: Enemy) -> bool:
	return _stun_left(enemy) >= DOWN_MIN_SEC + RISE_MIN_SEC + STAND_SEC


## True while it lies knocked down, waiting to rise (tests).
func is_down() -> bool:
	return _down_left > 0.0


## Its stun left in the look's own time: its clips run at its own slow, the stun does not.
func _stun_left(enemy: Enemy) -> float:
	return enemy.stun_left * WorldTime.own_of(enemy)


func _sway() -> void:
	_down_left = -1.0
	if not swaying:
		_idle_was = look.idle_animation
		swaying = true
	look.idle_animation = clip
	look.stands = true
	look.end_action()
	look.replay_movement()


func _stop() -> void:
	if not swaying:
		return
	_stand_back()
	# Its stand's clip anew: one that stands where it was would sway on till its next step.
	look.replay_movement()


## Its own idle and its own step again.
func _stand_back() -> void:
	if not swaying:
		return
	swaying = false
	look.stands = false
	look.idle_animation = _idle_was


## A flung body's hit (KIND_THROW, «Чапаев») or a hard push's marks it knocked down; a
## wall's blow comes flying (its push seen by tick() the frames before).
func _listen(enemy: Enemy) -> void:
	if _connected or enemy.health == null:
		return
	_connected = true
	enemy.health.damaged.connect(_on_damaged)


func _on_damaged(hit: HitInfo) -> void:
	if hit != null and (hit.kind == HitInfo.KIND_THROW or hit.knockback >= KNOCK_PUSH):
		_rough_at = _clock
