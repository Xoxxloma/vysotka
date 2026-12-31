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
## A module's shot has gone off - `shot` its port with its scales as cast (its level, its overclock, «Калибровка»):
## a blow that comes with it strikes through it (§8ям.9 «Затопление»: the water takes a link of «Разрядник»).
signal shot_cast(shot: Shot)
## A shot's port was built - for a cast, for the aim on the floor: its shape is turned now (PassiveEffect.shape).
signal shot_built(shot: Shot)
## `shot` goes off now, before its effect's cast: who hears what it does connects to it here (Passives).
signal shot_begun(shot: Shot)
## §8яф.23: a shot is judged at its first blow - a crit or none (ShotCrit.judged).
signal shot_judged(crit: bool)

## The one place where the defaults of the module keys live.
const TUNING: Dictionary[StringName, float] = {
	## Rules §8яб.6-7а: the throws' aim point (throw_point) - the mouse no farther than throw_reach; the stick: the
	## nearest group in its cone, throw_pad_reach without one. What is thrown: its effect's (drum/effects/).
	&"mod/throw_reach": 10.0,
	&"mod/throw_pad_reach": 7.0,
	&"mod/throw_pad_cone_deg": 30.0,
}
## The throw's reach «Дальнобой» and an overclock lengthen (Knob.REACH).
const KNOB_TRAITS: Dictionary[StringName, StringName] = {&"mod/throw_reach": Knob.REACH}

## Rules §8яу.2-3: the overclock's numbers; the screen's discharge (§8яб.3).
const OVERCLOCK := preload("res://drum/overclock.gd")
const DISCHARGE := preload("res://drum/screen_discharge.gd")
const STUNS := preload("res://drum/shot_stuns.gd")
## The floor's marks of the shots.
const TRACES := preload("res://drum/floor_traces_look.gd")
## Rules §8яб: a throw lands this short of a wall on its way; a group round the nearest in the stick's cone is this
## wide.
const WALL_SHORT := 0.4
const GROUP_REACH := 2.5
## The hero's effects (AudioDirector: «Синтез»'s blast).
const GROUP := &"module_effects"
## The aim's shapes and the marks after the shots (two nodes of it, made here).
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const LEVELS := preload("res://drum/module_levels.gd")  # The modules' levels
## §8яо.2: «Четвёртое измерение»'s watch that warms its world slowed before its first shot.
const SLOWTIME_WATCH := preload("res://drum/slowtime_watch.gd")
## Where the hero's strong strike is (its aim, §8яд).
const STRIKE_PATH := ^"WeaponMount/Strike"
## The run's stream of the shots' crits (RunState.rng), a room's row of its own beside the fists'.
const STREAM_SHOT_CRIT := 8002


var _controller: DrumController
var _player: Hero
var _health: Health
## The modules' effects of this hero, made as each is first cast.
var _effects: Dictionary[StringName, ModuleEffect] = {}
var _trace_look: TRACES = TRACES.new(self)
## The stuns of its shots and of the chambers' own passives (PassivePort), one count (§8яяг.18).
var stuns := STUNS.new()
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
## Rules §8яф.22 («Взыскание», Trophies): the hero's next shot this many times as strong over all its limits
## (module/damage_max); read as it is cast, then 1 again. Its repeat is a part of the same shot: as strong, takes none.
var next_over: float = 1.0
var _cast_over: float = 1.0
var _cast_scale: float = 1.0
## Rules §8яу.3: the cast's metres (reach keys) ×overclock/area while an
## overclocked one is cast, kept as _cast_scale is; its time knobs longer.
var _cast_reach: float = 1.0
var _cast_overclocked: bool = false
## The scale of the shot last cast, kept (Trophies reads it after the cast: «Код вахты»).
var _shot_scale: float = 1.0
## §8яф.23: the cast's crit while it is cast; the draws' generator - the room's, by the run's seed.
var _cast_crit: ShotCrit
## The shot the cast repeats (repeat()); null - it is the hero's own.
var _repeated: Shot
var _crit_rng := RandomNumberGenerator.new()
## () -> RunState: the run whose seed the crits are drawn by (setup; none - a scene with no run).
var _run_of: Callable


func _ready() -> void:
	add_to_group(GROUP)
	for key: StringName in TUNING:  # Every key registered at start: the debug HUD lists them before the first use.
		_tune(key)
	for key: StringName in ModuleDb.PRESET_TUNING:
		Tuning.f(key, ModuleDb.PRESET_TUNING[key])
	ModuleEffect.register_all()
	OVERCLOCK.register()
	STUNS.register()
	for key: StringName in ShotCrit.TUNING:
		ShotCrit.tuned(key)
	Events.player_died.connect(_on_player_died)
	Events.tier_room_started.connect(_on_room_started)


func _exit_tree() -> void:
	for effect: ModuleEffect in _effects.values():
		effect.stop()


func _physics_process(delta: float) -> void:
	advance(delta)
	_show_marker()


## Whose modules these are: the hero (the Hero contract: his aim, flight, teleport,
## casing) with a Health child; `run_of` () -> RunState: the run whose seed draws the shots' crits.
func setup(controller: DrumController, player: Hero, run_of: Callable = Callable()) -> void:
	_run_of = run_of
	if is_instance_valid(_controller) and _controller.module_cast.is_connected(cast):
		_controller.module_cast.disconnect(cast)
	if is_instance_valid(_controller) and _controller.injected.is_connected(_on_injected):
		_controller.injected.disconnect(_on_injected)
	_controller = controller
	_player = player
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.module_cast.connect(cast)
		controller.injected.connect(_on_injected)  # Rules §8яа.3: the ampoule's prick holds the hero.
		SLOWTIME_WATCH.watch(self, controller, _player)  # §8яо.2: warm before its first shot.
	# Every module's effect made now and watching from here (a rewind's history before its first shot).
	for id in ModuleDb.module_ids():
		_effect(id).watch(_shot(id))


## Performs module `id` now. A module without a target still goes off; one of
## an overclocked chamber (DrumController.casting_overclocked, §8яу.3) its damage
## ×overclock/damage, its metres ×overclock/area, its time ×overclock/duration.
## A repeat is what the shot it repeats was: the drum may be another by then.
func cast(id: StringName) -> void:
	var overclocked := _repeated.overclocked if _repeated != null else is_instance_valid(_controller) and _controller.casting_overclocked
	_cast_overclocked = overclocked and not ModuleDb.always_overclocked(id)
	# ×its level's (module_levels.gd); all its factors with «Накал» no more than module/damage_max.
	_cast_scale = LEVELS.strength(_held(), id, _cast_overclocked, ShooterEffects.damage_scale(id), next_scale)
	_cast_over = _repeated.over if _repeated != null else next_over
	_cast_scale *= _cast_over
	if _repeated == null:
		next_over = 1.0
	_cast_reach = OVERCLOCK.scale(&"overclock/area", id) if _cast_overclocked else 1.0
	_shot_scale = _cast_scale
	next_scale = 1.0
	_cast_crit = _repeated.crit if _repeated != null else _new_crit()
	if _player_alive():
		_echo(id)  # Where an aimed shot went, a moment (Q has no aim before it).
		_cast_module(id)
	_cast_overclocked = false
	# §8яу.60а: the scale is the shot's own (its Shot keeps it while the shot flies; a zone's is set as it is laid).
	_cast_scale = 1.0
	_cast_over = 1.0
	_cast_reach = 1.0
	_cast_crit = null


## `shot` goes off again by itself at `scale` of its strength («Дублёр», rules §8яяд.3): overclocked if it was, for no
## psychosis; by its crit, at the nearest enemy on the screen it never touched; with none, where the hero aims.
func repeat(shot: Shot, scale: float) -> void:
	var before := next_scale
	next_scale = scale
	_repeated = shot
	cast(shot.id)
	_repeated = null
	next_scale = before


## The drum they fire; null - no drum's.
func _held() -> Drum:
	return _controller.drum if is_instance_valid(_controller) else null


## What one blow of the chamber in the drum takes now - its level's, overclocked or not; no crit in it and nothing of
## one shot alone (rules §8яяд.3: a ricochet's share is of this). 0 with no chamber in it.
func chamber_blow() -> float:
	var chamber := striker(_controller.drum)
	return blow_in(_controller.drum, chamber, ShooterEffects.damage_scale(chamber.id)) if chamber != null else 0.0


## The chamber in `drum` whose shot has a blow of its own (ModuleDef.blow); null - none.
static func striker(drum: Drum) -> ModuleDef:
	for id in drum.module_ids():
		if ModuleDb.get_def(id).blow != &"":
			return ModuleDb.get_def(id)
	return null


## What one blow of `chamber` in `drum` takes with module/damage_scale at `outer` and `by` of the shot's own strength
## (repeat): the shot's count.
static func blow_in(drum: Drum, chamber: ModuleDef, outer: float, by: float = 1.0) -> float:
	return Tuning.f(chamber.blow, LEVELS.default_of(chamber.blow)) * LEVELS.strength_now(drum, chamber.id, outer, by) * outer


func _cast_module(id: StringName) -> void:
	Breakables.module_blast(self, _player.global_position, Breakables.MODULE_REACH)  # Rules §2а: it breaks the small things by him.
	var shot := _shot(id)
	shot.might = _might(shot)
	shot_begun.emit(shot)
	_effect(id).cast(shot)
	shot_cast.emit(shot)


## A shot of `id` at second hand (rules §8яяг.17): the wave or the beam passive `by` lets off itself - `share` of the
## chamber's damage, its level and its overclock in it (shot_of), the chamber's size, `knobs` - its numbers that are this
## shot's own («3 m»). Nobody is told of it: no event, no charge, no crit, no recharge given back, no psychosis; its blows
## are `by`'s.
func let_off(id: StringName, by: StringName, share: float, knobs: Dictionary[StringName, float] = {}) -> void:
	if not _player_alive():
		return
	var shot := shot_of(id)
	shot.scale *= share
	shot.off_hand = by
	shot.size.own = knobs
	shot.might = _might(shot)
	_effect(id).cast(shot)


func _might(shot: Shot) -> ShotMight:
	return ShotMight.new(LEVELS.tuned(&"module/might_most"), shot.targets())


## A shot of `id` as strong and as long as the drum would fire it now, that goes off nowhere and is no crit
## (PassivePort.shot_of).
func shot_of(id: StringName) -> Shot:
	var drum := _held()
	var shot := _shot(id)
	shot.scale = LEVELS.strength_now(drum, id, shot.damage)
	shot.size.reach = OVERCLOCK.scale(&"overclock/area", id) if drum != null and drum.is_overclocked(id) else 1.0
	shot.crit = null
	return shot


## The effect of module `id` for this hero: its row's script, made once (no module of that id: one that does nothing,
## saying so as it is cast).
func _effect(id: StringName) -> ModuleEffect:
	var effect := effect_of(id)
	if effect == null:
		effect = ModuleEffect.of(id)
		if effect == null:
			effect = ModuleEffect.new()
			effect.id = id
		# Its facts relayed as the hero's effects' own (AudioDirector, tests).
		effect.landed.connect(throw_landed.emit)
		effect.blasted.connect(core_blasted.emit)
		_effects[id] = effect
	return effect


## The shot of `id` now: its scales as cast (_cast_scale, _cast_reach, the overclock), the hero, the floor's marks.
func _shot(id: StringName) -> Shot:
	var shot := Shot.new(id, _player, self)
	shot.scale = _cast_scale
	shot.over = _cast_over
	shot.size = LEVELS.sizes(_cast_reach)
	shot.overclocked = _cast_overclocked
	shot.repeated = _repeated != null
	shot.damage = ShooterEffects.damage_scale(id)
	shot.crit = _cast_crit
	shot.traces = _trace_look
	var past := _point_past(shot) if _repeated != null else Vector3.INF
	var sent := past.is_finite()
	shot.serve((func(_reach: float) -> Vector3: return past) if sent else throw_point, _add_psychosis, discharge_screen, stuns.hold, sent)
	shot_built.emit(shot)
	return shot


## Where `shot`, a repeat, goes: the place of the enemy on the screen nearest to the hero of those the shot it repeats
## never touched, as far as a throw lands; not finite - there is none.
func _point_past(shot: Shot) -> Vector3:
	var here := shot.from()
	var way := Vector3.INF
	for enemy in shot.on_screen():
		var to := _flat(enemy.global_position) - here
		if not _repeated.struck_ids.has(enemy.get_instance_id()) and to.length() < way.length():
			way = to
	return _short_of_walls(here, here + way.limit_length(_tune(&"mod/throw_reach"))) if way.is_finite() else Vector3.INF


## The aim on the floor of `id`'s shot now (aim_shape.gd), a reflashed one's (`reflashed`) with the cast's reach.
func _aim_form(id: StringName, reflashed: bool) -> ModuleEffect.Form:
	return _effect(id).aim_form(_aimed(id, reflashed))


## A shot of `id` as long as a cast's, for the aim: a reflashed one's (`reflashed`) with the overclock's metres.
func _aimed(id: StringName, reflashed: bool) -> Shot:
	var before := _cast_reach
	_cast_reach = OVERCLOCK.scale(&"overclock/area", id) if reflashed else 1.0
	var shot := _shot(id)
	_cast_reach = before
	return shot


## The marks of the shot F would fire now (ModuleEffect.aim_marks): a directed chamber's alone.
func _aim_marks() -> Array[Dictionary]:
	var id := _controller.shot_under_hammer() if is_instance_valid(_controller) and _player_alive() else ModuleDb.NONE
	if not ModuleDb.directed(id):
		return []
	return _effect(id).aim_marks(_aimed(id, _controller.drum.is_overclocked(id) and not ModuleDb.always_overclocked(id)))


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
	stuns.advance(delta)
	for effect: ModuleEffect in _effects.values():
		effect.advance(delta)
	_trace_look.advance(delta)


## A room is entered: what the shots left in the last one goes (each effect's new_room(): a rewind never leads out
## of it), and what of their smoke and sparks still hangs over its floor.
func reset_history() -> void:
	stuns.new_room()
	for effect: ModuleEffect in _effects.values():
		effect.new_room()
	for left in get_children():
		if left is ChamberFx.Timed:
			left.queue_free()


## What module `id`'s effect does on the hero still lasts (ModuleEffect.is_on: the rage, for the run's log).
func acting(id: StringName) -> bool:
	var effect := effect_of(id)
	return effect != null and effect.is_on()


## The hero's effects bound to `controller` (Stage.add_drum's); null none.
static func of(controller: DrumController) -> ModuleEffects:
	if not is_instance_valid(controller) or not controller.is_inside_tree():
		return null
	for node in controller.get_tree().get_nodes_in_group(GROUP):
		var effects := node as ModuleEffects
		if effects != null and effects.bound_to(controller):
			return effects
	return null


## Its drum's controller is `controller` (setup's).
func bound_to(controller: DrumController) -> bool:
	return _controller == controller


## Module `id` fired now (its chamber `overclocked`) would change nothing on the hero (ModuleEffect.changes_nothing,
## §8яу.33: the run's log's shot wasted as it is cast); a dead hero's shot - false.
func changes_nothing(id: StringName, overclocked: bool) -> bool:
	if not _player_alive():
		return false
	var shot := _shot(id)
	shot.overclocked = overclocked and not ModuleDb.always_overclocked(id)
	return _effect(id).changes_nothing(shot)


## The effect of module `id` this hero has (ModuleEffect: its own state - a rage's time, a rewind's history);
## null - none made.
func effect_of(id: StringName) -> ModuleEffect:
	return _effects.get(id)


# --- the modules of rules §3а ---------------------------------------------------

## A wave at `centre` (rules §8б.11, «Кинетик»): everyone within `radius`
## takes `damage` and is pushed away at `push` m/s (by the hero, PlayerDamage); `second_hand`:
## HitInfo's.
## No look of its own: each caller draws its blast (art/dash_blast_look.gd, art/burst_looks.gd).
func wave_at(centre: Vector3, radius: float, damage: float, push: float, tag: StringName, second_hand: bool = false) -> void:
	if not _player_alive():
		return
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - _flat(centre)
		if offset.length() > radius:
			continue
		var away := _aim() if offset.length() < Shot.POINT_BLANK else offset.normalized()
		_strike(enemy, damage, away, push, tag, second_hand)


## Rules §8яа.3: the ampoule pricked - the hero still for `seconds`.
func _on_injected(seconds: float) -> void:
	if _player_alive():
		_player.stun(seconds)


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


func _new_crit() -> ShotCrit:
	var crit := ShotCrit.new(_crit_rng)
	crit.judged.connect(shot_judged.emit)
	return crit


## A room begins: its shots' crits from the run's seed.
func _on_room_started(_info: RoomInfo) -> void:
	var run: RunState = _run_of.call() if _run_of.is_valid() else null
	if run != null:
		_crit_rng = run.rng(STREAM_SHOT_CRIT)


## The enemies a module may strike now (alive, past their spawn).
func targets() -> Array[Node3D]:
	return _targets()


## A blow as a module's for the drum's other parts (the dash's trail): the house's guard, the hero's damage.
func strike(enemy: Node3D, amount: float, direction: Vector3, knockback: float, tag: StringName) -> bool:
	return _strike(enemy, amount, direction, knockback, tag)


## A bite of what lies on the floor for a while (the dash's trail; HitInfo.over_time), else as strike()'s blow.
func burn(enemy: Actor, amount: float, tag: StringName) -> bool:
	return Shot.land_blow(enemy, _hit(amount, Vector3.ZERO, 0.0, tag).lasting())


## One hit of the module `tag` (Shot.land_blow): ×the cast's scale, §8яс.11 «Накал Корчатова», the shop's; the
## house's guard (§8ц.3). True when damage went through.
func _strike(enemy: Node3D, amount: float, direction: Vector3, knockback: float, tag: StringName, second_hand: bool = false) -> bool:
	var hit := _hit(amount, direction, knockback, tag)
	hit.second_hand = second_hand
	return Shot.land_blow(enemy as Actor, hit)


func _hit(amount: float, direction: Vector3, knockback: float, tag: StringName) -> HitInfo:
	return PlayerDamage.hit(amount * (_cast_scale * ShooterEffects.damage_scale(tag)), HitInfo.KIND_DRUM, _player, direction, knockback, tag)


func _stun(enemy: Node3D, seconds: float) -> void:
	Shot.stun_body(enemy as Actor, seconds)


func _add_psychosis(amount: float) -> void:
	if is_instance_valid(_controller):
		_controller.add_psychosis(amount)


## Flat, normalized, never zero.
func _aim() -> Vector3:
	return Shot.new(ModuleDb.NONE, _player).aim()


func _tune(key: StringName) -> float:
	return LEVELS.sizes(_cast_reach).tune(key, TUNING[key])


static func _flat(point: Vector3) -> Vector3:
	return Shot.flat(point)


func _on_player_died(_hit: HitInfo) -> void:
	for effect: ModuleEffect in _effects.values():
		effect.stop()


# --- the throws' aim point and the marks after the shots (rules §8яб.6-7а, §8яд) ----------

## Rules §8яб.6, §8яб.7а: where a throw lands - the mouse: the point under it, mod/throw_reach at most (`farthest`
## when it is given: a chamber that reaches farther than a throw); the stick:
## the middle of the group round the nearest enemy in its cone (mod/throw_pad_cone_deg) within the reach,
## mod/throw_pad_reach along it with none there. A wall on the way: short of it.
func throw_point(farthest: float = 0.0) -> Vector3:
	if not _player_alive():
		return Vector3.ZERO
	var here := _flat(_player.global_position)
	var aim := _aim()
	var reach := farthest if farthest > 0.0 else _tune(&"mod/throw_reach")
	var point := here + aim
	if _player.is_gamepad_mode():
		var nearest: Node3D = null
		var best := INF
		var half := deg_to_rad(_tune(&"mod/throw_pad_cone_deg")) * 0.5
		for enemy: Node3D in _targets():
			var to := _flat(enemy.global_position) - here
			if to.length() > reach or to.length() < Shot.POINT_BLANK or aim.angle_to(to.normalized()) > half:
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
		point = here + (to.limit_length(reach) if to.length() > Shot.POINT_BLANK else aim)
	return _short_of_walls(here, point)


## `to` as reached from `from` along the floor: a wall or a thing in the way stops it short.
func _short_of_walls(from: Vector3, to: Vector3) -> Vector3:
	if not is_inside_tree() or not _player_alive() or not _player.is_inside_tree():
		return to
	var query := PhysicsRayQueryParameters3D.create(from + Vector3(0.0, Shot.LINE_HEIGHT, 0.0), to + Vector3(0.0, Shot.LINE_HEIGHT, 0.0), Layers.WORLD)
	var hit: Dictionary = _player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	var at: Vector3 = hit["position"]
	var way := _flat(to - from)
	return _flat(at) - (way.normalized() * WALL_SHORT if way.length() > Shot.POINT_BLANK else Vector3.ZERO)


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


## The marks now: whom the next shot would take, each effect's (ModuleEffect.marks: a thing in the air, a pool's rim),
## then the echoes of the directed shots, fading.
func _marks_now(delta: float) -> Array[Dictionary]:
	var out := _aim_marks()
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
	if ModuleDb.directed(id) and _aim_shape != null:
		var mark := _aim_shape.measure(id, _cast_overclocked)
		if not mark.is_empty():
			_echoes.append(AIM_SHAPE.Echo.new(mark))
