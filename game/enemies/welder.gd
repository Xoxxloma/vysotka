## Rules §8яв.1 (the author's task 24, D-075) with the critic's §8яв.3а: the
## welder (сварщик) - tier 2's far one, in the shooter's place. The shooter's
## ways on its own numbers (its shooter/* keys read as welder/*): it keeps
## `welder/keep_min` 4 - `welder/keep_max` 6.5 m from the hero, backs off nearer
## than `welder/flee` 3 m, steps out to see him, hides between beams; one beam
## of the room at a time (the shot token). Its attack: a red line `welder/warn`
## 0.6 s along its aim, then the welding beam `welder/beam_sec` 2 s - its aim
## turning at the hero no faster than `welder/turn` 45° a second (a step aside
## or a dash gets out), `welder/reach` 7 m long or to the first cover (a wall, a
## column, a machine, a crate: the world's bodies); the hero within
## `welder/width` 0.6 m of its axis takes `welder/damage` 16 a second (ticks of
## BEAM_TICK; task 51, the author on build task-50: «очень много сносят» - 20 before). It runs through enemies and hurts none of them. A blow of the
## hero's that reaches it - fists, the strong strike, a throw, a drum's shot -
## breaks the line or the beam: it stands `welder/recover` 1 s. The first beam
## `welder/first` 2 s after it comes, then `welder/cooldown` 3 s between them.
## Health `welder/hp` - the shooter's 40 (tier 2 scales it). Rules §8ял.2 (the
## author after task 30: «дальник с горелкой вообще непонятно что стреляет»;
## his answer «луч, но читаемый») - its look: the warning a thick (WARN_WIDTH)
## pulsing red line from the torch along its aim; the beam a thick white-blue
## core (§8як.14's torch, CORE_COLOR) in an amber halo (orange, not the allies'
## gold), sparks at the torch and at its end; the hero in it sparks (HitSparks)
## and sizzles (Events.welder_burned); the floor under its end scorched -
## dark, gone in `welder/scorch_sec` 2 s, no harm. `welder/cooldown` 2 s
## between beams (§8ял.2, was 3). Task 28, §5: its look its own model (WelderLook:
## the mask, the torch at TorchTip burning white-blue, the tanks light steel with
## red caps; its body a capsule of radius 0.35), the beam drawn from the
## torch's nozzle; without the model (the capsules asked for, a clone without
## LFS) the old primitives - a mask, two tanks, a torch - on the capsule.
class_name Welder
extends Shooter

const ROLE := &"welder"
## Task 47.7 (QA's list No. 59): its torch lit as it aims (the shooter's own are not its).
const STATE_SOUNDS_OWN: Dictionary[State, StringName] = {State.AIM: &"welder_ignite"}
const TUNING_OWN: Dictionary[StringName, float] = {
	&"welder/hp": 40.0,
	&"welder/speed": 4.5,
	&"welder/keep_min": 4.0,
	&"welder/keep_max": 6.5,
	&"welder/flee": 3.0,
	&"welder/first": 2.0,
	&"welder/warn": 0.6,
	&"welder/beam_sec": 2.0,
	&"welder/turn": 45.0,
	&"welder/reach": 7.0,
	&"welder/width": 0.6,
	&"welder/damage": 16.0,
	&"welder/recover": 1.0,
	&"welder/cooldown": 2.0,
	&"welder/scorch_sec": 2.0,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"welder/damage"]
## The shooter's keys its machinery reads, read as the welder's.
const KEYS: Dictionary[StringName, StringName] = {
	&"shooter/hp": &"welder/hp", &"shooter/speed": &"welder/speed",
	&"shooter/keep_min": &"welder/keep_min", &"shooter/keep_max": &"welder/keep_max",
	&"shooter/flee_range": &"welder/flee", &"shooter/first_shot": &"welder/first",
	&"shooter/aim": &"welder/warn", &"shooter/turn_deg": &"welder/turn",
	&"shooter/reload": &"welder/cooldown",
}
## The beam's harm comes in ticks this long.
const BEAM_TICK := 0.1
## The tag of its beam's harm (the run log: welder_beam).
const BEAM_TAG := &"beam"
## What breaks it: a blow of the hero's that reached it.
const BREAKING: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]
## The halo and its core (radii), the glow at its end. §8ял.2: thick, the
## core white-blue (hue 0.58, low saturation: no teal), the halo amber.
const ARC_RADIUS := 0.19
const CORE_RADIUS := 0.065
const SPARK_RADIUS := 0.2
const ARC_COLOR := Color(Palette.ORANGE, 0.45)
const CORE_COLOR := Color(0.86, 0.93, 1.0)
## The core flickers: its thickness this share either way, frame to frame.
const FLICKER := 0.18
## §8ял.2: the warning line - this wide, pulsing every WARN_PULSE s between
## these alphas.
const WARN_WIDTH := 0.25
const WARN_PULSE := 0.2
const WARN_ALPHA := Vector2(0.4, 0.95)
## The sparks (the torch's, the end's, the hero's): their colour (a white
## amber, not gold), size, speed, fall.
const SPARK_COLOR := Color(1.0, 0.86, 0.62)
const SPARK_SIZE := 0.05
const SPARK_SPEED := 4.0
const SPARK_GRAVITY := 9.0
## The scorch under its end: a mark every SCORCH_EVERY s once its end moved
## SCORCH_STEP, this big, SCORCH_POOL of them; hot amber-dark, then dark, then gone.
const SCORCH_EVERY := 0.08
const SCORCH_STEP := 0.15
const SCORCH_SIZE := 0.5
const SCORCH_POOL := 32
const SCORCH_LIFT := 0.025
const SCORCH_HOT := Color(0.42, 0.17, 0.05, 0.9)
const SCORCH_DARK := Color(0.05, 0.045, 0.04, 0.8)
## The hero's sizzle at most this often while the beam holds him.
const SIZZLE_EVERY := 0.35
## Its look's parts (no signal colour but the mask's slit, its eyes).
const MASK := Color(0.2, 0.21, 0.23)
const TANK := Color(0.28, 0.3, 0.32)
const TORCH := Color(0.36, 0.37, 0.4)

## Beams begun and broken (tests, the record).
var beams: int = 0
var beams_broken: int = 0
var _tick_clock: float = 0.0
var _stand_left: float = 0.0
var _arc: MeshInstance3D
var _core: MeshInstance3D
var _sparks: MeshInstance3D
## §8ял.2: the sparks at the torch, at the end, on the hero; the scorch marks
## (each {node, left}); when the next goes down, where the last went; the sizzle's clock.
var _torch_sparks: CPUParticles3D
var _end_sparks: CPUParticles3D
var _hit_sparks: CPUParticles3D
var _scorches: Array[MeshInstance3D] = []
var _scorch_left: Array[float] = []
var _scorch_next: int = 0
var _scorch_in: float = 0.0
var _scorch_at: Vector3 = Vector3.INF
var _sizzle_in: float = 0.0
var _hero_in_beam: bool = false
var _warn_clock: float = 0.0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	_arc = _beam_part("Arc", ARC_RADIUS, ARC_COLOR)
	_core = _beam_part("Core", CORE_RADIUS, CORE_COLOR)
	_torch_sparks = _spark_emitter("TorchSparks", 18, 0.35)
	_end_sparks = _spark_emitter("EndSparks", 28, 0.45)
	_hit_sparks = _spark_emitter("HitSparks", 36, 0.4)
	for i in SCORCH_POOL:
		_scorches.append(_scorch_mark(i))
		_scorch_left.append(0.0)
	_sparks = MeshInstance3D.new()
	_sparks.name = "Sparks"
	var ball := SphereMesh.new()
	ball.radius = SPARK_RADIUS
	ball.height = SPARK_RADIUS * 2.0
	ball.material = _glow(Palette.ORANGE)
	_sparks.mesh = ball
	_sparks.top_level = true
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sparks.visible = false
	add_child(_sparks)
	_dress()


## §8ял.2: the scorch marks fade (dark, then gone) whatever its state.
func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	_fade_scorches(delta)


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Shooter.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## The shooter's keys read as its own.
func tune(key: StringName) -> float:
	var own: StringName = KEYS.get(key, key)
	return super.tune(own)


func _max_hp() -> float:
	return tune(&"welder/hp")


## No bottle: its beam alone.
func _mode() -> int:
	return MODE_RIVETS


## True while its beam burns.
func is_beaming() -> bool:
	return state == State.BURST


## True while its red line warns of the beam.
func is_warning() -> bool:
	return state == State.AIM


## Seconds it still stands after a broken beam.
func stand_left() -> float:
	return _stand_left


## Where its beam (or its line) ends: `welder/reach` along its aim, or the
## first of the world's bodies on it (flat).
func beam_end() -> Vector3:
	var from := muzzle()
	var to := from + _aim_direction * tune(&"welder/reach")
	var hit := _world_hit(from, to)
	var at: Variant = hit.get("position")
	return Flat.of(at as Vector3) if at is Vector3 else Flat.of(to)


## True when `point` (flat) lies within welder/width of the beam's axis now.
func in_beam(point: Vector3) -> bool:
	var from := Flat.of(muzzle())
	var to := beam_end()
	var along := to - from
	var length := along.length()
	if length < 0.001:
		return false
	var t := clampf((Flat.of(point) - from).dot(along / length), 0.0, length)
	return Flat.of(point).distance_to(from + along / length * t) <= tune(&"welder/width")


func _tick(delta: float) -> void:
	if not has_live_target():
		if state != State.MOVE:
			_enter(State.MOVE)
		stop()
		return
	if _stand_left > 0.0:
		_stand_left -= delta
		stop()
		return
	_cover_in -= delta
	_step_out_in -= delta
	match state:
		State.MOVE:
			_ready_in = maxf(_ready_in - delta, 0.0)
			var may := _move(delta) and distance_to_target() <= tune(&"welder/reach")
			if _ready_in <= 0.0 and may and AttackTokens.take(target, AttackTokens.SHOT, self):
				_enter(State.AIM)
		State.AIM:
			stop()
			_turn(delta)
			_state_left -= delta
			_warn_clock += delta
			if _state_left <= 0.0:
				_enter(State.BURST)
			else:
				_draw_line()
		State.BURST:
			stop()
			_turn(delta)
			_burn(delta)
			_scorch(delta)
			_state_left -= delta
			if _state_left <= 0.0:
				_enter(State.RELOAD)
		State.RELOAD:
			_hide(delta)
			_state_left -= delta
			if _state_left <= 0.0:
				_enter(State.MOVE)
		_:
			_enter(State.MOVE)


func _enter(next: State) -> void:
	if state == State.BURST and next != State.BURST:
		_show_beam(false)
	if next == State.AIM:
		_warn_clock = 0.0
	if next == State.BURST:
		# Its beam, not the shooter's burst: the token stays its own.
		state = next
		beams += 1
		telegraph.clear()
		_state_left = tune(&"welder/beam_sec")
		_tick_clock = 0.0
		_show_beam(true)
		return
	super._enter(next)


## A blow of the hero's that reached it breaks the line or the beam (§8яв.3а):
## it stands welder/recover, then its cooldown.
func _on_hit_taken(hit: HitInfo) -> void:
	super._on_hit_taken(hit)
	if (state == State.AIM or state == State.BURST) and BREAKING.has(hit.kind):
		beams_broken += 1
		Events.sfx.emit(&"welder_cutout", global_position)  # Task 47.7, No. 62.
		_enter(State.RELOAD)
		_stand_left = tune(&"welder/recover")


## Its line: red on the floor from its torch to the beam's end - §8ял.2 thick
## (WARN_WIDTH) and pulsing (WARN_PULSE).
## Task 47.7: its own sounds of its states.
func _state_sounds() -> Dictionary[State, StringName]:
	return STATE_SOUNDS_OWN


func _draw_line() -> void:
	var pulse := 0.5 + 0.5 * cos(TAU * _warn_clock / WARN_PULSE)
	telegraph.show_line(Flat.of(muzzle()), beam_end(), WARN_WIDTH, lerpf(WARN_ALPHA.x, WARN_ALPHA.y, pulse))


## The warning line's width now (tests, QA).
func warn_width() -> float:
	return WARN_WIDTH


## One frame of the beam: its look, and every BEAM_TICK the hero in it hurt
## (§8ял.2: he sparks and sizzles).
func _burn(delta: float) -> void:
	_show_beam(true)
	_tick_clock += delta
	_sizzle_in -= delta
	while _tick_clock >= BEAM_TICK - 0.00001:
		_tick_clock -= BEAM_TICK
		var from := Flat.of(muzzle())
		var to := beam_end()
		var middle := (from + to) * 0.5
		var reach := from.distance_to(to) * 0.5 + tune(&"welder/width") + 1.0
		_hero_in_beam = false
		for found in player_hurtboxes_near(middle, reach):
			if in_beam(found.global_position):
				found.take_hit(HitInfo.make(tune(&"welder/damage") * BEAM_TICK, HitInfo.KIND_AREA, self, _aim_direction, 0.0, BEAM_TAG))
				_hero_in_beam = true
				_hit_sparks.global_position = _on_axis(found.global_position)
				if _sizzle_in <= 0.0:
					_sizzle_in = SIZZLE_EVERY
					Events.welder_burned.emit(found.global_position)
		_hit_sparks.emitting = _hero_in_beam


## True while its beam holds the hero (his sparks, his sizzle).
func is_burning_hero() -> bool:
	return is_beaming() and _hero_in_beam


## `point`'s foot on the beam's axis, at the beam's height.
func _on_axis(point: Vector3) -> Vector3:
	var from := _beam_from()
	var end := beam_end()
	var to := Vector3(end.x, from.y, end.z)
	var along := to - from
	var length := along.length()
	if length < 0.001:
		return from
	var t := clampf((point - from).dot(along / length), 0.0, length)
	return from + along / length * t


## §8ял.2: the floor under its end scorched - a mark every SCORCH_EVERY once
## the end moved SCORCH_STEP (the oldest of the pool reused), no harm.
func _scorch(delta: float) -> void:
	_scorch_in -= delta
	if _scorch_in > 0.0 or _scorches.is_empty():
		return
	var at := beam_end()
	if _scorch_at != Vector3.INF and _scorch_at.distance_to(at) < SCORCH_STEP:
		return
	_scorch_in = SCORCH_EVERY
	_scorch_at = at
	var mark := _scorches[_scorch_next]
	_scorch_left[_scorch_next] = tune(&"welder/scorch_sec")
	mark.global_position = Vector3(at.x, SCORCH_LIFT, at.z)
	mark.rotation = Vector3(0.0, randf() * TAU, 0.0)
	mark.visible = true
	_scorch_next = (_scorch_next + 1) % _scorches.size()


func _fade_scorches(delta: float) -> void:
	var whole := maxf(tune(&"welder/scorch_sec"), 0.01)
	for i in _scorches.size():
		if _scorch_left[i] <= 0.0:
			continue
		_scorch_left[i] -= delta
		var mark := _scorches[i]
		if _scorch_left[i] <= 0.0:
			mark.visible = false
			continue
		var age := 1.0 - _scorch_left[i] / whole
		var colour := SCORCH_HOT.lerp(SCORCH_DARK, clampf(age * 3.0, 0.0, 1.0))
		colour.a *= clampf((1.0 - age) * 2.0, 0.0, 1.0)
		(mark.material_override as StandardMaterial3D).albedo_color = colour


## The scorch marks seen now (tests, QA).
func scorches_seen() -> int:
	var count := 0
	for mark in _scorches:
		if mark.visible:
			count += 1
	return count


func _scorch_mark(index: int) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.name = "Scorch%d" % index
	var disc := CylinderMesh.new()
	disc.top_radius = SCORCH_SIZE * 0.5
	disc.bottom_radius = SCORCH_SIZE * 0.5
	disc.height = 0.004
	disc.radial_segments = 16
	mark.mesh = disc
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = SCORCH_HOT
	mark.material_override = paint
	mark.top_level = true
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mark.visible = false
	add_child(mark)
	return mark


func _spark_emitter(part_name: String, amount: int, lifetime: float) -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	sparks.name = part_name
	sparks.amount = amount
	sparks.lifetime = lifetime
	sparks.emitting = false
	sparks.local_coords = false
	sparks.top_level = true
	sparks.direction = Vector3.UP
	sparks.spread = 80.0
	sparks.initial_velocity_min = SPARK_SPEED * 0.4
	sparks.initial_velocity_max = SPARK_SPEED
	sparks.gravity = Vector3.DOWN * SPARK_GRAVITY
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.2
	var dot := BoxMesh.new()
	dot.size = Vector3.ONE * SPARK_SIZE
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = SPARK_COLOR
	dot.material = paint
	sparks.mesh = dot
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(sparks)
	return sparks


func _show_beam(on: bool) -> void:
	# Task 47.7 (No. 60): the arc's crackle while the beam stands.
	Events.sfx_loop.emit(&"welder_beam_loop", self, on)
	if _arc == null:
		return
	_arc.visible = on
	_core.visible = on
	_sparks.visible = on
	_torch_sparks.emitting = on
	_end_sparks.emitting = on
	if not on:
		_hit_sparks.emitting = false
		_hero_in_beam = false
		return
	var from := _beam_from()
	var end := beam_end()
	var to := Vector3(end.x, from.y, end.z)
	var length := maxf(from.distance_to(to), 0.05)
	var along := (to - from) / length
	# §8ял.2: the rods stretched along their own axis (scaled before they are
	# turned - Basis.scaled() stretched them up in the world: from the camera a
	# short slab, the author's «непонятно что стреляет»); the core flickers.
	var turned := Basis(Quaternion(Vector3.UP, along))
	_arc.global_transform = Transform3D(turned * Basis.from_scale(Vector3(1.0, length, 1.0)), (from + to) * 0.5)
	var thick := 1.0 + randf_range(-FLICKER, FLICKER)
	_core.global_transform = Transform3D(turned * Basis.from_scale(Vector3(thick, length, thick)), (from + to) * 0.5)
	_sparks.global_position = to
	_torch_sparks.global_position = from
	_end_sparks.global_position = to


func _beam_part(part_name: String, radius: float, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var rod := CylinderMesh.new()
	rod.top_radius = radius
	rod.bottom_radius = radius
	rod.height = 1.0
	rod.radial_segments = 8
	rod.material = _glow(color)
	# §8як.11: its beam seen through a column too.
	SeeThrough.show_through(rod.material, color)
	part.mesh = rod
	part.top_level = true
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	part.visible = false
	add_child(part)
	return part


static func _glow(color: Color) -> StandardMaterial3D:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	if color.a < 1.0:
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return glow


## Where the beam is drawn from: its torch's nozzle when its model has one, the
## muzzle otherwise (its harm is the muzzle's line either way).
func _beam_from() -> Vector3:
	var look := visual.get_node_or_null(^"Look") as WelderLook if visual != null else null
	if look != null:
		var tip := look.torch_tip()
		if tip.is_finite():
			return tip
	return muzzle()


## Without its model only: the mask before its face, the tanks on its back, the
## torch in its hand (the model has its own).
func _dress() -> void:
	if visual == null:
		return
	var look := visual.get_node_or_null(^"Look") as CharacterVisual
	if look != null and look.has_model():
		return
	# The model faces -Z (Enemy.face).
	visual.add_child(_box("Mask", Vector3(0.34, 0.3, 0.06), Vector3(0.0, 1.62, -0.2), MASK))
	visual.add_child(_box("MaskSlit", Vector3(0.22, 0.03, 0.02), Vector3(0.0, 1.66, -0.24), Palette.DANGER))
	for x: float in [-0.13, 0.13]:
		var tank := MeshInstance3D.new()
		tank.name = "Tank"
		var can := CylinderMesh.new()
		can.top_radius = 0.1
		can.bottom_radius = 0.1
		can.height = 0.6
		var material := StandardMaterial3D.new()
		material.albedo_color = TANK
		can.material = material
		tank.mesh = can
		tank.position = Vector3(x, 1.3, 0.24)
		visual.add_child(tank)
	visual.add_child(_box("Torch", Vector3(0.06, 0.06, 0.34), Vector3(0.28, 1.15, -0.32), TORCH))


static func _box(part_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box.material = material
	part.mesh = box
	part.position = at
	return part
