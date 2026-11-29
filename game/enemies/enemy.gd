## Base of every enemy: body layers, Health + Hurtbox children, spawn mark,
## target and route following, separation, knockback, hit flash and the global Events.
##
## Wave spawner contract:
##     enemy.setup(player, arena.nav)   # before add_child
##     parent.add_child(enemy)
##     enemy.spawn_in(seconds)          # optional: floor mark, inactive and invulnerable
##
## Subclasses set `role` in _init(), steer by setting `move_velocity` in _tick()
## (walk_to() / stop()), list their Tuning keys in _tuning(), react to hits in
## _on_hit_taken() and change what death does in _die(). A subclass that
## overrides _ready() or _physics_process() must call super.
class_name Enemy
extends CharacterBody3D

const GROUP := &"enemies"
const FLASH_SEC := 0.08
## Height of sight rays and attack queries: the middle of a standing actor.
const EYE_HEIGHT := 1.0
## How often the route is looked for again when the goal is near. A search on a
## whole floor costs milliseconds and grows with the length of the route, so far
## from the goal it is repeated less often: REPATH_SEC_PER_METRE for every metre
## of straight distance, never above REPATH_SEC_MAX.
const REPATH_SEC := 0.3
const REPATH_SEC_PER_METRE := 0.03
const REPATH_SEC_MAX := 2.0
## The route is looked at again early when the goal moved further than this.
const REPATH_DISTANCE := 1.0
## All enemies together search this many metres of route (straight, from the
## enemy to its goal) in one physics tick; the first search of a tick is always
## allowed. Whoever did not get a turn keeps its old route and asks again next
## tick, so a wave that appears at once gets its routes over several ticks.
const SEARCH_METRES_PER_TICK := 40.0
## An enemy that stands in the way of a route (one that waits or winds up)
## is walked round, not pushed against: the route grid knows
## walls only. Others are looked for this far ahead of the two bodies touching...
const STEER_AHEAD := 1.2
## ...and passed with this much room to spare.
const STEER_GAP := 0.15
## How much of the step leads away from a body that is being walked round at arm's length.
const STEER_OFF := 0.2
## Less than this share of a full step made in a tick: no headway.
const STEER_HEADWAY := 0.25
## Nobody further ahead than this can be in the way, whatever the two radii are.
const STEER_REACH := 4.0
## Both sides tried this many times and still no way round (somebody stands in
## a gap the body only just fits): the enemy squeezes through. Until it is clear of
## other enemies its body neither stops at them nor shoves them. Never through
## walls or the player.
const STEER_TRIES := 2
## Slower than this, another enemy counts as standing. Faster ones move out of
## the way themselves and are left to separation.
const STEER_SLOW_SPEED := 1.0
## No headway for this long on the side chosen (a wall is there): try the other.
## Every next try on the same errand lasts twice as long, so a tight spot is not
## left half way round.
const STEER_FLIP_SEC := 0.5
const WAYPOINT_RADIUS := 0.15
const MAX_ATTACK_TARGETS := 8
## Directions a blast is traced in to find where walls cut it (blast_outline()).
const BLAST_SEGMENTS := 96
## A traced blast ends this far before the wall, so its drawing stays on the floor.
const BLAST_WALL_GAP := 0.03
const SPAWN_MARK_COLOR := Color(0.6, 0.95, 1.0, 0.6)
const SPAWN_START_SCALE := 0.05
const SPAWN_MARK_MARGIN := 0.25
## Clearance added to the body radius when a wider route grid is requested.
const NAV_MARGIN := 0.05
## Keys every enemy uses. The only place their defaults live.
const BASE_TUNING: Dictionary[StringName, float] = {
	&"enemy/knockback_friction": 30.0,
	&"enemy/separation_radius": 1.3,
	&"enemy/separation_speed": 3.0,
}

## Mesh that flashes white when the enemy takes damage. Optional.
@export var flash_mesh: GeometryInstance3D
## Node that turns towards `facing` and rises from the floor on spawn. Optional.
@export var visual: Node3D
## Radius of the body capsule: sizes the spawn mark and picks the route grid.
@export var body_radius: float = 0.4
## Shown on the death screen as the killer's name.
@export var display_name: String = ""

## What kind of enemy this is: &"creep", &"brute" (later &"support"). Loot and the
## run log read it. Set by the subclass in _init().
var role: StringName = &""

## Velocity the AI wants this tick (XZ only). Separation and knockback are added on top.
var move_velocity: Vector3 = Vector3.ZERO
## Multiplier of every incoming knockback.
var knockback_scale: float = 1.0
## False while the enemy must stay exactly where it is (attack states).
var separation_enabled: bool = true
var target: Node3D
## Route grid for this body's radius.
var nav: RoomNav
## The room's grid as it was passed to setup(): the bounds its telegraphs are cut to.
var room_nav: RoomNav
## Flat unit vector the enemy looks along.
var facing: Vector3 = Vector3.FORWARD
var health: Health
var hurtbox: Hurtbox

var _knockback: Vector3 = Vector3.ZERO
var _flash_left: float = 0.0
var _flash_material: StandardMaterial3D
var _normal_material: Material
var _spawn_left: float = 0.0
var _spawn_total: float = 0.0
var _spawn_mark: MeshInstance3D
var _path: PackedVector3Array = PackedVector3Array()
var _path_index: int = 0
var _path_goal: Vector3 = Vector3.INF
var _repath_left: float = 0.0

## Which side a standing enemy is being passed on: -1 left, 1 right, 0 nobody is in the way.
var _steer_side: float = 0.0
var _steer_blocked: float = 0.0
var _steer_patience: float = STEER_FLIP_SEC
## Where the body was a tick ago: a body pressed into a wall keeps its velocity
## and goes nowhere, so headway is measured by place.
var _steer_was_at: Vector3 = Vector3.INF
var _steer_flips: int = 0
## True while the body passes through other enemies (see STEER_TRIES).
var _squeezing: bool = false

static var _search_tick: int = -1
static var _search_metres: float = 0.0

func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = Layers.ENEMY_BODY
	collision_mask = Layers.WORLD | Layers.PLAYER_BODY | Layers.ENEMY_BODY
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	for key: StringName in BASE_TUNING:
		tune(key)
	for key: StringName in _tuning():
		tune(key)

	var health_node := get_node_or_null(^"Health")
	var hurtbox_node := get_node_or_null(^"Hurtbox")
	if health_node is not Health or hurtbox_node is not Hurtbox:
		push_error("Enemy %s needs child nodes Health (Health) and Hurtbox (Hurtbox)" % get_path())
		set_physics_process(false)
		return
	health = health_node
	hurtbox = hurtbox_node
	hurtbox.health = health
	hurtbox.collision_layer = Layers.ENEMY_HURTBOX
	hurtbox.collision_mask = 0
	var hp := _max_hp()
	if hp > 0.0:
		health.max_hp = hp
		health.reset()
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	if flash_mesh != null:
		_normal_material = flash_mesh.material_override


func _physics_process(delta: float) -> void:
	if _spawn_left > 0.0:
		_spawn_left -= delta
		if _spawn_left <= 0.0:
			_finish_spawn()
		else:
			_show_spawn_progress()
		return
	_tick(delta)
	var total := move_velocity + _knockback
	if separation_enabled:
		total += _separation()
	velocity = Vector3(total.x, 0.0, total.z)
	move_and_slide()
	_knockback = _knockback.move_toward(Vector3.ZERO, tune(&"enemy/knockback_friction") * delta)
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_end_flash()


# --- spawner contract --------------------------------------------------------

## Who to fight and how to get there. Call before add_child().
## `p_nav` null: walk in straight lines. No live target: stand still.
func setup(p_target: Node3D, p_nav: RoomNav) -> void:
	target = p_target
	room_nav = p_nav
	nav = p_nav
	if p_nav != null and body_radius + NAV_MARGIN > p_nav.agent_radius:
		nav = p_nav.with_radius(body_radius + NAV_MARGIN)


## Call right after add_child(): a mark on the floor, no actions and no damage
## taken for `duration` seconds. Never called: the enemy is active at once.
func spawn_in(duration: float) -> void:
	if health == null or duration <= 0.0:
		return
	_spawn_total = duration
	_spawn_left = duration
	health.invulnerable = true
	var disc := CylinderMesh.new()
	disc.top_radius = body_radius + SPAWN_MARK_MARGIN
	disc.bottom_radius = body_radius + SPAWN_MARK_MARGIN
	disc.height = 0.02
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = SPAWN_MARK_COLOR
	disc.material = material
	_spawn_mark = MeshInstance3D.new()
	_spawn_mark.name = "SpawnMark"
	_spawn_mark.mesh = disc
	_spawn_mark.position = Vector3(0.0, 0.03, 0.0)
	_spawn_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spawn_mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_spawn_mark)
	_show_spawn_progress()


## Alive and acting: past its spawn mark.
func is_active() -> bool:
	return _takes_space()


# --- shared behaviour --------------------------------------------------------

## Adds a push in m/s (flattened to XZ, scaled by the enemy's knockback scale)
## that fades with `enemy/knockback_friction`.
func apply_knockback(impulse: Vector3) -> void:
	_knockback += Vector3(impulse.x, 0.0, impulse.z) * _knockback_scale()


func knockback_velocity() -> Vector3:
	return _knockback


func clear_knockback() -> void:
	_knockback = Vector3.ZERO


## Reads one of this enemy's Tuning keys. An unknown key is a script error.
func tune(key: StringName) -> float:
	var own := _tuning()
	if own.has(key):
		return Tuning.f(key, own[key])
	return Tuning.f(key, BASE_TUNING[key])


## True while the target exists and is not dead.
func has_live_target() -> bool:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return false
	var node := target.get_node_or_null(^"Health")
	if node is Health:
		var target_health: Health = node
		return not target_health.is_dead()
	return true


func distance_to_target() -> float:
	return flat_distance(global_position, target.global_position)


## Flat unit vector towards the target; `facing` when they share a position.
func direction_to_target() -> Vector3:
	var offset := flat(target.global_position) - flat(global_position)
	if offset.length_squared() < 0.0001:
		return facing
	return offset.normalized()


## Walks towards `goal` at `speed` along the room's route (a straight line
## without nav). The route is looked for again from time to time (see
## REPATH_SEC) and when the goal moved; a goal that moved but can still be
## walked to from the last turn of the route only changes the route's end.
func walk_to(goal: Vector3, speed: float, delta: float) -> void:
	var here := flat(global_position)
	var flat_goal := flat(goal)
	_repath_left -= delta
	var due := _repath_left <= 0.0
	var goal_moved := _path_goal.distance_to(flat_goal) > REPATH_DISTANCE
	if nav == null:
		if due or goal_moved:
			_set_route(PackedVector3Array([flat_goal]), here, flat_goal)
	elif goal_moved and not due and _lead_route_to(here, flat_goal):
		pass
	elif (due or goal_moved) and _take_search(here.distance_to(flat_goal)):
		_set_route(nav.find_path(here, flat_goal), here, flat_goal)
	var reach := maxf(WAYPOINT_RADIUS, speed * delta)
	while _path_index < _path.size() and here.distance_to(flat(_path[_path_index])) <= reach:
		_path_index += 1
	if _path_index >= _path.size():
		move_velocity = Vector3.ZERO
		return
	var along := (flat(_path[_path_index]) - here).normalized()
	move_velocity = _steered(along, speed, delta) * speed


func stop() -> void:
	move_velocity = Vector3.ZERO


## `along` (flat, unit: where the route leads), turned aside while an enemy
## that stands still is in the way: the body heads for a point beside it and
## goes back to the route once it is past.
func _steered(along: Vector3, speed: float, delta: float) -> Vector3:
	var here := flat(global_position)
	var moved := here.distance_to(_steer_was_at)
	_steer_was_at = here
	var right := Vector3(-along.z, 0.0, along.x)
	var blocker_to := Vector3.ZERO
	var blocker_room := 0.0
	var blocker_ahead := INF
	var inside_somebody := false
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		var to := other.global_position - global_position
		to.y = 0.0
		if _squeezing:
			if to.length() < body_radius + other.body_radius + STEER_GAP and other._takes_space():
				inside_somebody = true
			continue
		var ahead := to.dot(along)
		# Most of the floor is far away or behind: dropped before anything else is asked.
		if ahead <= 0.0 or ahead >= blocker_ahead or ahead > STEER_REACH:
			continue
		var room := body_radius + other.body_radius + STEER_GAP
		if ahead > room + STEER_AHEAD or absf(to.dot(right)) >= room:
			continue
		if not other._takes_space():
			continue
		if flat(other.velocity).length() > STEER_SLOW_SPEED:
			continue
		blocker_to = to
		blocker_room = room
		blocker_ahead = ahead
	if _squeezing:
		if not inside_somebody:
			_squeezing = false
			collision_layer |= Layers.ENEMY_BODY
			collision_mask |= Layers.ENEMY_BODY
			_repath_left = 0.0
		return along
	if blocker_ahead == INF:
		if _steer_side != 0.0:
			# Off the route by a body or two: look at it again.
			_steer_side = 0.0
			_repath_left = 0.0
		_steer_blocked = 0.0
		_steer_patience = STEER_FLIP_SEC
		_steer_flips = 0
		return along
	if _steer_side == 0.0:
		var aside := blocker_to.dot(right)
		if absf(aside) > 0.05:
			_steer_side = -signf(aside)
		else:
			# Head-on: a side that is the same every time for this enemy.
			_steer_side = 1.0 if get_instance_id() % 2 == 0 else -1.0
	if _path_index < _path.size() and flat(_path[_path_index]).distance_to(here + blocker_to) < blocker_room:
		# The next turn of the route is where the other one stands: it cannot be
		# reached. The route is looked at again as often as near a goal, and
		# from the other side of that body it no longer has this turn.
		_repath_left = minf(_repath_left, REPATH_SEC)
	if moved < speed * delta * STEER_HEADWAY:
		_steer_blocked += delta
		if _steer_blocked >= _steer_patience:
			_steer_blocked = 0.0
			_steer_patience *= 2.0
			_steer_side = -_steer_side
			_steer_flips += 1
			if _steer_flips >= STEER_TRIES:
				_squeezing = true
				collision_layer &= ~Layers.ENEMY_BODY
				collision_mask &= ~Layers.ENEMY_BODY
				_steer_side = 0.0
				_steer_flips = 0
				_steer_patience = STEER_FLIP_SEC
				return along
	else:
		_steer_blocked = 0.0
	var distance := blocker_to.length()
	if distance < blocker_room and distance > 0.001:
		# Too close to aim beside it: round it, along its side and a little off it.
		var towards := blocker_to / distance
		var round := Vector3(-towards.z, 0.0, towards.x)
		if round.dot(right) * _steer_side < 0.0:
			round = -round
		return (round - towards * STEER_OFF).normalized()
	var beside := blocker_to + right * (_steer_side * blocker_room)
	if beside.length_squared() < 0.0001:
		return along
	return beside.normalized()


func _set_route(route: PackedVector3Array, here: Vector3, goal: Vector3) -> void:
	_path = route
	_path_index = 0
	_path_goal = goal
	_repath_left = clampf(here.distance_to(goal) * REPATH_SEC_PER_METRE, REPATH_SEC, REPATH_SEC_MAX)


## The goal moved to `goal`. True when no search is needed to follow it: there
## is a straight walk to it from the enemy itself (the route is now that walk),
## or from the last turn of the route in hand (only its end changes).
func _lead_route_to(here: Vector3, goal: Vector3) -> bool:
	var last := _path.size() - 1
	if last < 0 or _path_index > last:
		return false
	if nav.is_walkable_line(here, goal):
		_path = PackedVector3Array([goal])
		_path_index = 0
		_path_goal = goal
		return true
	if _path_index >= last or not nav.is_walkable_line(flat(_path[last - 1]), goal):
		return false
	_path[last] = goal
	_path_goal = goal
	return true


## Asks for a route search over `distance` metres in this physics tick (see
## SEARCH_METRES_PER_TICK). True: go ahead.
static func _take_search(distance: float) -> bool:
	var tick := Engine.get_physics_frames()
	if tick != _search_tick:
		_search_tick = tick
		_search_metres = 0.0
	elif _search_metres + distance > SEARCH_METRES_PER_TICK:
		return false
	_search_metres += distance
	return true


func face(direction: Vector3) -> void:
	var flat_direction := flat(direction)
	if flat_direction.length_squared() < 0.0001:
		return
	facing = flat_direction.normalized()
	if visual != null:
		visual.rotation.y = atan2(-facing.x, -facing.z)


## True when no `world` body is between this enemy and `point` at eye height.
func has_clear_line(point: Vector3) -> bool:
	return _world_hit(global_position, point).is_empty()


## Creates this enemy's floor telegraph as its child, cut to the room when the
## room's rectangle is known.
func make_telegraph() -> Telegraph:
	var decal := Telegraph.new()
	decal.name = "Telegraph"
	if room_nav != null and room_nav.has_method(&"bounds"):
		var room: Variant = room_nav.call(&"bounds")
		if room is Rect2:
			decal.clip_rect = room
	add_child(decal)
	return decal


## Player hurtboxes whose centre is within `radius` (flat) of `centre` and is not
## hidden from it by a `world` body: walls and obstacles stop every blow.
func player_hurtboxes_near(centre: Vector3, radius: float) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if radius <= 0.0:
		return out
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(centre.x, EYE_HEIGHT, centre.z))
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_ATTACK_TARGETS):
		var collider: Variant = result.get("collider")
		if collider is not Hurtbox:
			continue
		var found: Hurtbox = collider
		if out.has(found) or flat_distance(found.global_position, centre) > radius:
			continue
		if _world_hit(centre, found.global_position).is_empty():
			out.append(found)
	return out


## What a blast of `radius` at `centre` reaches: the circle, cut where a `world`
## body stands in the way. Points in order around the centre; the shape is seen
## from the centre, not convex. The same rays decide who is hit
## (player_hurtboxes_near()), so drawing this outline shows the real damage zone.
func blast_outline(centre: Vector3, radius: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := flat(centre)
	for i in BLAST_SEGMENTS:
		var angle := TAU * float(i) / BLAST_SEGMENTS
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var reach := radius
		var hit := _world_hit(from, from + direction * radius)
		var hit_point: Variant = hit.get("position")
		if hit_point is Vector3:
			var wall: Vector3 = hit_point
			reach = maxf(flat_distance(wall, from) - BLAST_WALL_GAP, 0.0)
		out.append(from + direction * reach)
	return out


## The first `world` body on the straight line between two points at eye height;
## empty when the line is clear.
func _world_hit(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(from.x, EYE_HEIGHT, from.z), Vector3(to.x, EYE_HEIGHT, to.z), Layers.WORLD
	)
	return get_world_3d().direct_space_state.intersect_ray(query)


static func flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- for subclasses ---------------------------------------------------------

## AI step: set `move_velocity` here. Runs every physics tick once the enemy is active.
func _tick(_delta: float) -> void:
	pass


## This script's Tuning keys with their defaults (the only place a default lives).
func _tuning() -> Dictionary[StringName, float]:
	return {}


## Hit points at spawn; 0 keeps the value set in the scene.
func _max_hp() -> float:
	return 0.0


func _knockback_scale() -> float:
	return knockback_scale


## Damage went through. Stagger and similar reactions go here.
func _on_hit_taken(_hit: HitInfo) -> void:
	pass


## What death does. The default removes the enemy with everything it draws.
func _die(_hit: HitInfo) -> void:
	queue_free()


func _end_flash() -> void:
	_flash_left = 0.0
	if flash_mesh != null:
		flash_mesh.material_override = _normal_material


# --- internals --------------------------------------------------------------

func _show_spawn_progress() -> void:
	if visual == null or _spawn_total <= 0.0:
		return
	var done := clampf(1.0 - _spawn_left / _spawn_total, 0.0, 1.0)
	visual.scale = Vector3(1.0, lerpf(SPAWN_START_SCALE, 1.0, done), 1.0)


## Past its spawn mark and alive: neighbours keep their distance from it.
func _takes_space() -> bool:
	return _spawn_left <= 0.0 and health != null and not health.is_dead()


func _finish_spawn() -> void:
	_spawn_left = 0.0
	health.invulnerable = false
	if visual != null:
		visual.scale = Vector3.ONE
	if _spawn_mark != null:
		_spawn_mark.queue_free()
		_spawn_mark = null


## Push away from enemies closer than `enemy/separation_radius`.
func _separation() -> Vector3:
	var radius := tune(&"enemy/separation_radius")
	if radius <= 0.0:
		return Vector3.ZERO
	var push := Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if not other._takes_space():
			continue
		var away := flat(global_position) - flat(other.global_position)
		var distance := away.length()
		if distance >= radius:
			continue
		if distance < 0.001:
			# Same spot: split along X in a stable order instead of dividing by zero.
			away = Vector3.RIGHT if get_instance_id() > other.get_instance_id() else Vector3.LEFT
		push += away.normalized() * (1.0 - distance / radius)
	return push.limit_length(1.0) * tune(&"enemy/separation_speed")


func _on_damaged(hit: HitInfo) -> void:
	apply_knockback(hit.direction * hit.knockback)
	if flash_mesh != null:
		flash_mesh.material_override = _flash_material
		_flash_left = FLASH_SEC
	_on_hit_taken(hit)
	Events.enemy_hit.emit(self, hit)


func _on_died(hit: HitInfo) -> void:
	Events.enemy_died.emit(self, hit)
	_die(hit)
