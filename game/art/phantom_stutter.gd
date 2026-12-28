## A phantom's gait as a picture that lags: the model stands in one pose on one spot for a few frames, then is at once half
## a step on, its bands thrown apart for a blink (band_shift.gd). The picture alone: the body, its way, its speed and its
## spot on the floor run as ever. The half step is laid out ahead, so in the middle of a hold the picture is where the
## body is. In an action of its look (a windup, a blow, a stun), a flinch, a push, a freeze it is the plain living picture
## in its place.
class_name PhantomStutter
extends SkeletonModifier3D

const BANDS := preload("res://art/band_shift.gd")
const STATIC := preload("res://art/static_look.gd")

## A pose is held for this long, each time a little else (s).
const HOLD_SEC := 0.12
const HOLD_SPREAD := 0.35
## The bands stay thrown for this long after a jump (s); how far on a stand's jump, against a step's.
const THROW_SEC := 0.045
const STAND_THROW := 0.35
## The picture is never further than this from its body (m): a run's holds are the shorter for it.
const LEAD_MAX := 0.35
## A run's holds are this much apart (its steps LEAD_MAX * 2 and a little less).
const RUN_SPREAD := 0.2
## A push faster than this carries the picture with the body (m/s).
const PUSH_FROM := 0.5

var look: CharacterVisual
var meshes: Array[MeshInstance3D] = []
## It is a running signal (no breakdown); off: the plain living picture.
var live: bool = true
var _rng := RandomNumberGenerator.new()
var _left: float = 0.0
var _thrown: float = 0.0
var _jumps: int = 0
var _holding: bool = false
## Where the picture stands (the world) and the way it looks.
var _at: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _rest_yaw: float = 0.0
var _fresh: bool = false
var _pose: Array[Transform3D] = []


## The part of `with_look`'s model (put it on its skeleton) whose meshes are `dressed`; `own_seed` its rhythm.
func _init(with_look: CharacterVisual, dressed: Array[MeshInstance3D], own_seed: int) -> void:
	name = "Stutter"
	active = false
	look = with_look
	meshes = dressed
	_rng.seed = own_seed
	_rest_yaw = with_look.model.rotation.y


## Under its look in the tree: a frame of it comes after its look's own.
func _process(delta: float) -> void:
	BANDS.set_power(STATIC.power())
	_tick(delta * WorldTime.of(look.host))


func _tick(delta: float) -> void:
	if _thrown > 0.0:
		_thrown -= delta
		if _thrown <= 0.0:
			BANDS.jolt(meshes, 0.0, _jumps)
	if not live or not _walks():
		stop()
		return
	_left -= delta
	if not _holding or _left <= 0.0:
		_jump()
	_place()


## Its body fell: the plain picture for good.
func end() -> void:
	set_process(false)
	stop()


## The plain picture in its place, moving as its clips do.
func stop() -> void:
	if not _holding:
		return
	_holding = false
	active = false
	if look.model != null:
		look.model.position = Vector3.ZERO
		look.model.rotation.y = _rest_yaw
	if _thrown > 0.0:
		_thrown = 0.0
		BANDS.jolt(meshes, 0.0, _jumps)


func _walks() -> bool:
	if look.host == null or not look.current_action().is_empty() or look.flinch_offset().length_squared() >= 0.0001:
		return false
	var body := look.host as Actor
	return body == null or (not body.is_frozen() and body.knockback_velocity().length() < PUSH_FROM)


func _jump() -> void:
	_left = HOLD_SEC * _rng.randf_range(1.0 - HOLD_SPREAD, 1.0 + HOLD_SPREAD)
	_jumps += 1
	_holding = true
	_fresh = true
	active = true
	var way := Vector3(look.host.velocity.x, 0.0, look.host.velocity.z)
	if way.length() * _left > LEAD_MAX * 2.0:
		_left = LEAD_MAX * 2.0 / way.length() * _rng.randf_range(1.0 - RUN_SPREAD, 1.0)
	_at = look.global_position + way * _left * 0.5
	_yaw = look.global_rotation.y
	_thrown = THROW_SEC
	BANDS.jolt(meshes, 1.0 if way.length() > CharacterVisual.MOVE_FROM else STAND_THROW, _jumps)


## The model kept on its spot of the floor while the body goes on under it.
func _place() -> void:
	var lag := (_at - look.global_position).limit_length(LEAD_MAX)
	lag.y = 0.0
	var flinch := look.model.get_parent() as Node3D
	look.model.position = flinch.global_basis.inverse() * lag
	look.model.rotation.y = _rest_yaw + _yaw - look.global_rotation.y


## The pose of the jump's moment over the clip's running one.
func _process_modification() -> void:
	var bones := get_skeleton()
	if bones == null or not _holding:
		return
	var count := bones.get_bone_count()
	if _fresh or _pose.size() != count:
		_fresh = false
		_pose.resize(count)
		for bone in count:
			_pose[bone] = bones.get_bone_pose(bone)
		return
	for bone in count:
		bones.set_bone_pose(bone, _pose[bone])
