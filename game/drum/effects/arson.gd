## «Керогаз» (rules §8яб.4, §3а): a canister thrown at the aim point (throw_flight.gd), in the air
## `mod/canister_flight` s; down it hits the one in its pool nearest its landing for `module/arson/hit` - a body once a
## shot (§8яяг) - and bursts into a pool of fire `mod/canister_radius` m round its landing that burns who stands in it
## every `module/arson/tick_sec` while `module/arson/sec` lasts - in several at once from the strongest alone, no
## oftener than one pool ticks - and one it burnt who leaves it burns on (`module/arson/afterburn_dps` for
## `module/arson/afterburn_sec`, in ticks of `mod/arson_tick_sec`). Its numbers: ModuleDb.PRESET_TUNING. A new room puts
## its fire out. Its look: throw_look.gd, fire_pool_look.gd, ChamberFx.
## Its own passives turn it by the words (§8яяг) WIDE - its pools this many times as wide; TWO - a second canister this
## many metres past the first; FOLLOW - the pool landed last creeps after the hero this fast, m/s; MIRE - those in its
## pools run at this share of their speed. It says LAID of a pool that lies, OUT of one that burnt out, IN_FIRE each step
## the hero stands in one.
extends ModuleEffect

const THROWS := preload("res://drum/throw_flight.gd")
const POOL_LOOK := preload("res://drum/fire_pool_look.gd")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const CREEP := preload("res://drum/pool_creep.gd")
const MIRE_LOOK := preload("res://drum/mire_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"mod/canister_flight": 0.5,
	&"mod/canister_radius": 2.0,
	&"mod/arson_tick_sec": 0.25,
}
## Its metres «Дальнобой» and an overclock lengthen (docs/engineering.md §14 П9).
const KNOB_TRAITS: Dictionary[StringName, StringName] = {&"mod/canister_radius": Knob.REACH}
## What it throws (its landing's kind, ModuleEffect.landed).
const THROW_KIND := &"canister"
## Its pool burning (SfxPlayer).
const BURN_SOUND := &"arson_fire"
## The pool fades out over its last this many seconds.
const FADE_SEC := 0.3
const LAID := &"laid"
const WIDE := &"wide"
const TWO := &"two"
const FOLLOW := &"follow"
const MIRE := &"mire"
const OUT := &"out"
const IN_FIRE := &"in_fire"
## A second canister lands this short of a wall on its way, on a floor clear this far round it.
const WALL_SHORT := 0.4
## The mire holds this long after its last step: gone as one steps out.
const MIRE_SEC := 0.1
## A second canister is this far ahead of the first in its flight.
const TWO_AHEAD_SEC := 0.05
## Ticks and times meet within this.
const EPSILON := 0.000001

## The canisters in the air, the pools burning, the ones burning on after the fire (by their instance id).
var _throws: Array[THROWS.Thrown] = []
var _zones: Array[FireZone] = []
var _afterburn: Dictionary[int, Burn] = {}
## His fire's time (advance), and when each body (its instance id) last burnt in a pool.
var _clock: float = 0.0
var _burnt_at: Dictionary[int, float] = {}
## The pool that creeps after the hero (FOLLOW) - the last landed, no other after it - and its way.
var _creeper: FireZone
var _creep: CREEP


## A pool of fire: who stands within `radius` of `origin` burns each `tick_sec` while it lives. Its shot strikes.
class FireZone:
	extends Node3D

	var shot: Shot
	var origin: Vector3 = Vector3.ZERO
	var radius: float = 0.0
	var life: float = 0.0
	var tick_sec: float = 0.0
	## When it was laid, by the effect's clock.
	var laid_at: float = 0.0
	var age: float = 0.0
	var next_tick_at: float = 0.0
	var ticks: int = 0
	var tick_damage: float = 0.0
	## Rules §3а: one burnt by the zone who leaves it burns on (0: no afterburn).
	var afterburn_dps: float = 0.0
	var afterburn_sec: float = 0.0
	var look: POOL_LOOK.Pool
	## Its tongues over it (their own place in the world).
	var flames: Node3D
	## The body its canister hit (its instance id); 0 nobody.
	var hit_id: int = 0

	## True when `point` (world, any height) is in the pool.
	func covers(point: Vector3) -> bool:
		return Vector3(point.x - origin.x, 0.0, point.z - origin.z).length() <= radius

	## Its burn a second.
	func heat() -> float:
		return tick_damage / tick_sec


## One burning on after the fire: held as a Variant (it may be freed since; a typed variable must not take it).
class Burn:
	extends RefCounted
	var enemy: Variant
	var shot: Shot
	var left: float = 0.0
	var dps: float = 0.0
	var acc: float = 0.0


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func cast(shot: Shot) -> void:
	var first := _throw(shot)
	if shot.shaped(TWO) > 0.0:
		var second := _throw(shot)
		second.to = _second_spot(shot, first.to, shot.shaped(TWO))
		# Down a step before the first: the last landed, the one that creeps (FOLLOW), is the one at the aim.
		second.age += TWO_AHEAD_SEC


func _throw(shot: Shot) -> THROWS.Thrown:
	var thrown := THROWS.Thrown.launch(shot, THROW_KIND, shot.tune(&"mod/canister_flight", TUNING[&"mod/canister_flight"]), false)
	_throws.append(thrown)
	return thrown


## The radius of the pools of `shot` (WIDE on its metres).
static func radius_of(shot: Shot) -> float:
	return shot.tune(&"mod/canister_radius", TUNING[&"mod/canister_radius"]) * maxf(shot.shaped(WIDE), 1.0)


func advance(delta: float) -> void:
	_clock += delta
	_crawl(delta)
	_advance_zones(delta)
	_advance_afterburn(delta)
	for index: int in range(_throws.size() - 1, -1, -1):
		var thrown := _throws[index]
		if not thrown.step(delta):
			continue
		_throws.remove_at(index)
		_land(thrown)


## Its fire goes out, a canister in the air with it (the burning on goes on).
func new_room() -> void:
	for thrown: THROWS.Thrown in _throws:
		if is_instance_valid(thrown.node):
			thrown.node.queue_free()
	_throws.clear()
	for zone: FireZone in _zones:
		if is_instance_valid(zone):
			zone.queue_free()
	_zones.clear()
	_burnt_at.clear()


## Each canister in the air its pool's circle at its landing with the hero's point; each pool burning its rim.
func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for thrown: THROWS.Thrown in _throws:
		thrown.add_mark(out, radius_of(thrown.shot))
	for zone: FireZone in _zones:
		if is_instance_valid(zone) and zone.radius > 0.0:
			var fade := clampf((zone.life - zone.age) / FADE_SEC, 0.0, 1.0)
			out.append({"kind": AIM_SHAPE.RING, "at": zone.origin, "radius": zone.radius, "fill": false, "alpha": fade, "pool": true})
	return out


## Down: the canister bursts into its pool.
func _land(thrown: THROWS.Thrown) -> void:
	landed.emit(THROW_KIND, thrown.to)
	if is_instance_valid(thrown.node):
		thrown.node.queue_free()
	# §8яд.5в: the canister bursts - its shards, a gulp of heat, sparks.
	ChamberFx.canister_burst(thrown.shot.stage, thrown.to)
	_pool(thrown.shot, thrown.to)


## §8яб.4: the pool at `at` - its radius and its fire's numbers by `shot` (its metres, its scale).
func _pool(shot: Shot, at: Vector3) -> void:
	var zone := FireZone.new()
	zone.name = "FirePool"
	zone.shot = shot
	zone.laid_at = _clock
	zone.origin = Shot.flat(at)
	zone.radius = radius_of(shot)
	zone.life = _preset(shot, &"module/arson/sec")
	zone.tick_sec = maxf(_preset(shot, &"module/arson/tick_sec"), 0.01)
	zone.tick_damage = _preset(shot, &"module/arson/tick_damage") * shot.scale
	zone.afterburn_dps = _preset(shot, &"module/arson/afterburn_dps") * shot.scale
	zone.afterburn_sec = _preset(shot, &"module/arson/afterburn_sec")
	zone.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	zone.look = POOL_LOOK.Pool.dress(zone, zone.radius, shot.shaped(MIRE) > 0.0)
	shot.stage.add_child(zone)
	Events.sfx_loop.emit(BURN_SOUND, zone, true)  # Gone with it.
	zone.flames = ChamberFx.flames(zone, zone.origin, zone.radius, zone.life)
	_place(zone, zone.origin)
	_zones.append(zone)
	_creeper = zone if shot.shaped(FOLLOW) > 0.0 else null
	_creep = CREEP.new()
	shot.say(LAID, zone.origin)
	_canister_hit(zone)
	_burn_due(zone)


## §8яяг: the canister that laid `zone` hits the one in it nearest its landing, of those no canister of its shot has
## hit: the fire alone barely takes from one who walks off, and a second canister must not double the blow on one body.
func _canister_hit(zone: FireZone) -> void:
	var shot := zone.shot
	var nearest: Actor = null
	var best := INF
	for enemy: Actor in shot.targets():
		var far := Shot.flat(enemy.global_position).distance_to(zone.origin)
		if far < best and zone.covers(enemy.global_position) and not _canister_took(shot, enemy):
			nearest = enemy
			best = far
	if nearest == null:
		return
	zone.hit_id = nearest.get_instance_id()
	var way := (Shot.flat(nearest.global_position) - zone.origin).normalized()
	shot.strike(nearest, _preset(shot, &"module/arson/hit"), way, 0.0)


## A canister of `shot` has hit `enemy` already (its pool still burns: they land together).
func _canister_took(shot: Shot, enemy: Actor) -> bool:
	return _zones.any(func(zone: FireZone) -> bool:
		return is_instance_valid(zone) and zone.shot == shot and zone.hit_id == enemy.get_instance_id())


## `zone` lies at `at` now, its look with it.
func _place(zone: FireZone, at: Vector3) -> void:
	zone.origin = at
	zone.global_transform = Transform3D(Basis.IDENTITY, at + Vector3(0.0, Shot.TRACES.TRACE_HEIGHT, 0.0))
	zone.flames.global_position = Vector3(at.x, ChamberFx.FLOOR_Y, at.z)


## The pool landed last creeps after the hero (FOLLOW).
func _crawl(delta: float) -> void:
	if not is_instance_valid(_creeper) or not _creeper.shot.is_live():
		return
	var shot := _creeper.shot
	var arena := shot.arena()
	_place(_creeper, _creep.step(_creeper.origin, shot.from(), arena.nav if arena != null else null, shot.shaped(FOLLOW), delta))
	_creep.scorch(_creeper.get_parent(), _creeper.origin, _creeper.radius)


## What its pool does this step beyond the burn: the hero in it told of (IN_FIRE), the enemies in it held back (MIRE).
func _touch(zone: FireZone) -> void:
	var shot := zone.shot
	if shot.is_live() and zone.covers(shot.from()):
		shot.say(IN_FIRE, zone.origin)
	var pace := shot.shaped(MIRE)
	if pace <= 0.0:
		return
	for enemy in shot.targets():
		if zone.covers(enemy.global_position):
			enemy.slow(MIRE_SEC, pace)
			if enemy.is_slowed():
				MIRE_LOOK.on(enemy)


## Where the second canister of `shot` lands, `far` m past the first at `first`: along the throw; a wall, a thing or a
## pit there - to a side of the first; no room anywhere - as far as there is.
func _second_spot(shot: Shot, first: Vector3, far: float) -> Vector3:
	var ahead := Shot.flat(first) - shot.from()
	ahead = ahead.normalized() if ahead.length() > Shot.POINT_BLANK else shot.aim()
	var side := Vector3(-ahead.z, 0.0, ahead.x)
	var arena := shot.arena()
	var best := first
	for way: Vector3 in [ahead, side, -side]:
		var spot := _short_of_walls(shot, first, first + way * far)
		var free := arena == null or arena.layout == null or arena.layout.is_free(Vector2(spot.x, spot.z), WALL_SHORT)
		if free and spot.distance_to(first) >= far - EPSILON:
			return spot
		if free and spot.distance_to(first) > best.distance_to(first):
			best = spot
	return best


static func _short_of_walls(shot: Shot, from: Vector3, to: Vector3) -> Vector3:
	var up := Vector3(0.0, Shot.LINE_HEIGHT, 0.0)
	var hit := shot.hero.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, to + up, Layers.WORLD))
	if hit.is_empty():
		return to
	var at: Vector3 = hit["position"]
	return from.move_toward(to, maxf(Shot.flat(at - from).length() - WALL_SHORT, 0.0))


## The last pool of `shot` is out and no canister of it is in the air: the shot is over.
func _end_if_last(shot: Shot, at: Vector3) -> void:
	if _zones.any(func(zone: FireZone) -> bool: return is_instance_valid(zone) and zone.shot == shot):
		return
	if not _throws.any(func(thrown: THROWS.Thrown) -> bool: return thrown.shot == shot):
		shot.finish(at)


func _advance_zones(delta: float) -> void:
	for i: int in range(_zones.size() - 1, -1, -1):
		var zone := _zones[i]
		if not is_instance_valid(zone):
			_zones.remove_at(i)
			continue
		zone.age += delta
		_touch(zone)
		_burn_due(zone)
		var left := zone.life - zone.age
		if left <= EPSILON:
			_zones.remove_at(i)
			zone.queue_free()
			zone.shot.say(OUT, zone.origin)
			_end_if_last(zone.shot, zone.origin)
		elif left < FADE_SEC:
			zone.look.fade(left, FADE_SEC)


## Every tick that has come due by the zone's age: at 0 (the pool laid), then every `tick_sec` while the zone lives;
## each the same burn (§3а: its tick_damage has the shot's scale once). A body in several pools burns from one of them.
func _burn_due(zone: FireZone) -> void:
	var shot := zone.shot
	while zone.next_tick_at <= zone.age + EPSILON and zone.next_tick_at < zone.life - EPSILON:
		var at := zone.laid_at + zone.next_tick_at
		zone.next_tick_at += zone.tick_sec
		zone.ticks += 1
		for enemy: Actor in shot.targets():
			if _pool_burning(enemy) != zone:
				continue
			# Passed from one pool to another, it still burns no oftener than one ticks.
			if at < _burnt_at.get(enemy.get_instance_id(), -INF) + zone.tick_sec - EPSILON:
				continue
			_burnt_at[enemy.get_instance_id()] = at
			_burn(shot, enemy, zone.tick_damage)
			if zone.afterburn_sec > 0.0 and not HouseGuard.against(enemy, shot.id):
				var burn := Burn.new()
				burn.enemy = enemy
				burn.shot = shot
				burn.left = zone.afterburn_sec
				burn.dps = zone.afterburn_dps
				_afterburn[enemy.get_instance_id()] = burn


## The pool `enemy` burns in: the hottest of those it stands in, the first laid of equals; null out of every one.
func _pool_burning(enemy: Actor) -> FireZone:
	var out: FireZone = null
	for zone: FireZone in _zones:
		if is_instance_valid(zone) and zone.covers(enemy.global_position) and (out == null or zone.heat() > out.heat() + EPSILON):
			out = zone
	return out


## Burning on after the fire (rules §3а): out of every pool, `dps` in ticks of `mod/arson_tick_sec` until the time
## is out; back in a pool, the pool burns it instead.
func _advance_afterburn(delta: float) -> void:
	for key: int in _afterburn.keys():
		var burn: Burn = _afterburn[key]
		var held: Variant = burn.enemy
		if not is_instance_valid(held) or not burn.shot.targets().has(held):
			_afterburn.erase(key)
			continue
		var enemy := held as Actor
		if _pool_burning(enemy) != null:
			continue
		var tick := maxf(burn.shot.tune(&"mod/arson_tick_sec", TUNING[&"mod/arson_tick_sec"]), 0.01)
		burn.acc += minf(delta, burn.left)
		burn.left -= delta
		while burn.acc >= tick - EPSILON:
			burn.acc -= tick
			_burn(burn.shot, enemy, burn.dps * tick)
		if burn.left <= EPSILON:
			_afterburn.erase(key)


## A burn of `amount` (its pool's scale in it already) on `enemy`: the shot's blow without the shot's scale again.
func _burn(shot: Shot, enemy: Actor, amount: float) -> void:
	shot.strike_scaled(enemy, amount)


func _preset(shot: Shot, key: StringName) -> float:
	return shot.tune(key, ModuleDb.PRESET_TUNING[key])
