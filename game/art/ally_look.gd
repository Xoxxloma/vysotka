## The look of one of the three in the basement (rules §8и, D-052; docs/story.md):
## the teacher, the engineer, the doctor. The model of game/art/characters/<who>
## on CharacterVisual (its height, the toon, the characters' layer), with no spot
## under its feet and no outline: an ally wears no signal (§8к.6: every colour of
## an outline is taken, its own is its warm clothes and its lamp, AllyFigure).
##
## At work it plays its work clips (Mixamo, MixamoClip): each ROUNDS_MIN to
## ROUNDS_MAX rounds, the next one at random and never the same twice running,
## CLIP_BLEND_SEC from one to the next (§8и.2). talk() drops the work for a talk
## clip and turns to the hero: a seated one its spine, neck and head
## (TurnToward), its hips where they sit; the engineer turns all of him
## (AllyFigure turns the node over this one), only his head follows here.
## work() goes back.
##
## Seated, its clips keep their hips' way (HIPS_ALL) and are fitted to one seat
## (_seat_clips): Mixamo made each on a chair of its own - the hips 0.50 to 0.58 m
## high and 0.3 m to and fro on the teacher's, the doctor's drinking walking up
## to its chair first - so a clip that sits down is cut to its seated part, and
## every clip's hips moved to one place on the average: over the anchor, at the
## middle of the clips' heights, `lift` higher (the teacher's hands over his
## desk). Its seat is fitted under that (seat_top()).
class_name AllyLook
extends CharacterVisual

## The clip changed (at work or in a talk): its name in the AnimationPlayer.
signal clip_changed(clip: String)

const LIBRARY := &"ally"
## §8и.2: from one clip to the next, and how many rounds each plays.
const CLIP_BLEND_SEC := 0.3
const ROUNDS_MIN := 1
const ROUNDS_MAX := 2
## Half a thigh's thickness at 1.8 m: the seat is this far under the hip joint.
const THIGH_HALF := 0.07
## A clip whose hips rise more than this over its seated height (at 1.8 m) sits
## down in it first: the part up to SETTLE_SEC after its last such frame is cut.
const STANDING_RISE := 0.15
const SETTLE_SEC := 0.4
## At a talk a seated one turns its spine to the hero (by these shares of the
## turn from its hips, at most BODY_TURN_DEG), then its neck and head bring its
## face the rest of the way (at most HEAD_TURN_DEG): its face on the hero
## whatever its clip does with the head. A standing one turns all of him
## (AllyFigure), his neck and head follow (STANDING_HEAD_DEG).
const SPINE_SHARES: Dictionary[String, float] = {"Spine": 0.3, "Spine1": 0.3, "Spine2": 0.4}
const NO_SHARES: Dictionary[String, float] = {}
const BODY_TURN_DEG := 45.0
## The bones of an arm still_arms holds, from the shoulder out.
const ARM_CHAIN: Array[String] = ["Shoulder", "Arm", "ForeArm", "Hand"]
const HEAD_TURN_DEG := 60.0
const STANDING_HEAD_DEG := 35.0
## The plan 26 A1 sheet (the lead after 41d713e): a clip whose hands end over
## SEAM_M from where they begin - the engineer's picking_up and putting_down
## 20 cm, the doctor's drinking 8 cm - jumped there at every loop and in every blend out of it
## (the blend plays its end on past the loop). Its last SEAM_SEC go smoothly
## (smoothstep) to its start pose, every bone (_close_seams).
const SEAM_M := 0.05
const SEAM_SEC := 0.8

## §8и.6, the art bible (one's own are warm): the toon (ArtToon) keeps the
## colour of their pictures - the teacher's brown tweed, the engineer's overalls
## and brass arm, the doctor's ochre jacket - where an enemy's turns to cold grey,
## and their shadows are softer: these parameters of toon.gdshader on their own
## materials (the key light's strength stays the figures', light/figure_key).
const WARM_TOON: Dictionary[StringName, Variant] = {
	&"keep_hue": 0.9,
	&"flatten": 0.6,
	&"grey_tint": Color(1.0, 0.96, 0.9),
	&"band_low": 0.02,
	&"band_mid": 0.62,
	&"band_high": 0.5,
	&"band_soft": 0.12,
	&"key_color": Color(1.0, 0.95, 0.88),
	# §8к.6: no dark line round the body or along its inner edges (ArtToon's INK);
	# the strokes of the paint (seams, creases) stay - they are no outline.
	&"ink_rim": 0.0,
}

## Its work and talk clips: the Mixamo files (res:// paths).
@export var work_files: PackedStringArray = PackedStringArray()
@export var talk_files: PackedStringArray = PackedStringArray()
@export var seated: bool = false
## How much of the clips' hips way it keeps (MixamoClip.HIPS_*): seated clips
## all of it (the seat is fitted to them), the engineer's their rise and fall.
@export var hips_motion: int = MixamoClip.HIPS_NONE
## Seated: its hips (and its seat) this much higher than its clips have them.
@export var lift: float = 0.0
## An arm held still in a clip where it twitches into the thing it sits at:
## the clip's file name -> [side ("Left", "Right"), from, to (seconds of the
## fitted clip)]. Its shoulder, arm, forearm and hand go smoothly from their
## turn at `from` to their turn at `to` (_still_arms; the teacher's impatient).
@export var still_arms: Dictionary = {}
## Rules §8и.2 (acad83f): the clips that may follow each (its file name ->
## theirs; work and talk clips) - the teacher's two groups, hands on the desk
## and in the lap, meet only by writing <-> look_side, a straight blend between
## the others taking a hand through the desk's edge; a talk begins from typing
## with disapproval only (into talk_seated 2.3 cm). A clip not in it (or none
## given): any other of the pool.
@export var next_clips: Dictionary = {}
## The node whose floor it stands or sits on (its AllyFigure): seated, its hips
## go over its origin.
var anchor: Node3D

var turn_toward: TurnToward
var _work: PackedStringArray = PackedStringArray()
var _talk: PackedStringArray = PackedStringArray()
var _clip: String = ""
var _clip_left: float = 0.0
var _talking: bool = false
var _hero: Node3D
var _rng := RandomNumberGenerator.new()
var _first: bool = true
## Seated: its hips' height on the average and its seat's top (the anchor's space).
var _hips_height: float = 0.0
var _seat_top: float = 0.0
var _facing: Vector3 = Vector3.ZERO
var _head: int = -1
var _frame: Basis = Basis.IDENTITY


func _ready() -> void:
	_rng.seed = hash([get_instance_id(), "ally"])
	super._ready()
	if spot != null:
		spot.queue_free()
		spot = null


## Its clips are fitted to its seat or its floor by its own hips (_seat_clips):
## no lift of CharacterVisual's (_ground).
func _grounds() -> bool:
	return false


func _take_model(scene: Node3D) -> void:
	# Its own clip (Meshy's free walk, "Armature|walking_man|baselayer") is the
	# walk CharacterVisual stands on till the work clips are in.
	var own := ArtModel.animation_player_of(scene) if scene != null else null
	if own != null and not own.get_animation_list().is_empty():
		walk_animation = String(own.get_animation_list()[0])
		run_animation = walk_animation
	super._take_model(scene)
	if not has_model() or skeleton == null:
		return
	warm(model)
	var library := AnimationLibrary.new()
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	for path in work_files:
		var clip_name := _add_clip(library, path, to_model, to_skeleton)
		if not clip_name.is_empty():
			_work.append(clip_name)
	for path in talk_files:
		var clip_name := _add_clip(library, path, to_model, to_skeleton)
		if not clip_name.is_empty():
			_talk.append(clip_name)
	if seated and anchor != null:
		_seat_clips(library)
	elif not seated:
		# Standing (the engineer): each clip turned to face his front on the
		# average, as a seated one's - Mixamo turned some aside (wiping_sweat 47
		# degrees, kneeling_inspect 25), so a talk's turn to the hero (his node)
		# left his hips that much short of him, or past him (QA's trio15).
		var hips := skeleton.find_bone(MixamoClip.HIPS)
		if hips >= 0:
			var frame := MixamoClip.frame_of(skeleton)
			for clip_name in library.get_animation_list():
				face_forward(library.get_animation(clip_name), skeleton, frame, hips)
	_still_arms(library)
	_close_seams(library, to_model)
	animation_player.add_animation_library(LIBRARY, library)
	_frame = MixamoClip.frame_of(skeleton)
	_head = skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	turn_toward = TurnToward.new()
	turn_toward.name = "TurnToward"
	turn_toward.frame = _frame
	turn_toward.body_most = deg_to_rad(BODY_TURN_DEG) if seated else 0.0
	turn_toward.head_most = deg_to_rad(HEAD_TURN_DEG if seated else STANDING_HEAD_DEG)
	turn_toward.setup(skeleton, SPINE_SHARES if seated else NO_SHARES)
	skeleton.add_child(turn_toward)
	skeleton.skeleton_updated.connect(_read_facing)
	# Standing still on its first clip till the first frame picks one: no frame of
	# the walk paused under it (CharacterVisual's stand).
	if not _work.is_empty():
		idle_animation = _work[0]
		# At once, not blended in from the stand: seated, it would sit down first.
		blend_next(0.001)
		_apply_movement(true)


## WARM_TOON on copies of the toon materials of `root`'s meshes, their ink line
## taken off (the model's own materials as they were). Returns how many.
static func warm(root: Node3D) -> int:
	var count := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var whole := false
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			if toon == null:
				toon = mesh.material_override as ShaderMaterial
				whole = toon != null
			if toon == null or toon.shader != ArtToon.TOON_SHADER:
				continue
			# Its own copy: a model's toon may be worn by another (the hero's in a
			# scene of the story, task 19) - warmed in place it lost his ink for good.
			toon = toon.duplicate() as ShaderMaterial
			ArtToon.adopt(toon)
			if whole:
				mesh.material_override = toon
			else:
				mesh.set_surface_override_material(surface, toon)
			for key: StringName in WARM_TOON:
				toon.set_shader_parameter(key, WARM_TOON[key])
			# §8к.6: and no ink line round it (toon_ink.gdshader, ArtToon's next pass).
			toon.next_pass = null
			count += 1
			if whole:
				break
	return count


## Polish backlog 29 (task 46; as InspectorLook's 53bb7acd): Its clips (model's scene|clip's path|hips -> Animation) made once a model
## a process - every spawn retargeted them from the FBX again (its frame's cost).
static var _kept_clips: Dictionary = {}


## The Mixamo clip of `path` put on its skeleton in `library` (its own copy of the
## one retargeted once: _seat_clips, face_forward and _close_seams change it): its full name in
## the AnimationPlayer ("ally/<file>"), empty without it.
func _add_clip(library: AnimationLibrary, path: String, to_model: Transform3D, to_skeleton: NodePath) -> String:
	var clip_name := path.get_file().get_basename()
	if not library.has_animation(clip_name):
		var key := "%s|%s|%d" % [model.scene_file_path, path, hips_motion]
		var clip: Animation = _kept_clips.get(key)
		if clip == null:
			if not ResourceLoader.exists(path):
				push_warning("art: %s has no clip %s" % [model_name, path])
				return ""
			clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton, hips_motion)
			if clip == null:
				return ""
			clip.loop_mode = Animation.LOOP_LINEAR
			_kept_clips[key] = clip
		library.add_animation(clip_name, clip.duplicate(true))
	return "%s/%s" % [LIBRARY, clip_name]


## Its work clips and talk clips (names in its AnimationPlayer); what plays now.
func work_clips() -> PackedStringArray:
	return _work


func talk_clips() -> PackedStringArray:
	return _talk


func current_clip() -> String:
	return current_animation()


func is_talking() -> bool:
	return _talking


## Drops the work for a talk clip and turns to `hero`, following it.
func talk(hero: Node3D) -> void:
	_hero = hero
	if _talking:
		return
	_talking = true
	_next_clip()


## Back to the work.
func work() -> void:
	_hero = null
	if not _talking:
		return
	_talking = false
	_next_clip()


## Where its head looks (flat, the world), on the drawn skeleton; zero without a model.
func facing() -> Vector3:
	return _facing


## The top of its seat over the anchor's floor (metres); 0 standing.
func seat_top() -> float:
	return _seat_top if seated else 0.0


func _drive(delta: float) -> void:
	# No body moves it: no walk or run of CharacterVisual's.
	if not has_model():
		return
	# Rules §8х.2 (task 21): an action of a scene's (play_action, hold_pose: a
	# fall, a held lean) - the round of its clips waits.
	if not current_action().is_empty():
		return
	_clip_left -= delta
	if _clip_left <= 0.0:
		_next_clip()
	if turn_toward != null:
		var want := 1.0 if _talking and is_instance_valid(_hero) else 0.0
		turn_toward.weight = move_toward(turn_toward.weight, want, delta / CLIP_BLEND_SEC)
		if is_instance_valid(_hero):
			turn_toward.target = skeleton.global_transform.affine_inverse() * _hero.global_position


## The next clip of the work or the talk: at random, not the one playing (when
## there is another), ROUNDS_MIN to ROUNDS_MAX rounds of it.
func _next_clip() -> void:
	var pool := _talk if _talking else _work
	if pool.is_empty():
		# No talk clips: it keeps its work clip (turned to the hero all the same).
		pool = _work
	if pool.is_empty():
		_clip_left = INF
		return
	var others := PackedStringArray()
	var allowed: Variant = next_clips.get(_clip.get_file())
	for clip in pool:
		if clip != _clip and (allowed == null or (allowed as Array).has(clip.get_file())):
			others.append(clip)
	if others.is_empty():
		others = pool
	var chosen := others[_rng.randi() % others.size()]
	var length := animation_player.get_animation(chosen).length
	var rounds := _rng.randi_range(ROUNDS_MIN, ROUNDS_MAX)
	_clip_left = maxf(length, 0.1) * rounds
	idle_animation = chosen
	animation_player.speed_scale = 1.0
	if chosen != String(animation_player.assigned_animation) or not animation_player.is_playing():
		animation_player.play(chosen, 0.0 if _first else CLIP_BLEND_SEC)
		if _first:
			# The three never start in step: the first clip from anywhere in it.
			var at := _rng.randf() * length
			animation_player.seek(at, true)
			_clip_left -= at
	_first = false
	_clip = chosen
	clip_changed.emit(chosen)


## still_arms on the clips of `library`: in each window the arm's bones turn
## smoothly (smoothstep) from their turn at its start to their turn at its end,
## its keys inside replaced - the clip's twitch gone, the arm's way before and
## after it as it was.
func _still_arms(library: AnimationLibrary) -> void:
	for file: String in still_arms:
		if not library.has_animation(file):
			continue
		var clip := library.get_animation(file)
		var held: Array = still_arms[file]
		var side := String(held[0])
		var from := float(held[1])
		var to := float(held[2])
		if to <= from:
			continue
		for part in ARM_CHAIN:
			var bone_name := MixamoClip.BONE_PREFIX + side + part
			for track in clip.get_track_count():
				if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
					continue
				if String(clip.track_get_path(track).get_concatenated_subnames()) != bone_name:
					continue
				var start := clip.rotation_track_interpolate(track, from)
				var end := clip.rotation_track_interpolate(track, to)
				for key in clip.track_get_key_count(track):
					var at := clip.track_get_key_time(track, key)
					if at > from and at < to:
						clip.track_set_key_value(track, key, start.slerp(end, smoothstep(from, to, at)))


## Each clip of `library` whose hands end over SEAM_M from their start: its last
## SEAM_SEC (at most a third of it) blended to its start pose; see SEAM_M.
func _close_seams(library: AnimationLibrary, to_model: Transform3D) -> void:
	var hands: Array[int] = [skeleton.find_bone(MixamoClip.BONE_PREFIX + "LeftHand"), skeleton.find_bone(MixamoClip.BONE_PREFIX + "RightHand")]
	if hands.has(-1):
		return
	var unit := to_model.basis.get_scale().x * model_scale
	for clip_name in library.get_animation_list():
		var clip := library.get_animation(clip_name)
		if seam_of(clip, skeleton, hands) * unit > SEAM_M:
			close_seam(clip, minf(SEAM_SEC, clip.length / 3.0))


## How far a hand of `clip` (skeleton space) ends from where it begins.
static func seam_of(clip: Animation, on: Skeleton3D, hands: Array[int]) -> float:
	var start := MixamoClip.pose_at(clip, on, 0.0)
	var end := MixamoClip.pose_at(clip, on, maxf(clip.length - 1.0 / 60.0, 0.0))
	var most := 0.0
	for hand in hands:
		most = maxf(most, (start[hand] as Transform3D).origin.distance_to((end[hand] as Transform3D).origin))
	return most


## The last `window` seconds of `clip` blended (smoothstep) to its pose at 0,
## every bone's turn and place: its loop and the blends out of it go on smoothly.
static func close_seam(clip: Animation, window: float) -> void:
	var from := clip.length - window
	for track in clip.get_track_count():
		var kind := clip.track_get_type(track)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var turn := kind == Animation.TYPE_ROTATION_3D
		var start: Variant = clip.rotation_track_interpolate(track, 0.0) if turn else clip.position_track_interpolate(track, 0.0)
		for key in clip.track_get_key_count(track):
			var at := clip.track_get_key_time(track, key)
			if at <= from:
				continue
			var weight := smoothstep(from, clip.length, at)
			var value: Variant = clip.track_get_key_value(track, key)
			if turn:
				clip.track_set_key_value(track, key, (value as Quaternion).slerp(start as Quaternion, weight))
			else:
				clip.track_set_key_value(track, key, (value as Vector3).lerp(start as Vector3, weight))


## Fits its seated clips (in `library`) to one seat; see the top of the file.
func _seat_clips(library: AnimationLibrary) -> void:
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	var thigh := skeleton.find_bone(MixamoClip.BONE_PREFIX + "LeftUpLeg")
	if hips < 0 or thigh < 0:
		return
	var to_anchor := ArtModel.to_root(skeleton, anchor)
	var parent := skeleton.get_bone_parent(hips)
	# A track's key is the hips' place in its parent's rest: into the anchor's space and back.
	var key_to_anchor := to_anchor * (skeleton.get_bone_global_rest(parent) if parent >= 0 else Transform3D.IDENTITY)
	var anchor_to_key := key_to_anchor.affine_inverse()
	var unit := height / 1.8
	var frame := MixamoClip.frame_of(skeleton)
	var means: Dictionary[StringName, Vector3] = {}
	for clip_name in library.get_animation_list():
		var clip := _seated_part(library.get_animation(clip_name), key_to_anchor, unit)
		if clip != library.get_animation(clip_name):
			library.remove_animation(clip_name)
			library.add_animation(clip_name, clip)
		face_forward(clip, skeleton, frame, hips)
		var track := _hips_track(clip)
		if track < 0 or clip.track_get_key_count(track) == 0:
			continue
		var sum := Vector3.ZERO
		for key in clip.track_get_key_count(track):
			sum += key_to_anchor * (clip.track_get_key_value(track, key) as Vector3)
		means[clip_name] = sum / clip.track_get_key_count(track)
	if means.is_empty():
		return
	var heights: Array[float] = []
	for mean: Vector3 in means.values():
		heights.append(mean.y)
	heights.sort()
	_hips_height = heights[heights.size() / 2] + lift
	var place := Vector3(0.0, _hips_height, 0.0)
	for clip_name: StringName in means:
		var clip := library.get_animation(clip_name)
		var track := _hips_track(clip)
		var shift := anchor_to_key.basis * (place - means[clip_name])
		for key in clip.track_get_key_count(track):
			clip.track_set_key_value(track, key, (clip.track_get_key_value(track, key) as Vector3) + shift)
	var over_joint := (to_anchor * skeleton.get_bone_global_rest(hips).origin).y - (to_anchor * skeleton.get_bone_global_rest(thigh).origin).y
	_seat_top = _hips_height - over_joint - THIGH_HALF * unit


## `clip` from where it sits: a clip whose hips rise STANDING_RISE over its
## seated height (the median) is cut from SETTLE_SEC after its last such frame;
## `clip` itself when it sits all through.
static func _seated_part(clip: Animation, key_to_anchor: Transform3D, unit: float) -> Animation:
	var track := _hips_track(clip)
	if track < 0 or clip.track_get_key_count(track) < 2:
		return clip
	var heights: Array[float] = []
	for key in clip.track_get_key_count(track):
		heights.append((key_to_anchor * (clip.track_get_key_value(track, key) as Vector3)).y)
	var sorted := heights.duplicate()
	sorted.sort()
	var seated_at: float = sorted[sorted.size() / 2]
	var last_up := -1
	for key in heights.size():
		if heights[key] > seated_at + STANDING_RISE * unit:
			last_up = key
	if last_up < 0:
		return clip
	var from := minf(clip.track_get_key_time(track, last_up) + SETTLE_SEC, clip.length * 0.9)
	var out := Animation.new()
	out.length = clip.length - from
	out.loop_mode = clip.loop_mode
	for index in clip.get_track_count():
		var kind := clip.track_get_type(index)
		var copy := out.add_track(kind)
		out.track_set_path(copy, clip.track_get_path(index))
		match kind:
			Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(copy, 0.0, clip.rotation_track_interpolate(index, from))
			Animation.TYPE_POSITION_3D:
				out.position_track_insert_key(copy, 0.0, clip.position_track_interpolate(index, from))
		for key in clip.track_get_key_count(index):
			var time := clip.track_get_key_time(index, key)
			if time > from + 0.0001:
				out.track_insert_key(copy, time - from, clip.track_get_key_value(index, key))
	return out


## Turns `clip`'s hips (their turn and their way) about `on`'s up so that
## on the average they face its front: a clip made facing aside (the doctor's
## drinking sits down turned round) faces where the figure does.
static func face_forward(clip: Animation, on: Skeleton3D, frame: Basis, hips: int) -> void:
	var turns := -1
	for index in clip.get_track_count():
		if clip.track_get_type(index) == Animation.TYPE_ROTATION_3D and String(clip.track_get_path(index).get_concatenated_subnames()) == MixamoClip.HIPS:
			turns = index
	if turns < 0 or clip.track_get_key_count(turns) == 0:
		return
	var parent := on.get_bone_parent(hips)
	var parent_basis := on.get_bone_global_rest(parent).basis if parent >= 0 else Basis.IDENTITY
	var rest_inverse := on.get_bone_global_rest(hips).basis.inverse()
	var left := frame.x
	var sum := Vector2.ZERO
	for key in clip.track_get_key_count(turns):
		var turn := Basis(clip.track_get_key_value(turns, key) as Quaternion)
		var front := (parent_basis * turn * rest_inverse) * frame.z
		sum += Vector2(front.dot(left), front.dot(frame.z)).normalized()
	if sum.length() < 0.001:
		return
	var off := atan2(sum.x, sum.y)
	if absf(off) < deg_to_rad(5.0):
		return
	# About up, in the hips' parent's space (where the keys are).
	var back := Quaternion((parent_basis.inverse() * frame.y).normalized(), -off)
	for key in clip.track_get_key_count(turns):
		clip.track_set_key_value(turns, key, (back * (clip.track_get_key_value(turns, key) as Quaternion)).normalized())
	var places := _hips_track(clip)
	if places >= 0:
		for key in clip.track_get_key_count(places):
			clip.track_set_key_value(places, key, back * (clip.track_get_key_value(places, key) as Vector3))


## The clip's track of the hips' place (MixamoClip's HIPS_ALL); -1 without.
static func _hips_track(clip: Animation) -> int:
	for index in clip.get_track_count():
		if clip.track_get_type(index) == Animation.TYPE_POSITION_3D and String(clip.track_get_path(index).get_concatenated_subnames()) == MixamoClip.HIPS:
			return index
	return -1


func _read_facing() -> void:
	# The skeleton may update once more on its way out of the tree (a breakthrough's
	# scene ending, F1 «засчитать прохождение»): no global basis there.
	if _head < 0 or not skeleton.is_inside_tree():
		return
	var pose := skeleton.get_bone_global_pose(_head)
	var rest := skeleton.get_bone_global_rest(_head)
	var ahead := skeleton.global_basis * ((pose.basis * rest.basis.inverse()) * _frame.z)
	ahead.y = 0.0
	_facing = ahead.normalized() if ahead.length() > 0.0001 else Vector3.ZERO


## Turns a figure to `target` (the skeleton's space) about its up, `weight` of
## the way: its spine bones (each on top of the one below) by their shares of
## the turn from the hips' front, at most `body_most`; then the neck and the
## head (NECK_SHARE and the rest) the way left from the head's front, at most
## `head_most`.
class TurnToward extends SkeletonModifier3D:
	const NECK_SHARE := 0.4
	var frame: Basis
	var body_most: float = 0.0
	var head_most: float = 0.0
	var weight: float = 0.0
	var target: Vector3 = Vector3.ZERO
	var _spine: Array = []
	var _hips: int = -1
	var _neck: int = -1
	var _head: int = -1

	func setup(skeleton: Skeleton3D, spine_shares: Dictionary[String, float]) -> void:
		_hips = skeleton.find_bone(MixamoClip.HIPS)
		_neck = skeleton.find_bone(MixamoClip.BONE_PREFIX + "Neck")
		_head = skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
		for bone_name: String in spine_shares:
			_spine.append([skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name), spine_shares[bone_name]])

	## The signed turn about up (toward the left positive) from `bone`'s front as
	## it is drawn now to `target`, seen from the bone.
	func angle_from(skeleton: Skeleton3D, bone: int) -> float:
		var pose := skeleton.get_bone_global_pose(bone)
		var front := (pose.basis * skeleton.get_bone_global_rest(bone).basis.inverse()) * frame.z
		var way := target - pose.origin
		var up := frame.y
		front -= up * front.dot(up)
		way -= up * way.dot(up)
		if front.length_squared() < 0.000001 or way.length_squared() < 0.000001:
			return 0.0
		front = front.normalized()
		return atan2(way.dot(up.cross(front)), way.dot(front))

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or weight <= 0.0 or _hips < 0:
			return
		if not _spine.is_empty():
			var body := clampf(angle_from(skeleton, _hips), -body_most, body_most) * weight
			for entry: Array in _spine:
				_turn(skeleton, entry[0], body * float(entry[1]))
		if _head >= 0:
			var rest := clampf(angle_from(skeleton, _head), -head_most, head_most) * weight
			_turn(skeleton, _neck, rest * NECK_SHARE)
			_turn(skeleton, _head, rest * (1.0 - NECK_SHARE) if _neck >= 0 else rest)

	func _turn(skeleton: Skeleton3D, bone: int, angle: float) -> void:
		if bone < 0 or absf(angle) < 0.00001:
			return
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis(frame.y, angle) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
