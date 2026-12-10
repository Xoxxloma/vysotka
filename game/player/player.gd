## The player actor: 8-way movement on the XZ plane, a dash with i-frames and
## aim by the mouse or the gamepad on a horizontal plane.
##
## Public contract (docs/ARCHITECTURE.md): get_aim_direction(), get_aim_point(),
## set_aim_override(), teleport(), apply_knockback(), is_dashing(), dash_toward(),
## body_blocked_at(), control_enabled, stun() / is_stunned(), speed_scale,
## set_casing() / get_casing(), launch() and the child nodes Health, Hurtbox,
## WeaponMount (Fists and Grab stand under it).
## Every tunable number is read from Tuning at the moment it is used.
##
## The dash (rules §1.2, §8г.9-13): 3.5 m in 0.2 s, invulnerable, through every
## enemy and every prop but the walls and the columns (task 30.9, question 40, the
## author: «проскальзывать сквозь пропы»; §8ял.4 his (в): the machines too -
## collision exceptions of his body alone: the enemies, the shots and beams, the
## covers' sight and the routes as they were); ended inside an enemy or a prop,
## he stands on the nearest free
## point ahead along it (_step_out).
##
## The fall (rules §2.13, D-040): walking, the edge of the shaft and of a chute
## hatch holds the player (their `rail`); a dash, or a push faster than the
## walk, carries him over it, and as it ends with his centre over the pit (or
## stopped over it by a wall) he falls: `hero/fall_damage` and back on the last
## safe point by the edge (Events.player_fell). One that ends on the floor past
## it carried him over (task 41, the author: «рывком нельзя его перепрыгнуть»;
## _carried).
class_name Player
extends CharacterBody3D

## The number of dash charges or its maximum changed (HUD pips).
signal dash_charges_changed(current: int, maximum: int)
## teleport() moved the body: whoever depends on where the player stands lets go.
signal teleported

const FLOOR_Y := 0.0
## The cursor closer than this to the player keeps the previous aim direction.
const MIN_AIM_DISTANCE := 0.05
## How far ahead the aim point sits when the aim comes from set_aim_override().
const AIM_OVERRIDE_REACH := 5.0
## White flash right after a hit, then blinking for the rest of the hurt i-frames.
const HURT_FLASH_SEC := 0.1
const HURT_BLINK_HZ := 10.0
## The right stick aims from this deflection on.
const AIM_STICK_MIN := 0.3

## The one place where the defaults of the player's Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"player/speed": 7.0,
	&"player/accel": 70.0,
	&"player/friction": 60.0,
	&"player/max_hp": 120.0,
	## Rules §8м.2 (task 18): the armour over his health, «Броня» bought adds to it.
	&"player/max_armor": 0.0,
	## Rules §1.2, §8г.13: 3.5 m in 0.2 s (was 22 in 0.16): the vanish is the dash.
	&"player/dash_speed": 17.5,
	&"player/dash_duration": 0.2,
	&"player/dash_cooldown": 0.6,
	&"player/dash_buffer": 0.1,
	&"player/dash_charges": 1.0,
	## I-frames after a hit taken: none (D-039, rules 1.3): the blows of a crowd add up.
	&"player/hurt_invuln": 0.0,
	## I-frames after a hit the casing absorbed (rules 4, the casing): two blows of
	## one moment cost one charge.
	&"player/casing_invuln": 0.6,
	&"player/aim_plane_height": 0.0,
	## Multiplier of every hit the player takes, except true damage (psychosis lowers it).
	&"player/damage_taken_scale": 1.0,
	## The fall over an edge (rules §2.13, D-040): its damage, past every guard.
	&"hero/fall_damage": 25.0,
	## Rules §8к.7 (task 16): his walk in the shelter (Player.calm); §8к.10 (the
	## author, 5 December 2026): at least twice as fast as the 0.87 before.
	## §8яд.6 (the author, 6 December: «ещё … где-нибудь на 50 %»): 2.6. His
	## shelter clip jog_forward goes 1.98 m/s of its own on him (its planted
	## foot, HeroLook._stance_speed), so it plays x1.31 here; another value plays
	## it faster or slower to it, his feet on the floor either way - past
	## HeroLook.CALM_WALK_MAX_RATE (x1.4) his fight run plays, slowed to it.
	&"hero/shelter_speed": 2.6,
}
## The tag of the fall's hit.
const FALL_TAG := &"fall"
## The body's radius, and how far past it off a pit a safe point is.
const BODY_RADIUS := 0.4
const SAFE_MARGIN := 0.15
## Faster than the walk by this much, the player is pushed: the edge lets him over.
const PUSH_MARGIN := 0.5
## Out of the dash and the push, his body this deep over the edge (wedged
## between a pit and a wall, or left there by a dash): the edge puts him back.
const OVER_EDGE := 0.1
## The arena's group (Enemy.ARENA_GROUP).
const ARENA_GROUP := &"arena"
## Rules §8г.9: a dash that ended inside an enemy or a prop puts him on the
## nearest free point ahead along it, this far at most, else on the nearest
## free point round him, this far at most; tried every STEP_OUT_STEP metres,
## round him at STEP_OUT_ANGLES directions.
const STEP_OUT_AHEAD := 3.0
const STEP_OUT_AROUND := 3.0
const STEP_OUT_STEP := 0.1
const STEP_OUT_ANGLES := 16
## The body of that check is thinner than his by this: touching a wall or an
## enemy is not being inside it.
const STEP_OUT_SLACK := 0.03
## A wall or the rail of a pit between him and a free point: not that one. The
## height the line runs at.
const STEP_OUT_RAY_Y := 0.5
## The tick his body comes back to the enemies' sight after a dash it may be
## inside one yet (a creep ran into him while it was off, QA's run of the
## autotest): he steps out again and the body stays off a tick more, so the
## physics has his new place first. At most this many ticks, then the physics
## parts them as it does.
const LAYER_RETRIES := 3
## Task 30.9 / 31.4 (§8ял.4, the author's (в)): the dash passes every prop but
## a wall or a column (SOLID_KINDS), never the rail of a pit or the roof's edge
## (layers, not obstacles: §2.13 as ever). Task 32, T3: its knob
## player/dash_through and the values he turned down - 0 off, 1 (а) the small
## things and covers, 2 (б) his run through the small ones - gone; 3 the rule.
## The obstacle kinds that are walls and columns (RoomLayout.obstacle_kind).
const SOLID_KINDS: Array[StringName] = [&"pillar", &"wall", &"duct", &"duct_wall"]

## False stops movement, dash and aim input (death, cutscenes). A dash in progress finishes.
var control_enabled: bool = true
## Rules §8к.7 (R-84, task 16): in the shelter he is calm - no fight: no dash, no
## blow, no grab, no strike (WeaponBase.owner_in_control()); the drum's keys are
## off out of a fight already (RunDirector). He walks, E and Esc work. His look
## shows no spot under him and no aim arrow (HeroLook). RunDirector sets it.
var calm: bool = false
## Rules §8н.8: seated in the doctor's chair (sit()); his look back over him in this long.
var _seated: bool = false
const STAND_SEC := 0.25
## Multiplier of the walking speed (the Grab sets it while an enemy is held).
var speed_scale: float = 1.0
## Rules §8ям.9 (task 31.14b, «Затопление», the author on question 45): the
## share of the usual pace his dashes come back at - `decree/flood_water_recharge`
## 0.25 in the water; the flood's decree sets it, 1 again as it ends.
var dash_recharge_rate: float = 1.0

var _aim_direction: Vector3 = Vector3.FORWARD
var _aim_point: Vector3 = Vector3.ZERO
var _has_aim_point: bool = false
## Non-zero: the aim comes from here instead of the mouse (bots).
var _aim_override: Vector3 = Vector3.ZERO
## Game time in seconds, advanced in the physics step, so buffers freeze with the game.
var _clock: float = 0.0
## The last point the player stood on clear of every pit (the fall brings him
## back there); INF before the first.
var _safe_point: Vector3 = Vector3.INF
## Who holds him (a brute's grab, task 4): his body is where it puts it.
var _held_by: Node3D = null
## Task 30.9: the obstacles' bodies his body passes now (its collision
## exceptions) and what they were taken for: [geometry's id, dashing, level].
var _through: Array[CollisionObject3D] = []
var _through_for: Array = []

var _dash_pressed_at: float = -INF
var _dashing: bool = false
var _dash_time_left: float = 0.0
var _dash_direction: Vector3 = Vector3.FORWARD
var _dash_charges: int = 1
var _dash_max_charges: int = 1
## Seconds collected toward the next charge.
var _dash_recharge: float = 0.0

## «Заслон» (rules §8б.11): the next hit is taken whole (Augments arms it).
var _screen: bool = false
## Two independent reasons to be invulnerable; Health.invulnerable is their OR.
var _dash_invulnerable: bool = false
## The dash has ended; its i-frames are dropped at the start of the next physics tick.
var _dash_invuln_ending: bool = false
## The dash has ended; his body's layer comes back at the start of the next tick.
var _dash_layer_ending: bool = false
## Ticks the layer stayed off past the dash, he being inside an enemy yet.
var _layer_retries: int = 0
var _hurt_invuln_left: float = 0.0
var _hurt_flash_left: float = 0.0
var _stun_left: float = 0.0
## Seconds left of being open: no dash, no punch (open_for).
var _open_left: float = 0.0
## Charges of the casing module: each absorbs one hit whole.
var _casing: int = 0
## launch(): a flight the player does not steer.
var _launching: bool = false
var _launch_direction: Vector3 = Vector3.FORWARD
var _launch_speed: float = 0.0
var _launch_left: float = 0.0
var _launch_invulnerable: bool = false
## The flight has ended; its i-frames are dropped at the start of the next physics tick.
var _launch_invuln_ending: bool = false
## A lunge (the strike out of a dash): seconds left and the speed along it. The
## body keeps its layers: enemies stop it.
var _lunge_left: float = 0.0
var _lunge_velocity: Vector3 = Vector3.ZERO
## When the last dash ended (the player's clock); -INF before the first.
var _dash_ended_at: float = -INF
var _body_layer: int = 0
var _body_mask: int = 0
## The gamepad was touched last: the aim follows the sticks, not the mouse.
var _gamepad: bool = false
var _flash_material: StandardMaterial3D
var _dim_material: StandardMaterial3D
## His body, a little thinner, for the check of being inside something (body_blocked_at).
var _blocked_shape: CapsuleShape3D

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var weapon_mount: Node3D = $WeaponMount
@onready var _aim_pivot: Node3D = $AimPivot
@onready var _body: MeshInstance3D = $Body


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	PlayerDamage.scale()
	_body_layer = collision_layer
	# Rules §8ф.2: the roof's edge holds him always (_step_mask never takes it off).
	_body_mask = collision_mask | Layers.EDGE
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	_dim_material = StandardMaterial3D.new()
	_dim_material.albedo_color = Palette.HERO_DIM
	_dim_material.emission_enabled = true
	_dim_material.emission = Palette.HERO
	_dim_material.emission_energy_multiplier = 0.12

	health.max_hp = _max_hp()
	health.max_armor = _max_armor()
	health.armor_changed.connect(_on_armor_changed)
	health.reset()
	health.pre_hit = _before_hit
	_dash_max_charges = _max_dash_charges()
	_dash_charges = _dash_max_charges
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	Tuning.value_changed.connect(_on_tuning_changed)
	_apply_aim_to_nodes()


func _process(_delta: float) -> void:
	_update_hurt_visual()


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return  # time scale 0: nothing moves
	_clock += delta
	if _dash_layer_ending:
		if not _launching and _layer_retries < LAYER_RETRIES and body_blocked_at(global_position):
			_layer_retries += 1
			_step_out(_dash_direction)
		else:
			_dash_layer_ending = false
			_layer_retries = 0
			if not _launching:
				collision_layer = _body_layer
	if _dash_invuln_ending or _launch_invuln_ending:
		# The i-frames of a dash or a flight cover its whole last tick, whatever acts after the player in it.
		if _dash_invuln_ending:
			_dash_invulnerable = false
		if _launch_invuln_ending:
			_launch_invulnerable = false
		_dash_invuln_ending = false
		_launch_invuln_ending = false
		_refresh_invulnerability()
	_stun_left = maxf(_stun_left - delta, 0.0)
	_open_left = maxf(_open_left - delta, 0.0)
	_tick_hurt_invulnerability(delta)
	_tick_dash_charges(delta)
	# Task 30.9: a dash ended (its lunge, a flight, a hold next): its props solid again.
	_sync_through()
	# Aim is updated in the physics step only: WeaponMount is physics-interpolated,
	# so turning it from _process would fight the interpolation.
	_update_aim()
	if _held_by != null:
		# Held: the holder moves the body; let go when it is gone or dead.
		var holder_health := _held_by.get_node_or_null(^"Health") as Health if is_instance_valid(_held_by) else null
		if not is_instance_valid(_held_by) or (holder_health != null and holder_health.is_dead()):
			release_seized(_flat(global_position))
		else:
			velocity = Vector3.ZERO
			return
	# Left over a pit by whatever moved him since (Q-14): he falls before the
	# edge's body comes back into his mask and pushes him off it.
	_check_fall()
	if _launching:
		_launch_step(delta)
		_check_fall()
		return
	if _lunge_left > 0.0:
		# The lunge of a strike is his own step: the edge holds it (rules §2.13).
		collision_mask = _body_mask
		_lunge_step(delta)
		_check_fall()
		return
	var input_direction := _read_move_input()
	# §8н.8: the first move gets him up from the chair, a step at once.
	if _seated and not input_direction.is_zero_approx():
		stand()
	if _in_control():
		if Input.is_action_just_pressed(&"dash"):
			_dash_pressed_at = _clock
	else:
		_dash_pressed_at = -INF
	if not _dashing and _can_start_dash():
		_start_dash(input_direction)
	collision_mask = _step_mask()
	_sync_through()
	if _dashing:
		_dash_step(delta)
	else:
		_walk_step(input_direction, delta)
	_check_fall()


## Which device aims: the last one touched.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_gamepad = false
	elif event is InputEventJoypadButton:
		_gamepad = true
	elif event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if absf(motion.axis_value) >= AIM_STICK_MIN:
			_gamepad = true


## Flat, normalized direction from the player to the cursor. Never zero.
func get_aim_direction() -> Vector3:
	return _aim_direction


## Cursor position projected onto the floor. The cursor ray is cut at the height
## `player/aim_plane_height`. Before the first camera ray it is one metre ahead.
func get_aim_point() -> Vector3:
	if _has_aim_point:
		return _aim_point
	return _flat(global_position) + _aim_direction


## Aims along `direction` (flattened, normalized) and ignores the mouse until
## clear_aim_override(). A zero direction clears the override.
func set_aim_override(direction: Vector3) -> void:
	var flat := _flat(direction)
	if flat.length() < 0.001:
		clear_aim_override()
		return
	_aim_override = flat.normalized()
	_update_aim()


func clear_aim_override() -> void:
	_aim_override = Vector3.ZERO


func has_aim_override() -> bool:
	return not _aim_override.is_zero_approx()


## Seized by `by` (a brute's grab, task 4) for `seconds` at most: no control
## (a stun of that long: his own grab lets go), the body where `by` puts it
## (carry_to) until release_seized(). False when he cannot be: dead, in a dash
## or a flight, held already.
func seize(by: Node3D, seconds: float) -> bool:
	if health.is_dead() or _dashing or _launching or _held_by != null or by == null:
		return false
	_held_by = by
	_lunge_left = 0.0
	velocity = Vector3.ZERO
	stun(seconds)
	Events.player_seized.emit(by)
	return true


func is_seized() -> bool:
	return _held_by != null


## Where the holder puts his body (off the floor too).
func carry_to(point: Vector3) -> void:
	if _held_by == null:
		return
	global_position = point


## Let go on the floor at `at` (flat); control comes back as the stun runs out.
func release_seized(at: Vector3) -> void:
	if _held_by == null:
		return
	_held_by = null
	global_position = Vector3(at.x, FLOOR_Y, at.z)
	velocity = Vector3.ZERO


## The last point the player stood on clear of every pit; INF before the first.
func safe_point() -> Vector3:
	return _safe_point


## What his body bumps into this step. Walking, the edge holds; a dash or a
## push carries over it (rules §2.13). A dash goes through every enemy, the boss
## and the phantoms too (rules §8г.9); walls and props stop it. Its own layer is
## off the enemies' masks meanwhile (_start_dash).
func _step_mask() -> int:
	if _dashing:
		return _body_mask & ~(Layers.RAIL | Layers.ENEMY_BODY)
	if _is_pushed():
		return _body_mask & ~Layers.RAIL
	return _body_mask


## Task 30.9 / 31.4 (§8ял.4): true when his body passes the `index`-th obstacle
## of `layout` - dashing, all but a wall or a column; running, none. Its body
## alone: the rail of a pit and the roof's edge are layers (_step_mask), never
## passed this way.
static func passes(layout: RoomLayout, index: int, dashing: bool) -> bool:
	if layout == null or index < 0 or index >= layout.obstacles.size():
		return false
	return dashing and not SOLID_KINDS.has(layout.obstacle_kind(index))


## The bodies of the obstacles of `arena` his body passes now.
func _passable(arena: Arena, dashing: bool) -> Array[CollisionObject3D]:
	var out: Array[CollisionObject3D] = []
	if arena == null or arena.layout == null:
		return out
	for index in arena.layout.obstacles.size():
		if not passes(arena.layout, index, dashing):
			continue
		var body := arena.get_node_or_null(NodePath("Geometry/Obstacle%d" % index)) as CollisionObject3D
		if body != null:
			out.append(body)
	return out


## His collision exceptions now (passes): taken afresh when he starts or ends a
## dash or the room is built anew.
func _sync_through() -> void:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	var geometry := arena.get_node_or_null(^"Geometry") if arena != null else null
	var key: Array = [geometry.get_instance_id() if geometry != null else 0, _dashing]
	if key == _through_for:
		return
	_through_for = key
	var bodies := _passable(arena, _dashing)
	for body in _through:
		if is_instance_valid(body) and not bodies.has(body):
			remove_collision_exception_with(body)
	for body in bodies:
		if not _through.has(body):
			add_collision_exception_with(body)
	_through = bodies


## Task 30.9: the obstacles' bodies his body passes now (tests, the soak's watch).
func passing() -> Array[CollisionObject3D]:
	var out: Array[CollisionObject3D] = []
	for body in _through:
		if is_instance_valid(body):
			out.append(body)
	return out


## Faster than the walk: a push (rules §2.13), not his own steps.
func _is_pushed() -> bool:
	var walk := _tuned(&"player/speed") * maxf(speed_scale, 0.0)
	return _flat(velocity).length() > walk + PUSH_MARGIN


## Over a pit, he falls - once nothing carries him (task 41); clear of them all
## and on open floor (§2.13: not in a thing a dash goes through), the place is safe.
func _check_fall() -> void:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena == null:
		return
	if arena.over_pit(global_position):
		if not _carried():
			_fall(arena)
	elif not arena.over_pit(global_position, BODY_RADIUS + SAFE_MARGIN) and arena.open_floor(global_position):
		_safe_point = _flat(global_position)
	elif _wedged(arena):
		# Carried part way over and left there, his centre on the floor: no fall,
		# the edge sets him on the free floor nearest him - his side of it (task
		# 41: a dash over the shaft that landed by its far edge was taken back
		# over it to where he stood before it); none, back to where he stood
		# clear of it (31.11e: its floor there still - Arena.safe_back).
		var out := _nearest_free_round(_flat(global_position), arena)
		if out.is_finite():
			_safe_point = out
		else:
			out = arena.safe_back(_safe_point, BODY_RADIUS)
		global_position = Vector3(out.x, FLOOR_Y, out.z)
		velocity = Vector3.ZERO
		reset_physics_interpolation()


## Task 41 (rules §2.13): a dash, a flight or a push carries him now - over a
## pit he does not fall yet. A push here is faster than his full walk: the run a
## dash leaves him at is none, whatever slows his walk (a grab, a puddle).
func _carried() -> bool:
	if _dashing or _launching:
		return true
	return _flat(velocity).length() > _tuned(&"player/speed") + PUSH_MARGIN


## Out of the dash and the push, his body OVER_EDGE or deeper over a pit.
func _wedged(arena: Arena) -> bool:
	if _carried() or _safe_point == Vector3.INF:
		return false
	return arena.over_pit(global_position, BODY_RADIUS - OVER_EDGE)


## Rules §2.13: `hero/fall_damage` and back on the last safe point.
func _fall(arena: Arena) -> void:
	var back := arena.safe_back(_safe_point, BODY_RADIUS)
	var from := global_position
	teleport(back)
	collision_mask = _body_mask
	Events.player_fell.emit(from)
	var hit := HitInfo.make(_tuned(&"hero/fall_damage"), HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, FALL_TAG)
	hit.true_damage = true
	health.invulnerable = false
	health.apply_hit(hit)
	_refresh_invulnerability()


func is_dashing() -> bool:
	return _dashing


## Seconds a dash lasts now (`player/dash_duration`): the look's vanish follows it.
func dash_duration() -> float:
	return _tuned(&"player/dash_duration")


func get_dash_charges() -> int:
	return _dash_charges


## Rules §8як.8 (task 27): the charge being recharged, its share done (0 with all ready).
func dash_recharge_share() -> float:
	if _dash_charges >= _dash_max_charges:
		return 0.0
	return clampf(_dash_recharge / maxf(_tuned(&"player/dash_cooldown"), 0.001), 0.0, 1.0)


func get_max_dash_charges() -> int:
	return _dash_max_charges


## Gives `count` charges of the dash back at once, never past the most (rules
## §8л.13, the teacher's «Шпаргалка»). How many came back.
func give_dash_charges(count: int) -> int:
	var given := clampi(count, 0, maxi(_dash_max_charges - _dash_charges, 0))
	if given <= 0:
		return 0
	_dash_charges += given
	if _dash_charges >= _dash_max_charges:
		_dash_recharge = 0.0
	dash_charges_changed.emit(_dash_charges, _dash_max_charges)
	return given


## True while the i-frames after a hit are running.
func is_hurt_invulnerable() -> bool:
	return _hurt_invuln_left > 0.0


## No control for `seconds`: the player does not walk, dash, aim or attack. A
## dash or a flight in progress finishes. A second call keeps the longer time.
func stun(seconds: float) -> void:
	if seconds <= 0.0 or health.is_dead():
		return
	_stun_left = maxf(_stun_left, seconds)
	_dash_pressed_at = -INF
	Events.player_stunned.emit(seconds)


func is_stunned() -> bool:
	return _stun_left > 0.0


## Open for `seconds` (an enemy broke free of the hands, `grab/break_open`): the
## player walks, but neither dashes nor punches. A second call keeps the longer time.
func open_for(seconds: float) -> void:
	if seconds > 0.0:
		_open_left = maxf(_open_left, seconds)


func is_open() -> bool:
	return _open_left > 0.0


## The casing module: each charge absorbs one hit whole (true damage goes past it).
func set_casing(charges: int) -> void:
	var value := maxi(charges, 0)
	if value == _casing:
		return
	_casing = value
	Events.casing_changed.emit(_casing)


func get_casing() -> int:
	return _casing


## A flight of `distance` metres in `duration` seconds along `direction` that the
## player does not steer and nothing hurts. The body passes through enemies and
## stops at `world` and at the `rail` of the shaft; after it the player stands.
## `over_pits` (the ram, task 41: a dash along the aim, §2.13's [РЕШЕНИЕ]): it
## passes the rail as a dash - ended over a pit he falls, past it he was carried.
func launch(direction: Vector3, distance: float, duration: float, over_pits: bool = false) -> void:
	var along := _flat(direction)
	if health.is_dead() or along.length() < 0.001 or distance <= 0.0 or duration <= 0.0:
		return
	_finish_dash_state()
	_dash_invuln_ending = false
	_dash_invulnerable = false
	_dash_pressed_at = -INF
	_launching = true
	_launch_direction = along.normalized()
	_launch_speed = distance / duration
	_launch_left = duration
	_launch_invulnerable = true
	_launch_invuln_ending = false
	collision_layer = 0
	collision_mask = Layers.WORLD | Layers.EDGE | (0 if over_pits else Layers.RAIL)
	_refresh_invulnerability()


func is_launching() -> bool:
	return _launching


## A short push of `distance` metres in `duration` seconds along `direction`
## that the player does not steer: the lunge of a strike. Unlike launch() the
## body keeps its layers (an enemy or a wall stops it) and nothing makes the
## player invulnerable. It is his own step: the edge of a pit holds it (§2.13).
func lunge(direction: Vector3, distance: float, duration: float) -> void:
	var along := _flat(direction)
	if health.is_dead() or along.length() < 0.001 or distance <= 0.0 or duration <= 0.0 or _launching:
		return
	_lunge_velocity = along.normalized() * distance / duration
	_lunge_left = duration


func is_lunging() -> bool:
	return _lunge_left > 0.0


## Seconds since the last dash ended (INF before the first): the strike out of a
## dash reads it.
func time_since_dash_end() -> float:
	return _clock - _dash_ended_at


## True while the gamepad aims (it was touched last); false while the mouse does.
func is_gamepad_mode() -> bool:
	return _gamepad


## The walk the player asks for now: flat, at most 1 long. Zero while his input is
## not obeyed (stunned, dead, a screen took control away). Doors read it.
func get_move_input() -> Vector3:
	return _read_move_input()


## True while the player's input is obeyed: `control_enabled` is on (death turns
## it off) and he is not stunned.
func has_control() -> bool:
	return _in_control()


## Adds a flat velocity impulse in m/s. Ignored in the dash, a flight, «Неваляшка»'s stand (§8яс.11).
func apply_knockback(impulse: Vector3) -> void:
	# Dead, he lies where he fell: no blast moves him on (the eye pass, task 12).
	if _dashing or _launching or health.is_dead() or has_meta(Strike.UNPUSHABLE):
		return
	velocity += Vector3(impulse.x, 0.0, impulse.z)


## Instant move with no smoothing (a new room). Stops the body and
## tells physics interpolation not to slide from the old place.
## Rules §8н.8 (task 20; the author, 82c55c8): he comes to seated in the
## doctor's chair at `seat` (a point of the world) - his body where it stands,
## before the chair; his look on the seat in its seated clip (HeroLook.SEATED),
## facing `facing`; the first move stands him up (stand()).
func sit(seat: Vector3, facing: Vector3 = Vector3.BACK) -> void:
	var look := get_node_or_null(^"Look") as CharacterVisual
	if look == null:
		return
	velocity = Vector3.ZERO
	_seated = true
	look.face(facing)
	look.position = Vector3(seat.x - global_position.x, 0.0, seat.z - global_position.z)
	look.hold_pose("%s/%s" % [HeroLook.MIXAMO_LIBRARY, HeroLook.SEATED], HeroLook.SEATED_AT)


## True while he sits in the chair (sit()).
func is_seated() -> bool:
	return _seated


## Up from the chair: his look back over his body, his movement on.
func stand() -> void:
	if not _seated:
		return
	_seated = false
	var look := get_node_or_null(^"Look") as CharacterVisual
	if look == null:
		return
	look.end_action()
	var tween := create_tween()
	tween.tween_property(look, ^"position", Vector3.ZERO, STAND_SEC)


func teleport(to: Vector3) -> void:
	global_position = Vector3(to.x, FLOOR_Y, to.z)
	# Out of the chair at once (§8н.8): his look over his body again.
	if _seated:
		_seated = false
		var look := get_node_or_null(^"Look") as CharacterVisual
		if look != null:
			look.end_action()
			look.position = Vector3.ZERO
	_finish_dash_state()
	_finish_launch_state()
	_launch_invuln_ending = false
	_launch_invulnerable = false
	_dash_invuln_ending = false
	_dash_invulnerable = false
	_refresh_invulnerability()
	velocity = Vector3.ZERO
	_dash_pressed_at = -INF
	reset_physics_interpolation()
	teleported.emit()


## Where a ray meets the horizontal plane y = floor_y. Returns Vector3.INF (check with
## is_finite()) when the ray is parallel to the plane or points away from it.
static func ray_to_floor(origin: Vector3, direction: Vector3, floor_y: float = 0.0) -> Vector3:
	if absf(direction.y) < 0.00001:
		return Vector3.INF
	var distance := (floor_y - origin.y) / direction.y
	if distance < 0.0:
		return Vector3.INF
	var point := origin + direction * distance
	point.y = floor_y
	return point


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


func _max_hp() -> float:
	return maxf(_tuned(&"player/max_hp"), 1.0)


func _max_armor() -> float:
	return maxf(_tuned(&"player/max_armor"), 0.0)


func _max_dash_charges() -> int:
	return maxi(roundi(_tuned(&"player/dash_charges")), 1)


## True while the player's input is obeyed.
func _in_control() -> bool:
	return control_enabled and _stun_left <= 0.0


func _read_move_input() -> Vector3:
	if not _in_control():
		return Vector3.ZERO
	# get_vector caps the length at 1, so a diagonal is not faster than a straight line.
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return Vector3(input.x, 0.0, input.y)


func _walk_step(input_direction: Vector3, delta: float) -> void:
	var rate := _tuned(&"player/friction")
	if not input_direction.is_zero_approx():
		rate = _tuned(&"player/accel")
	# The windup of the strong strike roots him (rules §8в.1).
	var scale := 0.0 if _striking() else maxf(speed_scale, 0.0)
	# Calm in the shelter (§8к.7) he walks at his calm walk's speed.
	var walk := _tuned(&"hero/shelter_speed") if calm else _tuned(&"player/speed")
	velocity = velocity.move_toward(input_direction * walk * scale, rate * delta)
	velocity.y = 0.0
	move_and_slide()


## The Strike under the WeaponMount winds up (rules §8в.1): he stands.
func _striking() -> bool:
	var strike := weapon_mount.get_node_or_null(^"Strike") as Strike if weapon_mount != null else null
	return strike != null and strike.is_winding_up()


# --- dash ---------------------------------------------------------------------

## Charges come back one at a time, each after player/dash_cooldown (at
## dash_recharge_rate of its pace), and not during a dash.
func _tick_dash_charges(delta: float) -> void:
	var maximum := _max_dash_charges()
	if maximum != _dash_max_charges:
		# A new charge arrives full; a lost one is simply cut off.
		_dash_charges = clampi(_dash_charges + maxi(maximum - _dash_max_charges, 0), 0, maximum)
		_dash_max_charges = maximum
		dash_charges_changed.emit(_dash_charges, _dash_max_charges)
	if _dash_charges >= _dash_max_charges:
		_dash_recharge = 0.0
		return
	if _dashing or dash_recharge_rate <= 0.0:
		return
	_dash_recharge += delta * dash_recharge_rate
	if _dash_recharge >= _tuned(&"player/dash_cooldown") - 0.00001:
		_dash_recharge = 0.0
		_dash_charges += 1
		dash_charges_changed.emit(_dash_charges, _dash_max_charges)


func _can_start_dash() -> bool:
	if not _in_control() or calm or _dash_charges <= 0 or _finisher_locked() or is_open():
		return false
	return _clock - _dash_pressed_at <= _tuned(&"player/dash_buffer")


## The pause after the finisher of a series (rules 2.4a): no dash. A press in it
## stays buffered and may fire as the pause ends.
func _finisher_locked() -> bool:
	var fists := weapon_mount.get_node_or_null(^"Fists") as Fists if weapon_mount != null else null
	return fists != null and fists.finisher_lock_left() > 0.0


func _start_dash(input_direction: Vector3) -> void:
	_dash_pressed_at = -INF  # one press fires one dash
	var duration := _tuned(&"player/dash_duration")
	if duration <= 0.0:
		return
	_dash_direction = _aim_direction
	if not input_direction.is_zero_approx():
		_dash_direction = input_direction.normalized()
	_dashing = true
	_dash_time_left = duration
	# Rules §8г.9, both ways: enemies do not see his body either, or they are
	# shoved out of it and ride the dash with him.
	collision_layer = _body_layer & ~Layers.PLAYER_BODY
	_dash_layer_ending = false
	_layer_retries = 0
	_dash_charges -= 1
	dash_charges_changed.emit(_dash_charges, _dash_max_charges)
	_dash_invulnerable = true
	_dash_invuln_ending = false
	_refresh_invulnerability()
	Events.player_dashed.emit()


func _dash_step(delta: float) -> void:
	# The last tick is shortened, so the distance is dash_speed * dash_duration
	# at any physics rate.
	var step := minf(_dash_time_left, delta)
	velocity = _dash_direction * _tuned(&"player/dash_speed") * (step / delta)
	move_and_slide()
	_dash_time_left = maxf(_dash_time_left - step, 0.0)
	if _dash_time_left <= 0.00001:
		_end_dash()


func _end_dash() -> void:
	_finish_dash_state()
	_dash_ended_at = _clock
	# Leave the dash at run speed: holding the direction keeps running without a hitch.
	velocity = _dash_direction * _tuned(&"player/speed")
	_step_out(_dash_direction)
	Events.player_dash_ended.emit()


## Starts a dash along `direction` (flat) now, as a press with that walk would
## (the soak bot, the dash's autotest). False when no dash can start: no charge,
## no control, calm (§8к.7), in a dash, a flight or the pause after a finisher.
func dash_toward(direction: Vector3) -> bool:
	if _dashing or _launching or _held_by != null or health.is_dead():
		return false
	if not _in_control() or calm or _dash_charges <= 0 or _finisher_locked() or is_open():
		return false
	_start_dash(_flat(direction))
	return _dashing


## True when his body standing at `at` would be inside a wall, a prop or an
## enemy: touching one is not being inside it (STEP_OUT_SLACK).
func body_blocked_at(at: Vector3) -> bool:
	return blocking_body(at) != null


## What his body standing at `at` would be inside of (a wall, a prop, an
## enemy); null when nothing.
func blocking_body(at: Vector3) -> Node:
	if not is_inside_tree():
		return null
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _check_shape()
	query.transform = Transform3D(Basis.IDENTITY, _flat(at) + _shape_offset())
	query.collision_mask = Layers.WORLD | Layers.ENEMY_BODY
	query.exclude = [get_rid()]
	var found := get_world_3d().direct_space_state.intersect_shape(query, 1)
	return found[0].get("collider") as Node if not found.is_empty() else null


## Rules §8г.9: the dash ended inside an enemy or a prop. He stands on the
## nearest free point ahead along `along`, with none there on the nearest free
## point round him; a free point is clear of bodies and of pits, and no wall or
## rail stands between. Over a pit he falls as before (D-040).
func _step_out(along: Vector3) -> void:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena != null and arena.over_pit(global_position):
		return
	if not body_blocked_at(global_position):
		return
	var here := _flat(global_position)
	var ahead := _flat(along).normalized()
	var found := Vector3.INF
	# Task 31.4: the way out runs through what the dash passes (a machine
	# island's next lathe), never a wall, a column or a rail.
	var skip := _passed_rids(arena)
	var steps := int(STEP_OUT_AHEAD / STEP_OUT_STEP + 0.5)
	for i in range(1, steps + 1):
		if ahead.is_zero_approx():
			break
		var point := here + ahead * STEP_OUT_STEP * i
		if _free_spot(here, point, arena, skip):
			found = point
			break
	if not found.is_finite():
		found = _nearest_free_round(here, arena, skip)
	if found.is_finite():
		global_position = found
		reset_physics_interpolation()


## The nearest free point round `here`, ring by ring; INF when there is none.
func _nearest_free_round(here: Vector3, arena: Arena, skip: Array[RID] = []) -> Vector3:
	var rings := int(STEP_OUT_AROUND / STEP_OUT_STEP + 0.5)
	for ring in range(1, rings + 1):
		var radius := STEP_OUT_STEP * ring
		for k in STEP_OUT_ANGLES:
			var angle := TAU * k / STEP_OUT_ANGLES
			var point := here + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if _free_spot(here, point, arena, skip):
				return point
	return Vector3.INF


## Task 31.4: the bodies of `arena` the dash passes (their RIDs), his own too -
## the step out's ray does not stop at them.
func _passed_rids(arena: Arena) -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	for body in _passable(arena, true):
		out.append(body.get_rid())
	return out


func _free_spot(from: Vector3, point: Vector3, arena: Arena, skip: Array[RID] = []) -> bool:
	if arena != null and arena.over_pit(point, BODY_RADIUS):
		return false
	if body_blocked_at(point):
		return false
	var lift := Vector3.UP * STEP_OUT_RAY_Y
	var ray := PhysicsRayQueryParameters3D.create(from + lift, point + lift, Layers.WORLD | Layers.RAIL, skip if not skip.is_empty() else ([get_rid()] as Array[RID]))
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## His body for the check of being inside something: STEP_OUT_SLACK thinner.
func _check_shape() -> CapsuleShape3D:
	if _blocked_shape == null:
		var own := _body_shape_node().shape as CapsuleShape3D if _body_shape_node() != null else null
		_blocked_shape = CapsuleShape3D.new()
		_blocked_shape.radius = (own.radius if own != null else BODY_RADIUS) - STEP_OUT_SLACK
		_blocked_shape.height = (own.height if own != null else 1.8) - 2.0 * STEP_OUT_SLACK
	return _blocked_shape


func _shape_offset() -> Vector3:
	var node := _body_shape_node()
	return node.position if node != null else Vector3(0.0, 0.98, 0.0)


func _body_shape_node() -> CollisionShape3D:
	return get_node_or_null(^"CollisionShape3D") as CollisionShape3D


## Everything a dash switched on is switched off here, however the dash ends.
func _finish_dash_state() -> void:
	# The body comes back to the enemies' sight on the next tick, as the i-frames
	# go: the physics has his body where the dash and its step out left him only
	# after this step, and an enemy that saw it at once saw it a tick behind, in
	# itself, and was shoved through him (QA's probe of task 12).
	_dash_layer_ending = _dash_layer_ending or _dashing
	_dashing = false
	_dash_time_left = 0.0
	_dash_invuln_ending = _dash_invulnerable


# --- flight ---------------------------------------------------------------------

func _launch_step(delta: float) -> void:
	# The last tick is shortened, so the flight covers its distance at any physics rate.
	var step := minf(_launch_left, delta)
	velocity = _launch_direction * _launch_speed * (step / delta)
	move_and_slide()
	_launch_left = maxf(_launch_left - step, 0.0)
	if _launch_left <= 0.00001:
		_finish_launch_state()
		_launch_invuln_ending = _launch_invulnerable


func _lunge_step(delta: float) -> void:
	# The last tick is shortened, so the lunge covers its distance at any physics rate.
	var step := minf(_lunge_left, delta)
	velocity = _lunge_velocity * (step / delta)
	move_and_slide()
	_lunge_left = maxf(_lunge_left - step, 0.0)
	if _lunge_left <= 0.00001:
		_lunge_left = 0.0
		velocity = Vector3.ZERO


func _finish_launch_state() -> void:
	if not _launching:
		return
	_launching = false
	_launch_left = 0.0
	collision_layer = _body_layer
	collision_mask = _body_mask
	velocity = Vector3.ZERO


# --- health and i-frames --------------------------------------------------------

## Follows player/max_hp. A higher maximum heals by the gain, a lower one cuts hp.
func _apply_max_hp() -> void:
	health.set_max_hp(_max_hp(), true)


## «Броня» (rules §8м.2, §8м-armor): his armour full - as he leaves the shelter
## and as every room of a run starts (RunDirector). It never grows inside a room.
func refill_armor() -> void:
	health.set_max_armor(_max_armor())
	health.refill_armor()


func armor() -> float:
	return health.armor


func max_armor() -> float:
	return health.max_armor


## The armour's bar (game-developer2's GameHud) reads Events.armor_changed.
func _on_armor_changed(value: float, most: float) -> void:
	Events.armor_changed.emit(value, most)


func _tick_hurt_invulnerability(delta: float) -> void:
	_hurt_flash_left = maxf(_hurt_flash_left - delta, 0.0)
	if _hurt_invuln_left > 0.0:
		_hurt_invuln_left = maxf(_hurt_invuln_left - delta, 0.0)
		if _hurt_invuln_left <= 0.0:
			_refresh_invulnerability()


## I-frames after a hit: `player/hurt_invuln` after a landed one, `player/casing_invuln`
## after one the casing absorbed.
func _start_hurt_invulnerability(key: StringName = &"player/hurt_invuln") -> void:
	_hurt_invuln_left = maxf(_tuned(key), 0.0)
	_refresh_invulnerability()


func _refresh_invulnerability() -> void:
	health.invulnerable = _dash_invulnerable or _launch_invulnerable or _hurt_invuln_left > 0.0


## The body is never hidden: the hurt i-frames blink between the normal and a dim look.
func _update_hurt_visual() -> void:
	var material: Material = null
	if _hurt_flash_left > 0.0:
		material = _flash_material
	elif not health.is_dead() and _hurt_invuln_left > 0.0:
		if int(_hurt_invuln_left * HURT_BLINK_HZ * 2.0) % 2 == 1:
			material = _dim_material
	_body.material_override = material


## «Заслон» (task 8, rules §8б.11): `ready` - the next hit is taken whole as a
## charge of the casing is, with its i-frames, and spends it.
func set_screen(ready: bool) -> void:
	if _screen == ready:
		return
	_screen = ready
	Events.screen_changed.emit(ready)


func has_screen() -> bool:
	return _screen


## The i-frames of a dash are on now (task 8, «Встречный»).
func is_dash_invulnerable() -> bool:
	return _dash_invulnerable


## Health.pre_hit: the casing absorbs the hit whole and spends a charge. The
## absorbed hit starts `player/casing_invuln` of i-frames (rules, section 4: two
## blows of one tick cost one charge), but it neither pushes nor counts as a hit taken
## (no Events.player_hit). Without a charge what the player takes is scaled
## before it lands. True damage never comes here.
func _before_hit(hit: HitInfo) -> bool:
	# «Заслон» first: the first hit of the room, as a charge of the casing.
	if _screen:
		set_screen(false)
		_start_hurt_invulnerability(&"player/casing_invuln")
		return false
	# Rules §8ц.3 (task 21): an armour-piercing one's blow goes through the casing.
	if _casing > 0 and not HouseGuard.against(hit.source, &"casing"):
		set_casing(_casing - 1)
		_start_hurt_invulnerability(&"player/casing_invuln")
		return false
	hit.amount *= maxf(_tuned(&"player/damage_taken_scale"), 0.0)
	return hit.amount > 0.0


# --- aim --------------------------------------------------------------------------

func _update_aim() -> void:
	if not _in_control():
		pass
	elif has_aim_override():
		_aim_direction = _aim_override
		_aim_point = _flat(global_position) + _aim_direction * AIM_OVERRIDE_REACH
		_has_aim_point = true
	elif not _aim_by_gamepad():
		var viewport := get_viewport()
		var camera: Camera3D = viewport.get_camera_3d() if viewport != null else null
		if camera != null:
			var mouse := viewport.get_mouse_position()
			var point := ray_to_floor(
				camera.project_ray_origin(mouse),
				camera.project_ray_normal(mouse),
				FLOOR_Y + _tuned(&"player/aim_plane_height")
			)
			if point.is_finite():
				_aim_point = _flat(point)
				_has_aim_point = true
				var to_point := _flat(point - global_position)
				if to_point.length() >= MIN_AIM_DISTANCE:
					_aim_direction = to_point.normalized()
	_apply_aim_to_nodes()


## Gamepad aim (rules, section 9): the right stick when it is deflected, otherwise
## the direction of movement. False: the mouse aims.
func _aim_by_gamepad() -> bool:
	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	if stick.length() >= AIM_STICK_MIN:
		# Only the stick is bound to these actions: it has been touched.
		_gamepad = true
	if not _gamepad:
		return false
	var wanted := Vector3(stick.x, 0.0, stick.y)
	if stick.length() < AIM_STICK_MIN:
		var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		wanted = Vector3(move.x, 0.0, move.y)
	if wanted.length() >= AIM_STICK_MIN:
		_aim_direction = wanted.normalized()
	_aim_point = _flat(global_position) + _aim_direction * AIM_OVERRIDE_REACH
	_has_aim_point = true
	return true


func _apply_aim_to_nodes() -> void:
	var aim_basis := Basis.looking_at(_aim_direction, Vector3.UP)
	weapon_mount.global_basis = aim_basis
	_aim_pivot.global_basis = aim_basis


# --- signals ----------------------------------------------------------------------

func _on_damaged(hit: HitInfo) -> void:
	_hurt_flash_left = HURT_FLASH_SEC
	_start_hurt_invulnerability()
	Events.player_hit.emit(hit)
	if hit.knockback > 0.0 and not hit.direction.is_zero_approx():
		apply_knockback(hit.direction * hit.knockback)


func _on_died(hit: HitInfo) -> void:
	control_enabled = false
	# The eye pass (task 12): the body stays where the blow found it - his look
	# falls or flies back from there (HeroLook); its push slid him a metre or
	# two more and carried the flight through the wall.
	velocity = Vector3.ZERO
	Events.player_died.emit(hit)


func _on_tuning_changed(key: StringName, _value: float) -> void:
	if key == &"player/max_hp":
		_apply_max_hp()
	elif key == &"player/max_armor":
		# A lower maximum cuts the armour; a higher one waits for the next refill.
		health.set_max_armor(_max_armor())


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, FLOOR_Y, vector.z)
