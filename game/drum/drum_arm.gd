## The drum on the hero's forearm (rules §3а «Ощущение выстрела»): a teal cylinder
## with its chambers round it, a bracelet (§8к.11), on the left forearm of the hero's model
## (BONE; a hero with no model wears it at ARM_OFFSET). It turns as the circle of
## the HUD does (DrumTurn): one chamber at every F and Q, two turns and on at a
## spin. Hidden while there is no drum (preset 0, drum/enabled 0).
class_name DrumArm
extends Node3D

const BONE := "mixamorig_LeftForeArm"
## Where it sits in the forearm bone's space: along the bone (its +Y) to the
## middle of the forearm, and off the bone's axis to the middle of his sleeve
## there - the sleeve hangs off the bone, 4 cm from it on one side, 8.6 on the
## other; round its middle it fits in 6.9 cm.
const ON_BONE := Vector3(-0.013, 0.12, 0.015)
## Where the drum hangs on a hero without a model: by his left side, chest high.
const ARM_OFFSET := Vector3(0.38, 1.0, 0.0)
## §8к.11 (the author: «бирюзовое кольцо ОГРОМНОЕ … надо сильно уменьшать и
## утоньшать»): a bracelet tight on the forearm, 6 mm over his sleeve, not a
## glowing disc wider than the shoulder (it was 0.14 across 0.22 long, balls of
## 0.04 round it). The chambers small, sunk into its rim: domes on it.
const RADIUS := 0.075
const LENGTH := 0.07
const CHAMBER_RADIUS := 0.018
const CHAMBER_SINK := 0.006
## A lit rim at the chamber under the hammer side: the drum reads at a glance.
const COLOR_BODY := Palette.HERO
const COLOR_CHAMBER := Color(0.04, 0.06, 0.07)
## Rules §8яд (task 25, section 3): a misfire - the drum jerks idle on his arm,
## JERK_SEC, a kick of JERK m along it and back.
const JERK_SEC := 0.18
const JERK := 0.05
## Frames to wait for the hero's model before the drum goes on his side.
const MODEL_WAIT_FRAMES := 30
## The author's knobs (F1 «Главное» -> Барабан): from the game's camera the drum
## reads as a bracelet. drum/arm_scale: its size (1 as it is); drum/arm_glow: its
## chambers lit teal while the drum is ready, dark through its recharge (0 never,
## 1 full).
const TUNING: Dictionary[StringName, float] = {
	&"drum/arm_scale": 1.0,
	&"drum/arm_glow": 0.0,
}
const SCALE_MIN := 0.25
const SCALE_MAX := 4.0
## The chambers lit at drum/arm_glow 1: their emission.
const LIT_ENERGY := 4.0
## Task 64.3: the chamber Q fired, as the spin lands on it (DrumTurn.Q_HOLD_SEC).
const FLASH_ENERGY := 10.0

var _controller: DrumController
var _player: Node3D
var _barrel: Node3D
var _chambers: Array[MeshInstance3D] = []
var _turner := DrumTurn.new()
var _count: int = 0
var _waited: int = 0
var _last_fired: int = -1
var _dark: StandardMaterial3D
var _lit: StandardMaterial3D
## Task 64.3: the chamber Q's spin landed on, flashing till its click (made with the drum).
var _flash: StandardMaterial3D
var _flashed: int = -1
var _glow: float = -1.0
var _lit_now: bool = false
var _jerk_left: float = 0.0
## Misfires it jerked at (tests).
var jerks: int = 0


## The drum of `controller` on `player`'s forearm. Returns the node; it finds the
## forearm by itself once the model is there.
static func attach(player: Node3D, controller: DrumController) -> DrumArm:
	var arm := DrumArm.new()
	arm.name = "DrumArm"
	arm._controller = controller
	arm._player = player
	player.add_child(arm)
	return arm


func _ready() -> void:
	_barrel = Node3D.new()
	_barrel.name = "Barrel"
	add_child(_barrel)
	var body := MeshInstance3D.new()
	body.name = "Body"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = RADIUS
	cylinder.bottom_radius = RADIUS
	cylinder.height = LENGTH
	cylinder.material = _material(COLOR_BODY, 2.2)
	body.mesh = cylinder
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barrel.add_child(body)
	position = ARM_OFFSET
	for key: StringName in TUNING:
		Tuning.f(key, TUNING[key])
	_dark = _material(COLOR_CHAMBER, 0.0)
	_lit = _material(COLOR_BODY, LIT_ENERGY)
	_flash = _material(COLOR_BODY, FLASH_ENERGY)
	Events.drum_fired.connect(_on_drum_fired)
	Events.drum_spun.connect(_on_drum_spun)
	Events.drum_changed.connect(_refresh)
	if is_instance_valid(_controller):
		_controller.wheel_clicked.connect(_on_wheel_clicked)
	_refresh()


func _process(delta: float) -> void:
	if _waited < MODEL_WAIT_FRAMES and get_parent() == _player:
		_waited += 1
		_to_forearm()
	if _turner.advance(delta):
		_show_turn()
	_apply_knobs()
	_show_flash()
	# §8яд: the idle jerk of a misfire - out along the forearm and back.
	if _jerk_left > 0.0:
		_jerk_left = maxf(_jerk_left - delta, 0.0)
		var done := 1.0 - _jerk_left / JERK_SEC
		_barrel.position = Vector3(0.0, JERK * sin(done * PI), 0.0)


## The size of the drum and its chambers' light, after the knobs and the drum now.
func _apply_knobs() -> void:
	var size := clampf(Tuning.f(&"drum/arm_scale", TUNING[&"drum/arm_scale"]), SCALE_MIN, SCALE_MAX)
	_barrel.scale = Vector3.ONE * size
	var glow := clampf(Tuning.f(&"drum/arm_glow", TUNING[&"drum/arm_glow"]), 0.0, 1.0)
	if glow != _glow:
		_glow = glow
		_lit.albedo_color = COLOR_CHAMBER.lerp(COLOR_BODY, glow)
		_lit.emission = COLOR_BODY
		_lit.emission_energy_multiplier = LIT_ENERGY * glow
	var lit := glow > 0.0 and is_instance_valid(_controller) and _controller.is_ready()
	if lit != _lit_now:
		_lit_now = lit
		_light_chambers()


## True while its chambers are lit (drum/arm_glow above 0 and the drum ready).
func is_lit() -> bool:
	return _lit_now


## The chambers' material: lit or dark (§8яу.1: no cursed one keeping its glitch's look).
func _light_chambers() -> void:
	if not is_instance_valid(_controller):
		return
	for i in _chambers.size():
		_chambers[i].material_override = _flash if i == _flashed else (_lit if _lit_now else _dark)


## The bone the drum sits on; empty while it hangs on a hero with no model.
func bone_name() -> String:
	var attachment := get_parent() as BoneAttachment3D
	return attachment.bone_name if attachment != null else ""


## How far the drum is turned now, in chambers (DrumTurn.turn).
func turned() -> float:
	return _turner.turn


func is_turning() -> bool:
	return _turner.is_turning()


func chamber_count() -> int:
	return _count


## Moves onto the forearm bone of the hero's model once it is there.
func _to_forearm() -> void:
	if not is_instance_valid(_player):
		return
	for skeleton: Skeleton3D in _player.find_children("*", "Skeleton3D", true, false):
		var bone := skeleton.find_bone(BONE)
		if bone < 0:
			continue
		var attachment := BoneAttachment3D.new()
		attachment.name = "DrumArmBone"
		attachment.bone_name = BONE
		skeleton.add_child(attachment)
		reparent(attachment, false)
		# Round the forearm, its axis along the bone.
		transform = Transform3D(Basis.IDENTITY, ON_BONE)
		_waited = MODEL_WAIT_FRAMES
		return


func _refresh() -> void:
	if not is_instance_valid(_controller):
		return
	visible = _controller.is_enabled()
	var count := _controller.drum.chamber_count()
	if count != _count:
		_build_chambers(count)
		_turner.reset(_top_now())
		_show_turn()


func _build_chambers(count: int) -> void:
	for chamber in _chambers:
		# Out of the barrel at once: queued, it would keep its name to the frame's
		# end and the new one would get a made-up name, not Chamber<i>.
		_barrel.remove_child(chamber)
		chamber.queue_free()
	_chambers.clear()
	_count = count
	var dot := SphereMesh.new()
	dot.radius = CHAMBER_RADIUS
	dot.height = CHAMBER_RADIUS * 2.0
	for i in count:
		var mesh := MeshInstance3D.new()
		mesh.name = "Chamber%d" % i
		mesh.mesh = dot
		mesh.material_override = _lit if _lit_now else _dark
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := TAU * i / count
		mesh.position = Vector3(sin(angle), 0.0, cos(angle)) * (RADIUS - CHAMBER_SINK)
		_barrel.add_child(mesh)
		_chambers.append(mesh)


## The chamber that should be at the top: the one under the hammer, or for a drum
## fired at random the one that fired last.
func _top_now() -> int:
	if not is_instance_valid(_controller):
		return 0
	if _fires_at_random() and _last_fired >= 0:
		return _last_fired
	return _controller.drum.hammer


func _fires_at_random() -> bool:
	if _controller.is_legacy():
		return _controller.mode() == Drum.MODE_ROULETTE
	return DrumPresets.is_random(_controller.preset())


func _on_drum_fired(result: Dictionary) -> void:
	if not is_instance_valid(_controller) or _count <= 0:
		return
	_last_fired = result.get("chamber", -1)
	if result.get("outcome", &"") == Drum.OUT_MISFIRE:
		_jerk_left = JERK_SEC
		jerks += 1
	if result.get("via", &"") == DrumController.VIA_Q:
		# Task 64.3: Q's - its spin (drum_spun, next) lands on it.
		return
	_turn_to_top()


## Task 66.10а: the wheel clicked on - the drum turns to its new chamber.
func _on_wheel_clicked(_click: Dictionary) -> void:
	if is_instance_valid(_controller) and _count > 0:
		_turn_to_top()


func _turn_to_top() -> void:
	var top := _top_now()
	if top == _turner.top() and _controller.wheel_holds():
		# Task 66.10а: the wheel's hammer stays after a shot - no turn.
		return
	if top == _turner.top():
		# Fired at random into the same chamber again: still one full turn of the drum.
		_turner.follow(top, _count, DrumTurn.TURN_SEC * _count, 1)
	else:
		_turner.follow(top, _count, DrumTurn.TURN_SEC * posmod(top - _turner.top(), _count))


func _on_drum_spun() -> void:
	if not is_instance_valid(_controller) or _count <= 0:
		return
	if _controller.last_spin.get("via", &"") == DrumController.VIA_Q and _last_fired >= 0:
		# Task 64.3 (§8яу.12): Q's spin lands on the chamber that fired, then clicks on.
		_turner.land(_last_fired, _top_now(), _count)
		return
	_turner.follow(_top_now(), _count, DrumTurn.SPIN_SEC, DrumTurn.SPIN_TURNS)


## Task 64.3: the chamber Q's spin holds on lit bright till its click.
func _show_flash() -> void:
	var held := _turner.held()
	if held == _flashed:
		return
	_flashed = held
	_light_chambers()


## Task 64.3: the chamber flashing now (-1 none; tests).
func flashing_chamber() -> int:
	return _flashed


func _show_turn() -> void:
	if _count > 0:
		_barrel.rotation.y = -TAU * _turner.turn / _count


static func _material(color: Color, glow: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material
