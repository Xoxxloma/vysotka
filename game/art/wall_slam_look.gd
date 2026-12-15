## Rules §8яш.1 (task 64.10, the lead: «виден и слышен»): the look of the wall's blow
## and of an enemy flown into another - a puff of dust (DustCloud) where they met, on
## a wall a short star of cracks round the point (dark grey: no signal colour - red
## is the enemies' and danger's, teal the hero's), and the blow's number over the
## body, white as a crit's (Crit.show_number). The sound and the hit-stop come of
## Events.wall_slammed (AudioDirector, FeelDirector). No class_name:
## preload("res://art/wall_slam_look.gd").
extends RefCounted

## The cracks: how many rays, how long (m), how thick, how far off the wall's face;
## how high their middle stands (the body's chest); how long they stay, then shrink.
const RAYS := 6
const RAY_LENGTH := Vector2(0.35, 0.7)
const RAY_WIDTH := 0.05
const OFF_WALL := 0.03
const HIGH := 0.9
const CRACK_SEC := 1.6
const SHRINK_SEC := 0.3
const COLOR := Color(0.13, 0.12, 0.11)
## The number: white like a crit's, a little smaller.
const NUMBER_SEC := 0.7
const NUMBER_RISE := 0.8
const NUMBER_HIGH := 2.1
const NUMBER_FONT := 64
const NUMBER_GROUP := &"slam_numbers"
const CRACK_GROUP := &"slam_cracks"

## One material for every crack of the game (plain shaded opaque: its shader is the
## room's own, nothing compiled in a fight).
static var _material: StandardMaterial3D


## The cracks round `at` on the wall whose face looks along `normal`, and dust there.
static func crack(body: Node3D, at: Vector3, normal: Vector3) -> Node3D:
	var parent := body.get_parent() if is_instance_valid(body) else null
	if parent == null or not parent.is_inside_tree():
		return null
	dust(at, body)
	var star := Node3D.new()
	star.name = "SlamCrack"
	star.top_level = true
	star.add_to_group(CRACK_GROUP)
	parent.add_child(star)
	var face := Vector3(normal.x, 0.0, normal.z).normalized() if Vector2(normal.x, normal.z).length() > 0.01 else Vector3.BACK
	star.global_transform = Transform3D(Basis.looking_at(-face, Vector3.UP), Vector3(at.x, HIGH, at.z) + face * OFF_WALL)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([snappedf(at.x, 0.01), snappedf(at.z, 0.01)])
	for index in RAYS:
		var length := rng.randf_range(RAY_LENGTH.x, RAY_LENGTH.y)
		var angle := TAU * (float(index) + rng.randf_range(-0.3, 0.3)) / float(RAYS)
		var ray := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(length, RAY_WIDTH, RAY_WIDTH)
		ray.mesh = box
		ray.material_override = material()
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# In the wall's plane (the star's x and y), out from the point.
		ray.position = Vector3(cos(angle), sin(angle), 0.0) * length * 0.5
		ray.rotation = Vector3(0.0, 0.0, angle)
		star.add_child(ray)
	var fade := star.create_tween()
	fade.tween_interval(CRACK_SEC)
	fade.tween_property(star, ^"scale", Vector3.ONE * 0.01, SHRINK_SEC).set_ease(Tween.EASE_IN)
	fade.tween_callback(star.queue_free)
	return star


## A puff of dust on the floor at `at`, under `body`'s parent.
static func dust(at: Vector3, body: Node3D) -> void:
	if is_instance_valid(body) and body.get_parent() != null:
		DustCloud.puff(at, body.get_parent())


## The blow's number over `body` (standing at `at` as it was struck).
static func number(body: Node3D, at: Vector3, amount: float) -> Label3D:
	var parent := body.get_parent() if is_instance_valid(body) else null
	if parent == null or not parent.is_inside_tree() or amount <= 0.0:
		return null
	var label := Label3D.new()
	label.name = "SlamNumber"
	label.text = "%d" % roundi(amount)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = NUMBER_FONT
	label.outline_size = 12
	label.outline_modulate = Color(0.08, 0.08, 0.09)
	label.modulate = Color(1.0, 1.0, 1.0)
	label.pixel_size = 0.01
	label.add_to_group(NUMBER_GROUP)
	parent.add_child(label)
	label.global_position = at + Vector3(0.0, NUMBER_HIGH, 0.0)
	var fade := label.create_tween()
	fade.set_parallel(true)
	fade.tween_property(label, ^"global_position:y", label.global_position.y + NUMBER_RISE, NUMBER_SEC)
	fade.tween_property(label, ^"modulate:a", 0.0, NUMBER_SEC).set_ease(Tween.EASE_IN)
	fade.chain().tween_callback(label.queue_free)
	return label


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_color = COLOR
		_material.roughness = 1.0
	return _material
