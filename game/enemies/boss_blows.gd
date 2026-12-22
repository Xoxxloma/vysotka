## Her blows (§7а.4, §7а.12): the next move, its windup, telegraph and strike; the cook's ladle, blow from above
## and knives, the cleaner's sweep with its wet zones and her collapse. Boss's chain.
extends "res://enemies/boss_tenants.gd"

## Blows of the ladle's series still to come before the blow from above.
var _combo_left: int = 0
## The length of the windup now (her telegraph grows over it).
var _windup_len: float = 1.0
## The cleaner: the chunks still to fall ({at, aimed, delay}).
var _falls: Array[Dictionary] = []
## What is left of the ladle's step in this windup (m) and its speed.
var _step_left: float = 0.0
var _step_speed: float = 0.0
## The hero slowed by her wet zones.
var _slowing: bool = false
## True until her first blow or change: seed_with() may still pick her first persona.
var _fresh: bool = true


## Blows of the ladle's series still to come; the chunks of her collapse still to fall ({at, aimed, delay, radius,
## damage}).
func combo_left() -> int:
	return _combo_left


func falls() -> Array[Dictionary]:
	return _falls


func windup_len() -> float:
	return _windup_len


# --- her moves (§7а.12: BossCombos) ---------------------------------------------

func _next_move() -> void:
	var move: Dictionary = combos.next(_boss()) if own_moves else {"wait": Boss.LOOK_AGAIN_SEC}
	if not move.has("blow"):
		var wait: float = move.get("wait", Boss.LOOK_AGAIN_SEC)
		enter_state(Boss.State.RECOVERY, wait)
	else:
		attack = move["blow"]
		aim_way = move.get("aim", Vector3.ZERO)
		_windup(attack)
		var step: float = move.get("step", 0.0)
		if step > 0.0:
			_ladle_step(_windup_len, step)


## The way to where the hero will be in `seconds` (his walk now), flat.
func lead_aim(seconds: float) -> Vector3:
	var ahead := target.global_position + ((target as CharacterBody3D).velocity * seconds if target is CharacterBody3D else Vector3.ZERO)
	var to := Flat.of(ahead) - Flat.of(global_position)
	return to.normalized() if to.length() > 0.1 else direction_to_target()


func _windup(blow: StringName) -> void:
	Events.sfx.emit(&"boss_windup", global_position)
	_fresh = false
	_aim = aim_way if aim_way != Vector3.ZERO else direction_to_target()
	aim_way = Vector3.ZERO
	face(_aim)
	var seconds := 1.0
	match blow:
		Boss.LADLE:
			# §8яд.7: the full windup before the series' first only.
			seconds = tune(&"boss/cook/ladle_between")
			if _combo_left <= 0:
				_combo_left = _rng.randi_range(roundi(tune(&"boss/cook/ladle_hits_min")), roundi(tune(&"boss/cook/ladle_hits_max")))
				seconds = tune(&"boss/cook/ladle_windup")
			_ladle_step(seconds / combos.phase_pace(_boss()))
		Boss.SLAM:
			seconds = tune(&"boss/cook/slam_windup")
			_ladle_step(seconds / combos.phase_pace(_boss()), cook_moves.slam_step())  # §8яц.6: in its reach and a step of the series.
		Boss.LUNGE:
			seconds = tune(&"boss/cook/lunge_windup")
		Boss.BOIL:
			seconds = tune(&"boss/cook/boil_windup")
		Boss.KNIVES:
			seconds = tune(&"boss/cook/knives_windup")
		Boss.MOP:
			seconds = _windup_knob(&"boss/cleaner/sweep_windup")
		Boss.COLLAPSE:
			seconds = _windup_knob(&"boss/cleaner/collapse_windup")
		Boss.CHARGE:
			seconds = runs.windup_sec()  # §8яц.7: a cleaning's first run, or a run again (a turn, after a crash).
		Boss.KEYS:
			seconds = _windup_knob(&"boss/concierge/keys_windup")
		Boss.WHISTLE:
			seconds = _windup_knob(&"boss/concierge/whistle_windup")
		Boss.CHECK:
			seconds = _windup_knob(&"boss/concierge/check_windup")
	_windup_len = seconds / combos.phase_pace(_boss())  # §7а.5: phase 3 quicker.
	enter_state(Boss.State.WINDUP, _windup_len)
	figure.firm_for_windup()
	# The blow from above lands with its ladle on the floor in her circle (BossLook.play_slam).
	if blow == Boss.SLAM and look != null:
		look.play_slam(Boss.CLIPS[blow], _windup_len, combos.slam_hold(_boss()))
	elif Boss.CLIPS.has(blow):
		figure.play_clip(Boss.CLIPS[blow], _windup_len + 0.4)
	combos.doubles.on_windup(_boss(), blow)  # A double's throw with its blow.


func _draw_windup() -> void:
	combos.doubles.draw(_boss())
	var here := Flat.of(global_position)
	match attack:
		Boss.LADLE:
			telegraph.show_polygon(_ladle_outline(), Telegraph.ALPHA_ZONE)
		Boss.SLAM:
			telegraph.show_circle(slam_centre(), tune(&"boss/cook/slam_radius"), 0.0)
		Boss.KNIVES:
			var starts := PackedVector3Array()
			var ends := PackedVector3Array()
			for direction in knife_directions():
				var start := knife_start(direction)
				starts.append(start)
				ends.append(start + direction * 8.0)
			telegraph.show_lines(starts, ends, 0.12, Telegraph.ALPHA_ZONE)
		Boss.MOP:
			telegraph.show_circle(here, tune(&"boss/cleaner/sweep_radius") + body_radius, _windup_share())
		Boss.COLLAPSE:
			telegraph.show_circle(here, body_radius + 0.8, _windup_share())
		Boss.CHARGE:
			telegraph.show_line(here, runs.end_point(), body_radius * 2.0, Telegraph.ALPHA_ZONE)
		Boss.LUNGE:
			cook_moves.draw_lunge()
		Boss.KEYS:
			# Out and back along her aim: red, it is about to strike.
			telegraph.show_line(here, here + _aim * tune(&"boss/concierge/keys_reach"), 0.9, Telegraph.ALPHA_ZONE)


func _strike(blow: StringName) -> void:
	combos.doubles.on_strike(_boss(), blow)
	var recover := tune(&"boss/recover")
	figure.play_voice(blow, blow != Boss.LADLE or _combo_left <= 1)
	match blow:
		Boss.LADLE:
			_ladle_hit()
			_combo_left -= 1
			# The series goes on, then its end by where he is (§8яц.6): no pause between.
			attack = Boss.LADLE if _combo_left > 0 else cook_moves.series_end()
			_windup(attack)
			return
		Boss.SLAM:
			_slam_hit()
			# The ladle stuck in the floor: the window (§8яц.6: its yank in it, below).
			recover = tune(&"boss/cook/slam_stuck")
		Boss.LUNGE:
			cook_moves.start_lunge()
			return
		Boss.BOIL:
			# §7а.12: thrown under the hero and on his way, not round her (BossBoil).
			Boss.BOILING.throw(_boss(), Boss.BOILING.spots(_boss(), _rng))
			recover = tune(&"boss/cook/boil_recover")
		Boss.KNIVES:
			_throw_knives()
			recover = tune(&"boss/cook/knives_recover")
		Boss.MOP:
			_sweep()
			recover = tune(&"boss/cleaner/sweep_recover")
		Boss.COLLAPSE:
			# Open while it falls (§7а.4): her pause lasts the fall.
			recover = _collapse()
		Boss.CHARGE:
			runs.start()
			return
		Boss.KEYS:
			_throw_keys()
			recover = Boss.KEYS_RECOVER
		Boss.WHISTLE:
			_whistle()
			figure.say(Strings.of(Boss.LINE_CALL))
			recover = Boss.KEYS_RECOVER
		Boss.CHECK:
			_check_documents()
			figure.say(Strings.of(Boss.LINE_CALL))
			recover = Boss.KEYS_RECOVER
	attack = &""
	enter_state(Boss.State.RECOVERY, combos.after(_boss(), blow, recover * rest_scale()))
	if blow == Boss.SLAM:
		cook_moves.arm_yank()


# --- the cook -------------------------------------------------------------------

## The windup of the knob `base` in the phase now (§7а.4): `base` in phase 1,
## `base`_late in phases 2-3 where there is one.
func _windup_knob(base: StringName) -> float:
	var late := StringName(String(base) + "_late")
	if phase >= 2 and Boss.TUNING.has(late):
		return tune(late)
	return tune(base)


## How far the windup is, 0..1 (the growing fill of her telegraph).
func _windup_share() -> float:
	return clampf(1.0 - _state_left / maxf(_windup_len, 0.01), 0.0, 1.0)


## §8яд.7: each blow of the series a step of `boss/cook/ladle_step`
## (a combo's first blow `length`, §7а.12) on to the hero over its windup - never
## into him (LADLE_STEP_GAP past bodies).
func _ladle_step(seconds: float, length: float = -1.0) -> void:
	if not has_live_target():
		_step_left = 0.0
		return
	var room_left := distance_to_target() - body_radius - Player.BODY_RADIUS - Boss.LADLE_STEP_GAP
	_step_left = clampf(minf(tune(&"boss/cook/ladle_step") if length < 0.0 else length, room_left), 0.0, 10.0)
	_step_speed = _step_left / maxf(seconds, 0.05)


func _tick_step(delta: float) -> void:
	var move := minf(_step_speed * delta, _step_left)
	_step_left -= move
	move_velocity = _aim * (move / maxf(delta, 0.0001))


## The arc of a blow of the ladle before her.
func _ladle_outline() -> PackedVector3Array:
	var half := deg_to_rad(tune(&"boss/cook/ladle_arc") * 0.5)
	return Telegraph.sweep_outline(Flat.of(global_position), _aim, tune(&"boss/cook/ladle_range") + body_radius, half, 0.0)


func _ladle_hit() -> void:
	var here := Flat.of(global_position)
	var half := deg_to_rad(tune(&"boss/cook/ladle_arc") * 0.5)
	for found in player_hurtboxes_near(here, tune(&"boss/cook/ladle_range") + body_radius):
		var to := Flat.of(found.global_position) - here
		if to.length_squared() < 0.0001 or absf(_aim.angle_to(to.normalized())) <= half:
			found.take_hit(HitInfo.make(tune(&"boss/cook/ladle_damage"), HitInfo.KIND_MELEE, self, to.normalized(), 0.0, Boss.LADLE_TAG))


## The circle the blow from above lands in, before her.
func slam_centre() -> Vector3:
	return Flat.of(global_position) + _aim * (body_radius + tune(&"boss/cook/slam_radius"))


func _slam_hit() -> void:
	var centre := slam_centre()
	for found in player_hurtboxes_near(centre, tune(&"boss/cook/slam_radius")):
		var to := Flat.of(found.global_position) - centre
		found.take_hit(HitInfo.make(tune(&"boss/cook/slam_damage"), HitInfo.KIND_MELEE, self, to.normalized() if to.length() > 0.01 else _aim, 0.0, Boss.SLAM_TAG))


func knife_directions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var count := maxi(roundi(tune(&"boss/cook/knives_count")), 1)
	var fan := deg_to_rad(tune(&"boss/cook/knives_fan"))
	for i in count:
		var share := 0.5 if count == 1 else float(i) / (count - 1)
		out.append(_aim.rotated(Vector3.UP, lerpf(-fan * 0.5, fan * 0.5, share)))
	return out


## Where on the floor the knife thrown along `direction` starts: in
## front of her, KNIFE_FRONT beyond her body, on its own line of the fan.
func knife_start(direction: Vector3) -> Vector3:
	return Flat.of(global_position) + direction * (body_radius + Boss.KNIFE_FRONT)


func _throw_knives() -> void:
	var exclude: Array[RID] = [get_rid()]
	if hurtbox != null:
		exclude.append(hurtbox.get_rid())
	# Snatched from her belt with her free hand, thrown out of her front.
	for direction in knife_directions():
		var knife := BossKnife.new()
		knife.setup(self, knife_start(direction) + Vector3(0.0, Boss.KNIFE_HEIGHT, 0.0), direction, tune(&"boss/cook/knives_speed"), tune(&"boss/cook/knives_damage"), exclude, Rivet.room_of(self))
		get_parent().add_child(knife)


# --- the cleaner ----------------------------------------------------------------

## The mop's sweep round her: the hero in it (§7а.4; never her creeps, §7.4) pushed off;
## then 2-3 wet zones round her, till her change.
func _sweep() -> void:
	var here := Flat.of(global_position)
	var radius := tune(&"boss/cleaner/sweep_radius") + body_radius
	for found in player_hurtboxes_near(here, radius):
		var away := (Flat.of(found.global_position) - here)
		var direction := away.normalized() if away.length_squared() > 0.0001 else facing
		found.take_hit(HitInfo.make(tune(&"boss/cleaner/sweep_damage"), HitInfo.KIND_AREA, self, direction, tune(&"boss/cleaner/sweep_push"), Boss.MOP_TAG))
	var room := Rivet.room_of(self)
	var count := _rng.randi_range(roundi(tune(&"boss/cleaner/wet_min")), roundi(tune(&"boss/cleaner/wet_max")))
	_dry_oldest(roundi(tune(&"boss/cleaner/wet_cap")) - count)
	for spot in _spots_round(count, body_radius + 1.0, radius, tune(&"boss/cleaner/wet_radius")):
		var puddle := WaterPuddle.new().setup(self, spot, tune(&"boss/cleaner/wet_radius"), Boss.WET_FOREVER)
		puddle.burns(tune(&"boss/cleaner/wet_damage"), tune(&"boss/cleaner/wet_every"), Boss.WET_TAG)
		puddle.wets(tune(&"boss/cleaner/wet_slow"))
		(room if room != null else get_parent()).add_child(puddle)


## `count` spots round her between `near` and `far`, on free floor of the room,
## `size` apart at least.
func _spots_round(count: int, near: float, far: float, size: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var here := Flat.of(global_position)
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
	var wet := WaterPuddle.all(self).filter(func(puddle: WaterPuddle) -> bool: return puddle.source == self and puddle.is_wet())
	for i in maxi(wet.size() - maxi(keep, 0), 0):
		(wet[i] as WaterPuddle).queue_free()


## Her wet zones go at her change (§7а.5) and when she falls; her boiling water too (§7а.12).
func _dry() -> void:
	Boss.BOILING.clear(_boss())
	for puddle in WaterPuddle.all(self):
		if puddle.source == self and puddle.is_wet():
			puddle.queue_free()


## The hero standing in a wet zone of hers walks slower (§7а.4).
func _tick_wet() -> void:
	var hero := target as Player
	if hero == null or not is_instance_valid(hero):
		return
	var least := 1.0
	for puddle in WaterPuddle.all(self):
		if puddle.source == self and puddle.is_wet() and puddle.holds(hero.global_position):
			least = minf(least, puddle.slow_factor())
	if least < 1.0:
		hero.speed_scale = least
		_slowing = true
	elif _slowing:
		hero.speed_scale = 1.0
		_slowing = false


func _exit_tree() -> void:
	if _slowing and target is Player and is_instance_valid(target):
		(target as Player).speed_scale = 1.0


## The collapse (§7а.4): the building shakes, 6-10 chunks fall over the room,
## 3 of them aimed under the hero where he is when each starts to fall. Returns
## how long they fall: she is open that long.
func _collapse() -> float:
	Events.camera_shake_requested.emit(Boss.COLLAPSE_SHAKE)
	_falls.clear()
	var count := _rng.randi_range(roundi(tune(&"boss/cleaner/collapse_min")), roundi(tune(&"boss/cleaner/collapse_max")))
	var aimed := mini(roundi(tune(&"boss/cleaner/collapse_aimed")), count)
	var every := tune(&"boss/cleaner/collapse_every")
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
	for i in range(count - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var keep := order[i]
		order[i] = order[j]
		order[j] = keep
	var big := mini(_rng.randi_range(roundi(tune(&"boss/cleaner/collapse_big_min")), roundi(tune(&"boss/cleaner/collapse_big_max"))), count)
	var radii: Array[float] = []
	radii.resize(count)
	for k in count:
		var i := order[k]
		radii[i] = _rng.randf_range(tune(&"boss/cleaner/collapse_big_radius_min"), tune(&"boss/cleaner/collapse_big_radius_max")) if k < big 			else _rng.randf_range(tune(&"boss/cleaner/collapse_radius_min"), tune(&"boss/cleaner/collapse_radius_max"))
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
		var is_big := radii[i] >= tune(&"boss/cleaner/collapse_big_radius_min")
		# A spot not found falls under the hero instead.
		_falls.append({"at": at, "aimed": at == Vector3.ZERO, "delay": every * i, "radius": radii[i], "damage": tune(&"boss/cleaner/collapse_damage_big") if is_big else tune(&"boss/cleaner/collapse_damage")})
	return tune(&"boss/cleaner/collapse_shadow") + every * count


## A free spot over the whole room for each of `sizes` (a chunk's radius): the
## room free around it that far, the spots as far apart as their two radii;
## Vector3.ZERO where none was found.
func _room_spots(sizes: Array[float]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.resize(sizes.size())
	out.fill(Vector3.ZERO)
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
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
func _tick_falls(delta: float) -> void:
	if _falls.is_empty():
		return
	var room := Rivet.room_of(self)
	for fall: Dictionary in _falls.duplicate():
		fall["delay"] = (fall["delay"] as float) - delta
		if (fall["delay"] as float) > 0.0:
			continue
		_falls.erase(fall)
		# Off her way while she runs (BossRuns.off_way; INF - it does not fall).
		var at: Vector3 = runs.off_way(Flat.of(target.global_position) if (fall["aimed"] as bool) and has_live_target() else (fall["at"] as Vector3), (fall["radius"] as float))
		if at == Vector3.INF:
			continue
		var chunk := BossChunk.new().setup(self, at, tune(&"boss/cleaner/collapse_shadow"), (fall["damage"] as float), (fall["radius"] as float), tune(&"boss/cleaner/collapse_block"))
		(room if room != null else get_parent()).add_child(chunk)
