## Task 105.8 (docs/tasks/84_tier4_palace.md 84.1; the critic's plan .logs/critic/t105/plan.md
## §2.2): the Ballerina, tier 4's raider in the courier's place (PalaceForce). «Пируэт с
## красной полосой пути не меньше 0.6 с, режет и врагов. Врезалась в стену - падает на 2 с.»
## - She keeps a ring about the hero (RING, `ballerina/speed` 6 m/s), and with her gap over
##   (`ballerina/gap` 3 s after a pirouette), a clear line to him no farther than her run
##   less AIM_SPARE and the leap token (`ai/leap_tokens` 1: one pirouette at once) she aims.
## - The aim `ballerina/aim` 0.7 s: a red strip `ballerina/width` 1 m wide from her feet at
##   the hero, `ballerina/run_m` 12 m long or to the first wall - fixed where it was laid (a
##   step aside gets away; the strip she runs is the one shown the whole 0.7 s), its timer
##   growing over it (Q-18).
## - The pirouette: along the strip at `ballerina/run_speed` 12 m/s through bodies; whoever
##   is on it is cut once a run, `ballerina/damage` 22 - the hero; her own only while
##   enemy/friendly_fire is on (task 110, the author: «убрать френдли файер у крипов»: off).
## - A wall, a thing or a fallen batten met head on (the strip ended at it): she falls,
##   down `ballerina/fall` 2 s («упала - добей»). Her run out on the open floor: she sways
##   `ballerina/sway` 0.5 s on the spot (the critic's 84: «качание после пируэта - окно»).
## - Caught: a punch staggers her `ballerina/stagger` 0.5 s, a drum's shot stuns her
##   `ballerina/shot_stun` 1 s (the courier's rule); either breaks the aim or the run.
## Never an elite (the plan: an elite with double health loses «упала - добей»).
## Her look her model's (BallerinaLook, 105.2): the sprint, the spin her attack.
class_name Ballerina
extends Enemy

enum State { IDLE, APPROACH, AIM, RUN }

const ROLE := &"ballerina"
const TUNING: Dictionary[StringName, float] = {
	&"ballerina/hp": 45.0,
	&"ballerina/speed": 6.0,
	&"ballerina/damage": 22.0,
	&"ballerina/aim": 0.7,
	&"ballerina/run_speed": 12.0,
	&"ballerina/run_m": 12.0,
	&"ballerina/width": 1.0,
	&"ballerina/gap": 3.0,
	&"ballerina/fall": 2.0,
	&"ballerina/sway": 0.5,
	&"ballerina/stagger": 0.5,
	&"ballerina/shot_stun": 1.0,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"ballerina/damage"]
## Her ring round the hero while she waits (m): within RING_MAX she circles, farther she comes.
const RING := 6.0
const RING_MAX := 8.0
## She aims from no farther than her run less this (m): the strip goes on past the hero.
const AIM_SPARE := 2.0
## Her first pirouette no sooner than this after she came (s).
const FIRST := 1.0
## Round her ring this far ahead at a time (radians); her ring's point in a thing turns her
## back round for ORBIT_HOLD s.
const ORBIT_STEP := 0.5
const ORBIT_HOLD := 1.0
## A strip shorter than her run by more than this ended at a wall: she meets it.
const WALL_SPARE := 0.3
## A run that moved less than this share of its step for STALL_SEC is held: a wall.
const STALL_SHARE := 0.2
const STALL_SEC := 0.15
## The hero's body round his hurtbox's centre (m): the strip cuts what it overlaps.
const HERO_SPARE := 0.35
const CUT_TAG := &"ballerina"
const CUT_FLASH_SEC := 0.12
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
var telegraph: Telegraph
## Pirouettes begun, the hero cut, her own cut, walls met, runs out on the open floor
## (tests, the record).
var pirouettes: int = 0
var heroes_cut: int = 0
var own_cut: int = 0
var falls: int = 0
var sways: int = 0
var _gap_left: float = 0.0
var _aim_left: float = 0.0
var _sway_left: float = 0.0
var _stall_left: float = 0.0
var _from: Vector3 = Vector3.ZERO
var _way: Vector3 = Vector3.FORWARD
## The strip's length: her run or to the first wall.
var _length: float = 0.0
var _last_at: Vector3 = Vector3.ZERO
## Instance ids cut this run (once each).
var _cut: Dictionary = {}
var _turn: float = 1.0
var _turn_held: float = 0.0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	_gap_left = FIRST
	_turn = 1.0 if get_instance_id() % 2 == 0 else -1.0


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"ballerina/hp")


## Never an elite.
func make_elite() -> void:
	pass


## True from her aim to the end of her run.
func is_pirouetting() -> bool:
	return state == State.AIM or state == State.RUN


## The strip: where it starts, its way, its length (tests, the look).
func strip_from() -> Vector3:
	return _from


func strip_way() -> Vector3:
	return _way


func strip_length() -> float:
	return _length


## Seconds of her aim left (0 out of it).
func aim_left() -> float:
	return _aim_left if state == State.AIM else 0.0


func _physics_process(delta: float) -> void:
	var step := WorldTime.delta(self, delta)
	_gap_left = maxf(_gap_left - step, 0.0)
	_sway_left = maxf(_sway_left - step, 0.0)
	super._physics_process(delta)


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.APPROACH)
		State.APPROACH:
			_approach(delta)
		State.AIM:
			_aim_left -= delta
			stop()
			face(_way)
			if _aim_left <= TIMER_EPSILON:
				_enter(State.RUN)
			else:
				_draw()
		State.RUN:
			_run(delta)


func _enter(next: State) -> void:
	if state == State.RUN and next != State.RUN:
		collision_mask |= Layers.PLAYER_BODY | Layers.ENEMY_BODY
	state = next
	match next:
		State.IDLE, State.APPROACH:
			telegraph.clear()
			AttackTokens.release(self)
			separation_enabled = true
		State.AIM:
			pirouettes += 1
			separation_enabled = false
			stop()
			_from = flat(global_position)
			_way = direction_to_target()
			_length = _free_run(_from, _way, tune(&"ballerina/run_m"))
			_aim_left = tune(&"ballerina/aim")
			_cut.clear()
			face(_way)
			Events.sfx.emit(&"creep_windup", global_position)
			_look_call(&"windup", _aim_left)
			_draw()
		State.RUN:
			# Through bodies, the hero's and her own: she cuts them, they do not stop her.
			collision_mask &= ~(Layers.PLAYER_BODY | Layers.ENEMY_BODY)
			_last_at = flat(global_position)
			_stall_left = STALL_SEC
			move_velocity = _way * tune(&"ballerina/run_speed")
			_look_call(&"strike", _length / maxf(tune(&"ballerina/run_speed"), 0.01))


## About the hero: comes to her ring, circles it; her gap over, the line clear and the
## leap token hers - the aim.
func _approach(delta: float) -> void:
	if _sway_left > 0.0:
		stop()
		return
	var hero := flat(target.global_position)
	var offset := flat(global_position) - hero
	var distance := offset.length()
	var sees := has_clear_line(target.global_position)
	if _gap_left <= 0.0 and sees and distance <= tune(&"ballerina/run_m") - AIM_SPARE \
			and _walkable_to(hero) and AttackTokens.take(target, AttackTokens.LEAP, self):
		_enter(State.AIM)
		return
	var speed := tune(&"ballerina/speed") * pace()
	if distance > RING_MAX or not sees:
		walk_to(hero, speed, delta)
	else:
		walk_to(_ring_point(hero, offset, delta), speed, delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(-offset)


## Her line to the hero walkable for her body (the nav's): a strip begun into a table's
## corner would lay her down at once.
func _walkable_to(hero: Vector3) -> bool:
	if nav == null:
		return true
	var open := nav.nearest_open(Vector2(hero.x, hero.z))
	return nav.is_walkable_line(global_position, Vector3(open.x, 0.0, open.y))


## The next point of her ring round the hero; a point in a thing turns her round.
func _ring_point(hero: Vector3, offset: Vector3, delta: float) -> Vector3:
	_turn_held -= delta
	var at := atan2(offset.z, offset.x) if offset.length() > 0.05 else 0.0
	var goal := hero + Vector3(cos(at + _turn * ORBIT_STEP), 0.0, sin(at + _turn * ORBIT_STEP)) * RING
	if nav != null and not nav.is_walkable_line(goal, goal):
		if _turn_held <= 0.0:
			_turn = -_turn
			_turn_held = ORBIT_HOLD
		var open := nav.nearest_open(Vector2(goal.x, goal.z))
		goal = Vector3(open.x, 0.0, open.y)
	return goal


## One tick of the pirouette: whoever is on the strip by her is cut; a wall met lays her
## down; the strip run out - a wall at its end lays her down, the open floor sways her.
func _run(delta: float) -> void:
	var here := flat(global_position)
	var moved := here.distance_to(_last_at)
	_last_at = here
	_cut_around(here)
	if _wall_hit() or _stalled(moved, delta):
		_fall_down()
		return
	var left := _length - here.distance_to(_from)
	if left <= 0.05:
		if _length < tune(&"ballerina/run_m") - WALL_SPARE:
			_fall_down()
		else:
			_sway()
		return
	var speed := tune(&"ballerina/run_speed")
	move_velocity = _way * minf(speed, left / delta if delta > 0.0 else speed)
	face(_way)
	_draw()


## Held still in her run (nothing head on in the last step's collisions): a wall all the same.
func _stalled(moved: float, delta: float) -> bool:
	if moved >= tune(&"ballerina/run_speed") * delta * STALL_SHARE:
		_stall_left = STALL_SEC
		return false
	_stall_left -= delta
	return _stall_left <= 0.0


## Everyone whose body the strip by her covers, once a run: the hero and her own.
func _cut_around(here: Vector3) -> void:
	var half := tune(&"ballerina/width") * 0.5
	for found in player_hurtboxes_near(here, half + HERO_SPARE):
		var id := found.get_instance_id()
		if _cut.has(id):
			continue
		_cut[id] = true
		heroes_cut += 1
		found.take_hit(HitInfo.make(tune(&"ballerina/damage"), HitInfo.KIND_CONTACT, self, _way, 0.0, CUT_TAG))
		Events.sfx.emit(&"creep_hit", found.global_position)
	if tune(&"enemy/friendly_fire") <= 0.0:
		return
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		var id := other.get_instance_id()
		if _cut.has(id) or not other._takes_space() or other.is_thrown():
			continue
		if flat_distance(other.global_position, here) > half + other.body_radius:
			continue
		_cut[id] = true
		own_cut += 1
		other.hurtbox.take_hit(HitInfo.make(tune(&"ballerina/damage"), HitInfo.KIND_AREA, self, _way, 0.0, CUT_TAG))
		var look := other.visual.get_node_or_null(^"Look") as CharacterVisual if other.visual != null else null
		if look != null:
			look.flash_color(Palette.WHITE, CUT_FLASH_SEC)


## Her last step met a wall or a thing head on.
func _wall_hit() -> bool:
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var body := collision.get_collider() as CollisionObject3D
		if body == null or body.collision_layer & (Layers.WORLD | Layers.RAIL) == 0:
			continue
		var normal := flat(collision.get_normal())
		if normal.length_squared() > 0.25 and normal.normalized().dot(_way) <= -0.5:
			return true
	return false


## How far her body runs from `from` along `way` before a wall, a thing or an edge,
## `limit` at most (what stands in her way ends her run: she breaks nothing).
func _free_run(from: Vector3, way: Vector3, limit: float) -> float:
	if not is_inside_tree():
		return limit
	var shape := SphereShape3D.new()
	shape.radius = body_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(from.x, body_radius + 0.05, from.z))
	query.motion = way * limit
	query.collision_mask = Layers.WORLD | Layers.RAIL
	var share := get_world_3d().direct_space_state.cast_motion(query)
	if share.is_empty():
		return limit
	return maxf(limit * share[0], 0.0)


## Into a wall: down for ballerina/fall.
func _fall_down() -> void:
	falls += 1
	_gap_left = tune(&"ballerina/gap")
	DustCloud.puff(global_position, get_parent())
	stop()
	_enter(State.APPROACH)
	stun(tune(&"ballerina/fall"))


## Her run out on the open floor: she sways on the spot ballerina/sway.
func _sway() -> void:
	sways += 1
	_gap_left = tune(&"ballerina/gap")
	_sway_left = tune(&"ballerina/sway")
	stop()
	_enter(State.APPROACH)


## The strip: in her aim the whole of it with its timer growing; in her run what is left.
func _draw() -> void:
	var to := _from + _way * maxf(_length, 0.05)
	var width := tune(&"ballerina/width")
	if state == State.RUN:
		var here := flat(global_position)
		telegraph.show_path(here, to, here, width)
		return
	var total := maxf(tune(&"ballerina/aim"), 0.001)
	var done := clampf(1.0 - _aim_left / total, 0.0, 1.0)
	telegraph.show_path(_from, to, _from + _way * maxf(_length * done, 0.05), width)


func _look_call(method: StringName, seconds: float) -> void:
	var look := visual.get_node_or_null(^"Look") if visual != null else null
	if look != null and look.has_method(method):
		look.call(method, seconds)


## Caught: a punch staggers her, a drum's shot stuns her longer.
func _on_hit_taken(hit: HitInfo) -> void:
	if health.is_dead():
		return
	if hit.kind == HitInfo.KIND_DRUM:
		stun(tune(&"ballerina/shot_stun"))
	elif hit.kind == HitInfo.KIND_MELEE:
		stun(tune(&"ballerina/stagger"))


func _interrupt() -> void:
	if is_pirouetting():
		_gap_left = maxf(_gap_left, tune(&"ballerina/gap"))
		var look := visual.get_node_or_null(^"Look") if visual != null else null
		if look != null and look.has_method(&"stop_attack"):
			look.call(&"stop_attack")
	_enter(State.IDLE)
