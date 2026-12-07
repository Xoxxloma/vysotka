## Rules §8яе.3 (the author's plan 26, step 11; D-078): the hero's copy - an
## enemy of the Host's studio, the hero's model in a cold white (CopyLook: no
## teal anywhere, an enemy's spot). Its `strength` (host/copy_scale_*: 0.5, 0.75)
## is what its blows and shots do of the hero's own; its health is a boss's number,
## not the hero's: host/copy_hp x strength (500 / 750) - from the hero's health a
## copy fell to one series, and two at 0.75 killed him with any build (the
## critic's). The pace of an enemy: before a series' first blow the windup
## host/copy_windup 0.4 s (a red sweep of its reach), then the hero's own blows -
## his reach, arc and interval (fists/*), his damage x strength, the third his
## finisher. Its dash the hero's (player/dash_*): off from the hero's strong strike's
## windup when its dash is ready, a window of host/copy_dash_window after; at a
## distance it closes in by it. Slice A: the fists and the dash; the drum's
## shots, the icon and the lie come with slices B-C.
class_name HostCopy
extends Enemy

## Its fight (a state each).
enum State { CHASE, WINDUP, SERIES, RECOVERY, DASH, WINDOW }

const ROLE := &"host_copy"
const SCENE := "res://enemies/host_copy.tscn"
## The series: its blows, the last the finisher.
const BLOWS := 3
## A dash closes in from this far (m) and stops this near.
const DASH_FROM := 6.0
const DASH_TO := 2.0
## Off from the hero's strong strike within its reach and this more.
const DODGE_MARGIN := 1.0
const TIMER_EPSILON := 0.00001

## What it does of the hero's own (its wave's, the Host's; set before its ready).
var strength: float = 0.5
var state: State = State.CHASE
var telegraph: Telegraph
## What its fight did (tests, the record).
var series_done: int = 0
var blows_struck: int = 0
var dashes: int = 0
var _state_left: float = 0.0
var _blow: int = 0
var _attack_direction: Vector3 = Vector3.FORWARD
var _dash_ready_in: float = 0.0
var _dash_direction: Vector3 = Vector3.ZERO
var _windup_at: float = -1.0
var _age: float = 0.0
## The seconds of the series' first blow after its windup began (tests read it).
var first_blow_after: float = -1.0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()


func _tuning() -> Dictionary[StringName, float]:
	return Host.TUNING


func _max_hp() -> float:
	return Host.tuned(&"host/copy_hp") * maxf(strength, 0.01)


## The hero's own number of `key` (his scripts' defaults).
static func hero(key: StringName) -> float:
	if Fists.TUNING.has(key):
		return Tuning.f(key, Fists.TUNING[key])
	if Strike.TUNING.has(key):
		return Tuning.f(key, Strike.TUNING[key])
	if Player.TUNING_DEFAULTS.has(key):
		return Tuning.f(key, Player.TUNING_DEFAULTS[key])
	return Tuning.f(key, 0.0)


## Its blow `index` (0-based) of a series: [damage, knockback] - the hero's x strength.
func blow_numbers(index: int) -> Vector2:
	var finisher := index >= BLOWS - 1
	var damage := hero(&"fists/finisher_damage" if finisher else &"fists/damage")
	var knock := hero(&"fists/finisher_knockback" if finisher else &"fists/knockback")
	return Vector2(damage * strength, knock)


func _tick(delta: float) -> void:
	_age += delta
	_dash_ready_in = maxf(_dash_ready_in - delta, 0.0)
	if not has_live_target():
		stop()
		telegraph.clear()
		return
	match state:
		State.CHASE:
			if _dodge():
				return
			_chase(delta)
		State.WINDUP:
			face(_attack_direction)
			if _timer_done(delta):
				_enter(State.SERIES)
		State.SERIES:
			if _timer_done(delta):
				_strike_blow()
				_blow += 1
				if _blow >= BLOWS:
					series_done += 1
					_enter(State.RECOVERY)
				else:
					_state_left = hero(&"fists/interval")
		State.RECOVERY:
			if _timer_done(delta):
				_enter(State.CHASE)
		State.DASH:
			move_velocity = _dash_direction * _dash_speed()
			if _timer_done(delta):
				_enter(State.WINDOW)
		State.WINDOW:
			stop()
			face(direction_to_target())
			if _timer_done(delta):
				_enter(State.CHASE)


func _enter(next: State) -> void:
	state = next
	match next:
		State.CHASE:
			telegraph.clear()
			separation_enabled = true
		State.WINDUP:
			stop()
			separation_enabled = false
			_attack_direction = direction_to_target()
			face(_attack_direction)
			_blow = 0
			_windup_at = _age
			telegraph.show_polygon(Telegraph.sweep_outline(global_position, _attack_direction, hero(&"fists/range"), _half_arc(), 0.0))
			_state_left = Host.tuned(&"host/copy_windup")
		State.SERIES:
			telegraph.clear()
			_state_left = 0.0
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = hero(&"fists/finisher_recovery") * rest_scale()
		State.DASH:
			telegraph.clear()
			separation_enabled = false
			dashes += 1
			_dash_ready_in = hero(&"player/dash_cooldown")
			_state_left = hero(&"player/dash_duration")
			face(_dash_direction)
		State.WINDOW:
			stop()
			separation_enabled = true
			_state_left = Host.tuned(&"host/copy_dash_window")


## Stunned, grabbed or thrown: the windup or the series is dropped.
func _interrupt() -> void:
	telegraph.clear()
	_enter(State.CHASE)


func _chase(delta: float) -> void:
	var distance := distance_to_target()
	if distance <= hero(&"fists/range") * 0.9 and has_clear_line(target.global_position):
		_enter(State.WINDUP)
		return
	if distance >= DASH_FROM and _dash_ready_in <= 0.0 and has_clear_line(target.global_position):
		_dash_direction = direction_to_target()
		_enter(State.DASH)
		return
	walk_to(target.global_position, Host.tuned(&"host/copy_speed") * pace(), delta)
	face(move_velocity if move_velocity.length_squared() > 0.0001 else direction_to_target())


## Off from the hero's strong strike winding up within its reach: a dash aside
## and back, if its dash is ready (as the hero's is).
func _dodge() -> bool:
	if _dash_ready_in > 0.0 or not is_instance_valid(target):
		return false
	var strike := target.get_node_or_null(^"WeaponMount/Strike") as Strike
	if strike == null or not strike.is_winding_up():
		return false
	if distance_to_target() > hero(&"strike/range") + DODGE_MARGIN:
		return false
	var away := -direction_to_target()
	var side := away.cross(Vector3.UP).normalized() * (1.0 if get_instance_id() % 2 == 0 else -1.0)
	_dash_direction = (away + side * 0.6).normalized()
	_enter(State.DASH)
	return true


## One blow of the series: the hero's arc and reach, his damage x strength.
func _strike_blow() -> void:
	if _blow == 0 and _windup_at >= 0.0:
		first_blow_after = _age - _windup_at
	_attack_direction = direction_to_target()
	face(_attack_direction)
	var look := visual.get_node_or_null(^"Look") as CopyLook if visual != null else null
	if look != null:
		look.punch(_blow)
	var numbers := blow_numbers(_blow)
	var half := _half_arc()
	for found in player_hurtboxes_near(global_position, hero(&"fists/range")):
		var offset := flat(found.global_position) - flat(global_position)
		if offset.length() > 0.05 and _attack_direction.angle_to(offset) > half:
			continue
		var hit := HitInfo.make(numbers.x, HitInfo.KIND_MELEE, self, _attack_direction, numbers.y)
		if found.health != null and found.health.invulnerable:
			found.health.note_dodged(hit)
			continue
		found.take_hit(hit)
		blows_struck += 1


func _half_arc() -> float:
	return deg_to_rad(hero(&"fists/arc_deg")) * 0.5


func _dash_speed() -> float:
	return hero(&"player/dash_speed")


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON


## Seconds till its dash is ready again (0 ready).
func dash_ready_in() -> float:
	return _dash_ready_in
