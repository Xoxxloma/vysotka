## Performs the drum modules (rules §4, §3а): takes DrumController.module_cast, builds the module's Shot and calls its
## effect (ModuleEffect, the script its ModuleDb row names). Damage goes only through PlayerDamage.hit() and
## Hurtbox.take_hit(), so psychosis scales it and the victim applies its own knockback; time moves only through
## advance(), so pause stops it.
class_name ModuleEffects
extends Node

## Rules §8яб.3: a discharge over the whole screen struck (discharge_screen).
signal screen_discharged
## Rules §8яб.2, §8яб.4: a thrown thing landed (THROW_*) at `at`.
signal throw_landed(kind: StringName, at: Vector3)
## Rules §8яб.8: «Синтез»'s core blasts at `at` (its sound, AudioDirector).
signal core_blasted(at: Vector3)

## The one place where the defaults of the module keys live.
const TUNING: Dictionary[StringName, float] = {
	&"mod/ram_distance": 7.0,
	&"mod/ram_duration": 0.27,
	&"mod/ram_width": 1.6,
	&"mod/ram_damage": 30.0,
	&"mod/ram_knockback": 10.0,
	&"mod/uppercut_arc_deg": 120.0,
	&"mod/uppercut_range": 3.0,
	&"mod/uppercut_damage": 15.0,
	&"mod/uppercut_stun": 1.0,
	&"mod/chain_damage": 35.0,
	&"mod/arson_tick_sec": 0.25,
	&"mod/stim_heal": 30.0,
	&"mod/casing_hits": 2.0,
	&"mod/rage_sec": 5.0,
	&"mod/rage_scale": 2.0,
	&"mod/rage_psychosis": 6.0,
	&"mod/rewind_sec": 3.0,
	## Rules §8яб: the throws - the aim point (the mouse no farther than throw_reach; the stick:
	## the nearest group in its cone, throw_pad_reach without one), «Синтез»'s core (its flight,
	## its pull for pull_sec within pull_radius at `synth_pull` m/s at the rim, then its blast),
	## «Керогаз»'s canister (its flight, its pool's radius; the fire's numbers are module/arson/*).
	&"mod/throw_reach": 10.0,
	&"mod/throw_pad_reach": 7.0,
	&"mod/throw_pad_cone_deg": 30.0,
	&"mod/synth_flight": 0.5,
	&"mod/synth_pull_radius": 6.0,
	&"mod/synth_pull": 6.0,
	&"mod/synth_pull_sec": 1.5,
	&"mod/synth_radius": 5.0,
	&"mod/synth_damage": 60.0,
	&"mod/synth_knockback": 16.0,
	&"mod/canister_flight": 0.5,
	&"mod/canister_radius": 2.0,
	## §8яу.19: «Белый шум»'s discharge on each enemy on screen.
	&"mod/white_noise_damage": 15.0,
}

## The hero's own radius.
const PLAYER_RADIUS := 0.4
## The lunge's line is looked over for walls at this height and for pits in steps of this.
const LINE_HEIGHT := Shot.LINE_HEIGHT
const PIT_STEP := 0.25
## The lunge stops this short of a wall or a pit.
const PIT_MARGIN := 0.5
const ROLE_SHOOTER := &"shooter"
const ROLE_SUPPORT := &"support"
const ROLE_BRUTE := &"brute"
## Source id of the rage modifier in Tuning, and the key it multiplies.
const RAGE_SOURCE := &"rage"
const RAGE_KEY := &"fists/damage_scale"
## Closer than this a target has no usable direction.
const POINT_BLANK := Shot.POINT_BLANK
## Rules §8яу.2-3: the overclock's numbers; the screen's discharge (§8яб.3).
const OVERCLOCK := preload("res://drum/overclock.gd")
const DISCHARGE := preload("res://drum/screen_discharge.gd")
## The effect of a module whose row names no script yet.
const LEGACY := preload("res://drum/effects/legacy_effect.gd")
## The floor's marks of the shots.
const TRACES := preload("res://drum/floor_traces_look.gd")
## Rules §8яб: what is thrown; the modules thrown at the aim; the height a body is seen on screen
## by; a throw lands this short of a wall on its way; a group round the nearest
## in the stick's cone is this wide; the arc's top this high over the floor.
const THROW_CORE := &"core"
const THROW_CANISTER := &"canister"
const THROWN_MODULES: Array[StringName] = [&"heartburst", &"arson", &"decoy"]
const ON_SCREEN_HEIGHT := 1.0
const WALL_SHORT := 0.4
const GROUP_REACH := 2.5
## The hero's effects (AudioDirector: «Синтез»'s blast).
const GROUP := &"module_effects"
## The screen's flash of static of a discharge (CursedFlash joins it).
const SCREEN_FLASH := &"screen_flash"
## The thrown modules and the aim's shapes.
const THROWS := preload("res://drum/module_throws.gd")
## The ram and the lunge, the modules that carry him.
const FLIGHTS := preload("res://drum/module_flights.gd")
## The fire's zones and the afterburn.
const FIRE := preload("res://drum/module_fire.gd")
const LEVELS := preload("res://drum/module_levels.gd")  # The modules' levels
## §8яо.2: «Четвёртое измерение»'s world slowed, and its watch that warms it before its first shot.
const SLOWTIME := preload("res://drum/slowtime.gd")
const SLOWTIME_WATCH := preload("res://drum/slowtime_watch.gd")
const ARC_PEAK := 1.6
## The colour of the throws: the amber of the technics (§8яб.8: not the hero's
## teal, not the allies' gold).
const THROW_COLOR := Palette.ORANGE
## §8яд.5б-5в: the aim's outline white, grey with «ПОМЕХИ» in a fixer's field.
const MARKER_ALPHA := 0.85
const MARKER_JAMMED := Palette.GREY
const JAMMED_TEXT := &"DRUM_JAMMED_TEXT"
## Where the hero's strong strike is (its aim, §8яд).
const STRIKE_PATH := ^"WeaponMount/Strike"
## The ram keeps sweeping this long after its time is up: the flight ends on a tick.
const RAM_GRACE_SEC := 0.05
## Rules §8яб.8: a screen discharge's bolts stay this long.
const DISCHARGE_BOLT_SEC := 0.3

## Floor traces (floor_traces_look.gd): seconds on screen, height above the floor, a bolt's height, their alpha.
const TRACE_SEC := TRACES.TRACE_SEC
const CHAIN_TRACE_SEC := TRACES.CHAIN_TRACE_SEC
const TRACE_HEIGHT := TRACES.TRACE_HEIGHT
const BOLT_HEIGHT := TRACES.BOLT_HEIGHT
const SELF_RING_RADIUS := TRACES.SELF_RING_RADIUS
const TRACE_ALPHA := TRACES.TRACE_ALPHA
const ZONE_ALPHA := 0.45
const ZONE_FADE_SEC := 0.3


## The burning strip of the arson module. ModuleEffects moves its time.
class FireZone:
	extends Node3D

	var origin: Vector3 = Vector3.ZERO
	var direction: Vector3 = Vector3.FORWARD
	var length: float = 0.0
	var width: float = 0.0
	## §8яб.4: a pool of this radius round `origin` (0: the strip).
	var radius: float = 0.0
	var life: float = 0.0
	var tick_sec: float = 0.0
	var age: float = 0.0
	var next_tick_at: float = 0.0
	var ticks: int = 0
	var material: StandardMaterial3D
	## §8яб.8: «Керогаз»'s flame over its pool (ChamberFx.FLAME_POOL), faded with it.
	var flame: ShaderMaterial
	var tick_damage: float = 0.0
	## Rules §3а: one burnt by the zone who leaves it burns on (0: no afterburn).
	var afterburn_dps: float = 0.0
	var afterburn_sec: float = 0.0

	## True when `point` (world, any height) is on the strip (in the pool).
	func covers(point: Vector3) -> bool:
		var offset := Vector3(point.x - origin.x, 0.0, point.z - origin.z)
		if radius > 0.0:
			return offset.length() <= radius
		var along := offset.dot(direction)
		if along < 0.0 or along > length:
			return false
		var right := Vector3(-direction.z, 0.0, direction.x)
		return absf(offset.dot(right)) <= width * 0.5


var _controller: DrumController
var _throws_part: THROWS = THROWS.new(self)
var _flights: FLIGHTS = FLIGHTS.new(self)
var _fire: FIRE = FIRE.new(self)
var _player: Hero
var _health: Health
## The modules' effects of this hero, made as each is first cast.
var _effects: Dictionary[StringName, ModuleEffect] = {}
var _trace_look: TRACES = TRACES.new(self)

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
## Where the player was and with how much health, one entry per advance(); the
## first entry is the one a rewind returns to.
var _history_time: PackedFloat64Array = PackedFloat64Array()
var _history_place: PackedVector3Array = PackedVector3Array()
var _history_hp: PackedFloat64Array = PackedFloat64Array()

var _rage_left: float = 0.0

var _ram_flying: bool = false

var _lunge_flying: bool = false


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
	_end_rage()
	for effect: ModuleEffect in _effects.values():
		effect.stop()


func _physics_process(delta: float) -> void:
	advance(delta)
	_throws_part._show_marker()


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
	reset_history()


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
		_throws_part.echo(id)  # Where an aimed shot went, a moment (Q has no aim before it).
		_cast_module(id)
	_cast_overclocked = false
	# The scale is the shot's own: its flight's while it flies, its zone's (set as it is laid).
	if not _ram_flying and not _lunge_flying:
		_cast_scale = 1.0
		_cast_reach = 1.0


func _cast_module(id: StringName) -> void:
	Breakables.module_blast(self, _player.global_position, Breakables.MODULE_REACH)  # Rules §2а: it breaks the small things by him.
	_effect(id).cast(_shot(id))


## The effect of module `id` for this hero: its row's script, made once; a module with none yet - LEGACY.
func _effect(id: StringName) -> ModuleEffect:
	if not _effects.has(id):
		var effect := ModuleEffect.of(id)
		_effects[id] = effect if effect != null else LEGACY.new(id, _cast_legacy, _form_legacy)
	return _effects[id]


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


## The modules with no effect of their own yet (LEGACY): their aim - the lunge's lane and its landing's blast.
func _form_legacy(id: StringName) -> ModuleEffect.Form:
	if id != &"lunge":
		return null
	var run := _flights.lunge_run(_flat(_player.global_position), _aim())
	return ModuleEffect.Form.strip(run["direction"] as Vector3, run["distance"] as float, _preset_tune(&"module/lunge/width"), _preset_tune(&"module/lunge/splash_radius"))


## The modules with no effect of their own yet (LEGACY): their shot.
func _cast_legacy(id: StringName) -> void:
	match id:
		&"wave":
			_preset_wave()
		&"lunge":
			_flights._lunge()
		&"chain":
			var count := roundi(_preset_tune(&"module/chain/targets"))
			_chain_with(
				OVERCLOCK.targets(count, id) if _cast_overclocked else count, _preset_tune(&"module/chain/damage"),
				_preset_tune(&"module/chain/first_range"), _preset_tune(&"module/chain/jump_range"),
				_preset_tune(&"module/chain/stun")
			)
		&"arson":  # Rules §8яб.4: a canister on an arc to the aim, its pool there.
			_throws_part._throw(THROW_CANISTER, _tune(&"mod/canister_flight"))
		&"heartburst":  # Rules §8яб.2: «Синтез»'s core thrown to the aim - it draws, then blasts.
			_throws_part._throw(THROW_CORE, _tune(&"mod/synth_flight"))
		&"decoy":  # Rules §8яо.1: the hero's grey projection at the aim.
			var at := _throws_part.throw_point()
			OVERCLOCK.longer(_cast_overclocked, [&"decoy/sec"], func() -> void: Decoy.place(self, _player, at))
		&"slowtime":  # Rules §8яо.2: the world slower, he as ever (WorldTime; a boss's share of it).
			OVERCLOCK.longer(_cast_overclocked, [&"slowtime/sec"], func() -> void: SLOWTIME.start(_player))
		&"casing":
			var hits := roundi(_preset_tune(&"module/casing/hits"))
			_player.set_casing(OVERCLOCK.charges(hits, id) if _cast_overclocked else hits)
			# Rules §8яб.8 with §8яд.5в: steel plates round him, one shattering with each blow taken.
			ChamberFx.plates(self, _player)
		&"ram":
			_flights._ram()
		&"uppercut":
			_uppercut()
		&"stim":
			_health.heal(_tune(&"mod/stim_heal"))
			_self_ring(id)
		&"rage":
			_rage()
		&"rewind":
			_rewind()
		&"white_noise":  # §8яу.19: a white discharge of the glitch on every enemy on screen, no push.
			discharge_screen(_tune(&"mod/white_noise_damage"), id)
		_:
			push_error("ModuleEffects: no effect for module `%s`" % id)


## Rules §8яб.3 (§8яу.18-19: «Срыв по заказу», «Белый шум»): every enemy on
## screen struck by a white discharge of the glitch, `damage` tagged `tag` (drum/screen_discharge.gd).
func discharge_screen(damage: float, tag: StringName) -> void:
	DISCHARGE.strike(self, damage, tag)


## Rules §8яб.3: the enemies a strike may reach that the camera's frame shows
## (their bodies' middle in its frustum); with no camera, all of them.
func on_screen() -> Array[Node3D]:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var out: Array[Node3D] = []
	for enemy in _targets():
		if camera == null or camera.is_position_in_frustum(enemy.global_position + Vector3(0.0, ON_SCREEN_HEIGHT, 0.0)):
			out.append(enemy)
	return out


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
		_flights._advance_ram(delta)
	if _lunge_flying:
		_flights._advance_lunge(delta)
	_fire._advance_zones(delta)
	_fire._advance_afterburn(delta)
	_throws_part._advance_throws(delta)
	_throws_part._advance_cores(delta)
	for effect: ModuleEffect in _effects.values():
		effect.advance(delta)
	_trace_look.advance(delta)


## Forgets where the player has been: call when a room is entered, so a rewind
## never leads out of it.
func reset_history() -> void:
	_history_time.clear()
	_history_place.clear()
	_history_hp.clear()


func is_raging() -> bool:
	return _rage_left > 0.0


func rage_left() -> float:
	return _rage_left


func is_ramming() -> bool:
	return _ram_flying


## The lunge's flight is on.
func is_lunging() -> bool:
	return _lunge_flying


## Seconds of history a rewind can go back by now (at most `mod/rewind_sec`).
func history_span() -> float:
	if _history_time.is_empty():
		return 0.0
	return _clock - _history_time[0]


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
		var foe := enemy as Enemy
		if foe != null and foe.role == ROLE_BRUTE:
			var scale := foe.push_scale()
			knockback = _preset_tune(&"module/wave/brute_knockback") / maxf(scale, 0.01)
		_strike(enemy, _preset_tune(&"module/wave/damage"), away, knockback, &"wave")
	# Rules §8яд.5в: no hero's teal in it - a white ring of its reach, the fist's white
	# flash, the air bent, the floor's dust, chips, cracks.
	_ring(centre, radius, ChamberFx.FLASH_WHITE, TRACE_SEC, 0.2)
	ChamberFx.impulse(self, centre, radius)


## Q of steps 2 and 3: the hero is busy with the drum (rules §3а.3).
func _on_skip_locked(seconds: float) -> void:
	if _player_alive():
		_player.stun(seconds)


func _arena() -> Arena:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(Groups.ARENA) as Arena


func _preset_tune(key: StringName) -> float:
	return Tuning.f(key, ModuleDb.PRESET_TUNING[key]) * ShooterEffects.reach_of(key) * _reach(key)  # §8яс.11: «Дальнобой»'s metres


# --- the modules ---------------------------------------------------------------

# --- the throws (rules §8яб) ----------------------------------------------------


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


## The chain (a bolt to the nearest enemy that jumps on to the nearest one not hit
## yet) with its numbers: `targets` at most, `damage` and `stun` each, the
## first within `first_range`, each jump within `jump_range`.
func _chain_with(targets: int, damage: float, first_range: float, jump_range: float, stun: float) -> void:
	var from := _flat(_player.global_position)
	var reach := first_range
	var left := maxi(targets, 0)
	# Rules §8ц.3: grounded ones - the discharge never jumps to them.
	var candidates := _targets().filter(func(enemy: Node3D) -> bool: return not HouseGuard.against(enemy, &"chain"))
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
		# Rules §8яб.8 with §8яд.5в: white branching lightning, sparks where it strikes.
		ChamberFx.discharge(self, from, to, CHAIN_TRACE_SEC + 0.1, BOLT_HEIGHT)
		_strike(next, damage, along, 0.0, &"chain")
		_stun(next, stun)
		from = to
		reach = jump_range
		left -= 1
	if left == maxi(targets, 0):
		# Nobody in reach: the discharge is still seen.
		_ring(_flat(_player.global_position), SELF_RING_RADIUS, ChamberFx.FLASH_WHITE, TRACE_SEC, 0.2)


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
	var color := Palette.HERO
	var from := _flat(_player.global_position)
	_ring(from, SELF_RING_RADIUS, color, TRACE_SEC, 1.0)
	if _history_time.is_empty():
		return
	var hp_then := _history_hp[0]
	_player.teleport(_flat(_history_place[0]))
	# §8ял.4: 3 s ago he may have been inside a machine mid-dash - out of it as after the dash.
	_player.step_out(Vector3.ZERO)
	var to := _flat(_player.global_position)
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


## `trace` (begun anew) fades and goes as the timed ones do.
func _keep_trace(trace: TRACES.Trace) -> void:
	_trace_look.keep(trace)


## A ring on the floor; `grow_from` below 1 makes it open up from that share.
func _ring(centre: Vector3, radius: float, color: Color, seconds: float, grow_from: float) -> void:
	_trace_look.ring(centre, radius, color, seconds, grow_from)


## The mark of a module that acts on the player himself: in his teal, whatever
## the module (art bible, section 2).
func _self_ring(_id: StringName) -> void:
	_trace_look.self_ring(_flat(_player.global_position))


## A lane on the floor from `from` to `to`. `seconds` 0: the caller times it.
func _strip(from: Vector3, to: Vector3, width: float, color: Color, seconds: float) -> TRACES.Trace:
	return _trace_look.strip(from, to, width, color, seconds, _lane_way())


func _place_strip(trace: TRACES.Trace, from: Vector3, to: Vector3, width: float) -> void:
	_trace_look.place_strip(trace, from, to, width, _lane_way())


## A lane's way while its two ends are one point: the ram's (the lunge's lane too, as it always was).
func _lane_way() -> Vector3:
	return _flights._ram_direction


## A straight bolt between two points at chest height.
func _bolt(from: Vector3, to: Vector3, color: Color) -> void:
	_trace_look.bolt(from, to, color)


## A filled arc on the floor before `aim`.
func _sector(centre: Vector3, aim: Vector3, reach: float, half_arc: float, color: Color) -> void:
	_trace_look.sector(centre, aim, reach, half_arc, color)


func _on_player_died(_hit: HitInfo) -> void:
	_end_rage()
	for effect: ModuleEffect in _effects.values():
		effect.stop()


## Rules §8яд section 2 with §8яд.5в: «Синтез»'s point and time from
## its throw - a thin white circle of its blast's radius on the floor at the
## landing, and over the core's spot a thin white ring emptying till the blast
## (the flight and the pull, `total`). Its own clock; gone at the blast (or
## freed with the core by ModuleEffects).
class SynthTimer:
	extends Node3D

	const RING_RADIUS := 0.7
	const WIDTH := 0.04
	const HEIGHT := 0.06
	const SEGMENTS := 48

	var total: float = 1.0
	var left: float = 1.0
	var _circle: MeshInstance3D
	var _arc: MeshInstance3D
	var _arc_mesh: ImmediateMesh

	static func make(at: Vector3, radius: float, seconds: float) -> SynthTimer:
		var timer := SynthTimer.new()
		timer.name = "SynthTimer"
		timer.top_level = true
		timer.total = maxf(seconds, 0.05)
		timer.left = timer.total
		timer.position = Vector3(at.x, HEIGHT, at.z)
		timer._build(radius)
		return timer

	## The share of its time left (tests): 1 at the throw, 0 at the blast.
	func share() -> float:
		return clampf(left / total, 0.0, 1.0)

	func circle_radius() -> float:
		return _circle.scale.x if _circle != null else 0.0

	func _build(radius: float) -> void:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(ChamberFx.FLASH_WHITE, 0.7)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_circle = MeshInstance3D.new()
		_circle.name = "BlastCircle"
		var torus := TorusMesh.new()
		torus.inner_radius = 1.0 - WIDTH / maxf(radius, 0.1)
		torus.outer_radius = 1.0
		torus.rings = 64
		torus.ring_segments = 4
		_circle.mesh = torus
		_circle.material_override = material
		_circle.scale = Vector3(radius, 0.05, radius)
		_circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_circle)
		_arc_mesh = ImmediateMesh.new()
		_arc = MeshInstance3D.new()
		_arc.name = "TimerArc"
		_arc.mesh = _arc_mesh
		_arc.material_override = material
		_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_arc)
		_draw_arc()

	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()
			return
		_draw_arc()

	## The ring left: a flat strip round the core's spot, from 12 o'clock on.
	func _draw_arc() -> void:
		_arc_mesh.clear_surfaces()
		var count := maxi(roundi(SEGMENTS * share()), 1)
		_arc_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for step in count + 1:
			var angle := -PI * 0.5 + TAU * share() * float(step) / float(count)
			var along := Vector3(cos(angle), 0.0, sin(angle))
			_arc_mesh.surface_add_vertex(along * (RING_RADIUS - WIDTH * 2.0))
			_arc_mesh.surface_add_vertex(along * (RING_RADIUS + WIDTH * 2.0))
		_arc_mesh.surface_end()


## Rules §8яб.6, §8яб.7а: where a throw lands (module_throws.gd).
func throw_point() -> Vector3:
	return _throws_part.throw_point()


## §8яб.2: whether a core draws `enemy`.
static func drawn(enemy: Node) -> bool:
	return THROWS.drawn(enemy)


## The cores drawing now (tests).
func cores() -> int:
	return _throws_part.cores()


## No wall (a `world` body) and no pit between two points on the floor.
func clear_line(from: Vector3, to: Vector3) -> bool:
	return _flights.clear_line(from, to)


## True while `enemy` burns on after the fire.
func is_afterburning(enemy: Node3D) -> bool:
	return _fire.is_afterburning(enemy)


## Fire zones burning now.
func zone_count() -> int:
	return _fire.zone_count()


## Removes the fire still burning (a new room).
func clear_zones() -> void:
	_fire.clear_zones()


## Enemies burning on after the fire now.
func afterburn_count() -> int:
	return _fire.afterburn_count()
