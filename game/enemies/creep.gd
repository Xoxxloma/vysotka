## The creep: runs at the target, winds up in place (the zone is drawn on the
## floor), lunges along the direction fixed at the start of the windup and
## damages what its arc sweeps over. A punch of the player during the windup or
## the lunge cancels the attack and stuns it for `creep/stagger`.
##
## Attack tokens (rules 7.3, task 2 step 4): it attacks only with a melee token
## (AttackTokens, `ai/melee_tokens` at once) and gives it back as its attack is
## over or cut. Without one it circles the hero `ai/circle_min`-`ai/circle_max`
## away, working round to his back, and now and then feints: a hop at him and
## back, no zone on the floor, no damage. It circles only over the walkable
## floor and where the camera sees it: "his back" by a wall was a spot behind
## the near wall, and the creep stood there hidden (the author's demo, 30 Nov).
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
##
## Task 78.1 (the critic's 78: 2-3 % of the lunges hit, any punch cut them; the
## author: «можно попробовать»): a plain punch cuts only the first
## `creep/cut_share` of the windup; after it, and in the lunge, only a heavy blow
## does - the third of a series, the strike out of a dash, the strong strike
## (HEAVY_TAGS); a throw and the modules by their own stun and knockdown, as ever.
## As the windup can no longer be cut its zone on the floor lights up
## (`creep/lit_fill`, its outline the same red): dash out or finish it with a heavy
## one. 1: any punch in the windup and the lunge cuts, nothing lights - as before.
## The shock-worker and «Отдел» share it (their windups are the creep's).
class_name Creep
extends Enemy

enum State { IDLE, CHASE, WINDUP, LUNGE, RECOVERY, CIRCLE, FEINT }
## Task 47.7 (QA's list Nos. 11, 12, 14; the shock worker's the same): the sounds of
## its states as it enters them.
const STATE_SOUNDS: Dictionary[State, StringName] = {State.WINDUP: &"creep_windup", State.LUNGE: &"creep_lunge", State.FEINT: &"creep_feint"}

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
	&"creep/cut_share": 0.5,
	&"creep/lit_fill": 0.6,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"creep/damage"]
## Task 78.1: the blows that cut the attack whatever the share (a «Наскок»'s strike_push too).
const HEAVY_TAGS: Array[StringName] = [Fists.FINISHER_TAG, Fists.DASH_STRIKE_TAG, Strike.TAG]
const TIMER_EPSILON := 0.00001
## Circling without a token: how much of its speed, how far round it steps at a
## time (radians), the spread of the creeps round the hero's back.
const CIRCLE_PACE := 0.6
const CIRCLE_STEP := 0.6
## Searching round the ring for a spot it may stand on: this far apart (radians).
const RING_SEARCH_STEP := 0.35
## The height the camera has to see over a wall to: the creep's chest.
const SEEN_HEIGHT := 1.2
const BACK_SPREAD := 0.45
## A feint: every FEINT_EVERY..+FEINT_SPREAD s while circling, a hop of
## FEINT_HOP_SEC at FEINT_SPEED towards the hero and FEINT_BACK_SEC back.
const FEINT_EVERY := 1.4
const FEINT_SPREAD := 1.2
const FEINT_SPEED := 7.0
const FEINT_HOP_SEC := 0.15
const FEINT_BACK_SEC := 0.2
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
var _feint_in: float = 0.0
## Fixed per creep: where round the hero's back it heads, how far out it circles.
var _back_slot: float = 0.0
var _ring_share: float = 0.5
var _danger_material: StandardMaterial3D
## Task 78.1: the windup's length as it began, whether it can no longer be cut
## (its zone lit), the zone's outline (drawn again lit).
var _windup_total: float = 0.0
var _locked: bool = false
var _outline: PackedVector3Array = PackedVector3Array()
## The polish tail (engineering §7): one red for every creep, kept for the game.
static var _danger_shared: StandardMaterial3D


func _init() -> void:
	role = &"creep"


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	for key: StringName in AttackTokens.TUNING:
		AttackTokens.tune(key)
	# Its own place round the hero, from its id: no part of the run's chance.
	var seed_value := float(get_instance_id() % 7919)
	_back_slot = (fposmod(seed_value * 0.618034, 1.0) - 0.5) * 2.0 * BACK_SPREAD * 2.0
	_ring_share = fposmod(seed_value * 0.414214, 1.0)
	_feint_in = FEINT_EVERY + fposmod(seed_value * 0.732051, 1.0) * FEINT_SPREAD
	if visual != null:
		_visual_home = visual.position
	if _danger_shared == null:
		_danger_shared = StandardMaterial3D.new()
		_danger_shared.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_danger_shared.albedo_color = Palette.DANGER
	_danger_material = _danger_shared


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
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


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


## True while it waits for a token: circling or feinting.
func is_waiting_for_token() -> bool:
	return state == State.CIRCLE or state == State.FEINT


## Task 78.1: true while a plain punch still cuts the attack - the first
## `creep/cut_share` of the windup (1 and more: the whole windup and the lunge).
func plain_punch_cuts() -> bool:
	var share := tune(&"creep/cut_share")
	if share >= 1.0:
		return state == State.WINDUP or state == State.LUNGE
	return state == State.WINDUP and _windup_total - _state_left < share * _windup_total - TIMER_EPSILON


## Task 78.1: true once the attack under way can no longer be cut by a plain punch (its zone lit).
func is_locked() -> bool:
	return _locked


## Seconds of the windup left; 0 outside the windup.
func windup_left() -> float:
	return maxf(_state_left, 0.0) if state == State.WINDUP else 0.0


func is_winding() -> bool:
	return windup_left() > 0.0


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
			elif not _locked and not plain_punch_cuts():
				_lock()
		State.LUNGE:
			_strike()
			if _timer_done(delta):
				_enter(State.RECOVERY)
		State.RECOVERY:
			if _timer_done(delta):
				_enter(State.CHASE)
		State.CIRCLE:
			_circle(delta)
		State.FEINT:
			_feint(delta)


func _on_hit_taken(hit: HitInfo) -> void:
	last_hit_found_poised = is_poised()
	if hit.kind == HitInfo.KIND_MELEE and (state == State.WINDUP or state == State.LUNGE):
		if is_poised():
			# Hard: the damage goes through, the attack goes on.
			return
		# Task 78.1: a plain punch late in the windup or in the lunge - the attack goes on.
		if not (HEAVY_TAGS.has(hit.tag) or hit.strike_push or plain_punch_cuts()):
			return
		stun(tune(&"creep/stagger"))
		_note_cut()


## Task 78.1: the windup can no longer be cut by a plain punch - its zone lit.
func _lock() -> void:
	_locked = true
	if not _outline.is_empty():
		telegraph.show_polygon_lit(_outline, tune(&"creep/lit_fill"))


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
	# Task 47.7 (No. 15): a windup or a lunge broken off.
	if state == State.WINDUP or state == State.LUNGE:
		Events.sfx.emit(&"creep_broken", global_position)
	_enter(State.IDLE)


func _enter(next: State) -> void:
	state = next
	if STATE_SOUNDS.has(next):
		Events.sfx.emit(STATE_SOUNDS[next], global_position)
	# The token is the attack's: out of the windup and the lunge it goes back.
	if next != State.WINDUP and next != State.LUNGE:
		AttackTokens.release(self)
	match next:
		State.IDLE, State.CHASE, State.CIRCLE:
			stop()
			telegraph.clear()
			separation_enabled = true
		State.FEINT:
			stop()
			telegraph.clear()
			face(direction_to_target())
			_state_left = FEINT_HOP_SEC + FEINT_BACK_SEC
		State.WINDUP:
			stop()
			separation_enabled = false
			_struck.clear()
			_state_left = tune(&"creep/windup")
			_windup_total = _state_left
			_locked = false
			_aim_lunge()
		State.LUNGE:
			move_velocity = _attack_direction * tune(&"creep/lunge_speed")
			_state_left = tune(&"creep/lunge_duration")
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = tune(&"creep/recovery") * rest_scale()


func _chase(delta: float) -> void:
	var distance := distance_to_target()
	if distance <= tune(&"creep/attack_range") and has_clear_line(target.global_position):
		# The attack needs a token (rules 7.3); without one it circles.
		_enter(State.WINDUP if AttackTokens.take(target, AttackTokens.MELEE, self) else State.CIRCLE)
		return
	if distance <= AttackTokens.tune(&"ai/circle_max") and not AttackTokens.available(target, AttackTokens.MELEE):
		_enter(State.CIRCLE)
		return
	walk_to(target.global_position, tune(&"creep/speed") * pace(), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(direction_to_target())


## Without a token: round the hero towards his back, 3-4 m away, now and then a
## feint. A token free again sends it in.
func _circle(delta: float) -> void:
	if AttackTokens.available(target, AttackTokens.MELEE):
		_enter(State.CHASE)
		return
	var hero := Flat.of(target.global_position)
	var offset := Flat.of(global_position) - hero
	var radius := lerpf(AttackTokens.tune(&"ai/circle_min"), AttackTokens.tune(&"ai/circle_max"), _ring_share)
	_feint_in -= delta
	if _feint_in <= 0.0 and offset.length() <= radius + 0.5:
		_feint_in = FEINT_EVERY + fposmod(_clock * 0.618034, 1.0) * FEINT_SPREAD
		_enter(State.FEINT)
		return
	var at := atan2(offset.z, offset.x) if offset.length() > 0.05 else 0.0
	var back := -_hero_facing()
	var wanted := atan2(back.z, back.x) + _back_slot
	var turn := wrapf(wanted - at, -PI, PI)
	var step := clampf(turn, -CIRCLE_STEP, CIRCLE_STEP)
	var goal := _ring_spot(hero, radius, at + step)
	if Flat.distance(goal, global_position) > 0.2:
		walk_to(goal, tune(&"creep/speed") * pace() * CIRCLE_PACE, delta)
	else:
		stop()
	face(direction_to_target())


## The spot of the ring nearest to `angle` that is walkable floor and seen by
## the camera; with none seen, the nearest walkable one; with none, here.
func _ring_spot(hero: Vector3, radius: float, angle: float) -> Vector3:
	var walkable_fallback := Vector3.INF
	var tries := ceili(PI / RING_SEARCH_STEP)
	for i in tries * 2 + 1:
		# 0, +1, -1, +2, -2 ... steps away from the wanted angle.
		var offset := RING_SEARCH_STEP * float((i + 1) / 2) * (1.0 if i % 2 == 1 else -1.0)
		var spot := hero + Vector3(cos(angle + offset), 0.0, sin(angle + offset)) * radius
		if nav != null and not nav.is_walkable_line(spot, spot):
			continue
		if _seen_by_camera(spot):
			return spot
		if walkable_fallback == Vector3.INF:
			walkable_fallback = spot
	return walkable_fallback if walkable_fallback != Vector3.INF else Flat.of(global_position)


## True when nothing of the world stands between the camera and a creep at `spot`.
func _seen_by_camera(spot: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return true
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, spot + Vector3(0.0, SEEN_HEIGHT, 0.0), Layers.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## A feint: a hop at the hero and back, no zone, no damage.
func _feint(delta: float) -> void:
	var toward := direction_to_target()
	face(toward)
	var hopping := _state_left > FEINT_BACK_SEC
	move_velocity = toward * (FEINT_SPEED if hopping else -FEINT_SPEED * FEINT_HOP_SEC / FEINT_BACK_SEC)
	if _timer_done(delta):
		_enter(State.CIRCLE)


## Where the hero looks: his aim, else from him to this creep reversed.
func _hero_facing() -> Vector3:
	if target is Hero:
		var aim := (target as Hero).get_aim_direction()
		aim.y = 0.0
		if aim.length() > 0.05:
			return aim.normalized()
	var to_me := Flat.of(global_position) - Flat.of(target.global_position)
	return -to_me.normalized() if to_me.length() > 0.05 else Vector3.FORWARD


## Damages each player hurtbox inside the arc in front of the creep, once per attack.
func _strike() -> void:
	var half_arc := _half_arc()
	for found in player_hurtboxes_near(global_position, tune(&"creep/hit_range")):
		if _struck.has(found):
			continue
		var offset := Flat.of(found.global_position) - Flat.of(global_position)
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
			# Task 8 (§8б.11, «Встречный»): the blow went through the hero's i-frames.
			found.health.note_dodged(hit)
			continue
		_struck.append(found)
		found.take_hit(hit)
		# Task 47.7 (Nos. 13, 18): its blow on the hero - the shock worker's heavier.
		Events.sfx.emit(&"shock_hit" if role == Roles.SHOCK else &"creep_hit", global_position)


## Aims the lunge (_windup_direction) and draws its zone on the floor - the zone the blow strikes in.
func _aim_lunge() -> void:
	_attack_direction = _windup_direction()
	face(_attack_direction)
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
	_outline = outline
	if _locked:
		telegraph.show_polygon_lit(outline, tune(&"creep/lit_fill"))
	else:
		telegraph.show_polygon(outline)


## Where a windup aims its lunge (the hero now; «Отдел» leads him, task 75.2).
func _windup_direction() -> Vector3:
	return direction_to_target()


func _half_arc() -> float:
	return deg_to_rad(tune(&"creep/hit_arc_deg")) * 0.5


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON
