## Base of every enemy: body layers, Health + Hurtbox children, spawn mark,
## target and route following, separation, knockback, hit flash and the global Events.
##
## Wave spawner contract:
##     enemy.setup(player, arena.nav)   # before add_child
##     parent.add_child(enemy)
##     enemy.spawn_in(seconds)          # optional: floor mark, inactive and invulnerable
## or, for an enemy that waits at its post:
##     enemy.spawn_dormant()            # instead of spawn_in(): stands still, can be hurt
##     enemy.wake(seconds)              # later: alert mark, then normal behaviour
## and, right after either, for the one that carries an implant:
##     enemy.make_carrier(room_rect)    # marked, tougher, never leaves its room
##
## Subclasses steer by setting `move_velocity` in _tick() (walk_to() / stop()),
## list their Tuning keys in _tuning(), react to hits in _on_hit_taken() and
## change what death does in _die(). A subclass that overrides _ready() or
## _physics_process() must call super.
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
## tick, so a floor that wakes at once gets its routes over several ticks.
const SEARCH_METRES_PER_TICK := 40.0
## An enemy that stands in the way of a route (a sleeper at its post, one that
## waits or winds up) is walked round, not pushed against: the route grid knows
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
## Both sides tried this many times and still no way round (a sleeper in a gap
## the body only just fits): the enemy squeezes through. Until it is clear of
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
## White "!" above the head: unlike the spawn mark and the attack telegraphs it
## is not on the floor and has no colour of its own.
const ALERT_MARK_COLOR := Color(1.0, 1.0, 1.0)
const ALERT_MARK_GAP := 0.95
const ALERT_MARK_POP_SEC := 0.12
const ALERT_MARK_POP_SCALE := 1.7
## How far a dormant body's colour goes towards DORMANT_COLOR.
const DORMANT_FADE := 0.8
const DORMANT_COLOR := Color(0.2, 0.21, 0.26)
const DORMANT_GLOW := 0.12
const WAKE_EPSILON := 0.00001
## Every living carrier of an implant is in this group.
const CARRIER_GROUP := &"carriers"
## Blue means an implant: the carrier and the case it leaves.
const CARRIER_COLOR := Color(0.1, 0.9, 1.0)
const CARRIER_RING_MARGIN := 0.3
const CARRIER_RING_WIDTH := 0.1
const CARRIER_BEACON_GAP := 0.4
const CARRIER_BEACON_SPIN := 3.0
## A carrier's body stays this far inside the edge of its room, plus its radius.
const HOME_MARGIN := 0.1
## How fast a carrier that ended up outside its room goes back in, m/s.
const HOME_RETURN_SPEED := 4.0
## A carrier that cannot reach its target from the room waits out of the
## target's sight. Places to wait are tried on a grid of this step...
const COVER_STEP := 1.0
## ...and chosen again this often, or when the target moved REPATH_DISTANCE.
const COVER_SEC := 0.4
## Once it has come out to strike, it stays out until the target is this much
## further than its reach: no dithering at the edge of the reach.
const STRIKE_SLACK := 1.0
## Clearance added to the body radius when a wider route grid is requested.
const NAV_MARGIN := 0.05
## Keys every enemy uses. The only place their defaults live.
const BASE_TUNING: Dictionary[StringName, float] = {
	&"enemy/knockback_friction": 30.0,
	&"enemy/separation_radius": 1.3,
	&"enemy/separation_speed": 3.0,
	&"carrier/hp_scale": 2.0,
}

## Mesh that flashes white when the enemy takes damage. Optional.
@export var flash_mesh: GeometryInstance3D
## Node that turns towards `facing` and rises from the floor on spawn. Optional.
@export var visual: Node3D
## Radius of the body capsule: sizes the spawn mark and picks the route grid.
@export var body_radius: float = 0.4
## Shown on the death screen as the killer's name.
@export var display_name: String = ""

## Velocity the AI wants this tick (XZ only). Separation and knockback are added on top.
var move_velocity: Vector3 = Vector3.ZERO
## Multiplier of every incoming knockback.
var knockback_scale: float = 1.0
## False while the enemy must stay exactly where it is (attack states).
var separation_enabled: bool = true
## True: the enemy slips through other enemies and they through it. Its body is
## on no layer and does not scan `enemy_body`; separation leaves it out both
## ways. Walls and the player still stop it. Set before _ready().
var slips_through: bool = false
var target: Node3D
## Route grid for this body's radius.
var nav: RoomNav
## The room's grid as it was passed to setup(): what summoned enemies get.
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
var _dormant: bool = false
var _wake_left: float = 0.0
var _wake_total: float = 0.0
var _alert_mark: Label3D
## What the body looks like awake, kept while the dormant look is on.
var _awake_material: Material
## Parts of `visual` hidden while dormant (visor and the like).
var _dormant_hidden: Array[GeometryInstance3D] = []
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
var _carrier: bool = false
var _carrier_mark: Node3D
var _carrier_beacon: Node3D
## The room a carrier keeps to (x = world X, y = world Z). No area: it has none.
var _home: Rect2 = Rect2()
## Where a carrier waits out of sight, the target position it was chosen for
## and the time until it is chosen again.
var _cover: Vector3 = Vector3.ZERO
var _cover_from: Vector3 = Vector3.INF
var _cover_left: float = 0.0
## True while a carrier stands at the edge of its room to strike a target outside.
var _striking_out: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	if slips_through:
		collision_layer = 0
		collision_mask = Layers.WORLD | Layers.PLAYER_BODY
	else:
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
	if _carrier_beacon != null:
		_carrier_beacon.rotate_y(CARRIER_BEACON_SPIN * delta)
	if _spawn_left > 0.0:
		_spawn_left -= delta
		if _spawn_left <= 0.0:
			_finish_spawn()
		else:
			_show_spawn_progress()
		return
	var standing := _dormant or _wake_left > 0.0
	if standing:
		_stand(delta)
	else:
		_tick(delta)
	var total := move_velocity + _knockback
	# Dormant enemies keep their posts: neighbours do not push them around.
	if separation_enabled and not standing and not slips_through:
		total += _separation()
	if _home.has_area() and not standing:
		total = _held_at_home(total, delta)
	velocity = Vector3(total.x, 0.0, total.z)
	# A sleeper nobody struck does not move at all: move_and_slide() would also
	# push it out of whoever leans on it, a little every tick, off its post.
	if not (_dormant and velocity == Vector3.ZERO):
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


## Call right after add_child() instead of spawn_in(): the enemy stands at its
## post, dimmed, and does nothing. It can be hurt, pushed and killed as usual
## and does not wake from that on its own.
func spawn_dormant() -> void:
	if health == null or _dormant:
		return
	_dormant = true
	_wake_left = 0.0
	_drop_alert_mark()
	stop()
	_set_dormant_look(true)


## Alert mark for `delay_sec`, then the enemy acts. It turns to the target at
## once and can be hurt during the mark. Does nothing when not dormant.
func wake(delay_sec: float) -> void:
	if not _dormant:
		return
	_dormant = false
	_set_dormant_look(false)
	if has_live_target():
		face(direction_to_target())
	if delay_sec <= 0.0:
		return
	_wake_total = delay_sec
	_wake_left = delay_sec
	_alert_mark = Label3D.new()
	_alert_mark.name = "AlertMark"
	_alert_mark.text = "!"
	_alert_mark.font_size = 96
	_alert_mark.outline_size = 24
	_alert_mark.pixel_size = 0.012
	_alert_mark.modulate = ALERT_MARK_COLOR
	_alert_mark.outline_modulate = Color.BLACK
	_alert_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_mark.no_depth_test = true
	# Above the beacon of a carrier.
	var lift := CARRIER_BEACON_GAP if _carrier else 0.0
	_alert_mark.position = Vector3(0.0, _body_height() + ALERT_MARK_GAP + lift, 0.0)
	_alert_mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_alert_mark)
	_show_wake_progress()


## True from spawn_dormant() until wake() is called.
func is_dormant() -> bool:
	return _dormant


## Alive and acting: not in its spawn mark, not dormant, not in its alert mark.
func is_active() -> bool:
	return _takes_space() and not _dormant and _wake_left <= 0.0


## Call right after spawn_in() or spawn_dormant(): this enemy carries an implant.
## It gets a blue ring under its feet and a blue beacon above its head, both
## seen on a dormant body too, `carrier/hp_scale` times the hit points, joins
## CARRIER_GROUP and announces its death with Events.carrier_died.
##
## `home` is its room in the world (x = X, y = Z). A carrier is the master of
## the flat, not a hunter: it never leaves that rectangle. With the target
## outside, a carrier that can reach it from the room (it shoots, or the target
## stands in the doorway) comes to the point of the room nearest to the target
## and fights from there; one that cannot waits beside the door, out of the
## target's sight, and so out of its line of fire. Without an area the carrier
## goes wherever its kind goes.
func make_carrier(home: Rect2 = Rect2()) -> void:
	if _carrier or health == null or health.is_dead():
		return
	_carrier = true
	_home = home
	add_to_group(CARRIER_GROUP)
	health.set_max_hp(health.max_hp * tune(&"carrier/hp_scale"))
	_build_carrier_mark()


func is_carrier() -> bool:
	return _carrier


## True for a carrier with a room when `point` is outside that room.
func is_outside_home(point: Vector3) -> bool:
	return _home.has_area() and not _home.has_point(Vector2(point.x, point.z))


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
	var flat_goal := _home_goal(flat(goal), delta)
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
	if slips_through:
		return along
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
			if to.length() < body_radius + other.body_radius + STEER_GAP and other._takes_space() and not other.slips_through:
				inside_somebody = true
			continue
		var ahead := to.dot(along)
		# Most of the floor is far away or behind: dropped before anything else is asked.
		if ahead <= 0.0 or ahead >= blocker_ahead or ahead > STEER_REACH:
			continue
		var room := body_radius + other.body_radius + STEER_GAP
		if ahead > room + STEER_AHEAD or absf(to.dot(right)) >= room:
			continue
		if not other._takes_space() or other.slips_through:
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


## How far outside its room a carrier of this kind can reach a target from the
## edge of the room. INF: from any distance (it shoots, or does not hide).
func _home_reach() -> float:
	return INF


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


## Dormant or in the alert mark: no AI, only knockback moves the body.
func _stand(delta: float) -> void:
	stop()
	if _dormant:
		return
	if has_live_target():
		face(direction_to_target())
	_wake_left -= delta
	if _wake_left <= WAKE_EPSILON:
		_wake_left = 0.0
		_drop_alert_mark()
	else:
		_show_wake_progress()


## The mark pops in large and settles.
func _show_wake_progress() -> void:
	if _alert_mark == null:
		return
	var shown := _wake_total - _wake_left
	var pop := clampf(1.0 - shown / ALERT_MARK_POP_SEC, 0.0, 1.0)
	_alert_mark.scale = Vector3.ONE * lerpf(1.0, ALERT_MARK_POP_SCALE, pop)


func _drop_alert_mark() -> void:
	if _alert_mark != null:
		_alert_mark.queue_free()
		_alert_mark = null


## Dormant: the body loses its glow and most of its colour, the other parts of
## `visual` go dark. Works together with the hit flash, which returns to
## whichever look is current.
func _set_dormant_look(dormant: bool) -> void:
	if dormant:
		_awake_material = _normal_material
		_normal_material = _make_dormant_material()
		if visual != null:
			for node: Node in visual.find_children("*", "GeometryInstance3D", true, false):
				var part: GeometryInstance3D = node
				if part != flash_mesh and part.visible:
					part.visible = false
					_dormant_hidden.append(part)
	else:
		_normal_material = _awake_material
		_awake_material = null
		for part in _dormant_hidden:
			if is_instance_valid(part):
				part.visible = true
		_dormant_hidden.clear()
	if flash_mesh != null and _flash_left <= 0.0:
		flash_mesh.material_override = _normal_material


func _make_dormant_material() -> StandardMaterial3D:
	var source: Material = _normal_material
	if source == null and flash_mesh is MeshInstance3D:
		var body: MeshInstance3D = flash_mesh
		if body.mesh != null and body.mesh.get_surface_count() > 0:
			source = body.mesh.surface_get_material(0)
	var colour := DORMANT_COLOR
	if source is BaseMaterial3D:
		var base: BaseMaterial3D = source
		colour = base.albedo_color.lerp(DORMANT_COLOR, DORMANT_FADE)
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = DORMANT_GLOW
	return material


## The ring lies on the floor and the beacon hangs above the head; neither is
## part of `visual`, so the dormant look and the spawn mark leave them alone.
func _build_carrier_mark() -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = CARRIER_COLOR
	_carrier_mark = Node3D.new()
	_carrier_mark.name = "CarrierMark"
	add_child(_carrier_mark)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = body_radius + CARRIER_RING_MARGIN
	ring_mesh.outer_radius = body_radius + CARRIER_RING_MARGIN + CARRIER_RING_WIDTH
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 4
	ring_mesh.material = glow
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = ring_mesh
	ring.position = Vector3(0.0, 0.04, 0.0)
	ring.scale = Vector3(1.0, 0.2, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carrier_mark.add_child(ring)

	# A sphere of four segments and one ring is a diamond.
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 0.2
	beacon_mesh.height = 0.52
	beacon_mesh.radial_segments = 4
	beacon_mesh.rings = 1
	beacon_mesh.material = glow
	var beacon := MeshInstance3D.new()
	beacon.name = "Beacon"
	beacon.mesh = beacon_mesh
	beacon.position = Vector3(0.0, _body_height() + CARRIER_BEACON_GAP, 0.0)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carrier_mark.add_child(beacon)
	_carrier_beacon = beacon

	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = CARRIER_COLOR
	light.light_energy = 1.5
	light.omni_range = 3.5
	light.position = Vector3(0.0, _body_height() + CARRIER_BEACON_GAP, 0.0)
	_carrier_mark.add_child(light)


## The part of a carrier's room its centre may be in.
func _home_inside() -> Rect2:
	var margin := body_radius + HOME_MARGIN
	var inside := _home.grow(-margin)
	if inside.size.x <= 0.0 or inside.size.y <= 0.0:
		# A room smaller than the body: its middle is all there is.
		return Rect2(_home.get_center(), Vector2.ZERO)
	return inside


## `point` itself, or for a carrier with a room the nearest point of that room.
func _kept_home(point: Vector3) -> Vector3:
	if not _home.has_area():
		return point
	var inside := _home_inside()
	var kept := Vector2(point.x, point.z).clamp(inside.position, inside.end)
	return Vector3(kept.x, 0.0, kept.y)


## Where a walk to `goal` leads a carrier with a room; `goal` itself for anybody else.
func _home_goal(goal: Vector3, delta: float) -> Vector3:
	if not _home.has_area():
		return goal
	var nearest := _kept_home(goal)
	var outside := nearest.distance_to(goal)
	if outside <= 0.001:
		_striking_out = false
		return goal
	_striking_out = outside <= _home_reach() + (STRIKE_SLACK if _striking_out else 0.0)
	if _striking_out:
		return nearest
	_cover_left -= delta
	if _cover_left <= 0.0 or _cover_from.distance_to(goal) > REPATH_DISTANCE:
		_cover = _find_cover(goal, nearest)
		_cover_from = goal
		_cover_left = COVER_SEC
	return _cover


## The place in the room that cannot be seen from `eye` and is nearest to
## `nearest` (the point of the room nearest to `eye`): beside the door, a step
## away from striking. `nearest` itself when it is hidden or nothing is.
func _find_cover(eye: Vector3, nearest: Vector3) -> Vector3:
	if _is_hidden_from(eye, nearest):
		return nearest
	var inside := _home_inside()
	var columns := maxi(ceili(inside.size.x / COVER_STEP), 1)
	var rows := maxi(ceili(inside.size.y / COVER_STEP), 1)
	var best := nearest
	var best_distance := INF
	for row in rows + 1:
		for column in columns + 1:
			var place := inside.position + inside.size * Vector2(float(column) / columns, float(row) / rows)
			var point := Vector3(place.x, 0.0, place.y)
			var distance := point.distance_squared_to(nearest)
			if distance >= best_distance:
				continue
			if nav != null and not nav.is_walkable_line(point, point):
				continue
			if _is_hidden_from(eye, point):
				best = point
				best_distance = distance
	return best


## True when a body of this size standing at `point` cannot be seen, and so
## cannot be shot, from `eye`: a `world` body covers its middle and both sides.
func _is_hidden_from(eye: Vector3, point: Vector3) -> bool:
	var line := flat(point) - flat(eye)
	if line.length_squared() < 0.0001:
		return false
	var aside := Vector3(-line.z, 0.0, line.x).normalized() * body_radius
	for offset: Vector3 in [Vector3.ZERO, aside, -aside]:
		if _world_hit(eye, point + offset).is_empty():
			return false
	return true


## What is left of `wanted` (m/s) when a carrier may not leave its room: the
## step ends at the edge. One that is outside already (thrown out by a blow)
## comes back at HOME_RETURN_SPEED.
func _held_at_home(wanted: Vector3, delta: float) -> Vector3:
	if delta <= 0.0:
		return wanted
	var here := flat(global_position)
	var allowed := (_kept_home(here + flat(wanted) * delta) - here) / delta
	return allowed.limit_length(maxf(flat(wanted).length(), HOME_RETURN_SPEED))


## Height of the body capsule; a standing actor's 1.8 m when there is none.
func _body_height() -> float:
	for child in get_children():
		var collider := child as CollisionShape3D
		if collider != null and collider.shape is CapsuleShape3D:
			var capsule: CapsuleShape3D = collider.shape
			return capsule.height
	return 1.8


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


## Push away from enemies closer than `enemy/separation_radius`, dormant ones included.
func _separation() -> Vector3:
	var radius := tune(&"enemy/separation_radius")
	if radius <= 0.0:
		return Vector3.ZERO
	var push := Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if not other._takes_space() or other.slips_through:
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
	if _carrier:
		# A body that outlives its death (a respawning dummy) carries nothing more.
		_carrier = false
		remove_from_group(CARRIER_GROUP)
		_carrier_mark.queue_free()
		_carrier_mark = null
		_carrier_beacon = null
		Events.carrier_died.emit(self, global_position)
	_die(hit)
