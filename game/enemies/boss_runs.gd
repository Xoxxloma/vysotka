## The cleaner's general cleaning (§7а.4, §8яд.7, §8яц.7): runs across the room at `boss/cleaner/charge_speed`
## through the hero and the creeps (each hit once, pushed off), no further than `charge_reach`; at most
## `charge_turns` runs. Tallied as «cleaning» (§7а.11). The Boss calls it and answers its signals (her aim, her
## states, her crash and slip); preload it.
extends RefCounted

## Mid-run she bent her way to `way` (her aim from now).
signal turned(way: Vector3)
## Her cleaning goes on: a run again, its windup along `way` (zero: at him).
signal again(way: Vector3)
## Her cleaning is over - by a crash (`crashed`) or her last run's slip.
signal ended(crashed: bool)
## Her run ended in a crash: stunned (the window, §7а.4); short of a wall at its reach: open, not stunned (§8яд.7).
signal crashed
signal slipped

const WAY := preload("res://enemies/boss_way.gd")

const ROW := "cleaning"
## The general cleaning (§7а.4): a charge across the room (two in phases 2-3), stunned when she crashes; a windup a
## pair, phase 1 and `_late` for phases 2-3.
const TUNING: Dictionary[StringName, float] = {
	&"boss/cleaner/charge_windup": 0.7,
	&"boss/cleaner/charge_windup_late": 0.6,
	&"boss/cleaner/charge_rewindup": 0.35,
	&"boss/cleaner/charge_speed": 18.0,
	&"boss/cleaner/charge_damage": 20.0,
	&"boss/cleaner/charge_push": 10.0,
	&"boss/cleaner/charge_stun": 2.0,
	&"boss/cleaner/charge_max_sec": 4.0,
	## §8яд.7: her run no longer than 8 m - short of a wall she slips to a stop at its end (its last
	## SLIP_SLIDE_SEC slowing); §8яц.7: then turns to him (red strip, turn_windup) and runs again - charge_turns
	## runs a cleaning at most, the first counted; stunned charge_stun after the last.
	&"boss/cleaner/charge_reach": 8.0,
	&"boss/cleaner/turn_windup": 0.5,
	&"boss/cleaner/charge_turns": 4.0,
	## Mid-run she bends to him, °/s at most.
	&"boss/cleaner/charge_steer": 60.0,
}
## How far her charge looks for its end; its clip, played again and again while she runs; her crash's shake.
const CHARGE_REACH := 40.0
const CHARGE_CLIP_SEC := 0.6
const CRASH_SHAKE := 0.35
## §8яд.7: the slip at a run's end - how long her slowing to a stop
## would take at the run's speed (its distance inside `boss/cleaner/charge_reach`).
const SLIP_SLIDE_SEC := 0.25
## The slip ends below this speed (m/s) or this short of the run's end (m).
const SLIP_STOP_SPEED := 0.6
const SLIP_STOP_LEFT := 0.05
## Her body on a run's way: the bodies she passes through.
const THROUGH := Layers.ENEMY_BODY | Layers.PLAYER_BODY
## A chunk lands this far clear of her way at least (m), past her body and its footprint.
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


## The windup of her next run: a cleaning's first (`first`, its knob by the phase; the
## cleaning armed), or the run again's.
func windup_sec(first: float) -> float:
	clear_way()
	if charges_left > 0:
		return _rerun_sec
	charges_left = roundi(b.tune(&"boss/cleaner/charge_turns"))
	_crash_again = b.phase >= 2
	_turning = false
	b.combos.note(ROW, "count")
	return first


## Where her run would end: the first wall, column or chunk along her aim - no further than
## `boss/cleaner/charge_reach` (§8яд.7).
func end_point() -> Vector3:
	var reach := minf(CHARGE_REACH, b.tune(&"boss/cleaner/charge_reach"))
	var from := Flat.of(b.global_position) + Vector3(0.0, 0.5, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + b.aim() * (reach + b.body_radius), Layers.WORLD | Layers.RAIL)
	query.exclude = [b.get_rid()]
	var found := b.get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		return Flat.of(from + b.aim() * reach)
	return Flat.of(found["position"] as Vector3) - b.aim() * b.body_radius


## Her run's windup on `telegraph`: a red strip along her aim to where it would end.
func draw(telegraph: Telegraph) -> void:
	telegraph.show_line(Flat.of(b.global_position), end_point(), b.body_radius * 2.0, Telegraph.ALPHA_ZONE)


## A run now, along her aim; returns how long it may last at most (her state's time).
func start() -> float:
	b.combos.note(ROW, "runs")
	_hit.clear()
	_reached = false
	_time = 0.0
	_clip_left = 0.0
	_from = Flat.of(b.global_position)
	b.collision_mask &= ~THROUGH
	return b.tune(&"boss/cleaner/charge_max_sec")


## A tick of the run; `time_left` - her state's time left (out: she crashes).
func tick(delta: float, time_left: float) -> void:
	# §8яд.7: no further than the reach - its last stretch a slip, her speed falling evenly to a stop at its
	# end (v = v0 * sqrt(left / slide)).
	var speed := b.tune(&"boss/cleaner/charge_speed") * b.combos.phase_pace(b)  # §7а.5
	var left := b.tune(&"boss/cleaner/charge_reach") - Flat.of(b.global_position).distance_to(_from)
	var slide := speed * SLIP_SLIDE_SEC * 0.5
	if left < slide:
		speed *= sqrt(maxf(left, 0.0) / maxf(slide, 0.01))
		if speed < SLIP_STOP_SPEED or left <= SLIP_STOP_LEFT:
			_slip()
			return
	_steer(delta)
	b.move_velocity = b.aim() * speed
	b.face(b.aim())
	_clip_left -= delta
	if _clip_left <= 0.0:
		_clip_left = CHARGE_CLIP_SEC
		b.figure.play_clip(Boss.CLIPS[Boss.CHARGE], CHARGE_CLIP_SEC)
	_strike_on(Flat.of(b.global_position))
	_time += delta
	# A crash is a wall, a column or a chunk met ahead in this run, not what a
	# step before it touched.
	if (_time > WAY.SETTLE and WAY.hit_ahead(b, b.aim())) or time_left <= 0.0:
		_crash()


## Mid-run she bends her way towards the hero, `charge_steer` °/s at most, so a last moment's step aside is not
## always clear - only while he is ahead of her (past him she runs on) and this run has not reached him.
func _steer(delta: float) -> void:
	if _reached or not b.has_live_target():
		return
	var to := Flat.of(b.target.global_position) - Flat.of(b.global_position)
	if to.length() < 0.05 or to.normalized().dot(b.aim()) <= 0.0:
		return
	var most := deg_to_rad(b.tune(&"boss/cleaner/charge_steer")) * delta
	var angle := b.aim().signed_angle_to(to.normalized(), Vector3.UP)
	turned.emit(b.aim().rotated(Vector3.UP, clampf(angle, -most, most)).normalized())


func _strike_on(here: Vector3) -> void:
	var reach := b.body_radius + 0.4
	for found in b.player_hurtboxes_near(here, reach):
		_reached = true
		var id := found.get_instance_id()
		if _hit.has(id):
			continue
		_hit[id] = true
		var blow := HitInfo.make(b.tune(&"boss/cleaner/charge_damage"), HitInfo.KIND_MELEE, b, WAY.off_path(b.global_position, b.aim(), found.global_position), b.tune(&"boss/cleaner/charge_push"), HitInfo.TAG_CHARGE)
		if found.take_hit(blow) and _turning:
			b.combos.note(ROW, "turn_hero_damage", blow.amount)


## Her run's windup or the run now (her way kept clear of her chunks).
func on_way() -> bool:
	return b.state == Boss.State.CHARGE or (b.state == Boss.State.WINDUP and b.attack == Boss.CHARGE)


## Where a chunk of `radius` beginning to fall at `spot` lands: `spot`, or, while she runs, off her way - the strip
## along her aim to its end and to the hero ahead, her body, the chunk's footprint and WAY_MARGIN wide - set out
## across her aim to the nearer edge, or the other; Vector3.INF: neither free, it does not fall.
func off_way(spot: Vector3, radius: float) -> Vector3:
	if not on_way():
		return spot
	var lines := _way_lines()
	var half := _half(radius)
	if not _on_lines(spot, half, lines):
		return spot
	var side := b.aim().cross(Vector3.UP).normalized()
	var across := (spot - lines[0]).dot(side)
	var first := 1.0 if across >= 0.0 else -1.0
	for way: float in [first, -first]:
		for further: float in [0.0, 0.6, 1.2]:
			var at := spot + side * (way * (half + further) - across)
			if not _on_lines(at, half, lines) and _floor_free(at, radius):
				return at
	return Vector3.INF


## Her chunks still in shadow on her way as a run's windup begins go out, no fall.
func clear_way() -> void:
	var lines := _way_lines()
	for node in b.get_tree().get_nodes_in_group(FallingChunk.GROUP):
		var chunk := node as FallingChunk
		if chunk != null and chunk.source == b and chunk.in_shadow() and _on_lines(chunk.at, _half(chunk.radius), lines):
			chunk.call_off()


## Her way now as pairs of points (from, to): along her aim to its end; to the hero ahead of her and a body past
## him (she bends to him on her run).
func _way_lines() -> PackedVector3Array:
	var here := Flat.of(b.global_position)
	var out := PackedVector3Array([here, end_point()])
	if b.has_live_target():
		var to := Flat.of(b.target.global_position) - here
		if to.length() > 0.05 and to.normalized().dot(b.aim()) > 0.0:
			out.append_array([here, here + to + to.normalized() * b.body_radius * 2.0])
	return out


## How far off her way's line a chunk of `radius` lands: her body, its lying footprint's
## half-diagonal (FallingChunk: a square of radius × FOOTPRINT), WAY_MARGIN.
func _half(radius: float) -> float:
	return b.body_radius + radius * FallingChunk.FOOTPRINT * 0.5 * sqrt(2.0) + WAY_MARGIN


static func _on_lines(at: Vector3, half: float, lines: PackedVector3Array) -> bool:
	for k in range(0, lines.size() - 1, 2):
		var a := lines[k]
		var ab := lines[k + 1] - a
		var t := clampf((at - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if Flat.of(at).distance_to(Flat.of(a + ab * t)) < half:
			return true
	return false


func _floor_free(at: Vector3, radius: float) -> bool:
	var arena := b.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena == null or arena.layout == null:
		return true
	var local := arena.to_local(at)
	return arena.layout.is_free(Vector2(local.x, local.z), radius)


## Her cleaning cut off (her change): no run left, her body solid again.
func cut() -> void:
	charges_left = 0
	if b.state == Boss.State.CHARGE:
		b.collision_mask |= THROUGH


## Her run's reach ended short of a wall: she slipped to a stop (§8яд.7). No window: she turns to him and runs again
## (`turn_windup`, its red strip as the first run's) in every phase (§8яц.7), or her last run is over.
func _slip() -> void:
	b.stop()
	b.collision_mask |= THROUGH
	charges_left -= 1
	slipped.emit()
	if charges_left > 0:
		_run_again(b.tune(&"boss/cleaner/turn_windup"), Vector3.ZERO, true)
		return
	b.combos.note(ROW, "limit")
	_stunned(false)


## She hits a wall, a column or a chunk: in phases 2-3 she charges once more after her first crash
## (`charge_rewindup`, within her runs), then she is stunned `charge_stun` (§7а.4: the window).
func _crash() -> void:
	b.stop()
	b.collision_mask |= THROUGH
	Events.camera_shake_requested.emit(CRASH_SHAKE)
	charges_left -= 1
	b.combos.note(ROW, "crashes")
	if _crash_again and charges_left > 0:
		_crash_again = false
		_run_again(b.tune(&"boss/cleaner/charge_rewindup"), WAY.lead_aim(b, b.tune(&"boss/cleaner/charge_lead")) if not b.combos.combo.is_empty() else Vector3.ZERO, false)
		return
	crashed.emit()
	_stunned(true)


## Her cleaning goes on: a run again after a windup of `seconds`, along `way` (none: at him).
func _run_again(seconds: float, way: Vector3, turn: bool) -> void:
	_rerun_sec = seconds
	_turning = turn
	again.emit(way)


## Her cleaning over (the Boss stuns her by it, §7а.4, §8яц.7). `by_crash` - by a crash, else her last run's slip.
func _stunned(by_crash: bool) -> void:
	charges_left = 0
	ended.emit(by_crash)
