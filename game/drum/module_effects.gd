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

## Rules §8яб.3 (task 23): the cursed shot's discharge struck (the screen's tears follow it).
signal cursed_discharged
## Rules §8яб.2, §8яб.4: a thrown thing landed (THROW_*) at `at`.
signal throw_landed(kind: StringName, at: Vector3)
## Rules §8яб.8: «Синтез»'s core blasts at `at` (its sound, AudioDirector).
signal core_blasted(at: Vector3)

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
	## strongest of the drum (over «Синтез Корчатова»: 7 m, 60, 16); damage times
	## `drum/cursed_power`. §8яб.3 made it a discharge with no push (task 32, T3:
	## its unread mod/cursed_knockback 18 removed).
	&"mod/cursed_radius": 8.0,
	&"mod/cursed_damage": 80.0,
	&"mod/rage_sec": 5.0,
	&"mod/rage_scale": 2.0,
	&"mod/rage_psychosis": 6.0,
	&"mod/rewind_sec": 3.0,
	## Rules §8яб (task 23): the throws of the presets' drum - the aim point (the
	## mouse no farther than throw_reach; the stick: the nearest group in its cone,
	## throw_pad_reach without one), «Синтез»'s core (its flight, its pull for
	## pull_sec within pull_radius at `synth_pull` m/s at the rim, then its blast),
	## «Керогаз»'s canister (its flight, its pool's radius; the fire's numbers are
	## module/arson/*).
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
## Rules §8яб: what is thrown; the modules thrown at the aim (the marker of the
## landing while one is under the hammer); the height a body is seen on screen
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
const ARC_PEAK := 1.6
## The colour of the presets' throws and their marker: the amber of the
## technics (§8яб.8: not the hero's teal, not the allies' gold).
const THROW_COLOR := Palette.ORANGE
const MARKER_WIDTH := 0.04
## §8яд.5б-5в (task 25): the aim's outline white, grey with «ПОМЕХИ» in a fixer's field.
const MARKER_ALPHA := 0.85
const MARKER_JAMMED := Palette.GREY
const JAMMED_TEXT := &"DRUM_JAMMED_TEXT"
## Where the hero's strong strike is (its aim, §8яд).
const STRIKE_PATH := ^"WeaponMount/Strike"
## The ram keeps sweeping this long after its time is up: the flight ends on a tick.
const RAM_GRACE_SEC := 0.05
## Rules §8яб.5 (task 23): «Таран-привод»'s swing (Trophies.ram_swing).
const RAM_DRIVE_TAG := &"ram_drive"
## Rules §8яб.8: the cursed one's discharges stay this long.
const CURSED_BOLT_SEC := 0.3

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
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # Appears in place: interpolation would smear it from the origin.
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
var _ram_trace: Trace

var _zones: Array[FireZone] = []
## §8яб: the things in the air [{kind, from, to, age, flight, node}], the cores
## drawing [{at, left, scale, node}], the landing's marker.
var _throws: Array[Dictionary] = []
var _cores: Array[Dictionary] = []
var _jam_word: Label3D
var _marker: MeshInstance3D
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
	add_to_group(GROUP)
	for key: StringName in TUNING:  # Every key registered at start: the debug HUD lists them before the first use.
		_tune(key)
	for key: StringName in PRESET_TUNING:
		_preset_tune(key)
	Events.player_died.connect(_on_player_died)


func _exit_tree() -> void:
	_end_rage()


func _physics_process(delta: float) -> void:
	advance(delta)
	_show_marker()


## Whose modules these are. `player` needs a Health child; the rest of the
## player contract (get_aim_direction, launch, teleport, set_casing) is called
## when it is there.
func setup(controller: DrumController, player: Node3D) -> void:
	if is_instance_valid(_controller) and _controller.module_cast.is_connected(cast):
		_controller.module_cast.disconnect(cast)
	if is_instance_valid(_controller) and _controller.skip_locked.is_connected(_on_skip_locked):
		_controller.skip_locked.disconnect(_on_skip_locked)
	if is_instance_valid(_controller) and _controller.injected.is_connected(_on_skip_locked):
		_controller.injected.disconnect(_on_skip_locked)
	if is_instance_valid(_controller) and _controller.cursed_cast.is_connected(cast_cursed):
		_controller.cursed_cast.disconnect(cast_cursed)
	_controller = controller
	_player = player
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.module_cast.connect(cast)
		controller.skip_locked.connect(_on_skip_locked)
		controller.injected.connect(_on_skip_locked)  # Rules §8яа.3 (task 22): the ampoule's prick holds the hero as Q does.
		controller.cursed_cast.connect(cast_cursed)
		(load("res://drum/slowtime_watch.gd") as GDScript).call(&"watch", self, controller, player)  # §8яо.2 (task 35): warm before its first shot.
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
	Breakables.module_blast(self, _player.global_position, Breakables.MODULE_REACH)  # Task 5 (rules §2а): it breaks the small things by him.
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
			&"arson":  # Rules §8яб.4 (task 23): a canister on an arc to the aim, its pool there.
				_throw(THROW_CANISTER, _tune(&"mod/canister_flight"))
				return
			&"heartburst":  # Rules §8яб.2: «Синтез»'s core thrown to the aim - it draws, then blasts.
				_throw(THROW_CORE, _tune(&"mod/synth_flight"))
				_add_psychosis(_tune(&"mod/heartburst_psychosis"))
				return
			&"decoy":  # Rules §8яо.1 (task 34.1): the hero's grey projection at the aim.
				Decoy.place(self, _player, throw_point())
				return
			&"slowtime":  # Rules §8яо.2 (task 34.2): the world 95 % slower 3 s, he as ever (WorldTime).
				(load("res://drum/slowtime.gd") as GDScript).call(&"start", _player)
				return
			&"casing":
				if _player.has_method(&"set_casing"):
					_player.call(&"set_casing", roundi(_preset_tune(&"module/casing/hits")))
				# Rules §8яб.8 with §8яд.5в: steel plates round him, one shattering with each blow taken.
				ChamberFx.plates(self, _player)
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
	# Rules §8яб.3 (task 23): a glitch over the whole screen - every enemy in the
	# camera's frame struck by a violet discharge from the hero, `mod/cursed_damage`
	# (×power), no push: a discharge, not a blast; walls stop none of it.
	var from := _flat(_player.global_position)
	for enemy in on_screen():
		_strike(enemy, _tune(&"mod/cursed_damage") * power, Vector3.ZERO, 0.0, CURSED_TAG)
		# Rules §8яб.8: a violet discharge from the hero to each - a glitch's (QA: glitch_fx).
		ChamberFx.jagged(self, from, _flat(enemy.global_position), Palette.GLITCH, CURSED_BOLT_SEC, 2, BOLT_HEIGHT, 0, ChamberFx.GLITCH_GROUP)
	cursed_discharged.emit()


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
		_advance_ram(delta)
	if _lunge_flying:
		_advance_lunge(delta)
	_advance_zones(delta)
	_advance_afterburn(delta)
	_advance_throws(delta)
	_advance_cores(delta)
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
	# Rules §8яд.5в (task 25, the author): no hero's teal in it - a white ring of
	# its reach, the fist's white flash, the air bent, the floor's dust, chips, cracks.
	_ring(centre, radius, ChamberFx.FLASH_WHITE, TRACE_SEC, 0.2)
	ChamberFx.impulse(self, centre, radius)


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
	# §8яд.5в (task 25, the lead): «Стриж»'s trail and landing white, no teal.
	_lunge_trace = _strip(from, from, PLAYER_RADIUS * 2.0, ChamberFx.FLASH_WHITE, 0.0)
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
		_lunge_trace.begin(_lunge_trace.mesh, Color(ChamberFx.FLASH_WHITE, TRACE_ALPHA), TRACE_SEC)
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
	_ring(here, radius, ChamberFx.FLASH_WHITE, TRACE_SEC, 0.4)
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
	# Rules §8яб.8 with §8яд.5в: broken white arcs of interference running out
	# along the cone, static over it (no teal).
	ChamberFx.radio_arcs(self, centre, aim, reach, half)


## Q of steps 2 and 3: the hero is busy with the drum (rules §3а.3).
func _on_skip_locked(seconds: float) -> void:
	if _player_alive() and _player.has_method(&"stun"):
		_player.call(&"stun", seconds)


func _arena() -> Arena:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(Arena.GROUP) as Arena


func _preset_tune(key: StringName) -> float:
	return Tuning.f(key, PRESET_TUNING[key]) * ShooterEffects.reach_of(key)  # §8яс.11: «Дальнобой»'s metres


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
## width is hurt once and thrown forward and aside; over a hole as a dash (41).
func _ram() -> void:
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
		_player.call(&"launch", _ram_direction, _tune(&"mod/ram_distance"), _ram_left, true)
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
		var push := _ram_direction
		if aside.length() >= POINT_BLANK:
			push = (aside.normalized() + _ram_direction).normalized()
		_strike(enemy, _tune(&"mod/ram_damage"), push, _tune(&"mod/ram_knockback"), &"ram")
	_ram_from = here
	if is_instance_valid(_ram_trace):
		_place_strip(_ram_trace, _ram_start, here, _tune(&"mod/ram_width"))


# --- the throws (rules §8яб, task 23) --------------------------------------------

## Rules §8яб.6 with the critic's §8яб.7а: where a throw lands - the mouse: the
## point under it, mod/throw_reach at most; the stick: the middle of the group
## round the nearest enemy in its cone (mod/throw_pad_cone_deg) within the reach,
## mod/throw_pad_reach along it with none there. A wall on the way: short of it.
func throw_point() -> Vector3:
	if not _player_alive():
		return Vector3.ZERO
	var here := _flat(_player.global_position)
	var aim := _aim()
	var reach := _tune(&"mod/throw_reach")
	var point := here + aim
	var pad: Variant = _player.call(&"is_gamepad_mode") if _player.has_method(&"is_gamepad_mode") else false
	if pad is bool and pad:
		var nearest: Node3D = null
		var best := INF
		var half := deg_to_rad(_tune(&"mod/throw_pad_cone_deg")) * 0.5
		for enemy in _targets():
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
			for enemy in _targets():
				if _flat(enemy.global_position).distance_to(_flat(nearest.global_position)) <= GROUP_REACH:
					middle += _flat(enemy.global_position)
					count += 1
			point = middle / float(maxi(count, 1))
	elif _player.has_method(&"get_aim_point"):
		var under: Vector3 = _player.call(&"get_aim_point")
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


## Throws `kind` from the hero to throw_point(): in the air `flight` s on a low arc.
func _throw(kind: StringName, flight: float) -> void:
	var from := _flat(_player.global_position)
	var to := throw_point()
	var body := MeshInstance3D.new()
	body.name = "Thrown_%s" % kind
	if kind == THROW_CORE:
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.44
		body.mesh = sphere
	else:
		var can := CylinderMesh.new()
		can.top_radius = 0.14
		can.bottom_radius = 0.14
		can.height = 0.38
		body.mesh = can
	var material := StandardMaterial3D.new()
	material.albedo_color = THROW_COLOR.darkened(0.4)
	material.emission_enabled = true
	material.emission = THROW_COLOR
	material.emission_energy_multiplier = 1.5 if kind == THROW_CORE else 0.4
	if kind == THROW_CORE:
		# §8яд.5в (the author: no orange): the core white-hot, its steel dark.
		material.albedo_color = Color(0.3, 0.3, 0.32)
		material.emission = ChamberFx.HEAT
	else:
		# §8яд.5в: the canister dark tin, no glow of its own.
		material.albedo_color = Color(0.3, 0.31, 0.33)
		material.metallic = 0.6
		material.roughness = 0.4
		material.emission_enabled = false
	body.material_override = material
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.top_level = true
	add_child(body)
	body.global_position = from + Vector3(0.0, LINE_HEIGHT, 0.0)
	var record := {"kind": kind, "from": from, "to": to, "age": 0.0, "flight": maxf(flight, 0.05), "node": body, "scale": _cast_scale}
	# §8яд section 2 (task 25): a delayed effect shows its point and time from the
	# throw - the core's blast circle and its timer, white (§8яд.5в).
	if kind == THROW_CORE:
		var timer := SynthTimer.make(to, _tune(&"mod/synth_radius"), maxf(flight, 0.05) + _tune(&"mod/synth_pull_sec"))
		add_child(timer)
		record["timer"] = timer
	_throws.append(record)


func _advance_throws(delta: float) -> void:
	for index in range(_throws.size() - 1, -1, -1):
		var throw := _throws[index]
		throw["age"] = float(throw["age"]) + delta
		var share := clampf(float(throw["age"]) / float(throw["flight"]), 0.0, 1.0)
		var from: Vector3 = throw["from"]
		var to: Vector3 = throw["to"]
		var node: Variant = throw["node"]
		if is_instance_valid(node):
			var height := lerpf(LINE_HEIGHT, 0.2, share) + ARC_PEAK * 4.0 * share * (1.0 - share)
			(node as Node3D).global_position = from.lerp(to, share) + Vector3(0.0, height, 0.0)
		if share < 1.0:
			continue
		_throws.remove_at(index)
		_land(throw)


## A throw down: the core starts drawing (its node left on the floor), the
## canister breaks into its pool.
func _land(throw: Dictionary) -> void:
	var at: Vector3 = throw["to"]
	var node: Variant = throw["node"]
	throw_landed.emit(throw["kind"], at)
	if throw["kind"] == THROW_CORE:
		if is_instance_valid(node):
			(node as Node3D).global_position = at + Vector3(0.0, 0.22, 0.0)
		_cores.append({"at": at, "left": _tune(&"mod/synth_pull_sec"), "scale": throw["scale"], "node": node, "timer": throw.get("timer")})
		_ring(at, _tune(&"mod/synth_pull_radius"), ChamberFx.FLASH_WHITE, TRACE_SEC, 1.0)
		# Rules §8яб.8, §8яд.5в: white streaks drawn into the core while it pulls.
		ChamberFx.funnel(self, at, _tune(&"mod/synth_pull_radius"), _tune(&"mod/synth_pull_sec"))
		return
	if is_instance_valid(node):
		(node as Node).queue_free()
	# §8яд.5в: the canister bursts - its shards, a gulp of heat, sparks.
	ChamberFx.canister_burst(self, at)
	var before := _cast_scale
	_cast_scale = float(throw["scale"])
	_pool(at)
	_cast_scale = before


## §8яб.4: «Керогаз»'s pool at `at` - a circle of mod/canister_radius, the
## presets' fire numbers (its ticks, its afterburn, its life).
func _pool(at: Vector3) -> void:
	var zone := FireZone.new()
	zone.name = "FirePool"
	zone.origin = _flat(at)
	zone.radius = _tune(&"mod/canister_radius")
	zone.life = _preset_tune(&"module/arson/sec")
	zone.tick_sec = maxf(_preset_tune(&"module/arson/tick_sec"), 0.01)
	zone.tick_damage = _preset_tune(&"module/arson/tick_damage") * _cast_scale
	zone.afterburn_dps = _preset_tune(&"module/arson/afterburn_dps") * _cast_scale
	zone.afterburn_sec = _preset_tune(&"module/arson/afterburn_sec")
	zone.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var disc := CylinderMesh.new()
	disc.top_radius = zone.radius
	disc.bottom_radius = zone.radius
	disc.height = 0.04
	disc.radial_segments = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Rules §8яб.8 with §8яд.5в: the dark oil under a white-yellow flame on
	# noise, grey smoke over it.
	material.albedo_color = Color(ChamberFx.OIL, ZONE_ALPHA)
	zone.material = material
	var floor_mark := MeshInstance3D.new()
	floor_mark.name = "Floor"
	floor_mark.mesh = disc
	floor_mark.material_override = material
	floor_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(floor_mark)
	var flame := ChamberFx.flame_disc(zone.radius)
	zone.flame = flame.material_override as ShaderMaterial
	zone.add_child(flame)
	add_child(zone)
	zone.global_transform = Transform3D(Basis.IDENTITY, zone.origin + Vector3(0.0, TRACE_HEIGHT, 0.0))
	ChamberFx.flames(zone, zone.origin, zone.radius, zone.life)
	_zones.append(zone)
	_burn_due(zone)


## §8яб.2: the cores drawing the enemies round them (stronger at the rim, a
## brute half, none of the bosses, the Brigade's workers, the fused, the antennas,
## the core of the house), then blasting.
func _advance_cores(delta: float) -> void:
	for index in range(_cores.size() - 1, -1, -1):
		var core := _cores[index]
		core["left"] = float(core["left"]) - delta
		var at: Vector3 = core["at"]
		if float(core["left"]) > 0.0:
			_draw_to(at)
			_pulse(core)
			continue
		_cores.remove_at(index)
		var node: Variant = core["node"]
		if is_instance_valid(node):
			(node as Node).queue_free()
		# §8яд: its timer goes with it.
		var timer: Variant = core.get("timer")
		if is_instance_valid(timer):
			(timer as Node).queue_free()
		var before := _cast_scale
		_cast_scale = float(core["scale"])
		_blast_at(at, &"heartburst", _tune(&"mod/synth_radius"), _tune(&"mod/synth_damage"), _tune(&"mod/synth_knockback"))
		_cast_scale = before
		# Rules §8яд.5в (task 25): its blast - a mini atomic one, white and grey.
		ChamberFx.synth_blast(self, at, _tune(&"mod/synth_radius"))
		core_blasted.emit(at)


func _draw_to(at: Vector3) -> void:
	var reach := _tune(&"mod/synth_pull_radius")
	for enemy in _targets():
		if not enemy.has_method(&"pull") or not drawn(enemy):
			continue
		var to := _flat(at) - _flat(enemy.global_position)
		if to.length() > reach or to.length() < 0.3:
			continue
		var speed := _tune(&"mod/synth_pull") * lerpf(0.33, 1.0, to.length() / maxf(reach, 0.01))
		if enemy is Brute:
			speed *= 0.5
		enemy.call(&"pull", to.normalized() * speed)


## §8яд.5в: the core pulses as it draws - faster and brighter as its blast nears.
func _pulse(core: Dictionary) -> void:
	var node: Variant = core["node"]
	if not is_instance_valid(node):
		return
	var mesh := node as MeshInstance3D
	var left := float(core["left"])
	var due := clampf(1.0 - left / maxf(_tune(&"mod/synth_pull_sec"), 0.01), 0.0, 1.0)
	var beat := 0.5 + 0.5 * sin(_clock * TAU * lerpf(4.0, 12.0, due))
	mesh.scale = Vector3.ONE * (1.0 + 0.25 * beat * (0.5 + due))
	var material := mesh.material_override as StandardMaterial3D
	if material != null:
		material.emission_energy_multiplier = lerpf(1.5, 5.0, due) * (0.6 + 0.4 * beat)


## §8яб.2: whether a core draws `enemy`.
static func drawn(enemy: Node) -> bool:
	return not (enemy is Boss or enemy is BrigadeWorker or enemy is Fused or enemy is RoofAntenna or enemy is HouseCore)


## The cores drawing now (tests).
func cores() -> int:
	return _cores.size()


## A blast at `centre`: everyone within `radius` hurt and thrown away from it.
func _blast_at(centre: Vector3, id: StringName, radius: float, damage: float, knockback: float) -> void:
	var middle := _flat(centre)
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - middle
		if offset.length() > radius:
			continue
		var away := _aim() if offset.length() < POINT_BLANK else offset.normalized()
		_strike(enemy, damage, away, knockback, id)
	_ring(middle, radius, ChamberFx.FLASH_WHITE, TRACE_SEC, 0.2)


## §8яб.6 with §8яд section 2 and §8яд.5б-5в (task 25): the landing's outline at
## throw_point() under the cursor, thin white - grey with «ПОМЕХИ» in a fixer's
## field (the throw a misfire there). In the drum's loop only while the hero's
## aim of a throw chamber is open (Strike.is_aiming: the first press opened it;
## under the hammer alone nothing); in the presets that fire by F while the
## drum is charged with a throw under the hammer (as §8яб.6 had it).
func _show_marker() -> void:
	var due := false
	if is_instance_valid(_controller) and _preset_numbers() and _controller.combat_active and _player_alive():
		if _controller.is_loop():
			var strike := _player.get_node_or_null(STRIKE_PATH) as Strike
			due = strike != null and strike.is_aiming()
		elif _controller.is_ready():
			var drum := _controller.drum
			due = THROWN_MODULES.has(drum.module_at(drum.shot_chamber(_controller.skip_empty())))
	if not due:
		if _marker != null:
			_marker.visible = false
		return
	if _marker == null:
		_marker = MeshInstance3D.new()
		_marker.name = "ThrowMarker"
		var ring := TorusMesh.new()
		ring.inner_radius = 1.0 - MARKER_WIDTH
		ring.outer_radius = 1.0
		ring.rings = 48
		ring.ring_segments = 4
		_marker.mesh = ring
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(ChamberFx.FLASH_WHITE, MARKER_ALPHA)
		_marker.material_override = material
		_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_marker.top_level = true
		add_child(_marker)
		_jam_word = Label3D.new()
		_jam_word.name = "Jammed"
		_jam_word.text = Strings.of(JAMMED_TEXT)
		_jam_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_jam_word.no_depth_test = true
		_jam_word.pixel_size = 0.008
		_jam_word.font_size = 40
		_jam_word.outline_size = 10
		_jam_word.modulate = MARKER_JAMMED
		_jam_word.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
		_jam_word.top_level = true
		_jam_word.visible = false
		add_child(_jam_word)
	var drum := _controller.drum
	var under := drum.module_at(drum.shot_chamber(_controller.skip_empty()))
	var radius := Decoy.tuned(&"decoy/radius") if under == &"decoy" else (_tune(&"mod/synth_radius") if under == &"heartburst" else _tune(&"mod/canister_radius"))
	var point := throw_point()
	_marker.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(radius, 0.1, radius)), point + Vector3(0.0, TRACE_HEIGHT, 0.0))
	_marker.visible = true
	var jammed := _controller.is_jammed()
	(_marker.material_override as StandardMaterial3D).albedo_color = Color(MARKER_JAMMED, MARKER_ALPHA) if jammed else Color(ChamberFx.FLASH_WHITE, MARKER_ALPHA)
	_jam_word.visible = jammed
	_jam_word.global_position = point + Vector3(0.0, 0.6, 0.0)


## True while the outline says «ПОМЕХИ» (a fixer's field; tests).
func is_marker_jammed() -> bool:
	return is_marker_shown() and _jam_word != null and _jam_word.visible


## True while the landing's outline shows (tests).
func is_marker_shown() -> bool:
	return _marker != null and _marker.visible


## Where the outline stands (tests).
func marker_point() -> Vector3:
	return _flat(_marker.global_position) if _marker != null else Vector3.INF


## Rules §8яб.5 (task 23): «Таран-привод» - a wide swing before the hero (its arc
## `arc_deg` and `reach`): everyone in it struck `damage` (×`scale`) and thrown
## `knockback` away; the floor of the swing wet `wet_sec` (WetFloor: a push over
## it slides half as far again).
func ram_swing(arc_deg: float, reach: float, damage: float, knockback: float, wet_sec: float, scale: float = 1.0, wet_friction: float = WetFloor.FRICTION) -> void:
	if not _player_alive():
		return
	var centre := _flat(_player.global_position)
	var aim := _aim()
	var half := deg_to_rad(arc_deg) * 0.5
	var wet := WetFloor.new().setup(centre, aim, reach, arc_deg, wet_sec, wet_friction)
	var room := get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	(room if room != null else self).add_child(wet)
	for enemy in _targets():
		var offset := _flat(enemy.global_position) - centre
		var body: Variant = enemy.get(&"body_radius")
		if offset.length() > reach + (float(body) if body != null else 0.4):
			continue
		if offset.length() > POINT_BLANK and aim.angle_to(offset.normalized()) > half:
			continue
		var away := offset.normalized() if offset.length() > POINT_BLANK else aim
		_strike(enemy, damage * scale, away, knockback, RAM_DRIVE_TAG)
	# Rules §8яб.8 with §8яд.5в: a wide grey-white wet sheen, splashes and mist
	# off the wet floor.
	ChamberFx.swing(self, centre, aim, reach, half)
	ChamberFx.splash(self, centre, aim, reach)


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
		if _preset_numbers():
			# Rules §8яб.8 with §8яд.5в: white branching lightning, sparks where it strikes.
			ChamberFx.discharge(self, from, to, CHAIN_TRACE_SEC + 0.1, BOLT_HEIGHT)
		else:
			_bolt(from, to, color)
		_strike(next, damage, along, 0.0, &"chain")
		_stun(next, stun)
		from = to
		reach = jump_range
		left -= 1
	if left == maxi(targets, 0):
		# Nobody in reach: the discharge is still seen.
		if _preset_numbers():
			_ring(_flat(_player.global_position), SELF_RING_RADIUS, ChamberFx.FLASH_WHITE, TRACE_SEC, 0.2)
		else:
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
			if zone.flame != null:
				zone.flame.set_shader_parameter(&"fade", left / ZONE_FADE_SEC)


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
	amount *= _cast_scale * ShooterEffects.damage_scale(tag)  # §8яс.11: «Калибр», the shop's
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
	return Tuning.f(key, TUNING[key]) * ShooterEffects.reach_of(key)  # §8яс.11: «Дальнобой»'s metres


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


## Rules §8яд section 2 with §8яд.5в (task 25): «Синтез»'s point and time from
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
