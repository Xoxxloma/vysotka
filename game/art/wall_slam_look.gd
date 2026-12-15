## Rules §8яш.1 (task 64.10, the lead: «виден и слышен»): the look of the wall's blow
## and of an enemy flown into another - a puff of dust (DustCloud) where they met, at
## a wall a fan of cracks and a spill of plaster crumbs on the floor at its foot, and
## the blow's number over the body, white as a crit's (Crit.show_number), smaller.
## No signal colour: dark grey cracks, pale grey crumbs and dust (red is the enemies'
## and danger's, teal the hero's). The sound and the hit-stop come of
## Events.wall_slammed (AudioDirector, FeelDirector). No class_name:
## preload("res://art/wall_slam_look.gd").
##
## Task 65.2 (the author: «эффектов типа пыли и трещин пока не заметил»): the cracks
## were a star on the wall's face at chest height. From the fight's camera (55° down)
## a side wall is edge-on, the near wall is a 0.3 m stub (the star hung in the air),
## and on the far wall the stunned body and the wall's dressing (doors, panels) stood
## in front of it; the light dust was lost on a light floor. Now the mark lies on the
## floor, reaching out past the body, two-toned (one tone reads on any floor), and
## stays after the body is up; the dust is larger, half its puffs darker.
extends RefCounted

## The cracks on the floor: how many rays fan out from the wall's foot into the room,
## how long (m), how thick, the fan's half angle off the wall's normal (rad).
const RAYS := 7
const RAY_LENGTH := Vector2(0.7, 1.4)
const RAY_WIDTH := 0.07
const FAN := 1.35
## Where along a crack it bends and grows thinner (its share of the length).
const KINK := 0.55
## The crumbs: how many, their size (m), how far out from the wall's foot.
const CRUMBS := 12
const CRUMB_SIZE := Vector2(0.06, 0.13)
const CRUMB_REACH := Vector2(0.25, 1.3)
## How thick the mark lies (its top over the floor, m), how far out of the wall's face
## its root is, how long it stays, then how long it takes to sink into the floor.
const FLAT := 0.025
const OFF_WALL := 0.05
const MARK_SEC := 3.0
const SINK_SEC := 0.5
const COLOR := Color(0.13, 0.12, 0.11)
const CRUMB_COLOR := Color(0.66, 0.65, 0.62)
## The dust of a blow: this much larger than a common puff (DustCloud), and every
## other puff this darker grey (the common light grey is lost on a light floor).
const DUST_SCALE := 1.8
const DUST_DARK := Color(0.32, 0.31, 0.3)
## A wall's dust this far out of its face (m): half a puff at the face is in the wall.
const DUST_OUT := 0.6
## The number: white like a crit's (Crit.show_number), half its old size (task 65.1,
## the author: «цифры слишком большие»; was 64).
const NUMBER_SEC := 0.7
const NUMBER_RISE := 0.8
const NUMBER_HIGH := 2.1
const NUMBER_FONT := 32
const NUMBER_OUTLINE := 7
const NUMBER_GROUP := &"slam_numbers"
const CRACK_GROUP := &"slam_cracks"

## One material each for every crack and crumb of the game (plain shaded opaque: its
## shader is the room's own, nothing compiled in a fight); one box for all.
static var _material: StandardMaterial3D
static var _crumb_material: StandardMaterial3D
static var _box: BoxMesh


## The mark on the floor at the foot of the wall that `at` is on, whose face looks
## along `normal`, and dust there.
static func crack(body: Node3D, at: Vector3, normal: Vector3) -> Node3D:
	var parent := body.get_parent() if is_instance_valid(body) else null
	if parent == null or not parent.is_inside_tree():
		return null
	var face := Vector3(normal.x, 0.0, normal.z).normalized() if Vector2(normal.x, normal.z).length() > 0.01 else Vector3.BACK
	dust(at + face * DUST_OUT, body)
	var mark := Node3D.new()
	mark.name = "SlamCrack"
	mark.top_level = true
	mark.add_to_group(CRACK_GROUP)
	parent.add_child(mark)
	# Its -z out of the wall into the room, its x along the wall.
	mark.global_transform = Transform3D(Basis.looking_at(face, Vector3.UP), Vector3(at.x, 0.0, at.z) + face * OFF_WALL)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([snappedf(at.x, 0.01), snappedf(at.z, 0.01)])
	for index in RAYS:
		# A crack: a thick part out of the foot, then a thinner one bent off it.
		var length := rng.randf_range(RAY_LENGTH.x, RAY_LENGTH.y)
		var angle := lerpf(-FAN, FAN, (float(index) + rng.randf_range(-0.3, 0.3)) / float(RAYS - 1))
		var inner := length * KINK
		var bend := angle + rng.randf_range(-0.4, 0.4)
		var kink := _way(angle) * inner
		_piece(mark, material(), kink * 0.5, Vector3(RAY_WIDTH, FLAT, inner), angle)
		_piece(mark, material(), kink + _way(bend) * (length - inner) * 0.5, Vector3(RAY_WIDTH * 0.6, FLAT, length - inner), bend)
	for index in CRUMBS:
		var size := rng.randf_range(CRUMB_SIZE.x, CRUMB_SIZE.y)
		var angle := rng.randf_range(-FAN, FAN)
		var reach := rng.randf_range(CRUMB_REACH.x, CRUMB_REACH.y)
		_piece(mark, crumb_material(), _way(angle) * reach, Vector3(size, FLAT * 1.4, size * rng.randf_range(0.6, 1.0)), rng.randf_range(0.0, TAU))
	var fade := mark.create_tween()
	fade.tween_interval(MARK_SEC)
	fade.tween_property(mark, ^"position:y", -FLAT * 3.0, SINK_SEC).set_ease(Tween.EASE_IN)
	fade.tween_callback(mark.queue_free)
	return mark


## Out of the wall's foot into the room, `angle` off its normal (the mark's own axes).
static func _way(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, -cos(angle))


## A flat box of `size` lying on the floor in `mark` at `at` (its local), turned `turn` round up.
static func _piece(mark: Node3D, look: Material, at: Vector3, size: Vector3, turn: float) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = box()
	piece.material_override = look
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.transform = Transform3D(Basis(Vector3.UP, -turn) * Basis.from_scale(size), Vector3(at.x, size.y * 0.5, at.z))
	mark.add_child(piece)


## A puff of dust on the floor at `at`, under `body`'s parent: DUST_SCALE larger than
## a common one, every other puff DUST_DARK.
static func dust(at: Vector3, body: Node3D) -> DustCloud:
	if not is_instance_valid(body) or body.get_parent() == null:
		return null
	var cloud := DustCloud.puff(at, body.get_parent())
	if cloud == null:
		return null
	cloud.scale = Vector3.ONE * DUST_SCALE
	var dark := false
	for puff in cloud.get_children():
		var mesh := puff as MeshInstance3D
		var look: StandardMaterial3D = mesh.material_override as StandardMaterial3D if mesh != null else null
		if look != null and dark:
			look.albedo_color = Color(DUST_DARK, look.albedo_color.a)
		dark = not dark
	return cloud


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
	label.outline_size = NUMBER_OUTLINE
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


static func crumb_material() -> StandardMaterial3D:
	if _crumb_material == null:
		_crumb_material = StandardMaterial3D.new()
		_crumb_material.albedo_color = CRUMB_COLOR
		_crumb_material.roughness = 1.0
	return _crumb_material


static func box() -> BoxMesh:
	if _box == null:
		_box = BoxMesh.new()
		_box.size = Vector3.ONE
	return _box
