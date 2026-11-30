## The look of the hero (D-037): it walks and runs on its clips; the punches of a
## series are three parts of Punch_Combo_1 (it has four blows: left, right, then
## left and right together for the finisher), the dash is the dive and roll of
## Roll_Dodge_1, the strike out of a dash is the finisher's double blow. The grab
## holds a frame with the left arm out; letting go (the throw) shoves with the right.
## Punching, it faces where it aims; moving, where it goes.
class_name HeroLook
extends CharacterVisual

const PUNCH := "Punch_Combo_1"
const ROLL := "Roll_Dodge_1"
## Seconds of Punch_Combo_1 for each punch of the series: from x to y. The blow
## lands near the start of each: the fists hit `fists/windup` after the press.
const PUNCHES: Array[Vector2] = [Vector2(0.50, 0.75), Vector2(0.82, 1.0), Vector2(1.02, 1.6)]
const PUNCH_SEC := 0.22
## The strike out of a dash: the double blow, quicker.
const DASH_STRIKE := Vector2(1.02, 1.45)
const DASH_STRIKE_SEC := 0.3
## The left arm stretched out (held while the hands are full), and the shove of the throw.
const ARM_OUT_AT := 0.62
const THROW := Vector2(1.25, 1.45)
const THROW_SEC := 0.18
## Roll_Dodge_1 from the dive to the end, over the dash and the moment after it.
const ROLL_FROM := 0.5
const ROLL_TO := 1.27
const ROLL_SEC := 0.36

var _fists: Fists
var _grab: Grab
var _was_dashing: bool = false
var _was_holding: bool = false


func _ready() -> void:
	super._ready()
	if host == null:
		return
	_fists = host.get_node_or_null(^"WeaponMount/Fists") as Fists
	_grab = host.get_node_or_null(^"WeaponMount/Grab") as Grab
	if _fists != null:
		_fists.swing_started.connect(_on_swing_started)


func _drive(delta: float) -> void:
	var player := host as Player
	if player != null and has_model():
		var dashing := player.is_dashing()
		if dashing and not _was_dashing:
			face(player.velocity)
			play_action(ROLL, ROLL_SEC, ROLL_FROM, ROLL_TO)
		_was_dashing = dashing
		var holding := _grab != null and _grab.is_holding()
		if holding and not _was_holding:
			hold_pose(PUNCH, ARM_OUT_AT)
		elif _was_holding and not holding:
			play_action(PUNCH, THROW_SEC, THROW.x, THROW.y)
		_was_holding = holding
		if holding:
			face(_fists.aim_direction() if _fists != null else player.velocity)
	super._drive(delta)


func _on_swing_started() -> void:
	if not has_model():
		return
	if _fists.is_dash_striking():
		face(host.call(&"last_dash_direction"))
		play_action(PUNCH, DASH_STRIKE_SEC, DASH_STRIKE.x, DASH_STRIKE.y)
		return
	face(_fists.aim_direction())
	var step := clampi(_fists.combo_step(), 0, PUNCHES.size() - 1)
	var duration := _fists.tune(&"fists/finisher_recovery") if _fists.is_finisher() else PUNCH_SEC
	play_action(PUNCH, duration, PUNCHES[step].x, PUNCHES[step].y)
