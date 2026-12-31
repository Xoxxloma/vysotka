## The practice mannequin of the class (rules §8яяв, rooms/class_rooms.gd): takes blows as any enemy (pushed, slammed
## into a wall, charges the drum), never strikes. It stands where it was put or rolls on its stand to its place round
## the hero. No danger - none of an enemy's red: no line round it, no bar, no red mark as it comes (Traits.HARMLESS).
class_name Mannequin
extends Enemy

const TUNING: Dictionary[StringName, float] = {
	## One series of the fists, or one «Импульс Гарина».
	&"mannequin/hp": 25.0,
	## The sturdy ones of the dummies' room: they stand a strong strike and the wall behind.
	&"mannequin/hp_sturdy": 140.0,
	&"mannequin/speed": 3.6,
	## How far from the hero its ring is.
	&"mannequin/ring": 1.75,
}
const MODEL := "mannequin"
const HEIGHT := 1.75
const SHADE := Color(0.62, 0.6, 0.56)
static var _shaded: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}
const RISE_SEC := 0.35
## At its place of the ring within this.
const AT_PLACE := 0.2
## Its lean from a push: radians a m/s, the most; how fast it comes back.
const LEAN := 0.05
const LEAN_MAX := 0.55
const LEAN_BACK := 7.0
const FALL_SEC := 0.3
const LIES_SEC := 2.2
const GONE_SEC := 0.35

## True: hp_sturdy (set before it enters the tree).
var sturdy: bool = false
var _rolls: bool = false
var _bearing: float = 0.0
var _down: bool = false
## Down: which way it falls and for how long already.
var _falls: Vector3 = Vector3.ZERO
var _fallen: float = 0.0
var _lean: Vector3 = Vector3.ZERO
## Its model on a pivot at its foot: leans and falls about it.
var _pivot: Node3D


func _init() -> void:
	role = Roles.MANNEQUIN


func _ready() -> void:
	_dress()
	super()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"mannequin/hp_sturdy" if sturdy else &"mannequin/hp")


## Rolls to the hero and stands at `bearing` (radians) round him; follows as he goes.
func roll_round(bearing: float) -> void:
	_rolls = true
	_bearing = bearing


## Stands where it is.
func hold() -> void:
	_rolls = false
	stop()


## Up from the floor, with no red mark (Enemy.spawn_in's is an enemy's).
func rise() -> void:
	visual.scale = Vector3(1.0, SPAWN_START_SCALE, 1.0)
	create_tween().tween_property(visual, ^"scale", Vector3.ONE, RISE_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tick(delta: float) -> void:
	if _down or not _rolls or not has_live_target():
		stop()
		return
	var goal := _place()
	if Flat.distance(global_position, goal) > AT_PLACE:
		walk_to(goal, tune(&"mannequin/speed"), delta)
	else:
		stop()
	face(direction_to_target())


## Its place of the ring, inside the walls.
func _place() -> Vector3:
	var at := Flat.of(target.global_position) + Vector3(cos(_bearing), 0.0, sin(_bearing)) * tune(&"mannequin/ring")
	if room_nav == null:
		return at
	var floor_rect := room_nav.bounds().grow(-body_radius - 0.1)
	return Vector3(clampf(at.x, floor_rect.position.x, floor_rect.end.x), 0.0, clampf(at.z, floor_rect.position.y, floor_rect.end.y))


func _process(delta: float) -> void:
	if _pivot == null:
		return
	delta *= WorldTime.of(self)  # §8яо.2: the world's step, a frame's (a push leans it in the hero's time)
	if _down:
		_fallen += delta
		_pivot.quaternion = _tilt(_falls, minf(ease(minf(_fallen / FALL_SEC, 1.0), 2.0) * PI * 0.48, _room_to_fall()))
		return
	# Rocks on its stand from a push.
	var wanted := (knockback_velocity(true) * LEAN).limit_length(LEAN_MAX)
	_lean = _lean.lerp(wanted, 1.0 - exp(-LEAN_BACK * delta)) if wanted.length() < _lean.length() else wanted
	_pivot.quaternion = _tilt(_lean.normalized(), _lean.length())


## Falls the way it was struck and lies a while; its push still carries it (Enemy's own flight).
func _die(hit: HitInfo) -> void:
	_down = true
	collision_layer = 0
	hurtbox.collision_layer = 0
	separation_enabled = false
	var away := hit.direction if hit != null and not hit.direction.is_zero_approx() else -facing
	_falls = Flat.of(away).normalized()
	var fall := create_tween()
	fall.tween_interval(FALL_SEC + LIES_SEC)
	fall.tween_property(_pivot, ^"scale", Vector3.ONE * 0.02, GONE_SEC)
	fall.tween_callback(queue_free)


## How far it may tilt the way it falls before its top meets the wall: by one it leans on it.
func _room_to_fall() -> float:
	if room_nav == null:
		return PI
	var walls := room_nav.bounds()
	var at := Vector2(global_position.x, global_position.z)
	var free := INF
	if absf(_falls.x) > 0.01:
		free = minf(free, ((walls.end.x if _falls.x > 0.0 else walls.position.x) - at.x) / _falls.x)
	if absf(_falls.z) > 0.01:
		free = minf(free, ((walls.end.y if _falls.z > 0.0 else walls.position.y) - at.y) / _falls.z)
	return PI if free >= HEIGHT else asin(clampf(free / HEIGHT, 0.0, 1.0))


## Tilted by `angle` towards the flat world direction `towards`, in the frame of its turned look.
func _tilt(towards: Vector3, angle: float) -> Quaternion:
	if angle < 0.001 or towards.length_squared() < 0.5:
		return Quaternion.IDENTITY
	var here := towards.rotated(Vector3.UP, -visual.rotation.y)
	return Quaternion(Vector3.UP.cross(here).normalized(), angle)


## Its cream cloth a tone down: under the class's lamps the file's own colour burned out white. One copy a material.
static func _shade(model: Node3D) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var own := mesh.get_active_material(surface) as StandardMaterial3D
			if own == null:
				continue
			if not _shaded.has(own):
				var copy := own.duplicate() as StandardMaterial3D
				copy.albedo_color = own.albedo_color * SHADE
				_shaded[own] = copy
			mesh.set_surface_override_material(surface, _shaded[own])


## The prop's model in the place of the scene's red capsule.
func _dress() -> void:
	var capsule := flash_mesh
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	visual.add_child(_pivot)
	var scene := PropModels.scene_of(MODEL)
	if scene == null:
		return
	capsule.visible = false
	var box := PropModels.bounds_of(MODEL)
	var size := HEIGHT / maxf(box.size.y, 0.001)
	var model := scene.instantiate() as Node3D
	_shade(model)
	model.scale = Vector3.ONE * size
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * size
	_pivot.add_child(model)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		flash_mesh = node as MeshInstance3D
		break
