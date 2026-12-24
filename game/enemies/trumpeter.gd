## The trumpeter, tier 4's special (PalaceForce): from a place at a wall he warns a cone at the hero, then his
## blast hurts and pushes the hero alone (trumpet/*). Where he stands: trumpet_spot.gd; look: art/trumpeter_look.gd.
class_name Trumpeter
extends Enemy

## A blast went off (the record, the tests): the hero hit or not.
signal blasted(hero_hit: bool)

enum State { IDLE, MOVE, WARN, REST }

const ROLE := &"trumpeter"
const TUNING: Dictionary[StringName, float] = {
	&"trumpet/hp": 70.0,
	&"trumpet/damage": 16.0,
	&"trumpet/speed": 4.0,
	&"trumpet/first": 2.0,
	&"trumpet/warn": 0.8,
	&"trumpet/cooldown": 3.5,
	&"trumpet/rest": 0.4,
	&"trumpet/hold_min": 6.0,
	&"trumpet/hold_max": 10.0,
	&"trumpet/cone_m": 8.0,
	&"trumpet/cone_deg": 40.0,
	&"trumpet/push": 12.0,
	&"trumpet/elite_blasts": 2.0,
}
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"trumpet/hp": Knob.TIER_HP,
	&"trumpet/damage": Knob.TIER_DAMAGE,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"trumpet/damage"]
const SPOT := preload("res://enemies/trumpet_spot.gd")
const TAG := &"trumpet"
## His place is looked for again this often (s), and he is there within this (m).
const SPOT_EVERY := 1.0
const AT_SPOT := 0.4
## The cone's rays (a wall cuts each), the hero's body past its edge.
const CONE_RAYS := 12
const HERO_MARGIN := 0.3
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
var telegraph: Telegraph
## Blasts so far, of them the hero hit (tests, the record).
var blasts: int = 0
var hero_hits: int = 0
var _state_left: float = 0.0
var _cooldown_left: float = 0.0
var _blasts_left: int = 0
var _aim: Vector3 = Vector3.FORWARD
var _cone: PackedVector3Array = PackedVector3Array()
var _spot: Vector3 = Vector3.INF
var _spot_in: float = 0.0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	_cooldown_left = tune(&"trumpet/first")
	# Not all of a room's trumpeters look for their places on one frame (no chance: no rng).
	_spot_in = float(get_instance_id() % 10) * 0.1 * SPOT_EVERY


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"trumpet/hp")


## The place he goes to (INF: none yet).
func spot() -> Vector3:
	return _spot


func is_warning() -> bool:
	return state == State.WARN


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - WorldTime.delta(self, delta), 0.0)
	super._physics_process(delta)


func _exit_tree() -> void:
	AttackTokens.release(self)


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.MOVE)
		State.MOVE:
			_move(delta)
		State.WARN:
			_draw_cone()
			if _timer_done(delta):
				_blast()
				_enter(State.REST)
		State.REST:
			if _timer_done(delta):
				_enter(State.WARN if _blasts_left > 0 and _may_blow() else State.MOVE)


func _enter(next: State) -> void:
	var was := state
	state = next
	match next:
		State.IDLE, State.MOVE:
			if was == State.WARN or was == State.REST:
				_cooldown_left = maxf(_cooldown_left, tune(&"trumpet/cooldown"))
			_blasts_left = 0
			AttackTokens.release(self)
			stop()
			telegraph.clear()
		State.WARN:
			stop()
			_aim = direction_to_target()
			face(_aim)
			_cone = _cone_outline(Flat.of(global_position), _aim)
			_state_left = tune(&"trumpet/warn")
			_draw_cone()
			var look := _look()
			if look != null:
				look.windup(tune(&"trumpet/warn"))
			Events.sfx.emit(&"trumpet_windup", global_position)
		State.REST:
			stop()
			telegraph.clear()
			_state_left = tune(&"trumpet/rest") * rest_scale()


## The hero in reach - the warning; else on to his place.
func _move(delta: float) -> void:
	if _cooldown_left <= 0.0 and _may_blow() and AttackTokens.take(target, AttackTokens.SHOT, self):
		_blasts_left = maxi(roundi(tune(&"trumpet/elite_blasts")), 1) if is_elite else 1
		_enter(State.WARN)
		return
	var goal := _goal(delta)
	if goal == Vector3.INF or Flat.distance(goal, global_position) <= AT_SPOT:
		stop()
		face(direction_to_target())
		return
	walk_to(goal, tune(&"trumpet/speed") * pace(), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)


func _may_blow() -> bool:
	return distance_to_target() <= tune(&"trumpet/cone_m") and has_clear_line(target.global_position)


## Where he walks: his place at a wall (trumpet_spot.gd), looked for every SPOT_EVERY; none -
## a spot he sees the hero from at his range; the last of the room - at the hero.
func _goal(delta: float) -> Vector3:
	if is_last_in_room():
		return target.global_position if distance_to_target() > tune(&"trumpet/cone_m") * 0.8 else Vector3.INF
	_spot_in -= delta
	if _spot_in <= 0.0:
		_spot_in = SPOT_EVERY
		var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
		var hold := Vector2(tune(&"trumpet/hold_min"), tune(&"trumpet/hold_max"))
		var cone := Vector2(tune(&"trumpet/cone_m"), deg_to_rad(tune(&"trumpet/cone_deg")) * 0.5)
		_spot = SPOT.best(arena, global_position, target.global_position, SPOT.hazards(self, arena), hold, cone, body_radius)
	if _spot != Vector3.INF:
		return _spot
	return sight_spot(tune(&"trumpet/hold_min"), tune(&"trumpet/hold_max"), _sees_from, delta)


func _sees_from(point: Vector3) -> bool:
	return has_live_target() and _world_hit(point, target.global_position).is_empty()


## The blast: the hero in the cone hurt and pushed; nobody else.
func _blast() -> void:
	_blasts_left -= 1
	blasts += 1
	var origin := Flat.of(global_position)
	var half := deg_to_rad(tune(&"trumpet/cone_deg")) * 0.5
	var push := tune(&"trumpet/push")
	var hit_hero := false
	for found in player_hurtboxes_near(origin, tune(&"trumpet/cone_m") + HERO_MARGIN):
		var offset := Flat.of(found.global_position) - origin
		var away := offset.normalized() if offset.length() > 0.05 else _aim
		if _aim.angle_to(away) > half:
			continue
		# «Злые» (§8яу.39) and an elite's scale, said here: Enemy.tune scales by the role's prefix only.
		found.take_hit(HitInfo.make(tune(&"trumpet/damage"), HitInfo.KIND_AREA, self, away, push, TAG))
		hit_hero = true
	if hit_hero:
		hero_hits += 1
		Events.camera_shake_requested.emit(0.3)
	var look := _look()
	if look != null:
		look.strike()
	Events.sfx.emit(&"trumpet_blast", global_position)
	if _blasts_left <= 0:
		_cooldown_left = maxf(_cooldown_left, tune(&"trumpet/cooldown"))
	blasted.emit(hit_hero)


## The cone from `origin` along `aim`: its apex, then its arc, each ray cut by a wall.
func _cone_outline(origin: Vector3, aim: Vector3) -> PackedVector3Array:
	var reach := tune(&"trumpet/cone_m")
	var half := deg_to_rad(tune(&"trumpet/cone_deg")) * 0.5
	var out := PackedVector3Array([origin])
	for index in CONE_RAYS + 1:
		var direction := aim.rotated(Vector3.UP, lerpf(-half, half, float(index) / CONE_RAYS))
		var length := reach
		var hit: Variant = _world_hit(origin, origin + direction * reach).get("position")
		if hit is Vector3:
			var wall: Vector3 = hit
			length = maxf(Flat.distance(wall, origin) - BLAST_WALL_GAP, 0.0)
		out.append(origin + direction * length)
	return out


## The warning: the cone's edge, its fill growing from him over `trumpet/warn`.
func _draw_cone() -> void:
	if _cone.size() < 3:
		return
	var done := 1.0 - clampf(_state_left / maxf(tune(&"trumpet/warn"), 0.001), 0.0, 1.0)
	telegraph.show_blast(_cone[0], _cone, tune(&"trumpet/cone_m"), done)


func _interrupt() -> void:
	if state == State.WARN or state == State.REST:
		_enter(State.IDLE)
	else:
		AttackTokens.release(self)


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON


func _look() -> Tier3Look:
	return visual.get_node_or_null(^"Look") as Tier3Look if visual != null else null
