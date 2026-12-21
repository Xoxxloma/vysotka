## The brute: walks at the target and slams the area around itself. The circle
## is fixed where the brute stood when the telegraph began and grows on the
## floor until it lands: hitting it up close is fine, staying is not. On the
## Bottom it hurts and pushes the brute's own in the circle too (rules §7.4).
##
## Further off (till task 60.1; since 60.9 the loader's thrust only), the
## piston (rules §7, D-035): a windup of `brute/piston_windup` with a strip of
## `brute/piston_width` x `brute/piston_length` on the floor towards the target,
## fixed at the start; then the blow to everybody in the strip, the brute's own
## too, and the piston is jammed for `brute/piston_jam`: the main window.
## Further than `brute/charge_min_range` with a clear line, no more often than
## every `brute/charge_cooldown` (D-040): the charge across the room. It crouches
## and its piston hisses for `brute/charge_windup`, the path drawn on the floor;
## then it runs straight at where the target stood as the windup began, at
## `brute/charge_speed`, `brute/charge_length` at most. Whoever it runs into, its
## own too, takes `brute/charge_damage` and is thrown aside at
## `brute/charge_knockback`; an enemy lies `brute/charge_knockdown`, flashes, and
## dust rises where it was struck. Into a wall or a column: stunned for
## `brute/charge_stun`, the window to punish it.
##
## Pushed four times weaker than others, never staggered by punches and never
## grabbed; a thrown enemy stops at it. Modules stun it like anybody else.
##
## Task 4: it walks at `brute/speed` (0.9 of a creep's: slow are only its
## windups); the piston's rebar sticks in the floor `brute/piston_stuck` after
## the blow, the brute open. The grab of the hero: him within `brute/grab_range`
## and within GRAB_CONE_DEG in front of it, it winds up `brute/grab_windup` with
## a small red zone before its hands; a dash in the windup gets away (a punch does
## not stop it, a stun does); caught, he is held `brute/grab_hold` - lifted and
## thrown down - and takes `brute/grab_damage_frac` of his maximum health.
##
## Task 60.1 (the author on build task-59: «громилы на первом уровне нерабочие,
## разгон очень долгий… будто бы громилы на втором уровне куда более удачные»):
## between attacks `brute/rest`; further than `brute/charge_min_range` the charge
## (up to `brute/charge_max`, its cooldown counted from the run's end), the aim
## following the hero the first `brute/charge_aim_track` of the windup, then still -
## only where its body runs to him (_free_run): by the eye-line alone it wound up at
## an inner corner, ran a metre into it and stood stunned there. Task 60.2: its blows
## never hurt its own (`brute/friendly_fire` 0); task 110: nor the loader's (`enemy/friendly_fire` 0).
## Task 60.9 (the author: «не говорил переделывать громилу 1 в 1 как погрузчик …
## свои уникальные атаки … атаку по кругу, резкое сближение и атака рукой»): its own
## set by where the hero is - up close in front the grab (task 4's numbers), up close
## behind or at its side the slam round itself (`brute/slam_close` 1, D-038), from
## `brute/leap_from` 3 m to the charge's 6 m «Наскок» (brute_leap.gd), further the
## charge. No piston of its own (the piston's code is the loader's thrust's).
## Task 60.12 (QA's R-103): in front past its hands and nearer than 3 m no slam - it
## steps in for the grab.
class_name Brute
extends Enemy

## LEAP_WINDUP, LEAP: task 60.9's «Наскок» (brute_leap.gd).
enum State { IDLE, CHASE, TELEGRAPH, RECOVERY, PISTON, JAMMED, CHARGE_WINDUP, CHARGE, GRAB_WINDUP, GRAB_HOLD, LEAP_WINDUP, LEAP }
const LEAP_MOVES := preload("res://enemies/brute_leap.gd")
## Task 47.7 (QA's list Nos. 21, 25, 27): the sounds of its states as it enters them
## (the windups of the piston and the charge: Events' own, AudioDirector's); the
## loader, its kind, says its own (_state_sounds()). Untyped: QA's knob lookup asks
## this file's dictionaries by a knob's name.
const STATE_SOUNDS := {State.TELEGRAPH: &"brute_slam_windup", State.JAMMED: &"brute_jammed", State.CHARGE: &"brute_charge_run"}
## No. 34: a heavy step every this many metres walked.
const STEP_EVERY := 1.6
## A run (its charge, the loader's ram) held still between things none of which
## stands head on (a narrowing wedge: the wall check never sees a wall) is over as a
## crash once it made less than STALL_SHARE of its way in STALL_SEC (the soak of
## 4d21c068: a loader in CHARGE for good, the room never cleared).
const STALL_SEC := 0.25
const STALL_SHARE := 0.1

const TUNING: Dictionary[StringName, float] = {
	&"brute/hp": 120.0,
	## Rules §8ям.12б (31.17b, the author: «броню только на 30 % врагов»): the share
	## of the brutes and loaders of the waves armoured in the drum's loop.
	&"brute/armored_share": 0.3,
	## Task 4: 0.9 of the creep's walk (creep/speed 6.6).
	&"brute/speed": 6.0,
	&"brute/attack_range": 3.0,
	## Task 68.6 (the author: «удар вокруг … чуть-чуть ускорить»): the circle's
	## windup 0.65 s (was 0.8), above the 0.5 s floor of blows by area (§7а.2).
	&"brute/telegraph": 0.65,
	&"brute/slam_radius": 3.2,
	&"brute/damage": 25.0,
	&"brute/recovery": 0.8,
	&"brute/knockback_scale": 0.25,
	&"brute/knockback": 8.0,
	## Task 60.1: the piston on the loader's thrust (loader/thrust_*; were 0.9 s,
	## 1.6 x 7 m, a push of 14, stuck 1 s). Task 60.9: the brute strikes no piston -
	## these are the loader's thrust's keys (Loader.KEY_MAP); its range knobs gone.
	## Task 79.2 (the author: «ускорить выбрасывание рук у тяжеловесов на втором
	## лвле»): the loader's thrust 0.6 s (was 0.8), the red of a blow no shorter
	## than the Kadrovik's stamp's 0.6 s.
	&"brute/piston_windup": 0.6,
	&"brute/piston_width": 1.2,
	&"brute/piston_length": 6.0,
	&"brute/piston_damage": 20.0,
	&"brute/piston_knockback": 10.0,
	## Task 4: the rebar stuck in the floor after the blow (was brute/piston_jam 1.4).
	&"brute/piston_stuck": 0.8,
	## Task 60.1: the charge on the loader's ram - from 6 m (was 7) to 11 m (no
	## limit), every 2.5 s after the last ended (6 s from the last began), 14 m/s
	## (12) for 10 m (14); its aim follows the hero this long of the windup.
	&"brute/charge_min_range": 6.0,
	&"brute/charge_max": 11.0,
	&"brute/charge_cooldown": 2.5,
	## Task 79.2 (the author: «их разбег слишком долго (на первом и третьем лвле
	## разбег так же можно ускорить)»): the windup 0.7 s (was 1.0), the aim following
	## him its first 0.4 s (was 0.7) - still the last 0.3 s as before; the red no
	## shorter than 0.6 s (the Kadrovik's stamp's).
	&"brute/charge_windup": 0.7,
	&"brute/charge_aim_track": 0.4,
	&"brute/charge_speed": 14.0,
	## 0: no charge.
	&"brute/charge_length": 10.0,
	## Task 60.1: between its attacks (loader/rest).
	&"brute/rest": 1.5,
	## Task 60.2 (the author: «скорее всего френдли файер их можно убрать, они мне
	## вообще урона не наносят а своих бьют»): 1 - its slam, piston and charge hurt
	## its own too while enemy/friendly_fire is on (rules §7.4); 0 - never.
	&"brute/friendly_fire": 0.0,
	&"brute/charge_damage": 20.0,
	&"brute/charge_knockback": 10.0,
	&"brute/charge_stun": 1.75,
	&"brute/charge_knockdown": 1.0,
	## Task 4, the grab of the hero.
	&"brute/grab_windup": 0.7,
	## Task 4 (task 60.1's 2.1 back to it by 60.9: its own grab, in front).
	&"brute/grab_range": 1.6,
	&"brute/grab_hold": 0.5,
	&"brute/grab_damage_frac": 0.25,
	## 1: the slam round itself when the hero is within brute/attack_range (as
	## before task 4); 0 (task 4: up close in front the grab, behind and at the
	## side it is safe): no slam.
	## Task 60.9: 1 again - up close behind it and at its side (rules «Громила задания 60.9»).
	&"brute/slam_close": 1.0,
	## Task 14 (rules §8ж.4): the brute as big as the elite one was (D-043) - its
	## model, body, route grid and the zones of its blows (the slam's radius, the
	## piston's width, the grab's reach and zone); the elite brute this much more.
	## Its health and damage stay.
	&"brute/scale": 1.2,
	&"elite/brute_scale": 1.15,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [
	&"brute/charge_damage",
	&"brute/damage",
	&"brute/grab_damage_frac",
	&"brute/leap_damage",
	&"brute/piston_damage",
]
## The grab: the cone in front it catches in (the whole angle), the zone drawn
## before its hands (this wide), how high the hero is lifted, where he is held.
const GRAB_CONE_DEG := 60.0
const GRAB_ZONE_WIDTH := 1.2
const GRAB_LIFT := 1.3
const GRAB_HOLD_OUT := 0.45
## Of the hold, this share lifts him; the rest throws him down.
const GRAB_LIFT_SHARE := 0.7
## Held in grab_slam's hands (the lead: in them, a little off its chest): his
## middle HELD_DEPTH beyond them (they hold his near side), his feet HELD_CHEST
## under them, never nearer its middle than its body and HELD_CLEAR.
const HELD_DEPTH := 0.2
const HELD_CHEST := 0.9
const HELD_CLEAR := 0.1
## The tag of the grab's blow: the run log names it brute_grab.
const GRAB_TAG := &"grab"
const GRAB_SHAKE := 0.5
const SLAM_SHAKE := 0.6
const PISTON_SHAKE := 0.45
const CHARGE_SHAKE := 0.55
const PISTON_TAG := &"piston"
const CHARGE_TAG := &"charge"
const TIMER_EPSILON := 0.00001
## Whoever's centre comes this close to the charging brute's body is run into:
## the hero's body radius (the strip on the floor is as wide).
const CHARGE_REACH := 0.4
## A hazard this far beside the charge's path is on it (rules §2а.8), and the
## ring it is lit with is this wide.
const HAZARD_MARGIN := 0.5
const HAZARD_RING := 0.9
## The body that finds the path rides this high over the floor (which is a
## `world` body too): anything taller stops a charge.
const CHARGE_FLOOR_GAP := 0.05
## A struck enemy flashes white this long: the friendly fire is seen (D-040).
const CHARGE_FLASH_SEC := 0.3

var state: State = State.IDLE
var telegraph: Telegraph

var _state_left: float = 0.0
var _state_total: float = 0.0
var _slam_centre: Vector3 = Vector3.ZERO
## The slam's circle cut by walls: what is drawn and what is hit.
var _slam_outline: PackedVector3Array = PackedVector3Array()
## The piston's strip: where it starts on the floor and which way it goes.
var _piston_from: Vector3 = Vector3.ZERO
var _piston_direction: Vector3 = Vector3.FORWARD
## The charge: where it starts, which way, how far it can go before a wall, how
## far it went, who it struck (instance ids), the next one no sooner than this.
var _charge_from: Vector3 = Vector3.ZERO
var _charge_direction: Vector3 = Vector3.FORWARD
var _charge_reach: float = 0.0
var _charge_travelled: float = 0.0
var _charge_last_at: Vector3 = Vector3.ZERO
var _charge_struck: Dictionary[int, bool] = {}
## Task 47.7: metres walked since its last step's sound.
var _walked: float = 0.0
## The run's stall check: its window's seconds, the way made and the way meant.
var _stall_time: float = 0.0
var _stall_moved: float = 0.0
var _stall_meant: float = 0.0
var _charge_cooldown_left: float = 0.0
## Task 60.1: seconds before its next attack (brute/rest after one); seconds of the
## charge's windup gone (its aim follows the hero before brute/charge_aim_track).
var _rest_after: float = 0.0
var _aim_for: float = 0.0
## Task 60.9: its «Наскок»; its knobs with its own (_tuning).
var _leap = LEAP_MOVES.new(self)
var _all_tuning: Dictionary[StringName, float] = {}
## The grab: which way it reaches (fixed as the windup begins), the hero held.
var _grab_direction: Vector3 = Vector3.FORWARD
var _held: Player = null
## §8ям.12б: its armour's draw, set by the wave it comes with (WaveDirector); -1
## for one put by no wave (a test's, a script's) - armoured as before.
var armored_roll: float = -1.0


func _init() -> void:
	role = &"brute"


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	# Rules §8в.13: in the drum's loop it comes armoured - since §8ям.12б only
	# brute/armored_share of the waves' (an elite always).
	if Guards.loop_on() and health != null and wears_armor():
		BruteArmor.attach(self)


## §8ям.12б: armoured in the loop - an elite, one of no wave's draw, or by its draw.
func wears_armor() -> bool:
	return is_elite or armored_roll < 0.0 or armored_roll < Tuning.f(&"brute/armored_share", TUNING[&"brute/armored_share"])


## Its armour (rules §8в.13); null outside the drum's loop.
func armor() -> BruteArmor:
	return guard_of(BruteArmor) as BruteArmor


## Centre of the slam being telegraphed.
func slam_centre() -> Vector3:
	return _slam_centre


## The piston's strip on the floor (flat world points, in order round it).
func piston_outline() -> PackedVector3Array:
	var side := _piston_direction.cross(Vector3.UP) * _zone(&"brute/piston_width") * 0.5
	var to := _piston_from + _piston_direction * tune(&"brute/piston_length")
	return PackedVector3Array([_piston_from - side, _piston_from + side, to + side, to - side])


## Seconds of the piston's windup left before the blow; 0 when no piston is wound up.
func piston_left() -> float:
	return maxf(_state_left, 0.0) if state == State.PISTON else 0.0


## Which way the piston being wound up will strike.
func piston_direction() -> Vector3:
	return _piston_direction


## True when `point` (flat) lies in the piston's strip.
func in_piston_strip(point: Vector3) -> bool:
	var offset := flat(point) - _piston_from
	var along := offset.dot(_piston_direction)
	var across := absf(offset.dot(_piston_direction.cross(Vector3.UP)))
	return along >= 0.0 and along <= tune(&"brute/piston_length") and across <= _zone(&"brute/piston_width") * 0.5


## Seconds of the charge's windup left; 0 out of it (in the run too).
func charge_left() -> float:
	return maxf(_state_left, 0.0) if state == State.CHARGE_WINDUP else 0.0


## True while it winds up a charge or runs it.
func is_charging() -> bool:
	return state == State.CHARGE_WINDUP or state == State.CHARGE


## Which way the charge goes.
func charge_direction() -> Vector3:
	return _charge_direction


## The charge's path on the floor (flat world points, in order round it): from the
## brute's start to the first wall or `brute/charge_length`, as wide as who it
## runs into.
func charge_outline() -> PackedVector3Array:
	var side := _charge_direction.cross(Vector3.UP) * _charge_half_width()
	var to := _charge_from + _charge_direction * _charge_reach
	return PackedVector3Array([_charge_from - side, _charge_from + side, to + side, to - side])


## Seconds to the next charge it may start.
func charge_cooldown_left() -> float:
	return _charge_cooldown_left


## Seconds of the grab's windup left; 0 out of it.
func grab_left() -> float:
	return maxf(_state_left, 0.0) if state == State.GRAB_WINDUP else 0.0


## True while it winds up the grab or holds the hero.
func is_grabbing() -> bool:
	return state == State.GRAB_WINDUP or state == State.GRAB_HOLD


## The hero it holds; null when none.
func held() -> Player:
	return _held if is_instance_valid(_held) else null


## The zone before its hands the grab catches in (flat world points, in order
## round it): as long as `brute/grab_range`, GRAB_ZONE_WIDTH wide.
func grab_outline() -> PackedVector3Array:
	var from := flat(global_position)
	var side := _grab_direction.cross(Vector3.UP) * GRAB_ZONE_WIDTH * body_size * 0.5
	var to := from + _grab_direction * _zone(&"brute/grab_range")
	return PackedVector3Array([from - side, from + side, to + side, to - side])


## True when `point` is within `brute/grab_range` of it and within GRAB_CONE_DEG
## in front of it along `along`.
func in_grab_reach(point: Vector3, along: Vector3) -> bool:
	var offset := flat(point) - flat(global_position)
	if offset.length() > _zone(&"brute/grab_range"):
		return false
	if offset.length_squared() < 0.0001:
		return true
	return rad_to_deg(along.angle_to(offset)) <= GRAB_CONE_DEG * 0.5


## Drops the attack it is in, as a stun does (the module «Оглушение»): a held
## hero is let go unhurt.
func break_attack() -> void:
	_interrupt()


## Too heavy to lift: the player's grab is refused.
func can_be_grabbed() -> bool:
	return false


func stops_thrown() -> bool:
	return true


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	if _all_tuning.is_empty():
		_all_tuning.merge(TUNING)
		_all_tuning.merge(LEAP_MOVES.TUNING)
	return _all_tuning


func _grown_scale() -> float:
	return tune(&"brute/scale") * (tune(&"elite/brute_scale") if is_elite else 1.0)


## Its elite's size is in its body_size (elite/brute_scale): the model no more.
func _elite_model_scale() -> float:
	return body_size


## Task 14 (rules §8ж.4): a measure of the zone of its blows, `key`'s metres
## grown with its body.
func _zone(key: StringName) -> float:
	return tune(key) * body_size


func _max_hp() -> float:
	return tune(&"brute/hp")


func _knockback_scale() -> float:
	return tune(&"brute/knockback_scale")


## The strong strike pushes it harder than its own scale (rules §8в.1): the
## armour is to be broken against a hazard.
func _strike_knockback_scale() -> float:
	return Tuning.f(&"strike/brute_knockback_scale", Strike.TUNING[&"strike/brute_knockback_scale"])


## Stunned by a module: the slam being telegraphed never lands; a held hero is let go.
func _interrupt() -> void:
	_let_go()
	_enter(State.IDLE)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_charge_cooldown_left = maxf(_charge_cooldown_left - delta, 0.0)
	_rest_after = maxf(_rest_after - delta, 0.0)
	super._physics_process(delta)
	# Task 47.7 (No. 34): heard far off by its steps (the loader rolls).
	_walked += flat(velocity).length() * delta if role == &"brute" else 0.0
	if _walked >= STEP_EVERY:
		_walked = 0.0
		Events.sfx.emit(&"brute_step", global_position)


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.CHASE)
		State.CHASE:
			# A wall in between stops the blow: keep to the route, it leads round the wall.
			if _rest_after <= 0.0 and _pick_attack():
				return
			if _rest_after > 0.0 and distance_to_target() <= _zone(&"brute/attack_range"):
				# Task 60.9: up close it rests where it stands, not turning: behind it the slam comes.
				stop()
				return
			walk_to(target.global_position, tune(&"brute/speed") * pace(), delta)
			if move_velocity.length_squared() > 0.0001:
				face(move_velocity)
		State.TELEGRAPH:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_slam()
				_enter(State.RECOVERY)
			else:
				_draw_circle()
		State.RECOVERY, State.JAMMED:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_rest_after = tune(&"brute/rest")
				_enter(State.CHASE)
		State.PISTON:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_piston()
				_enter(State.JAMMED)
			else:
				_draw_strip()
		State.CHARGE_WINDUP:
			_state_left -= delta
			_aim_for += delta
			if _aim_for < tune(&"brute/charge_aim_track"):
				_aim_charge()
			if _state_left <= TIMER_EPSILON:
				_enter(State.CHARGE)
			else:
				_draw_charge()
		State.CHARGE:
			_run(delta)
		State.LEAP_WINDUP, State.LEAP:
			_leap.tick(delta)
		State.GRAB_WINDUP:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				if _seize():
					_enter(State.GRAB_HOLD)
				else:
					# He got away (a dash, or out of reach): the hands close on air.
					_enter(State.RECOVERY)
			else:
				_draw_grab()
		State.GRAB_HOLD:
			_state_left -= delta
			if _held == null or not is_instance_valid(_held) or not _held.is_seized():
				_release_hold()
				_enter(State.RECOVERY)
			elif _state_left <= TIMER_EPSILON:
				_throw_down()
				_enter(State.RECOVERY)
			else:
				_carry()


func _enter(next: State) -> void:
	var was := state
	state = next
	Events.sfx.emit(_state_sounds().get(next, &""), global_position)  # Task 47.7 (&"": none).
	if was == State.GRAB_HOLD and next != State.GRAB_HOLD:
		# Out of the hold by any way but its slam (its target lost, a crash): a hero
		# still in its hands is let go on the floor where he is - never left hanging
		# in them for the rest of the room (game-developer-3's find, task 31). After
		# the slam or a hold already broken it holds no one: nothing to do.
		_let_go()
	if (was == State.CHARGE or was == State.LEAP) and next != was:
		# Bodies stop it again.
		collision_mask |= Layers.PLAYER_BODY | Layers.ENEMY_BODY
	match next:
		State.IDLE, State.CHASE:
			stop()
			telegraph.clear()
			separation_enabled = true
		State.TELEGRAPH:
			stop()
			separation_enabled = false
			face(direction_to_target())
			_slam_centre = flat(global_position)
			_slam_outline = blast_outline(_slam_centre, _zone(&"brute/slam_radius"))
			_state_total = tune(&"brute/telegraph")
			_state_left = _state_total
			_draw_circle()
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = tune(&"brute/recovery") * rest_scale()
		State.PISTON:
			stop()
			separation_enabled = false
			_piston_direction = direction_to_target()
			face(_piston_direction)
			_piston_from = flat(global_position)
			_state_total = tune(&"brute/piston_windup")
			_state_left = _state_total
			_draw_strip()
			# Task 25, section 8: the piston hisses through its windup (as the ram's).
			Events.brute_piston_windup.emit(self)
		State.JAMMED:
			stop()
			telegraph.clear()
			separation_enabled = true
			_state_left = tune(&"brute/piston_stuck") * rest_scale()
		State.CHARGE_WINDUP:
			stop()
			separation_enabled = false
			_charge_direction = direction_to_target()
			face(_charge_direction)
			_charge_from = flat(global_position)
			_charge_reach = _free_run(_charge_from, _charge_direction, tune(&"brute/charge_length"))
			_charge_cooldown_left = tune(&"brute/charge_cooldown")
			_state_total = tune(&"brute/charge_windup")
			_state_left = _state_total
			_draw_charge()
			Events.brute_charge_windup.emit(self)
		State.GRAB_WINDUP:
			stop()
			separation_enabled = false
			_grab_direction = direction_to_target()
			face(_grab_direction)
			_state_total = tune(&"brute/grab_windup")
			_state_left = _state_total
			_draw_grab()
		State.GRAB_HOLD:
			stop()
			telegraph.clear()
			_state_total = tune(&"brute/grab_hold")
			_state_left = _state_total
			_carry()
		State.CHARGE:
			separation_enabled = false
			# It runs through bodies: whoever is in the way is struck and thrown aside.
			collision_mask &= ~(Layers.PLAYER_BODY | Layers.ENEMY_BODY)
			_start_run()
			_charge_struck.clear()
			_charge_last_at = flat(global_position)
			face(_charge_direction)
			move_velocity = _charge_direction * tune(&"brute/charge_speed")
			_draw_charge()


## Task 60.9 (rules «Громила задания 60.9»): its attack by where the hero is - further
## than brute/charge_min_range the charge (when it may, else it walks on); with a
## clear line up close in front (its grab's reach and cone) the grab; else within
## brute/attack_range behind it or at its side the slam round itself
## (brute/slam_close); from brute/leap_from «Наскок»; in front past its hands and
## nearer than that none - it steps in for the grab (60.12). True when one began.
func _pick_attack() -> bool:
	var distance := distance_to_target()
	if distance > tune(&"brute/charge_min_range"):
		if not _may_charge(distance):
			return false
		_aim_for = 0.0
		_enter(State.CHARGE_WINDUP)
		return true
	if not has_clear_line(target.global_position):
		return false
	if _may_grab():
		_enter(State.GRAB_WINDUP)
		return true
	# Task 60.12 (QA's R-103: in front past its hands it slammed, its grab all but never
	# came): the hero in front, past its hands, is no slam's - from leap_from the leap,
	# nearer it steps in (_tick walks on) and grabs. Behind it or at its side: the slam.
	if tune(&"brute/slam_close") > 0.0 and distance <= _zone(&"brute/attack_range") and not _grabbable_in_front():
		_enter(State.TELEGRAPH)
		return true
	if _leap.may(distance):
		_enter(State.LEAP_WINDUP)
		_leap.begin()
		return true
	return false


## The hero within reach in front of it (task 4: GRAB_CONE_DEG) and not in a dash.
func _may_grab() -> bool:
	var hero := target as Player
	if hero == null or tune(&"brute/grab_windup") < 0.0 or hero.is_dashing() or hero.is_seized():
		return false
	return in_grab_reach(hero.global_position, facing)


## Task 60.12: the hero (one it may grab: not held by another, its grab on) within
## its grab's cone in front of it, at any distance; a dash does not take him out.
## A target it cannot grab (not the hero, or held by another) is no grab's: the slam takes it.
func _grabbable_in_front() -> bool:
	var hero := target as Player
	if hero == null or tune(&"brute/grab_windup") < 0.0 or hero.is_seized():
		return false
	var offset := flat(hero.global_position) - flat(global_position)
	return offset.length_squared() < 0.0001 or rad_to_deg(facing.angle_to(offset)) <= GRAB_CONE_DEG * 0.5


## Task 60.1 (the loader's aim, §8яв.1): the charge's path turned at the hero again
## from where it stands - the first brute/charge_aim_track of the windup.
func _aim_charge() -> void:
	_charge_direction = direction_to_target()
	face(_charge_direction)
	_charge_from = flat(global_position)
	_charge_reach = _free_run(_charge_from, _charge_direction, tune(&"brute/charge_length"))


## The windup is over: the hero still in the zone (not dashing, not in the air) is caught.
func _seize() -> bool:
	var hero := target as Player
	if hero == null or not in_grab_reach(hero.global_position, _grab_direction) or hero.is_dashing():
		return false
	if not hero.seize(self, tune(&"brute/grab_hold")):
		return false
	Events.sfx.emit(&"brute_grab" if role == &"brute" else &"loader_lift", global_position)  # Task 47.7, Nos. 30, 41.
	_held = hero
	# Held in its hands, close to its chest: their bodies do not push apart.
	add_collision_exception_with(hero)
	return true


## Lets go of its hold (their bodies collide again); the hero it held, or null.
func _release_hold() -> Player:
	var hero := _held
	_held = null
	if hero != null and is_instance_valid(hero):
		remove_collision_exception_with(hero)
	return hero


## The hero held before it: lifted through GRAB_LIFT_SHARE of the hold, then
## brought down to the floor (the slam's motion, by code).
func _carry() -> void:
	if _held == null or not is_instance_valid(_held):
		return
	# Rules §8г.22 (the lead): in the hands of its grab_slam - across and up
	# with the middle of its hands, a little beyond them, off its chest.
	var look := SkinShell.look_of(self) as BruteLook
	if look != null:
		var hands := look.grab_hands()
		if hands.is_finite():
			var at := hands + _grab_direction * HELD_DEPTH
			var along := (at - global_position).dot(_grab_direction)
			if along < body_radius + HELD_CLEAR:
				at += _grab_direction * (body_radius + HELD_CLEAR - along)
			_held.carry_to(Vector3(at.x, maxf(at.y - HELD_CHEST, 0.0), at.z))
			return
	var total := maxf(_state_total, 0.001)
	var done := clampf(1.0 - _state_left / total, 0.0, 1.0)
	var height := GRAB_LIFT * body_size * (done / GRAB_LIFT_SHARE if done < GRAB_LIFT_SHARE else (1.0 - done) / (1.0 - GRAB_LIFT_SHARE))
	var at := flat(global_position) + _grab_direction * (body_radius + GRAB_HOLD_OUT * body_size)
	_held.carry_to(Vector3(at.x, maxf(height, 0.0), at.z))


## Down on the floor: `brute/grab_damage_frac` of his maximum health.
func _throw_down() -> void:
	var hero := _release_hold()
	if hero == null or not is_instance_valid(hero):
		return
	Events.sfx.emit(&"brute_throw_down", hero.global_position)  # Task 47.7, No. 31.
	# Where he was held down (by the clip's hands or the code's lift).
	var at := flat(hero.global_position)
	hero.release_seized(at)
	var amount := hero.health.max_hp * tune(&"brute/grab_damage_frac")
	hero.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_AREA, self, _grab_direction, 0.0, GRAB_TAG))
	DustCloud.puff(at, get_parent())
	Events.camera_shake_requested.emit(GRAB_SHAKE)


## Lets a held hero go unhurt where he is (stunned, dying, the room gone).
func _let_go() -> void:
	var hero := _release_hold()
	if hero != null and is_instance_valid(hero) and hero.is_seized():
		hero.release_seized(flat(hero.global_position))


## The small zone before its hands, filling as the windup runs out.
func _draw_grab() -> void:
	var done := 1.0 if _state_total <= 0.0 else clampf(1.0 - _state_left / _state_total, 0.0, 1.0)
	telegraph.show_polygon(grab_outline(), lerpf(Telegraph.ALPHA_ZONE * 0.6, Telegraph.ALPHA_STRONG, done))


func _draw_circle() -> void:
	var done := 1.0 if _state_total <= 0.0 else 1.0 - _state_left / _state_total
	telegraph.show_blast(_slam_centre, _slam_outline, _zone(&"brute/slam_radius"), done)


## Task 47.7: the sounds of its states by its kind (the loader's own).
func _state_sounds() -> Dictionary:
	return STATE_SOUNDS


func _slam() -> void:
	Events.sfx.emit(&"brute_slam", _slam_centre)  # Task 47.7, No. 22.
	for found in player_hurtboxes_near(_slam_centre, _zone(&"brute/slam_radius")):
		found.take_hit(_slam_hit(found.global_position))
	# On the Bottom the slam hurts the brute's own as well, pushing them outward
	# into walls (rules §2.15) and down the shaft (§2.14): rules §7; task 60.2: not the brute's.
	for other in _own_in(_slam_outline):
		other.hurtbox.take_hit(_slam_hit(other.global_position))
	# The ground shakes whether or not anyone was hit.
	Events.camera_shake_requested.emit(SLAM_SHAKE)


## The strip, and over it a second one that grows from the brute: the timer.
func _draw_strip() -> void:
	var done := 1.0 if _state_total <= 0.0 else clampf(1.0 - _state_left / _state_total, 0.0, 1.0)
	var length := tune(&"brute/piston_length")
	var to := _piston_from + _piston_direction * length
	var grown := _piston_from + _piston_direction * maxf(length * done, 0.05)
	# Q-18: the strip a full zone, its timer over it with a white front.
	telegraph.show_path(_piston_from, to, grown, _zone(&"brute/piston_width"))


## The blow of the piston: everybody in the strip and not behind a wall, the
## brute's own too (rules §7), damage and a push along the strip.
func _piston() -> void:
	Events.sfx.emit(&"brute_piston_hit", global_position)  # Task 47.7, No. 24.
	var length := tune(&"brute/piston_length")
	var middle := _piston_from + _piston_direction * length * 0.5
	var reach := Vector2(length * 0.5, _zone(&"brute/piston_width") * 0.5).length()
	for found in player_hurtboxes_near(middle, reach):
		if in_piston_strip(found.global_position) and has_clear_line(found.global_position):
			found.take_hit(_piston_hit())
	for other in _own_in(piston_outline(), global_position):
		other.hurtbox.take_hit(_piston_hit())
	Events.camera_shake_requested.emit(PISTON_SHAKE)


## Further than brute/charge_min_range and no further than brute/charge_max, a
## clear line, the last charge over brute/charge_cooldown ago, and room to run:
## task 60.1 - its body runs to him (within its radius of his spot, or its whole
## length). The eye-line passes an inner corner its body does not: it wound up there
## and ran a metre into the corner.
func _may_charge(distance: float) -> bool:
	var length := tune(&"brute/charge_length")
	if length <= 0.0 or tune(&"brute/charge_speed") <= 0.0:
		return false
	if distance <= tune(&"brute/charge_min_range") or distance > tune(&"brute/charge_max") or _charge_cooldown_left > 0.0:
		return false
	if not charge_line_clear(target.global_position):
		return false
	var way := minf(distance, length)
	return _free_run(flat(global_position), direction_to_target(), way) >= way - body_radius


## A clear line for a charge: what breaks is no wall to it (rules §2а.4).
func charge_line_clear(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(global_position.x, EYE_HEIGHT, global_position.z), Vector3(point.x, EYE_HEIGHT, point.z), Layers.WORLD
	)
	query.exclude = Breakables.bodies(self)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _charge_half_width() -> float:
	return body_radius + CHARGE_REACH


## How far a body of this brute runs from `from` along `direction` before a wall,
## a column or the edge of the shaft, `limit` at most.
func _free_run(from: Vector3, direction: Vector3, limit: float) -> float:
	var shape := SphereShape3D.new()
	shape.radius = body_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(from.x, body_radius + CHARGE_FLOOR_GAP, from.z))
	query.motion = direction * limit
	query.collision_mask = Layers.WORLD | Layers.RAIL
	# Task 5 (rules §2а.4): it breaks through the covers and the small things:
	# only what bears ends its run.
	query.exclude = Breakables.bodies(self)
	var share := get_world_3d().direct_space_state.cast_motion(query)
	if share.is_empty():
		return limit
	return maxf(limit * share[0], 0.0)


## During the windup: the path, and over it a second strip that grows: the timer.
## During the run: what is left of the path ahead.
func _draw_charge() -> void:
	var to := _charge_from + _charge_direction * maxf(_charge_reach, 0.05)
	# Rules §2а.8: a hazard on the path is lit with it (a ring round it).
	var rings: Array = []
	for hazard in hazards_on_path():
		rings.append([flat(hazard.global_position), HAZARD_RING])
	if state == State.CHARGE:
		var here := flat(global_position)
		telegraph.show_path(here, to, here, _charge_half_width() * 2.0, rings)
		return
	var done := 1.0 if _state_total <= 0.0 else clampf(1.0 - _state_left / _state_total, 0.0, 1.0)
	var grown := _charge_from + _charge_direction * maxf(_charge_reach * done, 0.05)
	# Q-18: the path a full zone, its timer over it with a white front.
	telegraph.show_path(_charge_from, to, grown, _charge_half_width() * 2.0, rings)


## The hazards (EnvTarget) the charge's path runs over or by (rules §2а.8): it
## sets them off on its way; they are lit with its telegraph.
func hazards_on_path() -> Array[EnvTarget]:
	var out: Array[EnvTarget] = []
	if not is_inside_tree():
		return out
	var from := flat(_charge_from)
	var length := maxf(_charge_reach, 0.0)
	var reach := _charge_half_width() + HAZARD_MARGIN
	for target in EnvTargets.targets(get_tree().root):
		if target.kind == EnvTarget.KIND_HATCH or target.kind == EnvTarget.KIND_EDGE:
			continue
		var offset := flat(target.global_position) - from
		var ahead := offset.dot(_charge_direction)
		if ahead < -reach or ahead > length + reach:
			continue
		if absf(offset.dot(_charge_direction.cross(Vector3.UP))) <= reach:
			out.append(target)
	return out


## One tick of the run: a wall met on the last step ends it stunned; whoever is
## in reach now is struck; the whole length run ends it.
func _run(delta: float) -> void:
	var here := flat(global_position)
	var moved := here.distance_to(_charge_last_at)
	_charge_last_at = here
	_charge_travelled += moved
	# Task 5 (rules §2а.4): the covers and the small things in its way break, the
	# hazards go off; the run goes on, unstunned.
	Breakables.charge_through(self, here, body_radius + CHARGE_REACH)
	var wall := _wall_met()
	if not wall.is_finite() and _stalled(moved, delta):
		wall = global_position
	if wall.is_finite():
		_crash(wall)
		return
	_strike_around()
	var speed := tune(&"brute/charge_speed")
	var left := tune(&"brute/charge_length") - _charge_travelled
	if left <= 0.0001:
		_charge_cooldown_left = tune(&"brute/charge_cooldown")  # Task 60.1: from the run's end.
		_enter(State.RECOVERY)
		return
	face(_charge_direction)
	move_velocity = _charge_direction * minf(speed, left / delta if delta > 0.0 else speed)
	_draw_charge()


## A run begins: its way and its stall check from nought.
func _start_run() -> void:
	_charge_travelled = 0.0
	_stall_time = 0.0
	_stall_moved = 0.0
	_stall_meant = 0.0


## The run's last step went `moved` of the way its speed meant (move_velocity, not
## yet turned this tick): true once a window of STALL_SEC made under STALL_SHARE of it.
func _stalled(moved: float, delta: float) -> bool:
	_stall_time += delta
	_stall_moved += moved
	_stall_meant += flat(move_velocity).length() * delta
	if _stall_time < STALL_SEC:
		return false
	var stalled := _stall_meant > 0.0 and _stall_moved < STALL_SHARE * _stall_meant
	_stall_time = 0.0
	_stall_moved = 0.0
	_stall_meant = 0.0
	return stalled


## Where the last step met a wall, a column or the edge of the shaft head on;
## Vector3.INF when it met none.
func _wall_met() -> Vector3:
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var body := collision.get_collider() as CollisionObject3D
		if body == null or body.collision_layer & (Layers.WORLD | Layers.RAIL) == 0:
			continue
		var normal := flat(collision.get_normal())
		if normal.length_squared() < 0.25:
			continue
		if normal.normalized().dot(_charge_direction) <= -0.5:
			# A thing that breaks is broken through, not run into (rules §2а.4).
			var thing := Breakables.of_body(self, body)
			if thing != null:
				thing.break_now(Breakable.CAUSE_CHARGE)
				continue
			return collision.get_position()
	return Vector3.INF


## Into a wall: the dust, the shake, and it is stunned for brute/charge_stun.
func _crash(at: Vector3) -> void:
	Events.sfx.emit(&"brute_wall_crash", at)  # Task 47.7, No. 29.
	stop()
	_enter(State.IDLE)
	DustCloud.puff(at, get_parent())
	Events.camera_shake_requested.emit(CHARGE_SHAKE)
	stun(tune(&"brute/charge_stun"))
	_charge_cooldown_left = tune(&"brute/charge_cooldown")  # Task 60.1: from the run's end.


## Everyone whose centre is within reach of the brute's body, once a charge:
## the hero, and its own (with enemy/friendly_fire on), who also lie
## brute/charge_knockdown, flash and raise dust.
func _strike_around() -> void:
	var here := flat(global_position)
	for found in player_hurtboxes_near(here, _charge_half_width()):
		var id := found.get_instance_id()
		if _charge_struck.has(id):
			continue
		_charge_struck[id] = true
		found.take_hit(_charge_hit(found.global_position))
	if tune(&"enemy/friendly_fire") <= 0.0 or not hurts_own():
		return
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		var id := other.get_instance_id()
		if _charge_struck.has(id) or not other._takes_space() or other.is_thrown():
			continue
		if flat_distance(other.global_position, here) > body_radius + other.body_radius + THROW_HIT_MARGIN:
			continue
		_charge_struck[id] = true
		var at := other.global_position
		other.hurtbox.take_hit(_charge_hit(at))
		DustCloud.puff(at, get_parent())
		var look := other.visual.get_node_or_null(^"Look") as CharacterVisual if other.visual != null else null
		if look != null:
			look.flash_color(Palette.WHITE, CHARGE_FLASH_SEC)
		if not other.health.is_dead():
			other.stun(tune(&"brute/charge_knockdown"))


## The charge's blow on whoever stands at `at`: thrown aside, away from the
## line, and on along the run.
func _charge_hit(at: Vector3) -> HitInfo:
	Events.sfx.emit(&"brute_charge_hit", at)  # Task 47.7, No. 28.
	var right := _charge_direction.cross(Vector3.UP)
	var side := (flat(at) - flat(global_position)).dot(right)
	var sign := 1.0 if side > 0.05 else (-1.0 if side < -0.05 else (1.0 if get_instance_id() % 2 == 0 else -1.0))
	var direction := (_charge_direction + right * sign).normalized()
	return HitInfo.make(
		tune(&"brute/charge_damage"), HitInfo.KIND_AREA, self, direction, tune(&"brute/charge_knockback"), CHARGE_TAG
	)


## Task 60.2 (rules §7.4): the brute's blows never hurt its own unless
## brute/friendly_fire is on; the loader's (its kind, §8яв.3а) as ever - both only
## while enemy/friendly_fire is on (enemies_in, _strike_around; task 110: off).
func hurts_own() -> bool:
	return role != &"brute" or tune(&"brute/friendly_fire") > 0.0


## Its own in `outline` its blow hurts (Enemy.enemies_in); none when it hurts none.
func _own_in(outline: PackedVector3Array, origin: Vector3 = Vector3.INF) -> Array[Enemy]:
	if not hurts_own():
		var none: Array[Enemy] = []
		return none
	return enemies_in(outline, origin)


func _piston_hit() -> HitInfo:
	return HitInfo.make(
		tune(&"brute/piston_damage"), HitInfo.KIND_AREA, self, _piston_direction, tune(&"brute/piston_knockback"), PISTON_TAG
	)


## The slam's blow on whoever stands at `at`: `brute/damage`, pushed away from
## the centre at `brute/knockback`.
func _slam_hit(at: Vector3) -> HitInfo:
	var outward := flat(at) - _slam_centre
	var direction := outward.normalized() if outward.length_squared() > 0.0001 else facing
	return HitInfo.make(tune(&"brute/damage"), HitInfo.KIND_AREA, self, direction, tune(&"brute/knockback"))
