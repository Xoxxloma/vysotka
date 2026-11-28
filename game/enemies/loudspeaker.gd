## Wall loudspeaker that calls reinforcements. During a call it counts down,
## pulses and shows how much time is left; one bullet before the end silences it.
##
## Not an enemy: no Health, no body, no Events. Its owner starts the calls and
## listens to the two signals.
##
## Placement: the root sits on the floor at the inner face of a wall, local -Z
## pointing into the room. Everything it shows and its hurtbox stay within REACH
## of that wall.
class_name Loudspeaker
extends Node3D

## A bullet landed during a call. The call is over.
signal call_interrupted
## The countdown ran out. Emitted once per call.
signal call_finished

enum Flash { NONE, SILENCED, CALLED }

## Every loudspeaker in the scene is in this group: how a snitch finds them.
const GROUP := &"loudspeakers"

## How far into the room the speaker and its hurtbox reach from the wall.
const REACH := 0.8
## The hurtbox is a slab on the wall, seen by bullets only during a call.
## It must stay thinner than the player's body radius (0.4): the muzzle of a
## player hugging the wall is then never inside it, so a shot fired away from
## the speaker flies into the room instead of landing on the speaker.
const HURT_DEPTH := 0.34
const HURT_WIDTH := 1.0
const HURT_HEIGHT := 1.0
const TIMER_EPSILON := 0.00001

## Gun yellow: the one thing in the room that asks for a bullet.
const ALARM := Color(1.0, 0.82, 0.2)
const SPARK := Color(0.75, 0.9, 1.0)
const IDLE_GLOW := 0.0
const PULSE_HZ_START := 2.0
const PULSE_HZ_END := 7.0
const LAMP_ENERGY := 5.0
const LIGHT_ENERGY := 5.0
const BAR_BASE_Y := 1.65
const BAR_HEIGHT := 2.0
const SILENCED_FLASH_SEC := 0.2
const CALLED_FLASH_SEC := 0.45
const CALLED_MOUTH_SCALE := 2.2

## The area bullets look for. Created in _ready().
var hurtbox: Hurtbox

var _calling: bool = false
var _duration: float = 0.0
var _left: float = 0.0
var _pulse_phase: float = 0.0
var _flash: Flash = Flash.NONE
var _flash_left: float = 0.0
var _lamp_material: StandardMaterial3D
var _mouth_material: StandardMaterial3D
var _bar_material: StandardMaterial3D

@onready var _beacon: MeshInstance3D = $Beacon
@onready var _mouth: MeshInstance3D = $Mouth
@onready var _bar: MeshInstance3D = $Bar
@onready var _rail: MeshInstance3D = $Rail
@onready var _light: OmniLight3D = $Light
@onready var _sparks: CPUParticles3D = $Sparks


## Accepts bullets only, and only while `open`. Everything else is a miss, so a
## melee or dash hit never earns ammo from a speaker. While closed it is on no
## physics layer: a bullet passes through a silent speaker.
class SpeakerHurtbox:
	extends Hurtbox

	var open: bool = false:
		set(value):
			open = value
			collision_layer = Layers.ENEMY_HURTBOX if open else 0

	func take_hit(hit: HitInfo) -> bool:
		if not open or hit == null or hit.kind != HitInfo.KIND_BULLET:
			return false
		open = false
		hit_received.emit(hit)
		return true


func _ready() -> void:
	add_to_group(GROUP)
	# Fixed to the wall and redrawn in place: interpolation would only smear it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build_hurtbox()
	_lamp_material = _make_glow_material()
	_mouth_material = _make_glow_material()
	_bar_material = _make_glow_material()
	_bar_material.emission_energy_multiplier = LAMP_ENERGY
	_beacon.material_override = _lamp_material
	_mouth.material_override = _mouth_material
	_bar.material_override = _bar_material
	_show_idle()


## Starts the countdown. A call already running starts over with the new time.
## A non-positive duration finishes on the next physics tick.
func start_call(duration_sec: float) -> void:
	_duration = maxf(duration_sec, 0.0)
	_left = _duration
	_calling = true
	_pulse_phase = 0.0
	_flash = Flash.NONE
	_set_hurtbox_open(true)
	set_physics_process(true)
	_show_call()


## Ends the call without a signal or a flash (the floor is cleared, the player died).
func cancel_call() -> void:
	if not _calling and _flash == Flash.NONE:
		return
	_calling = false
	_flash = Flash.NONE
	_set_hurtbox_open(false)
	_show_idle()


func is_calling() -> bool:
	return _calling


## 0..1 along the countdown; 0 when no call is running.
func call_progress() -> float:
	if not _calling or _duration <= 0.0:
		return 0.0
	return clampf(1.0 - _left / _duration, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if _calling:
		_left -= delta
		if _left <= TIMER_EPSILON:
			_end_call(Flash.CALLED, CALLED_FLASH_SEC)
			call_finished.emit()
			return
		_pulse_phase += delta * TAU * lerpf(PULSE_HZ_START, PULSE_HZ_END, call_progress())
		_show_call()
	elif _flash != Flash.NONE:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_flash = Flash.NONE
			_show_idle()
		else:
			_show_flash()
	else:
		set_physics_process(false)


func _on_bullet_received(_hit: HitInfo) -> void:
	if not _calling:
		return
	_end_call(Flash.SILENCED, SILENCED_FLASH_SEC)
	_sparks.restart()
	_sparks.emitting = true
	call_interrupted.emit()


## The state is settled before any signal goes out: a listener may start a new call.
func _end_call(flash: Flash, flash_sec: float) -> void:
	_calling = false
	_set_hurtbox_open(false)
	_flash = flash
	_flash_left = flash_sec
	_show_flash()


func _set_hurtbox_open(value: bool) -> void:
	var own := hurtbox as SpeakerHurtbox
	if own != null:
		own.open = value


func _build_hurtbox() -> void:
	var own := SpeakerHurtbox.new()
	own.name = "Hurtbox"
	own.collision_layer = 0
	own.collision_mask = 0
	own.monitoring = false
	own.position = Vector3(0.0, WeaponBase.ATTACK_HEIGHT, -HURT_DEPTH * 0.5)
	var shape := BoxShape3D.new()
	shape.size = Vector3(HURT_WIDTH, HURT_HEIGHT, HURT_DEPTH)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	own.add_child(collider)
	own.hit_received.connect(_on_bullet_received)
	add_child(own)
	hurtbox = own


func _make_glow_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.05, 0.05, 0.06)
	material.roughness = 0.9
	material.emission_enabled = true
	material.emission = ALARM
	material.emission_energy_multiplier = IDLE_GLOW
	return material


# --- looks -----------------------------------------------------------------------

## Dim and quiet: nothing here asks for attention.
func _show_idle() -> void:
	_lamp_material.emission_energy_multiplier = IDLE_GLOW
	_mouth_material.emission_energy_multiplier = IDLE_GLOW
	_mouth.scale = Vector3.ONE
	_bar.visible = false
	_rail.visible = false
	_light.visible = false


## Lamp, horn and light pulse faster towards the end; the bar is the time left.
func _show_call() -> void:
	var wave := 0.5 + 0.5 * cos(_pulse_phase)
	var strength := lerpf(0.3, 1.0, wave)
	_lamp_material.emission = ALARM
	_lamp_material.emission_energy_multiplier = LAMP_ENERGY * strength
	_mouth_material.emission = ALARM
	_mouth_material.emission_energy_multiplier = LAMP_ENERGY * strength
	_mouth.scale = Vector3.ONE
	_light.light_color = ALARM
	_light.light_energy = LIGHT_ENERGY * strength
	_light.visible = true
	_rail.visible = true
	var height := BAR_HEIGHT * (1.0 - call_progress())
	_bar.visible = height > 0.01
	_bar.scale.y = maxf(height, 0.01)
	_bar.position.y = BAR_BASE_Y + height * 0.5


## Silenced: a short cold blink that dies out. Called: a hot burst from the horn.
func _show_flash() -> void:
	_bar.visible = false
	_rail.visible = false
	_light.visible = true
	if _flash == Flash.SILENCED:
		var fade := clampf(_flash_left / SILENCED_FLASH_SEC, 0.0, 1.0)
		_lamp_material.emission = SPARK
		_lamp_material.emission_energy_multiplier = LAMP_ENERGY * fade
		_mouth_material.emission_energy_multiplier = IDLE_GLOW
		_mouth.scale = Vector3.ONE
		_light.light_color = SPARK
		_light.light_energy = LIGHT_ENERGY * fade
	else:
		var fade := clampf(_flash_left / CALLED_FLASH_SEC, 0.0, 1.0)
		_lamp_material.emission = ALARM
		_lamp_material.emission_energy_multiplier = LAMP_ENERGY * 2.0 * fade
		_mouth_material.emission = ALARM
		_mouth_material.emission_energy_multiplier = LAMP_ENERGY * 2.0 * fade
		# The horn's disc swells in the wall's plane, so it never leaves REACH.
		var swell := lerpf(CALLED_MOUTH_SCALE, 1.0, fade)
		_mouth.scale = Vector3(swell, 1.0, swell)
		_light.light_color = ALARM
		_light.light_energy = LIGHT_ENERGY * 3.0 * fade
