## The look of the brute (D-037): it walks and runs on its clips; its blows have
## no clip of their own (Elbow_Strike does not fit them), so they are poses made
## in code on the model: how much it is squashed, how far it leans forward, how
## far it is pushed along its facing.
##
## The circle: it crouches through the windup, then rises sharply and slams the
## body down, and comes back up through its rest. The piston: it leans back through
## the windup, thrusts forward at the blow and stays bent and shaking while jammed.
## The charge (D-040): it hunches low and trembles while its piston hisses, then
## runs leaning hard into it. Stunned (a module, a wall met in a charge): it sags
## and sways. Death: the Dead clip.
class_name BruteLook
extends CharacterVisual

enum Mode { MOVE, SLAM_WINDUP, SLAM, PISTON_WINDUP, JAMMED, STUN, CHARGE_WINDUP, CHARGE }

## A pose: x = squash (height scale), y = lean forward (radians), z = push forward (metres).
const NEUTRAL := Vector3(1.0, 0.0, 0.0)
const CROUCH := Vector3(0.84, 0.18, 0.0)
const RISE := Vector3(1.12, -0.1, 0.0)
const SLAMMED := Vector3(0.9, 0.35, 0.0)
const LEAN_BACK := Vector3(0.92, -0.25, -0.15)
const THRUST := Vector3(1.05, 0.45, 0.5)
const BENT := Vector3(0.95, 0.35, 0.35)
const SAG := Vector3(0.93, 0.2, 0.0)
const HUNCH := Vector3(0.8, 0.42, -0.1)
const RAM := Vector3(0.96, 0.5, 0.15)
## The hunch trembles this much while the piston hisses.
const TREMBLE := 0.025
## The slam: the rise takes RISE_SEC, the blow down SLAM_SEC, the way back BACK_SEC.
const RISE_SEC := 0.07
const SLAM_SEC := 0.09
const BACK_SEC := 0.45
const THRUST_SEC := 0.06
const SHAKE := 0.02
const SWAY := 0.06
## How fast a pose follows its target outside the blows (per second).
const FOLLOW := 12.0

## The grab of the hero (the critic's review of the run 1): the arms rise
## through the windup, stay up while he is held, and come down with the throw
## in ARMS_DOWN_SEC (ArmsRaise over the animation).
const ARMS_DOWN_SEC := 0.15

var mode: Mode = Mode.MOVE
## The pose shown now (see NEUTRAL).
var pose: Vector3 = NEUTRAL
## How far the arms are raised now, 0..1 (the grab).
var arms: float = 0.0
var _mode_time: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _arms_raise: ArmsRaise


func _ready() -> void:
	super._ready()
	if has_model():
		_base_scale = model.scale
		if skeleton != null:
			_arms_raise = ArmsRaise.new()
			_arms_raise.name = "ArmsRaise"
			_arms_raise.front = self
			skeleton.add_child(_arms_raise)


## The modifier that raises the arms; null without a model.
func arms_raise() -> ArmsRaise:
	return _arms_raise


func _drive(delta: float) -> void:
	var brute := host as Brute
	if brute != null and has_model():
		var next := _mode_of(brute)
		if next != mode:
			mode = next
			_mode_time = 0.0
		_mode_time += delta
		_pose(brute, delta)
		_apply_pose()
		_raise_arms(brute, delta)
	super._drive(delta)


func _mode_of(brute: Brute) -> Mode:
	if brute.is_stunned():
		return Mode.STUN
	match brute.state:
		Brute.State.TELEGRAPH:
			return Mode.SLAM_WINDUP
		Brute.State.RECOVERY:
			return Mode.SLAM
		Brute.State.PISTON:
			return Mode.PISTON_WINDUP
		Brute.State.JAMMED:
			return Mode.JAMMED
		Brute.State.CHARGE_WINDUP:
			return Mode.CHARGE_WINDUP
		Brute.State.CHARGE:
			return Mode.CHARGE
	return Mode.MOVE


func _pose(brute: Brute, delta: float) -> void:
	match mode:
		Mode.SLAM_WINDUP:
			var total := brute.tune(&"brute/telegraph")
			pose = NEUTRAL.lerp(CROUCH, clampf(_mode_time / total, 0.0, 1.0) if total > 0.0 else 1.0)
		Mode.SLAM:
			if _mode_time < RISE_SEC:
				pose = CROUCH.lerp(RISE, _mode_time / RISE_SEC)
			elif _mode_time < RISE_SEC + SLAM_SEC:
				pose = RISE.lerp(SLAMMED, (_mode_time - RISE_SEC) / SLAM_SEC)
			else:
				pose = SLAMMED.lerp(NEUTRAL, ease(clampf((_mode_time - RISE_SEC - SLAM_SEC) / BACK_SEC, 0.0, 1.0), 0.5))
		Mode.PISTON_WINDUP:
			var total := brute.tune(&"brute/piston_windup")
			var done := 1.0 - brute.piston_left() / total if total > 0.0 else 1.0
			pose = NEUTRAL.lerp(LEAN_BACK, clampf(done, 0.0, 1.0))
		Mode.JAMMED:
			if _mode_time < THRUST_SEC:
				pose = LEAN_BACK.lerp(THRUST, _mode_time / THRUST_SEC)
			else:
				var settle := clampf((_mode_time - THRUST_SEC) / 0.2, 0.0, 1.0)
				pose = THRUST.lerp(BENT, settle) + Vector3(0.0, sin(_mode_time * 40.0) * SHAKE, 0.0)
		Mode.CHARGE_WINDUP:
			var total := brute.tune(&"brute/charge_windup")
			var done := 1.0 - brute.charge_left() / total if total > 0.0 else 1.0
			pose = NEUTRAL.lerp(HUNCH, clampf(done * 2.5, 0.0, 1.0)) + Vector3(sin(_mode_time * 55.0) * TREMBLE, 0.0, 0.0)
		Mode.CHARGE:
			pose = pose.lerp(RAM, clampf(delta * FOLLOW * 2.0, 0.0, 1.0))
		Mode.STUN:
			pose = pose.lerp(SAG, clampf(delta * FOLLOW, 0.0, 1.0))
		Mode.MOVE:
			pose = pose.lerp(NEUTRAL, clampf(delta * FOLLOW, 0.0, 1.0))


func _apply_pose() -> void:
	model.scale = Vector3(_base_scale.x, _base_scale.y * pose.x, _base_scale.z)
	model.rotation.x = pose.y
	model.rotation.z = sin(_mode_time * 3.0) * SWAY if mode == Mode.STUN else 0.0
	# The model looks along -Z of this node: forward is -Z.
	model.position = Vector3(0.0, 0.0, -pose.z)


## The arms with the grab: up through the windup (as far as it has gone), up while
## the hero is held, down in ARMS_DOWN_SEC after.
func _raise_arms(brute: Brute, delta: float) -> void:
	match brute.state:
		Brute.State.GRAB_WINDUP:
			var total := brute.tune(&"brute/grab_windup")
			arms = clampf(1.0 - brute.grab_left() / total, 0.0, 1.0) if total > 0.0 else 1.0
		Brute.State.GRAB_HOLD:
			arms = 1.0
		_:
			arms = move_toward(arms, 0.0, delta / ARMS_DOWN_SEC)
	if _arms_raise != null:
		_arms_raise.amount = arms
