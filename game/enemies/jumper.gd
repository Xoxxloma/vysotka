## The jumper (§7): hops `jumper/keep_min`-`jumper/keep_max` from the hero and, with a leap token, leaps at him;
## its red aim circle follows him, then freezes `jumper/aim_lock` before landing (§7.2). Landed, it is stuck
## `jumper/stuck`, the window to kill or grab it; nothing breaks the flight off.
class_name Jumper
extends Enemy

enum State { IDLE, ROAM, LEAP, STUCK }

const TUNING: Dictionary[StringName, float] = {
	&"jumper/hp": 35.0,
	&"jumper/speed": 6.0,
	&"jumper/keep_min": 6.0,
	&"jumper/keep_max": 10.0,
	&"jumper/leap_cooldown": 3.0,
	&"jumper/aim_follow": 0.5,
	&"jumper/aim_lock": 0.3,
	&"jumper/aim_radius": 2.0,
	&"jumper/damage": 15.0,
	&"jumper/stuck": 1.0,
}
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"jumper/hp": Knob.TIER_HP,
	&"jumper/damage": Knob.TIER_DAMAGE,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"jumper/damage"]
## It hops about: a new spot of the ring every HOP_SEC (and as it reaches one),
## turning round the hero this much at most (radians), the spots this far off
## its line (metres).
const HOP_SEC := 0.7
const HOP_TURN := 1.2
## The flight: this high at its top (the look only; the body stays on the floor).
const LEAP_HEIGHT := 2.4
## Its first leap no sooner than this after it stepped in.
const FIRST_LEAP_SEC := 1.0
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
var telegraph: Telegraph

var _state_left: float = 0.0
var _cooldown_left: float = 0.0
var _hop_left: float = 0.0
var _roam_goal: Vector3 = Vector3.INF
var _leap_from: Vector3 = Vector3.ZERO
var _aim: Vector3 = Vector3.ZERO
var _leap_total: float = 0.0
var _visual_home: Vector3 = Vector3.ZERO
## Fixed per jumper (from its id): which way round the hero it hops first.
var _side: float = 1.0
var _clock: float = 0.0


## Its leap is its attack: its landing's blow (an area's).
func attack_tried() -> String:
	return "area" if state == State.LEAP else ""


func _init() -> void:
	role = &"jumper"


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	for key: StringName in AttackTokens.TUNING:
		AttackTokens.tune(key)
	_side = 1.0 if get_instance_id() % 2 == 0 else -1.0
	_cooldown_left = FIRST_LEAP_SEC
	if visual != null:
		_visual_home = visual.position


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"jumper/hp")


## True in the flight of its leap.
func is_leaping() -> bool:
	return state == State.LEAP


## §8ям.6 (Actor.in_swing): its leap - «Капремонт»'s cracked section does not move it off.
func in_swing() -> bool:
	return is_leaping()


## True in the window after its landing.
func is_stuck() -> bool:
	return state == State.STUCK


## Where its leap lands (the aim's centre); its place out of a leap.
func aim_point() -> Vector3:
	return _aim if state == State.LEAP else Flat.of(global_position)


## True while the aim follows the hero; false once it froze.
func aim_follows() -> bool:
	return state == State.LEAP and _leap_total - _state_left < tune(&"jumper/aim_follow")


## Seconds to the landing; 0 out of a leap.
func leap_left() -> float:
	return maxf(_state_left, 0.0) if state == State.LEAP else 0.0


## Nothing breaks the leap off (rules §7: in the flight it is not cut).
func stun(seconds: float) -> void:
	if state == State.LEAP:
		return
	super.stun(seconds)


## In the flight no push moves it.
func _push(impulse: Vector3, scale: float) -> void:
	if state == State.LEAP:
		return
	super._push(impulse, scale)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_clock += delta
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	super._physics_process(delta)


func _tick(delta: float) -> void:
	if state == State.LEAP:
		_fly(delta)
		return
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.ROAM)
		State.ROAM:
			_roam(delta)
		State.STUCK:
			stop()
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_enter(State.ROAM)


## A stun (out of the flight) drops whatever it did; the token goes back.
func _interrupt() -> void:
	if state == State.LEAP:
		return
	_enter(State.IDLE)


func _enter(next: State) -> void:
	state = next
	if next != State.LEAP:
		AttackTokens.release(self)
		telegraph.clear()
		_restore_height()
	match next:
		State.IDLE:
			stop()
		State.ROAM:
			stop()
			_hop_left = 0.0
			_roam_goal = Vector3.INF
		State.LEAP:
			stop()
			separation_enabled = false
			# The spring's launch and the whistle down from above.
			Events.sfx.emit(&"jumper_leap", global_position)
			Events.sfx.emit(&"jumper_fall", global_position)
			_leap_from = Flat.of(global_position)
			_aim = Flat.of(target.global_position)
			_leap_total = maxf(tune(&"jumper/aim_follow") + tune(&"jumper/aim_lock"), 0.05)
			_state_left = _leap_total
			# Over the others in the air: only the walls hold it.
			collision_layer = 0
			collision_mask = Layers.WORLD
			face(_aim - _leap_from)
			_draw_aim()
		State.STUCK:
			stop()
			separation_enabled = true
			_state_left = tune(&"jumper/stuck")
			_cooldown_left = tune(&"jumper/leap_cooldown")


## Hops about the ring round the hero; leaps with a token when its cooldown is out.
func _roam(delta: float) -> void:
	var hero := Flat.of(target.global_position)
	var distance := distance_to_target()
	if _cooldown_left <= 0.0 and distance <= tune(&"jumper/keep_max") + 1.0 and has_clear_line(target.global_position) \
			and AttackTokens.take(target, AttackTokens.LEAP, self):
		_enter(State.LEAP)
		return
	_hop_left -= delta
	if _hop_left <= 0.0 or _roam_goal == Vector3.INF or Flat.distance(_roam_goal, global_position) < 0.4:
		_hop_left = HOP_SEC
		_roam_goal = _ring_spot(hero)
	walk_to(_roam_goal, tune(&"jumper/speed") * pace(), delta)
	face(direction_to_target())


## A spot of the ring `jumper/keep_min`-`jumper/keep_max` round the hero, a
## hop round from where it is (chaotic: its own clock picks the size and the side).
func _ring_spot(hero: Vector3) -> Vector3:
	var offset := Flat.of(global_position) - hero
	var at := atan2(offset.z, offset.x) if offset.length() > 0.05 else 0.0
	var wobble := fposmod(_clock * 0.618034 + float(get_instance_id() % 97) * 0.1, 1.0)
	if wobble < 0.3:
		_side = -_side
	var radius := lerpf(tune(&"jumper/keep_min"), tune(&"jumper/keep_max"), fposmod(wobble * 1.7, 1.0))
	var spot := hero + Vector3(cos(at + _side * HOP_TURN * wobble), 0.0, sin(at + _side * HOP_TURN * wobble)) * radius
	if nav != null and not nav.is_walkable_line(spot, spot):
		return hero + offset.normalized() * radius if offset.length() > 0.05 else Flat.of(global_position)
	return spot


## One tick of the leap: the aim follows the hero, then freezes; the body goes
## from where it rose to where the aim is; it lands as the time runs out.
func _fly(delta: float) -> void:
	_state_left -= delta
	if is_instance_valid(target) and _leap_total - _state_left <= tune(&"jumper/aim_follow"):
		var wanted := Flat.of(target.global_position)
		if nav == null or nav.is_walkable_line(wanted, wanted):
			_aim = wanted
	var done := clampf(1.0 - _state_left / _leap_total, 0.0, 1.0)
	var there := _leap_from.lerp(_aim, done)
	var step := there - Flat.of(global_position)
	velocity = step / maxf(get_physics_process_delta_time(), 0.0001)  # §8яо.2: this tick's real time (its leap's clock the world's)
	move_and_slide()
	_keep_on_floor()
	if visual != null:
		visual.position = _visual_home + Vector3.UP * LEAP_HEIGHT * 4.0 * done * (1.0 - done)
	_draw_aim()
	if _state_left <= TIMER_EPSILON:
		_land()


func _draw_aim() -> void:
	telegraph.show_circle(_aim, tune(&"jumper/aim_radius"), clampf(1.0 - _state_left / _leap_total, 0.0, 1.0))


## The landing: the hero in the circle takes its blow; then the window. Its
## target gone mid-flight - it lands on no one.
func _land() -> void:
	Events.sfx.emit(&"jumper_land", global_position)
	velocity = Vector3.ZERO
	_restore_body()
	var at := Flat.of(global_position)
	var hurts := has_live_target()
	for found in player_hurtboxes_near(at, tune(&"jumper/aim_radius")):
		if not hurts:
			break
		var hit := HitInfo.make(tune(&"jumper/damage"), HitInfo.KIND_AREA, self, (Flat.of(found.global_position) - at).normalized(), 0.0)
		if found.health != null and found.health.invulnerable:
			found.health.note_dodged(hit)
			continue
		found.take_hit(hit)
	Events.camera_shake_requested.emit(0.25)
	_enter(State.STUCK)


func _restore_height() -> void:
	if visual != null:
		visual.position = _visual_home
