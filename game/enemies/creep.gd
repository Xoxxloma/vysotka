## The creep: runs at the target, winds up in place (the zone is drawn on the
## floor), lunges along the direction fixed at the start of the windup and
## damages what its arc sweeps over. A punch of the player during the windup or
## the lunge cancels the attack and stuns it for `creep/stagger`.
##
## Poise (rules 2.4, task 2, A3): a creep whose attack was cut
## `creep/poise_staggers` times within `creep/poise_window` seconds turns hard
## for `creep/poise_sec`: a punch (the strike out of a dash too) no longer cuts
## its attack, the damage goes through. It shakes all that time and flashes the
## red of danger as it turns.
##
## The windup starts from `creep/attack_range` (2 m, D-038: the lunge from 3.5 m
## of D-036 was rolled back by the author, the creep is faster and attacks more
## often instead).
class_name Creep
extends Enemy

enum State { IDLE, CHASE, WINDUP, LUNGE, RECOVERY }

const TUNING: Dictionary[StringName, float] = {
	&"creep/hp": 30.0,
	&"creep/speed": 6.6,
	&"creep/attack_range": 2.0,
	&"creep/windup": 0.4,
	&"creep/lunge_speed": 12.0,
	&"creep/lunge_duration": 0.2,
	&"creep/hit_range": 1.6,
	&"creep/hit_arc_deg": 100.0,
	&"creep/damage": 8.0,
	&"creep/recovery": 0.4,
	&"creep/stagger": 0.3,
	&"creep/poise_staggers": 2.0,
	&"creep/poise_window": 3.0,
	&"creep/poise_sec": 2.0,
	&"creep/knockback": 4.0,
}
const TIMER_EPSILON := 0.00001
## The shake of a hard creep (metres) and the flash as it turns.
const POISE_SHAKE := 0.05
const POISE_FLASH_SEC := 0.18

var state: State = State.IDLE
var telegraph: Telegraph

var _state_left: float = 0.0
var _attack_direction: Vector3 = Vector3.FORWARD
## The telegraphed zone as (x, z) points: hits never land outside it.
var _zone: PackedVector2Array = PackedVector2Array()
var _struck: Array[Hurtbox] = []
## Whether the hit taken last found the creep hard already (the run log reads it).
var last_hit_found_poised: bool = false
## How many times it turned hard.
var poise_count: int = 0
var _poise_left: float = 0.0
## When its attack was cut lately, by its own clock.
var _cut_at: Array[float] = []
var _clock: float = 0.0
var _visual_home: Vector3 = Vector3.ZERO
var _danger_material: StandardMaterial3D


func _init() -> void:
	role = &"creep"


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	if visual != null:
		_visual_home = visual.position
	_danger_material = StandardMaterial3D.new()
	_danger_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_danger_material.albedo_color = Palette.DANGER


func _physics_process(delta: float) -> void:
	_clock += delta
	super._physics_process(delta)
	if _poise_left <= 0.0:
		return
	_poise_left = maxf(_poise_left - delta, 0.0)
	if visual == null:
		return
	if _poise_left > 0.0:
		# A shake of its own clock, not of the global generator: no part of the run's chance.
		visual.position = _visual_home + Vector3(sin(_clock * 61.0), 0.0, cos(_clock * 53.0)) * POISE_SHAKE
	else:
		visual.position = _visual_home


## True while a punch does not cut its attack (rules 2.4).
func is_poised() -> bool:
	return _poise_left > 0.0


func poise_left() -> float:
	return _poise_left


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


## Seconds of the windup left; 0 outside the windup.
func windup_left() -> float:
	return maxf(_state_left, 0.0) if state == State.WINDUP else 0.0


func _max_hp() -> float:
	return tune(&"creep/hp")


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.CHASE)
		State.CHASE:
			_chase(delta)
		State.WINDUP:
			if _timer_done(delta):
				_enter(State.LUNGE)
		State.LUNGE:
			_strike()
			if _timer_done(delta):
				_enter(State.RECOVERY)
		State.RECOVERY:
			if _timer_done(delta):
				_enter(State.CHASE)


func _on_hit_taken(hit: HitInfo) -> void:
	last_hit_found_poised = is_poised()
	if hit.kind == HitInfo.KIND_MELEE and (state == State.WINDUP or state == State.LUNGE):
		if is_poised():
			# Hard: the damage goes through, the attack goes on.
			return
		stun(tune(&"creep/stagger"))
		_note_cut()


## One more attack cut: enough of them within the window and the creep turns hard.
func _note_cut() -> void:
	var window := tune(&"creep/poise_window")
	_cut_at.append(_clock)
	while not _cut_at.is_empty() and _cut_at[0] < _clock - window:
		_cut_at.pop_front()
	var needed := roundi(tune(&"creep/poise_staggers"))
	if needed <= 0 or _cut_at.size() < needed:
		return
	_cut_at.clear()
	_poise_left = tune(&"creep/poise_sec")
	poise_count += 1
	if flash_mesh != null:
		flash_mesh.material_override = _danger_material
		_flash_left = POISE_FLASH_SEC
	var look := visual.get_node_or_null(^"Look") as CharacterVisual if visual != null else null
	if look != null:
		look.flash_color(Palette.DANGER, POISE_FLASH_SEC)


## Stunned, grabbed or thrown: whatever it was doing is dropped.
func _interrupt() -> void:
	_enter(State.IDLE)


func _enter(next: State) -> void:
	state = next
	match next:
		State.IDLE, State.CHASE:
			stop()
			telegraph.clear()
			separation_enabled = true
		State.WINDUP:
			stop()
			separation_enabled = false
			_attack_direction = direction_to_target()
			face(_attack_direction)
			_struck.clear()
			var outline := Telegraph.sweep_outline(
				global_position,
				_attack_direction,
				tune(&"creep/hit_range"),
				_half_arc(),
				tune(&"creep/lunge_speed") * tune(&"creep/lunge_duration")
			)
			_zone = PackedVector2Array()
			for point in outline:
				_zone.append(Vector2(point.x, point.z))
			telegraph.show_polygon(outline)
			_state_left = tune(&"creep/windup")
		State.LUNGE:
			move_velocity = _attack_direction * tune(&"creep/lunge_speed")
			_state_left = tune(&"creep/lunge_duration")
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = tune(&"creep/recovery") * rest_scale()


func _chase(delta: float) -> void:
	if distance_to_target() <= tune(&"creep/attack_range") and has_clear_line(target.global_position):
		_enter(State.WINDUP)
		return
	walk_to(target.global_position, tune(&"creep/speed") * pace(), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(direction_to_target())


## Damages each player hurtbox inside the arc in front of the creep, once per attack.
func _strike() -> void:
	var half_arc := _half_arc()
	for found in player_hurtboxes_near(global_position, tune(&"creep/hit_range")):
		if _struck.has(found):
			continue
		var offset := flat(found.global_position) - flat(global_position)
		if offset.length() > 0.05 and _attack_direction.angle_to(offset) > half_arc:
			continue
		var centre := Vector2(found.global_position.x, found.global_position.z)
		if not Geometry2D.is_point_in_polygon(centre, _zone):
			continue
		var hit := HitInfo.make(
			tune(&"creep/damage"), HitInfo.KIND_CONTACT, self, _attack_direction, tune(&"creep/knockback")
		)
		# A target in its i-frames may still be caught later in the lunge; anything
		# else (a hit, or one absorbed by the target) is this attack's one strike.
		if found.health != null and found.health.invulnerable:
			continue
		_struck.append(found)
		found.take_hit(hit)


func _half_arc() -> float:
	return deg_to_rad(tune(&"creep/hit_arc_deg")) * 0.5


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON
