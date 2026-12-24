## «Метка»'s sign (rules §8яф.24): a thin teal ring on the floor round a marked enemy, going out by its time. The
## hero's own ring is double and whole, «Взыскание»'s strokes stand over the head: neither is taken for it. One plane
## and one material for all, each ring's size and time its instance's (engineering §11.1).
extends MeshInstance3D

const LOOK := preload("res://drum/trophies/mark_ring.gdshader")
const FLOOR_Y := 0.07
## The ring past the body (m), the plane past the ring.
const PAST_BODY := 0.3
const MARGIN := 0.15
const WARM_SEC := 0.3
const WARM_DEPTH := 4.0

static var _look: ShaderMaterial
static var _plane: PlaneMesh
static var _warmed: bool = false

var _target: Actor


func _init() -> void:
	name = "MarkRing"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _sheet()
	material_override = look()


func stand_under(enemy: Actor) -> void:
	_target = enemy
	var radius := enemy.body_radius + PAST_BODY
	scale = Vector3.ONE * (radius + MARGIN)
	set_instance_shader_parameter(&"radius", radius)
	show_left(1.0)
	_follow()


## `share` of its time is left.
func show_left(share: float) -> void:
	set_instance_shader_parameter(&"left", clampf(share, 0.0, 1.0))


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if is_instance_valid(_target) and _target.is_inside_tree():
		var at := _target.get_global_transform_interpolated().origin
		global_position = Vector3(at.x, at.y + FLOOR_Y, at.z)


static func look() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = LOOK
		_look.set_shader_parameter(&"tone", Palette.HERO)
	return _look


## A plane of half a side 1 m.
static func _sheet() -> PlaneMesh:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2.0, 2.0)
	return _plane


## Drawn once a game under the floor at `at`.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	var part := MeshInstance3D.new()
	part.mesh = _sheet()
	part.material_override = look()
	parent.add_child(part)
	part.global_position = at + Vector3.DOWN * WARM_DEPTH
	part.create_tween().tween_callback(part.queue_free).set_delay(WARM_SEC)
