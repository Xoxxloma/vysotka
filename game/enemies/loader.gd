## Rules §8яв.1 (the author's task 24, D-075): the loader (погрузчик) - tier 2's
## heavy one, in the brute's place. Its only blow is the ram: the brute's
## charge (D-040) on its own numbers. The aim `loader/aim` 1 s - a red strip on
## the floor towards the hero that follows him the first `loader/aim_track`
## 0.7 s and stands still after (a step aside gets away); then the ram along it,
## `loader/ram_length` 10 m at `loader/ram_speed`. The hero run into: `loader/damage`
## 30 and thrown `loader/knock_m` 6 m aside along the ram, the ram over there
## (`loader/recover` 0.8 s, unstunned); a dash of his cancels the throw (the
## dash's own speed, Player). Dodged (§8яв.3а, the critic): into a wall, a column,
## a machine or the edge of a pit head on (RoomLayout's walls and rails: it stops
## at the edge, a strong blow sends it in) - dust, a shake, stunned `loader/stun`
## 2 s and every hit on it ×`loader/stun_taken` 2 (after its armour) while that
## lasts; its 10 m run out on the open floor - a skid, stunned `loader/skid` 1 s,
## its back open, no ×2. Its own on the strip are knocked down as by the brute's
## charge (brute/charge_damage 20, down brute/charge_knockdown 1 s; enemy/friendly_fire).
## A hazard on its line - a panel, a pipe, a barrel (EnvTarget) - takes it as a
## knocked enemy (its harm, a panel's death), a press warning on its plate holds
## it there for the blow; the ram ends on it as on a wall, stunned. It rams
## from `loader/ram_min` 3 m to `loader/ram_max` 11 m along a clear line, no
## sooner than `loader/cooldown` 2.5 s after the last ram ended; nearer it
## backs off to make room (no blow up close). The brute's front armour
## (BruteArmor, the drum's loop: a drum's shot breaks it), never grabbed, a
## thrown body stops at it. Health `loader/hp` - the brute's 120 (tier 2 scales it).
## Its look till its art: the brute's model under a grey tint, two forks from
## its hands of primitives and a battery block on its back (no yellow-black
## stripes yet: gold on an enemy is the elite's, the art's list has it).
class_name Loader
extends Brute

const ROLE := &"loader"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"loader/hp": 120.0,
	&"loader/speed": 6.0,
	&"loader/aim": 1.0,
	&"loader/aim_track": 0.7,
	&"loader/ram_length": 10.0,
	&"loader/ram_speed": 14.0,
	&"loader/ram_min": 3.0,
	&"loader/ram_max": 11.0,
	&"loader/damage": 30.0,
	&"loader/knock_m": 6.0,
	&"loader/recover": 0.8,
	&"loader/stun": 2.0,
	&"loader/stun_taken": 2.0,
	&"loader/skid": 1.0,
	&"loader/cooldown": 2.5,
}
## The tag of its ram (the run log: loader_ram).
const RAM_TAG := &"ram"
## Nearer than ram_min it backs off this far at a time.
const BACK_OFF := 2.0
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
## Rams that ran into the hero, crashed (a wall, a machine), skidded, hazards met (tests, the record).
var rams_hit: int = 0
var rams_crashed: int = 0
var rams_skidded: int = 0
var hazards_met: int = 0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	# After the armour (Brute._ready): its cut first, then ×2 on what passes.
	add_guard(self)
	_dress()


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Brute.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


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
		hit.amount *= tune(&"loader/stun_taken")
	return true


## A thrown body stops at it; in its ram the hazards take it (EnvTarget.accepts).
func stops_thrown() -> bool:
	return state != State.CHARGE


func _physics_process(delta: float) -> void:
	if _crash_left > 0.0:
		_crash_left = maxf(_crash_left - delta, 0.0) if is_stunned() else 0.0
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
			var distance := distance_to_target()
			if distance < tune(&"loader/ram_min"):
				# No blow up close: it backs off to make room for a ram.
				var away := flat(global_position) - flat(target.global_position)
				if away.length_squared() < 0.0001:
					away = -facing
				walk_to(global_position + away.normalized() * BACK_OFF, tune(&"loader/speed") * pace(), delta)
				face(direction_to_target())
				return
			if distance <= tune(&"loader/ram_max") and _charge_cooldown_left <= 0.0 and charge_line_clear(target.global_position):
				_enter(State.CHARGE_WINDUP)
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
		State.RECOVERY:
			_state_left -= delta
			if _state_left <= TIMER_EPSILON:
				_enter(State.CHASE)
		_:
			_enter(State.CHASE)


func _enter(next: State) -> void:
	super._enter(next)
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
			_state_left = tune(&"loader/recover") * rest_scale()
			_charge_cooldown_left = tune(&"loader/cooldown")


## The strip turned at the hero again from where it stands.
func _aim() -> void:
	_charge_direction = direction_to_target()
	face(_charge_direction)
	_charge_from = flat(global_position)
	_charge_reach = _free_run(_charge_from, _charge_direction, tune(&"loader/ram_length"))


## One tick of the ram: a hazard met takes it, a wall head on stuns it, the hero
## in reach is struck (the ram over), its whole length run - a skid, stunned.
func _ram(delta: float) -> void:
	var here := flat(global_position)
	_charge_travelled += here.distance_to(_charge_last_at)
	_charge_last_at = here
	if _hazard_met():
		return
	Breakables.charge_through(self, here, body_radius + CHARGE_REACH)
	var wall := _wall_met()
	if wall.is_finite():
		rams_crashed += 1
		_crash(wall)
		return
	if _strike_hero():
		rams_hit += 1
		_enter(State.RECOVERY)
		return
	# Its own in the way: as the brute's (enemy/friendly_fire).
	_strike_around()
	var left := tune(&"loader/ram_length") - _charge_travelled
	if left <= 0.0001:
		rams_skidded += 1
		_skid()
		return
	face(_charge_direction)
	var speed := tune(&"loader/ram_speed")
	move_velocity = _charge_direction * minf(speed, left / delta if delta > 0.0 else speed)
	_draw_charge()


## The hero within reach of its body, once a ram: loader/damage and thrown
## loader/knock_m along the ram and aside; true when he was struck.
func _strike_hero() -> bool:
	var here := flat(global_position)
	for found in player_hurtboxes_near(here, _charge_half_width()):
		var id := found.get_instance_id()
		if _charge_struck.has(id):
			continue
		_charge_struck[id] = true
		found.take_hit(_ram_hit(found.global_position))
		Events.camera_shake_requested.emit(CHARGE_SHAKE)
		return true
	return false


## The ram's blow on the hero at `at`: thrown aside off its line and on along
## it, as fast as his friction stops in loader/knock_m.
func _ram_hit(at: Vector3) -> HitInfo:
	var right := _charge_direction.cross(Vector3.UP)
	var side := (flat(at) - flat(global_position)).dot(right)
	var sign := 1.0 if side > 0.05 else (-1.0 if side < -0.05 else (1.0 if get_instance_id() % 2 == 0 else -1.0))
	var direction := (_charge_direction + right * sign).normalized()
	return HitInfo.make(tune(&"loader/damage"), HitInfo.KIND_AREA, self, direction, knock_speed(), RAM_TAG)


## The push that slides the hero loader/knock_m on his friction (v² = 2·a·d).
func knock_speed() -> float:
	var friction := Tuning.f(&"player/friction", HERO_FRICTION)
	return sqrt(2.0 * maxf(friction, 0.0) * maxf(tune(&"loader/knock_m"), 0.0))


## Its own run into: the brute's charge's blow (§8яв.3а: 20, down 1 s), its ram's tag.
func _charge_hit(at: Vector3) -> HitInfo:
	var hit := super._charge_hit(at)
	hit.tag = RAM_TAG
	return hit


## A hazard in reach takes it (as a knocked enemy) - a panel, a pipe, a barrel;
## a press warning with it on the plate holds it for the blow. The ram ends
## there, stunned as against a wall. True when one did.
func _hazard_met() -> bool:
	# As far as the ram sets them off (Breakables.charge_through): met before that.
	var here := flat(global_position)
	var reach := body_radius + CHARGE_REACH + EnvTarget.REACH
	for target in EnvTargets.targets(get_tree().root):
		if target.kind == EnvTarget.KIND_HATCH or target.kind == EnvTarget.KIND_EDGE:
			continue
		if not target.is_ready() or flat(target.global_position).distance_to(here) > reach:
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
	stop()
	_enter(State.IDLE)
	DustCloud.puff(at, get_parent())
	Events.camera_shake_requested.emit(CHARGE_SHAKE)
	_stun_open()


## Its ram run out on the open floor (§8яв.3а): a skid and dust, stunned
## loader/skid 1 s, its back open - no ×2.
func _skid() -> void:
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


## The grey tint over the brute's model, the forks from its hands, the battery
## on its back - primitives till its art.
func _dress() -> void:
	if visual == null:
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
