## A character of the art test: the GLB of the art folder (or a grey capsule
## with its name when the file is not there), scaled to the height it should
## have, with its own animations and two ways to be picked out: the outline of
## its role, or a soft spot on the floor under its feet.
##
## The spot is a Decal: it only tints the floor's own colour, so it is lit like
## the floor, gives no light, does not glow and is not mirrored by the wet stone.
## The characters are on visual layer 2 and the decal paints layer 1 only, so
## it never lands on a body.
##
## Every animation is made to loop, except the actions named in `one_shots`
## (an attack, a fall), which play once. Every one plays in place: the hips of
## one that carries them forward (a walk, a fast run, a lunge that ends further
## on) would slide off and snap back, so the drift from its first key to its
## last is taken out and the hips start over the character's own spot; what
## they do on the way (the lunge of a thrust that comes back) stays. The drift
## also gives the speed a walk or a run is made for. "Forward" is in the floor
## of the model, not of its skeleton: an armature turned upright (a GLB made
## Z-up, like the creep's) has its height along the skeleton's -Z.
##
## The height is measured as the model is drawn: a skinned mesh is drawn
## through its bones (bone rest x bind pose), not where its node stands, so the
## box of the mesh alone lies on its side under a turned armature.
##
## An action (play_action) plays where the character stands and stops its
## walking until it is over; a blow (knock_back) is the character's fall thrown
## back along the floor.
## No model has an idle: standing still is a frame of the walk.
extends CharacterBody3D

const ArtGlb := preload("res://art_test/art_glb.gd")
const OUTLINE_SHADER := preload("res://art_test/outline.gdshader")
const OUTLINE_WIDTH := 0.03
## The visual layer of the characters; the floor, the walls and the props are on 1.
const CHARACTER_LAYER := 2
## The spot: radius from the width of the body, at least that of a person;
## how strongly it tints the floor in its middle; how tall a box it projects from.
const SPOT_RADIUS_SHARE := 0.55
const SPOT_MIN_RADIUS := 0.5
const SPOT_MAX_RADIUS := 1.2
const SPOT_STRENGTH := 0.45
const SPOT_DEPTH := 0.6
const PLACEHOLDER_COLOR := Color(0.45, 0.47, 0.5)
## Locomotion names of the Meshy library.
const WALK := "Walking"
const RUN := "Running"
## Hips that travel further than this in an animation: root motion, taken out.
const ROOT_MOTION_LIMIT := 0.3
## The cycles of the Meshy library without a drift of their own are made for a
## walk of 1.4 m/s and a run of 4.5 m/s at 1.8 m.
const LIBRARY_WALK_SPEED := 1.4
const LIBRARY_RUN_SPEED := 4.5
const BLEND_SEC := 0.15
## Into an action fast, out of it (getting up) slower.
const ACTION_BLEND_SEC := 0.08
const RECOVER_BLEND_SEC := 0.35
## A blow throws the character this far back over this long (the flight of its
## fall), slowing down to nothing; then it lies a while before it gets up.
const KNOCK_DISTANCE := 3.2
const KNOCK_SEC := 0.6
const KNOCK_LIE_SEC := 0.8

var display_name: String = ""
## Animations the notes of the model say not to use.
var unusable: PackedStringArray = PackedStringArray()
## Set these before setup(): the animations of walking, of running and of the
## fall from a blow (empty: it does not fall), and the actions that play once.
var walk_animation: String = WALK
var run_animation: String = RUN
var hit_animation: String = ""
var one_shots: PackedStringArray = PackedStringArray()
## Metres per second the walk and the run are made for, at this height.
var natural_walk_speed: float = LIBRARY_WALK_SPEED
var natural_run_speed: float = LIBRARY_RUN_SPEED
var model: Node3D
var animation_player: AnimationPlayer
## Height of the model as the file has it, the height wanted, and the scale between.
var file_height: float = 0.0
var target_height: float = 1.8
var model_scale: float = 1.0
## Animations whose hips travelled (root motion that was taken out), and how
## far, in metres of the file.
var root_motion: PackedStringArray = PackedStringArray()
var root_travel: Dictionary[String, float] = {}
var triangles: int = 0
## Empty: the animation follows the movement; otherwise the one picked by hand.
var picked: String = ""
## Where in its cycle this one's walk is (0..1) and how fast it plays: a crowd
## of copies must not step in time.
var anim_phase: float = 0.0
var anim_rate: float = 1.0

## The spot under the feet; built by setup(), hidden until set_spot_visible().
var spot: Decal

var _outline: ShaderMaterial
var _outline_on: bool = true
var _meshes: Array[MeshInstance3D] = []
var _label: Label3D
var _moving: bool = false
var _running: bool = false
## The action playing now (empty: none) and the seconds it has left, its hold included.
var _action: String = ""
var _action_left: float = 0.0
## A blow: the speed it threw the character back with, the seconds it still
## slides, and whether the action playing is that fall.
var _knock_velocity: Vector3 = Vector3.ZERO
var _knock_left: float = 0.0
var _knocked: bool = false
## Seconds until a stand that is blending in from another animation freezes; -1: none.
var _freeze_left: float = -1.0


## Loads the model of `glb_path` (absolute), scales it to `height` metres and
## gives it an outline of `outline_color` and a spot of `spot_color`. Call
## before add_child.
func setup(title: String, glb_path: String, height: float, outline_color: Color, spot_color: Color) -> void:
	setup_with_model(title, ArtGlb.load_glb(glb_path), height, outline_color, spot_color, glb_path)


## The same with a model already read (a copy of one GLB for a crowd); null:
## the grey capsule, `source` says what was missing.
func setup_with_model(title: String, scene: Node3D, height: float, outline_color: Color, spot_color: Color, source: String = "") -> void:
	display_name = title
	target_height = height
	_outline = ShaderMaterial.new()
	_outline.shader = OUTLINE_SHADER
	_outline.set_shader_parameter(&"outline_color", outline_color)
	_outline.set_shader_parameter(&"width", OUTLINE_WIDTH)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35 * height / 1.8
	capsule.height = height
	shape.shape = capsule
	shape.position.y = height * 0.5
	add_child(shape)
	model = scene
	if model == null:
		model = _placeholder(source)
	else:
		_take_model()
	add_child(model)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
		(node as MeshInstance3D).layers = 1 << (CHARACTER_LAYER - 1)
	triangles = ArtGlb.triangle_count(model)
	spot = _make_spot(spot_color, footprint_radius())
	add_child(spot)
	_label = Label3D.new()
	_label.name = "Caption"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.006
	_label.font_size = 40
	_label.outline_size = 10
	_label.position.y = height + 0.35
	add_child(_label)
	set_outline(true)


func _ready() -> void:
	# The animation player works once it is in the tree.
	_apply_locomotion(true)


func _physics_process(delta: float) -> void:
	if _knock_left > 0.0 and delta > 0.0:
		# The speed falls off evenly to nothing: the middle of the step, by the
		# share of the step that is left, gives KNOCK_DISTANCE exactly.
		var step := minf(delta, _knock_left)
		velocity = _knock_velocity * ((_knock_left - step * 0.5) / KNOCK_SEC) * (step / delta)
		move_and_slide()
		_knock_left -= step
		if _knock_left <= 0.0:
			velocity = Vector3.ZERO
	if not _action.is_empty():
		_action_left -= delta
		if _action_left <= 0.0:
			_end_action()
	elif _freeze_left >= 0.0:
		_freeze_left -= delta
		if _freeze_left < 0.0 and has_model() and picked.is_empty() and not _moving:
			animation_player.pause()


## True when the GLB was there (not the grey capsule).
func has_model() -> bool:
	return animation_player != null


func animations() -> PackedStringArray:
	return animation_player.get_animation_list() if has_model() else PackedStringArray()


## What plays now.
func current_animation() -> String:
	return String(animation_player.current_animation) if has_model() else ""


func set_outline(on: bool) -> void:
	_outline_on = on
	for mesh in _meshes:
		mesh.material_overlay = _outline if on else null


func is_outline_on() -> bool:
	return _outline_on


## Another size and strength for the spot (the hero's is bigger and denser).
func set_spot_shape(radius: float, strength: float) -> void:
	spot.size = Vector3(radius * 2.0, SPOT_DEPTH, radius * 2.0)
	spot.albedo_mix = strength


func set_spot_visible(shown: bool) -> void:
	spot.visible = shown


func is_spot_visible() -> bool:
	return spot.visible


## The radius of the spot: by the width of the body in the file (arms and
## iron included), never smaller than a person's.
func footprint_radius() -> float:
	var box := drawn_bounds(model)
	var width := maxf(box.size.x, box.size.z) * model.scale.x
	return clampf(width * SPOT_RADIUS_SHARE, SPOT_MIN_RADIUS, SPOT_MAX_RADIUS)


## Where the character looks, flat (the model looks along +Z).
func facing() -> Vector3:
	return Vector3(sin(model.rotation.y), 0.0, cos(model.rotation.y))


func outline_material() -> ShaderMaterial:
	return _outline


func set_caption_visible(shown: bool) -> void:
	_label.visible = shown


## Plays `action_name` once from its start where the character stands, then
## holds its last frame `hold_sec`, then goes back to the animation of the
## movement. It does not walk meanwhile (walk() is ignored). False when it has
## no such animation.
func play_action(action_name: String, hold_sec: float = 0.0) -> bool:
	if not has_model() or not animations().has(action_name):
		return false
	_action = action_name
	_action_left = animation_player.get_animation(action_name).length + maxf(hold_sec, 0.0)
	_freeze_left = -1.0
	velocity = Vector3.ZERO
	animation_player.speed_scale = 1.0
	if animation_player.assigned_animation == action_name:
		# The same action again (or one that has ended): from its start.
		animation_player.stop()
	animation_player.play(action_name, ACTION_BLEND_SEC)
	_refresh_caption()
	return true


## True while an action plays (a blow included).
func is_busy() -> bool:
	return not _action.is_empty()


## The action playing now; empty when none.
func current_action() -> String:
	return _action


## True from a blow until the character is up again.
func is_knocked() -> bool:
	return _knocked


## True when a blow can throw it: it has a fall of its own.
func can_fall() -> bool:
	return not hit_animation.is_empty() and animations().has(hit_animation)


## A blow from `from` (a point on the floor): the character turns to it, falls
## with its hit animation and is thrown KNOCK_DISTANCE straight away from it
## (walls and bodies stop it); it lies KNOCK_LIE_SEC, then gets up. False when
## it has no fall.
func knock_back(from: Vector3) -> bool:
	if not can_fall():
		return false
	var away := global_position - from
	away.y = 0.0
	if away.length() < 0.01:
		away = -facing()
	away = away.normalized()
	# Hit from the front, it flies backwards.
	model.rotation.y = atan2(-away.x, -away.z)
	play_action(hit_animation, KNOCK_LIE_SEC)
	_knocked = true
	_knock_velocity = away * 2.0 * KNOCK_DISTANCE / KNOCK_SEC
	_knock_left = KNOCK_SEC
	return true


## The next (or previous) animation by hand; it loops until set_automatic().
func pick_animation(step: int) -> void:
	var names := animations()
	if names.is_empty():
		return
	_stop_action()
	var index := names.find(picked)
	index = posmod(index + step, names.size()) if index >= 0 else (0 if step > 0 else names.size() - 1)
	picked = names[index]
	animation_player.speed_scale = 1.0
	animation_player.play(picked, BLEND_SEC)
	_refresh_caption()


## Back to the animation that follows the movement.
func set_automatic() -> void:
	picked = ""
	_apply_locomotion(true)


## Moves along `direction` (flat, any length) at `speed`, turning to face it;
## the animation follows unless one was picked by hand. Nothing while an action plays.
func walk(direction: Vector3, speed: float, running: bool, delta: float) -> void:
	if is_busy():
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() < 0.01 or speed <= 0.0:
		velocity = Vector3.ZERO
		_set_motion(false, running)
	else:
		velocity = flat.normalized() * speed
		face(flat)
		_set_motion(true, running)
	move_and_slide()
	if delta > 0.0 and has_model() and picked.is_empty() and _moving:
		# Faster or bigger moves play the cycle faster.
		var natural := natural_run_speed if running else natural_walk_speed
		animation_player.speed_scale = clampf(speed / natural, 0.5, 2.5) * anim_rate


## Turns the model to look along `direction` (the models look along +Z); not
## while an action plays.
func face(direction: Vector3) -> void:
	if direction.length() < 0.01 or is_busy():
		return
	model.rotation.y = atan2(direction.x, direction.z)


## Stands still: a frame of the walk (there is no idle).
func stand() -> void:
	_set_motion(false, false)


## The box of `root`'s meshes as they are drawn in their rest pose, in the space
## of `root`. A skinned mesh is drawn through its bones: its vertices go
## through bone rest x bind pose, the same matrix for every bone of a mesh
## bound in its rest pose, so one bind is enough.
static func drawn_bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var piece := _to_root(mesh_instance, root) * _skin_offset(mesh_instance) * mesh_instance.mesh.get_aabb()
		box = piece if first else box.merge(piece)
		first = false
	return box


## Where the skin takes the vertices of `mesh_instance` from its own space:
## bone rest x bind pose; identity for a mesh without a skin.
static func _skin_offset(mesh_instance: MeshInstance3D) -> Transform3D:
	var skin := mesh_instance.skin
	if skin == null or skin.get_bind_count() == 0:
		return Transform3D.IDENTITY
	var skeleton := mesh_instance.get_node_or_null(mesh_instance.skeleton) as Skeleton3D
	if skeleton == null:
		return Transform3D.IDENTITY
	var bone := skin.get_bind_bone(0)
	if bone < 0:
		bone = skeleton.find_bone(skin.get_bind_name(0))
	if bone < 0:
		return Transform3D.IDENTITY
	return skeleton.get_bone_global_rest(bone) * skin.get_bind_pose(0)


## The transform from `node` to `root` (root's own left out).
static func _to_root(node: Node3D, root: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var walker: Node = node
	while walker != root and walker is Node3D:
		out = (walker as Node3D).transform * out
		walker = walker.get_parent()
	return out


func _end_action() -> void:
	_action = ""
	_knocked = false
	_knock_left = 0.0
	velocity = Vector3.ZERO
	_apply_locomotion(true, RECOVER_BLEND_SEC)


## An action cut short (a pick by hand): nothing of it stays.
func _stop_action() -> void:
	_action = ""
	_action_left = 0.0
	_knocked = false
	_knock_left = 0.0
	velocity = Vector3.ZERO


func _set_motion(moving: bool, running: bool) -> void:
	var changed := moving != _moving or running != _running
	_moving = moving
	_running = running
	if changed:
		_apply_locomotion(false)


func _apply_locomotion(force: bool, blend: float = BLEND_SEC) -> void:
	if not has_model() or not picked.is_empty() or is_busy():
		_refresh_caption()
		return
	var wanted := run_animation if _running else walk_animation
	if not animations().has(wanted):
		wanted = animations()[0]
	if _moving:
		_freeze_left = -1.0
		if force or animation_player.current_animation != wanted or not animation_player.is_playing():
			animation_player.play(wanted, blend)
			animation_player.seek(anim_phase * animation_player.current_animation_length, true)
	else:
		# Standing: a frame of the walk of its own, so a crowd does not stand alike.
		var still := walk_animation if animations().has(walk_animation) else wanted
		# From another animation (a run, an action) the stand blends in first and
		# freezes after: a paused player would never finish the blend.
		var from_other := animation_player.assigned_animation != still
		animation_player.play(still, blend)
		animation_player.seek(anim_phase * animation_player.current_animation_length, true)
		if from_other and blend > 0.0:
			_freeze_left = blend
		else:
			_freeze_left = -1.0
			animation_player.pause()
	_refresh_caption()


func _refresh_caption() -> void:
	if _label == null:
		return
	var line := display_name
	if not has_model():
		_label.text = "%s\nнет модели" % display_name
		return
	if not _action.is_empty():
		line += "\n%s" % _action
	elif not picked.is_empty():
		line += "\n%s (вручную)" % picked
		if unusable.has(picked):
			line += " · не использовать"
		if root_motion.has(picked):
			line += " · корень снят"
	elif _moving:
		line += "\n%s" % animation_player.current_animation
	else:
		line += "\nстоит (нет idle)"
	_label.text = line


## The GLB is in: scale to the height as it is drawn, animations in place,
## looping unless they are one-shot actions.
func _take_model() -> void:
	model.name = "Model"
	var box := drawn_bounds(model)
	file_height = box.size.y
	model_scale = target_height / file_height if file_height > 0.01 else 1.0
	model.scale = Vector3.ONE * model_scale
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	animation_player = players[0] as AnimationPlayer
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var skeleton: Skeleton3D = skeletons[0] if not skeletons.is_empty() else null
	for animation_name in animation_player.get_animation_list():
		var animation := animation_player.get_animation(animation_name)
		animation.loop_mode = Animation.LOOP_NONE if one_shots.has(String(animation_name)) else Animation.LOOP_LINEAR
		var travel := _pin_hips(animation, skeleton)
		if travel >= 0.0:
			root_motion.append(String(animation_name))
			root_travel[String(animation_name)] = travel
	natural_walk_speed = _natural_speed(walk_animation, LIBRARY_WALK_SPEED)
	natural_run_speed = _natural_speed(run_animation, LIBRARY_RUN_SPEED)


## The speed `animation_name` is made for at this height: its own drift, or the
## library's when it has none.
func _natural_speed(animation_name: String, library: float) -> float:
	if root_travel.has(animation_name) and animation_player.has_animation(animation_name):
		var length := animation_player.get_animation(animation_name).length
		if length > 0.0:
			return root_travel[animation_name] / length * model_scale
	return library * model_scale


## Takes the drift of the hips out of `animation`, in the floor of the model:
## the straight line from the first key to the last is taken away and the hips
## start over their rest spot; height and everything on the way stay. Returns
## the metres they drifted, or -1 when they stay (under ROOT_MOTION_LIMIT).
func _pin_hips(animation: Animation, skeleton: Skeleton3D) -> float:
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		var path := animation.track_get_path(track)
		if not String(path).ends_with("Hips"):
			continue
		var keys := animation.track_get_key_count(track)
		if keys < 2:
			return -1.0
		# The space of the track's values in the model: the skeleton's own
		# place (a turned armature) and the rest of the hips' parent bone.
		var space := Transform3D.IDENTITY
		var bone := -1
		if skeleton != null:
			space = _to_root(skeleton, model)
			bone = skeleton.find_bone(String(path.get_concatenated_subnames()))
			if bone >= 0 and skeleton.get_bone_parent(bone) >= 0:
				space = space * skeleton.get_bone_global_rest(skeleton.get_bone_parent(bone))
		var start := space * (animation.track_get_key_value(track, 0) as Vector3)
		var end := space * (animation.track_get_key_value(track, keys - 1) as Vector3)
		var drift := Vector2(end.x - start.x, end.z - start.z)
		if drift.length() < ROOT_MOTION_LIMIT:
			return -1.0
		var rest := start
		if bone >= 0:
			rest = space * skeleton.get_bone_rest(bone).origin
		var back := space.affine_inverse()
		var length := animation.length
		for key in keys:
			var at := space * (animation.track_get_key_value(track, key) as Vector3)
			var share := animation.track_get_key_time(track, key) / length if length > 0.0 else 0.0
			var pinned := Vector3(
				rest.x + at.x - start.x - drift.x * share, at.y, rest.z + at.z - start.z - drift.y * share
			)
			animation.track_set_key_value(track, key, back * pinned)
		return drift.length()
	return -1.0


## A disc that fades from the middle to nothing: no rim, fixed size, dull.
## Unlike the attack telegraph of the prototype (an unshaded fill that grows,
## with a bright ring) it never changes and is lit like the floor it lies on.
static func _make_spot(color: Color, radius: float) -> Decal:
	var gradient := Gradient.new()
	gradient.set_offset(0, 0.0)
	gradient.set_color(0, Color(color, 1.0))
	gradient.set_offset(1, 1.0)
	gradient.set_color(1, Color(color, 0.0))
	gradient.add_point(0.45, Color(color, 0.8))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	var decal := Decal.new()
	decal.name = "Spot"
	decal.texture_albedo = texture
	decal.albedo_mix = SPOT_STRENGTH
	decal.modulate = Color.WHITE
	decal.size = Vector3(radius * 2.0, SPOT_DEPTH, radius * 2.0)
	decal.upper_fade = 0.0
	decal.lower_fade = 0.0
	decal.cull_mask = 1
	decal.visible = false
	return decal


func _placeholder(_glb_path: String) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Placeholder"
	var capsule := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.35 * target_height / 1.8
	mesh.height = target_height
	capsule.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = PLACEHOLDER_COLOR
	capsule.material_override = material
	capsule.position.y = target_height * 0.5
	holder.add_child(capsule)
	file_height = 0.0
	model_scale = 1.0
	# ArtGlb.load_glb() has said why already.
	return holder
