## The hero's strong strike on the right button (§8в.1-2, §8ящ): a windup that only a knock-down breaks off
## (§8яд.5б), then a solo blow over an arc, with «Торсион», «Молот» and «Таран-привод»'s sweep (§8яф.7).
## It never shoots and never charges the drum (§8в.5); stands under Player/WeaponMount beside the Fists.
class_name Strike
extends WeaponBase

## The windup began.
signal windup_started
## The windup was broken off: no blow.
signal broken_off
## §8яд: broken off by `reason` (BREAK_HIT, BREAK_STUN, BREAK_DEATH).
signal broken(reason: StringName)
## The blow landed: how many it hit and killed.
signal struck(hits: int, kills: int)
## §8яф.7: the blow now coming out goes as a sweep along `aim` (before its hits).
signal sweeping(aim: Vector3)

const TUNING: Dictionary[StringName, float] = {
	## Seconds the hero stands before the blow.
	&"strike/windup": 0.25,
	&"strike/range": 2.4,
	&"strike/arc_deg": 110.0,
	## §9: on a gamepad a blow with nobody in its arc turns to the nearest enemy within this cone about the stick.
	&"strike/pad_cone_deg": 150.0,
	## §8ящ: the solo blow, no shot: its damage, push (m/s), the pause after it.
	&"strike/solo_damage": 30.0,
	&"strike/solo_knockback": 17.0,
	&"strike/solo_cooldown": 0.8,
	## 1 - the solo blow breaks an elite's shield (from the front too) and a brute's armour as a shot.
	&"strike/solo_guard": 1.0,
	## The brute's push by the strike: instead of his own brute/knockback_scale.
	&"strike/brute_knockback_scale": 0.5,
	## §8яд: a press this long before it may strike comes out then.
	&"strike/buffer": 0.2,
	## §8яд.5б: a blow on the hero breaks the windup off from this push on (m/s).
	&"strike/break_push": 6.0,
	## «Торсион» (§8яс.11а, the card lays both): the blow's damage more by this share once `strike/torsion_sec`
	## have gone by since his last strong strike that came out - grown evenly from 0, spent whole; 0 - none.
	&"strike/torsion": 0.0,
	&"strike/torsion_sec": 4.0,
	## «Торсион» (the card lays it): the blow on a stunned one × this; 1 - none.
	&"strike/torsion_stunned": 1.0,
	## §8яс.11 («Молот»): every enemy within `strike/hammer_radius` round the hero but
	## the arc's takes this share of the blow's damage, no push; 0 - none.
	&"strike/hammer": 0.0,
	&"strike/hammer_radius": 4.0,
	## «Инерция» (§8яу.20, the crossing sets it): from this psychosis on no blow on the hero breaks the
	## windup off; 0 off.
	&"strike/berserk": 0.0,
	&"strike/berserk_from": 60.0,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"strike/windup": Knob.ATTACK_SPEED,
	&"strike/solo_cooldown": Knob.ATTACK_SPEED,
}
## The tag of its hits (HitInfo.tag).
const TAG := HitInfo.TAG_STRIKE
## The card whose the ring of the strike is (_hit_ring).
const HAMMER := &"hammer"
## §8яд.5б: what else breaks a windup off - heavy blows with no push of theirs
## (the press, the Trio's mop and charge, her falling chunks and keys -
## FallingChunk.TAG and BossKeysThrow.TAG, by value: those scripts sit above combat in the sublayers).
const BREAK_TAGS: Array[StringName] = [MachinePress.TAG, HitInfo.TAG_MOP, HitInfo.TAG_CHARGE, &"chunk", &"keys"]
## Why a windup was broken off, why a press was refused (the record, §8яд.4).
const BREAK_HIT := &"hit"
const BREAK_STUN := &"stun"
const BREAK_DEATH := &"death"
const REFUSE_PAUSE := &"pause"
const MAX_TARGETS := 32
const ARC_SEGMENTS := 12
const ARC_FLASH_SEC := 0.12
## §8яс.11а («Торсион»'s sign): a blow with this share of its gain and over - the
## arc held this many times longer, a crit's hit-stop (`crit/stop`) when it lands.
const TORSION_SIGN := 0.5
const TORSION_ARC := 2.0
## The same sign on a blow that what is given to it (give) makes this share harder, or more.
const GIVEN_SIGN := 0.4
## The blow is the hero's: his teal, the edge of its reach only (§8г.15).
const ARC_COLOR := Color(Palette.HERO, ARC_ALPHA)
const POINT_BLANK := 0.05

var _winding: bool = false
var _windup_left: float = 0.0
var _cooldown_left: float = 0.0
## «Торсион» (§8яс.11а): seconds since his last strong strike that came out, on
## the pause's clock; INF - none yet in this room (the gain whole).
var _since_blow: float = INF
## The share of «Торсион»'s gain (0..1) the blow now coming out carries - the
## record reads it at Events.strike_struck; -1: no card, or no blow of the fist.
var torsion_blow: float = -1.0
## The hurtboxes the last arc struck («Молот»'s ring spares them).
var _arc_struck: Array[Hurtbox] = []
var _arc: MeshInstance3D
var _arc_mesh: ImmediateMesh
## Unscaled seconds since the arc was shown: a hit-stop does not hold it.
var _arc_age: float = 0.0
## Seconds the arc shown now stays («Торсион»'s sign: longer).
var _arc_sec: float = ARC_FLASH_SEC
var _owner_health: Health
## The record's counts (§8яд.4): presses of its button, blows that came out,
## windups broken off (reason -> n), presses refused in the pause, windups a dash cancelled.
var presses: int = 0
var blows: int = 0
var broken_by: Dictionary[StringName, int] = {}
var refusals: int = 0
var dash_cancels: int = 0
## §8яф.13 («Таран-привод»): () -> {reach, arc_deg, far, trophy} - the sweep a blow
## whose windup begins now goes as; {} none. The windup's own, kept till its blow.
var sweep_of: Callable = Callable()
var _sweep: Dictionary = {}
## §8яу.20 («Инерция»): () -> float, the hero's psychosis now (the drum's, given by setup()); none - never held.
var _psychosis_of: Callable = Callable()
## What things of the run add to the blow's damage: source -> func() -> float, a share of it (give).
var _given_registry: Dictionary[StringName, Callable] = {}


## The strong strike's push now, m/s: the solo blow's (`strike/solo_knockback`, §8ящ.3); «Тяжёлая рука»
## and «Наскок» push as it does.
static func push() -> float:
	return Tuning.f(&"strike/solo_knockback", TUNING[&"strike/solo_knockback"])


## The strong strike's damage now before the fists' scale: the solo blow's (`strike/solo_damage`, §8ящ.5);
## push()'s pair.
static func blow_damage() -> float:
	return Tuning.f(&"strike/solo_damage", TUNING[&"strike/solo_damage"])


## What a strong strike now takes, `share` (0..1) of «Торсион»'s gain in it.
static func blow(share: float = 0.0) -> float:
	return blow_damage() * hand_scale() * (1.0 + maxf(_of(&"strike/torsion"), 0.0) * share)


## What «Молот»'s ring takes: its share of the blow without «Торсион»'s gain.
static func ring() -> float:
	return blow() * _of(&"strike/hammer")


## Seconds from one strong strike to the next at the soonest: the windup and the pause.
static func every() -> float:
	return _windup_now() + maxf(_of(&"strike/solo_cooldown"), 0.0)


static func _windup_now() -> float:
	return maxf(_of(&"strike/windup"), 0.0)


static func _of(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	super._ready()
	_arc_mesh = ImmediateMesh.new()
	_arc = MeshInstance3D.new()
	_arc.name = "StrikeFlash"
	_arc.mesh = _arc_mesh
	_arc.material_override = make_glow_material(ARC_COLOR)
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.top_level = true
	_arc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arc.visible = false
	add_child(_arc)
	if is_instance_valid(aimer):
		_owner_health = aimer.get_node_or_null(^"Health") as Health
		if _owner_health != null:
			_owner_health.damaged.connect(_on_owner_damaged)
	# §8яс.11а: the hero comes into a room - «Торсион»'s gain whole.
	Events.tier_room_started.connect(_on_room_started)


## `psychosis` () -> float: the hero's psychosis now (Stage.add_drum gives the drum's; the strike never names it).
func setup(psychosis: Callable) -> void:
	_psychosis_of = psychosis


## `source` makes the blow harder by the share `say` () -> float, asked as each blow comes out, until take(). The
## shares of all sources add up, over «Торсион»'s gain; «Молот»'s ring, a blow of its own, has none of them.
func give(source: StringName, say: Callable) -> void:
	_given_registry[source] = say


func take(source: StringName) -> void:
	_given_registry.erase(source)


func _given() -> float:
	var all := 0.0
	for say: Callable in _given_registry.values():
		if say.is_valid():
			var share: float = say.call()
			all += maxf(share, 0.0)
	return all


func _exit_tree() -> void:
	if Events.tier_room_started.is_connected(_on_room_started):
		Events.tier_room_started.disconnect(_on_room_started)
	if _owner_health != null and is_instance_valid(_owner_health) and _owner_health.damaged.is_connected(_on_owner_damaged):
		_owner_health.damaged.disconnect(_on_owner_damaged)


## True from the press until the blow lands or is broken off: the hero stands.
func is_winding_up() -> bool:
	return _winding


## Seconds of the windup left; 0 when there is none.
func windup_left() -> float:
	return _windup_left if _winding else 0.0


## Seconds of the strike's pause left (the solo blow's, §8ящ).
func cooldown_left() -> float:
	return _cooldown_left


## «Торсион» (§8яс.11а): the share (0..1) of its gain a strong strike now would
## carry - 0 right after one, 1 from `strike/torsion_sec` on (and in a fresh room).
func torsion_share() -> float:
	var sec := tune(&"strike/torsion_sec")
	return 1.0 if sec <= 0.0 else clampf(_since_blow / sec, 0.0, 1.0)


## The windup now (`strike/windup`).
func windup() -> float:
	return _windup_now()


## A press now would start a strike. The pause of the Fists' series does not hold it (§8ящ.8).
func is_ready() -> bool:
	if _winding or _cooldown_left > 0.0:
		return false
	return not owner_is_dashing() and owner_in_control()


## Starts the windup. False when is_ready() says no.
func try_strike() -> bool:
	if not is_ready():
		return false
	_winding = true
	_windup_left = windup()
	_sweep = sweep_of.call() if sweep_of.is_valid() else {}
	windup_started.emit()
	if _windup_left <= 0.0:
		_blow()
	return true


## Its button pressed: remembered for the buffer as any weapon's - but earlier
## in the strike's pause than the buffer it is refused (a dry click, never silence).
func press() -> void:
	if not enabled:
		return
	presses += 1
	if _cooldown_left > _buffer_sec():
		refusals += 1
		Events.strike_refused.emit(REFUSE_PAUSE)
		return
	super.press()


## True when `hit` on the hero breaks a windup off (§8яд.5б): a push of
## strike/break_push or more, or one of BREAK_TAGS' (a barrel's too).
static func breaks(hit: HitInfo) -> bool:
	if hit == null:
		return false
	if hit.knockback >= Tuning.f(&"strike/break_push", TUNING[&"strike/break_push"]) - 0.0001:
		return true
	return BREAK_TAGS.has(hit.tag) or hit.tag == EnvTarget.TAGS[RoomLayout.HAZARD_BARREL]


## §8яф.7: the windup under way ends in a sweep («Таран-привод»; the hero's clip its own).
func is_sweeping() -> bool:
	return _winding and not _sweep.is_empty()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _action() -> StringName:
	return &"grab"


func _buffer_sec() -> float:
	return tune(&"strike/buffer")


func _use() -> bool:
	return try_strike()


## Disabled (a screen, death): the windup is dropped quietly, no blow.
func _cancel() -> void:
	_sweep = {}
	if not _winding:
		return
	_winding = false
	_windup_left = 0.0
	broken_off.emit()


func _advance(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_since_blow += delta
	if _arc.visible:
		_arc_age += unscaled(delta)
		var left := arc_left(_arc_age, _arc_sec)
		var fading := _arc.material_override as StandardMaterial3D
		fading.albedo_color = Color(ARC_COLOR, ARC_COLOR.a * left)
		_arc.visible = left > 0.0
	if not _winding:
		return
	if owner_is_dead():
		_break_off(BREAK_DEATH)
		return
	if owner_is_dashing():
		# §8яд: his dash cancels it and keeps the press - the buffer waits for the
		# dash to end, then the blow comes out.
		_winding = false
		_windup_left = 0.0
		_sweep = {}
		dash_cancels += 1
		_buffer_left = maxf(_buffer_sec(), MIN_BUFFER_SEC)
		return
	if not owner_in_control():
		_break_off(BREAK_STUN)
		return
	_windup_left -= delta
	if _windup_left <= 0.0:
		_blow()


## A room of the tier begins: no strong strike in it yet («Торсион» whole).
func _on_room_started(_info: RoomInfo) -> void:
	_since_blow = INF


## Broken off by `reason`: no blow; told - the sound and «СОРВАН» beside him are its listeners' (§8яд).
func _break_off(reason: StringName) -> void:
	if not _winding:
		return
	_winding = false
	_windup_left = 0.0
	_sweep = {}
	broken_by[reason] = int(broken_by.get(reason, 0)) + 1
	broken_off.emit()
	broken.emit(reason)
	Events.strike_broken.emit(reason)


## A blow that knocks the hero down breaks the windup off (rules §8в.1 with
## §8яд.5б); a lighter one hurts him and the windup goes on.
func _on_owner_damaged(hit: HitInfo) -> void:
	if not breaks(hit) or _unbroken():
		return
	# «Неваляшка» (§8яс.11): standing, no push moves him and none breaks it off; the heavy blows of
	# BREAK_TAGS still do.
	var tagged := BREAK_TAGS.has(hit.tag) or hit.tag == EnvTarget.TAGS[RoomLayout.HAZARD_BARREL]
	if not tagged and is_instance_valid(aimer) and aimer.unpushable:
		return
	_break_off(BREAK_HIT)


## «Инерция» (§8яу.20): at psychosis strike/berserk_from and over no hit breaks the windup.
func _unbroken() -> bool:
	if tune(&"strike/berserk") < 0.5 or not _psychosis_of.is_valid():
		return false
	var psychosis: float = _psychosis_of.call()
	return psychosis >= tune(&"strike/berserk_from")


## The blow. §8ящ: the solo blow - its own damage, push and pause, the guards broken
## (`strike/solo_guard`), the drum never asked.
func _blow() -> void:
	_winding = false
	_windup_left = 0.0
	var sweep := _sweep
	_sweep = {}
	if owner_is_dead():
		return
	blows += 1
	# §8яс.11а («Торсион»): what this blow carries of its gain.
	var gain := maxf(tune(&"strike/torsion"), 0.0)
	torsion_blow = torsion_share() if gain > 0.0 else -1.0
	# §8яд.4: the record counts the blows that came out.
	Events.strike_struck.emit()
	_cooldown_left = maxf(tune(&"strike/solo_cooldown"), 0.0)
	var push := tune(&"strike/solo_knockback")
	var share := maxf(torsion_blow, 0.0)
	var given := _given()
	var heavy := (gain > 0.0 and share >= TORSION_SIGN) or given >= GIVEN_SIGN
	_since_blow = 0.0
	_arc_sec = ARC_FLASH_SEC * (TORSION_ARC if heavy else 1.0)
	# §8яф.13: a sweep - the trophy's reach and arc; the blow whole on those its own arc takes, × `far` on the rest.
	var aim := _blow_aim(sweep)
	if not sweep.is_empty():
		sweeping.emit(aim)
	var guard := tune(&"strike/solo_guard") >= 0.5
	var landed := _hit_arc(aim, blow(share) * (1.0 + given), push, sweep, guard)
	if heavy and landed.x > 0:
		Events.hit_stop_requested.emit(Crit.tuned(&"crit/stop"))
	# «Молот» (§8яс.11): the ring round him - its share of this blow's damage without «Торсион»'s gain, no push.
	if tune(&"strike/hammer") > 0.0:
		landed += _hit_ring(aim, ring())
	struck.emit(landed.x, landed.y)


## The way the blow goes: his aim. §9: a gamepad's with nobody in the blow's arc - the nearest enemy's within
## `strike/pad_cone_deg` about it and the blow's reach; the mouse's never turns.
func _blow_aim(sweep: Dictionary) -> Vector3:
	var aim := aim_direction()
	if not is_instance_valid(aimer) or not aimer.is_gamepad_mode():
		return aim
	var origin := attack_origin()
	var arc_deg: float = sweep.get("arc_deg", tune(&"strike/arc_deg"))
	var reach: float = sweep.get("reach", tune(&"strike/range"))
	var half_cone := deg_to_rad(tune(&"strike/pad_cone_deg")) * 0.5
	var turned := aim
	var best := INF
	for hurtbox in _boxes_within(origin, reach):
		var to := Vector3(hurtbox.global_position.x - origin.x, 0.0, hurtbox.global_position.z - origin.z)
		var off := aim.angle_to(to) if to.length() > POINT_BLANK else 0.0
		if off <= deg_to_rad(arc_deg) * 0.5:
			return aim
		if off <= half_cone and to.length() < best:
			best = to.length()
			turned = to.normalized()
	return turned


## Damages every enemy Hurtbox in the strike's arc along `aim`, once each, as
## the fists' punch does. With `sweep` (§8яф.13) in its reach and arc: those the
## strike's own arc and reach take - the blow whole, as with no sweep; the others
## `damage` × its `far` and the whole push, marked its trophy's. Returns (hits, kills).
## `guard` (§8ящ, the solo blow): each hit breaks a shield and an armour as a shot.
func _hit_arc(aim: Vector3, damage: float, knockback: float, sweep: Dictionary = {}, guard: bool = false) -> Vector2i:
	var origin := attack_origin()
	var own_half := deg_to_rad(tune(&"strike/arc_deg")) * 0.5
	var reach := float(sweep.get("reach", tune(&"strike/range")))
	var half_arc := deg_to_rad(float(sweep["arc_deg"])) * 0.5 if sweep.has("arc_deg") else own_half
	if reach <= 0.0:
		return Vector2i.ZERO
	_show_arc(origin, aim, reach, half_arc)
	var space := get_world_3d().direct_space_state
	# Whom the strike's own reach takes: in a sweep the blow whole for them.
	var near: Array[Hurtbox] = _boxes_within(origin, tune(&"strike/range")) if not sweep.is_empty() else ([] as Array[Hurtbox])
	var struck_boxes: Array[Hurtbox] = []
	var hits := 0
	var kills := 0
	for hurtbox in _boxes_within(origin, reach):
		var to_target := hurtbox.global_position - origin
		to_target.y = 0.0
		var push := aim
		var off := 0.0
		if to_target.length() > POINT_BLANK:
			push = to_target.normalized()
			off = aim.angle_to(push)
			if off > half_arc:
				continue
		struck_boxes.append(hurtbox)
		var wall := PhysicsRayQueryParameters3D.create(
			origin, Vector3(hurtbox.global_position.x, origin.y, hurtbox.global_position.z), Layers.WORLD
		)
		if not space.intersect_ray(wall).is_empty():
			continue
		var far := not sweep.is_empty() and not (near.has(hurtbox) and off <= own_half)
		var stunned := hurtbox.get_parent() is Actor and (hurtbox.get_parent() as Actor).is_stunned()
		var amount := damage * (maxf(tune(&"strike/torsion_stunned"), 1.0) if stunned else 1.0)
		var hit := PlayerDamage.hit(amount * (maxf(float(sweep.get("far", 1.0)), 0.0) if far else 1.0), HitInfo.KIND_MELEE, attacker(), push, knockback, TAG)
		# §8яф.14: the record gives the trophy what it added - the blows on the far ones.
		hit.trophy = StringName(sweep.get("trophy", &"")) if far else &""
		Crit.apply(hit, hurtbox)
		hit.as_shot = hit.as_shot or guard
		if hurtbox.take_hit(hit):
			hits += 1
			if hurtbox.health != null and hurtbox.health.is_dead():
				kills += 1
	_arc_struck = struck_boxes
	# §2а: a heavy blow, as the third of a series - a cover breaks too.
	Breakables.strike_arc(self, origin, aim, reach, half_arc, true)
	return Vector2i(hits, kills)


## The enemies' hurtboxes within `reach` of `origin` (a sphere), once each.
func _boxes_within(origin: Vector3, reach: float) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if reach <= 0.0:
		return out
	var shape := SphereShape3D.new()
	shape.radius = reach
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_TARGETS):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox != null and not out.has(hurtbox):
			out.append(hurtbox)
	return out


## «Молот» (§8яс.11): every enemy Hurtbox within `strike/hammer_radius` of the hero that the arc did not
## strike, once each, not through a wall: a share of the blow's own damage with the fists' scales, no push,
## no crit, a blow of the fists to armour and shields. Returns (hits, kills).
func _hit_ring(aim: Vector3, damage: float) -> Vector2i:
	var origin := attack_origin()
	var radius := tune(&"strike/hammer_radius")
	if radius <= 0.0 or damage <= 0.0:
		return Vector2i.ZERO
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var space := get_world_3d().direct_space_state
	var struck_boxes: Array[Hurtbox] = _arc_struck.duplicate()
	var hits := 0
	var kills := 0
	for result: Dictionary in space.intersect_shape(query, MAX_TARGETS):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox == null or struck_boxes.has(hurtbox):
			continue
		struck_boxes.append(hurtbox)
		var to_target := hurtbox.global_position - origin
		to_target.y = 0.0
		var wall := PhysicsRayQueryParameters3D.create(origin, Vector3(hurtbox.global_position.x, origin.y, hurtbox.global_position.z), Layers.WORLD)
		if not space.intersect_ray(wall).is_empty():
			continue
		var push := to_target.normalized() if to_target.length() > POINT_BLANK else aim
		var hit := PlayerDamage.hit(damage, HitInfo.KIND_MELEE, attacker(), push, 0.0, &"")
		hit.part_of = TAG
		hit.card = HAMMER
		if hurtbox.take_hit(hit):
			hits += 1
			if hurtbox.health != null and hurtbox.health.is_dead():
				kills += 1
	return Vector2i(hits, kills)


func _show_arc(origin: Vector3, aim: Vector3, reach: float, half_arc: float) -> void:
	draw_arc_edge(_arc_mesh, origin, aim, reach, half_arc, ARC_SEGMENTS)
	_arc.global_transform = Transform3D.IDENTITY
	var shown := _arc.material_override as StandardMaterial3D
	shown.albedo_color = ARC_COLOR
	_arc.visible = true
	_arc_age = 0.0
