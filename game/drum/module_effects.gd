## Performs the ten drum modules: takes DrumController.module_cast and does what
## the module does to the player and the enemies. Every number is a `mod/*` key.
##
## Enemies are the members of the group `enemies` that are alive and past their
## spawn mark; distances are measured between centres on the floor. Damage goes
## only through PlayerDamage.hit() and Hurtbox.take_hit(), so psychosis scales it
## and the victim applies its own knockback.
##
## Time moves only through advance(), which _physics_process calls: the rage
## timer, the fire zones, the flight of the ram, the rewind history and the
## floor traces all stand still on pause.
## Rules: docs/features/drum-brawl/design.md, section 4.
##
## The drum presets (rules §3а) fire their modules with numbers of their own,
## `module/<id>/...` (PRESET_TUNING): the wave of the steps, the lunge (a flight
## to a shooter or a healer, a blow on arrival) and the stun (a cone that drops
## every attack begun). The old drum (`drum/preset` -1) keeps the `mod/*` ones.
class_name ModuleEffects
extends Node

## The one place where the defaults of the module keys live.
const TUNING: Dictionary[StringName, float] = {
	&"mod/wave_radius": 4.5,
	&"mod/wave_damage": 30.0,
	&"mod/wave_knockback": 14.0,
	&"mod/ram_distance": 7.0,
	&"mod/ram_duration": 0.27,
	&"mod/ram_width": 1.6,
	&"mod/ram_damage": 30.0,
	&"mod/ram_knockback": 10.0,
	&"mod/uppercut_arc_deg": 120.0,
	&"mod/uppercut_range": 3.0,
	&"mod/uppercut_damage": 15.0,
	&"mod/uppercut_stun": 1.0,
	&"mod/chain_targets": 4.0,
	&"mod/chain_damage": 35.0,
	&"mod/chain_first_range": 7.0,
	&"mod/chain_jump_range": 5.0,
	&"mod/chain_stun": 0.3,
	&"mod/arson_length": 5.0,
	&"mod/arson_width": 3.0,
	&"mod/arson_sec": 3.0,
	&"mod/arson_tick_damage": 3.0,
	&"mod/arson_tick_sec": 0.25,
	&"mod/stim_heal": 30.0,
	&"mod/casing_hits": 2.0,
	&"mod/heartburst_radius": 7.0,
	&"mod/heartburst_damage": 60.0,
	&"mod/heartburst_knockback": 16.0,
	&"mod/heartburst_psychosis": 10.0,
	## Rules §8в.11: the loop's cursed shot - a blast round the hero, the
	## strongest of the drum (over «Синтез Корчатова»: 7 m, 60, 16); damage and
	## push times `drum/cursed_power`.
	&"mod/cursed_radius": 8.0,
	&"mod/cursed_damage": 80.0,
	&"mod/cursed_knockback": 18.0,
	&"mod/rage_sec": 5.0,
	&"mod/rage_scale": 2.0,
	&"mod/rage_psychosis": 6.0,
	&"mod/rewind_sec": 3.0,
}

## The numbers of the modules of the drum presets (rules §3а).
const PRESET_TUNING: Dictionary[StringName, float] = {
	&"module/wave/radius": 5.0,
	&"module/wave/damage": 25.0,
	&"module/wave/knockback": 14.0,
	## The brute is thrown this fast whatever its weight.
	&"module/wave/brute_knockback": 7.0,
	## A shooter or a healer this near with a clear line is the lunge's target.
	&"module/lunge/range": 16.0,
	## Else the nearest enemy in this cone along the aim, this near.
	&"module/lunge/cone_deg": 60.0,
	&"module/lunge/cone_range": 10.0,
	## Else a flight this long along the aim, with no blow.
	&"module/lunge/blind_distance": 6.0,
	&"module/lunge/speed": 32.0,
	## Any target (R-32: a shooter has 40 health, a healer 35).
	&"module/lunge/damage": 55.0,
	## Everyone else this near the point of arrival: this much and thrown away.
	&"module/lunge/splash_radius": 2.0,
	&"module/lunge/splash_damage": 15.0,
	&"module/lunge/splash_knockback": 10.0,
	&"module/stun/cone_deg": 90.0,
	&"module/stun/range": 7.0,
	&"module/stun/seconds": 2.0,
	&"module/stun/damage": 10.0,
	## Step 3 and on (rules §3а): the chain, the arson, the casing, stronger than §4.
	&"module/chain/targets": 5.0,
	&"module/chain/damage": 25.0,
	&"module/chain/first_range": 8.0,
	&"module/chain/jump_range": 6.0,
	&"module/chain/stun": 1.0,
	&"module/arson/length": 6.0,
	&"module/arson/width": 3.0,
	&"module/arson/sec": 4.0,
	&"module/arson/tick_damage": 4.0,
	&"module/arson/tick_sec": 0.25,
	## One who left the fire burns on this much a second, this long.
	&"module/arson/afterburn_dps": 8.0,
	&"module/arson/afterburn_sec": 3.0,
	&"module/casing/hits": 3.0,
}

const ENEMY_GROUP := &"enemies"
## The lunge stops this far short of its target's body; the hero's own radius.
const LUNGE_GAP := 0.3
const PLAYER_RADIUS := 0.4
## The lunge's line is looked over for walls at this height and for pits in steps of this.
const LINE_HEIGHT := 1.0
const PIT_STEP := 0.25
## The blind lunge stops this short of a wall or a pit.
const PIT_MARGIN := 0.5
## On arrival the target is struck when it is within this of the hero's body.
const ARRIVAL_SLACK := 1.0
const ROLE_SHOOTER := &"shooter"
const ROLE_SUPPORT := &"support"
const ROLE_BRUTE := &"brute"
## Source id of the rage modifier in Tuning, and the key it multiplies.
const RAGE_SOURCE := &"rage"
const RAGE_KEY := &"fists/damage_scale"
## The grab under the player: a ram and a rewind break its hold.
const GRAB_PATH := ^"WeaponMount/Grab"
const GRAB_BROKEN := &"broken"
## Closer than this a target has no usable direction.
const POINT_BLANK := 0.05
## HitInfo.tag of the loop's cursed blast (rules §8в.11).
const CURSED_TAG := &"cursed"
## The ram keeps sweeping this long after its time is up: the flight ends on a tick.
const RAM_GRACE_SEC := 0.05
## Rules §8щ.2 («Таран-привод», Trophies.ram_drive): one it dragged counts as
## dragged this long after its last sweep (its wall's blow stuns longer).
const RAM_DRAG_AFTER := 1.0
const RAM_DRIVE_TAG := &"ram_drive"

## Floor traces: seconds on screen, height above the floor, thickness.
const TRACE_SEC := 0.35
const CHAIN_TRACE_SEC := 0.15
const TRACE_HEIGHT := 0.06
const RING_WIDTH := 0.25
const BOLT_HEIGHT := 1.0
const BOLT_WIDTH := 0.14
const SELF_RING_RADIUS := 1.1
const SECTOR_SEGMENTS := 12
const TRACE_ALPHA := 0.75
const ZONE_ALPHA := 0.45
const ZONE_FADE_SEC := 0.3


## A flat mark that fades and is removed by ModuleEffects.advance().
class Trace:
	extends MeshInstance3D

	## Rings start at this share of their size and open up; 1 keeps the size.
	var grow_from: float = 1.0
	## The scale at full size (a ring is a flattened torus).
	var base_scale: Vector3 = Vector3.ONE
	var _life: float = 0.0
	var _left: float = 0.0
	var _alpha: float = 1.0
	var _material: StandardMaterial3D

	func begin(p_mesh: Mesh, color: Color, seconds: float) -> void:
		mesh = p_mesh
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.albedo_color = color
		material_override = _material
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Appears in place: interpolation would smear it from the origin.
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_alpha = color.a
		_life = maxf(seconds, 0.001)
		_left = _life

	## True when the trace is over.
	func advance(delta: float) -> bool:
		_left -= delta
		if _left <= 0.0:
			return true
		var done := 1.0 - _left / _life
		_material.albedo_color.a = _alpha * (1.0 - done)
		if grow_from < 1.0:
			var size := lerpf(grow_from, 1.0, minf(done * 2.5, 1.0))
			scale = base_scale * Vector3(size, 1.0, size)
		return false


## The burning strip of the arson module. ModuleEffects moves its time.
class FireZone:
	extends Node3D

	var origin: Vector3 = Vector3.ZERO
	var direction: Vector3 = Vector3.FORWARD
	var length: float = 0.0
	var width: float = 0.0
	var life: float = 0.0
	var tick_sec: float = 0.0
	var age: float = 0.0
	var next_tick_at: float = 0.0
	var ticks: int = 0
	var material: StandardMaterial3D
	var tick_damage: float = 0.0
	## Rules §3а: one burnt by the zone who leaves it burns on (0: no afterburn).
	var afterburn_dps: float = 0.0
	var afterburn_sec: float = 0.0

	## True when `point` (world, any height) is on the strip.
	func covers(point: Vector3) -> bool:
		var offset := Vector3(point.x - origin.x, 0.0, point.z - origin.z)
		var along := offset.dot(direction)
		if along < 0.0 or along > length:
			return false
		var right := Vector3(-direction.z, 0.0, direction.x)
		return absf(offset.dot(right)) <= width * 0.5


var _controller: DrumController
var _player: Node3D
var _health: Health

## Game seconds, moved by advance().
var _clock: float = 0.0
## Rules §8щ.3 («Встречный план», Trophies): the next module's shot this many
## times as strong; read as it is cast (cast_scale() for its hits), then 1 again.
var next_scale: float = 1.0
var _cast_scale: float = 1.0
## The scale of the shot last cast, kept (Trophies' own shots read it after the cast).
var _shot_scale: float = 1.0
## Where the player was and with how much health, one entry per advance(); the
## first entry is the one a rewind returns to.
var _history_time: PackedFloat64Array = PackedFloat64Array()
var _history_place: PackedVector3Array = PackedVector3Array()
var _history_hp: PackedFloat64Array = PackedFloat64Array()

var _rage_left: float = 0.0

var _ram_flying: bool = false
var _ram_left: float = 0.0
var _ram_start: Vector3 = Vector3.ZERO
var _ram_from: Vector3 = Vector3.ZERO
var _ram_direction: Vector3 = Vector3.FORWARD
## Instance ids of the enemies this flight has already hit.
var _ram_struck: Array[int] = []
## §8щ.2: the flight drags (the trophy's ram), whom it drags, till when each counts.
var _ram_drag: bool = false
var _ram_dragged: Array[Node3D] = []
var _drag_until: Dictionary[int, float] = {}
var _ram_trace: Trace

var _zones: Array[FireZone] = []
var _traces: Array[Trace] = []

## Enemies burning on after they left a fire zone: instance id ->
## {enemy, left (seconds), dps, tick (seconds to the next tick)}.
var _afterburn: Dictionary = {}

var _lunge_flying: bool = false
var _lunge_left: float = 0.0
var _lunge_target: Node3D
var _lunge_start: Vector3 = Vector3.ZERO
var _lunge_trace: Trace


func _ready() -> void:
	# Registers every key at start, so the debug HUD lists them before the first use.
	for key: StringName in TUNING:
		_tune(key)
	for key: StringName in PRESET_TUNING:
		_preset_tune(key)
	Events.player_died.connect(_on_player_died)


func _exit_tree() -> void:
	_end_rage()


func _physics_process(delta: float) -> void:
	advance(delta)


## Whose modules these are. `player` needs a Health child; the rest of the
## player contract (get_aim_direction, launch, teleport, set_casing) is called
## when it is there.
func setup(controller: DrumController, player: Node3D) -> void:
	if is_instance_valid(_controller) and _controller.module_cast.is_connected(cast):
		_controller.module_cast.disconnect(cast)
	if is_instance_valid(_controller) and _controller.skip_locked.is_connected(_on_skip_locked):
		_controller.skip_locked.disconnect(_on_skip_locked)
	if is_instance_valid(_controller) and _controller.cursed_cast.is_connected(cast_cursed):
		_controller.cursed_cast.disconnect(cast_cursed)
	_controller = controller
	_player = player
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.module_cast.connect(cast)
		controller.skip_locked.connect(_on_skip_locked)
		controller.cursed_cast.connect(cast_cursed)
	reset_history()


## Performs module `id` now. A module without a target still goes off.
func cast(id: StringName) -> void:
	_cast_scale = next_scale
	_shot_scale = next_scale
	next_scale = 1.0
	# Rules §8щ: a boss's active trophy is Trophies' own.
	if _player_alive() and not ModuleDb.is_trophy(id):
		_cast_module(id)
	# The scale is the shot's own: its flight's while it flies, its zone's (set as it is laid).
	if not _ram_flying and not _lunge_flying:
		_cast_scale = 1.0


func _cast_module(id: StringName) -> void:
	# Task 5 (rules §2а): a module breaks the small things by the hero.
	Breakables.module_blast(self, _player.global_position, Breakables.MODULE_REACH)
	if _preset_numbers():
		match id:
			&"wave":
				_preset_wave()
				return
			&"lunge":
				_lunge()
				return
			&"stun":
				_stun_cone()
				return
			&"chain":
				_chain_with(
					roundi(_preset_tune(&"module/chain/targets")), _preset_tune(&"module/chain/damage"),
					_preset_tune(&"module/chain/first_range"), _preset_tune(&"module/chain/jump_range"),
					_preset_tune(&"module/chain/stun")
				)
				return
			&"arson":
				_arson_zone(
					_preset_tune(&"module/arson/length"), _preset_tune(&"module/arson/width"),
					_preset_tune(&"module/arson/sec"), _preset_tune(&"module/arson/tick_damage"),
					_preset_tune(&"module/arson/tick_sec"), _preset_tune(&"module/arson/afterburn_dps"),
					_preset_tune(&"module/arson/afterburn_sec")
				)
				return
			&"casing":
				if _player.has_method(&"set_casing"):
					_player.call(&"set_casing", roundi(_preset_tune(&"module/casing/hits")))
				_self_ring(id)
				return
	match id:
		&"wave":
			_blast(id, _tune(&"mod/wave_radius"), _tune(&"mod/wave_damage"), _tune(&"mod/wave_knockback"))
		&"heartburst":
			_blast(
				id, _tune(&"mod/heartburst_radius"), _tune(&"mod/heartburst_damage"),
				_tune(&"mod/heartburst_knockback")
			)
			_add_psychosis(_tune(&"mod/heartburst_psychosis"))
		&"ram":
			_ram()
		&"uppercut":
			_uppercut()
		&"chain":
			_chain()
		&"arson":
			_arson()
		&"stim":
			_health.heal(_tune(&"mod/stim_heal"))
			_self_ring(id)
		&"casing":
			if _player.has_method(&"set_casing"):
				_player.call(&"set_casing", roundi(_tune(&"mod/casing_hits")))
			else:
				push_warning("ModuleEffects: the player has no set_casing()")
			_self_ring(id)
		&"rage":
			_rage()
		&"rewind":
			_rewind()
		_:
			push_error("ModuleEffects: no effect for module `%s`" % id)


## The loop's cursed shot (rules §8в.11): the blast round the hero -
## everyone within `mod/cursed_radius` hurt and thrown away, damage and push
## times `power`; its ring violet (the glitch's colour).
func cast_cursed(power: float) -> void:
	_cast_scale = 1.0
	if not _player_alive():
		return
	Breakables.module_blast(self, _player.global_position, Breakables.MODULE_REACH)
	var centre := _flat(_player.global_position)
	var radius := _tune(&"mod/cursed_radius")
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - centre
		if offset.length() > radius:
			continue
		var away := _aim() if offset.length() < POINT_BLANK else offset.normalized()
		_strike(enemy, _tune(&"mod/cursed_damage") * power, away, _tune(&"mod/cursed_knockback") * power, CURSED_TAG)
	_ring(centre, radius, Palette.GLITCH, TRACE_SEC, 0.2)


## One step of game time.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_clock += delta
	_record_history()
	if _rage_left > 0.0:
		_rage_left = maxf(_rage_left - delta, 0.0)
		if _rage_left <= 0.0:
			_end_rage()
	if _ram_flying:
		_advance_ram(delta)
	if _lunge_flying:
		_advance_lunge(delta)
	_advance_zones(delta)
	_advance_afterburn(delta)
	for i in range(_traces.size() - 1, -1, -1):
		var trace := _traces[i]
		if not is_instance_valid(trace):
			_traces.remove_at(i)
		elif trace.advance(delta):
			_traces.remove_at(i)
			trace.queue_free()


## Forgets where the player has been: call when a room is entered, so a rewind
## never leads out of it.
func reset_history() -> void:
	_history_time.clear()
	_history_place.clear()
	_history_hp.clear()


## Removes the fire still burning (a new room).
func clear_zones() -> void:
	for zone in _zones:
		if is_instance_valid(zone):
			zone.queue_free()
	_zones.clear()


func is_raging() -> bool:
	return _rage_left > 0.0


func rage_left() -> float:
	return _rage_left


func is_ramming() -> bool:
	return _ram_flying


## The lunge's flight is on.
func is_lunging() -> bool:
	return _lunge_flying


## What the lunge flies to now; null with no target (or no flight).
func lunge_target() -> Node3D:
	return _lunge_target if _lunge_flying and is_instance_valid(_lunge_target) else null


## Fire zones burning now.
func zone_count() -> int:
	return _zones.size()


## Seconds of history a rewind can go back by now (at most `mod/rewind_sec`).
func history_span() -> float:
	if _history_time.is_empty():
		return 0.0
	return _clock - _history_time[0]


# --- the modules of the drum presets (rules §3а) -------------------------------

## The modules of a preset drum take the `module/*` numbers.
func _preset_numbers() -> bool:
	return is_instance_valid(_controller) and not _controller.is_legacy()


## A wave at `centre` (rules §8б.11, «Кинетик»): everyone within `radius`
## takes `damage` and is pushed away at `push` m/s (by the hero, PlayerDamage).
func wave_at(centre: Vector3, radius: float, damage: float, push: float, tag: StringName) -> void:
	if not _player_alive():
		return
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - _flat(centre)
		if offset.length() > radius:
			continue
		var away := _aim() if offset.length() < POINT_BLANK else offset.normalized()
		_strike(enemy, damage, away, push, tag)
	_ring(_flat(centre), radius, Palette.HERO, TRACE_SEC, 0.2)


## The wave of the steps: everyone within its radius hurt and thrown away; the
## brute thrown at its own speed whatever its weight.
func _preset_wave() -> void:
	var centre := _flat(_player.global_position)
	var radius := _preset_tune(&"module/wave/radius")
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - centre
		if offset.length() > radius:
			continue
		var away := _aim() if offset.length() < POINT_BLANK else offset.normalized()
		var knockback := _preset_tune(&"module/wave/knockback")
		if enemy.get(&"role") == ROLE_BRUTE:
			var scale: float = enemy.call(&"_knockback_scale") if enemy.has_method(&"_knockback_scale") else 1.0
			knockback = _preset_tune(&"module/wave/brute_knockback") / maxf(scale, 0.01)
		_strike(enemy, _preset_tune(&"module/wave/damage"), away, knockback, &"wave")
	_ring(centre, radius, Palette.HERO, TRACE_SEC, 0.2)


## The lunge: a flight to the nearest shooter or healer with a clear line (no
## wall, no pit between), else to the nearest enemy in the cone along the aim,
## else a blind flight along it; untouchable in the air (Player.launch), it stops
## at a wall and never over a pit; the blow lands on arrival.
func _lunge() -> void:
	_drop_grab()
	var from := _flat(_player.global_position)
	var target := lunge_target_from(from, _aim())
	var direction := _aim()
	var distance := 0.0
	if target != null:
		var offset := _flat(target.global_position) - from
		if offset.length() >= POINT_BLANK:
			direction = offset.normalized()
		var body: float = target.get(&"body_radius") if target.get(&"body_radius") != null else PLAYER_RADIUS
		distance = maxf(offset.length() - body - PLAYER_RADIUS - LUNGE_GAP, 0.0)
	else:
		distance = _clear_run(from, direction, _preset_tune(&"module/lunge/blind_distance"))
	_lunge_target = target
	_lunge_start = from
	_lunge_left = distance / maxf(_preset_tune(&"module/lunge/speed"), 0.1)
	_lunge_flying = true
	if is_instance_valid(_lunge_trace):
		_lunge_trace.queue_free()
	_lunge_trace = _strip(from, from, PLAYER_RADIUS * 2.0, Palette.HERO, 0.0)
	if distance > 0.01 and _player.has_method(&"launch"):
		_player.call(&"launch", direction, distance, _lunge_left)
	if _lunge_left <= 0.0:
		_arrive()


## Who the lunge from `from` would fly to with the aim `aim`; null: nobody.
func lunge_target_from(from: Vector3, aim: Vector3) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for enemy in _targets():
		var role: Variant = enemy.get(&"role")
		if role != ROLE_SHOOTER and role != ROLE_SUPPORT:
			continue
		var distance := (_flat(enemy.global_position) - from).length()
		if distance <= _preset_tune(&"module/lunge/range") and distance < best_distance and clear_line(from, enemy.global_position):
			best = enemy
			best_distance = distance
	if best != null:
		return best
	var half := deg_to_rad(_preset_tune(&"module/lunge/cone_deg")) * 0.5
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - from
		var distance := offset.length()
		if distance > _preset_tune(&"module/lunge/cone_range") or distance >= best_distance:
			continue
		if distance >= POINT_BLANK and aim.angle_to(offset / distance) > half:
			continue
		if clear_line(from, enemy.global_position):
			best = enemy
			best_distance = distance
	return best


## No wall (a `world` body) and no pit between two points on the floor.
func clear_line(from: Vector3, to: Vector3) -> bool:
	var a := _flat(from)
	var b := _flat(to)
	var query := PhysicsRayQueryParameters3D.create(
		a + Vector3(0.0, LINE_HEIGHT, 0.0), b + Vector3(0.0, LINE_HEIGHT, 0.0), Layers.WORLD
	)
	if not _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return false
	var arena := _arena()
	if arena == null:
		return true
	var length := (b - a).length()
	var steps := ceili(length / PIT_STEP)
	for i in range(1, steps):
		if arena.over_pit(a.lerp(b, float(i) / steps)):
			return false
	return true


## How far a body flies from `from` along `direction`, `limit` at most, short of
## a wall or a pit by PIT_MARGIN.
func _clear_run(from: Vector3, direction: Vector3, limit: float) -> float:
	var reach := limit
	var query := PhysicsRayQueryParameters3D.create(
		from + Vector3(0.0, LINE_HEIGHT, 0.0), from + direction * limit + Vector3(0.0, LINE_HEIGHT, 0.0), Layers.WORLD
	)
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		reach = maxf((_flat(hit["position"]) - from).length() - PIT_MARGIN, 0.0)
	var arena := _arena()
	if arena == null:
		return reach
	var travelled := 0.0
	while travelled + PIT_STEP <= reach:
		if arena.over_pit(from + direction * (travelled + PIT_STEP), PIT_MARGIN):
			return travelled
		travelled += PIT_STEP
	return reach


func _advance_lunge(delta: float) -> void:
	_lunge_left -= delta
	if is_instance_valid(_lunge_trace) and is_instance_valid(_player):
		_place_strip(_lunge_trace, _lunge_start, _flat(_player.global_position), PLAYER_RADIUS * 2.0)
	var flying := _lunge_left > 0.0
	if not flying and is_instance_valid(_player) and _player.has_method(&"is_launching"):
		var still: Variant = _player.call(&"is_launching")
		flying = still is bool and still and _lunge_left > -RAM_GRACE_SEC
	if not flying:
		_arrive()


## The blow of the lunge where it landed: the target (if it is there), and the
## rest within the splash.
func _arrive() -> void:
	_lunge_flying = false
	if is_instance_valid(_lunge_trace):
		_lunge_trace.begin(_lunge_trace.mesh, Color(Palette.HERO, TRACE_ALPHA), TRACE_SEC)
		_traces.append(_lunge_trace)
	_lunge_trace = null
	if not _player_alive():
		return
	var here := _flat(_player.global_position)
	# The target may be freed during the flight: checked before it goes into a typed variable.
	var held: Variant = _lunge_target
	_lunge_target = null
	var target: Node3D = held as Node3D if is_instance_valid(held) else null
	if target != null and _targets().has(target):
		var body: float = target.get(&"body_radius") if target.get(&"body_radius") != null else PLAYER_RADIUS
		var offset := _flat(target.global_position) - here
		if offset.length() <= body + PLAYER_RADIUS + LUNGE_GAP + ARRIVAL_SLACK:
			_strike(target, _preset_tune(&"module/lunge/damage"), offset.normalized() if offset.length() >= POINT_BLANK else _aim(), 0.0, &"lunge")
		else:
			target = null
	var radius := _preset_tune(&"module/lunge/splash_radius")
	for enemy in _targets():
		if enemy == target:
			continue
		var offset := _flat(enemy.global_position) - here
		if offset.length() > radius:
			continue
		var away := _aim() if offset.length() < POINT_BLANK else offset.normalized()
		_strike(enemy, _preset_tune(&"module/lunge/splash_damage"), away, _preset_tune(&"module/lunge/splash_knockback"), &"lunge")
	_ring(here, radius, Palette.HERO, TRACE_SEC, 0.4)
	_cast_scale = 1.0


## The stun: everyone in the cone along the aim is stunned and their attack begun
## is dropped (the brute's windup, charge and grab too), with a little damage.
func _stun_cone() -> void:
	var centre := _flat(_player.global_position)
	var aim := _aim()
	var reach := _preset_tune(&"module/stun/range")
	var half := deg_to_rad(_preset_tune(&"module/stun/cone_deg")) * 0.5
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - centre
		var distance := offset.length()
		if distance > reach:
			continue
		var towards := aim
		if distance >= POINT_BLANK:
			towards = offset / distance
			if aim.angle_to(towards) > half:
				continue
		_strike(enemy, _preset_tune(&"module/stun/damage"), towards, 0.0, &"stun")
		_stun(enemy, _preset_tune(&"module/stun/seconds"))
	_sector(centre, aim, reach, half, Palette.HERO)


## Q of steps 2 and 3: the hero is busy with the drum (rules §3а.3).
func _on_skip_locked(seconds: float) -> void:
	if _player_alive() and _player.has_method(&"stun"):
		_player.call(&"stun", seconds)


func _arena() -> Arena:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(Arena.GROUP) as Arena


func _preset_tune(key: StringName) -> float:
	return Tuning.f(key, PRESET_TUNING[key])


# --- the modules ---------------------------------------------------------------

## Wave and heartburst: everyone around the player is hurt and thrown away from him.
func _blast(id: StringName, radius: float, damage: float, knockback: float) -> void:
	var centre := _flat(_player.global_position)
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - centre
		if offset.length() > radius:
			continue
		var away := _aim() if offset.length() < POINT_BLANK else offset.normalized()
		_strike(enemy, damage, away, knockback, id)
	_ring(centre, radius, Palette.HERO, TRACE_SEC, 0.2)


## A flight along the aim: everyone the player passes within half the lane's
## width is hurt once and thrown forward and aside.
## Rules §8щ.2 («Таран-привод»): the ram's flight that drags whom it strikes
## along ahead (and a wall's blow after it stuns them longer: Trophies), `scale`
## times as strong (the shot's: «Встречный план»).
func ram_drive(scale: float = 1.0) -> void:
	if not _player_alive():
		return
	_cast_scale = scale
	_ram(true)


## True while `enemy` counts as dragged by the trophy's ram (RAM_DRAG_AFTER).
func was_dragged(enemy: Node) -> bool:
	return enemy != null and float(_drag_until.get(enemy.get_instance_id(), -1.0)) >= _clock


func _ram(drag: bool = false) -> void:
	_ram_drag = drag
	_ram_dragged.clear()
	_drop_grab()
	_ram_direction = _aim()
	_ram_start = _flat(_player.global_position)
	_ram_from = _ram_start
	_ram_struck.clear()
	_ram_left = _tune(&"mod/ram_duration")
	_ram_flying = true
	if is_instance_valid(_ram_trace):
		_ram_trace.queue_free()
	_ram_trace = _strip(_ram_start, _ram_start, _tune(&"mod/ram_width"), Palette.HERO, 0.0)
	if _player.has_method(&"launch"):
		_player.call(&"launch", _ram_direction, _tune(&"mod/ram_distance"), _ram_left)
	else:
		push_warning("ModuleEffects: the player has no launch(), the ram stays in place")
	_sweep_ram()


func _advance_ram(delta: float) -> void:
	_ram_left -= delta
	_sweep_ram()
	var flying := _ram_left > 0.0
	if not flying and is_instance_valid(_player) and _player.has_method(&"is_launching"):
		var still: Variant = _player.call(&"is_launching")
		flying = still is bool and still and _ram_left > -RAM_GRACE_SEC
	if flying:
		return
	_ram_flying = false
	_cast_scale = 1.0
	if is_instance_valid(_ram_trace):
		# The lane stays for a moment after the flight, then fades like any trace.
		_ram_trace.begin(_ram_trace.mesh, Color(Palette.HERO, TRACE_ALPHA), TRACE_SEC)
		_traces.append(_ram_trace)
	_ram_trace = null


## Hits whoever stands by the stretch the player covered since the last sweep.
func _sweep_ram() -> void:
	if not is_instance_valid(_player):
		_ram_flying = false
		return
	var here := _flat(_player.global_position)
	var half_width := _tune(&"mod/ram_width") * 0.5
	for enemy in _targets():
		var id := enemy.get_instance_id()
		if _ram_struck.has(id):
			continue
		var at := _flat(enemy.global_position)
		var nearest := Geometry3D.get_closest_point_to_segment(at, _ram_from, here)
		var aside := at - nearest
		if aside.length() > half_width:
			continue
		_ram_struck.append(id)
		if _ram_drag:
			# §8щ.2: struck straight ahead and dragged along, not thrown aside.
			_strike(enemy, _tune(&"mod/ram_damage"), _ram_direction, 0.0, RAM_DRIVE_TAG)
			_ram_dragged.append(enemy)
			continue
		var push := _ram_direction
		if aside.length() >= POINT_BLANK:
			push = (aside.normalized() + _ram_direction).normalized()
		_strike(enemy, _tune(&"mod/ram_damage"), push, _tune(&"mod/ram_knockback"), &"ram")
	if _ram_drag:
		_drag()
	_ram_from = here
	if is_instance_valid(_ram_trace):
		_place_strip(_ram_trace, _ram_start, here, _tune(&"mod/ram_width"))


## §8щ.2: the dragged ones carried ahead at the flight's speed (pushed on as
## they fall behind it); what carries them on after it slams them into a wall.
func _drag() -> void:
	var speed := _tune(&"mod/ram_distance") / maxf(_tune(&"mod/ram_duration"), 0.05)
	var alive := _targets()
	for index in range(_ram_dragged.size() - 1, -1, -1):
		var enemy := _ram_dragged[index]
		if not is_instance_valid(enemy) or not alive.has(enemy):
			_ram_dragged.remove_at(index)
			continue
		_drag_until[enemy.get_instance_id()] = _clock + RAM_DRAG_AFTER
		if not enemy.has_method(&"apply_knockback") or not enemy.has_method(&"knockback_velocity"):
			continue
		var now: Vector3 = enemy.call(&"knockback_velocity")
		var along := now.dot(_ram_direction)
		if along < speed:
			enemy.call(&"apply_knockback", _ram_direction * (speed - along))


## Everyone in the arc before the aim is hurt and left helpless.
func _uppercut() -> void:
	var centre := _flat(_player.global_position)
	var aim := _aim()
	var reach := _tune(&"mod/uppercut_range")
	var half_arc := deg_to_rad(_tune(&"mod/uppercut_arc_deg")) * 0.5
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - centre
		var distance := offset.length()
		if distance > reach:
			continue
		var towards := aim
		if distance >= POINT_BLANK:
			towards = offset / distance
			if aim.angle_to(towards) > half_arc:
				continue
		_strike(enemy, _tune(&"mod/uppercut_damage"), towards, 0.0, &"uppercut")
		_stun(enemy, _tune(&"mod/uppercut_stun"))
	_sector(centre, aim, reach, half_arc, Palette.HERO)


## A bolt to the nearest enemy that jumps on to the nearest one not hit yet.
func _chain() -> void:
	_chain_with(
		roundi(_tune(&"mod/chain_targets")), _tune(&"mod/chain_damage"), _tune(&"mod/chain_first_range"),
		_tune(&"mod/chain_jump_range"), _tune(&"mod/chain_stun")
	)


## The chain with its numbers: `targets` at most, `damage` and `stun` each, the
## first within `first_range`, each jump within `jump_range`.
func _chain_with(targets: int, damage: float, first_range: float, jump_range: float, stun: float) -> void:
	var from := _flat(_player.global_position)
	var reach := first_range
	var left := maxi(targets, 0)
	# Rules §8ц.3: grounded ones - the discharge never jumps to them.
	var candidates := _targets().filter(func(enemy: Node3D) -> bool: return not HouseGuard.against(enemy, &"chain"))
	var color := Palette.HERO
	while left > 0:
		var next: Node3D = null
		var best := INF
		for enemy in candidates:
			var distance := (_flat(enemy.global_position) - from).length()
			if distance <= reach and distance < best:
				best = distance
				next = enemy
		if next == null:
			break
		candidates.erase(next)
		var to := _flat(next.global_position)
		var along := (to - from).normalized() if best >= POINT_BLANK else _aim()
		_bolt(from, to, color)
		_strike(next, damage, along, 0.0, &"chain")
		_stun(next, stun)
		from = to
		reach = jump_range
		left -= 1
	if left == maxi(targets, 0):
		# Nobody in reach: the discharge is still seen.
		_self_ring(&"chain")


## A strip of fire before the player that burns enemies standing on it.
func _arson() -> void:
	_arson_zone(
		_tune(&"mod/arson_length"), _tune(&"mod/arson_width"), _tune(&"mod/arson_sec"),
		_tune(&"mod/arson_tick_damage"), _tune(&"mod/arson_tick_sec"), 0.0, 0.0
	)


## The arson with its numbers; with `afterburn_sec` one burnt by it burns on
## `afterburn_dps` after he leaves the strip (rules §3а).
func _arson_zone(length: float, width: float, life: float, tick_damage: float, tick_sec: float,
		afterburn_dps: float, afterburn_sec: float) -> void:
	var zone := FireZone.new()
	zone.name = "FireZone"
	zone.origin = _flat(_player.global_position)
	zone.direction = _aim()
	zone.length = length
	zone.width = width
	zone.life = life
	zone.tick_sec = maxf(tick_sec, 0.01)
	# §8щ.3: a stronger shot's fire burns stronger (its ticks come after the cast).
	zone.tick_damage = tick_damage * _cast_scale
	zone.afterburn_dps = afterburn_dps * _cast_scale
	zone.afterburn_sec = afterburn_sec
	zone.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var box := BoxMesh.new()
	box.size = Vector3(zone.width, 0.04, zone.length)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(Palette.ORANGE, ZONE_ALPHA)
	zone.material = material
	var floor_mark := MeshInstance3D.new()
	floor_mark.name = "Floor"
	floor_mark.mesh = box
	floor_mark.material_override = material
	floor_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mark.position = Vector3(0.0, 0.0, -zone.length * 0.5)
	zone.add_child(floor_mark)
	add_child(zone)
	zone.global_transform = Transform3D(
		Basis.looking_at(zone.direction, Vector3.UP), zone.origin + Vector3(0.0, TRACE_HEIGHT, 0.0)
	)
	_zones.append(zone)
	# The first tick lands with the cast.
	_burn_due(zone)


func _advance_zones(delta: float) -> void:
	for i in range(_zones.size() - 1, -1, -1):
		var zone := _zones[i]
		if not is_instance_valid(zone):
			_zones.remove_at(i)
			continue
		zone.age += delta
		_burn_due(zone)
		var left := zone.life - zone.age
		if left <= 0.000001:
			_zones.remove_at(i)
			zone.queue_free()
		elif left < ZONE_FADE_SEC:
			zone.material.albedo_color.a = ZONE_ALPHA * left / ZONE_FADE_SEC


## Every tick that has come due by the zone's age: at 0, then every `tick_sec`
## while the zone lives.
func _burn_due(zone: FireZone) -> void:
	while zone.next_tick_at <= zone.age + 0.000001 and zone.next_tick_at < zone.life - 0.000001:
		zone.next_tick_at += zone.tick_sec
		zone.ticks += 1
		for enemy in _targets():
			if zone.covers(enemy.global_position):
				_strike(enemy, zone.tick_damage, Vector3.ZERO, 0.0, &"arson")
				if zone.afterburn_sec > 0.0 and not HouseGuard.against(enemy, &"arson"):
					_afterburn[enemy.get_instance_id()] = {
						"enemy": enemy, "left": zone.afterburn_sec, "dps": zone.afterburn_dps, "tick": zone.tick_sec,
					}


## Burning on after the fire (rules §3а): off the strips, `dps` in ticks of the
## zone's, until the time is out; back on a strip, the zone burns it instead.
func _advance_afterburn(delta: float) -> void:
	for id: int in _afterburn.keys():
		var burn: Dictionary = _afterburn[id]
		# Freed (killed and gone) since it was set alight: a typed variable must not
		# take it, nor a typed array be asked about it (Q-10); the entry just goes.
		var held: Variant = burn["enemy"]
		if not is_instance_valid(held) or not _targets().has(held):
			_afterburn.erase(id)
			continue
		var enemy := held as Node3D
		var in_fire := false
		for zone in _zones:
			if is_instance_valid(zone) and zone.covers(enemy.global_position):
				in_fire = true
				break
		if in_fire:
			continue
		var tick := maxf(_tune(&"mod/arson_tick_sec"), 0.01)
		burn["acc"] = float(burn.get("acc", 0.0)) + minf(delta, burn["left"])
		burn["left"] = float(burn["left"]) - delta
		while burn["acc"] >= tick - 0.000001:
			burn["acc"] -= tick
			_strike(enemy, float(burn["dps"]) * tick, Vector3.ZERO, 0.0, &"arson")
		if burn["left"] <= 0.000001:
			_afterburn.erase(id)


## Enemies burning on after the fire now.
func afterburn_count() -> int:
	return _afterburn.size()


## True while `enemy` burns on after the fire.
func is_afterburning(enemy: Node3D) -> bool:
	return enemy != null and _afterburn.has(enemy.get_instance_id())


## Doubles the fists for a while; a second cast starts the time over.
func _rage() -> void:
	Tuning.remove_modifiers(RAGE_SOURCE)
	Tuning.add_modifier(RAGE_SOURCE, RAGE_KEY, Tuning.Op.MUL, _tune(&"mod/rage_scale"))
	_rage_left = _tune(&"mod/rage_sec")
	if _rage_left <= 0.0:
		_end_rage()
	_add_psychosis(_tune(&"mod/rage_psychosis"))
	_self_ring(&"rage")


func _end_rage() -> void:
	_rage_left = 0.0
	Tuning.remove_modifiers(RAGE_SOURCE)


## Back to where the player was `mod/rewind_sec` ago (the earliest point known
## when the history is shorter), with the health of that moment if it was higher.
func _rewind() -> void:
	_drop_grab()
	var color := Palette.HERO
	var from := _flat(_player.global_position)
	_ring(from, SELF_RING_RADIUS, color, TRACE_SEC, 1.0)
	if _history_time.is_empty():
		return
	var to := _flat(_history_place[0])
	var hp_then := _history_hp[0]
	if _player.has_method(&"teleport"):
		_player.call(&"teleport", to)
	else:
		_player.global_position = to
	if hp_then > _health.hp:
		_health.heal(hp_then - _health.hp)
	_ring(to, SELF_RING_RADIUS, color, TRACE_SEC, 0.2)
	if (to - from).length() >= POINT_BLANK:
		_bolt(from, to, color)


## One entry per step; entries older than `mod/rewind_sec` go, except the newest
## of them: it is the point a rewind returns to.
func _record_history() -> void:
	if not _player_alive():
		return
	_history_time.append(_clock)
	_history_place.append(_player.global_position)
	_history_hp.append(_health.hp)
	var horizon := _clock - _tune(&"mod/rewind_sec")
	while _history_time.size() >= 2 and _history_time[1] <= horizon + 0.000001:
		_history_time.remove_at(0)
		_history_place.remove_at(0)
		_history_hp.remove_at(0)


# --- shared pieces -------------------------------------------------------------

func _player_alive() -> bool:
	return is_instance_valid(_player) and _player.is_inside_tree() and _health != null and not _health.is_dead()


## Live enemies past their spawn mark, each with a Hurtbox.
func _targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as Node3D
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		var health := enemy.get_node_or_null(^"Health") as Health
		if health == null or health.is_dead() or enemy.get_node_or_null(^"Hurtbox") is not Hurtbox:
			continue
		if enemy.has_method(&"is_active"):
			var active: Variant = enemy.call(&"is_active")
			if active is bool and not active:
				continue
		out.append(enemy)
	return out


## The strength of the shot last cast (§8щ.3: 2 for «Встречный план»'s full plan).
func cast_scale() -> float:
	return _cast_scale


## The scale of the last shot, kept past its cast (Trophies: «Сцепка»'s blow, the ram's).
func shot_scale() -> float:
	return _shot_scale


## The enemies a module may strike now (alive, past their spawn).
func targets() -> Array[Node3D]:
	return _targets()


## A blow of a trophy's (Trophies) as a module's: the house's guard, the hero's damage.
func strike(enemy: Node3D, amount: float, direction: Vector3, knockback: float, tag: StringName) -> bool:
	return _strike(enemy, amount, direction, knockback, tag)


## One hit of the module `tag`. True when damage went through.
func _strike(enemy: Node3D, amount: float, direction: Vector3, knockback: float, tag: StringName) -> bool:
	var hurtbox := enemy.get_node_or_null(^"Hurtbox") as Hurtbox
	if hurtbox == null:
		return false
	amount *= _cast_scale
	# Rules §8ц.3 (task 21): the house's guard against this module.
	if HouseGuard.against(enemy, tag):
		match tag:
			&"chain", &"arson":
				return false
			&"lunge":
				amount *= HouseGuard.HALF
				knockback = 0.0
			&"heartburst":
				amount *= HouseGuard.HALF
	return hurtbox.take_hit(PlayerDamage.hit(amount, HitInfo.KIND_DRUM, _player, direction, knockback, tag))


func _stun(enemy: Node3D, seconds: float) -> void:
	var health := enemy.get_node_or_null(^"Health") as Health
	if health == null or health.is_dead() or not enemy.has_method(&"stun"):
		return
	# Rules §8ц.3: screened implants - the stun's never; grounded - the chain's never.
	if HouseGuard.against(enemy, &"stun") or HouseGuard.against(enemy, &"chain"):
		return
	enemy.call(&"stun", seconds)


func _add_psychosis(amount: float) -> void:
	if is_instance_valid(_controller):
		_controller.add_psychosis(amount)


func _drop_grab() -> void:
	var grab := _player.get_node_or_null(GRAB_PATH)
	if grab != null and grab.has_method(&"drop"):
		grab.call(&"drop", GRAB_BROKEN)


## Flat, normalized, never zero.
func _aim() -> Vector3:
	if _player.has_method(&"get_aim_direction"):
		var raw: Variant = _player.call(&"get_aim_direction")
		if raw is Vector3:
			var flat := _flat(raw)
			if flat.length_squared() > 0.0001:
				return flat.normalized()
	var forward := _flat(-_player.global_basis.z)
	return forward.normalized() if forward.length_squared() > 0.0001 else Vector3.FORWARD


func _tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


# --- traces --------------------------------------------------------------------

func _add_trace(mesh: Mesh, color: Color, seconds: float, at: Transform3D, timed: bool = true) -> Trace:
	var trace := Trace.new()
	trace.name = "Trace"
	trace.begin(mesh, Color(color, TRACE_ALPHA), seconds)
	add_child(trace)
	trace.global_transform = at
	if timed:
		_traces.append(trace)
	return trace


## A ring on the floor; `grow_from` below 1 makes it open up from that share.
func _ring(centre: Vector3, radius: float, color: Color, seconds: float, grow_from: float) -> void:
	var torus := TorusMesh.new()
	torus.outer_radius = maxf(radius, RING_WIDTH)
	torus.inner_radius = maxf(radius - RING_WIDTH, 0.01)
	torus.rings = 48
	torus.ring_segments = 4
	var trace := _add_trace(torus, color, seconds, Transform3D(Basis.IDENTITY, centre + Vector3(0.0, TRACE_HEIGHT, 0.0)))
	# A torus is a tube: flattened, it is a ring painted on the floor.
	trace.base_scale = Vector3(1.0, 0.1, 1.0)
	trace.grow_from = grow_from
	trace.scale = trace.base_scale * Vector3(grow_from, 1.0, grow_from)


## The mark of a module that acts on the player himself: in his teal, whatever
## the module (art bible, section 2).
func _self_ring(_id: StringName) -> void:
	_ring(_flat(_player.global_position), SELF_RING_RADIUS, Palette.HERO, TRACE_SEC, 0.2)


## A lane on the floor from `from` to `to`. `seconds` 0: the caller times it.
func _strip(from: Vector3, to: Vector3, width: float, color: Color, seconds: float) -> Trace:
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 0.04, 1.0)
	var trace := _add_trace(box, color, maxf(seconds, 0.001), Transform3D.IDENTITY, seconds > 0.0)
	_place_strip(trace, from, to, width)
	return trace


func _place_strip(trace: Trace, from: Vector3, to: Vector3, width: float) -> void:
	var along := to - from
	var length := maxf(along.length(), 0.05)
	var direction := along.normalized() if along.length() >= POINT_BLANK else _ram_direction
	var basis := Basis.looking_at(direction, Vector3.UP).scaled_local(Vector3(width, 1.0, length))
	trace.global_transform = Transform3D(basis, (from + to) * 0.5 + Vector3(0.0, TRACE_HEIGHT, 0.0))


## A straight bolt between two points at chest height.
func _bolt(from: Vector3, to: Vector3, color: Color) -> void:
	var along := to - from
	if along.length() < POINT_BLANK:
		return
	var box := BoxMesh.new()
	box.size = Vector3(BOLT_WIDTH, BOLT_WIDTH, along.length())
	var at := Transform3D(
		Basis.looking_at(along.normalized(), Vector3.UP), (from + to) * 0.5 + Vector3(0.0, BOLT_HEIGHT, 0.0)
	)
	_add_trace(box, color, CHAIN_TRACE_SEC, at)


## A filled arc on the floor before `aim`.
func _sector(centre: Vector3, aim: Vector3, reach: float, half_arc: float, color: Color) -> void:
	var fan := ImmediateMesh.new()
	fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := Vector3.FORWARD.rotated(Vector3.UP, -half_arc) * reach
	for i in range(1, SECTOR_SEGMENTS + 1):
		var angle := lerpf(-half_arc, half_arc, float(i) / SECTOR_SEGMENTS)
		var next := Vector3.FORWARD.rotated(Vector3.UP, angle) * reach
		fan.surface_add_vertex(Vector3.ZERO)
		fan.surface_add_vertex(previous)
		fan.surface_add_vertex(next)
		previous = next
	fan.surface_end()
	var at := Transform3D(Basis.looking_at(aim, Vector3.UP), centre + Vector3(0.0, TRACE_HEIGHT, 0.0))
	_add_trace(fan, color, TRACE_SEC, at)


func _on_player_died(_hit: HitInfo) -> void:
	_end_rage()
