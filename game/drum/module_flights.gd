## The drum's modules that carry the hero (task 46 T4 - out of module_effects.gd): the
## ram (§8б: he flies along the aim, whoever he sweeps struck and pushed; the ram drive's
## swing) and «Стриж», the lunge (task 65.10: along the aim, its lane blown up behind
## him, a blast where he lands). ModuleEffects holds it (_flights); is_ramming /
## is_lunging stay its own. No class_name: preload("res://drum/module_flights.gd").
extends RefCounted

## The lane's dust is kicked up every this many metres he flies, this fast.
const LANE_PUFF_STEP := 1.5
const LANE_PUFF_SPEED := 7.0
## The lane's white on the floor: 2 m of it at full white read as a slab (the frame of 65.10).
const LANE_ALPHA := 0.4
## His landing's blast: the dull wave of «Кинетик» (task 47.7b), a light shake.
const LANDING_SOUND := &"kinetic_wave"
const LANDING_SHAKE := 0.3

var fx: ModuleEffects
var _ram_left: float = 0.0
var _ram_start: Vector3 = Vector3.ZERO
var _ram_from: Vector3 = Vector3.ZERO
var _ram_direction: Vector3 = Vector3.FORWARD
## Instance ids of the enemies this flight has already hit.
var _ram_struck: Array[int] = []
var _ram_trace: ModuleEffects.Trace
var _lunge_left: float = 0.0
var _lunge_start: Vector3 = Vector3.ZERO
var _lunge_direction: Vector3 = Vector3.FORWARD
## Where the last sweep of the lane ended; where its dust was last kicked up.
var _lunge_from: Vector3 = Vector3.ZERO
var _lunge_puff: Vector3 = Vector3.ZERO
## Instance ids of the enemies this lane has already blown up.
var _lunge_struck: Array[int] = []
var _lunge_trace: ModuleEffects.Trace


func _init(host: ModuleEffects) -> void:
	fx = host


## «Стриж» (rules §3а, §8яъ; task 65.10, the author: «стрижу дать просто взрыв
## полосой»): he flies module/lunge/lane along the aim, untouchable (Player.launch),
## short of a wall or a pit; the lane he has passed blows up behind him (_sweep_lunge)
## and a blast meets him where he lands (_arrive).
func _lunge() -> void:
	fx._drop_grab()
	var from := ModuleEffects._flat(fx._player.global_position)
	var run := lunge_run(from, fx._aim())
	var distance: float = run["distance"]
	_lunge_direction = run["direction"]
	_lunge_start = from
	_lunge_from = from
	_lunge_puff = from
	_lunge_struck.clear()
	_lunge_left = distance / maxf(fx._preset_tune(&"module/lunge/speed"), 0.1)
	fx._lunge_flying = true
	if is_instance_valid(_lunge_trace):
		_lunge_trace.queue_free()
	# §8яд.5в (task 25, the lead): «Стриж»'s trail and landing white, no teal; the lane's width (65.10).
	_lunge_trace = fx._strip(from, from, fx._preset_tune(&"module/lunge/width"), ChamberFx.FLASH_WHITE, 0.0)
	(_lunge_trace.material_override as StandardMaterial3D).albedo_color.a = LANE_ALPHA
	if distance > 0.01 and fx._player.has_method(&"launch"):
		fx._player.call(&"launch", _lunge_direction, distance, _lunge_left)
	_sweep_lunge()
	if _lunge_left <= 0.0:
		_arrive()


## Where the lunge from `from` with the aim `aim` goes - {direction, distance}: the
## aim, module/lunge/lane short of a wall or a pit; its aim's echo too (drum/aim_shape.gd).
func lunge_run(from: Vector3, aim: Vector3) -> Dictionary:
	return {"direction": aim, "distance": _clear_run(from, aim, fx._preset_tune(&"module/lunge/lane"))}


## No wall (a `world` body) and no pit between two points on the floor.
func clear_line(from: Vector3, to: Vector3) -> bool:
	var a := ModuleEffects._flat(from)
	var b := ModuleEffects._flat(to)
	var query := PhysicsRayQueryParameters3D.create(
		a + Vector3(0.0, ModuleEffects.LINE_HEIGHT, 0.0), b + Vector3(0.0, ModuleEffects.LINE_HEIGHT, 0.0), Layers.WORLD
	)
	if not fx._player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return false
	var arena := fx._arena()
	if arena == null:
		return true
	var length := (b - a).length()
	var steps := ceili(length / ModuleEffects.PIT_STEP)
	for i in range(1, steps):
		if arena.over_pit(a.lerp(b, float(i) / steps)):
			return false
	return true


## How far a body flies from `from` along `direction`, `limit` at most, short of
## a wall or a pit by PIT_MARGIN.
func _clear_run(from: Vector3, direction: Vector3, limit: float) -> float:
	var reach := limit
	var query := PhysicsRayQueryParameters3D.create(
		from + Vector3(0.0, ModuleEffects.LINE_HEIGHT, 0.0), from + direction * limit + Vector3(0.0, ModuleEffects.LINE_HEIGHT, 0.0), Layers.WORLD
	)
	var hit := fx._player.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		reach = maxf((ModuleEffects._flat(hit["position"]) - from).length() - ModuleEffects.PIT_MARGIN, 0.0)
	var arena := fx._arena()
	if arena == null:
		return reach
	var travelled := 0.0
	while travelled + ModuleEffects.PIT_STEP <= reach:
		if arena.over_pit(from + direction * (travelled + ModuleEffects.PIT_STEP), ModuleEffects.PIT_MARGIN):
			return travelled
		travelled += ModuleEffects.PIT_STEP
	return reach


func _advance_lunge(delta: float) -> void:
	_lunge_left -= delta
	_sweep_lunge()
	if not fx._lunge_flying:
		return
	var flying := _lunge_left > 0.0
	if not flying and is_instance_valid(fx._player) and fx._player.has_method(&"is_launching"):
		var still: Variant = fx._player.call(&"is_launching")
		flying = still is bool and still and _lunge_left > -ModuleEffects.RAM_GRACE_SEC
	if not flying:
		_arrive()


## The lane blows up behind him: whoever stands within half module/lunge/width of the
## stretch he covered since the last sweep takes module/lunge/lane_damage once and is
## thrown aside off the axis (one right on it to the left of the flight); the dust kicked
## up along it every LANE_PUFF_STEP metres.
func _sweep_lunge() -> void:
	if not is_instance_valid(fx._player):
		fx._lunge_flying = false
		return
	var here := ModuleEffects._flat(fx._player.global_position)
	var half_width := fx._preset_tune(&"module/lunge/width") * 0.5
	var stretch := here - _lunge_from
	var way := stretch.normalized() if stretch.length() >= ModuleEffects.POINT_BLANK else _lunge_direction
	var left := Vector3(way.z, 0.0, -way.x)
	for enemy in fx._targets():
		var id := enemy.get_instance_id()
		if _lunge_struck.has(id) or stretch.length() < ModuleEffects.POINT_BLANK:
			continue
		# Only the stretch passed: one still ahead of him waits for the lane to reach it.
		var at := ModuleEffects._flat(enemy.global_position)
		var along := (at - _lunge_from).dot(way)
		if along < 0.0 or along > stretch.length():
			continue
		var aside := at - (_lunge_from + way * along)
		if aside.length() > half_width:
			continue
		_lunge_struck.append(id)
		var push := aside.normalized() if aside.length() >= ModuleEffects.POINT_BLANK else left
		fx._strike(enemy, fx._preset_tune(&"module/lunge/lane_damage"), push, fx._preset_tune(&"module/lunge/lane_knockback"), &"lunge")
	while _lunge_puff.distance_to(here) >= LANE_PUFF_STEP:
		_lunge_puff = _lunge_puff.move_toward(here, LANE_PUFF_STEP)
		ChamberFx.dust(fx, _lunge_puff, LANE_PUFF_SPEED)
	_lunge_from = here
	if is_instance_valid(_lunge_trace):
		fx._place_strip(_lunge_trace, _lunge_start, here, fx._preset_tune(&"module/lunge/width"))


## Where he lands: everyone within module/lunge/splash_radius takes splash_damage and
## is thrown away - a white flash, the floor's dust round, a dull blast.
func _arrive() -> void:
	fx._lunge_flying = false
	if is_instance_valid(_lunge_trace):
		_lunge_trace.begin(_lunge_trace.mesh, Color(ChamberFx.FLASH_WHITE, LANE_ALPHA), ModuleEffects.TRACE_SEC)
		fx._traces.append(_lunge_trace)
	_lunge_trace = null
	if not fx._player_alive():
		fx._cast_scale = 1.0
		fx._cast_reach = 1.0
		return
	var here := ModuleEffects._flat(fx._player.global_position)
	var radius := fx._preset_tune(&"module/lunge/splash_radius")
	for enemy in fx._targets():
		var offset := ModuleEffects._flat(enemy.global_position) - here
		if offset.length() > radius:
			continue
		var away := _lunge_direction if offset.length() < ModuleEffects.POINT_BLANK else offset.normalized()
		fx._strike(enemy, fx._preset_tune(&"module/lunge/splash_damage"), away, fx._preset_tune(&"module/lunge/splash_knockback"), &"lunge")
	fx._ring(here, radius, ChamberFx.FLASH_WHITE, ModuleEffects.TRACE_SEC, 0.4)
	ChamberFx.flash(fx, here, ChamberFx.FLASH_WHITE, 6.0, 0.18, radius * 2.5)
	ChamberFx.dust_ring(fx, here, radius)
	Events.sfx.emit(LANDING_SOUND, Vector3.INF)
	Events.camera_shake_requested.emit(LANDING_SHAKE)
	fx._cast_scale = 1.0
	fx._cast_reach = 1.0


## A flight along the aim: everyone the player passes within half the lane's
## width is hurt once and thrown forward and aside; over a hole as a dash (41).
func _ram() -> void:
	fx._drop_grab()
	_ram_direction = fx._aim()
	_ram_start = ModuleEffects._flat(fx._player.global_position)
	_ram_from = _ram_start
	_ram_struck.clear()
	_ram_left = fx._tune(&"mod/ram_duration")
	fx._ram_flying = true
	if is_instance_valid(_ram_trace):
		_ram_trace.queue_free()
	_ram_trace = fx._strip(_ram_start, _ram_start, fx._tune(&"mod/ram_width"), Palette.HERO, 0.0)
	if fx._player.has_method(&"launch"):
		fx._player.call(&"launch", _ram_direction, fx._tune(&"mod/ram_distance"), _ram_left, true)
	else:
		push_warning("ModuleEffects: the player has no launch(), the ram stays in place")
	_sweep_ram()


func _advance_ram(delta: float) -> void:
	_ram_left -= delta
	_sweep_ram()
	var flying := _ram_left > 0.0
	if not flying and is_instance_valid(fx._player) and fx._player.has_method(&"is_launching"):
		var still: Variant = fx._player.call(&"is_launching")
		flying = still is bool and still and _ram_left > -ModuleEffects.RAM_GRACE_SEC
	if flying:
		return
	fx._ram_flying = false
	fx._cast_scale = 1.0
	fx._cast_reach = 1.0
	if is_instance_valid(_ram_trace):
		# The lane stays for a moment after the flight, then fades like any trace.
		_ram_trace.begin(_ram_trace.mesh, Color(Palette.HERO, ModuleEffects.TRACE_ALPHA), ModuleEffects.TRACE_SEC)
		fx._traces.append(_ram_trace)
	_ram_trace = null


## Hits whoever stands by the stretch the player covered since the last sweep.
func _sweep_ram() -> void:
	if not is_instance_valid(fx._player):
		fx._ram_flying = false
		return
	var here := ModuleEffects._flat(fx._player.global_position)
	var half_width := fx._tune(&"mod/ram_width") * 0.5
	for enemy in fx._targets():
		var id := enemy.get_instance_id()
		if _ram_struck.has(id):
			continue
		var at := ModuleEffects._flat(enemy.global_position)
		var nearest := Geometry3D.get_closest_point_to_segment(at, _ram_from, here)
		var aside := at - nearest
		if aside.length() > half_width:
			continue
		_ram_struck.append(id)
		var push := _ram_direction
		if aside.length() >= ModuleEffects.POINT_BLANK:
			push = (aside.normalized() + _ram_direction).normalized()
		fx._strike(enemy, fx._tune(&"mod/ram_damage"), push, fx._tune(&"mod/ram_knockback"), &"ram")
	_ram_from = here
	if is_instance_valid(_ram_trace):
		fx._place_strip(_ram_trace, _ram_start, here, fx._tune(&"mod/ram_width"))
