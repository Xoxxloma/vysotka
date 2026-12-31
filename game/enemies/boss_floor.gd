## The cleaner's floor (§7а.4): her mop's sweep and the wet zones it leaves round her (the hero in them slower), her
## collapse of the ceiling - its chunks falling over the room, three of them under the hero. The Boss holds it
## (floor); it sees her as an Enemy (her body, her knobs, her target) and asks her run where a chunk may land
## (engineering §14, П1). No class_name.
extends RefCounted

## The cleaner's area blows (§7а.3-4), a windup a pair - phase 1 and `_late` for phases 2-3: the sweep of the mop
## round her (and the wet zones it leaves for a while: damage and a slow); the collapse of the ceiling
## (shadows and dust first; a fallen chunk an obstacle for a while).
const TUNING: Dictionary[StringName, float] = {
	&"boss/cleaner/sweep_windup": 0.75,
	&"boss/cleaner/sweep_windup_late": 0.6,
	&"boss/cleaner/sweep_radius": 3.5,
	&"boss/cleaner/sweep_damage": 18.0,
	&"boss/cleaner/sweep_push": 12.0,
	&"boss/cleaner/sweep_recover": 0.6,
	&"boss/cleaner/wet_min": 2.0,
	&"boss/cleaner/wet_max": 3.0,
	&"boss/cleaner/wet_radius": 1.5,
	## Her wet zones keep the hero off less than the cook's boiling water.
	&"boss/cleaner/wet_damage": 4.0,
	&"boss/cleaner/wet_every": 0.5,
	&"boss/cleaner/wet_slow": 0.45,
	## They dry by themselves so long after the sweep, as the cook's boiling water does; at her change at once.
	&"boss/cleaner/wet_sec": 6.0,
	## No more wet zones on the floor than this: the oldest dries first.
	&"boss/cleaner/wet_cap": 6.0,
	&"boss/cleaner/collapse_windup": 0.9,
	&"boss/cleaner/collapse_windup_late": 0.8,
	&"boss/cleaner/collapse_min": 6.0,
	&"boss/cleaner/collapse_max": 10.0,
	&"boss/cleaner/collapse_aimed": 3.0,
	&"boss/cleaner/collapse_shadow": 0.6,
	&"boss/cleaner/collapse_every": 0.12,
	## A chunk from one cell of the floor to two or three: radius small or big, 2-3 big ones of them all.
	&"boss/cleaner/collapse_damage": 12.0,
	&"boss/cleaner/collapse_damage_big": 16.0,
	&"boss/cleaner/collapse_radius_min": 0.5,
	&"boss/cleaner/collapse_radius_max": 1.0,
	&"boss/cleaner/collapse_big_radius_min": 1.2,
	&"boss/cleaner/collapse_big_radius_max": 1.5,
	&"boss/cleaner/collapse_big_min": 2.0,
	&"boss/cleaner/collapse_big_max": 3.0,
	&"boss/cleaner/collapse_block": 2.0,  # §8ян.8: then it crumbles (FallingChunk)
}
const SHUFFLE := preload("res://core/shuffle.gd")
## The shake of her collapse.
const COLLAPSE_SHAKE := 0.45
const WET_TAG := &"wet"

var _body: Enemy
var _rng: RandomNumberGenerator
## Where a chunk of `radius` beginning to fall at `spot` lands - func(spot, radius) -> Vector3 (INF: it does not
## fall): off her way while she runs (BossRuns.off_way).
var _off_way: Callable
## The chunks still to fall ({at, aimed, delay, radius, damage}).
var _falls: Array[Dictionary] = []
## The hero slowed by her wet zones.
var _slowing: bool = false


func _init(body: Enemy, rng: RandomNumberGenerator, off_way: Callable) -> void:
	_body = body
	_rng = rng
	_off_way = off_way


## The chunks of her collapse still to fall ({at, aimed, delay, radius, damage}).
func falls() -> Array[Dictionary]:
	return _falls


## The mop's sweep round her: the hero in it (§7а.4; never her creeps, §7.4) pushed off;
## then 2-3 wet zones round her, `wet_sec` long or till her change.
func sweep() -> void:
	var here := Flat.of(_body.global_position)
	var radius := _body.tune(&"boss/cleaner/sweep_radius") + _body.body_radius
	for found in _body.player_hurtboxes_near(here, radius):
		var away := (Flat.of(found.global_position) - here)
		var direction := away.normalized() if away.length_squared() > 0.0001 else _body.facing
		found.take_hit(HitInfo.make(_body.tune(&"boss/cleaner/sweep_damage"), HitInfo.KIND_AREA, _body, direction, _body.tune(&"boss/cleaner/sweep_push"), HitInfo.TAG_MOP))
	var room := Rivet.room_of(_body)
	var count := _rng.randi_range(roundi(_body.tune(&"boss/cleaner/wet_min")), roundi(_body.tune(&"boss/cleaner/wet_max")))
	_dry_oldest(roundi(_body.tune(&"boss/cleaner/wet_cap")) - count)
	for spot in _spots_round(count, _body.body_radius + 1.0, radius, _body.tune(&"boss/cleaner/wet_radius")):
		var puddle := WaterPuddle.new().setup(_body, spot, _body.tune(&"boss/cleaner/wet_radius"), _body.tune(&"boss/cleaner/wet_sec"))
		puddle.burns(_body.tune(&"boss/cleaner/wet_damage"), _body.tune(&"boss/cleaner/wet_every"), WET_TAG)
		puddle.wets(_body.tune(&"boss/cleaner/wet_slow"))
		(room if room != null else _body.get_parent()).add_child(puddle)


## `count` spots round her between `near` and `far`, on free floor of the room,
## `size` apart at least.
func _spots_round(count: int, near: float, far: float, size: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var arena := _body.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var here := Flat.of(_body.global_position)
	var start := _rng.randf() * TAU
	for tries in 24:
		if out.size() >= count:
			break
		var angle := start + TAU * float(tries) / maxf(float(count), 1.0) + _rng.randf_range(-0.4, 0.4)
		var spot := here + Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf_range(near, far)
		if _spot_free(arena, out, spot, size):
			out.append(spot)
	# Her run ends anywhere, often by a wall: short of `count` on a cramped floor - a second, wider ring before
	# giving up.
	for tries in 24:
		if out.size() >= count:
			break
		var angle := _rng.randf() * TAU
		var spot := here + Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf_range(near, far * 1.6)
		if _spot_free(arena, out, spot, size):
			out.append(spot)
	return out


## `spot` on free floor of the room for `size`, and `size` x1.6 off each of `taken`.
func _spot_free(arena: Arena, taken: Array[Vector3], spot: Vector3, size: float) -> bool:
	if arena != null and arena.layout != null:
		var local := arena.to_local(spot)
		if not arena.layout.is_free(Vector2(local.x, local.z), size * 0.5):
			return false
	var apart := true
	for other: Vector3 in taken:
		apart = apart and other.distance_to(spot) >= size * 1.6
	return apart


## Her wet zones but the newest `keep`: the oldest dry first (the floor is no lake).
func _dry_oldest(keep: int) -> void:
	var wet := WaterPuddle.all(_body).filter(func(puddle: WaterPuddle) -> bool: return puddle.source == _body and puddle.is_wet())
	for i in maxi(wet.size() - maxi(keep, 0), 0):
		(wet[i] as WaterPuddle).dry_up()


## Her wet zones go at her change (§7а.5) and when she falls.
func dry() -> void:
	for puddle in WaterPuddle.all(_body):
		if puddle.source == _body and puddle.is_wet():
			puddle.dry_up()


## The hero standing in a wet zone of hers walks slower (§7а.4).
func tick_wet() -> void:
	var hero := _body.target as Player
	if hero == null or not is_instance_valid(hero):
		return
	var least := 1.0
	for puddle in WaterPuddle.all(_body):
		if puddle.source == _body and puddle.is_wet() and puddle.holds(hero.global_position):
			least = minf(least, puddle.slow_factor())
	if least < 1.0:
		hero.speed_scale = least
		_slowing = true
	elif _slowing:
		hero.speed_scale = 1.0
		_slowing = false


## Her chunks still to fall go (her finale).
func cut_falls() -> void:
	_falls.clear()


## She leaves the tree: the hero she slowed walks as ever.
func let_go() -> void:
	if _slowing and _body.target is Player and is_instance_valid(_body.target):
		(_body.target as Player).speed_scale = 1.0


## The collapse (§7а.4): the building shakes, 6-10 chunks fall over the room,
## 3 of them aimed under the hero where he is when each starts to fall. Returns
## how long they fall: she is open that long.
func collapse() -> float:
	Events.camera_shake_requested.emit(COLLAPSE_SHAKE)
	_falls.clear()
	var count := _rng.randi_range(roundi(_body.tune(&"boss/cleaner/collapse_min")), roundi(_body.tune(&"boss/cleaner/collapse_max")))
	var aimed := mini(roundi(_body.tune(&"boss/cleaner/collapse_aimed")), count)
	var every := _body.tune(&"boss/cleaner/collapse_every")
	# Which are aimed - all `aimed` of them, spread evenly through the fall (the
	# first, then every count/aimed) - and which are big (2-3 of them, at random).
	var aims: Array[bool] = []
	aims.resize(count)
	aims.fill(false)
	for k in aimed:
		aims[floori(float(k) * float(count) / float(aimed))] = true
	var order: Array[int] = []
	for i in count:
		order.append(i)
	SHUFFLE.in_place(order, _rng)
	var big := mini(_rng.randi_range(roundi(_body.tune(&"boss/cleaner/collapse_big_min")), roundi(_body.tune(&"boss/cleaner/collapse_big_max"))), count)
	var radii: Array[float] = []
	radii.resize(count)
	for k in count:
		var i := order[k]
		radii[i] = _rng.randf_range(_body.tune(&"boss/cleaner/collapse_big_radius_min"), _body.tune(&"boss/cleaner/collapse_big_radius_max")) if k < big \
			else _rng.randf_range(_body.tune(&"boss/cleaner/collapse_radius_min"), _body.tune(&"boss/cleaner/collapse_radius_max"))
	# The others over the room, each free for its own size and apart from the rest.
	var free_radii: Array[float] = []
	for i in count:
		if not aims[i]:
			free_radii.append(radii[i])
	var spots := _room_spots(free_radii)
	var next := 0
	for i in count:
		var at := Vector3.ZERO
		if not aims[i]:
			at = spots[next]
			next += 1
		var is_big := radii[i] >= _body.tune(&"boss/cleaner/collapse_big_radius_min")
		# A spot not found falls under the hero instead.
		_falls.append({"at": at, "aimed": at == Vector3.ZERO, "delay": every * i, "radius": radii[i], "damage": _body.tune(&"boss/cleaner/collapse_damage_big") if is_big else _body.tune(&"boss/cleaner/collapse_damage")})
	return _body.tune(&"boss/cleaner/collapse_shadow") + every * count


## A free spot over the whole room for each of `sizes` (a chunk's radius): the
## room free around it that far, the spots as far apart as their two radii;
## Vector3.ZERO where none was found.
func _room_spots(sizes: Array[float]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.resize(sizes.size())
	out.fill(Vector3.ZERO)
	var arena := _body.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena == null or arena.layout == null:
		return out
	var room := arena.layout.bounds().grow(-1.0)
	for index in sizes.size():
		for tries in 12:
			var local := Vector2(_rng.randf_range(room.position.x, room.end.x), _rng.randf_range(room.position.y, room.end.y))
			if not arena.layout.is_free(local, sizes[index]):
				continue
			var spot := arena.to_global(Vector3(local.x, 0.0, local.y))
			spot.y = 0.0
			var apart := true
			for other in index:
				apart = apart and (out[other] == Vector3.ZERO or out[other].distance_to(spot) >= sizes[other] + sizes[index])
			if apart:
				out[index] = spot
				break
	return out


## The chunks of the collapse start to fall when their time comes.
func tick_falls(delta: float) -> void:
	if _falls.is_empty():
		return
	var room := Rivet.room_of(_body)
	for fall: Dictionary in _falls.duplicate():
		fall["delay"] = (fall["delay"] as float) - delta
		if (fall["delay"] as float) > 0.0:
			continue
		_falls.erase(fall)
		# Off her way while she runs (INF - it does not fall).
		var spot := Flat.of(_body.target.global_position) if (fall["aimed"] as bool) and _body.has_live_target() else (fall["at"] as Vector3)
		var at: Vector3 = _off_way.call(spot, (fall["radius"] as float))
		if at == Vector3.INF:
			continue
		var chunk := FallingChunk.new().setup(_body, at, _body.tune(&"boss/cleaner/collapse_shadow"), (fall["damage"] as float), (fall["radius"] as float), _body.tune(&"boss/cleaner/collapse_block"))
		(room if room != null else _body.get_parent()).add_child(chunk)


## The sweep's windup on `telegraph`, `share` of it gone: its circle round her.
func draw_sweep(telegraph: Telegraph, share: float) -> void:
	telegraph.show_circle(Flat.of(_body.global_position), _body.tune(&"boss/cleaner/sweep_radius") + _body.body_radius, share)


## The collapse's windup on `telegraph`, `share` of it gone: the dust at her feet.
func draw_collapse(telegraph: Telegraph, share: float) -> void:
	telegraph.show_circle(Flat.of(_body.global_position), _body.body_radius + 0.8, share)
