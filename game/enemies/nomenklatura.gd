## Rules §8ях.6 (task 71, S5; the author's `tasks/tier3.md`): the Nomenklatura
## man (Номенклатурщик), tier 3's heavy one - «крупный начальник в кресле-шагоходе:
## раскручивается и катится тараном, отскакивая от стен, как шар в пинболе, до
## трёх раз подряд; после третьего отскока кресло встаёт - он открыт». The loader's
## ram on its own numbers (`nomen/*`), with bounces:
## - the spin `nomen/spin` 0.7 s (79.2): the strip of the first leg to the wall and a stub
##   of the second (`nomen/stub` 1.5 m past the bounce) on the floor; the aim
##   follows the hero the loader's first 0.4 s, then stands;
## - the roll `nomen/roll_speed` along straight legs no longer than `nomen/leg_max`:
##   off a flat face of a wall or a long thing (a box face from `nomen/bounce_from`
##   3 m) it bounces - the angle out the angle in - `nomen/bounces` 3 times; after
##   the third the chair stands: open `nomen/open` 2.5 s, every hit on it
##   ×`nomen/open_taken` 2 (the loader's stun);
## - a leg run out on the open floor, a short thing (a column, a desk), the next
##   leg shorter than `nomen/leg_min` 2.5 m (a corner) or held still - it stands
##   `nomen/skid` 1 s, ×1 (the loader's skid);
## - the hero on its way: `nomen/damage` 25, thrown `nomen/knock` 5 m aside, once a
##   ram - it rolls on (§8ях.6); its own on the way knocked down as by the brute's
##   charge; a hazard takes it as the loader's.
## Close up (nearer than `nomen/spin_reach` 1.8 m) the chair turns round: the
## brute's slam on `nomen/spin_*` (0.6 s, 15, thrown 6 m). It rams from
## `nomen/ram_from` 4 m on a clear line, first `nomen/first` 3 s after it came,
## then no sooner than `nomen/cooldown` 3 s. No forks, no lift, no armour. A wide
## body (body_radius 0.8): the director brings it by wide ways (§8яи).
##
## Knobs by the rules' names (§8ях.6); numbers the plan of task 71 (S5) where it
## has them, else §8ях.6.
class_name Nomenklatura
extends Loader

const ROLE_N := &"nomenklatura"
const TUNING_N: Dictionary[StringName, float] = {
	&"nomen/hp": 160.0,
	&"nomen/speed": 3.5,
	&"nomen/ram_from": 4.0,
	&"nomen/first": 3.0,
	## Task 79.2 (the author: «их разбег слишком долго» on tiers 1-3): 0.7 s (was
	## 1.0), its aim the loader's first 0.4 s.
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
	# Task 71, the lead (tier 3's elites): an elite's chair bounces as the chief's.
	&"nomen/elite_bounces": 5.0,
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
	role = ROLE_N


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


func _zone(key: StringName) -> float:
	return tune(key) * body_size if NOMEN_MAP.has(key) else super._zone(key)


func _max_hp() -> float:
	return tune(&"nomen/hp")


## Its model is as wide as its scene (no brute/scale); an elite's grows.
func _grown_scale() -> float:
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
	if look != null and look.has_method(&"strike"):
		look.call(&"strike")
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
	var look := _look()
	match next:
		State.CHARGE_WINDUP:
			if look != null and look.has_method(&"windup"):
				look.call(&"windup", tune(&"nomen/spin"))
		State.TELEGRAPH:
			if look != null and look.has_method(&"windup"):
				look.call(&"windup", tune(&"nomen/spin_windup"))
		State.CHARGE:
			bounces_done = 0
			_hero_struck_id = 0
			_new_leg(Flat.of(global_position), _charge_direction)
			if look != null and look.has_method(&"ram"):
				look.call(&"ram")
	if was == State.CHARGE and next != State.CHARGE:
		_stub_telegraph.clear()
		if look != null and look.has_method(&"strike"):
			look.call(&"strike")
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
		Events.sfx.emit(&"loader_crash", here)
		stop()
		_enter(State.IDLE)
		_stun_open()
		return
	Events.sfx.emit(&"brute_wall_crash", here)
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
		Events.sfx.emit(&"loader_hit", found.global_position)
		Events.camera_shake_requested.emit(CHARGE_SHAKE)
		return true
	return false


## §8ях.7 (the lead): a copy's chair spins not while another chair rolls - one
## pinball's way in the room at once.
func _copy_waits() -> bool:
	if not has_meta(COPY_META):
		return false
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Nomenklatura
		if other != null and other != self and other.state == State.CHARGE:
			return true
	return false


## Hooks for the chief (S8): a bounce rolled on, the hero struck.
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


func _look() -> Node:
	return visual.get_node_or_null(^"Look") if visual != null else null

