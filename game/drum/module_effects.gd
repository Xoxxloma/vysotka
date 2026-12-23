## Performs the drum modules (rules §4, §3а): takes DrumController.module_cast, builds the module's Shot and calls its
## effect (ModuleEffect, the script its ModuleDb row names). Damage goes only through PlayerDamage.hit() and
## Hurtbox.take_hit(), so psychosis scales it and the victim applies its own knockback; time moves only through
## advance(), so pause stops it.
class_name ModuleEffects
extends Node

## Rules §8яб.3: a discharge over the whole screen struck (discharge_screen).
signal screen_discharged
## Rules §8яб.2, §8яб.4: a thing a module's effect threw landed at `at` (`kind`: its effect's own word,
## ModuleEffect.landed).
signal throw_landed(kind: StringName, at: Vector3)
## Rules §8яб.8: a module's delayed blast went off at `at` («Синтез»'s core; ModuleEffect.blasted).
signal core_blasted(at: Vector3)

## The one place where the defaults of the module keys live.
const TUNING: Dictionary[StringName, float] = {
	&"mod/chain_damage": 35.0,
	&"mod/casing_hits": 2.0,
	## Rules §8яб.6-7а: the throws' aim point (throw_point) - the mouse no farther than throw_reach; the stick: the
	## nearest group in its cone, throw_pad_reach without one. What is thrown: its effect's (drum/effects/).
	&"mod/throw_reach": 10.0,
	&"mod/throw_pad_reach": 7.0,
	&"mod/throw_pad_cone_deg": 30.0,
}

## The hero's own radius.
const PLAYER_RADIUS := 0.4
## A line over the floor is looked over for walls at this height.
const LINE_HEIGHT := Shot.LINE_HEIGHT
const ROLE_SHOOTER := &"shooter"
const ROLE_SUPPORT := &"support"
## Closer than this a target has no usable direction.
const POINT_BLANK := Shot.POINT_BLANK
## Rules §8яу.2-3: the overclock's numbers; the screen's discharge (§8яб.3).
const OVERCLOCK := preload("res://drum/overclock.gd")
const DISCHARGE := preload("res://drum/screen_discharge.gd")
## The effect of a module whose row names no script yet.
const LEGACY := preload("res://drum/effects/legacy_effect.gd")
## The floor's marks of the shots.
const TRACES := preload("res://drum/floor_traces_look.gd")
## Rules §8яб: the modules thrown at the aim; the height a body is seen on screen by; a throw lands this short of a
## wall on its way; a group round the nearest in the stick's cone is this wide.
const THROWN_MODULES: Array[StringName] = [&"heartburst", &"arson", &"decoy"]
const WALL_SHORT := 0.4
const GROUP_REACH := 2.5
## The hero's effects (AudioDirector: «Синтез»'s blast).
const GROUP := &"module_effects"
## The screen's flash of static of a discharge (CursedFlash joins it).
const SCREEN_FLASH := DISCHARGE.SCREEN_FLASH
## The aim's shapes and the marks after the shots (two nodes of it, made here).
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const LEVELS := preload("res://drum/module_levels.gd")  # The modules' levels
## §8яо.2: «Четвёртое измерение»'s watch that warms its world slowed before its first shot.
const SLOWTIME_WATCH := preload("res://drum/slowtime_watch.gd")
## Where the hero's strong strike is (its aim, §8яд).
const STRIKE_PATH := ^"WeaponMount/Strike"

## Floor traces (floor_traces_look.gd): seconds on screen, height above the floor, a bolt's height, their alpha.
const TRACE_SEC := TRACES.TRACE_SEC
const CHAIN_TRACE_SEC := TRACES.CHAIN_TRACE_SEC
const TRACE_HEIGHT := TRACES.TRACE_HEIGHT
const BOLT_HEIGHT := TRACES.BOLT_HEIGHT
const SELF_RING_RADIUS := TRACES.SELF_RING_RADIUS
const TRACE_ALPHA := TRACES.TRACE_ALPHA



var _controller: DrumController
var _player: Hero
var _health: Health
## The modules' effects of this hero, made as each is first cast.
var _effects: Dictionary[StringName, ModuleEffect] = {}
var _trace_look: TRACES = TRACES.new(self)
## The aim's shape and the marks after the shots (aim_shape.gd), made on the first tick; the echoes of aimed shots
## [{mark, left}].
var _aim_shape: AIM_SHAPE
var _marks: AIM_SHAPE
var _echoes: Array[AIM_SHAPE.Echo] = []

## Game seconds, moved by advance().
var _clock: float = 0.0
## Rules §8щ.3 («Встречный план», Trophies): the next module's shot this many
## times as strong; read as it is cast (cast_scale() for its hits), then 1 again.
var next_scale: float = 1.0
var _cast_scale: float = 1.0
## Rules §8яу.3: the cast's metres (reach keys) ×overclock/area while an
## overclocked one is cast, kept as _cast_scale is; its time knobs longer.
var _cast_reach: float = 1.0
var _cast_overclocked: bool = false
## The scale of the shot last cast, kept (Trophies reads it after the cast: «Код вахты»).
var _shot_scale: float = 1.0


func _ready() -> void:
	add_to_group(GROUP)
	for key: StringName in TUNING:  # Every key registered at start: the debug HUD lists them before the first use.
		_tune(key)
	for key: StringName in ModuleDb.PRESET_TUNING:
		_preset_tune(key)
	ModuleEffect.register_all()
	OVERCLOCK.register()
	Events.player_died.connect(_on_player_died)


func _exit_tree() -> void:
	for effect: ModuleEffect in _effects.values():
		effect.stop()


func _physics_process(delta: float) -> void:
	advance(delta)
	_show_marker()


## Whose modules these are: the hero (the Hero contract: his aim, flight, teleport,
## casing) with a Health child.
func setup(controller: DrumController, player: Hero) -> void:
	if is_instance_valid(_controller) and _controller.module_cast.is_connected(cast):
		_controller.module_cast.disconnect(cast)
	if is_instance_valid(_controller) and _controller.skip_locked.is_connected(_on_skip_locked):
		_controller.skip_locked.disconnect(_on_skip_locked)
	if is_instance_valid(_controller) and _controller.injected.is_connected(_on_skip_locked):
		_controller.injected.disconnect(_on_skip_locked)
	_controller = controller
	_player = player
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.module_cast.connect(cast)
		controller.skip_locked.connect(_on_skip_locked)
		controller.injected.connect(_on_skip_locked)  # Rules §8яа.3: the ampoule's prick holds the hero as Q does.
		SLOWTIME_WATCH.watch(self, controller, _player)  # §8яо.2: warm before its first shot.
	# Every module's effect made now and watching from here (a rewind's history before its first shot).
	for id in ModuleDb.module_ids():
		_effect(id).watch(_shot(id))


## Performs module `id` now. A module without a target still goes off; one of
## an overclocked chamber (DrumController.casting_overclocked, §8яу.3) its damage
## ×overclock/damage, its metres ×overclock/area, its time ×overclock/duration.
func cast(id: StringName) -> void:
	_cast_overclocked = is_instance_valid(_controller) and _controller.casting_overclocked and not ModuleDb.always_overclocked(id)
	# ×its level's (module_levels.gd); all its factors with «Накал» no more than module/damage_max.
	_cast_scale = LEVELS.capped(next_scale * (OVERCLOCK.scale(&"overclock/damage", id) if _cast_overclocked else 1.0) * LEVELS.damage(_controller.drum if is_instance_valid(_controller) else null, id), id)
	_cast_reach = OVERCLOCK.scale(&"overclock/area", id) if _cast_overclocked else 1.0
	_shot_scale = _cast_scale
	next_scale = 1.0
	if _player_alive():
		_echo(id)  # Where an aimed shot went, a moment (Q has no aim before it).
		_cast_module(id)
	_cast_overclocked = false
	# §8яу.60а: the scale is the shot's own (its Shot keeps it while the shot flies; a zone's is set as it is laid).
	_cast_scale = 1.0
	_cast_reach = 1.0


func _cast_module(id: StringName) -> void:
	Breakables.module_blast(self, _player.global_position, Breakables.MODULE_REACH)  # Rules §2а: it breaks the small things by him.
	_effect(id).cast(_shot(id))


## The effect of module `id` for this hero: its row's script, made once; a module with none yet - LEGACY.
func _effect(id: StringName) -> ModuleEffect:
	var effect := effect_of(id)
	if effect == null:
		effect = ModuleEffect.of(id)
		if effect == null:
			effect = LEGACY.new(id, _cast_legacy, _form_legacy)
		# Its facts relayed as the hero's effects' own (AudioDirector, tests).
		effect.landed.connect(throw_landed.emit)
		effect.blasted.connect(core_blasted.emit)
		_effects[id] = effect
	return effect


## The shot of `id` now: its scales as cast (_cast_scale, _cast_reach, the overclock), the hero, the floor's marks.
func _shot(id: StringName) -> Shot:
	var shot := Shot.new(id, _player, self)
	shot.scale = _cast_scale
	shot.reach = _cast_reach
	shot.overclocked = _cast_overclocked
	shot.far = ShooterEffects.reach_scale()
	shot.damage = ShooterEffects.damage_scale(id)
	shot.metres = ShooterEffects.REACH_KEYS
	shot.traces = _trace_look
	shot.serve(throw_point, _add_psychosis, discharge_screen)
	return shot


## The aim on the floor of `id`'s shot now (aim_shape.gd), a reflashed one's (`reflashed`) with the cast's reach.
func _aim_form(id: StringName, reflashed: bool) -> ModuleEffect.Form:
	var before := _cast_reach
	_cast_reach = OVERCLOCK.scale(&"overclock/area", id) if reflashed else 1.0
	var form := _effect(id).aim_form(_shot(id))
	_cast_reach = before
	return form


## The modules with no effect of their own yet (LEGACY): no aim of their own.
func _form_legacy(_id: StringName) -> ModuleEffect.Form:
	return null


## The modules with no effect of their own yet (LEGACY): their shot.
func _cast_legacy(id: StringName) -> void:
	match id:
		_:
			push_error("ModuleEffects: no effect for module `%s`" % id)


## Rules §8яб.3 (§8яу.18-19: «Срыв по заказу», «Белый шум»): every enemy on screen struck by a white discharge of
## the glitch, `damage` tagged `tag` as a shot of it now (drum/screen_discharge.gd); sounded (screen_discharged).
func discharge_screen(damage: float, tag: StringName) -> void:
	if DISCHARGE.strike(_shot(tag), damage):
		screen_discharged.emit()


## One step of game time.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_clock += delta
	for effect: ModuleEffect in _effects.values():
		effect.advance(delta)
	_trace_look.advance(delta)


## A room is entered: what the shots left in the last one goes (each effect's new_room(): a rewind never leads out
## of it).
func reset_history() -> void:
	for effect: ModuleEffect in _effects.values():
		effect.new_room()


## What module `id`'s effect does on the hero still lasts (ModuleEffect.is_on: the rage, for the run's log).
func acting(id: StringName) -> bool:
	var effect := effect_of(id)
	return effect != null and effect.is_on()


## The effect of module `id` this hero has (ModuleEffect: its own state - a rage's time, a rewind's history);
## null - none made.
func effect_of(id: StringName) -> ModuleEffect:
	return _effects.get(id)


# --- the modules of rules §3а ---------------------------------------------------

## A wave at `centre` (rules §8б.11, «Кинетик»): everyone within `radius`
## takes `damage` and is pushed away at `push` m/s (by the hero, PlayerDamage).
## No look of its own: each caller draws its blast (art/dash_blast_look.gd, art/burst_looks.gd).
func wave_at(centre: Vector3, radius: float, damage: float, push: float, tag: StringName) -> void:
	if not _player_alive():
		return
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - _flat(centre)
		if offset.length() > radius:
			continue
		var away := _aim() if offset.length() < POINT_BLANK else offset.normalized()
		_strike(enemy, damage, away, push, tag)


## Q of steps 2 and 3: the hero is busy with the drum (rules §3а.3).
func _on_skip_locked(seconds: float) -> void:
	if _player_alive():
		_player.stun(seconds)


func _preset_tune(key: StringName) -> float:
	return Tuning.f(key, ModuleDb.PRESET_TUNING[key]) * ShooterEffects.reach_of(key) * _reach(key)  # §8яс.11: «Дальнобой»'s metres


# --- the modules ---------------------------------------------------------------

# --- the throws (rules §8яб) ----------------------------------------------------


# --- shared pieces -------------------------------------------------------------

func _player_alive() -> bool:
	return is_instance_valid(_player) and _player.is_inside_tree() and _health != null and not _health.is_dead()


## Live enemies past their spawn mark, each with a Hurtbox (Shot.live_targets).
func _targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(Shot.live_targets(get_tree()))
	return out


## The strength of the shot last cast (§8щ.3: 2 for «Встречный план»'s full plan).
func cast_scale() -> float:
	return _cast_scale


## The scale of the last shot, kept past its cast (Trophies: «Код вахты»'s residents strike with it).
func shot_scale() -> float:
	return _shot_scale


## The enemies a module may strike now (alive, past their spawn).
func targets() -> Array[Node3D]:
	return _targets()


## A blow as a module's for the drum's other parts (the dash's trail): the house's guard, the hero's damage.
func strike(enemy: Node3D, amount: float, direction: Vector3, knockback: float, tag: StringName) -> bool:
	return _strike(enemy, amount, direction, knockback, tag)


## One hit of the module `tag` (Shot.land_blow): ×the cast's scale, §8яс.11 «Накал Корчатова», the shop's; the
## house's guard (§8ц.3). True when damage went through.
func _strike(enemy: Node3D, amount: float, direction: Vector3, knockback: float, tag: StringName) -> bool:
	return Shot.land_blow(_player, enemy as Actor, amount * (_cast_scale * ShooterEffects.damage_scale(tag)), direction, knockback, tag)


func _stun(enemy: Node3D, seconds: float) -> void:
	Shot.stun_body(enemy as Actor, seconds)


func _add_psychosis(amount: float) -> void:
	if is_instance_valid(_controller):
		_controller.add_psychosis(amount)


## Flat, normalized, never zero.
func _aim() -> Vector3:
	return Shot.flat_aim(_player)


func _tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key]) * ShooterEffects.reach_of(key) * _reach(key)  # §8яс.11: «Дальнобой»'s metres


## §8яу.3: an overclocked cast's metres (the reach keys «Дальнобой» lengthens) ×overclock/area.
func _reach(key: StringName) -> float:
	return _cast_reach if ShooterEffects.REACH_KEYS.has(key) else 1.0


static func _flat(point: Vector3) -> Vector3:
	return Shot.flat(point)


# --- traces (floor_traces_look.gd) ---------------------------------------------

func _add_trace(mesh: Mesh, color: Color, seconds: float, at: Transform3D, timed: bool = true) -> TRACES.Trace:
	return _trace_look.add(mesh, color, seconds, at, timed)


## A ring on the floor; `grow_from` below 1 makes it open up from that share.
func _ring(centre: Vector3, radius: float, color: Color, seconds: float, grow_from: float) -> void:
	_trace_look.ring(centre, radius, color, seconds, grow_from)


func _on_player_died(_hit: HitInfo) -> void:
	for effect: ModuleEffect in _effects.values():
		effect.stop()


# --- the throws' aim point and the marks after the shots (rules §8яб.6-7а, §8яд) ----------

## Rules §8яб.6, §8яб.7а: where a throw lands - the mouse: the point under it, mod/throw_reach at most; the stick:
## the middle of the group round the nearest enemy in its cone (mod/throw_pad_cone_deg) within the reach,
## mod/throw_pad_reach along it with none there. A wall on the way: short of it.
func throw_point() -> Vector3:
	if not _player_alive():
		return Vector3.ZERO
	var here := _flat(_player.global_position)
	var aim := _aim()
	var reach := _tune(&"mod/throw_reach")
	var point := here + aim
	if _player.is_gamepad_mode():
		var nearest: Node3D = null
		var best := INF
		var half := deg_to_rad(_tune(&"mod/throw_pad_cone_deg")) * 0.5
		for enemy: Node3D in _targets():
			var to := _flat(enemy.global_position) - here
			if to.length() > reach or to.length() < POINT_BLANK or aim.angle_to(to.normalized()) > half:
				continue
			if to.length() < best:
				best = to.length()
				nearest = enemy
		if nearest == null:
			point = here + aim * _tune(&"mod/throw_pad_reach")
		else:
			var middle := Vector3.ZERO
			var count := 0
			for enemy: Node3D in _targets():
				if _flat(enemy.global_position).distance_to(_flat(nearest.global_position)) <= GROUP_REACH:
					middle += _flat(enemy.global_position)
					count += 1
			point = middle / float(maxi(count, 1))
	else:
		var under := _player.get_aim_point()
		var to := _flat(under) - here
		point = here + (to.limit_length(reach) if to.length() > POINT_BLANK else aim)
	return _short_of_walls(here, point)


## `to` as reached from `from` along the floor: a wall or a thing in the way stops it short.
func _short_of_walls(from: Vector3, to: Vector3) -> Vector3:
	if not is_inside_tree() or not _player_alive() or not _player.is_inside_tree():
		return to
	var query := PhysicsRayQueryParameters3D.create(from + Vector3(0.0, LINE_HEIGHT, 0.0), to + Vector3(0.0, LINE_HEIGHT, 0.0), Layers.WORLD)
	var hit: Dictionary = _player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	var at: Vector3 = hit["position"]
	var way := _flat(to - from)
	return _flat(at) - (way.normalized() * WALL_SHORT if way.length() > POINT_BLANK else Vector3.ZERO)


## The aims over the floor (§8ящ: F and Q throw at the cursor at once, no aim before; a chamber with a direction
## under the hammer - its shot's own shape, aim_shape.gd) and the marks after them.
func _show_marker() -> void:
	if _aim_shape == null:
		_aim_shape = AIM_SHAPE.new()
		add_child(_aim_shape)
		_marks = AIM_SHAPE.new(AIM_SHAPE.MARKS_NAME)
		add_child(_marks)
	for shape: AIM_SHAPE in [_aim_shape, _marks]:
		shape.hero = _player
		shape.controller = _controller
		shape.form_of = _aim_form
	_marks.draw_marks(_marks_now(get_physics_process_delta_time()))
	_aim_shape.advance()


## The marks after the aim now: each effect's (ModuleEffect.marks: a thing in the air, a pool's rim), then the echoes
## of the directed shots, fading.
func _marks_now(delta: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for effect: ModuleEffect in _effects.values():
		out.append_array(effect.marks())
	for index: int in range(_echoes.size() - 1, -1, -1):
		_echoes[index].left -= delta
		if _echoes[index].left <= 0.0:
			_echoes.remove_at(index)
	for echo: AIM_SHAPE.Echo in _echoes:
		echo.add_faded(out)
	return out


## cast(): `id` going off now - a directed chamber leaves its shape a moment where it went, by his aim as cast. Q
## fires it at the cursor with no aim before; out of an aim it is the aim's last look, fading.
func _echo(id: StringName) -> void:
	if not is_instance_valid(_controller) or not _controller.is_enabled() or not _player_alive():
		return
	if ModuleDb.DIRECTED.has(id) and _aim_shape != null:
		var mark := _aim_shape.measure(id, _cast_overclocked)
		if not mark.is_empty():
			_echoes.append(AIM_SHAPE.Echo.new(mark))
