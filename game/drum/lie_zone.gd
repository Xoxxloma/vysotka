## Rules §8яу.40: a false zone of «Ложь» - an enemy's red circle (Telegraph) filling over `life` s
## with no blow behind it: no hurt, no sound, no source. In PsychosisLadder.LIE_GROUP, so the
## glitch look tells it from a real one. PsychosisLadder lays it. No class_name: preload.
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
