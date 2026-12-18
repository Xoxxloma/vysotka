## The cleaner's general cleaning (rules §7а.4, task 25's §8яд.7, task 59's §8яц.7):
## her runs across the room at `boss/cleaner/charge_speed` through the hero and the
## creeps (each hit once, pushed off her path), no further than `charge_reach`.
## - A wall, a column or a chunk met ahead - a crash: in phases 2-3 one run again
##   after her first (`charge_rewindup`), else stunned `charge_stun` (the window).
## - Her reach out short of a wall - a slip to a stop; §8яц.7 (the author: «не более
##   4-5 раз, иначе это будет бесконечно»): no window - she turns to him and runs
##   again (`turn_windup`, its red strip as the first run's), in every phase.
## - No more than `charge_turns` runs a cleaning, the first counted; after the last
##   she stands stunned as after a crash.
## - Task 68.4 (the author 16.12: «разгоны тоже её медленные и предсказуемые»): mid-run
##   she bends her way to the hero, `charge_steer` °/s at most, while he is ahead of her
##   and this run has not reached him - a last moment's step aside no longer always clear.
## - Task 79.3 (the author on task-78: «уборщица одновременно кидает камни с потолка и
##   бежит и эти два перка не стыкуются»; then «на траектории ее бега чтобы камни не
##   падали»): her collapse may fall while she runs, never on her way. A chunk that
##   begins to fall in a run's windup or the run (off_way) lands off her way - its
##   strip from her along her aim to its end and from her to the hero ahead (she
##   bends to him), her body, the chunk's lying footprint and WAY_MARGIN wide - set
##   out across her aim to the strip's nearer edge, or the other; neither free, it
##   does not fall. A shadow already on that strip as a run's windup begins goes out
##   with no fall (clear_way).
## The record (§7а.11, her combos' tally «cleaning»): cleanings, runs, crashes, ended
## by the limit, the hero's health lost to her turns. Moved out of boss.gd (its
## size, engineering §2); the Boss calls it. No class_name:
## preload("res://enemies/boss_runs.gd").
extends RefCounted

const ROW := "cleaning"
## Her body on a run's way: the bodies she passes through.
const THROUGH := Layers.ENEMY_BODY | Layers.PLAYER_BODY
## Task 79.3: a chunk lands this far clear of her way at least (m), past her body and its footprint.
const WAY_MARGIN := 0.3

var b: Boss
## Her runs left in this cleaning (0: none armed - the next windup begins one).
var charges_left: int = 0
## The windup of her next run in this cleaning; phases 2-3: a run again after her
## first crash still due; this run a turn after a slip (the record's).
var _rerun_sec: float = 0.0
var _crash_again: bool = false
var _turning: bool = false
## This run: who it has hit, when to play its loop again, its time, where it began
## (the reach counted from it).
var _hit: Dictionary[int, bool] = {}
var _clip_left: float = 0.0
var _time: float = 0.0
var _from: Vector3 = Vector3.ZERO
## This run reached the hero (hit or dashed through): she bends to him no more.
var _reached: bool = false


func _init(host: Boss) -> void:
	b = host


## The windup of her next run: a cleaning's first (its knob by the phase; the
## cleaning armed), or the run again's.
func windup_sec() -> float:
	clear_way()
	if charges_left > 0:
		return _rerun_sec
	charges_left = roundi(b.tune(&"boss/cleaner/charge_turns"))
	_crash_again = b.phase >= 2
	_turning = false
	b.combos.note(ROW, "count")
	return b._windup_knob(&"boss/cleaner/charge_windup")


## Where her run would end: the first wall, column or chunk along her aim - no
## further than `boss/cleaner/charge_reach` (task 25, section 7).
func end_point() -> Vector3:
	var reach := minf(Boss.CHARGE_REACH, b.tune(&"boss/cleaner/charge_reach"))
	var from := Enemy.flat(b.global_position) + Vector3(0.0, 0.5, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + b._aim * (reach + b.body_radius), Layers.WORLD | Layers.RAIL)
	query.exclude = [b.get_rid()]
	var found := b.get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		return Enemy.flat(from + b._aim * reach)
	return Enemy.flat(found["position"] as Vector3) - b._aim * b.body_radius


## A run now, along her aim.
func start() -> void:
	b.combos.note(ROW, "runs")
	_hit.clear()
	_reached = false
	_time = 0.0
	_clip_left = 0.0
	_from = Enemy.flat(b.global_position)
	b.collision_mask &= ~THROUGH
	b._enter(Boss.State.CHARGE, b.tune(&"boss/cleaner/charge_max_sec"))


func tick(delta: float) -> void:
	# Task 25, section 7: no further than the reach - its last stretch a slip, her
	# speed falling evenly to a stop at its end (v = v0 * sqrt(left / slide)).
	var speed := b.tune(&"boss/cleaner/charge_speed") * b.combos.phase_pace(b)  # §7а.5, task 60.4.
	var left := b.tune(&"boss/cleaner/charge_reach") - Enemy.flat(b.global_position).distance_to(_from)
	var slide := speed * Boss.SLIP_SLIDE_SEC * 0.5
	if left < slide:
		speed *= sqrt(maxf(left, 0.0) / maxf(slide, 0.01))
		if speed < Boss.SLIP_STOP_SPEED or left <= Boss.SLIP_STOP_LEFT:
			_slip()
			return
	_steer(delta)
	b.move_velocity = b._aim * speed
	b.face(b._aim)
	_clip_left -= delta
	if _clip_left <= 0.0:
		_clip_left = Boss.CHARGE_CLIP_SEC
		b._figure._clip(Boss.CLIPS[Boss.CHARGE], Boss.CHARGE_CLIP_SEC)
	_strike_on(Enemy.flat(b.global_position))
	_time += delta
	# A crash is a wall, a column or a chunk met ahead in this run, not what a
	# step before it touched.
	if (_time > Boss.CHARGE_SETTLE and b._hit_ahead()) or b._state_left <= 0.0:
		_crash()


## 68.4: her aim turned towards the hero by `charge_steer` °/s at most - only while he is
## ahead of her (past him she runs on) and this run has not reached him.
func _steer(delta: float) -> void:
	if _reached or not b.has_live_target():
		return
	var to := Enemy.flat(b.target.global_position) - Enemy.flat(b.global_position)
	if to.length() < 0.05 or to.normalized().dot(b._aim) <= 0.0:
		return
	var most := deg_to_rad(b.tune(&"boss/cleaner/charge_steer")) * delta
	var angle := b._aim.signed_angle_to(to.normalized(), Vector3.UP)
	b._aim = b._aim.rotated(Vector3.UP, clampf(angle, -most, most)).normalized()


func _strike_on(here: Vector3) -> void:
	var reach := b.body_radius + 0.4
	for found in b.player_hurtboxes_near(here, reach):
		_reached = true
		var id := found.get_instance_id()
		if _hit.has(id):
			continue
		_hit[id] = true
		var blow := HitInfo.make(b.tune(&"boss/cleaner/charge_damage"), HitInfo.KIND_MELEE, b, b._off_path(found.global_position), b.tune(&"boss/cleaner/charge_push"), Boss.CHARGE_TAG)
		if found.take_hit(blow) and _turning:
			b.combos.note(ROW, "turn_hero_damage", blow.amount)
	for other in b.enemies_in(Telegraph.circle_points(here, reach), here + Vector3(0.0, Enemy.EYE_HEIGHT, 0.0)):
		var id := other.get_instance_id()
		if _hit.has(id):
			continue
		_hit[id] = true
		other.hurtbox.take_hit(HitInfo.make(b.tune(&"boss/cleaner/charge_damage"), HitInfo.KIND_MELEE, b, b._off_path(other.global_position), b.tune(&"boss/cleaner/charge_push"), Boss.CHARGE_TAG))


## Task 79.3: her run's windup or the run now (her way kept clear of her chunks).
func on_way() -> bool:
	return b.state == Boss.State.CHARGE or (b.state == Boss.State.WINDUP and b.attack == Boss.CHARGE)


## Task 79.3: where a chunk of `radius` beginning to fall at `spot` lands - `spot`, or
## off her way while she runs (see the top); Vector3.INF: it does not fall.
func off_way(spot: Vector3, radius: float) -> Vector3:
	if not on_way():
		return spot
	var lines := _way_lines()
	var half := _half(radius)
	if not _on_lines(spot, half, lines):
		return spot
	var side := b._aim.cross(Vector3.UP).normalized()
	var across := (spot - lines[0]).dot(side)
	var first := 1.0 if across >= 0.0 else -1.0
	for way: float in [first, -first]:
		for further: float in [0.0, 0.6, 1.2]:
			var at := spot + side * (way * (half + further) - across)
			if not _on_lines(at, half, lines) and _floor_free(at, radius):
				return at
	return Vector3.INF


## Task 79.3: her chunks still in shadow on her way as a run's windup begins go out, no fall.
func clear_way() -> void:
	var lines := _way_lines()
	for node in b.get_tree().get_nodes_in_group(BossChunk.GROUP):
		var chunk := node as BossChunk
		if chunk != null and chunk.source == b and chunk.in_shadow() and _on_lines(chunk.at, _half(chunk.radius), lines):
			chunk.call_off()


## Her way now as pairs of points (from, to): along her aim to its end; to the hero
## ahead of her and a body past him (she bends to him on her run, 68.4).
func _way_lines() -> PackedVector3Array:
	var here := Enemy.flat(b.global_position)
	var out := PackedVector3Array([here, end_point()])
	if b.has_live_target():
		var to := Enemy.flat(b.target.global_position) - here
		if to.length() > 0.05 and to.normalized().dot(b._aim) > 0.0:
			out.append_array([here, here + to + to.normalized() * b.body_radius * 2.0])
	return out


## How far off her way's line a chunk of `radius` lands: her body, its lying footprint's
## half-diagonal (BossChunk: a square of radius × FOOTPRINT), WAY_MARGIN.
func _half(radius: float) -> float:
	return b.body_radius + radius * BossChunk.FOOTPRINT * 0.5 * sqrt(2.0) + WAY_MARGIN


static func _on_lines(at: Vector3, half: float, lines: PackedVector3Array) -> bool:
	for k in range(0, lines.size() - 1, 2):
		var a := lines[k]
		var ab := lines[k + 1] - a
		var t := clampf((at - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if Enemy.flat(at).distance_to(Enemy.flat(a + ab * t)) < half:
			return true
	return false


func _floor_free(at: Vector3, radius: float) -> bool:
	var arena := b.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	if arena == null or arena.layout == null:
		return true
	var local := arena.to_local(at)
	return arena.layout.is_free(Vector2(local.x, local.z), radius)


## Her cleaning cut off (her change): no run left, her body solid again.
func cut() -> void:
	charges_left = 0
	if b.state == Boss.State.CHARGE:
		b.collision_mask |= THROUGH


## Task 25, section 7: her run's reach ended short of a wall - she slipped to a
## stop; §8яц.7: she turns to him and runs again, or her last run is over.
func _slip() -> void:
	b.stop()
	b.collision_mask |= THROUGH
	charges_left -= 1
	b.slipped.emit()
	if charges_left > 0:
		_run_again(b.tune(&"boss/cleaner/turn_windup"), Vector3.ZERO, true)
		return
	b.combos.note(ROW, "limit")
	_stunned(false)


## She hits a wall, a column or a chunk: in phases 2-3 she charges once more after
## her first crash (within her runs), then she is stunned (§7а.4: the window).
func _crash() -> void:
	b.stop()
	b.collision_mask |= THROUGH
	Events.camera_shake_requested.emit(Boss.CRASH_SHAKE)
	charges_left -= 1
	b.combos.note(ROW, "crashes")
	if _crash_again and charges_left > 0:
		_crash_again = false
		_run_again(b.tune(&"boss/cleaner/charge_rewindup"), b.lead_aim(b.tune(&"boss/cleaner/charge_lead")) if not b.combos.combo.is_empty() else Vector3.ZERO, false)
		return
	b.crashed.emit()
	_stunned(true)


## Her cleaning goes on: a run again after a windup of `seconds`, along `way` (none: at him).
func _run_again(seconds: float, way: Vector3, turn: bool) -> void:
	_rerun_sec = seconds
	_turning = turn
	b.attack = Boss.CHARGE
	b.aim_way = way
	b._windup(Boss.CHARGE)


## Her cleaning over: stunned `charge_stun` - her window (§7а.4, §8яц.7). Task 78.7:
## `crashed` - stunned always (mid-wave the wave goes on after it); her last run with
## no crash - stunned only at a wave's end (or alone), mid-wave the next step straight on.
func _stunned(crashed: bool) -> void:
	charges_left = 0
	b.attack = &""
	var stun := b.tune(&"boss/cleaner/charge_stun")
	var dazed := crashed or not b.combos.wave_goes_on()
	if dazed:
		b._figure._clip(Boss.CLIP_SHOCK, stun)
	b._enter(Boss.State.RECOVERY, b.combos.after_run(b, crashed, stun))
	if dazed:
		b._dazed_left = stun
