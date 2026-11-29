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
## Every animation is made to loop and to play in place: the ones that carry
## the hips forward (rolls, fast runs) would slide off and snap back.
## Neither model has an idle: standing still is the first frame of Walking.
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
const BLEND_SEC := 0.15

var display_name: String = ""
## Animations the notes of the model say not to use.
var unusable: PackedStringArray = PackedStringArray()
var model: Node3D
var animation_player: AnimationPlayer
## Height of the model as the file has it, the height wanted, and the scale between.
var file_height: float = 0.0
var target_height: float = 1.8
var model_scale: float = 1.0
## Animations whose hips travelled (root motion that was taken out).
var root_motion: PackedStringArray = PackedStringArray()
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
	var box := ArtGlb.bounds(model)
	var width := maxf(box.size.x, box.size.z) * model.scale.x
	return clampf(width * SPOT_RADIUS_SHARE, SPOT_MIN_RADIUS, SPOT_MAX_RADIUS)


## Where the character looks, flat (the model looks along +Z).
func facing() -> Vector3:
	return Vector3(sin(model.rotation.y), 0.0, cos(model.rotation.y))


func outline_material() -> ShaderMaterial:
	return _outline


func set_caption_visible(shown: bool) -> void:
	_label.visible = shown


## The next (or previous) animation by hand; it loops until set_automatic().
func pick_animation(step: int) -> void:
	var names := animations()
	if names.is_empty():
		return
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
## the animation follows unless one was picked by hand.
func walk(direction: Vector3, speed: float, running: bool, delta: float) -> void:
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
		# The cycles of the Meshy library are made for a walk of 1.4 m/s and a
		# run of 4.5 m/s at 1.8 m; faster or bigger moves play them faster.
		var natural := (4.5 if running else 1.4) * model_scale
		animation_player.speed_scale = clampf(speed / natural, 0.5, 2.5) * anim_rate


## Turns the model to look along `direction` (the models look along +Z).
func face(direction: Vector3) -> void:
	if direction.length() < 0.01:
		return
	model.rotation.y = atan2(direction.x, direction.z)


## Stands still: the first frame of Walking (there is no idle).
func stand() -> void:
	_set_motion(false, false)


func _set_motion(moving: bool, running: bool) -> void:
	var changed := moving != _moving or running != _running
	_moving = moving
	_running = running
	if changed:
		_apply_locomotion(false)


func _apply_locomotion(force: bool) -> void:
	if not has_model() or not picked.is_empty():
		_refresh_caption()
		return
	var wanted := RUN if _running else WALK
	if not animations().has(wanted):
		wanted = animations()[0]
	if _moving:
		if force or animation_player.current_animation != wanted or not animation_player.is_playing():
			animation_player.play(wanted, BLEND_SEC)
			animation_player.seek(anim_phase * animation_player.current_animation_length, true)
	else:
		# Standing: a frame of the walk of its own, so a crowd does not stand alike.
		animation_player.play(WALK if animations().has(WALK) else wanted, BLEND_SEC)
		animation_player.seek(anim_phase * animation_player.current_animation_length, true)
		animation_player.pause()
	_refresh_caption()


func _refresh_caption() -> void:
	if _label == null:
		return
	var line := display_name
	if not has_model():
		_label.text = "%s\nнет модели" % display_name
		return
	if not picked.is_empty():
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


## The GLB is in: scale to the height, animations in place and looping.
func _take_model() -> void:
	model.name = "Model"
	var box := ArtGlb.bounds(model)
	file_height = box.size.y
	model_scale = target_height / file_height if file_height > 0.01 else 1.0
	model.scale = Vector3.ONE * model_scale
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	animation_player = players[0] as AnimationPlayer
	for animation_name in animation_player.get_animation_list():
		var animation := animation_player.get_animation(animation_name)
		animation.loop_mode = Animation.LOOP_LINEAR
		if _pin_hips(animation):
			root_motion.append(String(animation_name))


## Keeps the hips over the same spot on the floor (height and sway stay).
## True when they travelled.
func _pin_hips(animation: Animation) -> bool:
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		if not String(animation.track_get_path(track)).ends_with("Hips"):
			continue
		var keys := animation.track_get_key_count(track)
		if keys < 2:
			return false
		var start: Vector3 = animation.track_get_key_value(track, 0)
		var end: Vector3 = animation.track_get_key_value(track, keys - 1)
		if Vector2(end.x - start.x, end.z - start.z).length() < ROOT_MOTION_LIMIT:
			return false
		for key in keys:
			var at: Vector3 = animation.track_get_key_value(track, key)
			animation.track_set_key_value(track, key, Vector3(start.x, at.y, start.z))
		return true
	return false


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
