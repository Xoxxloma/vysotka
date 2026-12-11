## Task 28, §5: the fused (приросший) on his own model (assets/characters/fused:
## fixed_t28.glb - dev2's rig 2eef90a: Cart a root of its own holding the cart,
## its wheels and its tank, Claw on the left forearm; game-developer-3's red map
## 4ba91d2), ~1.7 m with his cart. His cart rigid (§2): the clips move only his
## arms, neck and head (TRACKS - dev1's sheet, its second pass: his hips and spine
## still in every clip, else the torso tears at the rim); the cart stands as he
## was put (§8як.9 since the author's question 41: no rail, he never moves) and
## only his torso turns to the hero, in its socket (Hips, dev2's: the belt over
## the rim turns with it; TURN_MOST either way).
## His clips (CLIPS): the hero's idle_breathing; the blow the creep's
## attack_horizontal mirrored (that one swings the right arm: his claw is on the
## left) - drawn back over the telegraph to WINDUP_SHARE of the way to its blow,
## then through the blow fast; a stun the hero's hurt_small. Switched off after
## the last wave or dead, his torso slumps forward on the cart (SLUMP; the corpse
## sinks as anyone's). Behaviour and numbers Fused's, as they were.
class_name FusedLook
extends CharacterVisual

enum Mode { MOVE, RAISE, STRIKE, STUN, LIMP }

const LIBRARY := &"fused"
const CLIP_DIR := "res://art/characters/%s/anims/mixamo/%s.fbx"
const IDLE_CLIP := "idle_breathing"
const CLAW_CLIP := "attack_horizontal"
const HURT_CLIP := "hurt_small"
const CLIPS: Dictionary[String, String] = {
	IDLE_CLIP: "hero",
	CLAW_CLIP: "creep_blades",
	HURT_CLIP: "hero",
}
## The bones his clips move (a part of a bone's name): arms, neck, head.
const TRACKS: Array[String] = ["Shoulder", "Arm", "Hand", "Neck", "Head"]
## The claw's hand (the mirrored clip's).
const CLAW_HAND := "LeftHand"
## The windup over the telegraph: this share of the way to the blow (as the creep's).
const WINDUP_SHARE := 0.85
## Through the blow: its seconds, past the blow this much of the clip, held.
const STRIKE_SEC := 0.25
const BLOW_AFTER := 0.2
const STRIKE_HOLD := 0.15
const STUN_SEC := 0.45
const HURT_BY := 0.6
## His torso's turn to the hero off his cart's front, at most (radians), and how
## fast it follows (radians a second).
const TURN_MOST := deg_to_rad(135.0)
const TURN_SPEED := 6.0
## Switched off or dead: his chest, neck and head bowed forward (radians) over
## SLUMP_SEC.
const SLUMP: Dictionary[String, float] = {"Spine2": 0.3, "Neck": 0.35, "Head": 0.3}
const SLUMP_SEC := 0.6

var mode: Mode = Mode.MOVE
## The claw clip's blow (seconds), found on his skeleton.
var claw_blow: float = -1.0
## His cart's yaw in the world (fixed once: along its rail, or as he stood).
var cart_yaw: float = INF
var torso: Torso
var _strike_left: float = 0.0
var _strikes_seen: int = 0


## Turns his torso in its socket (Hips) to the hero and bows it when he is off -
## after the clips (a modifier: his hips and spine are no clip's).
class Torso extends SkeletonModifier3D:
	var hips: int = -1
	## The turn off the cart's front (radians, about the world's up) and the bow (0..1).
	var turn: float = 0.0
	var slump: float = 0.0
	## The bowed bones and their bows (radians, about the skeleton's left axis).
	var bows: Dictionary[int, float] = {}
	var left: Vector3 = Vector3.RIGHT

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or hips < 0:
			return
		var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
		var turned := Quaternion(up, turn)
		if absf(turn) > 0.0001:
			var pose := skeleton.get_bone_global_pose(hips)
			skeleton.set_bone_global_pose(hips, Transform3D(Basis(turned) * pose.basis, pose.origin))
		if slump > 0.0001:
			# His left as his torso is turned: the bow is forward of where he faces.
			var axis := (turned * left).normalized()
			for bone: int in bows:
				var pose := skeleton.get_bone_global_pose(bone)
				skeleton.set_bone_global_pose(bone, Transform3D(Basis(Quaternion(axis, bows[bone] * slump)) * pose.basis, pose.origin))


## Polish backlog 29 (task 46; as InspectorLook's 53bb7acd): Its clips (model's scene|clip -> Animation) and the claw's blow (clip -> seconds) made once a model
## a process - every spawn retargeted them from the FBX again (its frame's cost).
static var _kept_clips: Dictionary = {}
static var _kept_blows: Dictionary = {}


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	var library := AnimationLibrary.new()
	for clip_name: String in CLIPS:
		var key := "%s|%s" % [scene.scene_file_path, clip_name]
		var clip: Animation = _kept_clips.get(key)
		if clip == null:
			var path := CLIP_DIR % [CLIPS[clip_name], clip_name]
			if not ResourceLoader.exists(path):
				push_warning("art: the fused's clip %s is missing" % path)
				continue
			clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton)
			if clip == null:
				continue
			if clip_name == CLAW_CLIP:
				clip = MixamoClip.mirrored(clip, skeleton)
			only_tracks(clip, TRACKS)
			clip.loop_mode = Animation.LOOP_LINEAR if clip_name == IDLE_CLIP else Animation.LOOP_NONE
			_kept_clips[key] = clip
		library.add_animation(clip_name, clip)
	animation_player.add_animation_library(LIBRARY, library)
	if library.has_animation(IDLE_CLIP):
		idle_animation = _named(IDLE_CLIP)
		walk_animation = idle_animation
		run_animation = idle_animation
		# The corpse plays its stand's last moment and sinks (his torso bowed by Torso).
		death_animation = idle_animation
		death_from = maxf(library.get_animation(IDLE_CLIP).length - SLUMP_SEC - 0.2, 0.0)
	if library.has_animation(CLAW_CLIP):
		var claw := library.get_animation(CLAW_CLIP)
		if not _kept_blows.has(claw):
			_kept_blows[claw] = MixamoClip.impact_of_hands(claw, skeleton, [CLAW_HAND] as Array[String])
		claw_blow = _kept_blows[claw]
	torso = Torso.new()
	torso.name = "Torso"
	torso.hips = skeleton.find_bone(MixamoClip.HIPS)
	torso.left = MixamoClip.frame_of(skeleton).x
	for bone_name: String in SLUMP:
		var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name)
		if bone >= 0:
			torso.bows[bone] = SLUMP[bone_name]
	skeleton.add_child(torso)
	_apply_movement(true)


## Only the tracks of the bones whose names hold one of `parts` (his hips, spine
## and legs never moved by a clip: the cart rigid).
static func only_tracks(clip: Animation, parts: Array[String]) -> void:
	for track in range(clip.get_track_count() - 1, -1, -1):
		var bone := String(clip.track_get_path(track).get_concatenated_subnames())
		if not parts.any(func(part: String) -> bool: return bone.contains(part)):
			clip.remove_track(track)


## His cart sits on its wheels as the file has it (no feet to stand on).
func _grounds() -> bool:
	return false


func _named(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


func _drive(delta: float) -> void:
	var fused := host as Fused
	if fused != null and has_model():
		_hold_cart(fused, delta)
		if _strike_left > 0.0:
			_strike_left -= delta
		var next := _mode_of(fused)
		if next != mode:
			mode = next
			_enter(fused)
	super._drive(delta)


## His cart as he was put (§8як.9: no rail - he never moves), fixed once; his
## torso turned the rest of the way to where the body faces (Enemy.face: the hero).
func _hold_cart(_fused: Fused, delta: float) -> void:
	var visual := get_parent() as Node3D
	if visual == null:
		return
	if cart_yaw == INF:
		cart_yaw = visual.global_rotation.y
	rotation.y = angle_difference(visual.global_rotation.y, cart_yaw)
	if torso != null:
		var wanted := 0.0 if mode == Mode.LIMP else clampf(angle_difference(cart_yaw, visual.global_rotation.y), -TURN_MOST, TURN_MOST)
		torso.turn = move_toward(torso.turn, wanted, TURN_SPEED * delta)


func _mode_of(fused: Fused) -> Mode:
	if not fused.powered:
		return Mode.LIMP
	if fused.is_stunned():
		return Mode.STUN
	if fused.is_winding_up():
		return Mode.RAISE
	# The windup over and struck (not broken off): the claw through its blow.
	if mode == Mode.RAISE and fused.strikes > _strikes_seen:
		return Mode.STRIKE
	if mode == Mode.STRIKE and _strike_left > 0.0:
		return Mode.STRIKE
	return Mode.MOVE


func _enter(fused: Fused) -> void:
	var claw := _named(CLAW_CLIP)
	var hurt := _named(HURT_CLIP)
	_strikes_seen = fused.strikes
	match mode:
		Mode.RAISE:
			if claw_blow > 0.0:
				play_action(claw, maxf(fused.windup_left(), 0.05), 0.0, claw_blow * WINDUP_SHARE, INF)
		Mode.STRIKE:
			_strike_left = STRIKE_SEC + STRIKE_HOLD
			if claw_blow > 0.0:
				var end := minf(claw_blow + BLOW_AFTER, animation_player.get_animation(claw).length)
				play_action(claw, STRIKE_SEC, claw_blow * WINDUP_SHARE, end, STRIKE_HOLD)
		Mode.STUN:
			play_action(hurt, STUN_SEC, 0.0, _hurt_by(), INF)
		Mode.LIMP:
			end_action()
			_slump()
		_:
			end_action()


## His torso bowed forward over SLUMP_SEC (switched off, or dead: the corpse keeps it).
func _slump() -> void:
	if torso == null or torso.slump > 0.0:
		return
	var bow := torso.create_tween()
	bow.tween_property(torso, ^"slump", 1.0, SLUMP_SEC)


func _on_died(hit: HitInfo) -> void:
	_slump()
	super._on_died(hit)


func _hurt_by() -> float:
	var clip_name := _named(HURT_CLIP)
	if not animation_player.has_animation(clip_name):
		return 0.0
	return animation_player.get_animation(clip_name).length * HURT_BY
