## The player actor: 8-way walk on XZ, a dash with i-frames through enemies and props (§1.2, §8г.9-13,
## §8ял.4), aim by mouse or gamepad, the fall over a pit's edge (§2.13, D-040). Public contract in
## docs/ARCHITECTURE.md; every tunable number is read from Tuning when used.
class_name Player
extends Hero

## teleport() moved the body: whoever depends on where the player stands lets go.
signal teleported

## His aim (player/player_aim.gd), his body among the others (player_body.gd), his extra lives
## (player_revive.gd): parts that see him as a Hero (engineering §14, П1).
const AIM := preload("res://player/player_aim.gd")
const INPUT_DEVICE := preload("res://core/input_device.gd")
const BODY := preload("res://player/player_body.gd")
const NUMBERS := preload("res://player/player_numbers.gd")
const REVIVE := preload("res://player/player_revive.gd")
const WALLS_FIRST := preload("res://core/walls_first.gd")
## A push this strong (m/s) is heard - knocked back.
const KNOCKED_SOUND := 6.0
const FLOOR_Y := 0.0
## White flash right after a hit, then blinking for the rest of the hurt i-frames.
const HURT_FLASH_SEC := 0.1
const HURT_BLINK_HZ := 10.0
## The right stick aims from this deflection on (player_aim.gd).
const AIM_STICK_MIN := AIM.STICK_MIN

## The one place where the defaults of the player's Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"player/speed": 7.0,
	&"player/accel": 70.0,
	&"player/friction": 60.0,
	&"player/max_hp": 120.0,
	## Rules §8м.2: the armour over his health, «Броня» bought adds to it.
	&"player/max_armor": 0.0,
	## Rules §1.2, §8г.13: the vanish is the dash.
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
	## Rules §8к.7, §8к.10, §8яд.6: his walk in the shelter (Player.calm). His clip jog_forward is
	## played to this speed by its planted foot (HeroLook._stance_speed); past
	## HeroLook.CALM_WALK_MAX_RATE his fight run plays, slowed to it.
	&"hero/shelter_speed": 2.6,
}
## The tag of the fall's hit.
const FALL_TAG := &"fall"
## How far past the body's radius (Hero.BODY_RADIUS) off a pit a safe point is.
const SAFE_MARGIN := 0.15
## Faster than the walk by this much, the player is pushed: the edge lets him over.
const PUSH_MARGIN := 0.5
## Out of the dash and the push, his body this deep over the edge (wedged
## between a pit and a wall, or left there by a dash): the edge puts him back.
const OVER_EDGE := 0.1
## Rules §8г.9: the farthest a dash ended inside a body puts him ahead along it; the height of the line
## to a free point (player_body.gd).
const STEP_OUT_AHEAD := BODY.STEP_OUT_AHEAD
const STEP_OUT_RAY_Y := BODY.STEP_OUT_RAY_Y
## The tick his body comes back to the enemies' sight after a dash it may be
## inside one yet (a creep ran into him while it was off): he steps out again and the body stays off a tick more, so the
## physics has his new place first. At most this many ticks, then the physics
## parts them as it does.
const LAYER_RETRIES := 3
## §8ял.4: the obstacle kinds the dash never passes - walls and columns (player_body.gd).
const SOLID_KINDS: Array[StringName] = BODY.SOLID_KINDS

## Rules §8к.7: in the shelter he is calm - no fight: no dash, no
## blow, no grab, no strike (WeaponBase.owner_in_control()); the drum's keys are
## off out of a fight already (RunDirector). He walks, E and Esc work. His look
## shows no spot under him and no aim arrow (HeroLook). RunDirector sets it.
var calm: bool = false
## Rules §8н.8: seated in the doctor's chair (sit()); his look back over him in this long.
var _seated: bool = false
const STAND_SEC := 0.25
## Multiplier of the walking speed (the Triple-Faced's wet floor sets it).
var speed_scale: float = 1.0
## Rules §8ям.9 («Затопление»): the share of the usual pace his dashes come back at -
## `decree/flood_water_recharge` in the water; the flood's decree sets it, 1 again as it ends.
var dash_recharge_rate: float = 1.0

## Game time in seconds, advanced in the physics step, so buffers freeze with the game.
var _clock: float = 0.0
## The last point the player stood on clear of every pit (the fall brings him
## back there); INF before the first.
var _safe_point: Vector3 = Vector3.INF
## Who holds him (a brute's grab): his body is where it puts it.
var _held_by: Node3D = null

var _dash_pressed_at: float = -INF
## The physics frame the tree unpaused on: the press that shut a screen is no dash (§8э.1).
var _unpaused_at: int = -1
var _dashing: bool = false
## A dash's start was told (Events.player_dashed), its end not yet: each start has one end, whatever ends the dash.
var _dash_told: bool = false
var _dash_time_left: float = 0.0
var _dash_direction: Vector3 = Vector3.FORWARD
var _dash_charges: int = 1
var _dash_max_charges: int = 1
## Seconds collected toward the next charge.
var _dash_recharge: float = 0.0

## «Заслон» (rules §8б.11): the next hit is taken whole (Augments arms it).
var _screen: bool = false
## Two independent reasons to be invulnerable; Health.invulnerable is their OR. The dash's covers a flight that counts
## as one (Flight.AS_DASH).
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
## Charges of the casing module: each absorbs one hit whole.
var _casing: int = 0
var _aim: AIM = AIM.new(self)
var _body_part: BODY = BODY.new(self)
## The extra lives (player_revive.gd; Health.before_death).
var revive: REVIVE = REVIVE.new(self)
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
var _flash_material: StandardMaterial3D
var _dim_material: StandardMaterial3D

@onready var weapon_mount: Node3D = $WeaponMount
@onready var _aim_pivot: Node3D = $AimPivot
@onready var _body: MeshInstance3D = $Body
## His scene's weapons and look, taken once (engineering §11.2: no search of the tree in a tick); null: none.
@onready var strike: Strike = get_node_or_null(^"WeaponMount/Strike") as Strike
@onready var fists: Fists = get_node_or_null(^"WeaponMount/Fists") as Fists
@onready var _look: CharacterVisual = get_node_or_null(^"Look") as CharacterVisual
## The room's arena, made at the first fall check.
var _arenas: GroupList


func _ready() -> void:
	health = $Health
	hurtbox = $Hurtbox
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
	health.before_death = revive.before_death
	revive.scene_started.connect(_on_revive_started)
	revive.scene_ended.connect(invulnerable_for)
	_dash_max_charges = _max_dash_charges()
	_dash_charges = _dash_max_charges
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	Tuning.value_changed.connect(_on_tuning_changed)
	_aim.turns_with([weapon_mount, _aim_pivot] as Array[Node3D])
	_aim.apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_unpaused_at = Engine.get_physics_frames()


func _process(_delta: float) -> void:
	_update_hurt_visual()


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return  # time scale 0: nothing moves
	_clock += delta
	revive.tick(delta)  # The revive's scene.
	if way_out.is_on():
		_leave_step(delta)
		return
	if _dash_layer_ending:
		_end_dash_layer()
	if _dash_invuln_ending or _launch_invuln_ending:
		_end_move_i_frames()
	_stun_left = maxf(_stun_left - delta, 0.0)
	_tick_hurt_invulnerability(delta)
	_tick_dash_charges(delta)
	# A dash ended (its lunge, a flight, a hold next): its props solid again.
	_body_part.sync_through(_dashing)
	# Aim is updated in the physics step only: WeaponMount is physics-interpolated,
	# so turning it from _process would fight the interpolation.
	_update_aim()
	_watch_the_walls(delta)
	if _held_by != null and _still_held():
		return
	# Left over a pit by whatever moved him since: he falls before the
	# edge's body comes back into his mask and pushes him off it.
	_check_fall()
	if _launching:
		_launch_step(delta)
		_check_fall()
		return
	if is_lunging():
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
		if INPUT_DEVICE.pressed_in_world(&"dash", _unpaused_at):
			_dash_pressed_at = _clock
	else:
		_dash_pressed_at = -INF
	if not _dashing and _can_start_dash():
		_start_dash(input_direction)
	collision_mask = BODY.step_mask(_body_mask, _dashing, _is_pushed())
	_body_part.sync_through(_dashing)
	if _dashing:
		_dash_step(delta)
	else:
		_walk_step(input_direction, delta)
	_check_fall()


## The dash's body layer back once he stands clear (a few ticks of stepping out of a body at most).
func _end_dash_layer() -> void:
	if not _launching and _layer_retries < LAYER_RETRIES and _body_part.body_blocked_at(global_position):
		_layer_retries += 1
		_body_part.step_out(_dash_direction)
	else:
		_dash_layer_ending = false
		_layer_retries = 0
		if not _launching:
			collision_layer = _body_layer


## The i-frames of a dash or a flight cover its whole last tick, whatever acts after the player in it.
func _end_move_i_frames() -> void:
	if _dash_invuln_ending:
		_dash_invulnerable = false
	if _launch_invuln_ending:
		_launch_invulnerable = false
	_dash_invuln_ending = false
	_launch_invuln_ending = false
	_refresh_invulnerability()


## Held: the holder moves the body (true, he stands still); let go when it is gone or dead (false).
func _still_held() -> bool:
	# A holder is a body (Actor: the brute, a stand-in) - its Health child is its health.
	var holder_health: Health = (_held_by as Actor).health if is_instance_valid(_held_by) and _held_by is Actor else null
	if not is_instance_valid(_held_by) or (holder_health != null and holder_health.is_dead()):
		release_seized(_flat(global_position))
		return false
	velocity = Vector3.ZERO
	return true


## Seized by `by` (a brute's grab) for `seconds` at most: no control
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


## Out of the room through its doorway (way_out): his own run, or the dash he came in with run out, past the wall's
## body that holds everyone else; a flight for whoever asks - nothing hurts, pushes or holds him. teleport() ends it.
func _leave_step(delta: float) -> void:
	_launching = true
	_launch_invulnerable = true
	_lunge_left = 0.0
	collision_layer = 0
	collision_mask = 0
	_refresh_invulnerability()
	_update_aim()
	var pace := minf(_flat(velocity).length() + _tuned(&"player/accel") * delta, _walk_pace())
	if _dashing:
		pace = _tuned(&"player/dash_speed")
	velocity = way_out.velocity(global_position, pace, delta)
	move_and_slide()
	if not _dashing:
		# A flight that counted as a dash ends at the door.
		flying_as_dash = false
		_tell_dash_end()
		return
	_dash_time_left -= delta
	if _dash_time_left <= 0.00001:
		_finish_dash_state()
		_dash_ended_at = _clock
		_tell_dash_end()


## Faster than the walk: a push (rules §2.13), not his own steps.
func _is_pushed() -> bool:
	var walk := _tuned(&"player/speed") * maxf(speed_scale, 0.0)
	return _flat(velocity).length() > walk + PUSH_MARGIN


func _arena() -> Arena:
	if _arenas == null:
		_arenas = GroupList.new(get_tree(), Groups.ARENA)
	return _arenas.first() as Arena


## The net (core/room_watch.gd): his middle out of the walls too long, he is back on his safe point. Not while someone
## holds him nor for the dead.
func _watch_the_walls(delta: float) -> void:
	var arena := _arena()
	if arena == null or health.is_dead():
		return
	var out := not arena.within_walls(global_position, 0.0)
	if not room_watch.tick(global_position, out, _move_now(), delta):
		return
	var from := global_position
	teleport(arena.safe_back(_safe_point, BODY_RADIUS))
	room_watch.told(from, global_position)


## The move that carries him now, in the words of the run's log.
func _move_now() -> StringName:
	if _held_by != null:
		return ROOM_WATCH.HELD
	if _launching:
		return &"flight_dash" if flying_as_dash else &"flight"
	if _dashing:
		return &"dash"
	if is_lunging():
		return &"blow_step"
	return &"pushed" if _is_pushed() else &"walk"


## Over a pit, he falls - once nothing carries him; clear of them all
## and on open floor (§2.13: not in a thing a dash goes through), the place is safe.
func _check_fall() -> void:
	var arena := _arena()
	if arena == null:
		return
	if arena.over_pit(global_position):
		if not _carried():
			_fall(arena)
	elif not arena.over_pit(global_position, BODY_RADIUS + SAFE_MARGIN) and arena.open_floor(global_position):
		_safe_point = _flat(global_position)
	elif _wedged(arena):
		# Carried part way over and left there, his centre on the floor: no fall,
		# the edge sets him on the free floor nearest him - his side of it (not
		# back over the shaft); none, back to where he stood clear of it if its
		# floor is there still (Arena.safe_back).
		var out := _body_part.nearest_free_round(_flat(global_position), arena)
		if out.is_finite():
			_safe_point = out
		else:
			out = arena.safe_back(_safe_point, BODY_RADIUS)
		global_position = Vector3(out.x, FLOOR_Y, out.z)
		velocity = Vector3.ZERO
		reset_physics_interpolation()


## Rules §2.13: a dash, a flight or a push carries him now - over a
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
	return _dashing or flying_as_dash


## Seconds a dash lasts now (`player/dash_duration`): the look's vanish follows it.
func dash_duration() -> float:
	return _tuned(&"player/dash_duration")


func get_dash_charges() -> int:
	return _dash_charges


## Rules §8як.8: the charge being recharged, its share done (0 with all ready).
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


## The revive's scene takes his control as a stun does.
func is_stunned() -> bool:
	return _stun_left > 0.0 or revive.is_playing()


## The casing module: each charge absorbs one hit whole (true damage goes past it).
func set_casing(charges: int) -> void:
	var value := maxi(charges, 0)
	if value == _casing:
		return
	_casing = value
	Events.casing_changed.emit(_casing)


func get_casing() -> int:
	return _casing


## Seconds since the last dash ended (INF before the first): the strike out of a
## dash reads it.
func time_since_dash_end() -> float:
	return _clock - _dash_ended_at


## True while the gamepad aims (it was touched last); false while the mouse does.
func is_gamepad_mode() -> bool:
	return Settings.is_gamepad()


## The walk the player asks for now: flat, at most 1 long. Zero while his input is
## not obeyed (stunned, dead, a screen took control away). Doors read it.
func get_move_input() -> Vector3:
	return _read_move_input()


## True while the player's input is obeyed: `control_enabled` is on (death turns
## it off) and he is not stunned.
func has_control() -> bool:
	return _in_control()


## Adds a flat velocity impulse in m/s. Ignored in the dash, a flight, «Неваляшка»'s stand (§8яс.11),
## the revive's scene (§8л.17).
func apply_knockback(impulse: Vector3) -> void:
	# Dead, he lies where he fell: no blast moves him on.
	if _dashing or _launching or health.is_dead() or unpushable or revive.is_playing():
		return
	velocity += Vector3(impulse.x, 0.0, impulse.z)
	if Vector2(impulse.x, impulse.z).length() >= KNOCKED_SOUND:
		Events.sfx.emit(&"hero_knocked", Vector3.INF)


## Instant move with no smoothing (a new room). Stops the body and
## tells physics interpolation not to slide from the old place.
## Rules §8н.8: he comes to seated in the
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
	if _look == null:
		return
	_look.end_action()
	var tween := create_tween()
	tween.tween_property(_look, ^"position", Vector3.ZERO, STAND_SEC)


func teleport(to: Vector3) -> void:
	way_out.stop()
	_finish_dash_state()
	_finish_launch_state()
	# Its end is told where he was: a strip of it is laid there.
	_tell_dash_end()
	global_position = Vector3(to.x, FLOOR_Y, to.z)
	# Out of the chair at once (§8н.8): his look over his body again.
	if _seated:
		_seated = false
		if _look != null:
			_look.end_action()
			_look.position = Vector3.ZERO
	_launch_invuln_ending = false
	_launch_invulnerable = false
	_dash_invuln_ending = false
	_dash_invulnerable = false
	_refresh_invulnerability()
	velocity = Vector3.ZERO
	_dash_pressed_at = -INF
	reset_physics_interpolation()
	teleported.emit()


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


func _max_hp() -> float:
	return NUMBERS.max_hp(TUNING_DEFAULTS)


func _max_armor() -> float:
	return maxf(_tuned(&"player/max_armor"), 0.0)


func _max_dash_charges() -> int:
	return NUMBERS.dash_charges(TUNING_DEFAULTS)


## True while the player's input is obeyed.
func _in_control() -> bool:
	return control_enabled and not is_stunned()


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
	var pace := 0.0 if _striking() else _walk_pace()
	velocity = velocity.move_toward(input_direction * pace, rate * delta)
	velocity.y = 0.0
	_step()


## His own step among the bodies: the enemies he touches part with him, never into a wall or a thing.
func _step() -> void:
	move_and_slide()
	if WALLS_FIRST.pressed(self):
		WALLS_FIRST.out_of_world(self)


## His walk's full speed now; calm in the shelter (§8к.7) his calm walk's.
func _walk_pace() -> float:
	return (_tuned(&"hero/shelter_speed") if calm else NUMBERS.run_speed(TUNING_DEFAULTS)) * maxf(speed_scale, 0.0)


## The Strike under the WeaponMount winds up (rules §8в.1): he stands.
func _striking() -> bool:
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
	if _dash_recharge >= NUMBERS.dash_recharge(TUNING_DEFAULTS) - 0.00001:
		_dash_recharge = 0.0
		_dash_charges += 1
		dash_charges_changed.emit(_dash_charges, _dash_max_charges)


func _can_start_dash() -> bool:
	if not _in_control() or calm or _dash_charges <= 0 or _finisher_locked():
		return false
	return _clock - _dash_pressed_at <= _tuned(&"player/dash_buffer")


## The pause after the finisher of a series (rules 2.4a): no dash. A press in it
## stays buffered and may fire as the pause ends.
func _finisher_locked() -> bool:
	return fists != null and fists.finisher_lock_left() > 0.0


func _start_dash(input_direction: Vector3) -> void:
	_dash_pressed_at = -INF  # one press fires one dash
	var duration := _tuned(&"player/dash_duration")
	if duration <= 0.0:
		return
	_dash_direction = _aim.get_aim_direction()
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
	_tell_dash()


## A dash of his, or a flight that counts as one, has begun.
func _tell_dash() -> void:
	_dash_told = true
	Events.player_dashed.emit()


## The one told of is over, however it ended: run out, cut by a flight, put elsewhere (teleport). Once a start.
func _tell_dash_end() -> void:
	if not _dash_told:
		return
	_dash_told = false
	Events.player_dash_ended.emit()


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
	_body_part.step_out(_dash_direction)
	_tell_dash_end()


## Starts a dash along `direction` (flat) now, as a press with that walk would
## (the soak bot, the dash's autotest). False when no dash can start: no charge,
## no control, calm (§8к.7), in a dash, a flight or the pause after a finisher.
func dash_toward(direction: Vector3) -> bool:
	if _dashing or _launching or _held_by != null or health.is_dead():
		return false
	if not _in_control() or calm or _dash_charges <= 0 or _finisher_locked():
		return false
	_start_dash(_flat(direction))
	return _dashing


## Everything a dash switched on is switched off here, however the dash ends.
func _finish_dash_state() -> void:
	# The body comes back to the enemies' sight on the next tick, as the i-frames
	# go: the physics has his body where the dash and its step out left him only
	# after this step, and an enemy that saw it at once saw it a tick behind, in
	# itself, and was shoved through him.
	_dash_layer_ending = _dash_layer_ending or _dashing
	_dashing = false
	_dash_time_left = 0.0
	_dash_invuln_ending = _dash_invulnerable


# --- flight ---------------------------------------------------------------------

## A flight of `distance` metres in `duration` seconds along `direction` that the
## player does not steer and nothing hurts (a module carries him, §8б, §8яб). The body passes through enemies
## and stops at `world` and at the `rail` of the shaft; after it the player stands.
## Flight.OVER_PITS (the ram: a dash along the aim, §2.13's [РЕШЕНИЕ]): it
## passes the rail as a dash - ended over a pit he falls, past it he was carried.
## Flight.AS_DASH (§8яъ): told as a dash from here to its end. A dash it cuts short has ended. Held, he does not fly.
func launch(direction: Vector3, distance: float, duration: float, flight: Flight = Flight.PLAIN) -> void:
	var along := _flat(direction)
	if health.is_dead() or _held_by != null or along.length() < 0.001 or distance <= 0.0 or duration <= 0.0:
		return
	_finish_dash_state()
	flying_as_dash = false
	_tell_dash_end()
	_dash_invuln_ending = false
	_dash_invulnerable = flight == Flight.AS_DASH
	_dash_pressed_at = -INF
	_launching = true
	_launch_direction = along.normalized()
	_launch_speed = distance / duration
	_launch_left = duration
	_launch_invulnerable = true
	_launch_invuln_ending = false
	collision_layer = 0
	collision_mask = Layers.WORLD | Layers.EDGE | (0 if flight == Flight.OVER_PITS else Layers.RAIL)
	_refresh_invulnerability()
	if flight == Flight.AS_DASH:
		flying_as_dash = true
		_tell_dash()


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


func _launch_step(delta: float) -> void:
	# The last tick is shortened, so the flight covers its distance at any physics rate.
	var step := minf(_launch_left, delta)
	velocity = _launch_direction * _launch_speed * (step / delta)
	move_and_slide()
	_launch_left = maxf(_launch_left - step, 0.0)
	if _launch_left <= 0.00001:
		var as_dash := flying_as_dash
		_finish_launch_state()
		_launch_invuln_ending = _launch_invulnerable
		_dash_invuln_ending = _dash_invulnerable
		# §8г.9: a flight that is a dash ends as one; any other steps out of a thing only (the one it began in).
		if as_dash or not _body_part.passing().is_empty():
			_body_part.step_out(_launch_direction)
		if as_dash:
			_dash_ended_at = _clock
			_tell_dash_end()


func _lunge_step(delta: float) -> void:
	# The last tick is shortened, so the lunge covers its distance at any physics rate.
	var step := minf(_lunge_left, delta)
	velocity = _lunge_velocity * (step / delta)
	_step()
	_lunge_left = maxf(_lunge_left - step, 0.0)
	if _lunge_left <= 0.00001:
		_lunge_left = 0.0
		velocity = Vector3.ZERO


func _finish_launch_state() -> void:
	if not _launching:
		return
	_launching = false
	flying_as_dash = false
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


## The armour's bar (GameHud) reads Events.armor_changed.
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


## The revive's scene began (player_revive.gd): the killing blow's i-frames dropped - no blink in it.
func _on_revive_started() -> void:
	_hurt_invuln_left = 0.0
	_refresh_invulnerability()


## Invulnerable for `seconds` at least, blinking as after a hit (a revive's end).
func invulnerable_for(seconds: float) -> void:
	_hurt_invuln_left = maxf(_hurt_invuln_left, seconds)
	_refresh_invulnerability()


func _refresh_invulnerability() -> void:
	health.invulnerable = _dash_invulnerable or _launch_invulnerable or _hurt_invuln_left > 0.0 or revive.is_playing()


## The body is never hidden: the hurt i-frames blink between the normal and a dim look.
func _update_hurt_visual() -> void:
	var material: Material = null
	if _hurt_flash_left > 0.0:
		material = _flash_material
	elif not health.is_dead() and _hurt_invuln_left > 0.0:
		if int(_hurt_invuln_left * HURT_BLINK_HZ * 2.0) % 2 == 1:
			material = _dim_material
	_body.material_override = material


## «Заслон» (rules §8б.11): `ready` - the next hit is taken whole as a
## charge of the casing is, with its i-frames, and spends it.
func set_screen(ready: bool) -> void:
	if _screen == ready:
		return
	_screen = ready
	Events.screen_changed.emit(ready)


func has_screen() -> bool:
	return _screen


## The i-frames of a dash or of a flight that counts as one are on now («Росчерк», the whistle's pass).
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
		Events.hit_blocked.emit(hit, &"screen")
		set_screen(false)
		_start_hurt_invulnerability(&"player/casing_invuln")
		return false
	# Rules §8ц.3: an armour-piercing one's blow goes through the casing.
	if _casing > 0 and not Actor.guarded_against(hit.source, &"casing"):
		Events.hit_blocked.emit(hit, &"casing")
		set_casing(_casing - 1)
		_start_hurt_invulnerability(&"player/casing_invuln")
		return false
	hit.amount *= NUMBERS.damage_taken(TUNING_DEFAULTS)
	return hit.amount > 0.0


# --- aim --------------------------------------------------------------------------

## The aim now (player_aim.gd): his control and the height of the floor his cursor's ray is cut at.
func _update_aim() -> void:
	_aim.update(_in_control(), FLOOR_Y + _tuned(&"player/aim_plane_height"))


# --- signals ----------------------------------------------------------------------

func _on_damaged(hit: HitInfo) -> void:
	_hurt_flash_left = HURT_FLASH_SEC
	_start_hurt_invulnerability()
	Events.player_hit.emit(hit)
	if hit.knockback > 0.0 and not hit.direction.is_zero_approx():
		apply_knockback(hit.direction * hit.knockback)


func _on_died(hit: HitInfo) -> void:
	control_enabled = false
	revive.stop()
	# The body stays where the blow found it - his look falls or flies back from
	# there (HeroLook); a push would slide him on and carry the flight through a wall.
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


## Flat, normalized direction from the player to the cursor. Never zero.
func get_aim_direction() -> Vector3:
	return _aim.get_aim_direction()


## Cursor position projected onto the floor (player_aim.gd). The cursor ray is cut at the height
## `player/aim_plane_height`. Before the first camera ray it is one metre ahead.
func get_aim_point() -> Vector3:
	return _aim.get_aim_point()


## Aims along `direction` (flattened, normalized), the mouse ignored till cleared (player_aim.gd); a zero
## direction clears it.
func set_aim_override(direction: Vector3) -> void:
	if _aim.set_aim_override(direction):
		_update_aim()


func clear_aim_override() -> void:
	_aim.clear_aim_override()


func has_aim_override() -> bool:
	return _aim.has_aim_override()


## §8ял.4: true when his body passes the `index`-th obstacle (player_body.gd).
static func passes(layout: RoomLayout, index: int, dashing: bool) -> bool:
	return BODY.passes(layout, index, dashing)


## The obstacles' bodies his body passes now (tests, the soak's watch).
func passing() -> Array[CollisionObject3D]:
	return _body_part.passing()


## True when his body standing at `at` would be inside a wall, a prop or an enemy (player_body.gd).
func body_blocked_at(at: Vector3) -> bool:
	return _body_part.body_blocked_at(at)


## What his body standing at `at` would be inside of; null nothing (player_body.gd).
func blocking_body(at: Vector3) -> Node:
	return _body_part.blocking_body(at)


## The bodies of the obstacles of `arena` his body passes now.
func _passable(arena: Arena, dashing: bool) -> Array[CollisionObject3D]:
	return _body_part.passable(arena, dashing)


## Rules §8г.9, §8ял.4: he stands inside an enemy or a prop (a dash ended in it, «Перемотка» back
## to where a dash had him) - he steps out of it (player_body.gd).
func step_out(along: Vector3) -> void:
	_body_part.step_out(along)


## Calm in the shelter (`calm`, §8к.7).
func is_calm() -> bool:
	return calm


func set_calm(on: bool) -> void:
	calm = on
