## The healer (rules, section 7, D-039): never attacks; heals the others with a
## visible beam and keeps out of reach behind them.
##
## The beam: on the most wounded ally within `support/beam_range` and not behind
## a wall, a brute first; it heals `support/beam_heal` a second for as long as it
## holds, and goes to the next wounded one when its target is whole, out of reach,
## behind a wall, in the hero's hands or dead. Never on itself or the one held.
## Any hit on the healer breaks the beam and stuns it `support/interrupt_stun`;
## a new beam comes no sooner than `support/beam_cooldown` after the hit. Held,
## thrown or stunned, it heals nobody.
##
## Where it stands: `support/keep_min`..`support/keep_max` from the hero, behind
## its own: the brute between it and the hero if there is one, else a creep.
## When nobody but supports is left alive in the room it stops backing away and
## stands. Enraged by a glitch, it walks at the target instead of keeping away.
class_name Support
extends Enemy

## A beam took hold of `target`.
signal beam_started(target: Enemy)
## The beam on `target` went: `broken` when a hit broke it.
signal beam_ended(target: Enemy, broken: bool)

const TUNING: Dictionary[StringName, float] = {
	&"support/hp": 35.0,
	&"support/speed": 4.9,
	&"support/keep_min": 6.0,
	&"support/keep_max": 9.0,
	&"support/beam_heal": 10.0,
	&"support/beam_range": 8.0,
	&"support/beam_cooldown": 1.5,
	&"support/interrupt_stun": 0.5,
}
## How far behind its shield (the ally between it and the hero) it stands.
const BEHIND := 2.0
## Closer than this to where it wants to be, it stands.
const ARRIVED := 0.6
## Its spot stays this far inside the room.
const ROOM_MARGIN := 1.0
## Enraged, it comes this close and stops.
const CLOSE_UP := 1.5
## Its healing: a dull green, no signal colour (red is the danger, not the help).
const COLOR_HEAL := Color(Palette.HEAL, 0.9)
const BEAM_HEIGHT := 1.0
const BEAM_WIDTH := 0.09
const BRUTE := &"brute"
const CREEP := &"creep"

## The ally the beam is on; null when there is no beam.
var beam_target: Enemy
## Health the beam gave, all in all (the run log reads it).
var healed_total: float = 0.0

var _cooldown_left: float = 0.0
var _beam: MeshInstance3D
var _beam_mesh: ImmediateMesh


func _init() -> void:
	role = &"support"


func _ready() -> void:
	super._ready()
	if health == null:
		return
	health.damaged.connect(_on_hit)
	_build_beam()


func _physics_process(delta: float) -> void:
	# The wait for a new beam runs from the hit, through the stun.
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	super._physics_process(delta)
	_forget_freed_target()
	# Held, thrown, stunned or dead it heals nobody: _tick() does not run then.
	if beam_target != null and not _can_act():
		_drop_beam(false)


func _process(_delta: float) -> void:
	_draw_beam()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"support/hp")


## Seconds before a new beam may start; 0 when it may.
func beam_cooldown_left() -> float:
	return _cooldown_left


## True while a beam heals somebody.
func is_beaming() -> bool:
	return beam_target != null


## True while an enemy that is not a support is alive in the room (one under its
## spawn mark too): supports left to themselves do not run from the player.
func has_company() -> bool:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if other.role == role:
			continue
		if other.health != null and not other.health.is_dead() and not other.is_queued_for_deletion():
			return true
	return false


## True when the beam may be on `other`: a live ally past its spawn mark, wounded,
## not in the hero's hands, within reach and not behind a wall.
func can_beam(other: Enemy) -> bool:
	if other == null or other == self or not is_instance_valid(other) or other.is_queued_for_deletion():
		return false
	if not other._takes_space() or other.is_held() or other.is_thrown():
		return false
	if other.health.hp >= other.health.max_hp:
		return false
	if flat_distance(other.global_position, global_position) > tune(&"support/beam_range"):
		return false
	return has_clear_line(other.global_position)


## Whom the beam should be on: the most wounded brute it may reach, else the most
## wounded of the others (by the share of health lost; the nearer one when equal).
func best_target() -> Enemy:
	var best: Enemy = null
	var best_key := Vector3(-1.0, -1.0, 0.0)
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node is not Enemy or not can_beam(node):
			continue
		var other: Enemy = node
		var key := Vector3(
			1.0 if other.role == BRUTE else 0.0,
			1.0 - other.health.hp / other.health.max_hp,
			-flat_distance(other.global_position, global_position)
		)
		if best == null or _before(key, best_key):
			best = other
			best_key = key
	return best


## Where it wants to stand: behind its shield as the hero sees it, 6-9 m from
## the hero, inside the room.
func cover_point() -> Vector3:
	var hero := flat(target.global_position)
	var spot := flat(global_position)
	var shield := shield_of()
	if shield != null:
		var away := flat(shield.global_position) - hero
		if away.length() < 0.1:
			away = flat(global_position) - hero
		spot = flat(shield.global_position) + away.normalized() * BEHIND
	var offset := spot - hero
	if offset.length() < 0.01:
		offset = -direction_to_target()
	# Standing within ARRIVED of its spot, it stays inside the band.
	var near := tune(&"support/keep_min") + ARRIVED
	var far := maxf(tune(&"support/keep_max") - ARRIVED, near)
	spot = hero + offset.normalized() * clampf(offset.length(), near, far)
	if room_nav != null:
		var room := room_nav.bounds().grow(-ROOM_MARGIN)
		if room.has_area():
			spot.x = clampf(spot.x, room.position.x, room.end.x)
			spot.z = clampf(spot.z, room.position.y, room.end.y)
	return spot


## The ally it hides behind: the brute nearest to it, else the nearest creep
## (never a shooter or another healer); null when there is none on its feet.
func shield_of() -> Enemy:
	var nearest_brute: Enemy = null
	var nearest_other: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if (other.role != BRUTE and other.role != CREEP) or not other._takes_space() or other.is_held() or other.is_thrown():
			continue
		var distance := flat_distance(other.global_position, global_position)
		if other.role == BRUTE:
			if nearest_brute == null or distance < flat_distance(nearest_brute.global_position, global_position):
				nearest_brute = other
		elif nearest_other == null or distance < flat_distance(nearest_other.global_position, global_position):
			nearest_other = other
	return nearest_brute if nearest_brute != null else nearest_other


func _tick(delta: float) -> void:
	_beam_on(delta)
	if not has_live_target():
		stop()
		return
	var speed := tune(&"support/speed") * pace()
	if is_enraged():
		if distance_to_target() > CLOSE_UP:
			walk_to(target.global_position, speed, delta)
			_face_the_way()
		else:
			stop()
		return
	if not has_company():
		stop()
		face(direction_to_target())
		return
	var spot := cover_point()
	if flat_distance(spot, global_position) > ARRIVED:
		walk_to(spot, speed, delta)
		_face_the_way()
	else:
		stop()
		face(flat(beam_target.global_position) - flat(global_position) if beam_target != null else direction_to_target())


## One tick of the beam: keep it, move it, start it, heal with it.
func _beam_on(delta: float) -> void:
	_forget_freed_target()
	if beam_target != null and not can_beam(beam_target):
		_drop_beam(false)
	var best := best_target() if beam_target == null or beam_target.role != BRUTE else null
	# A brute in reach takes the beam from anybody else.
	if beam_target != null and best != null and best.role == BRUTE and best != beam_target:
		_drop_beam(false)
	if beam_target == null and best != null and _cooldown_left <= 0.0:
		beam_target = best
		beam_started.emit(best)
	if beam_target == null:
		return
	var before := beam_target.health.hp
	beam_target.health.heal(tune(&"support/beam_heal") * delta)
	healed_total += beam_target.health.hp - before


## Any hit on the healer breaks its beam and stuns it.
func _on_hit(_hit: HitInfo) -> void:
	if health.is_dead():
		_drop_beam(false)
		return
	_drop_beam(true)
	_cooldown_left = tune(&"support/beam_cooldown")
	stun(tune(&"support/interrupt_stun"))


## A target freed since the last tick (it died) cannot even be passed on.
func _forget_freed_target() -> void:
	if beam_target != null and not is_instance_valid(beam_target):
		beam_target = null
		beam_ended.emit(null, false)


func _drop_beam(broken: bool) -> void:
	if beam_target == null:
		return
	var was := beam_target
	beam_target = null
	beam_ended.emit(was, broken)


func _can_act() -> bool:
	return _takes_space() and not is_held() and not is_thrown() and not is_stunned()


func _face_the_way() -> void:
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)


static func _before(a: Vector3, b: Vector3) -> bool:
	if a.x != b.x:
		return a.x > b.x
	if not is_equal_approx(a.y, b.y):
		return a.y > b.y
	return a.z > b.z


func _build_beam() -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = COLOR_HEAL
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mesh = ImmediateMesh.new()
	_beam = MeshInstance3D.new()
	_beam.name = "HealBeam"
	_beam.mesh = _beam_mesh
	_beam.material_override = glow
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.top_level = true
	_beam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_beam.visible = false
	add_child(_beam)


## Where its beam comes from: the nozzle of the sprayer in its hand (its model,
## HealerLook), else its chest (the capsule).
func beam_from() -> Vector3:
	var look := SkinShell.look_of(self) as HealerLook
	if look != null:
		var at := look.nozzle()
		if at.is_finite():
			return at
	return global_position + Vector3(0.0, BEAM_HEIGHT, 0.0)


## A flat ribbon from the healer's nozzle to its target at chest height, facing up.
func _draw_beam() -> void:
	if _beam == null:
		return
	var on := beam_target != null and is_instance_valid(beam_target)
	_beam.visible = on
	if not on:
		return
	var from := beam_from()
	var to := beam_target.global_position + Vector3(0.0, BEAM_HEIGHT, 0.0)
	var along := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if along.length_squared() < 0.0001:
		_beam.visible = false
		return
	var side := along.normalized().cross(Vector3.UP) * BEAM_WIDTH * 0.5
	_beam_mesh.clear_surfaces()
	_beam_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in [from - side, from + side, to - side, to + side]:
		_beam_mesh.surface_add_vertex(point)
	_beam_mesh.surface_end()
	_beam.global_transform = Transform3D.IDENTITY
