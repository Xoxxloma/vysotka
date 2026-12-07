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
## `welder/width` 0.6 m of its axis takes `welder/damage` 20 a second (ticks of
## BEAM_TICK). It runs through enemies and hurts none of them. A blow of the
## hero's that reaches it - fists, the strong strike, a throw, a drum's shot -
## breaks the line or the beam: it stands `welder/recover` 1 s. The first beam
## `welder/first` 2 s after it comes, then `welder/cooldown` 3 s between them.
## Health `welder/hp` - the shooter's 40 (tier 2 scales it). The beam's look:
## an amber arc (orange, not the allies' gold) with a red core of the harm,
## amber sparks at its end. Task 28, §5: its look its own model (WelderLook:
## the mask, the torch at TorchTip burning white-blue, the tanks light steel with
## red caps; its body a capsule of radius 0.35), the beam drawn from the
## torch's nozzle; without the model (the capsules asked for, a clone without
## LFS) the old primitives - a mask, two tanks, a torch - on the capsule.
class_name Welder
extends Shooter

const ROLE := &"welder"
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
	&"welder/damage": 20.0,
	&"welder/recover": 1.0,
	&"welder/cooldown": 3.0,
}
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
## The arc and its core (radii), the sparks at its end.
const ARC_RADIUS := 0.09
const CORE_RADIUS := 0.03
const SPARK_RADIUS := 0.16
const ARC_COLOR := Color(Palette.ORANGE, 0.55)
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


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	_arc = _beam_part("Arc", ARC_RADIUS, ARC_COLOR)
	_core = _beam_part("Core", CORE_RADIUS, Palette.DANGER)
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
	return flat(at as Vector3) if at is Vector3 else flat(to)


## True when `point` (flat) lies within welder/width of the beam's axis now.
func in_beam(point: Vector3) -> bool:
	var from := flat(muzzle())
	var to := beam_end()
	var along := to - from
	var length := along.length()
	if length < 0.001:
		return false
	var t := clampf((flat(point) - from).dot(along / length), 0.0, length)
	return flat(point).distance_to(from + along / length * t) <= tune(&"welder/width")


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
			if _state_left <= 0.0:
				_enter(State.BURST)
			else:
				_draw_line()
		State.BURST:
			stop()
			_turn(delta)
			_burn(delta)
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
		_enter(State.RELOAD)
		_stand_left = tune(&"welder/recover")


## Its line: red on the floor from its torch to the beam's end.
func _draw_line() -> void:
	telegraph.show_line(flat(muzzle()), beam_end(), LINE_WIDTH, Telegraph.ALPHA_ZONE)


## One frame of the beam: its look, and every BEAM_TICK the hero in it hurt.
func _burn(delta: float) -> void:
	_show_beam(true)
	_tick_clock += delta
	while _tick_clock >= BEAM_TICK - 0.00001:
		_tick_clock -= BEAM_TICK
		var from := flat(muzzle())
		var to := beam_end()
		var middle := (from + to) * 0.5
		var reach := from.distance_to(to) * 0.5 + tune(&"welder/width") + 1.0
		for found in player_hurtboxes_near(middle, reach):
			if in_beam(found.global_position):
				found.take_hit(HitInfo.make(tune(&"welder/damage") * BEAM_TICK, HitInfo.KIND_AREA, self, _aim_direction, 0.0, BEAM_TAG))


func _show_beam(on: bool) -> void:
	if _arc == null:
		return
	_arc.visible = on
	_core.visible = on
	_sparks.visible = on
	if not on:
		return
	var from := _beam_from()
	var end := beam_end()
	var to := Vector3(end.x, from.y, end.z)
	var length := maxf(from.distance_to(to), 0.05)
	var along := (to - from) / length
	var basis := Basis(Quaternion(Vector3.UP, along)).scaled(Vector3(1.0, length, 1.0))
	for part: MeshInstance3D in [_arc, _core]:
		part.global_transform = Transform3D(basis, (from + to) * 0.5)
	_sparks.global_position = to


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
