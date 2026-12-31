## The loader (погрузчик, §8яв.1, D-075): tier 2's heavy one in the brute's place, its attack by distance
## (§8як.15): far - the ram (the brute's charge: a red strip that tracks, then stands; dodged into a wall it is
## stunned and open, on open floor a skid), middle - the forks' thrust, near - the lift and a toss behind it.
class_name Loader
extends Brute
# The ram: the strip follows the hero for loader/aim_track of loader/aim, then stands (a step aside gets away). The
# hero run into is struck and thrown aside along the ram (his dash cancels the throw). A wall, column, machine or
# pit edge head on (§8яв.3а) stuns it for loader/stun, hits ×loader/stun_taken after its armour; its run out on open
# floor - a skid, stunned loader/skid, no ×. Its own kind on the strip pass untouched (§7.4). A hazard on its line
# (EnvTarget) takes it as a knocked enemy and ends the ram as a wall. The brute's front armour (BruteArmor), never
# grabbed, a thrown body stops at it. The brute's piston and grab read its keys (KEY_MAP); no attack tokens. The
# ram's blow is its body plus its forks' box ahead. Without its model (LoaderLook) - the brute's, grey, primitives.

const ROLE := &"loader"
## Its aim and its ram as it enters them.
const STATE_SOUNDS_OWN := {State.CHARGE_WINDUP: &"loader_aim", State.CHARGE: &"loader_ram"}
const TUNING_OWN: Dictionary[StringName, float] = {
	&"loader/hp": 120.0,
	&"loader/speed": 6.0,
	## The aim, following him its first loader/aim_track, still the rest.
	&"loader/aim": 0.7,
	&"loader/aim_track": 0.4,
	&"loader/ram_length": 10.0,
	&"loader/ram_speed": 14.0,
	&"loader/ram_max": 11.0,
	&"loader/damage": 30.0,
	&"loader/knock_m": 6.0,
	&"loader/recover": 0.8,
	&"loader/stun": 2.0,
	&"loader/stun_taken": 2.0,
	&"loader/skid": 1.0,
	&"loader/cooldown": 2.5,
	# Rules §8як.15: the choice by distance, the thrust, the lift, the rest.
	&"loader/ram_from": 6.0,
	&"loader/thrust_from": 2.5,
	&"loader/thrust_width": 1.2,
	&"loader/thrust_length": 6.0,
	## No shorter than the Kadrovik's stamp's red.
	&"loader/thrust_windup": 0.6,
	&"loader/thrust_damage": 20.0,
	&"loader/thrust_knockback": 10.0,
	&"loader/thrust_recovery": 0.8,
	&"loader/lift_length": 2.5,
	&"loader/lift_width": 1.6,
	&"loader/lift_windup": 0.7,
	&"loader/lift_hold": 0.5,
	&"loader/lift_toss": 5.0,
	&"loader/lift_damage": 20.0,
	&"loader/lift_stun": 0.4,
	&"loader/lift_recovery": 1.2,
	&"loader/rest": 1.5,
	# The ram's forks (its scene's metres, times its body's scale).
	&"loader/fork_reach": 1.2,
	&"loader/fork_half_width": 1.08,
}
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS_OWN: Dictionary[StringName, StringName] = {
	&"loader/hp": Knob.TIER_HP,
	&"loader/damage": Knob.TIER_DAMAGE,
	&"loader/lift_damage": Knob.TIER_DAMAGE,
	&"loader/thrust_damage": Knob.TIER_DAMAGE,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"loader/damage", &"loader/lift_damage", &"loader/thrust_damage"]
## Rules §8як.15: the brute's piston and grab on the loader's keys (drawn at
## these sizes, no growth: KEY_MAP's keys are no zones).
const KEY_MAP: Dictionary[StringName, StringName] = {
	&"brute/piston_windup": &"loader/thrust_windup",
	&"brute/piston_length": &"loader/thrust_length",
	&"brute/piston_width": &"loader/thrust_width",
	&"brute/piston_damage": &"loader/thrust_damage",
	&"brute/piston_knockback": &"loader/thrust_knockback",
	&"brute/piston_stuck": &"loader/thrust_recovery",
	&"brute/grab_windup": &"loader/lift_windup",
	&"brute/grab_hold": &"loader/lift_hold",
}
## The ram's body margin round its radius.
const FORK_BODY_MARGIN := 0.1
## The ram's dust under it, a puff every this many seconds.
const DUST_EVERY := 0.12
## The lift: the hero's highest over it (metres); its throw's tag the brute's
## grab's (HitInfo.TAG_GRAB).
const TOSS_HIGH := 2.6
## The tag of its ram (the run log: loader_ram).
const RAM_TAG := &"ram"
## The hero's slide when nobody reads his friction (player/friction).
const HERO_FRICTION := 60.0
## Its tint and its parts (no signal colour: grey, dark steel).
const TINT := Color(0.46, 0.48, 0.52, 0.6)
const STEEL := Color(0.3, 0.31, 0.34)
const BATTERY := Color(0.22, 0.23, 0.25)
const SKID_SHAKE := 0.25

## Seconds of the windup gone (the strip follows the hero before loader/aim_track).
var _aimed: float = 0.0
## Seconds left of the stun after a dodged ram (hits do ×loader/stun_taken).
var _crash_left: float = 0.0
## Seconds before its next attack (loader/rest after one).
var _rest_left: float = 0.0
var _dust_left: float = 0.0
## The lift's start (flat) and its way (the throw lands behind).
var _lift_from: Vector3 = Vector3.ZERO
## Where this lift's hero lands (_toss_point), on the room's open floor; INF till asked.
var _toss_at: Vector3 = Vector3.INF
var _was: State = State.IDLE
## Thrusts struck, lifts thrown (tests, the record).
var thrusts: int = 0
var lifts: int = 0
var rams_hit: int = 0
var rams_crashed: int = 0
var rams_skidded: int = 0
var hazards_met: int = 0


func _init() -> void:
	super()
	role = ROLE
	step_sound = &""
	# Its traits (Traits) over the brute's: its body rings as metal.
	traits.append(Traits.METAL)


func _ready() -> void:
	super._ready()
	# After the armour (Brute._ready): its cut first, then ×2 on what passes.
	add_guard(guard_hit)
	_dress()


## The brute's blow of its body beside its forks (Brute._strike_around) strikes as a plain loader's.
func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or (key != &"brute/charge_damage" and super.deals(key))


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Brute.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


func tune(key: StringName) -> float:
	return super.tune(KEY_MAP.get(key, key))


func _zone(key: StringName) -> float:
	return tune(key) if KEY_MAP.has(key) else super._zone(key)


func _max_hp() -> float:
	return tune(&"loader/hp")


## True while a dodged ram's stun lasts: every hit on it ×loader/stun_taken.
func is_open() -> bool:
	return _crash_left > 0.0 and is_stunned()


## Seconds of the windup gone; how long the strip still follows him.
func aimed() -> float:
	return _aimed if state == State.CHARGE_WINDUP else 0.0


## Its guard (Enemy.add_guard): ×loader/stun_taken while open.
func guard_hit(hit: HitInfo) -> bool:
	if is_open():
		hit.land_open(tune(&"loader/stun_taken"))
	return true


## A thrown body stops at it; in its ram the hazards take it (EnvTarget.accepts).
func stops_thrown() -> bool:
	return state != State.CHARGE


## Its own sounds of its states (Brute's are the brute's).
func _state_sounds() -> Dictionary:
	return STATE_SOUNDS_OWN


## Its lift is no grab of the brute's hands.
func _own_sound(id: StringName) -> StringName:
	return &"loader_lift" if id == &"brute_grab" else id


## Its charge's windup begins the ram (the rest as the brute's).
func attack_tried() -> String:
	return "ram" if state == State.CHARGE_WINDUP else super()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _crash_left > 0.0:
		_crash_left = maxf(_crash_left - delta, 0.0) if is_stunned() else 0.0
	_rest_left = maxf(_rest_left - delta, 0.0)
	super._physics_process(delta)


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.IDLE:
			_enter(State.IDLE)
		return
	match state:
		State.IDLE:
			_enter(State.CHASE)
		State.CHASE:
			if _rest_left <= 0.0 and _choose():
				return
			walk_to(target.global_position, tune(&"loader/speed") * pace(), delta)
			if move_velocity.length_squared() > 0.0001:
				face(move_velocity)
		State.CHARGE_WINDUP:
			_state_left -= delta
			_aimed += delta
			if _aimed < tune(&"loader/aim_track"):
				_aim()
			if _state_left <= TIMER_EPSILON:
				_enter(State.CHARGE)
			else:
				_draw_charge()
		State.CHARGE:
			_ram(delta)
		State.PISTON, State.JAMMED, State.GRAB_WINDUP, State.GRAB_HOLD, State.RECOVERY:
			# The brute's thrust (its piston) and lift (its grab) on these keys.
			super._tick(delta)
		_:
			_enter(State.CHASE)


## Rules §8як.15: its attack by the distance to the hero - the ram further than
## loader/ram_from (a clear line, its cooldown over), the thrust from
## loader/thrust_from (a clear line), the lift nearer (him in its rectangle, not
## dashing). True when one began.
func _choose() -> bool:
	var distance := distance_to_target()
	var hero := target as Player
	if distance > tune(&"loader/ram_from"):
		if distance <= tune(&"loader/ram_max") and _charge_cooldown_left <= 0.0 and charge_line_clear(target.global_position):
			_enter(State.CHARGE_WINDUP)
			return true
		return false
	if not has_clear_line(target.global_position):
		return false
	if distance >= tune(&"loader/thrust_from"):
		_enter(State.PISTON)
		return true
	if hero != null and (hero.is_dashing() or hero.is_seized()):
		return false
	_enter(State.GRAB_WINDUP)
	return true


func _enter(next: State) -> void:
	var was := state
	_was = was
	super._enter(next)
	if next == State.CHASE and was != State.IDLE and was != State.CHASE:
		_rest_left = tune(&"loader/rest")
	match next:
		State.CHARGE_WINDUP:
			_aimed = 0.0
			_state_total = tune(&"loader/aim")
			_state_left = _state_total
			_aim()
			_draw_charge()
		State.CHARGE:
			move_velocity = _charge_direction * tune(&"loader/ram_speed")
		State.RECOVERY:
			if was == State.GRAB_HOLD:
				# §8як.15: its back to the hero it threw, a window for blows.
				_state_left = tune(&"loader/lift_recovery") * rest_scale()
			elif was == State.GRAB_WINDUP:
				# The forks closed on air.
				_state_left = tune(&"loader/thrust_recovery") * rest_scale()
			else:
				_state_left = tune(&"loader/recover") * rest_scale()
				_charge_cooldown_left = tune(&"loader/cooldown")
		State.GRAB_WINDUP:
			_lift_from = Flat.of(global_position)
			_toss_at = Vector3.INF
		State.JAMMED:
			thrusts += 1


## The strip turned at the hero again from where it stands.
func _aim() -> void:
	_charge_direction = direction_to_target()
	face(_charge_direction)
	_charge_from = Flat.of(global_position)
	_charge_reach = _free_run(_charge_from, _charge_direction, tune(&"loader/ram_length"))


## One tick of the ram: a hazard met takes it, a wall head on stuns it, the hero
## in reach is struck (the ram over), its whole length run - a skid, stunned.
func _ram(delta: float) -> void:
	var here := Flat.of(global_position)
	var moved := here.distance_to(_charge_last_at)
	_charge_travelled += moved
	_charge_last_at = here
	if _hazard_met():
		return
	Breakables.charge_through(self, here, body_radius + CHARGE_REACH)
	var wall := _wall_met()
	if not wall.is_finite() and _stalled(moved, delta):
		wall = global_position  # Held still, none head on (Brute.STALL_SEC): a crash.
	if wall.is_finite():
		rams_crashed += 1
		_crash(wall)
		return
	if _strike_hero():
		rams_hit += 1
		_enter(State.RECOVERY)
		return
	# The brute's own strike of its body on the run (the hero the fork missed).
	_strike_around()
	var left := tune(&"loader/ram_length") - _charge_travelled
	if left <= 0.0001:
		rams_skidded += 1
		_skid()
		return
	face(_charge_direction)
	# No run keeps up with the ram: the body slides, dust under it.
	_dust_left -= delta
	if _dust_left <= 0.0:
		_dust_left = DUST_EVERY
		DustCloud.puff(global_position, get_parent())
	var speed := tune(&"loader/ram_speed")
	move_velocity = _charge_direction * minf(speed, left / delta if delta > 0.0 else speed)
	_draw_charge()


## The hero within reach of its body or its forks, once a ram: loader/damage and
## thrown loader/knock_m along the ram and aside; true when he was struck.
func _strike_hero() -> bool:
	for found in _fork_hurtboxes():
		var id := found.get_instance_id()
		if _charge_struck.has(id):
			continue
		_charge_struck[id] = true
		found.take_hit(_ram_hit(found.global_position))
		Events.sfx.emit(_own_sound(&"loader_hit"), found.global_position)
		Events.camera_shake_requested.emit(CHARGE_SHAKE)
		return true
	return false


## The ram's blow on the hero at `at`: thrown aside off its line and on along
## it, as fast as his friction stops in loader/knock_m.
func _ram_hit(at: Vector3) -> HitInfo:
	var right := _charge_direction.cross(Vector3.UP)
	var side := (Flat.of(at) - Flat.of(global_position)).dot(right)
	var sign := 1.0 if side > 0.05 else (-1.0 if side < -0.05 else (1.0 if appearance % 2 == 0 else -1.0))
	var direction := (_charge_direction + right * sign).normalized()
	return HitInfo.make(tune(&"loader/damage"), HitInfo.KIND_AREA, self, direction, knock_speed(), RAM_TAG)


## The push that slides the hero loader/knock_m on his friction (v² = 2·a·d).
func knock_speed() -> float:
	var friction := Tuning.f(&"player/friction", HERO_FRICTION)
	return sqrt(2.0 * maxf(friction, 0.0) * maxf(tune(&"loader/knock_m"), 0.0))


## The ram's blow: its body (body_radius + FORK_BODY_MARGIN) and its forks' box ahead to their tips
## (loader/fork_reach, loader/fork_half_width times its body's scale), not round its back as the brute's charge.
func _fork_hurtboxes() -> Array[Hurtbox]:
	var here := Flat.of(global_position)
	var out := player_hurtboxes_near(here, body_radius + FORK_BODY_MARGIN)
	var reach := tune(&"loader/fork_reach") * body_size
	var box := BoxShape3D.new()
	box.size = Vector3(_charge_half_width() * 2.0, 2.0, reach)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	var ahead := _charge_direction if _charge_direction.length_squared() > 0.0001 else facing
	query.transform = Transform3D(Basis.looking_at(ahead, Vector3.UP), Vector3(here.x, EYE_HEIGHT, here.z) + ahead * reach * 0.5)
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_ATTACK_TARGETS):
		var found := result.get("collider") as Hurtbox
		if found != null and not out.has(found):
			out.append(found)
	return out


## The ram's strip as wide as its forks' box.
func _charge_half_width() -> float:
	return tune(&"loader/fork_half_width") * body_size


## Rules §8як.15: the lift's rectangle before it (loader/lift_length x
## loader/lift_width, no growth), for its telegraph.
func grab_outline() -> PackedVector3Array:
	var from := Flat.of(global_position)
	var side := _grab_direction.cross(Vector3.UP) * tune(&"loader/lift_width") * 0.5
	var to := from + _grab_direction * tune(&"loader/lift_length")
	return PackedVector3Array([from - side, from + side, to + side, to - side])


## True when `point` is in the lift's rectangle along `along`.
func in_grab_reach(point: Vector3, along: Vector3) -> bool:
	var offset := Flat.of(point) - Flat.of(global_position)
	var ahead := Vector3(along.x, 0.0, along.z).normalized()
	if ahead.length_squared() < 0.0001:
		return false
	var distance := offset.dot(ahead)
	var across := absf(offset.dot(ahead.cross(Vector3.UP)))
	return distance >= -body_radius and distance <= tune(&"loader/lift_length") and across <= tune(&"loader/lift_width") * 0.5


## The hero on its forks: up over it, from before it to behind it, through the
## hold (loader/lift_hold) - landing loader/lift_toss behind where it lifted.
func _carry() -> void:
	if _held == null or not is_instance_valid(_held):
		return
	var done := clampf(1.0 - _state_left / maxf(_state_total, 0.001), 0.0, 1.0)
	var start := _lift_from + _grab_direction * (body_radius + 0.6)
	var land := _toss_point()
	var at := start.lerp(land, done)
	_held.carry_to(Vector3(at.x, sin(PI * done) * TOSS_HIGH * body_size, at.z))


## Where the thrown hero lands: loader/lift_toss behind it, on the room's open floor - a lift with its back to a
## wall would carry him beyond it, out of the room if the hold broke on the way. The carry runs to it as well.
func _toss_point() -> Vector3:
	if not _toss_at.is_finite():
		_toss_at = _lift_from - _grab_direction * tune(&"loader/lift_toss")
		if nav != null:
			var open := nav.nearest_open(Vector2(_toss_at.x, _toss_at.z))
			_toss_at = Vector3(open.x, 0.0, open.y)
	return _toss_at


## Rules §8як.15: thrown behind it - loader/lift_damage, loader/lift_stun without
## control; it stands with its back to him (RECOVERY, loader/lift_recovery).
func _throw_down() -> void:
	var hero := _release_hold()
	if hero == null or not is_instance_valid(hero):
		return
	Events.sfx.emit(_own_sound(&"loader_drop"), hero.global_position)
	var at := Flat.of(_toss_point())
	hero.release_seized(at)
	hero.hurtbox.take_hit(HitInfo.make(tune(&"loader/lift_damage"), HitInfo.KIND_AREA, self, -_grab_direction, 0.0, HitInfo.TAG_GRAB))
	hero.stun(tune(&"loader/lift_stun"))
	lifts += 1
	DustCloud.puff(at, get_parent())
	Events.camera_shake_requested.emit(GRAB_SHAKE)



## Its own run into: the brute's charge's blow (§8яв.3а), its ram's tag.
func _charge_hit(at: Vector3) -> HitInfo:
	var hit := super._charge_hit(at)
	hit.tag = RAM_TAG
	return hit


## A hazard in reach takes it (as a knocked enemy) - a panel, a pipe, a barrel;
## a press warning with it on the plate holds it for the blow. The ram ends
## there, stunned as against a wall. True when one did.
func _hazard_met() -> bool:
	# As far as the ram sets them off (Breakables.charge_through): met before that.
	var here := Flat.of(global_position)
	var reach := body_radius + CHARGE_REACH + EnvTarget.REACH
	for target in EnvTargets.targets(get_tree().root):
		if target.kind == RoomLayout.HAZARD_HATCH or target.kind == RoomLayout.HAZARD_EDGE:
			continue
		if not target.is_ready() or Flat.of(target.global_position).distance_to(here) > reach:
			continue
		if target.take(self, HitInfo.KIND_AREA, null):
			hazards_met += 1
			if not health.is_dead():
				_crash(global_position)
			return true
	for node in get_tree().get_nodes_in_group(MachinePress.GROUP):
		var press := node as MachinePress
		if press != null and press.is_warning() and press.covers(global_position):
			hazards_met += 1
			_crash(global_position)
			# Stunned on the plate till its blow at least.
			stun(press.time_to_blow() + 0.1)
			return true
	return false


## Into a wall head on: the brute's crash, stunned loader/stun, open to ×2.
func _crash(at: Vector3) -> void:
	Events.sfx.emit(_own_sound(&"loader_crash"), at)
	stop()
	_enter(State.IDLE)
	DustCloud.puff(at, get_parent())
	Events.camera_shake_requested.emit(CHARGE_SHAKE)
	_stun_open()


## Its ram run out on the open floor (§8яв.3а): a skid and dust, stunned loader/skid, its back open - no ×2.
func _skid() -> void:
	Events.sfx.emit(_own_sound(&"loader_skid"), global_position)
	stop()
	_enter(State.IDLE)
	DustCloud.puff(global_position, get_parent())
	Events.camera_shake_requested.emit(SKID_SHAKE)
	stun(tune(&"loader/skid"))
	_charge_cooldown_left = tune(&"loader/cooldown")


func _stun_open() -> void:
	var seconds := tune(&"loader/stun")
	stun(seconds)
	_crash_left = seconds
	_charge_cooldown_left = tune(&"loader/cooldown")


## Without its model only: the grey tint over the brute's model, the forks from
## its hands, the battery on its back - primitives (its model has its own).
func _dress() -> void:
	if visual == null:
		return
	var look := visual.get_node_or_null(^"Look") as CharacterVisual
	if look != null and look.has_model():
		return
	var tint := StandardMaterial3D.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color = TINT
	for node in visual.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).material_overlay = tint
	# The model faces -Z (Enemy.face): the forks reach forward, the battery behind.
	for x: float in [-0.38, 0.38]:
		visual.add_child(_part("Fork", Vector3(0.12, 0.08, 1.3), Vector3(x, 0.55, -0.85), STEEL))
		visual.add_child(_part("ForkPost", Vector3(0.12, 0.7, 0.12), Vector3(x, 0.85, -0.25), STEEL))
	visual.add_child(_part("Battery", Vector3(0.95, 0.65, 0.42), Vector3(0.0, 1.95, 0.55), BATTERY))


static func _part(part_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box.material = material
	part.mesh = box
	part.position = at
	return part
