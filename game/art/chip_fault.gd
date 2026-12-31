## Rules §8ш.2: a neighbour's chip out of order - a small torn patch of the glitch's static (StaticLook: running grain in
## its white line) at his left temple, in short double blinks with pauses. It rides his head bone, so any model of the
## neighbours' rig wears it. Its grain keeps its own power: psychosis is the hero's. No class_name: preload it.
extends BoneAttachment3D

const SELF := preload("res://art/chip_fault.gd")
const STATIC := preload("res://art/static_look.gd")
const NODE_NAME := "ChipFault"
const PATCH_NAME := "Patch"
## Read anew at each pause, so a knob turned in F1 shows on the next blink.
const TUNING: Dictionary[StringName, float] = {
	# How wide the patch is, metres (0: none).
	&"fx/chip_size": 0.19,
	# A double blink from its first light to its last, seconds.
	&"fx/chip_burst": 0.39,
	# The dark between two blinks, seconds: each drawn PAUSE_SPREAD round it.
	&"fx/chip_pause": 1.8,
	# How harsh and fast its grain is, 0..1 (StaticLook.power_of's scale).
	&"fx/chip_power": 0.25,
}
const PAUSE_SPREAD := 0.3
## The dark inside a double blink, in shares of it.
const GAP := Vector2(0.26, 0.44)
## The left temple from the head bone, metres: to his left, up, ahead (every neighbour's own skin lies about 5 cm off it at most).
const TEMPLE := Vector3(0.09, 0.14, 0.03)
## The patch: bands of [its height's share, from, to], shares of the picture's drawn part - torn as a bad picture tears.
const BANDS: Array[Vector3] = [Vector3(0.24, 0.16, 0.74), Vector3(0.28, 0.0, 0.86), Vector3(0.24, 0.2, 1.0), Vector3(0.24, 0.1, 0.62)]
const DRAWN := Vector2i(96, 71)
## Clear round the drawn part, pixels: the static's dark rim lies in it.
const MARGIN := 16

static var _picture: Texture2D
static var _material: ShaderMaterial

var _patch: Sprite3D
var _pause: float = 0.0
var _burst: float = 0.0
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()


## The fault on `skeleton`'s head (none without the bone).
static func wear(skeleton: Skeleton3D) -> void:
	var head := skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	if head < 0:
		return
	var rest := skeleton.get_bone_global_rest(head)
	var fault := SELF.new(rest.affine_inverse() * (rest.origin + MixamoClip.frame_of(skeleton) * TEMPLE))
	fault.name = NODE_NAME
	skeleton.add_child(fault)
	fault.bone_idx = head


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## `at`: the patch's place in the head bone's own space.
func _init(at: Vector3 = Vector3.ZERO) -> void:
	_patch = Sprite3D.new()
	_patch.name = PATCH_NAME
	_patch.texture = _torn()
	_patch.material_override = _static()
	_patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_patch.visible = false
	_patch.position = at
	add_child(_patch)


func _ready() -> void:
	# Each his own rhythm: the queue three never blink in step.
	_rng.seed = hash([get_instance_id(), NODE_NAME])
	_wait()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		# A screen over the room never holds a blink lit.
		_patch.visible = false


func _process(delta: float) -> void:
	_clock += delta
	var at := _clock - _pause
	if at >= _burst:
		_wait()
		at = -1.0
	_patch.visible = at >= 0.0 and (at < _burst * GAP.x or at >= _burst * GAP.y)


## The next pause drawn, the knobs read.
func _wait() -> void:
	_clock = 0.0
	_pause = maxf(tuned(&"fx/chip_pause"), 0.0) * _rng.randf_range(1.0 - PAUSE_SPREAD, 1.0 + PAUSE_SPREAD)
	var size := maxf(tuned(&"fx/chip_size"), 0.0)
	_burst = maxf(tuned(&"fx/chip_burst"), 0.0) if size > 0.0 else 0.0
	_patch.pixel_size = maxf(size, 0.001) / float(DRAWN.x)
	_material.set_shader_parameter(&"power", clampf(tuned(&"fx/chip_power"), 0.0, 1.0))


## One material and one picture for every neighbour; the shader is the one the run's start warms (StaticLook.warm).
static func _static() -> ShaderMaterial:
	if _material == null:
		_material = STATIC.own_picture_material(_torn(), TUNING[&"fx/chip_power"])
	return _material


static func _torn() -> Texture2D:
	if _picture == null:
		var image := Image.create(DRAWN.x + MARGIN * 2, DRAWN.y + MARGIN * 2, false, Image.FORMAT_RGBA8)
		image.fill(Color(1.0, 1.0, 1.0, 0.0))
		var down := 0.0
		for band in BANDS:
			var top := roundi(down * DRAWN.y)
			down += band.x
			var from := roundi(band.y * DRAWN.x)
			image.fill_rect(Rect2i(MARGIN + from, MARGIN + top, roundi(band.z * DRAWN.x) - from, roundi(down * DRAWN.y) - top), Color.WHITE)
		image.generate_mipmaps()
		_picture = ImageTexture.create_from_image(image)
	return _picture
