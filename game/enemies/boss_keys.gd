## The bunch of keys the Triple-Faced's concierge throws like a boomerang (rules
## §7а.4): out along her aim up to `reach` (or to a wall) and back to her hand;
## `damage` on the hero once on the way out and once on the way back (dodge it
## twice). The model of boss_keys, spinning.
##
## Task 47 (§7: each enemy's blow its red telegraph; the lead on the author's
## fight - 39 % of her damage the keys' way back, unseen, 2 s with no mark while
## her next windup ran): in flight a live thin red line from them to where they
## go - the turn out, her hand back (where she stands now) - thinner and paler
## than her windup's strip, read as «летит»; gone with them. Seen from above:
## bigger than in her hand, a short red trail (danger's red, the enemy's).
class_name BossKeysThrow
extends Node3D

const GROUP := &"boss_keys_thrown"
const TAG := &"keys"
const HEIGHT := 1.2
const HIT_RADIUS := 0.6
const SPIN := 14.0
## Task 47: the flight's line - her windup's strip is 0.9 m at Telegraph.ALPHA_ZONE
## (an outline and fill); this a solid thin line (Telegraph.LINE_MAX_WIDTH), paler.
const LINE_WIDTH := 0.2
const LINE_ALPHA := 0.38
## The keys in flight this many times their size in her hand (0.45 m: specks from above).
const FLIGHT_SIZE := 1.8
## Their trail: soft red puffs left behind, gone in this many seconds.
const TRAIL_SEC := 0.18
const TRAIL_COLOR := Color(Palette.DANGER, 0.75)

var source: Node3D
var aim: Vector3 = Vector3.FORWARD
var reach: float = 9.0
var speed: float = 14.0
var damage: float = 10.0

var _out: bool = true
var _travelled: float = 0.0
var _hit_out: bool = false
var _hit_back: bool = false
var _spinner: Node3D
## Task 47: where the flight's line ends now (flat; the turn out, her hand back) -
## Vector3.INF before the first step.
var line_end: Vector3 = Vector3.INF
var _line: Telegraph
var _start: Vector3
## Where they turn: `reach` along the aim or the first wall (found at the first step).
var _turn: Vector3 = Vector3.INF
## One look for every throw's trail (engineering §7: no material made in a fight).
static var _trail_look: StandardMaterial3D


## Call before add_child(): from `from` along `p_aim`.
func setup(p_source: Node3D, from: Vector3, p_aim: Vector3, p_reach: float, p_speed: float, p_damage: float) -> BossKeysThrow:
	source = p_source
	aim = Vector3(p_aim.x, 0.0, p_aim.z).normalized() if p_aim.length() > 0.01 else Vector3.FORWARD
	reach = p_reach
	speed = p_speed
	damage = p_damage
	position = Vector3(from.x, HEIGHT, from.z)
	_start = position
	return self


func _ready() -> void:
	name = "BossKeysThrow"
	add_to_group(GROUP)
	top_level = true
	global_position = position
	_spinner = Node3D.new()
	_spinner.name = "Spinner"
	add_child(_spinner)
	var model := BossLook.held_model(&"keys", FLIGHT_SIZE)
	if model != null:
		model.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		_spinner.add_child(model)
	else:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.1
		ring.outer_radius = 0.14
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.55, 0.56, 0.58)
		steel.metallic = 0.6
		ring.material = steel
		var mesh := MeshInstance3D.new()
		mesh.mesh = ring
		mesh.scale = Vector3.ONE * FLIGHT_SIZE
		_spinner.add_child(mesh)
	# Task 47: the line on the floor, cut to her room as her own telegraph is; their trail.
	_line = Telegraph.new()
	_line.name = "FlightLine"
	var hers: Variant = source.get(&"telegraph") if is_instance_valid(source) else null
	if hers is Telegraph:
		_line.clip_rect = (hers as Telegraph).clip_rect
	add_child(_line)
	add_child(_trail())
	# Drawn as they leave her hand: her windup's strip went this step (thrown in her tick).
	_draw_line()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_spinner.rotation.y += SPIN * delta
	if _out:
		var step := aim * speed * delta
		if _blocked(global_position, global_position + step):
			_out = false
		else:
			global_position += step
			_travelled += step.length()
			if _travelled >= reach:
				_out = false
	else:
		var home := global_position
		if is_instance_valid(source):
			home = Vector3(source.global_position.x, HEIGHT, source.global_position.z)
		var to := home - global_position
		if to.length() <= HIT_RADIUS or not is_instance_valid(source):
			if is_instance_valid(source) and source.has_method(&"_keys_back"):
				source.call(&"_keys_back")
			queue_free()
			return
		global_position += to.normalized() * minf(speed * delta, to.length())
	_draw_line()
	_strike()


## Task 47: the line from the keys to where they go - the turn out, her hand back.
func _draw_line() -> void:
	if _turn == Vector3.INF:
		var far := _start + aim * reach
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_start, far, Layers.WORLD))
		_turn = hit["position"] if not hit.is_empty() else far
	var to := _turn
	if not _out and is_instance_valid(source):
		to = source.global_position
	line_end = Vector3(to.x, 0.0, to.z)
	_line.show_line(Vector3(global_position.x, 0.0, global_position.z), line_end, LINE_WIDTH, LINE_ALPHA)


## Task 47: soft red puffs left where the keys were, the drum's smoke puffs (ChamberFx).
## Their material's kind the boil's steam's: WaterPuddle.warm draws it once a game
## (a window, the first throw: cold 267 ms a frame, warmed no long frame) - keep them one.
func _trail() -> CPUParticles3D:
	if _trail_look == null:
		_trail_look = ChamberFx._soft_smoke()
	var trail := CPUParticles3D.new()
	trail.name = "Trail"
	trail.local_coords = false
	trail.amount = 14
	trail.lifetime = TRAIL_SEC
	trail.mesh = ChamberFx._soft_puff(0.55)
	trail.material_override = _trail_look
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 0.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.3))
	trail.scale_amount_curve = shrink
	var fade := Gradient.new()
	fade.set_color(0, TRAIL_COLOR)
	fade.set_color(1, Color(TRAIL_COLOR, 0.0))
	trail.color_ramp = fade
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.emitting = true
	return trail


## The flight's line (task 47; tests).
func line() -> Telegraph:
	return _line


## The hero within HIT_RADIUS: hit once a way.
func _strike() -> void:
	if (_out and _hit_out) or (not _out and _hit_back):
		return
	var shape := SphereShape3D.new()
	shape.radius = HIT_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox == null:
			continue
		var flying := aim if _out else -aim
		hurtbox.take_hit(HitInfo.make(damage, HitInfo.KIND_MELEE, source if is_instance_valid(source) else self, flying, 0.0, TAG))
		Events.sfx.emit(&"keys_hit", hurtbox.global_position)  # Task 47.7, No. 107.
		if _out:
			_hit_out = true
		else:
			_hit_back = true
		return


func _blocked(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
