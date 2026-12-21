## The shooter's fire bottle in flight (rules §7, D-040). Thrown at where the
## target will be, it flies `shooter/bottle_flight` along an arc over the covers
## while a circle of `shooter/bottle_radius` fills on the floor there (its
## telegraph, red: a danger). Landing, it deals `shooter/bottle_damage` to
## everyone in the circle (enemies too only while `enemy/friendly_fire` is on; task 110: off) and
## leaves a FirePuddle. Once thrown, it lands whatever becomes of the shooter;
## it goes out with the room (outside a room, with its shooter).
class_name FireBottle
extends Node3D

const BOTTLE_TAG := &"bottle"
## Every bottle in flight is in this group.
const GROUP := &"fire_bottles"
## The top of the arc over the higher of its ends.
const ARC_HEIGHT := 2.5
const TIME_EPSILON := 0.00001
## Dark glass with a burning rag: the rag is a danger, in its red. With the art,
## the bottle is the model bottle_bomb (task 4), BOTTLE_HEIGHT tall, spinning.
const COLOR_GLASS := Color(0.16, 0.2, 0.18)
const MODEL := "bottle_bomb"
const BOTTLE_HEIGHT := 0.42
## §8яп.5 (35.6): its look in flight, as it breaks, over its puddle.
const BOTTLE_LOOK := preload("res://enemies/bottle_look.gd")
const SPIN := 9.0

## Where it lands (flat) and the circle there, cut where walls stand.
var landing: Vector3 = Vector3.ZERO
var outline: PackedVector3Array = PackedVector3Array()
var radius: float = 0.0
var source: Node

var _from: Vector3 = Vector3.ZERO
var _flight: float = 1.0
var _elapsed: float = 0.0
var _clip: Rect2 = Rect2()
var _room: Node
var _room_ref: WeakRef
var _mark: Telegraph
var _glass: Node3D


## Call before add_child(): a bottle from `from` (in the hand) to `to` (flattened)
## over `flight` seconds; `p_outline` is the circle of `p_radius` round `to` cut by
## walls; `clip` the room's rectangle the mark is cut to; `room` the room's
## geometry (FirePuddle.room_of()).
func setup(p_source: Node, from: Vector3, to: Vector3, p_outline: PackedVector3Array, p_radius: float, flight: float, clip: Rect2, room: Node) -> FireBottle:
	source = p_source
	_from = from
	landing = Vector3(to.x, 0.0, to.z)
	outline = p_outline
	radius = p_radius
	_flight = maxf(flight, 0.0)
	_clip = clip
	_room = room
	_room_ref = weakref(room) if room != null else null
	return self


func _ready() -> void:
	name = "FireBottle"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mark = Telegraph.new()
	_mark.name = "Mark"
	_mark.clip_rect = _clip
	add_child(_mark)
	_glass = Node3D.new()
	_glass.name = "Glass"
	_glass.top_level = true
	_glass.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_glass)
	var scene := ObstacleLook.scene_of(MODEL)
	if scene != null:
		var box := ObstacleLook.bounds_of(MODEL)
		var scale := BOTTLE_HEIGHT / maxf(box.size.y, 0.001)
		var model := scene.instantiate() as Node3D
		model.scale = Vector3.ONE * scale
		model.position = -box.get_center() * scale
		_glass.add_child(model)
	else:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = COLOR_GLASS
		var body := CylinderMesh.new()
		body.top_radius = 0.05
		body.bottom_radius = 0.08
		body.height = 0.3
		body.material = glass
		var bottle := MeshInstance3D.new()
		bottle.mesh = body
		bottle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glass.add_child(bottle)
	var rag := StandardMaterial3D.new()
	rag.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rag.albedo_color = Palette.DANGER
	var flame := SphereMesh.new()
	flame.radius = 0.07
	flame.height = 0.14
	flame.material = rag
	var fire := MeshInstance3D.new()
	fire.mesh = flame
	fire.position = Vector3(0.0, 0.2, 0.0)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.add_child(fire)
	# §8яп.5: its rag burning, a smoke trail behind it.
	BOTTLE_LOOK.trail(_glass)
	_show(0.0)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _room_ref != null and (_room_ref.get_ref() == null or (_room_ref.get_ref() as Node).is_queued_for_deletion()):
		queue_free()
		return
	if _room_ref == null and not is_instance_valid(source):
		queue_free()
		return
	_elapsed += delta
	if _elapsed >= _flight - TIME_EPSILON:
		land()
		return
	_show(_elapsed / _flight if _flight > 0.0 else 1.0)


## Seconds left until it lands.
func time_left() -> float:
	return maxf(_flight - _elapsed, 0.0)


## The bottle breaks: the blow on everyone in the circle, then the puddle.
func land() -> void:
	if is_queued_for_deletion():
		return
	var by: Node = source if is_instance_valid(source) else null
	for box in FirePuddle.victims(get_world_3d(), landing, radius, outline):
		box.take_hit(HitInfo.make(Shooter.tuned(&"shooter/bottle_damage") * Enemy.damage_scale_of(by), HitInfo.KIND_AREA, by, Vector3.ZERO, 0.0, BOTTLE_TAG))
	var puddle := FirePuddle.new().setup(by, landing, outline, radius, _room if is_instance_valid(_room) else null)
	var parent := get_parent()
	if parent != null:
		parent.add_child(puddle)
		# The glass flies in shards and the fire flares (task 4: an effect, no model);
		# §8яп.5: a warm flash, a small fireball, the scorch, its sound.
		BottleBurst.at_point(landing, parent)
		BOTTLE_LOOK.landing(parent, landing, radius, Shooter.tuned(&"shooter/puddle_sec"))
	else:
		puddle.free()
	queue_free()


func _show(done: float) -> void:
	_mark.show_blast(landing, outline, radius, done)
	var t := clampf(done, 0.0, 1.0)
	var at := _from.lerp(landing, t)
	var top := maxf(_from.y, 0.0) + ARC_HEIGHT
	# A parabola through the hand (t = 0), the top and the floor (t = 1).
	at.y = lerpf(_from.y, 0.0, t) + 4.0 * (top - lerpf(_from.y, 0.0, 0.5)) * t * (1.0 - t)
	_glass.global_position = at
	_glass.rotation = Vector3(_elapsed * SPIN, _elapsed * SPIN * 0.4, 0.0)
