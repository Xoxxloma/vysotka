## The player's fists: a series of three punches over an arc in front of the aim.
## Each punch damages every enemy Hurtbox in the arc once; the third one (the
## finisher) hits harder and knocks back. Stands under Player/WeaponMount.
##
## The series goes on while the next punch starts within `fists/combo_window` of
## the previous one; otherwise it starts over. After the finisher the fists rest
## for `fists/finisher_recovery`. With an enemy in the hands (the Grab beside
## this node) there is no punch.
##
## Damage is made only by PlayerDamage.hit(), so `player/damage_scale` applies;
## `fists/damage_scale` is the fists' own multiplier (the rage module). The hit
## of a finisher carries HitInfo.tag = FINISHER_TAG.
##
## The strike out of a dash (rules, section 1.6, D-038): a press during the dash
## or within `player/dash_strike_window` after it lunges `player/dash_strike_lunge`
## metres toward the aim (rules §8г.11: the dash carries him through a creep, the
## lunge turns back on it) and strikes the arc of the fists there: damage
## `player/dash_strike_damage`, knockback and pause of the finisher, the series
## starts over. Its hit carries HitInfo.tag = DASH_STRIKE_TAG. It needs an owner
## that tells its dash (time_since_dash_end()) and can lunge();
## `player/dash_strike` = 0 switches it off.
class_name Fists
extends WeaponBase

signal swing_started
## Emitted only when Hurtbox.take_hit() returned true.
signal hit_landed(hurtbox: Hurtbox, hit: HitInfo)
## The swing has landed: how many enemies it damaged and how many of them it killed.
signal swing_resolved(hits: int, kills: int)

const TUNING: Dictionary[StringName, float] = {
	&"fists/damage": 10.0,
	&"fists/finisher_damage": 15.0,
	&"fists/damage_scale": 1.0,
	&"fists/range": 2.2,
	&"fists/arc_deg": 110.0,
	## The third punch's own arc (rules §8м, f8c3991: «Серия» bought sets it 180).
	&"fists/finisher_arc_deg": 110.0,
	## Seconds from the start of one punch to the start of the next.
	&"fists/interval": 0.28,
	## The next punch of the series must start within this time of the previous one.
	&"fists/combo_window": 0.6,
	## Seconds from the start of the finisher to the next punch.
	&"fists/finisher_recovery": 0.45,
	## Seconds from the start of the finisher with no dash and no grab (rules 2.4a,
	## task 2: the pause of the series is the window in which the hero is hit).
	&"fists/finisher_lock": 0.45,
	&"fists/windup": 0.05,
	&"fists/knockback": 3.0,
	&"fists/finisher_knockback": 12.0,
	&"fists/buffer": 0.1,
	## The strike out of a dash: on (1) or off (0), how long after the dash it
	## may start, how far it lunges, how hard it hits.
	&"player/dash_strike": 1.0,
	&"player/dash_strike_window": 0.15,
	&"player/dash_strike_lunge": 1.5,
	&"player/dash_strike_damage": 15.0,
	## §8яс.11 (task 44.5, «Ответка»): after a hit on the hero the next
	## `fists/payback_blows` swings (the series' and its third, landed or not; not the
	## strike out of a dash) add this to the fists' damage sum; 0 - none.
	&"fists/payback": 0.0,
	&"fists/payback_blows": 0.0,
	## §8яс.11 (the rung «Тяжёлая рука»): the third punch's damage times this, its
	## push this (0: its own `fists/finisher_knockback`).
	&"fists/heavy_hand": 1.0,
	&"fists/heavy_hand_push": 0.0,
}
const SERIES := 3
## §8яс.11 (the lead): the pause after the third punch never under this, s - a floor of
## the code, no cap of the balance («Разгон» ×2, «Рефлекс» ×2 and «Сервопривод» 3: 0.046 s).
const MIN_RECOVERY := 0.05
const FINISHER_TAG := &"finisher"
const DASH_STRIKE_TAG := &"dash_strike"
## Seconds the lunge of the strike out of a dash takes; the blow lands at its end.
const DASH_STRIKE_LUNGE_SEC := 0.12
const MAX_TARGETS := 32
const ARC_SEGMENTS := 10
const ARC_FLASH_SEC := 0.08
## The swing is the hero's: his teal, the edge of the reach only (§8г.15).
const ARC_COLOR := Color(Palette.HERO, ARC_ALPHA)
## Closer than this the target has no usable direction: it counts as in the arc.
const POINT_BLANK := 0.05

var _cooldown_left: float = 0.0
var _windup_left: float = 0.0
var _swinging: bool = false
## Which punch of the series the next press throws: 0, 1 or 2 (the finisher).
var _next_step: int = 0
## Which punch of the series is in the air or landed last.
var _step: int = 0
var _since_swing: float = INF
## The strike out of a dash: in its lunge, seconds left, along which way.
var _dash_striking: bool = false
var _dash_strike_left: float = 0.0
var _dash_strike_direction: Vector3 = Vector3.FORWARD
## Seconds of the pause after the strike out of a dash.
var _dash_strike_pause: float = 0.0
## Seconds of the pause of the series left: no dash, no grab.
var _finisher_lock_left: float = 0.0
var _arc: MeshInstance3D
var _arc_mesh: ImmediateMesh
## Unscaled seconds since the arc was shown: a hit-stop does not hold it.
var _arc_age: float = 0.0
## «Ответка»: the swings left that hit harder (a hit on the hero sets them anew).
var payback_left: int = 0
var _owner_health: Health


func _ready() -> void:
	super._ready()
	if is_instance_valid(aimer):
		_owner_health = aimer.get_node_or_null(^"Health") as Health
		if _owner_health != null:
			_owner_health.damaged.connect(_on_owner_hit)
	_arc_mesh = ImmediateMesh.new()
	_arc = MeshInstance3D.new()
	_arc.name = "ArcFlash"
	_arc.mesh = _arc_mesh
	_arc.material_override = make_glow_material(ARC_COLOR)
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.top_level = true
	# Appears in place: interpolation would smear it from the previous swing.
	_arc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arc.visible = false
	add_child(_arc)


func is_ready_to_swing() -> bool:
	return _cooldown_left <= 0.0 and not _swinging and not _dash_striking and not owner_is_dashing() and not _hands_full() \
		and not _owner_open()


## Open after an enemy broke free of the hands (Player.open_for): no punch.
func _owner_open() -> bool:
	return is_instance_valid(aimer) and aimer.has_method(&"is_open") and aimer.call(&"is_open")


## True when a press now would strike out of the dash: it is on, the owner's
## dash ended no longer than `player/dash_strike_window` ago, nothing else is
## going on. The interval of the punches does not hold it back, its own pause does.
func can_dash_strike() -> bool:
	if tune(&"player/dash_strike") < 0.5 or _swinging or _dash_striking or _dash_strike_pause > 0.0:
		return false
	if owner_is_dashing() or _hands_full() or not is_instance_valid(aimer):
		return false
	if not aimer.has_method(&"time_since_dash_end"):
		return false
	var since: float = aimer.call(&"time_since_dash_end")
	return since >= 0.0 and since <= tune(&"player/dash_strike_window")


## Lunges toward the aim (rules §8г.11) and strikes at the end of the lunge.
## False when can_dash_strike() says no.
func try_dash_strike() -> bool:
	if not can_dash_strike():
		return false
	_dash_strike_direction = aim_direction()
	_dash_striking = true
	_dash_strike_left = DASH_STRIKE_LUNGE_SEC
	_swinging = false
	_windup_left = 0.0
	# The series starts over, and the next punch waits for the pause after the strike.
	_next_step = 0
	_since_swing = INF
	_cooldown_left = DASH_STRIKE_LUNGE_SEC + _recovery()
	_dash_strike_pause = _cooldown_left
	if aimer.has_method(&"lunge"):
		aimer.call(&"lunge", _dash_strike_direction, tune(&"player/dash_strike_lunge"), DASH_STRIKE_LUNGE_SEC)
	swing_started.emit()
	Events.player_swung.emit()
	return true


## Seconds left of the pause after the finisher (rules 2.4a): the hero may not
## dash or grab meanwhile. The strike out of a dash starts none.
func finisher_lock_left() -> float:
	return _finisher_lock_left


## True from the press of a strike out of a dash until its blow lands.
func is_dash_striking() -> bool:
	return _dash_striking


## Starts a punch; the hit lands after `fists/windup`. False until the interval
## since the last punch has passed, in a dash and with an enemy in the hands.
func try_swing() -> bool:
	if not is_ready_to_swing():
		return false
	if _since_swing > tune(&"fists/combo_window"):
		_next_step = 0
	_step = _next_step
	_next_step = (_step + 1) % SERIES
	_since_swing = 0.0
	_cooldown_left = _recovery() if is_finisher() else tune(&"fists/interval")
	if is_finisher():
		_finisher_lock_left = maxf(tune(&"fists/finisher_lock"), 0.0)
	_windup_left = tune(&"fists/windup")
	_swinging = true
	swing_started.emit()
	Events.player_swung.emit()
	if _windup_left <= 0.0:
		_resolve_swing()
	return true


## Which punch of the series was thrown last: 0, 1 or 2.
func combo_step() -> int:
	return _step


## True when the punch thrown last is the third of its series.
func is_finisher() -> bool:
	return _step == SERIES - 1


## True while the Grab beside this node holds an enemy, or the Strike beside it
## winds up (rules §8в.1: the hero stands, no punch).
func _hands_full() -> bool:
	var parent := get_parent()
	if parent == null:
		return false
	var grab := parent.get_node_or_null(^"Grab")
	if grab != null and grab.has_method(&"is_holding") and grab.call(&"is_holding"):
		return true
	var strike := parent.get_node_or_null(^"Strike")
	return strike != null and strike.has_method(&"is_winding_up") and strike.call(&"is_winding_up")


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _action() -> StringName:
	return &"punch"


func _buffer_sec() -> float:
	return tune(&"fists/buffer")


func _use() -> bool:
	if _hands_full():
		# The press is spent: it must not come out as a punch after the throw.
		return true
	if can_dash_strike():
		return try_dash_strike()
	return try_swing()


## The swing in its windup never lands. Its cooldown still runs.
func _cancel() -> void:
	_swinging = false
	_windup_left = 0.0
	_finisher_lock_left = 0.0
	_dash_striking = false
	_dash_strike_left = 0.0


func _advance(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_finisher_lock_left = maxf(_finisher_lock_left - delta, 0.0)
	_dash_strike_pause = maxf(_dash_strike_pause - delta, 0.0)
	_since_swing += delta
	if _dash_striking:
		_dash_strike_left -= delta
		if _dash_strike_left <= 0.0:
			_resolve_dash_strike()
	if _arc.visible:
		_arc_age += unscaled(delta)
		var left := arc_left(_arc_age, ARC_FLASH_SEC)
		var fading := _arc.material_override as StandardMaterial3D
		fading.albedo_color = Color(ARC_COLOR, ARC_COLOR.a * left)
		_arc.visible = left > 0.0
	if _swinging:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_resolve_swing()


func _resolve_swing() -> void:
	_swinging = false
	if owner_is_dead():
		swing_resolved.emit(0, 0)
		return
	var finisher := is_finisher()
	var damage := tune(&"fists/finisher_damage" if finisher else &"fists/damage") * _punch_scale(finisher)
	var knockback := tune(&"fists/finisher_knockback" if finisher else &"fists/knockback")
	if finisher and tune(&"fists/heavy_hand_push") > 0.0:
		knockback = tune(&"fists/heavy_hand_push")
	var arc := tune(&"fists/finisher_arc_deg" if finisher else &"fists/arc_deg")
	var landed := _strike(aim_direction(), damage, knockback, FINISHER_TAG if finisher else &"", arc)
	swing_resolved.emit(landed.x, landed.y)


## A swing's damage scale (the series' punches; not the strike out of a dash):
## `fists/damage_scale` and «Ответка»'s share added to it while its swings last
## (the matrix: the damage's percents sum), the third punch × «Тяжёлая рука»'s.
## Spends one of «Ответка»'s swings.
func _punch_scale(finisher: bool) -> float:
	var scale := tune(&"fists/damage_scale")
	if payback_left > 0:
		payback_left -= 1
		scale += maxf(tune(&"fists/payback"), 0.0)
	if finisher:
		scale *= maxf(tune(&"fists/heavy_hand"), 0.0)
	return scale


## The pause after the third punch: `fists/finisher_recovery` («Разгон», «Рефлекс»
## and «Сервопривод» on it), never under MIN_RECOVERY.
func _recovery() -> float:
	return maxf(tune(&"fists/finisher_recovery"), MIN_RECOVERY)


## «Ответка»: a hit on the hero (not his own) sets its swings anew.
func _on_owner_hit(hit: HitInfo) -> void:
	if tune(&"fists/payback") <= 0.0 or (hit != null and hit.source == aimer):
		return
	payback_left = maxi(roundi(tune(&"fists/payback_blows")), 0)


func _exit_tree() -> void:
	if _owner_health != null and is_instance_valid(_owner_health) and _owner_health.damaged.is_connected(_on_owner_hit):
		_owner_health.damaged.disconnect(_on_owner_hit)


## The blow of the strike out of a dash, where the lunge brought the owner,
## toward the aim of its press: the arc of the fists, the knockback of the finisher.
func _resolve_dash_strike() -> void:
	_dash_striking = false
	_dash_strike_left = 0.0
	if owner_is_dead():
		swing_resolved.emit(0, 0)
		Events.player_dash_struck.emit(0)
		return
	var damage := tune(&"player/dash_strike_damage") * tune(&"fists/damage_scale")
	var push := Tuning.f(&"strike/knockback", Strike.TUNING[&"strike/knockback"]) if Tuning.f(&"style/dash_ram", 0.0) > 0.5 else tune(&"fists/finisher_knockback")
	var landed := _strike(_dash_strike_direction, damage, push, DASH_STRIKE_TAG, tune(&"fists/arc_deg"))
	swing_resolved.emit(landed.x, landed.y)
	Events.player_dash_struck.emit(landed.x)


## Damages every enemy Hurtbox in the arc of `arc_deg` along `aim`, once each:
## `fists/arc_deg`, the third punch's `fists/finisher_arc_deg`. Returns (hits, kills).
func _strike(aim: Vector3, damage: float, knockback: float, tag: StringName, arc_deg: float) -> Vector2i:
	var origin := attack_origin()
	var reach := tune(&"fists/range")
	var half_arc := deg_to_rad(clampf(arc_deg, 0.0, 360.0)) * 0.5
	if reach <= 0.0:
		return Vector2i.ZERO
	_show_arc(origin, aim, reach, half_arc)

	var shape := SphereShape3D.new()
	shape.radius = reach
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var space := get_world_3d().direct_space_state
	var struck: Array[Hurtbox] = []
	var hits := 0
	var kills := 0
	for result: Dictionary in space.intersect_shape(query, MAX_TARGETS):
		var collider: Variant = result.get("collider")
		if collider is not Hurtbox:
			continue
		var hurtbox: Hurtbox = collider
		if struck.has(hurtbox):
			continue
		var to_target := hurtbox.global_position - origin
		to_target.y = 0.0
		var push := aim
		if to_target.length() > POINT_BLANK:
			push = to_target.normalized()
			if aim.angle_to(push) > half_arc:
				continue
		struck.append(hurtbox)
		if _wall_between(space, origin, hurtbox):
			continue
		var hit := PlayerDamage.hit(damage, HitInfo.KIND_MELEE, attacker(), push, knockback, tag)
		# «Наскок» (§8яс.11): the strike out of a dash pushes as the strong strike.
		hit.strike_push = tag == DASH_STRIKE_TAG and Tuning.f(&"style/dash_ram", 0.0) > 0.5
		Crit.apply(hit, hurtbox)
		if hurtbox.take_hit(hit):
			hits += 1
			if hurtbox.health != null and hurtbox.health.is_dead():
				kills += 1
			hit_landed.emit(hurtbox, hit)
	# Task 5 §3 (rules §2а): the things of the room in the arc take the blow too:
	# a small one breaks at any, a cover only at a heavy one - the third of a
	# series or the strike out of a dash. No hit-stop, no break in the series.
	Breakables.strike_arc(self, origin, aim, reach, half_arc, tag == FINISHER_TAG or tag == DASH_STRIKE_TAG)
	return Vector2i(hits, kills)


## A swing does not reach through `world`: walls and obstacles cover the target.
func _wall_between(space: PhysicsDirectSpaceState3D, origin: Vector3, hurtbox: Hurtbox) -> bool:
	var centre := hurtbox.global_position
	var query := PhysicsRayQueryParameters3D.create(
		origin, Vector3(centre.x, origin.y, centre.z), Layers.WORLD
	)
	return not space.intersect_ray(query).is_empty()


## Rules §8г.15: the edge of the reach, not the filled fan.
func _show_arc(origin: Vector3, aim: Vector3, reach: float, half_arc: float) -> void:
	draw_arc_edge(_arc_mesh, origin, aim, reach, half_arc, ARC_SEGMENTS)
	_arc.global_transform = Transform3D.IDENTITY
	var shown := _arc.material_override as StandardMaterial3D
	shown.albedo_color = ARC_COLOR
	_arc.visible = true
	_arc_age = 0.0


## The arc of the last swing is shown now.
func is_arc_shown() -> bool:
	return _arc.visible
