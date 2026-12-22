## Rules §8т.2 with the critic's §8т.7 (task 21, idea 4) and §8як.9 (the author,
## 8 December, question 41: «может вообще переработаем его в хилера? тогда он
## будет статичным ... аое будет огромный и нужно будет в первую очередь
## уничтожать их»): the fused (приросший) - a worker grown into his machine, the
## workshops' healer. He never walks (no rail since then; §8ян.3: his aura empty,
## he sinks and grows out nearer the fight - FusedRegroup); the room's generator
## puts him at a machine's spot (Workshops.fused_spots) or at a wall, there from
## the first wave (RunDirector, WaveDirector.adopt). His aura is the healer's
## (§8як.18, Support.aura_tick: every other enemy in it heals support/aura_heal
## 4 % of its most a second and rages +support/aura_rage 25 %; two auras on one
## as one; no armour) but huge - `fused/aura_radius` 13.5 m (§8ял.7, the author
## after task 30: «увеличить радиус раза в полтора» - was 9), its thin pulsing red
## ring on the floor (AuraLook). Target number one: health `fused/hp` 100; his
## death pops the aura (Support.pop_aura: the rage off, those in it frozen
## support/death_stun 0.5 s, the ring's burst). His close blow stays (`fused/strike`
## 1; 0 none): an arc of `fused/arc_deg` 120° and `fused/reach` 3 m every
## `fused/period` 3 s while the hero is near (blow to blow, as the press: the
## telegraph inside the period - the lead, QA's question): its telegraph
## `fused/warn` 0.9 s (a red sector on the floor), then `fused/damage` 25 and a
## push. Neither pushed nor grabbed; the drum's shot hits him as anyone, and an
## enemy thrown into him `fused/throw_scale` x2 (the answer is a throw). He holds
## the room while it fights: after its last wave his machine stalls, his aura
## goes out and he goes limp, switched off (power_off, WaveDirector lets the
## room clear). Never an elite.
## His look (task 28, §5): his own model on its cart (FusedLook: the cart along
## its rail, his torso turning to the hero, his claw on the left); its body the
## author's table's (§3: 1.7 m, radius 0.55 - the cart 1.05 m wide, the hero not
## in it). Without it, the old: a capsule waist-deep in a server cabinet on a
## cart, a manipulator for his arm.
class_name Fused
extends Enemy

## Its aura popped (his death): where, who were in it (as Support's).
signal aura_popped(at: Vector3, members: Array[Enemy])

const ROLE := &"fused"
const TUNING: Dictionary[StringName, float] = {
	&"fused/hp": 100.0,
	&"fused/reach": 3.0,
	&"fused/arc_deg": 120.0,
	&"fused/period": 3.0,
	&"fused/warn": 0.9,
	&"fused/damage": 25.0,
	&"fused/knockback": 6.0,
	&"fused/throw_scale": 2.0,
	## He swings only with the hero this much past his reach at most.
	&"fused/wake": 1.5,
	## §8як.9 (the author, question 41): the workshops' healer - his aura's reach;
	## §8ял.7 ×1.5 (was 9).
	&"fused/aura_radius": 13.5,
	## His close blow: 1 on, 0 none.
	&"fused/strike": 1.0,
	## Rules §8ян.3, task 33.2 (FusedRegroup): his aura empty this long (s, 0 never) - he grows out
	## nearer the fight, no nearer the hero than regroup_hero_min (m), once in
	## regroup_every (s); down and up regroup_sink (s) each.
	&"fused/regroup_sec": 4.0,
	&"fused/regroup_every": 8.0,
	&"fused/regroup_hero_min": 5.0,
	&"fused/regroup_sink": 0.4,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"fused/damage"]
## The second share of a thrown enemy's blow (its tag: no third).
const THROW_TAG := &"fused_throw"
## §8яа.8: a knocked body this near beyond the two bodies hits him.
const KNOCK_REACH := 0.3
const CABINET := "server_cabinet"
const ARM := "manipulator_arm"
const LIMP_TILT := 0.45
## His cart under the cabinet (the stand-in's).
const CART_HIGH := 0.18
const REGROUP := preload("res://enemies/fused_regroup.gd")
## §8як.9: his place at a wall (the generator's, Workforce, and his regrowth's) - this far off it, tried
## every WALL_STEP along it.
const WALL_OFF := 1.0
const WALL_STEP := 1.0

## Blows struck (tests); switched off after the last wave.
var strikes: int = 0
## §8яа.8: the knocked bodies that hit him this flight (instance ids).
var _knocked_in: Dictionary[int, bool] = {}
var powered: bool = true
var _period_left: float = 0.0
var _warn_left: float = -1.0
var _aim: Vector3 = Vector3.FORWARD
var _zone: PackedVector2Array = PackedVector2Array()
var telegraph: Telegraph
## §8як.9: who his aura covered at its last tick (the look, the run log, his
## death's pop), the health it gave and the enemy-seconds it held (as Support's).
var aura_members: Array[Enemy] = []
var healed_total: float = 0.0
var held_sec: float = 0.0
## His aura's ring on the floor (AuraLook.RING_NAME).
var _ring: MeshInstance3D
## Task 33.2: his move nearer the fight when his aura holds no one.
var regroup: REGROUP


func _init() -> void:
	role = ROLE


## The places along the room's walls he is tried at, unchecked: WALL_OFF in, WALL_STEP apart - both walls
## across x first, then the side walls along z.
static func wall_line(layout: RoomLayout) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var room := layout.bounds().grow(-WALL_OFF)
	var x := room.position.x
	while x <= room.end.x:
		out.append(Vector2(x, room.position.y))
		out.append(Vector2(x, room.end.y))
		x += WALL_STEP
	var z := room.position.y + WALL_STEP
	while z < room.end.y:
		out.append(Vector2(room.position.x, z))
		out.append(Vector2(room.end.x, z))
		z += WALL_STEP
	return out


func _ready() -> void:
	super._ready()
	separation_enabled = false
	knockback_scale = 0.0
	# Plan 26 (QA's trace of seed 204): grown into its machine - no step of its
	# own, a body pressed into it pushed out by its own move (Enemy.rooted).
	rooted = true
	telegraph = make_telegraph()
	regroup = REGROUP.new(self)
	_period_left = tune(&"fused/period") * 0.5
	_dress()
	# §8як.9: his aura's ring (AuraLook), cut to the room's floor.
	_ring = AuraLook.ring_of(self)
	var room := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if room != null and room.layout != null:
		AuraLook.clip(_ring, room.layout, room.global_position)


## Task 47.7: its aura's loop on.
var _aura_heard: bool = false


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	super._physics_process(delta)
	aura_members.clear()
	var on := has_aura()
	# Task 47.7 (No. 75): its aura's hum while it holds.
	if on != _aura_heard:
		_aura_heard = on
		Events.sfx_loop.emit(&"fused_aura_loop", self, on)
	if on:
		var given := Support.aura_tick(self, aura_radius(), aura_members, delta)
		healed_total += given.x
		held_sec += given.y
	if _ring != null:
		_ring.visible = on


## §8як.9: his aura acts while he lives and his machine runs (powered) - not
## stunned (the drum's stun, as the healer's).
func has_aura() -> bool:
	return powered and health != null and not health.is_dead() and _takes_space() and not is_stunned() and not (regroup != null and regroup.moving())


## His aura's reach (m).
func aura_radius() -> float:
	return tune(&"fused/aura_radius")


## How many his aura covers now.
func aura_count() -> int:
	return aura_members.size()


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"fused/hp")


## Never pushed (rules §8т.2).
func push_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func apply_knockback(_impulse: Vector3) -> void:
	pass


## Never an elite (§8т.5).
func make_elite() -> void:
	pass


## True while his strike is telegraphed.
func is_winding_up() -> bool:
	return _warn_left >= 0.0


## Seconds of the telegraph left; 0 outside it.
func windup_left() -> float:
	return maxf(_warn_left, 0.0)


func is_winding() -> bool:
	return is_winding_up() or windup_left() > 0.0


## His sector now (world XZ points), as the telegraph draws it.
func zone() -> PackedVector2Array:
	return _zone


func _tick(delta: float) -> void:
	move_velocity = Vector3.ZERO
	if not powered:
		return
	# Task 33.2: under way nearer the fight - nothing else of his.
	if regroup != null and regroup.tick(delta):
		return
	_take_knocked()
	if _warn_left >= 0.0:
		_warn_left -= delta
		if _warn_left < 0.0:
			_strike()
		return
	_period_left -= delta
	if tune(&"fused/strike") < 0.5:
		if has_live_target():
			face(direction_to_target())
		return
	if _period_left > 0.0 or not has_live_target():
		if has_live_target():
			face(direction_to_target())
		return
	if distance_to_target() > tune(&"fused/reach") + tune(&"fused/wake"):
		_period_left = 0.2
		return
	# Blow to blow `fused/period`: the telegraph's seconds are in it.
	_period_left = maxf(tune(&"fused/period") - tune(&"fused/warn"), 0.0)
	_aim = direction_to_target()
	face(_aim)
	var outline := Telegraph.sweep_outline(global_position, _aim, tune(&"fused/reach"), deg_to_rad(tune(&"fused/arc_deg")) * 0.5, 0.0)
	_zone = PackedVector2Array()
	for point in outline:
		_zone.append(Vector2(point.x, point.z))
	telegraph.show_polygon(outline)
	_warn_left = tune(&"fused/warn")
	Events.sfx.emit(&"fused_windup", global_position)  # Task 47.7, No. 76.


func _strike() -> void:
	Events.sfx.emit(&"fused_strike", global_position)  # Task 47.7, No. 77.
	_warn_left = -1.0
	telegraph.clear()
	strikes += 1
	for found in player_hurtboxes_near(global_position, tune(&"fused/reach")):
		var centre := Vector2(found.global_position.x, found.global_position.z)
		if not Geometry2D.is_point_in_polygon(centre, _zone):
			continue
		found.take_hit(HitInfo.make(tune(&"fused/damage"), HitInfo.KIND_AREA, self, _aim, tune(&"fused/knockback")))


## Stunned or the like: his strike in the telegraph is dropped.
func _interrupt() -> void:
	_warn_left = -1.0
	if telegraph != null:
		telegraph.clear()


## Rules §8яа.8 (task 22): an enemy knocked into him by the strong strike slams
## into him as into a wall - its own wall's blow - and he takes the wall's blow
## `fused/throw_scale` times (x2; the wall's blow by its speed, §8яш.1), once a flight.
func _take_knocked() -> void:
	var body := Enemy.knocked_into(self, body_radius, KNOCK_REACH)
	for id: int in _knocked_in.keys():
		var other := instance_from_id(id) as Enemy
		if other == null or not other.is_knocked():
			_knocked_in.erase(id)
	if body == null or _knocked_in.has(body.get_instance_id()) or health == null or health.is_dead():
		return
	_knocked_in[body.get_instance_id()] = true
	# §8яш.1 (task 64.10): the wall's blow by the speed it came at him.
	var speed := body.knockback_velocity().dot(Flat.of(global_position - body.global_position).normalized())
	var amount: float = body._flight.slam_amount(speed) * maxf(tune(&"fused/throw_scale"), 0.0)
	var source := body.pushed_by()
	var hit := PlayerDamage.hit(amount, HitInfo.KIND_THROW, source, Flat.of(global_position - body.global_position).normalized(), 0.0, THROW_TAG) if source != null else HitInfo.make(amount, HitInfo.KIND_THROW, null, Vector3.ZERO, 0.0, THROW_TAG)
	hurtbox.take_hit(hit)
	body.slam_into_wall(Flat.of(body.global_position - global_position).normalized())


## §8т.7: an enemy thrown into him hits him `fused/throw_scale` times - the
## blow again, once.
func _on_hit_taken(hit: HitInfo) -> void:
	if hit.kind != HitInfo.KIND_THROW or hit.tag == THROW_TAG or health == null or health.is_dead():
		return
	var more := tune(&"fused/throw_scale") - 1.0
	if more <= 0.0:
		return
	health.apply_hit(HitInfo.make(hit.amount * more, HitInfo.KIND_THROW, hit.source, Vector3.ZERO, 0.0, THROW_TAG))


## §8як.9: his death pops his aura (Support.pop_aura: as the healer's).
func _on_died(hit: HitInfo) -> void:
	var at := global_position
	var popped := Support.pop_aura(self, aura_members, aura_radius())
	aura_popped.emit(at, popped)
	if _ring != null:
		_ring.visible = false
	super._on_died(hit)


## §8т.7: the room's last wave is down - his machine stalls, his aura goes out
## (§8як.9), he goes limp: switched off, in nobody's way of the fight (no
## hurtbox), not counted.
func power_off() -> void:
	if not powered:
		return
	powered = false
	Events.sfx.emit(&"fused_death", global_position)  # Task 47.7, No. 79: its machine stalls.
	if regroup != null:
		regroup.cancel()
	aura_members.clear()
	if _ring != null:
		_ring.visible = false
	_interrupt()
	stop()
	if hurtbox != null:
		hurtbox.set_deferred(&"monitorable", false)
	# His own model bows its torso on the cart (FusedLook); the capsule tilts whole.
	if visual != null and not _has_look_model():
		visual.rotation.x = -LIMP_TILT


func _has_look_model() -> bool:
	var look := visual.get_node_or_null(^"Look") as CharacterVisual if visual != null else null
	return look != null and look.has_model()


func is_active() -> bool:
	return powered and super.is_active()


## The cabinet he grew into round his waist, the manipulator for his right arm.
func _dress() -> void:
	if visual == null or _has_look_model():
		return
	# §8як.9: on the cart of his rail.
	var cart := MeshInstance3D.new()
	cart.name = "Cart"
	var deck := BoxMesh.new()
	deck.size = Vector3(1.05, CART_HIGH, 1.05)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = EnvTargets.COLOR_FRAME
	steel.metallic = 0.6
	steel.roughness = 0.45
	deck.material = steel
	cart.mesh = deck
	cart.position = Vector3(0.0, CART_HIGH * 0.5, 0.05)
	visual.add_child(cart)
	var cabinet := EnvTarget._model(CABINET, Vector3(1.0, 1.0, 1.0))
	if cabinet != null:
		cabinet.name = "Cabinet"
		cabinet.position = Vector3(0.0, CART_HIGH, 0.05)
		visual.add_child(cabinet)
	var arm := EnvTarget._model(ARM, Vector3(0.45, 0.75, 0.8))
	if arm != null:
		arm.name = "Arm"
		arm.position = Vector3(0.45, 1.0 + CART_HIGH, -0.2)
		visual.add_child(arm)
