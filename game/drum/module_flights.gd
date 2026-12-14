## The drum's modules that carry the hero (task 46 T4 - out of module_effects.gd): the
## ram (§8б: he flies along the aim, whoever he sweeps struck and pushed; the ram drive's
## swing) and the lunge (§8яб: to the target, the way's line cleared, the blow on
## arrival). ModuleEffects holds it (_flights); is_ramming / is_lunging stay its own.
## No class_name: preload("res://drum/module_flights.gd").
extends RefCounted

var fx: ModuleEffects
var _ram_left: float = 0.0
var _ram_start: Vector3 = Vector3.ZERO
var _ram_from: Vector3 = Vector3.ZERO
var _ram_direction: Vector3 = Vector3.FORWARD
## Instance ids of the enemies this flight has already hit.
var _ram_struck: Array[int] = []
var _ram_trace: ModuleEffects.Trace
var _lunge_left: float = 0.0
var _lunge_target: Node3D
var _lunge_start: Vector3 = Vector3.ZERO
var _lunge_trace: ModuleEffects.Trace


func _init(host: ModuleEffects) -> void:
	fx = host


## The lunge: a flight to the nearest shooter or healer with a clear line (no
## wall, no pit between), else to the nearest enemy in the cone along the aim,
## else a blind flight along it; untouchable in the air (Player.launch), it stops
## at a wall and never over a pit; the blow lands on arrival.
func _lunge() -> void:
	fx._drop_grab()
	var from := ModuleEffects._flat(fx._player.global_position)
	var run := lunge_run(from, fx._aim())
	var target: Node3D = run["target"]
	var direction: Vector3 = run["direction"]
	var distance: float = run["distance"]
	_lunge_target = target
	_lunge_start = from
	_lunge_left = distance / maxf(fx._preset_tune(&"module/lunge/speed"), 0.1)
	fx._lunge_flying = true
	if is_instance_valid(_lunge_trace):
		_lunge_trace.queue_free()
	# §8яд.5в (task 25, the lead): «Стриж»'s trail and landing white, no teal.
	_lunge_trace = fx._strip(from, from, ModuleEffects.PLAYER_RADIUS * 2.0, ChamberFx.FLASH_WHITE, 0.0)
	if distance > 0.01 and fx._player.has_method(&"launch"):
		fx._player.call(&"launch", direction, distance, _lunge_left)
	if _lunge_left <= 0.0:
		_arrive()


## Where the lunge from `from` with the aim `aim` goes - {target (null: a blind
## flight along the aim), direction, distance}: the flight's own, and its aim's
## line (task 51.8, drum/aim_shape.gd).
func lunge_run(from: Vector3, aim: Vector3) -> Dictionary:
	var target := lunge_target_from(from, aim)
	var direction := aim
	var distance := 0.0
	if target != null:
		var offset := ModuleEffects._flat(target.global_position) - from
		if offset.length() >= ModuleEffects.POINT_BLANK:
			direction = offset.normalized()
		var body: float = target.get(&"body_radius") if target.get(&"body_radius") != null else ModuleEffects.PLAYER_RADIUS
		distance = maxf(offset.length() - body - ModuleEffects.PLAYER_RADIUS - ModuleEffects.LUNGE_GAP, 0.0)
	else:
		distance = _clear_run(from, direction, fx._preset_tune(&"module/lunge/blind_distance"))
	return {"target": target, "direction": direction, "distance": distance}


## Who the lunge from `from` would fly to with the aim `aim`; null: nobody.
func lunge_target_from(from: Vector3, aim: Vector3) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for enemy in fx._targets():
		var role: Variant = enemy.get(&"role")
		if role != ModuleEffects.ROLE_SHOOTER and role != ModuleEffects.ROLE_SUPPORT:
			continue
		var distance := (ModuleEffects._flat(enemy.global_position) - from).length()
		if distance <= fx._preset_tune(&"module/lunge/range") and distance < best_distance and clear_line(from, enemy.global_position):
			best = enemy
			best_distance = distance
	if best != null:
		return best
	var half := deg_to_rad(fx._preset_tune(&"module/lunge/cone_deg")) * 0.5
	for enemy in fx._targets():
		var offset := ModuleEffects._flat(enemy.global_position) - from
		var distance := offset.length()
		if distance > fx._preset_tune(&"module/lunge/cone_range") or distance >= best_distance:
			continue
		if distance >= ModuleEffects.POINT_BLANK and aim.angle_to(offset / distance) > half:
			continue
		if clear_line(from, enemy.global_position):
			best = enemy
			best_distance = distance
	return best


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
	if is_instance_valid(_lunge_trace) and is_instance_valid(fx._player):
		fx._place_strip(_lunge_trace, _lunge_start, ModuleEffects._flat(fx._player.global_position), ModuleEffects.PLAYER_RADIUS * 2.0)
	var flying := _lunge_left > 0.0
	if not flying and is_instance_valid(fx._player) and fx._player.has_method(&"is_launching"):
		var still: Variant = fx._player.call(&"is_launching")
		flying = still is bool and still and _lunge_left > -ModuleEffects.RAM_GRACE_SEC
	if not flying:
		_arrive()


## The blow of the lunge where it landed: the target (if it is there), and the
## rest within the splash.
func _arrive() -> void:
	fx._lunge_flying = false
	if is_instance_valid(_lunge_trace):
		_lunge_trace.begin(_lunge_trace.mesh, Color(ChamberFx.FLASH_WHITE, ModuleEffects.TRACE_ALPHA), ModuleEffects.TRACE_SEC)
		fx._traces.append(_lunge_trace)
	_lunge_trace = null
	if not fx._player_alive():
		return
	var here := ModuleEffects._flat(fx._player.global_position)
	# The target may be freed during the flight: checked before it goes into a typed variable.
	var held: Variant = _lunge_target
	_lunge_target = null
	var target: Node3D = held as Node3D if is_instance_valid(held) else null
	if target != null and fx._targets().has(target):
		var body: float = target.get(&"body_radius") if target.get(&"body_radius") != null else ModuleEffects.PLAYER_RADIUS
		var offset := ModuleEffects._flat(target.global_position) - here
		if offset.length() <= body + ModuleEffects.PLAYER_RADIUS + ModuleEffects.LUNGE_GAP + ModuleEffects.ARRIVAL_SLACK:
			fx._strike(target, fx._preset_tune(&"module/lunge/damage"), offset.normalized() if offset.length() >= ModuleEffects.POINT_BLANK else fx._aim(), 0.0, &"lunge")
		else:
			target = null
	var radius := fx._preset_tune(&"module/lunge/splash_radius")
	for enemy in fx._targets():
		if enemy == target:
			continue
		var offset := ModuleEffects._flat(enemy.global_position) - here
		if offset.length() > radius:
			continue
		var away := fx._aim() if offset.length() < ModuleEffects.POINT_BLANK else offset.normalized()
		fx._strike(enemy, fx._preset_tune(&"module/lunge/splash_damage"), away, fx._preset_tune(&"module/lunge/splash_knockback"), &"lunge")
	fx._ring(here, radius, ChamberFx.FLASH_WHITE, ModuleEffects.TRACE_SEC, 0.4)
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


## Rules §8яб.5 (task 23): «Таран-привод» - a wide swing before the hero (its arc
## `arc_deg` and `reach`): everyone in it struck `damage` (×`scale`) and thrown
## `knockback` away; the floor of the swing wet `wet_sec` (WetFloor: a push over
## it slides half as far again).
func ram_swing(arc_deg: float, reach: float, damage: float, knockback: float, wet_sec: float, scale: float = 1.0, wet_friction: float = WetFloor.FRICTION) -> void:
	if not fx._player_alive():
		return
	var centre := ModuleEffects._flat(fx._player.global_position)
	var aim := fx._aim()
	var half := deg_to_rad(arc_deg) * 0.5
	var wet := WetFloor.new().setup(centre, aim, reach, arc_deg, wet_sec, wet_friction)
	var room := fx.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	(room if room != null else fx).add_child(wet)
	for enemy in fx._targets():
		var offset := ModuleEffects._flat(enemy.global_position) - centre
		var body: Variant = enemy.get(&"body_radius")
		if offset.length() > reach + (float(body) if body != null else 0.4):
			continue
		if offset.length() > ModuleEffects.POINT_BLANK and aim.angle_to(offset.normalized()) > half:
			continue
		var away := offset.normalized() if offset.length() > ModuleEffects.POINT_BLANK else aim
		fx._strike(enemy, damage * scale, away, knockback, ModuleEffects.RAM_DRIVE_TAG)
	# Rules §8яб.8 with §8яд.5в: a wide grey-white wet sheen, splashes and mist
	# off the wet floor.
	ChamberFx.swing(fx, centre, aim, reach, half)
	ChamberFx.splash(fx, centre, aim, reach)
