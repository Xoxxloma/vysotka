## Rules §8яу.40 (task 58): a false zone of «Ложь» - a red zone of a blow with no
## blow behind it: drawn as an enemy's circle (Telegraph), filling over `life` s,
## then gone; it hurts nobody, no sound, no source. Its node is at its centre, in
## the group `lie_zones` (PsychosisLadder.LIE_GROUP): the look of task 57 (the
## noise's contour, the dark under it - game-developer-3's watcher of the group)
## tells it from a real one. PsychosisLadder lays it.
## No class_name: preload("res://drum/lie_zone.gd").
extends "res://core/false_zone.gd"

const GROUP := &"lie_zones"
## Its radius on the floor, m, and how long it stands, s, until setup() says.
const RADIUS := 1.5
const LIFE := 0.9
## The room's rectangle on XZ it is cut to (Telegraph.clip_rect); no area: none.
var clip_rect: Rect2 = Rect2()

var _telegraph: Telegraph


func _init() -> void:
	radius = RADIUS
	life = LIFE


func setup(at: Vector3, p_radius: float, p_life: float, clip: Rect2 = Rect2()) -> Node3D:
	position = Vector3(at.x, 0.0, at.z)
	radius = maxf(p_radius, 0.1)
	life = maxf(p_life, 0.05)
	clip_rect = clip
	return self


func _ready() -> void:
	name = "LieZone"
	add_to_group(GROUP)
	top_level = true
	_telegraph = Telegraph.new()
	_telegraph.name = "Telegraph"
	_telegraph.clip_rect = clip_rect
	add_child(_telegraph)
	_telegraph.show_circle(global_position, radius, 0.0)


func _physics_process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
		return
	_telegraph.show_circle(global_position, radius, clampf(age / life, 0.0, 1.0))


## True while `point` (XZ) is within it.
func covers(point: Vector3) -> bool:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length() <= radius
