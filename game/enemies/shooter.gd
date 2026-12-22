## The shooter (rules §7, D-039, instead of the thrower of D-038): a wild one of
## the Bottom with a home-made rivet gun. It keeps `shooter/keep_min`–
## `shooter/keep_max` from the target: nearer than `shooter/flee_range`, it backs
## away to keep_min (slower than the player: it can be caught); farther than
## keep_max, it comes back to the middle of the band.
##
## To aim it needs a clear line to the target: no wall in the way (its rivets
## fly through bodies, after the author's demo). With none it goes round the
## target, within its band, to the nearest spot it sees it from. Its attack: a red aim line for
## `shooter/aim`, then a flash at the muzzle and a burst of `shooter/burst`
## rivets (Rivet) `shooter/burst_gap` apart. The line follows the target
## through the aim and the burst, turning no faster than `shooter/turn_deg` a
## second: running across it the player gets away, standing he is hit unless
## he holds a shield. Then it reloads `shooter/reload` and hides meanwhile: it
## heads for the spot HIDE_BEHIND past the nearest creep on the line from the
## target, within its band. The first burst comes `shooter/first_shot` after
## its spawn mark at the earliest. Stunned, grabbed or thrown, the attack is
## dropped. It can be grabbed.
##
## Attack tokens (rules 7.3, task 2 step 4): it aims only with a shot token
## (AttackTokens, `ai/shot_tokens` at once: one burst at a time) and gives it
## back as its burst is over or dropped; without one it keeps moving.
##
## D-040 (task 3): two attacks, `shooter/attack_mode` 1 takes turns (rivets
## first), 0 rivets only, 2 the bottle only. The fire bottle: a windup of
## `shooter/bottle_windup` with a short aim line from the hand, then a throw
## along an arc (FireBottle) at where the target stands or will be in
## `shooter/bottle_lead`; it needs no clear line, it flies over the covers.
## The shooter keeps behind the covers of the room (the obstacles): it goes to
## the spot behind the nearest one from the target, within its band, and when
## the target comes nearer than `shooter/flee_range` it falls back to another
## one farther from it (straight back when there is none). For the rivets it
## waits there till it may shoot (ready, a shot token free), then steps out onto
## the target's line to aim; the reload takes it back behind the cover: the
## hero sees it peek out and hide (rules §7, the lead after the run 1).
class_name Shooter
extends Enemy

enum State { MOVE, AIM, BURST, WINDUP, RELOAD }
## Task 47.7 (QA's list Nos. 50, 53, 54): the sounds of its states as it enters them.
const STATE_SOUNDS: Dictionary[State, StringName] = {State.AIM: &"shooter_aim", State.RELOAD: &"shooter_reload", State.WINDUP: &"bottle_wick"}

const TUNING: Dictionary[StringName, float] = {
	&"shooter/hp": 40.0,
	&"shooter/speed": 4.5,
	&"shooter/keep_min": 7.0,
	&"shooter/keep_max": 11.0,
	&"shooter/flee_range": 5.0,
	&"shooter/first_shot": 2.0,
	&"shooter/aim": 0.8,
	&"shooter/turn_deg": 35.0,
	&"shooter/burst": 6.0,
	&"shooter/burst_gap": 0.15,
	&"shooter/rivet_speed": 14.0,
	&"shooter/rivet_damage": 5.0,
	&"shooter/reload": 1.5,
	&"shooter/attack_mode": 1.0,
	&"shooter/bottle_windup": 0.6,
	&"shooter/bottle_lead": 0.5,
	&"shooter/bottle_radius": 1.5,
	&"shooter/bottle_flight": 1.0,
	&"shooter/bottle_damage": 10.0,
	&"shooter/puddle_sec": 5.0,
	&"shooter/puddle_damage": 4.0,
	&"shooter/puddle_tick": 0.5,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"shooter/bottle_damage", &"shooter/puddle_damage", &"shooter/rivet_damage"]
## `shooter/attack_mode`: rivets only, turns, the bottle only.
const MODE_RIVETS := 0
const MODE_TURNS := 1
const MODE_BOTTLES := 2
## The bottle leaves the hand this high; its aim line is this long.
const HAND_HEIGHT := 1.4
const BOTTLE_LINE := 1.6
## A cover's spot: this far past the edge of the obstacle (beyond the body).
const COVER_GAP := 0.4
## A cover is looked for again this often (the target moves).
const COVER_EVERY := 0.5
## Fallen back: a new cover at least this far from the one it left.
const COVER_APART := 2.0
## The gun: how high and how far in front of the body the rivets leave.
const MUZZLE_HEIGHT := 1.25
const MUZZLE_OUT := 0.55
## The aim line on the floor: its width, and how far it reaches without a wall.
const LINE_WIDTH := 0.16
const LINE_REACH := 30.0
## Hiding: this far behind a creep, which may be this far from the shooter.
const HIDE_BEHIND := 1.4
const HIDE_REACH := 6.0
## Stepping aside to see the target: the turns off its bearing tried on the
## ring round the target, degrees.
const RING_ANGLES: Array[float] = [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 90.0, -90.0, 120.0, -120.0]
## Close enough to its spot: it stops there.
const SETTLE := 0.4
## A spot to step out to is kept this long at most (the target moves).
const STEP_OUT_KEEP := 2.0
const RETREAT_STEP := 3.0
## Task 48.3: its way back reaches no farther than this off it - cornered, it fights.
const CORNERED := 1.0
const MUZZLE_FLASH_SEC := 0.07
const COLOR_MUZZLE := Color(1.0, 0.3, 0.18)

var state: State = State.MOVE
var telegraph: Telegraph

var _state_left: float = 0.0
var _ready_in: float = 0.0
var _shots_left: int = 0
var _aim_direction: Vector3 = Vector3.FORWARD
var _fleeing: bool = false
var _approaching: bool = false
var _muzzle_left: float = 0.0
var _muzzle_flash: MeshInstance3D
## The next attack is the bottle (`shooter/attack_mode`).
var _bottle_next: bool = false
var _bottle_at: Vector3 = Vector3.ZERO
## The cover it keeps behind (INF: none) and when it looks again.
var _cover: Vector3 = Vector3.INF
var _cover_in: float = 0.0
## The spot it steps out to to see the target (INF: none), kept till it sees
## from it no more or STEP_OUT_KEEP is over (task 5: picked afresh every frame it
## flipped between the two ends of a row of chairs and paced behind it).
var _step_out: Vector3 = Vector3.INF
var _step_out_in: float = 0.0


func _init() -> void:
	role = &"shooter"


func _ready() -> void:
	super._ready()
	if health == null:
		return
	# Task 35.6 (engineering §7): its bottle's look made once at its warm-up build,
	# the room's - its materials kept (BottleLook.warm); deferred: EnemyWarmup puts
	# it under the floor after its _ready.
	if EnemyWarmup.is_warmup(self):
		Callable(FireBottle.BOTTLE_LOOK, &"warm").call_deferred(self)
	telegraph = make_telegraph()
	# Its cover broken: to the next one (task 5 §3).
	Events.obstacle_broken.connect(_on_obstacle_broken)
	_bottle_next = _mode() == MODE_BOTTLES
	# The first attack `first_shot` after the spawn mark: its aim begins earlier.
	var lead := tune(&"shooter/bottle_windup") if _bottle_next else tune(&"shooter/aim")
	_ready_in = maxf(tune(&"shooter/first_shot") - lead, 0.0)
	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.name = "Flash"
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = COLOR_MUZZLE
	var ball := SphereMesh.new()
	ball.radius = 0.14
	ball.height = 0.28
	ball.material = glow
	_muzzle_flash.mesh = ball
	_muzzle_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_muzzle_flash.visible = false
	_muzzle_flash.top_level = true
	_muzzle_flash.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_muzzle_flash)


## One of the shooter's Tuning keys.
static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"shooter/hp")


## True while the aim line is on the floor: the aim and the burst.
func is_aiming() -> bool:
	return state == State.AIM or state == State.BURST


## Seconds of the aim left before the burst; 0 out of the aim.
func aim_left() -> float:
	return maxf(_state_left, 0.0) if state == State.AIM else 0.0


## The way the aim line points (flat, unit).
func aim_direction() -> Vector3:
	return _aim_direction


## Where the rivets leave.
func muzzle() -> Vector3:
	return Flat.of(global_position) + _aim_direction * MUZZLE_OUT + Vector3(0.0, MUZZLE_HEIGHT, 0.0)


## Where the aim line ends: the first wall along it.
func line_end() -> Vector3:
	var from := muzzle()
	var hit := _world_hit(from, from + _aim_direction * LINE_REACH)
	var at: Variant = hit.get("position")
	return Flat.of(at as Vector3) if at is Vector3 else Flat.of(from + _aim_direction * LINE_REACH)


## True while it winds up the bottle (its short line on the floor).
func is_winding_up() -> bool:
	return state == State.WINDUP


## Its next attack the bottle (true) or a burst of rivets (§7: they take turns, the
## reload flips it); a test that needs one attack sets it before that attack.
func set_bottle_next(bottle: bool) -> void:
	_bottle_next = bottle


## Seconds of the windup left; 0 out of it.
func windup_left() -> float:
	return maxf(_state_left, 0.0) if state == State.WINDUP else 0.0


func is_winding() -> bool:
	return is_winding_up() or windup_left() > 0.0


## Where the bottle would land now: where the target will be in
## `shooter/bottle_lead`, inside the room.
func bottle_target() -> Vector3:
	var at := Flat.of(target.global_position) if has_live_target() else Flat.of(global_position)
	var body := target as CharacterBody3D if has_live_target() else null
	if body != null:
		at += Flat.of(body.velocity) * tune(&"shooter/bottle_lead")
	var room := _room_rect()
	if room.has_area():
		var inner := room.grow(-0.5)
		at = Vector3(clampf(at.x, inner.position.x, inner.end.x), 0.0, clampf(at.z, inner.position.y, inner.end.y))
	return at


## The cover it keeps behind now (flat); Vector3.INF when none.
func cover() -> Vector3:
	return _cover


## Seconds of the reload left; 0 out of it.
func reload_left() -> float:
	return maxf(_state_left, 0.0) if state == State.RELOAD else 0.0


## True when no wall stops a rivet from `from` to `to` (bodies do not: rules §7
## after the author's demo; the shield in the player's hands it means to hit).
func line_is_clear(from: Vector3, to: Vector3) -> bool:
	return _world_hit(from, to).is_empty()


func _interrupt() -> void:
	_enter(State.MOVE)


func _tick(delta: float) -> void:
	_tick_muzzle(delta)
	if not has_live_target():
		if state != State.MOVE:
			_enter(State.MOVE)
		stop()
		return
	_cover_in -= delta
	_step_out_in -= delta
	match state:
		State.MOVE:
			_ready_in = maxf(_ready_in - delta, 0.0)
			var may := _move(delta)
			if _ready_in <= 0.0 and may and AttackTokens.take(target, AttackTokens.SHOT, self):
				_enter(State.WINDUP if _bottle_next else State.AIM)
		State.WINDUP:
			stop()
			_bottle_at = bottle_target()
			var toward := Flat.of(_bottle_at) - Flat.of(global_position)
			if toward.length_squared() > 0.0001:
				_aim_direction = toward.normalized()
				face(_aim_direction)
			_state_left -= delta
			if _state_left <= 0.0:
				_throw_bottle()
				_enter(State.RELOAD)
				return
			_draw_bottle_line()
		State.AIM:
			stop()
			_turn(delta)
			_state_left -= delta
			if _state_left <= 0.0:
				_enter(State.BURST)
			else:
				_draw_line()
		State.BURST:
			stop()
			_turn(delta)
			_state_left -= delta
			if _state_left <= 0.0:
				_fire()
				if _shots_left > 0:
					_state_left += tune(&"shooter/burst_gap")
				else:
					_enter(State.RELOAD)
					return
			_draw_line()
		State.RELOAD:
			_hide(delta)
			_state_left -= delta
			if _state_left <= 0.0:
				_enter(State.MOVE)


func _enter(next: State) -> void:
	state = next
	if _state_sounds().has(next):
		Events.sfx.emit(_state_sounds()[next], global_position)
	# The token is the attack's: out of the aim, the burst and the windup it goes back.
	if next != State.AIM and next != State.BURST and next != State.WINDUP:
		AttackTokens.release(self)
	match next:
		State.MOVE:
			telegraph.clear()
			separation_enabled = true
			_shots_left = 0
		State.AIM:
			end_press()
			stop()
			separation_enabled = false
			_state_left = tune(&"shooter/aim")
			_aim_direction = direction_to_target()
			face(_aim_direction)
			_draw_line()
		State.BURST:
			_shots_left = roundi(tune(&"shooter/burst"))
			Events.shooter_burst.emit(self)
			_state_left = 0.0
			_fire()
			_state_left = tune(&"shooter/burst_gap")
			if _shots_left <= 0:
				_enter(State.RELOAD)
		State.WINDUP:
			end_press()
			stop()
			separation_enabled = false
			_state_left = tune(&"shooter/bottle_windup")
			_bottle_at = bottle_target()
			_draw_bottle_line()
		State.RELOAD:
			telegraph.clear()
			separation_enabled = true
			# Back behind the cover: the next step out is picked afresh.
			_step_out = Vector3.INF
			_state_left = tune(&"shooter/reload") * rest_scale()
			# An attack is over: with turns, the other one next.
			_bottle_next = _mode() == MODE_BOTTLES or (_mode() == MODE_TURNS and not _bottle_next)


## The line turns towards the target, no faster than `shooter/turn_deg` a second.
func _turn(delta: float) -> void:
	var wanted := direction_to_target()
	var angle := _aim_direction.signed_angle_to(wanted, Vector3.UP)
	var most := deg_to_rad(tune(&"shooter/turn_deg")) * delta
	_aim_direction = _aim_direction.rotated(Vector3.UP, clampf(angle, -most, most)).normalized()
	face(_aim_direction)


## Keeps the band, behind a cover for the bottle, and steps aside to see the
## target for the rivets. True when it may attack: in its band, with a clear
## line to the target for the rivets.
func _move(delta: float) -> bool:
	var clear := line_is_clear(muzzle_towards_target(), target.global_position)
	# §8ял.1: the rivets (the welder's beam) need the line - without it
	# ai/no_sight_sec it presses; the bottle needs none, and its turn's wait
	# behind a cover while another's attack goes on is no waiting for him.
	var pressing := press_for_sight(clear, not _bottle_next and not _turn_taken(), delta)
	# §8яз: the last enemy of the room keeps no distance and no cover - it stands
	# facing the target and shoots as ever: with no line for the rivets it steps
	# out to see him (its attack's own step, not away); the bottle needs none.
	if is_last_in_room():
		_fleeing = false
		_approaching = false
		var stand := Flat.of(global_position)
		if not clear and not _bottle_next:
			stand = _pressed_goal(delta) if pressing else _stepping_out()
		_walk(stand, delta)
		return clear or _bottle_next
	var distance := distance_to_target()
	var keep_min := tune(&"shooter/keep_min")
	var keep_max := tune(&"shooter/keep_max")
	if distance < tune(&"shooter/flee_range"):
		_fleeing = true
	elif _fleeing and distance >= keep_min:
		_fleeing = false
	if distance > keep_max:
		_approaching = true
	elif _approaching and distance <= (keep_min + keep_max) * 0.5:
		_approaching = false
	if pressing and not clear:
		# §8ял.1: a cover between them - no backing off, no waiting: to a point
		# it sees him from in its band, else round the cover at him.
		_fleeing = false
		_approaching = false
		_walk(_pressed_goal(delta), delta)
		return false
	var goal := Flat.of(global_position)
	if _fleeing:
		goal = _fall_back()
		# Task 48.3 (the sweep of corridor_t): backed against a wall, its way back no
		# way (the floor nearest it under CORNERED off) - it stands and shoots, never
		# «falls back» on the spot for good.
		if nav != null and Flat.of(global_position).distance_to(_open_near(goal)) < CORNERED:
			_fleeing = false
			goal = Flat.of(global_position)
	elif _approaching:
		goal = Flat.of(target.global_position)
	elif _bottle_next:
		var spot := _keep_cover()
		if spot != Vector3.INF:
			goal = spot
	elif pressing:
		# §8ял.1: it sees him again - it stays out there till its attack, never
		# back behind its cover.
		pass
	else:
		# The rivets: behind its cover till it may shoot, then out onto the line.
		var spot := Vector3.INF if _may_shoot() else _keep_cover()
		if spot != Vector3.INF:
			goal = spot
		elif not clear:
			goal = _stepping_out()
	_walk(goal, delta)
	return (clear or _bottle_next) and not _fleeing and not _approaching


## Task 48.3: the open floor of its nav nearest `point` (flat).
func _open_near(point: Vector3) -> Vector3:
	var open := nav.nearest_open(Vector2(point.x, point.z))
	return Vector3(open.x, 0.0, open.y)


## The spot it steps out to: the one it has while it still sees the target from
## it and for STEP_OUT_KEEP, else a new one (_side_step).
func _stepping_out() -> Vector3:
	if _step_out == Vector3.INF or _step_out_in <= 0.0 or not _gun_sees_from(_step_out):
		_step_out = _side_step()
		_step_out_in = STEP_OUT_KEEP
	return _step_out


## An obstacle broke: the cover is looked for again at once (the broken one is
## skipped), and so is the spot to step out to.
func _on_obstacle_broken(_index: int, _break_class: StringName) -> void:
	_cover = Vector3.INF
	_cover_in = 0.0
	_step_out = Vector3.INF


## §8ял.1: where it presses to - a point it sees the target from in its band
## (Enemy.sight_spot), else the target itself (its route goes round the cover).
func _pressed_goal(delta: float) -> Vector3:
	var spot := sight_spot(tune(&"shooter/keep_min"), tune(&"shooter/keep_max"), _gun_sees_from, delta)
	return spot if spot != Vector3.INF else Flat.of(target.global_position)


## The shot tokens are all another's (their attacks go on): its turn's wait.
func _turn_taken() -> bool:
	return not AttackTokens.available(target, AttackTokens.SHOT) and not AttackTokens.holds(target, AttackTokens.SHOT, self)


## Ready for the next burst, and the shot token is free or its own.
func _may_shoot() -> bool:
	return _ready_in <= 0.0 and (AttackTokens.available(target, AttackTokens.SHOT) or AttackTokens.holds(target, AttackTokens.SHOT, self))


## In the reload: behind a cover, else behind the nearest creep, within the
## band; back to another cover if the target is too near. §8ял.1: blind there
## ai/no_sight_sec (its next attack the rivets, the beam) - it presses out.
func _hide(delta: float) -> void:
	var clear := line_is_clear(muzzle_towards_target(), target.global_position)
	if press_for_sight(clear, not _bottle_next and not _turn_taken(), delta):
		_walk(_pressed_goal(delta) if not clear else Flat.of(global_position), delta)
		return
	if is_last_in_room():
		_walk(Flat.of(global_position), delta)
		return
	if distance_to_target() < tune(&"shooter/flee_range"):
		_walk(_fall_back(), delta)
		return
	var spot := _keep_cover()
	_walk(spot if spot != Vector3.INF else _hiding_spot(), delta)


## The cover it keeps, looked for again every COVER_EVERY.
func _keep_cover() -> Vector3:
	if _cover_in <= 0.0 or _cover == Vector3.INF:
		_cover_in = COVER_EVERY
		_cover = _cover_spot(Vector3.INF)
	return _cover


## The target too near: to another cover farther from it, COVER_APART from the
## one it keeps and not past the target; straight back when there is none.
func _fall_back() -> Vector3:
	var here := Flat.of(global_position)
	if _cover_in <= 0.0 or _cover == Vector3.INF or Flat.distance(_cover, target.global_position) < tune(&"shooter/flee_range"):
		_cover_in = COVER_EVERY
		var left := _cover if _cover != Vector3.INF else here
		_cover = _cover_spot(left)
	if _cover != Vector3.INF:
		return _cover
	return here - direction_to_target() * RETREAT_STEP


## The spot behind the obstacle nearest to the shooter, seen from the target:
## past the obstacle's far edge on the line from the target through its middle,
## within the band (keep_min to keep_max) of the target, on the floor. With
## `left` (not INF) the shooter falls back: the spot is COVER_APART from `left`,
## at least keep_min from the target and no nearer to it than the shooter.
## Vector3.INF when there is none.
func _cover_spot(left: Vector3) -> Vector3:
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena == null or arena.layout == null or not has_live_target():
		return Vector3.INF
	var here := Flat.of(global_position)
	var from := Flat.of(target.global_position)
	var keep_min := tune(&"shooter/keep_min")
	var keep_max := tune(&"shooter/keep_max")
	var best := Vector3.INF
	var best_distance := INF
	for index in arena.layout.obstacles.size():
		# A broken cover hides nobody (task 5 §3).
		if arena.layout.is_broken(index):
			continue
		var rect := arena.layout.obstacles[index]
		var centre := Flat.of(arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y)))
		var away := centre - from
		if away.length_squared() < 0.0001:
			continue
		away = away.normalized()
		# Out of the box along `away`: the nearer of its two exits.
		var half := rect.size * 0.5
		var exit_at := minf(
			half.x / absf(away.x) if absf(away.x) > 0.0001 else INF,
			half.y / absf(away.z) if absf(away.z) > 0.0001 else INF
		)
		var spot := centre + away * (exit_at + body_radius + COVER_GAP)
		var reach := spot.distance_to(from)
		if reach < keep_min or reach > keep_max:
			continue
		if nav != null and not nav.is_walkable_line(spot, spot):
			continue
		if left != Vector3.INF:
			if spot.distance_to(left) < COVER_APART or reach < here.distance_to(from):
				continue
		var distance := here.distance_to(spot)
		if distance < best_distance:
			best_distance = distance
			best = spot
	return best


func _walk(goal: Vector3, delta: float) -> void:
	if Flat.distance(goal, global_position) > SETTLE:
		walk_to(goal, tune(&"shooter/speed") * pace(), delta)
	else:
		stop()
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(direction_to_target())


## The muzzle as it would be turned to the target now.
func muzzle_towards_target() -> Vector3:
	return Flat.of(global_position) + direction_to_target() * MUZZLE_OUT + Vector3(0.0, MUZZLE_HEIGHT, 0.0)


## Where to stand to see the target: on the ring round it at the shooter's
## distance (kept within its band), turned RING_ANGLES off the shooter's bearing,
## the nearest spot to the shooter that is walkable and has a clear line; the
## target itself when there is none (it walks round the obstacle in the way).
func _side_step() -> Vector3:
	var here := Flat.of(global_position)
	var from := Flat.of(target.global_position)
	var bearing := here - from
	if bearing.length_squared() < 0.0001:
		return from
	var radius := clampf(bearing.length(), tune(&"shooter/keep_min"), tune(&"shooter/keep_max"))
	bearing = bearing.normalized()
	var best := from
	var best_distance := INF
	for degrees in RING_ANGLES:
		var spot := from + bearing.rotated(Vector3.UP, deg_to_rad(degrees)) * radius
		if nav != null and not nav.is_walkable_line(spot, spot):
			continue
		if not _gun_sees_from(spot):
			continue
		var distance := here.distance_to(spot)
		if distance < best_distance:
			best_distance = distance
			best = spot
	return best


## True when the gun, held towards the target from `spot`, has a clear line to it.
func _gun_sees_from(spot: Vector3) -> bool:
	var from := Flat.of(target.global_position)
	var towards := from - Flat.of(spot)
	if towards.length_squared() < 0.0001:
		return true
	var gun := Flat.of(spot) + towards.normalized() * MUZZLE_OUT + Vector3(0.0, MUZZLE_HEIGHT, 0.0)
	return line_is_clear(gun, target.global_position)


## HIDE_BEHIND past the creep nearest to the shooter (within HIDE_REACH) on the
## line from the target, kept within the band; where it stands when no creep is near.
func _hiding_spot() -> Vector3:
	var from := Flat.of(target.global_position)
	var best: Enemy = null
	var best_distance := HIDE_REACH
	for node: Node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var creep := node as Creep
		if creep == null or not creep.is_active():
			continue
		var distance := Flat.distance(creep.global_position, global_position)
		if distance < best_distance:
			best_distance = distance
			best = creep
	if best == null:
		return Flat.of(global_position)
	var away := Flat.of(best.global_position) - from
	if away.length_squared() < 0.0001:
		return Flat.of(global_position)
	var reach := clampf(away.length() + HIDE_BEHIND, tune(&"shooter/keep_min"), tune(&"shooter/keep_max"))
	return from + away.normalized() * reach


## The short aim line of the bottle: from the hand towards where it will land.
func _draw_bottle_line() -> void:
	var from := Flat.of(global_position) + _aim_direction * MUZZLE_OUT
	telegraph.show_line(from, from + _aim_direction * BOTTLE_LINE, LINE_WIDTH, Telegraph.ALPHA_STRONG)


## The bottle leaves the hand for where the target will be (rules §7, D-040).
## Task 47.7: the sounds of its states by its kind (the welder's own).
func _state_sounds() -> Dictionary[State, StringName]:
	return STATE_SOUNDS


func _throw_bottle() -> FireBottle:
	Events.sfx.emit(&"bottle_throw", global_position)  # Task 47.7, No. 55.
	var at := bottle_target()
	var radius := tune(&"shooter/bottle_radius")
	var bottle := FireBottle.new().setup(
		self, Flat.of(global_position) + _aim_direction * MUZZLE_OUT + Vector3(0.0, HAND_HEIGHT, 0.0), at,
		blast_outline(at, radius), radius, tune(&"shooter/bottle_flight"), _room_rect(), FirePuddle.room_of(self)
	)
	var parent := get_parent()
	if parent != null:
		parent.add_child(bottle)
	return bottle


func _mode() -> int:
	return clampi(roundi(tune(&"shooter/attack_mode")), MODE_RIVETS, MODE_BOTTLES)


## The room's rectangle on XZ (empty without a room).
func _room_rect() -> Rect2:
	return room_nav.bounds() if room_nav != null else Rect2()


func _draw_line() -> void:
	var alpha := Telegraph.ALPHA_STRONG if state == State.BURST else Telegraph.ALPHA_ZONE
	telegraph.show_line(Flat.of(muzzle()), line_end(), LINE_WIDTH, alpha)


## One rivet along the line as it points now, and the flash at the muzzle.
func _fire() -> void:
	_shots_left -= 1
	var exclude: Array[RID] = [get_rid()]
	if hurtbox != null:
		exclude.append(hurtbox.get_rid())
	var rivet := Rivet.new().setup(
		self, muzzle(), _aim_direction, tune(&"shooter/rivet_speed"), tune(&"shooter/rivet_damage"),
		exclude, Rivet.room_of(self)
	)
	var parent := get_parent()
	if parent != null:
		parent.add_child(rivet)
	_muzzle_flash.global_position = muzzle()
	_muzzle_flash.visible = true
	_muzzle_left = MUZZLE_FLASH_SEC


func _tick_muzzle(delta: float) -> void:
	if _muzzle_left <= 0.0:
		return
	_muzzle_left -= delta
	if _muzzle_left <= 0.0:
		_muzzle_flash.visible = false
