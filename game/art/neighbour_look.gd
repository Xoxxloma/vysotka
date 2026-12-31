## A resident of an event room on his own Meshy model in his own colours (no red, teal or outline), standing on a
## borrowed Mixamo clip (STANDS, now and then GESTURES); his paint lifted and warmed so he reads «не враг».
## No class_name: preload("res://art/neighbour_look.gd").
extends CharacterVisual

const LIBRARY := &"neighbour"
## His paint's lift (the toon's albedo times it): lighter than the enemies' tone,
## warm (Meshy's pictures came out near grey - saturation ~0.13 - where the
## concepts are brown, beige and olive; the tambour's light is cold).
const LIFT := Color(1.3, 1.18, 1.02)
## Under LIFT and the warm toon the foreman's steel implant came out the ivory of his skin, his
## overalls orange - one warm doll. His own lift (OWN_LIFTS: still over the enemies' tone, barely
## warm) and toon over AllyLook.WARM_TOON's (OWN_TOONS): the implant reads light steel, the
## overalls dark brown, more of his picture's shading kept.
## The two of the upper tiers wear grey: under the warm lift her cardigan and his suit came out brown (still barely warm:
## rules §8ш.7).
const OWN_LIFTS: Dictionary[String, Color] = {
	"foreman": Color(1.24, 1.2, 1.14), "chip_keeper": Color(1.07, 1.05, 1.03), "deputy": Color(1.02, 1.0, 0.97),
	"window_seven": Color(1.05, 1.02, 0.98), "overtime_sleeper": Color(1.02, 1.0, 0.97), "delivery_man": Color(1.05, 1.02, 0.98),
	"lightman": Color(1.16, 1.13, 1.09), "prompter": Color(1.05, 1.02, 0.98), "tuner": Color(1.05, 1.02, 0.98),
	"fifth_left": Color(1.06, 1.02, 0.98), "guest": Color(1.12, 1.09, 1.05),
}
const GREY_CLOTH: Dictionary[StringName, Variant] = {
	&"grey_tint": Color(1.0, 1.0, 1.0), &"key_color": Color(0.97, 0.97, 0.97), &"flatten": 0.25, &"band_mid": 0.5, &"band_soft": 0.07, &"ink_lines": 0.4,
}
const OWN_TOONS: Dictionary[String, Dictionary] = {
	"foreman": {&"grey_tint": Color(1.0, 1.0, 1.0), &"key_color": Color(0.96, 0.96, 0.96), &"flatten": 0.35},
	"chip_keeper": GREY_CLOTH, "deputy": GREY_CLOTH,
	"window_seven": GREY_CLOTH, "overtime_sleeper": GREY_CLOTH, "delivery_man": GREY_CLOTH,
	"lightman": GREY_CLOTH, "prompter": GREY_CLOTH, "tuner": GREY_CLOTH, "fifth_left": GREY_CLOTH, "guest": GREY_CLOTH,
}
## The cat's (its grey tabby fur pale under the people's lift).
const CAT_LIFT := Color(1.0, 0.95, 0.9)
const DEFAULT_CLIP := "idle_breathing"
## Our library's clips a neighbour stands on.
const CLIP_PATHS: Dictionary[String, String] = {
	"idle_breathing": "res://art/characters/hero/anims/mixamo/idle_breathing.fbx",
	"idle_weight_shift": "res://art/characters/hero/anims/mixamo/idle_weight_shift.fbx",
	"idle_look_around": "res://art/characters/hero/anims/mixamo/idle_look_around.fbx",
	"idle_warden": "res://art/characters/boss_triple/anims/mixamo/idle_warden.fbx",
	"talk_general": "res://art/characters/engineer/anims/mixamo/talk_general.fbx",
	"wiping_sweat": "res://art/characters/engineer/anims/mixamo/wiping_sweat.fbx",
	"hands_thighs": "res://art/characters/doctor/anims/mixamo/hands_thighs.fbx",
	"typing": "res://art/characters/teacher/anims/mixamo/typing.fbx",
	"jog_forward": "res://art/characters/hero/anims/mixamo/jog_forward.fbx",
	"sitting_breathing": "res://art/characters/meat_proxy/anims/mixamo/sitting_breathing.fbx",
}
## Clips played with the other hand (MixamoClip.mirrored): their source clips.
## wiping_sweat wipes with the right; those whose right hand holds a thing, the left.
const MIRRORS: Dictionary[String, String] = {
	"wiping_sweat_left": "wiping_sweat",
}
## Who runs on a treadmill: its belt's pace (metres a second), his clip made for it.
const PACES: Dictionary[String, float] = {"delivery_man": RUNNING_BELT.PACE}
## Seated clips: their hips' way all theirs (down onto the seat).
const SEATED: Array[String] = ["hands_thighs", "typing", "sitting_breathing"]
## A stand keeps its clip's hips' way (HIPS_ALL: his soles stay within 1 cm; with the turns
## alone his legs swung round still hips and he floated). A calm stand (CALM) moves at this share
## of its clip round the clip's middle pose; a model's own share by "model|clip" (the old man's
## look round slid his sole on his proportions).
const CALM: Dictionary[String, float] = {"idle_breathing": 0.3, "idle_weight_shift": 0.7, "queue_oldman|idle_look_around": 0.6}
## Looks of their own: the fixer off shift (OffShiftLook: seated, his pack off), the radio ham
## (RadioHamLook: seated at his room's table, his set on it).
const OFF_SHIFT_LOOK := "res://art/off_shift_look.gd"
const LOOKS: Dictionary[String, String] = {
	"fixer": OFF_SHIFT_LOOK,
	"radio_ham": "res://art/radio_ham_look.gd",
}
## The neighbours' models and their heights (their notes: Meshy's rig's), metres.
const HEIGHTS: Dictionary[String, float] = {
	"moonshiner": 1.72, "queue_woman": 1.62, "queue_man": 1.78, "queue_oldman": 1.7,
	"snitch": 1.8, "radio_ham": 1.75, "granny": 1.55, "foreman": 1.9,
	"storekeeper": 1.75, "lecturer": 1.78, "fixer": 1.8,
	"chip_keeper": 1.62, "deputy": 1.8,
	"window_seven": 1.65, "overtime_sleeper": 1.78, "delivery_man": 1.85,
	"lightman": 1.78, "prompter": 1.62, "tuner": 1.84, "fifth_left": 1.72, "guest": 1.8,
}
## His body among his model's meshes (Meshy's name): his height is its height, whatever his implants reach over it.
const BODY := "Mesh_0"
## How high the talk's hint stands over those whose implants reach over their heads, metres (the rest:
## Resident.HINT_HEIGHT); the name goes over it.
const HINT_HEIGHTS: Dictionary[String, float] = {
	"chip_keeper": 2.5, "deputy": 2.4, "window_seven": 2.9, "overtime_sleeper": 2.4, "delivery_man": 2.4,
	"tuner": 2.45, "fifth_left": 2.45, "guest": 3.6,
}
## A neighbour's own standing clip (DEFAULT_CLIP for the rest), each from his own point of it
## (the queue never in step).
const STANDS: Dictionary[String, String] = {
	# At his table, seated at work (RadioHamLook; kneeling on working_device his knee hung over
	# the floor).
	"radio_ham": "typing",
	# Her arms folded before her, the cat on them (held: STILLS).
	"granny": "idle_warden",
	"fixer": "hands_thighs",
	"queue_woman": "idle_weight_shift",
	"queue_oldman": "idle_look_around",
	"snitch": "idle_look_around",
	"foreman": "idle_weight_shift",
	"storekeeper": "idle_warden",
	"lecturer": "talk_general",
	# On his treadmill.
	"delivery_man": "jog_forward",
	# In their rooms' own seats (Resident.SEAT_META).
	"fifth_left": "sitting_breathing",
	"guest": "sitting_breathing",
}
## His gestures, one now and then (GESTURE_SEC apart at random), blended in and out over
## GESTURE_BLEND; the arm holding his thing kept still through it.
const GESTURES: Dictionary[String, Array] = {
	"moonshiner": ["wiping_sweat_left", "idle_look_around"],
	"queue_woman": ["idle_look_around"],
	"queue_man": ["idle_look_around", "wiping_sweat_left"],
	"queue_oldman": ["wiping_sweat"],
	"snitch": ["wiping_sweat"],
	# His right hand free, the right one wipes.
	"foreman": ["wiping_sweat"],
	"storekeeper": ["idle_look_around", "wiping_sweat"],
	"lecturer": ["wiping_sweat"],
}
const GESTURE_SEC := Vector2(6.0, 11.0)
const GESTURE_BLEND := 0.4
## A gesture's bones held as his stand has them (from the waist down).
const LEGS: Array[String] = ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
const BACK_BONES: Array[String] = ["Spine", "Spine1", "Spine2"]
## A stand made all from its clip but the arm that holds his thing: kept as in
## this clip's first frame (idle_look_around swings his arms ~45-80 degrees - the
## old man's milk can would swing with it).
const HELD_ARM_CLIP := "idle_breathing"
## A stand held still at this share of its clip (a pose, not a gesture).
const STILLS: Dictionary[String, float] = {
	"granny": 0.3,
}

## What each holds (HeldThings' kinds) - [kind, hand]: "Left", "Right" or "Both" (between his
## hands). Big things only; the rest stand with their hands empty.
const HOLDS: Dictionary[String, Array] = {
	"moonshiner": [[&"jug", "Right"]],
	"queue_woman": [[&"string_bag", "Left"]],
	"queue_man": [[&"case", "Right"]],
	"queue_oldman": [[&"can", "Left"]],
	"granny": [[&"cat", "Both"]],
}
## A held thing's grip this far below the wrist (the palm), metres.
const PALM := 0.07
## A thing hung by its handle from his fist (FistGrip: Meshy's rigs have no fingers, the model
## is closed into a fist by tools/models/rig/fist.py, its <Side>Grip bone) - upright, its handle
## along the fist's hole (a case along his leg), its top this far over the hole.
const HANG_IN_FIST: Dictionary[StringName, float] = {&"case": 0.01, &"string_bag": 0.01}
## Its hand turned about its length at most this (radians) to lay the hole along his front.
const HANG_TURN := 1.0
const FIST_GRIP := preload("res://art/fist_grip.gd")
## The cat between her palms (each this share of the way from her wrist to her middle finger's
## end), its seat CAT_BELOW under the lower palm, CAT_AHEAD before their middle (off her belly).
const CAT_PALM := 0.45
const CAT_BELOW := 0.03
const CAT_AHEAD := 0.04
const HELD_THINGS := preload("res://art/held_things.gd")
const GRANNY_CAT := preload("res://art/granny_cat.gd")
const CHIP_FAULT := preload("res://art/chip_fault.gd")
const IMPLANTS := preload("res://art/implants.gd")
const RAISED_HAND := preload("res://art/raised_hand.gd")
const BONE_LEAN := preload("res://art/bone_lean.gd")
const AIR_TYPING := preload("res://art/air_typing.gd")
const RUNNING_BELT := preload("res://art/running_belt.gd")
const BELT_FEET := preload("res://art/belt_feet.gd")
const HEAD_TO_HERO := preload("res://art/head_to_hero.gd")
const TURNING_PARTS := preload("res://art/turning_parts.gd")
const POINTE_FEET := preload("res://art/pointe_feet.gd")
const SLOW_APPLAUSE := preload("res://art/slow_applause.gd")
const FIGURE_LIGHT := preload("res://art/figure_light.gd")
## Those without ChipFault's patch at the temple (§8ш.2): their implant is the fault itself, or stands where it blinks.
const NO_CHIP_PATCH: Array[String] = [
	"chip_keeper", "deputy", "window_seven", "overtime_sleeper", "delivery_man", "lightman", "prompter", "tuner", "fifth_left", "guest",
]
## Those with a light of their own (FigureLight's rig), a row a model; the rest stand in their room's lamp.
const LIGHTS: Dictionary[String, StringName] = {
	"chip_keeper": &"implants", "deputy": &"side",
	"window_seven": &"overhead", "overtime_sleeper": &"side", "delivery_man": &"side",
	"lightman": &"beam", "prompter": &"booth", "tuner": &"implants", "fifth_left": &"side", "guest": &"implants",
}

## His held things: [thing, bones (1 or 2), its FistGrip or null].
var held: Array[Array] = []
## His gestures (names in his player), the time to the next.
var _gestures: PackedStringArray = PackedStringArray()
var _gesture_left: float = INF
## Where his stand was the last frame (seconds of its clip): its new round seen.
var _stand_at: float = 0.0
var _rng := RandomNumberGenerator.new()
## His time (the cat's breath and tail by it).
var _time: float = 0.0
## His stand held still (STILLS): not played on by the base's frames.
var _still: bool = false

## The clips made, by model and clip (each skeleton's rest its own) - held weak: a clip goes
## with the neighbours that play it; null: none.
static var _made: Dictionary[String, WeakRef] = {}
## The lifted paints, by their model's material and tint - weak: a copy, its toon and its
## pictures go with the meshes that wear it (kept, they held 150-300 MB for the session).
static var _lifted: Dictionary[String, WeakRef] = {}


## What `cache` keeps under `key` while something else holds it; null: gone or none.
static func kept(cache: Dictionary, key: Variant) -> Object:
	var ref: WeakRef = cache.get(key)
	return ref.get_ref() if ref != null else null


## True for a neighbour's own model (not an enemy's stand-in).
static func is_neighbour(model: String) -> bool:
	return HEIGHTS.has(model)


## A neighbour's look of `model`, standing.
static func make(model: String) -> CharacterVisual:
	var look: CharacterVisual = (load(LOOKS.get(model, "res://art/neighbour_look.gd")) as GDScript).new()
	look.model_name = StringName(model)
	look.height = HEIGHTS.get(model, 1.75)
	# Not an enemy: no spot under him (§10.8: the spot's decal is the enemies' red, even at strength 0).
	look.spot_kind = CharacterVisual.SpotKind.NONE
	look.turn_self = true
	# His stand from the first frame (none of the base's «Walking» meanwhile).
	look.idle_animation = "%s/%s" % [LIBRARY, STANDS.get(model, DEFAULT_CLIP)]
	look.walk_animation = look.idle_animation
	look.run_animation = look.idle_animation
	return look


func _body_box() -> AABB:
	return ArtModel.bounds(model, BODY if model.find_child(BODY, true, false) != null else "*")


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	_lift(model, OWN_LIFTS.get(String(model_name), LIFT))
	_hold()
	BONE_LEAN.lean_on(self, skeleton, String(model_name))
	RAISED_HAND.raise_on(self, skeleton, String(model_name))
	AIR_TYPING.type_on(self, skeleton, String(model_name))
	if PACES.has(String(model_name)):
		BELT_FEET.run_on(self, skeleton, PACES[String(model_name)])
	HEAD_TO_HERO.watch_on(self, skeleton, String(model_name))
	TURNING_PARTS.wear(self, model, String(model_name))
	POINTE_FEET.dance_on(self, skeleton, String(model_name))
	SLOW_APPLAUSE.applaud_on(self, skeleton, String(model_name))
	if LIGHTS.has(String(model_name)):
		add_child(FIGURE_LIGHT.make(LIGHTS[String(model_name)]))
	if not NO_CHIP_PATCH.has(String(model_name)):
		CHIP_FAULT.wear(skeleton)
	var stand: String = STANDS.get(String(model_name), DEFAULT_CLIP)
	var clip := _held_still(_clip(stand), stand)
	if clip == null and stand != DEFAULT_CLIP:
		stand = DEFAULT_CLIP
		clip = _clip(stand)
	if clip == null:
		return
	var library := AnimationLibrary.new()
	library.add_animation(stand, clip)
	for gesture: String in GESTURES.get(String(model_name), []):
		var move := _gesture(gesture, clip)
		if move != null:
			library.add_animation(gesture, move)
			_gestures.append("%s/%s" % [LIBRARY, gesture])
	animation_player.add_animation_library(LIBRARY, library)
	idle_animation = "%s/%s" % [LIBRARY, stand]
	walk_animation = idle_animation
	run_animation = idle_animation
	_apply_movement(true)
	_rng.seed = hash([get_instance_id(), LIBRARY])
	_gesture_left = _rng.randf_range(GESTURE_SEC.x, GESTURE_SEC.y) if not _gestures.is_empty() else INF
	if STILLS.has(String(model_name)):
		# Held at its pose: played with no blend, sought there, paused (a paused
		# blend never ends).
		animation_player.play(idle_animation, 0.0)
		animation_player.seek(clip.length * STILLS[String(model_name)], true)
		animation_player.pause()
		_still = true
	else:
		# From his own point of his stand - the queue three never in step.
		animation_player.seek(anim_phase * clip.length, true)


## Nothing played till his stand is in his player (the base plays its walk at
## its model's taking, before his clip is made).
func _apply_movement(force: bool) -> void:
	if _still or (animation_player != null and not animation_player.has_animation(idle_animation)):
		return
	super._apply_movement(force)


func _clip(clip_name: String) -> Animation:
	var key := "%s|%s" % [model_name, clip_name]
	if _made.has(key) and (_made[key] == null or _made[key].get_ref() != null):
		return _made[key].get_ref() if _made[key] != null else null
	var path: String = CLIP_PATHS.get(clip_name, "")
	var clip: Animation = null
	if not path.is_empty() and ResourceLoader.exists(path):
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton, MixamoClip.HIPS_ALL)
	if clip == null:
		push_warning("art: the neighbour %s's clip %s is missing" % [model_name, path])
	else:
		clip.loop_mode = Animation.LOOP_LINEAR
		if not SEATED.has(clip_name):
			ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
			# Facing his front on the average (Mixamo made wiping_sweat 47 degrees aside,
			# idle_look_around turns his hips 75 degrees round).
			var hips := skeleton.find_bone(MixamoClip.HIPS)
			if hips >= 0:
				AllyLook.face_forward(clip, skeleton, MixamoClip.frame_of(skeleton), hips)
		var share: float = CALM.get("%s|%s" % [model_name, clip_name], CALM.get(clip_name, 1.0))
		if share < 1.0:
			calm(clip, share)
		if PACES.has(String(model_name)):
			_run_at(clip, PACES[String(model_name)])
	_made[key] = weakref(clip) if clip != null else null
	return clip


## Run `clip` played as fast as its planted foot goes back at `pace` metres a second.
func _run_at(clip: Animation, pace: float) -> void:
	var own := MixamoClip.planted_pace(clip, skeleton, ArtModel.to_root(skeleton, model)) * model.scale.y
	if own <= 0.0 or pace <= 0.0:
		return
	var share := own / pace
	for track in clip.get_track_count():
		var keys := clip.track_get_key_count(track)
		# From the end they move to: no key passes another.
		for k: int in (range(keys) if share < 1.0 else range(keys - 1, -1, -1)):
			clip.track_set_key_time(track, k, clip.track_get_key_time(track, k) * share)
	clip.length *= share


## His stand `clip` (`clip_name`) with the arm that holds his thing as in
## HELD_ARM_CLIP's first frame, where the stand swings it (idle_look_around); the
## clip itself when it is that one or his hands are free.
func _held_still(clip: Animation, clip_name: String) -> Animation:
	if clip == null or clip_name == HELD_ARM_CLIP or SEATED.has(clip_name) or STILLS.has(String(model_name)):
		return clip
	var sides := _holding_sides()
	if sides.is_empty():
		return clip
	var key := "%s|%s|held" % [model_name, clip_name]
	var still := kept(_made, key) as Animation
	if still == null:
		still = clip.duplicate(true) as Animation
		var reference := _clip(HELD_ARM_CLIP)
		for side in sides:
			_keep_arm(still, reference if reference != null else clip, side)
		_made[key] = weakref(still)
	return still


## Gesture `gesture_name` (CLIP_PATHS', or MIRRORS' with the other hand) made
## once for his model: played once, his body from the waist up - his hips and legs,
## and the arm holding his thing, as in his stand `stand`'s first frame all through
## it (his stand starts there after it): his soles stay where they stand (the
## gestures' own stances differ - wiping_sweat's feet slid 16 cm blended in).
func _gesture(gesture_name: String, stand: Animation) -> Animation:
	var key := "%s|%s|gesture" % [model_name, gesture_name]
	if _made.has(key) and (_made[key] == null or _made[key].get_ref() != null):
		return _made[key].get_ref() if _made[key] != null else null
	var source := _clip(MIRRORS.get(gesture_name, gesture_name))
	var move: Animation = null
	if source != null:
		move = MixamoClip.mirrored(source, skeleton) if MIRRORS.has(gesture_name) else source.duplicate(true) as Animation
		if MIRRORS.has(gesture_name):
			_mirror_hips(move, source)
		move.loop_mode = Animation.LOOP_NONE
		for side in _holding_sides():
			_keep_arm(move, stand, side)
		_keep_bones(move, stand, LEGS)
		if not _holding_sides().is_empty():
			# His back too: the held arm rides on it (the moonshiner's jug swung 17 cm
			# with his lean in wiping_sweat) - his free arm, his neck and head gesture.
			_keep_bones(move, stand, BACK_BONES)
	_made[key] = weakref(move) if move != null else null
	return move


## The sides of his hands that hold a thing (HOLDS): "Left", "Right".
func _holding_sides() -> Array[String]:
	var sides: Array[String] = []
	for pair: Array in HOLDS.get(String(model_name), []):
		for side: String in (["Left", "Right"] if pair[1] == "Both" else [pair[1]]):
			if not sides.has(side):
				sides.append(side)
	return sides


## `move`'s arm of `side` (shoulder to hand) held at its turn in `reference`'s first frame.
static func _keep_arm(move: Animation, reference: Animation, side: String) -> void:
	var bones: Array[String] = []
	for part: String in AllyLook.ARM_CHAIN:
		bones.append(side + part)
	_keep_bones(move, reference, bones)


## `move`'s `bones` (names past the prefix) held at their turn and place in
## `reference`'s first frame.
static func _keep_bones(move: Animation, reference: Animation, bones: Array[String]) -> void:
	for track in move.get_track_count():
		var kind := move.track_get_type(track)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		if not bones.has(String(move.track_get_path(track).get_concatenated_subnames()).trim_prefix(MixamoClip.BONE_PREFIX)):
			continue
		var from := reference.find_track(move.track_get_path(track), kind)
		if from < 0:
			continue
		var value: Variant = reference.rotation_track_interpolate(from, 0.0) if kind == Animation.TYPE_ROTATION_3D else reference.position_track_interpolate(from, 0.0)
		for k in move.track_get_key_count(track):
			move.track_set_key_value(track, k, value)


## MixamoClip.mirrored turns only: `source`'s hips' way (HIPS_ALL) laid on `mirror`,
## reflected across his middle - his soles stay where they stand through it.
func _mirror_hips(mirror: Animation, source: Animation) -> void:
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	if hips < 0 or skeleton.get_bone_parent(hips) >= 0:
		return
	var left := MixamoClip.frame_of(skeleton).x
	var flip := Basis(Vector3.RIGHT - left * 2.0 * left.x, Vector3.UP - left * 2.0 * left.y, Vector3.BACK - left * 2.0 * left.z)
	for track in source.get_track_count():
		if source.track_get_type(track) != Animation.TYPE_POSITION_3D or String(source.track_get_path(track).get_concatenated_subnames()) != MixamoClip.HIPS:
			continue
		var way := mirror.add_track(Animation.TYPE_POSITION_3D)
		mirror.track_set_path(way, source.track_get_path(track))
		for k in source.track_get_key_count(track):
			mirror.position_track_insert_key(way, source.track_get_key_time(track, k), flip * (source.track_get_key_value(track, k) as Vector3))


## `clip`'s every turn and way at `share` of itself round its middle pose
## (each track's mean) - the same moves, smaller; his soles stay (they stand in
## every pose of it).
static func calm(clip: Animation, share: float) -> void:
	for track in clip.get_track_count():
		var keys := clip.track_get_key_count(track)
		if keys < 2:
			continue
		match clip.track_get_type(track):
			Animation.TYPE_ROTATION_3D:
				var first: Quaternion = clip.track_get_key_value(track, 0)
				var sum := Vector4.ZERO
				for k in keys:
					var turn: Quaternion = clip.track_get_key_value(track, k)
					if turn.dot(first) < 0.0:
						turn = -turn
					sum += Vector4(turn.x, turn.y, turn.z, turn.w)
				sum = sum.normalized()
				var middle := Quaternion(sum.x, sum.y, sum.z, sum.w)
				for k in keys:
					clip.track_set_key_value(track, k, middle.slerp(clip.track_get_key_value(track, k), share))
			Animation.TYPE_POSITION_3D:
				var mean := Vector3.ZERO
				for k in keys:
					mean += clip.track_get_key_value(track, k)
				mean /= float(keys)
				for k in keys:
					clip.track_set_key_value(track, k, mean.lerp(clip.track_get_key_value(track, k), share))


## The paint under `root` lifted LIFT (his model, his cat): each mesh one lifted
## copy of its material, kept as the meshes' own (ArtToon makes it toon now and
## through the scene's mode switches), warm.
func _lift(root: Node3D, tint: Color = LIFT) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
			continue
		var source := mesh.mesh.surface_get_material(0) as BaseMaterial3D
		if source == null:
			continue
		var key := "%d|%s" % [source.get_instance_id(), tint]
		var lifted := kept(_lifted, key) as BaseMaterial3D
		if lifted == null:
			lifted = source.duplicate() as BaseMaterial3D
			# Not the source's toon (ArtToon keeps it in the material's metadata).
			for meta in lifted.get_meta_list():
				lifted.remove_meta(meta)
			lifted.albedo_color = Color(source.albedo_color.r * tint.r, source.albedo_color.g * tint.g, source.albedo_color.b * tint.b, source.albedo_color.a)
			_dress(lifted)
			_lifted[key] = weakref(lifted)
		mesh.material_override = lifted
		mesh.set_meta(ArtToon.META_OVERRIDE, lifted)
		# The first toon's surfaces off (AllyLook.warm warms a surface's toon first,
		# hidden under the override).
		for surface in mesh.get_surface_override_material_count():
			mesh.set_surface_override_material(surface, null)
	# Warm after every apply (a mode's change makes his toons anew); his own toon
	# over it (OWN_TOONS, his light's; his model only), his implants' paint.
	var after := Callable(AllyLook, &"warm")
	if root == model:
		after = _own_toon.bind(_toon_params())
	root.set_meta(ArtToon.META_AFTER, after)
	ArtToon.apply(root, ArtToon.mode)


func _toon_params() -> Dictionary[StringName, Variant]:
	var params: Dictionary[StringName, Variant] = {}
	params.merge(OWN_TOONS.get(String(model_name), {}) as Dictionary)
	if LIGHTS.has(String(model_name)):
		FIGURE_LIGHT.set_toon(params, LIGHTS[String(model_name)])
	return params


## AllyLook.warm on `root`'s toons, then `params` over WARM_TOON's (OWN_TOONS), then his implants in their own paint.
static func _own_toon(root: Node3D, params: Dictionary) -> int:
	var count := AllyLook.warm(root)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var toons: Array[ShaderMaterial] = [mesh.material_override as ShaderMaterial]
		for surface in mesh.get_surface_override_material_count():
			toons.append(mesh.get_surface_override_material(surface) as ShaderMaterial)
		for toon in toons:
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				for key: StringName in params:
					toon.set_shader_parameter(key, params[key])
	IMPLANTS.paint(root)
	return count


## His things in his hands (HOLDS) - each by its hand's palm, upright,
## his way (each frame: _process), not on the bone's own axes (Meshy's rigs each
## their own).
func _hold() -> void:
	for pair: Array in HOLDS.get(String(model_name), []):
		var thing := GRANNY_CAT.make() if pair[0] == &"cat" else HELD_THINGS.make(pair[0])
		if thing == null:
			continue
		if pair[0] == &"cat":
			ArtToon.attach(thing)
			_lift(thing, CAT_LIFT)
		var bones: Array[int] = []
		for side: String in (["Left", "Right"] if pair[1] == "Both" else [pair[1]]):
			var bone := skeleton.find_bone("mixamorig_%sHand" % side)
			if bone >= 0:
				bones.append(bone)
		if bones.is_empty():
			thing.free()
			continue
		add_child(thing)
		held.append([thing, bones, _fist(pair[0], bones, thing)])
	_place_held()


## A FistGrip holding `thing` (a HANG_IN_FIST kind) in the fist
## of its one hand `bones` on a model with that hand's grip bone; null otherwise (it
## hangs by the palm).
func _fist(kind: StringName, bones: Array[int], thing: Node3D) -> SkeletonModifier3D:
	if not HANG_IN_FIST.has(kind) or bones.size() != 1:
		return null
	var grip := skeleton.find_bone(skeleton.get_bone_name(bones[0]).replace("Hand", "Grip"))
	if grip < 0:
		return null
	var fist := FIST_GRIP.new()
	fist.name = "FistGrip"
	fist.hand = bones[0]
	fist.grip = grip
	fist.thing = thing
	fist.depth = HANG_IN_FIST[kind]
	fist.bend = HANG_TURN
	fist.front = self
	skeleton.add_child(fist)
	return fist


func _process(delta: float) -> void:
	super._process(delta)
	_place_held()
	_time += delta
	for pair: Array in held:
		if (pair[0] as Node3D).name == &"Held_cat":
			GRANNY_CAT.animate(pair[0], _time)
	_next_gesture(delta)


## A gesture of his when its time comes and his stand starts a new round (its
## first frame his gestures' legs: his soles do not slide into it; none during
## another action).
func _next_gesture(delta: float) -> void:
	if _gestures.is_empty() or not current_action().is_empty():
		return
	_gesture_left -= delta
	var at := animation_player.current_animation_position
	var round_begun := at < _stand_at
	_stand_at = at
	if _gesture_left > 0.0 or not round_begun:
		return
	_gesture_left = _rng.randf_range(GESTURE_SEC.x, GESTURE_SEC.y)
	blend_next(GESTURE_BLEND)
	if play_action(_gestures[_rng.randi() % _gestures.size()]):
		# And back to his stand as smoothly (the action's end plays it).
		blend_next(GESTURE_BLEND)


## His gestures (names in his player).
func gestures() -> PackedStringArray:
	return _gestures


func _place_held() -> void:
	if held.is_empty() or skeleton == null:
		return
	var turn := Basis(Vector3.UP, global_rotation.y)
	for pair: Array in held:
		if pair[2] != null:
			continue
		if (pair[0] as Node3D).name == &"Held_cat":
			_place_cat(pair[0], pair[1], turn)
			continue
		var grip := Vector3.ZERO
		for bone: int in pair[1]:
			grip += skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin + Vector3.DOWN * PALM
		grip /= float((pair[1] as Array).size())
		(pair[0] as Node3D).global_transform = Transform3D(turn, grip)


## The cat between her palms (CAT_PALM), on them; see CAT_BELOW.
func _place_cat(cat: Node3D, bones: Array, turn: Basis) -> void:
	var palms: Array[Vector3] = []
	for bone: int in bones:
		var wrist := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
		var tip := skeleton.find_bone(skeleton.get_bone_name(bone) + "Middle4")
		palms.append(wrist.lerp(skeleton.global_transform * skeleton.get_bone_global_pose(tip).origin, CAT_PALM) if tip >= 0 else wrist + Vector3.DOWN * PALM)
	var middle := Vector3.ZERO
	var low := INF
	for palm in palms:
		middle += palm / float(palms.size())
		low = minf(low, palm.y)
	cat.global_transform = Transform3D(turn, Vector3(middle.x, low - CAT_BELOW, middle.z) + turn * Vector3.FORWARD * CAT_AHEAD)


## A look's own touch on its lifted paint (OffShiftLook: his picture off shift).
func _dress(_lifted_paint: BaseMaterial3D) -> void:
	pass
