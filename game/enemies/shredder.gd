## Task 71 (rules §8ях.8; the author's `tasks/tier3.md`: «служащий с
## уничтожителем бумаг на груди: 2 с затягивает к себе героя и бумаги вокруг,
## затем удар-«жевок» по тому, кто вплотную»; the answer - «рывок против тяги
## или бить сзади, пока затягивает»). The shredder, tier 3's close control:
## - he walks at `shredder/speed` 4 m/s; the hero within `shredder/reach` 5 m on a
##   clear line, `shredder/first` 2 s after he came and no sooner than
##   `shredder/cooldown` 5 s after his last pull, and no other shredder pulling:
##   the windup `shredder/pull_windup` 0.5 s - the red ring of his reach;
## - the pull `shredder/pull_sec` 2 s: the hero drawn to him at
##   `shredder/pull_speed` 4.5 m/s (walking away at 7 he gains 2.5 m/s; a dash
##   out past the reach ends it; walls hold him);
## - the chew: the windup `shredder/chew_windup` 0.4 s (a red arc
##   `shredder/chew_arc` 140° of `shredder/chew_reach` 1.6 m, a melee token when
##   one is free), `shredder/chew_damage` 28, thrown `shredder/chew_knock` 6 m;
##   he rests `shredder/rest` 1.2 s;
## - a hit on him from outside his front `shredder/front_deg` 120° while he pulls
##   (the windup and the chew's too) cuts it: stunned `shredder/back_stun` 1.2 s.
## `shredder/hp` 90. The papers round him - particles, later (the plan's 4).
## Task 77.1: planted from the pull's windup to the chew (is_planted) - no push
## but the strong strike's moves him.
## Task 94: the chew comes after every pull, a melee token free or not (its long
## warning the pull, as the Nomenklatura man's ram): with «Отдел» singles - creeps
## that keep the three tokens going round - three clerks near the hero left him no
## chew at all (0 of 3 pulls; 2 of 2 with two clerks or fewer).
## Numbers the plan's (section 4) where it has them, else §8ях.8.
class_name Shredder
extends Enemy

## His pull began and ended (the look's papers flying to him, game-developer-3).
signal pull_started
signal pull_ended

enum State { IDLE, CHASE, PULL_WINDUP, PULL, CHEW_WINDUP, REST }

const ROLE := &"shredder"
const TUNING: Dictionary[StringName, float] = {
	&"shredder/hp": 90.0,
	&"shredder/speed": 4.0,
	&"shredder/reach": 5.0,
	&"shredder/first": 2.0,
	&"shredder/cooldown": 5.0,
	&"shredder/pull_windup": 0.5,
	&"shredder/pull_sec": 2.0,
	&"shredder/pull_speed": 4.5,
	&"shredder/chew_windup": 0.4,
	&"shredder/chew_arc": 140.0,
	&"shredder/chew_reach": 1.6,
	&"shredder/chew_damage": 28.0,
	&"shredder/chew_knock": 6.0,
	&"shredder/rest": 1.2,
	&"shredder/front_deg": 120.0,
	&"shredder/back_stun": 1.2,
	# Task 71, the lead (tier 3's elites): an elite pulls this many times harder.
	&"shredder/elite_pull": 1.4,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"shredder/chew_damage"]
const HERO_FRICTION := 60.0
const CHEW_TAG := &"chew"
const TIMER_EPSILON := 0.00001
## The hero is drawn no nearer than this past both bodies (metres).
const PULL_STOP := 0.3

var state: State = State.IDLE
var telegraph: Telegraph
## Pulls begun, chews that struck, pulls cut from behind (tests, the record).
var pulls: int = 0
var chews_hit: int = 0
var cuts: int = 0
var _state_left: float = 0.0
var _cooldown_left: float = 0.0
var _chew_direction: Vector3 = Vector3.FORWARD
var _zone: PackedVector3Array = PackedVector3Array()
## The one shredder pulling the hero now (one at once, §8ях.8).
static var _puller: int = 0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	_cooldown_left = tune(&"shredder/first")


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"shredder/hp")


func is_pulling() -> bool:
	return state == State.PULL


## Task 77.1 (the author on task-76b: «шредеры вообще сломаны - они не наносят урон
## ВООБЩЕ»; his log: 123 blows of his on shredders, 2 chews in 5 rooms): planted
## from his pull's windup to his chew - the hero's fists and the drum push him no
## more. Pushed back by the series in the chew's windup he stood out of his own arc
## (1.6 m), and the chew of a hero who fought him whiffed. The strong strike still
## throws him (§8в.1: its push is its own).
func is_planted() -> bool:
	return state == State.PULL_WINDUP or state == State.PULL or state == State.CHEW_WINDUP


func _knockback_scale() -> float:
	return 0.0 if is_planted() else knockback_scale


func _strike_knockback_scale() -> float:
	return knockback_scale


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - WorldTime.delta(self, delta), 0.0)
	super._physics_process(delta)


func _exit_tree() -> void:
	_let_go()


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
		State.PULL_WINDUP:
			_draw_ring()
			if _timer_done(delta):
				_enter(State.PULL)
		State.PULL:
			# He does not turn while he pulls: the way to his back (§8ях.8).
			_pull(delta)
			_draw_ring()
			if state == State.PULL and _timer_done(delta):
				AttackTokens.take(target, AttackTokens.MELEE, self)  # Counted when free; the chew comes anyway (task 94).
				_enter(State.CHEW_WINDUP)
		State.CHEW_WINDUP:
			if _timer_done(delta):
				_chew()
				_enter(State.REST)
		State.REST:
			if _timer_done(delta):
				_enter(State.CHASE)


func _enter(next: State) -> void:
	var was := state
	state = next
	if was == State.PULL and next != State.PULL:
		_let_go()
		pull_ended.emit()
	if next != State.CHEW_WINDUP:
		AttackTokens.release(self)
	match next:
		State.IDLE, State.CHASE:
			stop()
			telegraph.clear()
		State.PULL_WINDUP:
			stop()
			face(direction_to_target())
			pulls += 1
			_puller = get_instance_id()
			_state_left = tune(&"shredder/pull_windup")
			var look := _look()
			if look != null and look.has_method(&"windup"):
				look.call(&"windup", tune(&"shredder/pull_windup") + tune(&"shredder/pull_sec") + tune(&"shredder/chew_windup"))
			Events.sfx.emit(&"brute_slam_windup", global_position)
		State.PULL:
			_puller = get_instance_id()
			_state_left = tune(&"shredder/pull_sec")
			pull_started.emit()
		State.CHEW_WINDUP:
			stop()
			_chew_direction = direction_to_target()
			face(_chew_direction)
			var outline := Telegraph.sweep_outline(global_position, _chew_direction, tune(&"shredder/chew_reach"), deg_to_rad(tune(&"shredder/chew_arc")) * 0.5, 0.0)
			_zone = outline
			telegraph.show_polygon(outline)
			_state_left = tune(&"shredder/chew_windup")
		State.REST:
			stop()
			telegraph.clear()
			_state_left = tune(&"shredder/rest") * rest_scale()
			_cooldown_left = maxf(_cooldown_left, tune(&"shredder/cooldown"))


func _chase(delta: float) -> void:
	if _cooldown_left <= 0.0 and distance_to_target() <= tune(&"shredder/reach") and has_clear_line(target.global_position) and _may_pull():
		_enter(State.PULL_WINDUP)
		return
	walk_to(target.global_position, tune(&"shredder/speed") * pace(), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(direction_to_target())


## One shredder pulls at once (§8ях.8): another waits.
func _may_pull() -> bool:
	if _puller == 0 or _puller == get_instance_id():
		return true
	var other := instance_from_id(_puller) as Shredder if is_instance_id_valid(_puller) else null
	if other == null or not other.is_inside_tree() or (other.state != State.PULL and other.state != State.PULL_WINDUP):
		_puller = 0
		return true
	return false


func _let_go() -> void:
	if _puller == get_instance_id():
		_puller = 0


## One tick of the pull: the hero within his reach drawn to him (walls hold him); out of it - over.
func _pull(delta: float) -> void:
	var hero := target as Player
	if hero == null:
		return
	var offset := Flat.of(global_position) - Flat.of(hero.global_position)
	if offset.length() > tune(&"shredder/reach") + 0.05:
		# A dash out of it (§8ях.8): the pull is over, no chew.
		_enter(State.REST)
		return
	if hero.is_dashing() or hero.is_seized():
		return
	var stop_at := body_radius + 0.4 + PULL_STOP
	var speed := tune(&"shredder/pull_speed") * (tune(&"shredder/elite_pull") if is_elite else 1.0)
	var step := minf(speed * delta, maxf(offset.length() - stop_at, 0.0))
	if step > 0.0:
		hero.move_and_collide(offset.normalized() * step)


## The chew: the hero in the arc takes shredder/chew_damage, thrown shredder/chew_knock.
func _chew() -> void:
	var look := _look()
	if look != null and look.has_method(&"strike"):
		look.call(&"strike")
	Events.sfx.emit(&"brute_slam", global_position)
	var half := deg_to_rad(tune(&"shredder/chew_arc")) * 0.5
	for found in player_hurtboxes_near(global_position, tune(&"shredder/chew_reach") + 0.4):
		var offset := Flat.of(found.global_position) - Flat.of(global_position)
		if offset.length() > 0.05 and _chew_direction.angle_to(offset.normalized()) > half:
			continue
		var friction := Tuning.f(&"player/friction", HERO_FRICTION)
		var push := sqrt(2.0 * friction * maxf(tune(&"shredder/chew_knock"), 0.0))
		found.take_hit(HitInfo.make(tune(&"shredder/chew_damage"), HitInfo.KIND_AREA, self, _chew_direction, push, CHEW_TAG))
		chews_hit += 1
		Events.camera_shake_requested.emit(0.35)


## A hit from outside his front while he pulls (its windup, the chew's) cuts it.
func _on_hit_taken(hit: HitInfo) -> void:
	if health.is_dead() or not (state == State.PULL_WINDUP or state == State.PULL or state == State.CHEW_WINDUP):
		return
	if hit.kind != HitInfo.KIND_MELEE and hit.kind != HitInfo.KIND_DRUM:
		return
	var from: Vector3 = hit.source.global_position if hit.source is Node3D and is_instance_valid(hit.source) else global_position - hit.direction
	var offset := Flat.of(from) - Flat.of(global_position)
	if offset.length() < 0.05:
		return
	if rad_to_deg(facing.angle_to(offset.normalized())) <= tune(&"shredder/front_deg") * 0.5:
		return
	cuts += 1
	stun(tune(&"shredder/back_stun"))


func _interrupt() -> void:
	if state == State.PULL_WINDUP or state == State.PULL or state == State.CHEW_WINDUP:
		_cooldown_left = maxf(_cooldown_left, tune(&"shredder/cooldown"))
	_enter(State.IDLE)


func _draw_ring() -> void:
	var total := tune(&"shredder/pull_windup") if state == State.PULL_WINDUP else tune(&"shredder/pull_sec")
	var done := 1.0 - clampf(_state_left / maxf(total, 0.001), 0.0, 1.0)
	var centre := Flat.of(global_position)
	telegraph.show_blast(centre, blast_outline(centre, tune(&"shredder/reach")), tune(&"shredder/reach"), done)


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON


func _look() -> Node:
	return visual.get_node_or_null(^"Look") if visual != null else null
