## What burns or crackles on the hero's hands while a chamber's own passive keeps something (rules §8яяг): white sparks
## (§8яд.5в: no teal in a chamber's effects) or the fire's flame on both fists - his next blows are charged, a flat ring round them - faster - or sparks on
## the arm with the drum: his next shot is; a cable's turns round the fists - his next swings pull. Shown while it lasts (show_for). Its owner makes it under the hero's effects and frees it. No class_name: preload("res://drum/passives/fists_look.gd").
extends Node3D

const SELF := preload("res://drum/passives/fists_look.gd")
const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const COIL := preload("res://drum/passives/coil_look.gd")
## The sparks round a fist: their lines, their radius, the height they run over, their width (m).
const SPARK_LINES := 3
const SPARK_RADIUS := 0.2
const SPARK_TOP := 0.32
const SPARK_WIDTH := 0.045
const SPARK_RIM := 0.02
## The fists' speed: a flat ring spinning out of the sparks above, so that both are seen at once.
const RING_RADIUS := 0.36
const RING_TOP := 0.1
const RING_WIDTH := 0.04
## The drum's: wider and higher, to be seen off the glow of the fists.
const DRUM_LINES := 4
const DRUM_RADIUS := 0.3
const DRUM_TOP := 0.5
const DRUM_WIDTH := 0.055
## The flame at a fist: its tongues, their life (s), their size (m).
const FLAMES := 34
const FLAME_SEC := 0.4
const FLAME_SIZE := Vector2(0.11, 0.4)
## The chambers' heat (design §8яд.5в: white-yellow, no orange): white at the fist, yellower as it rises.
const FLAME_HOT := Color(1.0, 0.98, 0.9, 1.0)
const FLAME_BODY := Color(ChamberFx.HEAT, 0.9)
## A blow's burst of it on the body struck.
const FLARE_FLAMES := 16
const FLARE_SEC := 0.3
## Where a fist is with no body to ask: this high, this far ahead of the hero.
const HAND_Y := 1.1
const HAND_AHEAD := 0.45

var _hero: Hero
var _look: CharacterVisual
var _left: float = 0.0
## The bones it is on, what is seen at each.
var _bones: Array[String] = []
var _hands: Array[Node3D] = []

static var _flame_material: StandardMaterial3D


## White sparks at the fists of `hero`, under `parent`; unseen till show_for().
static func sparks(hero: Hero, parent: Node) -> SELF:
	return _made(hero, parent, _spark, PunchMarks.HANDS)


## A flat ring of white sparks round each of them: the next swings are faster.
static func ring(hero: Hero, parent: Node) -> SELF:
	return _made(hero, parent, _ring_spark, PunchMarks.HANDS)


## The turns of a cable at them.
static func coils(hero: Hero, parent: Node) -> SELF:
	return _made(hero, parent, COIL.new, PunchMarks.HANDS)


## White sparks on the arm with the drum.
static func drum(hero: Hero, parent: Node) -> SELF:
	return _made(hero, parent, _drum_spark, [DrumArm.BONE])


## The fire's flame at them.
static func fire(hero: Hero, parent: Node) -> SELF:
	return _made(hero, parent, _flame, PunchMarks.HANDS)


static func _made(hero: Hero, parent: Node, piece: Callable, bones: Array[String]) -> SELF:
	var look := SELF.new()
	parent.add_child(look)
	look.put_on(hero, piece, bones)
	return look


## On `bones` of `hero` from now, unseen: `piece` makes what is at each.
func put_on(hero: Hero, piece: Callable, bones: Array[String]) -> void:
	name = "FxFists"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hero = hero
	_look = SkinShell.look_of(hero)
	visible = false
	_bones = bones
	for bone in bones:
		var node: Node3D = piece.call()
		add_child(node)
		_hands.append(node)
	_follow()


## Seen for `seconds` from now (a longer time already running stands).
func show_for(seconds: float) -> void:
	_left = maxf(_left, seconds)
	_show(true)


## The sparks of `lines` lines, the cable of so many turns a fist from now (one a blow left); 0 - out at once.
func thin(lines: int) -> void:
	if lines <= 0:
		_left = 0.0
		_show(false)
		return
	for hand in _hands:
		if hand is CRACKLE:
			(hand as CRACKLE).lines = lines
		elif hand is COIL:
			(hand as COIL).lines = lines


## The fist nearest to `point`, the world.
func hand_near(point: Vector3) -> Vector3:
	var best := _hand_at(0)
	for index in range(1, _bones.size()):
		var at := _hand_at(index)
		if at.distance_to(point) < best.distance_to(point):
			best = at
	return best


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_follow()
	if _left <= 0.0 or not is_instance_valid(_hero):
		_left = 0.0
		_show(false)


func _show(on: bool) -> void:
	visible = on
	for hand in _hands:
		if hand is CPUParticles3D:
			(hand as CPUParticles3D).emitting = on


func _follow() -> void:
	for index in _hands.size():
		_hands[index].global_position = _hand_at(index)


func _hand_at(index: int) -> Vector3:
	if not is_instance_valid(_hero) or not _hero.is_inside_tree():
		return Vector3.ZERO
	return bone_at(_hero, _look, _bones[index])


## Where `bone` of `hero`'s body `look` is, the world; with no body - ahead of him, HAND_Y high.
static func bone_at(hero: Hero, look: CharacterVisual, bone: String) -> Vector3:
	var skeleton := look.skeleton if is_instance_valid(look) and look.has_model() else null
	var index := skeleton.find_bone(bone) if skeleton != null else -1
	if index < 0:
		return hero.global_position + Vector3(0.0, HAND_Y, 0.0) + Shot.flat(hero.get_aim_direction()) * HAND_AHEAD
	return skeleton.global_transform * skeleton.get_bone_global_pose(index).origin


static func _spark() -> Node3D:
	return _crackle(SPARK_LINES, SPARK_RADIUS, SPARK_TOP, SPARK_WIDTH)


static func _ring_spark() -> Node3D:
	return _crackle(SPARK_LINES, RING_RADIUS, RING_TOP, RING_WIDTH)


static func _drum_spark() -> Node3D:
	return _crackle(DRUM_LINES, DRUM_RADIUS, DRUM_TOP, DRUM_WIDTH)


static func _crackle(lines: int, radius: float, top: float, width: float) -> CRACKLE:
	var crackle := CRACKLE.new()
	crackle.lines = lines
	crackle.radius = radius
	crackle.top = top
	crackle.width = width
	crackle.rim = SPARK_RIM
	crackle.color = ChamberFx.FLASH_WHITE
	return crackle


static func _flame() -> Node3D:
	var flames := _flames(FLAMES, FLAME_SEC)
	flames.emitting = false
	return flames


## The fire a burning fist leaves on the body it struck, at `at`.
static func flare(parent: Node, at: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "FxFistFlare"
	parent.add_child(holder)
	holder.global_position = at
	holder.create_tween().tween_callback(holder.queue_free).set_delay(FLARE_SEC * 2.0)
	var flames := _flames(FLARE_FLAMES, FLARE_SEC)
	flames.one_shot = true
	flames.explosiveness = 0.9
	flames.spread = 180.0
	flames.initial_velocity_max = 3.2
	holder.add_child(flames)
	flames.emitting = true
	ChamberFx.flash(parent, at - Vector3(0.0, 1.0, 0.0), FLAME_HOT, 1.4, 0.14, 2.5)


static func _flames(amount: int, life: float) -> CPUParticles3D:
	var flames := CPUParticles3D.new()
	flames.name = "Flames"
	flames.amount = amount
	flames.lifetime = life
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.12
	flames.direction = Vector3.UP
	flames.spread = 25.0
	flames.initial_velocity_min = 0.5
	flames.initial_velocity_max = 1.4
	flames.gravity = Vector3(0.0, 1.5, 0.0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	flames.scale_amount_curve = shrink
	var tongue := SphereMesh.new()
	tongue.radius = FLAME_SIZE.x * 0.5
	tongue.height = FLAME_SIZE.y
	tongue.radial_segments = 8
	tongue.rings = 4
	flames.mesh = tongue
	flames.material_override = _material()
	var ramp := Gradient.new()
	ramp.set_color(0, FLAME_HOT)
	ramp.set_color(1, Color(FLAME_BODY, 0.0))
	ramp.add_point(0.45, FLAME_BODY)
	flames.color_ramp = ramp
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flames


## One for all: its colour the particles'.
static func _material() -> StandardMaterial3D:
	if _flame_material == null:
		_flame_material = StandardMaterial3D.new()
		_flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flame_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flame_material.vertex_color_use_as_albedo = true
	return _flame_material
