## Task 71, S12 (rules §8ях.9; the author's `tasks/tier3.md`: «худой служащий с
## портфелем, бегает вдвое быстрее героя и не останавливается: кружит, вбегает,
## бьёт портфелем со спины, уносится. Слабый - падает с одной серии»; «врезался
## в стену - на секунду упал»). The courier, tier 3's raider:
## - he circles the hero `courier/circle_min` 4.5 - `courier/circle_max` 6 m off
##   at `courier/speed` 6.5 m/s (77.2; was 13) (§8ях.9: farther, he runs out of the frame),
##   working round to his back, never standing;
## - behind him (the angle to where the hero looks over `courier/back_deg` 110°),
##   his raid's gap over, with the leap token (one raider at once, §8ях.10): the
##   warning `courier/warn` 0.25 s - the red line of the raid, fixed - then the
##   run along it at `courier/raid_speed` 13 m/s through the hero's spot and `courier/through` 5 m on; the hero
##   in reach once: `courier/damage` 12, thrown `courier/knock` 3 m; back to his
##   circle, the next raid no sooner than `courier/gap` 1 s (77.2; was 2);
## - caught: a punch staggers him `courier/stagger` 0.5 s, a drum's shot stuns
##   him `courier/shot_stun` 1 s, a wall met faster than `courier/wall_speed` 8 m/s
##   lays him down `courier/wall_stun` 1 s;
## - `courier/hp` 30: one series of fists (35) kills him. Never an elite.
## Task 71 (the critic's bot, seed 6, t2_sewing_hall: the last courier circled
## among the tables 180 s, the room never ended): `courier/patience` 1.5 s (77.2; was 5) circled
## with no raid - the hero never gives his back, a thing in the way - and he raids
## from any side, going at the hero round the things till he has the line; his
## walk at him gaining nothing for `courier/stuck_sec` 3 s - he is put at the room's
## way in nearest to him that has a route to the hero. His ring's point in a thing
## turns him back round for ORBIT_HOLD, not a flip every frame.
## Numbers the plan's S12 where it has them, else §8ях.9.
class_name Courier
extends Enemy

enum State { IDLE, CIRCLE, WARN, RUN }

const ROLE := &"courier"
const TUNING: Dictionary[StringName, float] = {
	&"courier/hp": 30.0,
	# Task 77.2 (the author on task-76b: «курьеры СЛИШКОМ быстрые они много бегают и в
	# целом почти ничего не делают ... ты его и догнать не можешь чтобы добить»): his
	# circle and his walk at the hero 6.5 m/s (was 13; the hero runs 7) - caught by a
	# plain run; only his raid's run along its red line keeps the old 13.
	&"courier/speed": 6.5,
	&"courier/raid_speed": 13.0,
	&"courier/circle_min": 4.5,
	&"courier/circle_max": 6.0,
	&"courier/back_deg": 110.0,
	# Task 77.2 («он бегал вокруг меня секунды 4 прежде чем попытаться ударить»): his
	# circle before a raid about 1-1.5 s - the first 1 s after he came (was 2), the
	# next 1 s after a raid (was 2), from any side 1.5 s after the last raid began
	# (was 5) when the hero never gives his back.
	&"courier/first": 1.0,
	&"courier/warn": 0.25,
	&"courier/damage": 12.0,
	&"courier/knock": 3.0,
	&"courier/through": 5.0,
	&"courier/gap": 1.0,
	&"courier/stagger": 0.5,
	&"courier/shot_stun": 1.0,
	&"courier/wall_stun": 1.0,
	&"courier/wall_speed": 8.0,
	&"courier/patience": 1.5,
	&"courier/stuck_sec": 3.0,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"courier/damage"]
## Round his circle this far ahead at a time (radians).
const ORBIT_STEP := 0.5
## His ring's point in a thing: the other way round for this long (s) before
## the hero's back may turn him again (a flip every frame stood him still).
const ORBIT_HOLD := 1.0
## A walk at the hero that came this much nearer (m) is going somewhere.
const STALL_GAIN := 0.5
## His pace in the warning (m/s): he gathers himself along the line, not standing.
const WARN_SPEED := 4.0
## His case reaches this far past both bodies (metres).
const CASE_REACH := 0.5
const HERO_FRICTION := 60.0
const LINE_WIDTH := 1.0
const RAID_TAG := &"courier"
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
## Raids begun, the hero struck, walls run into (tests, the record).
var raids: int = 0
var raids_hit: int = 0
var walls_met: int = 0
var telegraph: Telegraph
var _gap_left: float = 0.0
var _warn_left: float = 0.0
var _from: Vector3 = Vector3.ZERO
var _way: Vector3 = Vector3.FORWARD
var _length: float = 0.0
var _run: float = 0.0
var _struck: bool = false
var _turn: float = 1.0
var _ring_share: float = 0.5
var _patience_left: float = 0.0
var _turn_held: float = 0.0
var _stall_left: float = 0.0
var _stall_best: float = INF


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	_gap_left = tune(&"courier/first")
	_patience_left = tune(&"courier/patience")
	var seed_value := float(get_instance_id() % 7919)
	_ring_share = fposmod(seed_value * 0.414214, 1.0)
	_turn = 1.0 if int(seed_value) % 2 == 0 else -1.0


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"courier/hp")


## §8ях.3: never an elite («падает с одной серии» - the author's).
func make_elite() -> void:
	pass


func is_raiding() -> bool:
	return state == State.WARN or state == State.RUN


func _physics_process(delta: float) -> void:
	_gap_left = maxf(_gap_left - WorldTime.delta(self, delta), 0.0)
	super._physics_process(delta)


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.CIRCLE)
		State.CIRCLE:
			_circle(delta)
		State.WARN:
			_warn_left -= delta
			move_velocity = _way * WARN_SPEED
			face(_way)
			_draw()
			if _warn_left <= TIMER_EPSILON:
				_enter(State.RUN)
		State.RUN:
			_raid(delta)


func _enter(next: State) -> void:
	if state == State.RUN and next != State.RUN:
		collision_mask |= Layers.PLAYER_BODY | Layers.ENEMY_BODY
	state = next
	match next:
		State.IDLE, State.CIRCLE:
			telegraph.clear()
			AttackTokens.release(self)
			separation_enabled = true
		State.WARN:
			raids += 1
			_patience_left = tune(&"courier/patience")
			_stall_best = INF
			separation_enabled = false
			_from = Flat.of(global_position)
			var hero := Flat.of(target.global_position)
			var to_hero := hero - _from
			_way = to_hero.normalized() if to_hero.length() > 0.05 else facing
			_length = to_hero.length() + tune(&"courier/through")
			_run = 0.0
			_struck = false
			_warn_left = tune(&"courier/warn")
			Events.sfx.emit(&"creep_windup", global_position)
			_draw()
		State.RUN:
			# He runs through bodies: the hero's and his own (as the brute's charge).
			collision_mask &= ~(Layers.PLAYER_BODY | Layers.ENEMY_BODY)
			move_velocity = _way * tune(&"courier/raid_speed")


## Round the hero at his ring, towards his back, never standing; a raid from
## there - or, his patience out, from any side, going at him till he can.
func _circle(delta: float) -> void:
	var hero := Flat.of(target.global_position)
	var offset := Flat.of(global_position) - hero
	_patience_left -= delta
	_turn_held -= delta
	var restless := _patience_left <= 0.0
	# His line clear for his body too (the nav's, to the hero's nearest floor it
	# holds), not a ray's alone: a raid begun into a table's corner laid him down
	# at once (the archive, seen).
	var can := offset.length() <= tune(&"courier/circle_max") + 1.0 and has_clear_line(target.global_position)
	if can and nav != null:
		var open := nav.nearest_open(Vector2(hero.x, hero.z))
		can = nav.is_walkable_line(global_position, Vector3(open.x, 0.0, open.y))
	if _gap_left <= 0.0 and (restless or _behind_him(offset)) and can \
			and AttackTokens.take(target, AttackTokens.LEAP, self):
		_enter(State.WARN)
		return
	if restless:
		_at_him(hero, offset.length(), can, delta)
		return
	var radius := lerpf(tune(&"courier/circle_min"), tune(&"courier/circle_max"), _ring_share)
	var at := atan2(offset.z, offset.x) if offset.length() > 0.05 else 0.0
	var back := -_hero_facing()
	var wanted := wrapf(atan2(back.z, back.x) - at, -PI, PI)
	if absf(wanted) > 0.3 and _turn_held <= 0.0:
		_turn = signf(wanted)
	var goal := hero + Vector3(cos(at + _turn * ORBIT_STEP), 0.0, sin(at + _turn * ORBIT_STEP)) * radius
	if nav != null and not nav.is_walkable_line(goal, goal):
		if _turn_held <= 0.0:
			_turn = -_turn
			_turn_held = ORBIT_HOLD
		var open := nav.nearest_open(Vector2(goal.x, goal.z))
		goal = Vector3(open.x, 0.0, open.y)
	walk_to(goal, tune(&"courier/speed") * pace(), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)


## His patience out: at the hero round the things, till he has his line and the
## token; a walk at him gaining nothing courier/stuck_sec (no route, a pocket) -
## put at the nearest way in with a route to him.
func _at_him(hero: Vector3, distance: float, can: bool, delta: float) -> void:
	if can or distance < _stall_best - STALL_GAIN:
		_stall_best = distance
		_stall_left = tune(&"courier/stuck_sec")
	else:
		_stall_left -= delta
		if _stall_left <= 0.0:
			_stall_best = INF
			_stall_left = tune(&"courier/stuck_sec")
			_to_a_way_in(hero)
			return
	walk_to(hero, tune(&"courier/speed") * pace(), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)


## The room's way in nearest to him with a route to the hero (its nav's open
## floor by the wall); none such - he stays. The soak's UNSTUCK line «stall».
func _to_a_way_in(hero: Vector3) -> void:
	if nav == null or nav.layout() == null:
		return
	var here := Vector2(global_position.x, global_position.z)
	var best := Vector2.INF
	for way in nav.layout().entry_points:
		var open := nav.nearest_open(way)
		if open.distance_to(here) < best.distance_to(here) and open.distance_to(here) > STALL_GAIN \
				and not nav.find_path(Vector3(open.x, 0.0, open.y), hero).is_empty():
			best = open
	if not best.is_finite():
		return
	Events.enemy_unstuck.emit(self, {"who": "Courier/%s" % role, "why": "stall",
		"from": [snappedf(here.x, 0.01), snappedf(here.y, 0.01)], "to": [snappedf(best.x, 0.01), snappedf(best.y, 0.01)]})
	global_position = Vector3(best.x, global_position.y, best.y)
	velocity = Vector3.ZERO
	stop()
	_repath_left = 0.0


## True when he stands behind the hero: the angle from where he looks to him over courier/back_deg.
func _behind_him(offset: Vector3) -> bool:
	if offset.length() < 0.05:
		return false
	return rad_to_deg(_hero_facing().angle_to(offset.normalized())) >= tune(&"courier/back_deg")


func _hero_facing() -> Vector3:
	if target.has_method(&"get_aim_direction"):
		var aim: Vector3 = target.call(&"get_aim_direction")
		aim.y = 0.0
		if aim.length() > 0.05:
			return aim.normalized()
	var to_me := Flat.of(global_position) - Flat.of(target.global_position)
	return -to_me.normalized() if to_me.length() > 0.05 else Vector3.FORWARD


## The run along the fixed line: the hero in reach once; a wall met fast lays him
## down; the line run out - back to his circle.
func _raid(_delta: float) -> void:
	var here := Flat.of(global_position)
	_run = here.distance_to(_from)
	if not _struck:
		for found in player_hurtboxes_near(here, body_radius + CASE_REACH + 0.4):
			_struck = true
			raids_hit += 1
			var friction := Tuning.f(&"player/friction", HERO_FRICTION)
			var push := sqrt(2.0 * friction * maxf(tune(&"courier/knock"), 0.0))
			found.take_hit(HitInfo.make(tune(&"courier/damage"), HitInfo.KIND_CONTACT, self, _way, push, RAID_TAG))
			Events.sfx.emit(&"creep_hit", found.global_position)
			var look := visual.get_node_or_null(^"Look") if visual != null else null
			if look != null and look.has_method(&"strike"):
				look.call(&"strike")
			break
	if _wall_hit():
		walls_met += 1
		_gap_left = tune(&"courier/gap")
		_enter(State.CIRCLE)
		DustCloud.puff(global_position, get_parent())
		stun(tune(&"courier/wall_stun"))
		return
	if _run >= _length - 0.05:
		_gap_left = tune(&"courier/gap")
		_enter(State.CIRCLE)
		return
	move_velocity = _way * tune(&"courier/raid_speed")
	face(_way)
	_draw()


## His last step met a wall or a thing head on while he ran (courier/raid_speed) over courier/wall_speed.
func _wall_hit() -> bool:
	if tune(&"courier/raid_speed") < tune(&"courier/wall_speed"):
		return false
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var body := collision.get_collider() as CollisionObject3D
		if body == null or body.collision_layer & (Layers.WORLD | Layers.RAIL) == 0:
			continue
		var normal := Flat.of(collision.get_normal())
		if normal.length_squared() > 0.25 and normal.normalized().dot(_way) <= -0.5:
			return true
	return false


func _draw() -> void:
	var to := _from + _way * _length
	var here := Flat.of(global_position)
	telegraph.show_path(here, to, here, LINE_WIDTH)


## Caught: a punch staggers him, a drum's shot stuns him longer.
func _on_hit_taken(hit: HitInfo) -> void:
	if health.is_dead():
		return
	if hit.kind == HitInfo.KIND_DRUM:
		stun(tune(&"courier/shot_stun"))
	elif hit.kind == HitInfo.KIND_MELEE:
		stun(tune(&"courier/stagger"))


func _interrupt() -> void:
	if state == State.WARN or state == State.RUN:
		_gap_left = maxf(_gap_left, tune(&"courier/gap"))
	_enter(State.IDLE)
