## Task 83.2 (rules §8яяа.2): the Zone's rules - its invisible anomalies (zone_plan.gd
## lays them), the hero in them, the nuts.
## The author: «аномалия убивает с 2-х раз». The hero in an anomaly (his middle in its
## round): `zone/damage` of his most health - a bit over half - past his armour
## («Броня»), «Защита», the casing and the dash's i-frames (pierce()); with the
## upgrades it still kills in two. Then the anomaly rests `zone/rearm` s. Each kind more:
##   «мясорубка» (meat) - pushes him out, `zone/push` m/s;
##   «жарка» (fry) - sets him on fire: `zone/burn_ticks` ticks of `zone/burn` of his most
##     health every `zone/burn_tick` s (3 x 4 % - a fry and its fire never kill from full);
##   «трамплин» (spring) - throws him `zone/throw` m/s, aside of his way.
## The nuts, endless: E (`interact`; no pickup in the Zone) throws one along his aim
## `zone/nut_range` m in `zone/nut_sec` s, one per `zone/nut_cooldown` s. A nut over an
## anomaly ends by its kind - thrown aside (spring), burnt (fry), gone (meat) - and the
## anomaly lights for `zone/lit_sec` s (ZoneLook.LIT); a nut that lands on clear floor
## stays there, a mark (the last `zone/nuts_kept`). The hero in one lights it too.
## The drum and the fists work as anywhere; nobody to hit. stop() (the hero's death
## caught, the room left) ends the hits; a room that is no Zone frees it.
## No class_name: preload("res://run/easter/zone_field.gd").
extends Node3D

## An anomaly acted on the hero (`kind`, its index).
signal struck(kind: StringName, index: int)
## A nut found anomaly `index`.
signal nut_found(kind: StringName, index: int)

const PLAN := preload("res://run/easter/zone_plan.gd")
const LOOK := preload("res://run/easter/zone_look.gd")
const ROOM := preload("res://rooms/zone_room.gd")
const TUNING: Dictionary[StringName, float] = {
	## The share of the hero's most health an anomaly takes (two kill: «убивает с 2-х раз»).
	&"zone/damage": 0.55,
	&"zone/rearm": 1.2,
	&"zone/push": 8.0,
	&"zone/throw": 18.0,
	&"zone/burn": 0.04,
	&"zone/burn_tick": 1.0,
	&"zone/burn_ticks": 3.0,
	&"zone/nut_range": 6.0,
	&"zone/nut_sec": 0.55,
	&"zone/nut_cooldown": 0.35,
	&"zone/lit_sec": 5.0,
	&"zone/nuts_kept": 20.0,
}
const NUT_FROM := 1.0
const NUT_REST := 0.05
const GRAVITY := 9.8
## A nut's end: how long it lasts by kind (s); the spring's throw (m/s aside, up).
const END_SEC: Dictionary[StringName, float] = {&"meat": 0.25, &"fry": 0.3, &"spring": 1.0}
const TOSS_ASIDE := 7.0
const TOSS_UP := 4.5
const WARM_FRAMES := 3

enum Nut { FLYING, LYING, ENDING }

var anomalies: Array[Dictionary] = []
var hero: Node3D
var stopped: bool = false
var _rearm: PackedFloat32Array = PackedFloat32Array()
var _lit: PackedFloat32Array = PackedFloat32Array()
var _discs: Array[MeshInstance3D] = []
## Each nut: {node, state, velocity, left, kind}.
var _nuts: Array[Dictionary] = []
var _nut_wait: float = 0.0
var _burn_ticks: int = 0
var _burn_left: float = 0.0
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()
var _warm: Node3D
var _warm_frames: int = 0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	PLAN.register()


## The field of `layout` (the Zone) for `seed`, `p_hero` walking it.
func setup(layout: RoomLayout, seed: int, p_hero: Node3D) -> void:
	name = "ZoneField"
	hero = p_hero
	_rng.seed = hash([seed, &"zone_field"])
	anomalies = PLAN.make(layout, seed)
	_rearm.resize(anomalies.size())
	_lit.resize(anomalies.size())
	for anomaly in anomalies:
		_discs.append(LOOK.disc(self, anomaly["at"], float(anomaly["radius"])))
	LOOK.grass(self, layout, seed)
	_warm = LOOK.warm(self)


func _physics_process(delta: float) -> void:
	var arena := get_parent() as Arena
	if arena != null and (arena.layout == null or arena.layout.id != ROOM.ZONE_ID):
		_end_burn()
		queue_free()
		return
	_time += delta
	if is_instance_valid(_warm):
		_warm_frames += 1
		if _warm_frames >= WARM_FRAMES:
			_warm.queue_free()
	_nut_wait = maxf(_nut_wait - delta, 0.0)
	for index in anomalies.size():
		_rearm[index] = maxf(_rearm[index] - delta, 0.0)
		if _lit[index] > 0.0:
			_lit[index] = maxf(_lit[index] - delta, 0.0)
			LOOK.set_lit(_discs[index], minf(_lit[index], 1.0))
	if Input.is_action_just_pressed(&"interact") and is_instance_valid(hero) and hero.has_method(&"get_aim_direction"):
		throw_nut(hero.call(&"get_aim_direction"))
	_tick_nuts(delta)
	_tick_hero()
	_tick_burn(delta)


## A nut thrown from the hero along `direction` (flat); false while the last one's pause lasts.
func throw_nut(direction: Vector3) -> bool:
	if _nut_wait > 0.0 or not is_instance_valid(hero):
		return false
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() < 0.01:
		return false
	_nut_wait = tuned(&"zone/nut_cooldown")
	var time := maxf(tuned(&"zone/nut_sec"), 0.1)
	var speed := tuned(&"zone/nut_range") / time
	var rise := (NUT_REST - NUT_FROM + 0.5 * GRAVITY * time * time) / time
	var node := LOOK.nut()
	add_child(node)
	node.global_position = Vector3(hero.global_position.x, NUT_FROM, hero.global_position.z)
	_nuts.append({"node": node, "state": Nut.FLYING, "velocity": flat.normalized() * speed + Vector3.UP * rise, "left": 0.0, "kind": &""})
	Events.sfx.emit(&"throw", hero.global_position)
	_keep_nuts()
	return true


## True while anomaly `index` is lit.
func is_lit(index: int) -> bool:
	return index >= 0 and index < _lit.size() and _lit[index] > 0.0


## The seconds anomaly `index` stays lit.
func lit_left(index: int) -> float:
	return _lit[index] if index >= 0 and index < _lit.size() else 0.0


## The nuts there now (flying, lying, ending).
func nut_count() -> int:
	return _nuts.size()


## The hits end (the hero's death caught, the room left); his fire goes out.
func stop() -> void:
	stopped = true
	_end_burn()


## Anomaly `index` lit for `zone/lit_sec`.
func light(index: int) -> void:
	_lit[index] = tuned(&"zone/lit_sec")
	LOOK.set_lit(_discs[index], 1.0)


## `amount` off `health` past its armour, its owner's say (`pre_hit`: «Защита», the
## casing) and its i-frames; true when it landed. The armour is kept as it was.
static func pierce(health: Health, hit: HitInfo) -> bool:
	if health == null or health.is_dead():
		return false
	var armor := health.armor
	var shielded := health.invulnerable
	hit.true_damage = true
	health.armor = 0.0
	health.invulnerable = false
	var landed := health.apply_hit(hit)
	health.armor = armor
	if not health.invulnerable:
		health.invulnerable = shielded
	return landed


func _tick_hero() -> void:
	if stopped or not is_instance_valid(hero):
		return
	var local := to_local(hero.global_position)
	var at := Vector2(local.x, local.z)
	var index := PLAN.at_point(anomalies, at)
	if index < 0 or _rearm[index] > 0.0:
		return
	_strike(index, at)


func _strike(index: int, at: Vector2) -> void:
	var anomaly: Dictionary = anomalies[index]
	var kind: StringName = anomaly["kind"]
	_rearm[index] = tuned(&"zone/rearm")
	light(index)
	var health := _health()
	if health == null:
		return
	var out := at - (anomaly["at"] as Vector2)
	var away := Vector3(out.x, 0.0, out.y).normalized() if out.length() > 0.05 else Vector3.BACK
	var push := tuned(&"zone/push")
	if kind == PLAN.SPRING:
		# Aside of his way: a quarter turn either side of the way out of the round.
		away = away.rotated(Vector3.UP, PI * 0.5 * (1.0 if _rng.randf() < 0.5 else -1.0))
		push = tuned(&"zone/throw")
	elif kind == PLAN.FRY:
		push *= 0.5
	var hit := HitInfo.make(health.max_hp * tuned(&"zone/damage"), HitInfo.KIND_AREA, self, away, push, StringName("anomaly_%s" % kind))
	LOOK.struck(kind, hero.global_position)
	struck.emit(kind, index)
	pierce(health, hit)
	if stopped:
		return
	if kind == PLAN.FRY:
		_burn_ticks = roundi(tuned(&"zone/burn_ticks"))
		_burn_left = tuned(&"zone/burn_tick")


func _tick_burn(delta: float) -> void:
	if _burn_ticks <= 0:
		return
	if stopped:
		_end_burn()
		return
	LOOK.burn(hero, true, _time)
	_burn_left -= delta
	if _burn_left > 0.0:
		return
	_burn_ticks -= 1
	_burn_left = tuned(&"zone/burn_tick")
	var health := _health()
	if health != null:
		pierce(health, HitInfo.make(health.max_hp * tuned(&"zone/burn"), HitInfo.KIND_AREA, self, Vector3.ZERO, 0.0, &"anomaly_fire"))
	if _burn_ticks <= 0:
		_end_burn()


func _end_burn() -> void:
	_burn_ticks = 0
	LOOK.burn(hero, false, _time)


func _tick_nuts(delta: float) -> void:
	var half := Vector2.INF
	var arena := get_parent() as Arena
	if arena != null and arena.layout != null:
		half = arena.layout.size * 0.5 - Vector2(0.15, 0.15)
	for index in range(_nuts.size() - 1, -1, -1):
		var nut: Dictionary = _nuts[index]
		var node := nut["node"] as Node3D
		if not is_instance_valid(node):
			_nuts.remove_at(index)
			continue
		match nut["state"]:
			Nut.FLYING:
				_fly(nut, node, delta, half)
			Nut.ENDING:
				nut["left"] = float(nut["left"]) - delta
				var span: float = END_SEC.get(nut["kind"], 0.3)
				if nut["kind"] == PLAN.SPRING:
					nut["velocity"] = (nut["velocity"] as Vector3) + Vector3.DOWN * GRAVITY * delta
					node.position += nut["velocity"] * delta
				LOOK.nut_fading(node, nut["kind"], 1.0 - float(nut["left"]) / span)
				if float(nut["left"]) <= 0.0:
					node.queue_free()
					_nuts.remove_at(index)


func _fly(nut: Dictionary, node: Node3D, delta: float, half: Vector2) -> void:
	var velocity: Vector3 = nut["velocity"]
	velocity.y -= GRAVITY * delta
	nut["velocity"] = velocity
	node.position += velocity * delta
	node.rotate_y(9.0 * delta)
	if half != Vector2.INF:
		node.position.x = clampf(node.position.x, -half.x, half.x)
		node.position.z = clampf(node.position.z, -half.y, half.y)
	var found := PLAN.at_point(anomalies, Vector2(node.position.x, node.position.z))
	if found >= 0:
		_nut_found(nut, node, found)
		return
	if node.position.y <= NUT_REST:
		node.position.y = NUT_REST
		nut["state"] = Nut.LYING


func _nut_found(nut: Dictionary, node: Node3D, index: int) -> void:
	var kind: StringName = anomalies[index]["kind"]
	nut["state"] = Nut.ENDING
	nut["kind"] = kind
	nut["left"] = END_SEC.get(kind, 0.3)
	if kind == PLAN.SPRING:
		var across := Vector3((nut["velocity"] as Vector3).z, 0.0, -(nut["velocity"] as Vector3).x).normalized()
		nut["velocity"] = across * TOSS_ASIDE * (1.0 if _rng.randf() < 0.5 else -1.0) + Vector3.UP * TOSS_UP
	light(index)
	LOOK.nut_end(node, kind)
	nut_found.emit(kind, index)


## No more lying nuts than `zone/nuts_kept`: the oldest go.
func _keep_nuts() -> void:
	var lying := 0
	for nut in _nuts:
		if nut["state"] == Nut.LYING:
			lying += 1
	var most := maxi(roundi(tuned(&"zone/nuts_kept")), 0)
	for index in range(_nuts.size()):
		if lying <= most:
			return
		if _nuts[index]["state"] == Nut.LYING:
			(_nuts[index]["node"] as Node3D).queue_free()
			_nuts[index]["state"] = Nut.ENDING
			_nuts[index]["left"] = 0.0
			lying -= 1


func _health() -> Health:
	if not is_instance_valid(hero):
		return null
	var health: Variant = hero.get(&"health")
	if health is Health:
		return health
	return hero.get_node_or_null(^"Health") as Health
