## The Nomenklatura man, tier 3's heavy one (§8ях.6): a chair-walker that spins up and rams, bouncing off flat faces
## up to `nomen/bounces` times, then stands open; the loader's ram on `nomen/*` keys, the brute's slam close up.
## No forks, lift or armour; a wide body the director brings by wide ways (§8яи).
class_name Nomenklatura
extends Loader

const ROLE_N := &"nomenklatura"
const TUNING_N: Dictionary[StringName, float] = {
	&"nomen/hp": 160.0,
	&"nomen/speed": 3.5,
	&"nomen/ram_from": 4.0,
	&"nomen/first": 3.0,
	## The spin-up; its aim follows the hero the loader's first 0.4 s.
	&"nomen/spin": 0.7,
	&"nomen/stub": 1.5,
	&"nomen/roll_speed": 12.0,
	&"nomen/leg_max": 12.0,
	&"nomen/leg_min": 2.5,
	&"nomen/bounce_from": 3.0,
	&"nomen/bounces": 3.0,
	&"nomen/damage": 25.0,
	&"nomen/knock": 5.0,
	&"nomen/open": 2.5,
	&"nomen/open_taken": 2.0,
	&"nomen/skid": 1.0,
	&"nomen/cooldown": 3.0,
	&"nomen/spin_reach": 1.8,
	&"nomen/spin_windup": 0.6,
	&"nomen/spin_damage": 15.0,
	&"nomen/spin_knock": 6.0,
	# Tier 3's elites: an elite's chair bounces as the chief's.
	&"nomen/elite_bounces": 5.0,
}
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS_N: Dictionary[StringName, StringName] = {
	&"nomen/hp": Knob.TIER_HP,
	&"nomen/damage": Knob.TIER_DAMAGE,
	&"nomen/spin_damage": Knob.TIER_DAMAGE,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_N: Array[StringName] = [&"nomen/damage", &"nomen/spin_damage"]
## The loader's and the brute's keys read as its own.
const NOMEN_MAP: Dictionary[StringName, StringName] = {
	&"loader/hp": &"nomen/hp",
	&"loader/speed": &"nomen/speed",
	&"loader/aim": &"nomen/spin",
	&"loader/ram_speed": &"nomen/roll_speed",
	&"loader/damage": &"nomen/damage",
	&"loader/stun": &"nomen/open",
	&"loader/stun_taken": &"nomen/open_taken",
	&"loader/skid": &"nomen/skid",
	&"loader/cooldown": &"nomen/cooldown",
	&"loader/ram_from": &"nomen/ram_from",
	&"brute/telegraph": &"nomen/spin_windup",
	&"brute/slam_radius": &"nomen/spin_reach",
	&"brute/damage": &"nomen/spin_damage",
}
## Its spin-up and its turn as it enters them; its roll is heard all its way (ROLL_LOOP), not as it starts.
const NOMEN_STATE_SOUNDS := {State.CHARGE_WINDUP: &"nomen_spin_windup", State.TELEGRAPH: &"nomen_slam_windup"}
## The loader's and the brute's blows said as its own.
const NOMEN_SOUNDS: Dictionary[StringName, StringName] = {
	&"loader_hit": &"nomen_hit",
	&"loader_crash": &"nomen_crash",
	&"loader_skid": &"nomen_skid",
	&"brute_wall_crash": &"nomen_bounce",
	&"brute_slam": &"nomen_slam",
}
const ROLL_LOOP := &"nomen_roll_loop"
## Short of the leg's end by this much counts as at its end (metres).
const LEG_EPS := 0.05
## A bounce's stub flashes this long in the roll (§8ях.6).
const STUB_FLASH := 0.2

## Bounces of this ram so far; of all its rams (tests, the record).
var bounces_done: int = 0
var bounces_total: int = 0
## Rams that ended standing open after the last bounce; that stood short (field, corner, a thing).
var rams_opened: int = 0
var rams_stood: int = 0

## The leg now: its length from where it began, its end's normal, whether it bounces there.
var _leg_from: Vector3 = Vector3.ZERO
var _leg_length: float = 0.0
var _leg_normal: Vector3 = Vector3.ZERO
var _leg_bounces: bool = false
var _leg_done: float = 0.0
## The stub past this leg's bounce (from, to), drawn in the spin and STUB_FLASH after a bounce.
var _stub: PackedVector3Array = PackedVector3Array()
var _stub_left: float = 0.0
var _stub_telegraph: Telegraph
## The hero struck in this ram (once a ram, §8ях.6); 0 none.
var _hero_struck_id: int = 0


func _init() -> void:
	super()
	role = ROLE_N
	# The loader's traits but the metal: its body is no machine.
	traits.erase(Traits.METAL)


func _ready() -> void:
	super._ready()
	_stub_telegraph = make_telegraph()
	_stub_telegraph.name = "StubTelegraph"
	_charge_cooldown_left = tune(&"nomen/first")


func deals(key: StringName) -> bool:
	return DEALT_N.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = super._tuning()
	all.merge(TUNING_N, true)
	return all


func tune(key: StringName) -> float:
	var own: StringName = NOMEN_MAP.get(key, key)
	if own == &"nomen/bounces" and is_elite:
		own = &"nomen/elite_bounces"
	return super.tune(own)


func _state_sounds() -> Dictionary:
	return NOMEN_STATE_SOUNDS


func _own_sound(id: StringName) -> StringName:
	return NOMEN_SOUNDS.get(id, super._own_sound(id))


func _zone(key: StringName) -> float:
	return tune(key) * body_size if NOMEN_MAP.has(key) else super._zone(key)


func _max_hp() -> float:
	return tune(&"nomen/hp")


## Its model is as wide as its scene (no brute/scale); an elite's grows.
func grown_scale() -> float:
	return tune(&"elite/brute_scale") if is_elite else 1.0


## §8ях.6: no armour.
func wears_armor() -> bool:
	return false


func _physics_process(delta: float) -> void:
	var step := WorldTime.delta(self, delta)
	_stub_left = maxf(_stub_left - step, 0.0)
	super._physics_process(delta)


## The turn round (the brute's slam: TELEGRAPH, not the loader's state); the rest the loader's.
func _tick(delta: float) -> void:
	if state != State.TELEGRAPH or not has_live_target():
		super._tick(delta)
		return
	_state_left -= delta
	if _state_left > TIMER_EPSILON:
		_draw_circle()
		return
	_slam()
	var look := _look()
	if look != null:
		look.strike()
	_enter(State.RECOVERY)


## Its attack: up close the chair turns round; from nomen/ram_from on a clear line
## the ram; between - it rolls nearer.
func _choose() -> bool:
	var distance := distance_to_target()
	if distance <= tune(&"nomen/spin_reach") and has_clear_line(target.global_position):
		_enter(State.TELEGRAPH)
		return true
	if distance >= tune(&"nomen/ram_from") and _charge_cooldown_left <= 0.0 and charge_line_clear(target.global_position) and not _copy_waits():
		_enter(State.CHARGE_WINDUP)
		return true
	return false


func _enter(next: State) -> void:
	var was := state
	super._enter(next)
	Events.sfx_loop.emit(ROLL_LOOP, self, next == State.CHARGE)
	var look := _look()
	match next:
		State.CHARGE_WINDUP:
			if look != null:
				look.windup(tune(&"nomen/spin"))
		State.TELEGRAPH:
			if look != null:
				look.windup(tune(&"nomen/spin_windup"))
		State.CHARGE:
			bounces_done = 0
			_hero_struck_id = 0
			_new_leg(Flat.of(global_position), _charge_direction)
			if look is NomenklaturaLook:
				(look as NomenklaturaLook).ram()
	if was == State.CHARGE and next != State.CHARGE:
		_stub_telegraph.clear()
		if look != null:
			look.strike()
	elif was == State.CHARGE_WINDUP and next != State.CHARGE:
		_stub_telegraph.clear()


## The aim turned at the hero again: the first leg and its stub.
func _aim() -> void:
	super._aim()
	var leg := leg_from(_charge_from, _charge_direction)
	_charge_reach = leg.length
	_stub = _stub_after(_charge_from, _charge_direction, leg)


## The windup: the first leg (its timer growing over it) and the stub; the roll:
## the rest of the leg, the stub STUB_FLASH after each bounce.
func _draw_charge() -> void:
	var width := _charge_half_width() * 2.0
	if state == State.CHARGE:
		var here := Flat.of(global_position)
		telegraph.show_path(here, _leg_from + _charge_direction * _leg_length, here, width)
		if _stub_left > 0.0 and _stub.size() == 2:
			_stub_telegraph.show_path(_stub[0], _stub[1], _stub[1], width)
		else:
			_stub_telegraph.clear()
		return
	var to := _charge_from + _charge_direction * maxf(_charge_reach, 0.05)
	var done := 1.0 if _state_total <= 0.0 else clampf(1.0 - _state_left / _state_total, 0.0, 1.0)
	telegraph.show_path(_charge_from, to, _charge_from + _charge_direction * maxf(_charge_reach * done, 0.05), width)
	if _stub.size() == 2:
		_stub_telegraph.show_path(_stub[0], _stub[1], _stub[1], width)
	else:
		_stub_telegraph.clear()


## One tick of the roll: a hazard takes it; the hero on the way is struck (never
## an enemy, rules §7.4); at the leg's end (or a wall met sooner) it bounces or stands.
func _ram(delta: float) -> void:
	var here := Flat.of(global_position)
	var moved := here.distance_to(_charge_last_at)
	_charge_travelled += moved
	_leg_done += moved
	_charge_last_at = here
	if _hazard_met():
		return
	Breakables.charge_through(self, here, body_radius + CHARGE_REACH)
	if _strike_hero():
		rams_hit += 1
		_struck_hero()
	_strike_around()
	var met := _wall_met()
	if met.is_finite() or _leg_done >= _leg_length - LEG_EPS:
		_leg_end(here)
		return
	if _stalled(moved, delta):
		_stand(here)
		return
	face(_charge_direction)
	move_velocity = _charge_direction * tune(&"nomen/roll_speed")
	_draw_charge()


## The leg's end at `here`: off a bounce face - the angle out the angle in, the
## third bounce stands it open; anything else stands it.
func _leg_end(here: Vector3) -> void:
	if not _leg_bounces:
		_stand(here)
		return
	bounces_done += 1
	bounces_total += 1
	Events.camera_shake_requested.emit(SKID_SHAKE)
	DustCloud.puff(here, get_parent())
	if bounces_done >= roundi(tune(&"nomen/bounces")):
		rams_opened += 1
		Events.sfx.emit(_own_sound(&"loader_crash"), here)
		stop()
		_enter(State.IDLE)
		_stun_open()
		return
	Events.sfx.emit(_own_sound(&"brute_wall_crash"), here)
	_bounced()
	var out := reflect(_charge_direction, _leg_normal)
	_new_leg(here, out)
	if _leg_length < tune(&"nomen/leg_min"):
		# A corner: the next leg too short to roll.
		_stand(here)
		return
	_stub_left = STUB_FLASH
	_charge_direction = out
	# Its own may be struck again on a new leg; the hero once a ram (_hero_struck_id).
	_charge_struck.clear()
	if _hero_struck_id != 0:
		_charge_struck[_hero_struck_id] = true
	face(out)
	move_velocity = out * tune(&"nomen/roll_speed")
	_draw_charge()


func _strike_hero() -> bool:
	for found in player_hurtboxes_near(Flat.of(global_position), _charge_half_width()):
		var id := found.get_instance_id()
		if _charge_struck.has(id) or _hero_struck_id == id:
			continue
		_charge_struck[id] = true
		_hero_struck_id = id
		found.take_hit(_ram_hit(found.global_position))
		Events.sfx.emit(_own_sound(&"loader_hit"), found.global_position)
		Events.camera_shake_requested.emit(CHARGE_SHAKE)
		return true
	return false


## §8ях.7: a copy's chair spins not while another chair rolls - one pinball's way in the room at once.
func _copy_waits() -> bool:
	if copy_share <= 0.0:
		return false
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Nomenklatura
		if other != null and other != self and other.state == State.CHARGE:
			return true
	return false


## Hooks for the chief: a bounce rolled on, the hero struck.
func _bounced() -> void:
	pass


func _struck_hero() -> void:
	pass


## Stood short (the open floor, a thing that bounces nothing, a corner, held):
## the loader's skid, nomen/skid, ×1.
func _stand(here: Vector3) -> void:
	rams_stood += 1
	DustCloud.puff(here, get_parent())
	_skid()


func _new_leg(from: Vector3, direction: Vector3) -> void:
	var leg := leg_from(from, direction)
	_leg_from = from
	_leg_length = leg.length
	_leg_normal = leg.normal
	_leg_bounces = leg.bounces
	_leg_done = 0.0
	_charge_reach = leg.length
	_stub = _stub_after(from, direction, leg)


## The stub past `leg`'s bounce: nomen/stub along the way out (none when it does not bounce).
func _stub_after(from: Vector3, direction: Vector3, leg: Dictionary) -> PackedVector3Array:
	if not leg.bounces:
		return PackedVector3Array()
	var at: Vector3 = from + direction * float(leg.length)
	var out := reflect(direction, leg.normal)
	var length := minf(tune(&"nomen/stub"), float(leg_from(at, out).length))
	return PackedVector3Array([at, at + out * maxf(length, 0.05)])


## The leg of its body from `from` along `direction`: {length, normal, bounces}.
## Nothing within nomen/leg_max - the whole of it, no bounce. A box face that
## bears (a wall, a long thing: from nomen/bounce_from along the face) bounces.
func leg_from(from: Vector3, direction: Vector3) -> Dictionary:
	var limit := tune(&"nomen/leg_max")
	var out := {"length": limit, "normal": Vector3.ZERO, "bounces": false}
	if not is_inside_tree() or direction.length_squared() < 0.0001:
		return out
	var shape := SphereShape3D.new()
	shape.radius = body_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(from.x, body_radius + CHARGE_FLOOR_GAP, from.z))
	query.motion = direction * limit
	query.collision_mask = Layers.WORLD | Layers.RAIL
	query.exclude = Breakables.bodies(self)
	var space := get_world_3d().direct_space_state
	var share := space.cast_motion(query)
	if share.is_empty() or share[1] >= 1.0:
		return out
	out.length = maxf(limit * share[0], 0.0)
	query.transform.origin += direction * limit * share[1]
	query.motion = Vector3.ZERO
	var info := space.get_rest_info(query)
	var normal := Flat.of(info.get("normal", Vector3.ZERO))
	out.normal = normal.normalized() if normal.length_squared() > 0.0001 else -direction
	var body := instance_from_id(int(info.get("collider_id", 0))) as CollisionObject3D if info.has("collider_id") else null
	out.bounces = body != null and body.collision_layer & Layers.WORLD != 0 and _face_length(body, out.normal) >= tune(&"nomen/bounce_from")
	return out


## The flat face of `body` facing `normal`: how long it runs along the floor
## (its box's side across the normal); 0 for a body of no box.
static func _face_length(body: CollisionObject3D, normal: Vector3) -> float:
	for child in body.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node == null or shape_node.shape is not BoxShape3D:
			continue
		var size := (shape_node.shape as BoxShape3D).size
		var basis := shape_node.global_transform.basis
		var across := normal.cross(Vector3.UP).normalized()
		# The box's flat sides in the world, and how far each runs across the normal.
		var x := basis.x * size.x
		var z := basis.z * size.z
		return absf(x.dot(across)) + absf(z.dot(across))
	return 0.0


## The way out of a bounce: the angle out the angle in (flat).
static func reflect(direction: Vector3, normal: Vector3) -> Vector3:
	var n := Flat.of(normal).normalized()
	if n.length_squared() < 0.0001:
		return -direction
	return Flat.of(direction - 2.0 * direction.dot(n) * n).normalized()


## The ram's push: thrown nomen/knock on his friction.
func knock_speed() -> float:
	var friction := Tuning.f(&"player/friction", HERO_FRICTION)
	return sqrt(2.0 * maxf(friction, 0.0) * maxf(tune(&"nomen/knock"), 0.0))


## Its body's breadth on the floor (no forks).
func _charge_half_width() -> float:
	return body_radius + CHARGE_REACH


func _fork_hurtboxes() -> Array[Hurtbox]:
	return player_hurtboxes_near(Flat.of(global_position), _charge_half_width())


## The chair turned round: the brute's slam's blow, thrown nomen/spin_knock.
func _slam_hit(at: Vector3) -> HitInfo:
	var hit := super._slam_hit(at)
	var friction := Tuning.f(&"player/friction", HERO_FRICTION)
	hit.knockback = sqrt(2.0 * maxf(friction, 0.0) * maxf(tune(&"nomen/spin_knock"), 0.0))
	return hit


func _look() -> Tier3Look:
	return visual.get_node_or_null(^"Look") as Tier3Look if visual != null else null

