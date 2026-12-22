## The dash's autotest (rules §8г.10): `count` random dashes in the room the
## hero stands in, with a crowd round him, and the report of where he got stuck.
## The F1 panel runs it (DebugHud.run_dash_check), the gate's test too.
##
## The crowd is stand-ins: bodies on the enemies' layer with the creep's and the
## brute's own shapes, on free points round the hero; the room's own enemies
## stand frozen meanwhile and are part of it. A dash goes into a body of the
## crowd, at a wall or a prop at an angle, or anywhere; never over a pit (a fall
## is no stuck, D-040). Stuck: after the dash his body is inside a wall, a prop
## or an enemy, or it can make no step in any direction even through enemies.
## After it the crowd is gone, the enemies move again, the hero is back where he
## stood. Nothing hurts him meanwhile, the dash recharges at once.
class_name DashCheck
extends RefCounted

## One more dash is done: how many of how many.
signal progressed(done: int, count: int)

const SOURCE := &"dash_check"
const COUNT := 100
## The crowd: this many stand-ins, the brutes among them, within CROWD_RADIUS of the hero.
const CROWD := 14
const BRUTES := 3
const CROWD_RADIUS := 3.5
## A dash starts within this of the crowd's middle.
const START_RADIUS := 5.0
## The shares of the kinds of dash: into the crowd, at a wall or a prop; the rest anywhere.
const INTO_CROWD := 0.5
const AT_WALL := 0.3
## The angle off the body or the wall: into the crowd at most, at a wall from - to.
const CROWD_SPREAD_DEG := 25.0
const WALL_ANGLE_MIN_DEG := 15.0
const WALL_ANGLE_MAX_DEG := 70.0
## Rays round the start for the nearest wall, and how far.
const WALL_RAYS := 16
const WALL_REACH := 4.0
## How far past the dash's length a pit on its way rejects it, and how fine the look is.
const PIT_LOOK := 4.5
const PIT_STEP := 0.25
const PIT_MARGIN := 0.6
const MAX_TRIES := 40
## Ticks to wait for a dash to start and to end at most.
const START_TICKS := 30
const END_TICKS := 120
## Boxed in: no step of STEP_PROBE metres in any of PROBES directions, through enemies too.
const STEP_PROBE := 0.25
const PROBES := 8
const CREEP_SCENE := "res://enemies/creep.tscn"
const BRUTE_SCENE := "res://enemies/brute.tscn"
const CROWD_NAME := "DashCheckCrowd%d"
## The report.
const REPORT := "Автотест рывка: %d рывков, застреваний %d"
const REPORT_SKIPPED := ", не начались %d"
const REPORT_CASE := "\n№%d из (%.1f, %.1f) → кончился в (%.1f, %.1f): %s"
const INSIDE := "внутри «%s»"
const BOXED := "некуда шагнуть"

var _crowd: Array[Node3D] = []
## Where the hero stood when the check began: the crowd's middle.
var _centre_point: Vector3 = Vector3.ZERO
var _frozen: Dictionary[Node, Node.ProcessMode] = {}
var _kept_modes: Dictionary[CollisionObject3D, CollisionObject3D.DisableMode] = {}
var _paused_breakables: Array[Node] = []


## Runs the check; the report: {"dashes", "stuck", "skipped", "crowd" (the
## stand-ins it stood round him), "cases": [{"index", "from", "direction", "end",
## "why"}], "text"}. `seed` < 0: a random one.
func run(player: Player, count: int = COUNT, seed: int = -1) -> Dictionary:
	var report := {"dashes": 0, "stuck": 0, "skipped": 0, "crowd": 0, "cases": [], "text": ""}
	if player == null or not player.is_inside_tree() or player.get_tree().paused:
		report["text"] = REPORT % [0, 0]
		return report
	var tree := player.get_tree()
	var arena := tree.get_first_node_in_group(Groups.ARENA) as Arena
	var rng := RandomNumberGenerator.new()
	if seed >= 0:
		rng.seed = seed
	else:
		rng.randomize()
	var home := player.global_position
	_freeze(tree)
	Tuning.add_modifier(SOURCE, &"player/dash_cooldown", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"player/damage_taken_scale", Tuning.Op.SET, 0.0)
	_build_crowd(player, arena, rng)
	report["crowd"] = _crowd.size()
	await tree.physics_frame
	var cases: Array = []
	var skipped := 0
	for index in count:
		if not is_instance_valid(player):
			break
		var plan := _plan(player, arena, rng)
		player.teleport(plan["from"])
		await tree.physics_frame
		var started := false
		for tick in START_TICKS:
			if player.dash_toward(plan["direction"]):
				started = true
				break
			await tree.physics_frame
		if not started:
			skipped += 1
			progressed.emit(index + 1, count)
			continue
		# Where the dash left him, its step out of a body included, before any
		# step of the walk could shove him out.
		for tick in END_TICKS:
			await tree.physics_frame
			if not player.is_dashing():
				break
		var why := _stuck(player)
		if not why.is_empty():
			var end := player.global_position
			cases.append({"index": index + 1, "from": plan["from"], "direction": plan["direction"], "end": end, "why": why})
		progressed.emit(index + 1, count)
	_release()
	if is_instance_valid(player):
		player.teleport(home)
	report["dashes"] = count
	report["stuck"] = cases.size()
	report["skipped"] = skipped
	report["cases"] = cases
	report["text"] = text_of(report)
	return report


static func text_of(report: Dictionary) -> String:
	var text := REPORT % [int(report["dashes"]), int(report["stuck"])]
	if int(report["skipped"]) > 0:
		text += REPORT_SKIPPED % int(report["skipped"])
	for case: Dictionary in report["cases"]:
		var from: Vector3 = case["from"]
		var end: Vector3 = case["end"]
		text += REPORT_CASE % [int(case["index"]), from.x, from.z, end.x, end.z, case["why"]]
	return text


## Empty when he is free; else why he is stuck.
func _stuck(player: Player) -> String:
	var inside := player.blocking_body(player.global_position)
	if inside != null:
		return INSIDE % inside.name
	# Through enemies, as the next dash would go: walls and props only.
	var mask := player.collision_mask
	player.collision_mask = Layers.WORLD
	var free := false
	for k in PROBES:
		var angle := TAU * k / PROBES
		var step := Vector3(cos(angle), 0.0, sin(angle)) * STEP_PROBE
		if not player.test_move(player.global_transform, step):
			free = true
			break
	player.collision_mask = mask
	return "" if free else BOXED


func _plan(player: Player, arena: Arena, rng: RandomNumberGenerator) -> Dictionary:
	var centre := _centre(player)
	var plan := {"from": centre, "direction": Vector3.FORWARD}
	for attempt in MAX_TRIES:
		var from := _free_point(player, arena, centre, START_RADIUS, rng, 0.0)
		if not from.is_finite():
			continue
		var direction := _direction(player, from, rng)
		plan = {"from": from, "direction": direction}
		if not _crosses_pit(arena, from, direction):
			return plan
	return plan


func _direction(player: Player, from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var roll := rng.randf()
	if roll < INTO_CROWD and not _crowd.is_empty():
		var body := _crowd[rng.randi_range(0, _crowd.size() - 1)]
		var to := _flat(body.global_position - from)
		if to.length() > 0.05:
			return to.normalized().rotated(Vector3.UP, deg_to_rad(rng.randf_range(-CROWD_SPREAD_DEG, CROWD_SPREAD_DEG)))
	elif roll < INTO_CROWD + AT_WALL:
		var wall := _nearest_wall(player, from)
		if not wall.is_zero_approx():
			var angle := deg_to_rad(rng.randf_range(WALL_ANGLE_MIN_DEG, WALL_ANGLE_MAX_DEG))
			return wall.rotated(Vector3.UP, angle if rng.randf() < 0.5 else -angle)
	var any := rng.randf() * TAU
	return Vector3(cos(any), 0.0, sin(any))


## The way to the nearest wall or prop within WALL_REACH; zero when none.
func _nearest_wall(player: Player, from: Vector3) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var best := INF
	var way := Vector3.ZERO
	var lift := Vector3.UP * Player.STEP_OUT_RAY_Y
	for k in WALL_RAYS:
		var angle := TAU * k / WALL_RAYS
		var along := Vector3(cos(angle), 0.0, sin(angle))
		var ray := PhysicsRayQueryParameters3D.create(from + lift, from + lift + along * WALL_REACH, Layers.WORLD)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			continue
		var distance := (hit["position"] as Vector3 - (from + lift)).length()
		if distance < best:
			best = distance
			way = along
	return way


static func _crosses_pit(arena: Arena, from: Vector3, direction: Vector3) -> bool:
	if arena == null:
		return false
	var steps := int(PIT_LOOK / PIT_STEP)
	for i in range(0, steps + 1):
		if arena.over_pit(from + direction * PIT_STEP * i, PIT_MARGIN):
			return true
	return false


## A point within `radius` of `centre` where a body of `clear` radius more than
## the hero's stands free of walls, bodies and pits; INF when none was found.
func _free_point(player: Player, arena: Arena, centre: Vector3, radius: float, rng: RandomNumberGenerator, clear: float) -> Vector3:
	for attempt in MAX_TRIES:
		var angle := rng.randf() * TAU
		var distance := sqrt(rng.randf()) * radius
		var point := _flat(centre + Vector3(cos(angle), 0.0, sin(angle)) * distance)
		if arena != null and arena.over_pit(point, Player.BODY_RADIUS + clear + PIT_MARGIN):
			continue
		if arena != null and arena.nav != null and not arena.nav.is_walkable_line(point, point):
			continue
		if player.body_blocked_at(point):
			continue
		if clear > 0.0 and _near_crowd(point, clear + Player.BODY_RADIUS):
			continue
		return point
	return Vector3.INF


func _near_crowd(point: Vector3, reach: float) -> bool:
	for body in _crowd:
		if Enemy.flat_distance(body.global_position, point) < reach:
			return true
	return false


func _centre(_player: Player) -> Vector3:
	return _centre_point


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


## Stand-ins of a creep and a brute round the hero: their own body shapes on
## the enemies' layer, nothing else of them.
func _build_crowd(player: Player, arena: Arena, rng: RandomNumberGenerator) -> void:
	var centre := _flat(player.global_position)
	_centre_point = centre
	var parent: Node = arena if arena != null else player.get_parent()
	var creep := _shape_of(CREEP_SCENE)
	var brute := _shape_of(BRUTE_SCENE)
	for i in CROWD:
		var brute_here := i < BRUTES
		var shape: CollisionShape3D = brute if brute_here else creep
		if shape == null:
			continue
		var capsule := shape.shape as CapsuleShape3D
		var reach := capsule.radius if capsule != null else 0.5
		# Bodies may touch each other and stand anywhere near the hero: pockets
		# between them are what the check looks for.
		var point := _free_point(player, arena, centre, CROWD_RADIUS, rng, reach - Player.BODY_RADIUS)
		if not point.is_finite():
			continue
		var body := StaticBody3D.new()
		body.name = CROWD_NAME % i
		body.collision_layer = Layers.ENEMY_BODY
		body.collision_mask = 0
		var copy := shape.duplicate() as CollisionShape3D
		body.add_child(copy)
		parent.add_child(body)
		body.global_position = point
		_crowd.append(body)
	if creep != null:
		creep.free()
	if brute != null:
		brute.free()


## The body's collision shape of an enemy's scene, out of the tree (its own
## scripts never run).
static func _shape_of(path: String) -> CollisionShape3D:
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var root := scene.instantiate()
	var shape := root.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if shape != null:
		root.remove_child(shape)
		shape.owner = null
	root.free()
	return shape


## The room's enemies stand, their bodies where they are (disabled, a body
## leaves the physics unless told to keep it); the small things do not break
## under the dashes.
func _freeze(tree: SceneTree) -> void:
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		_frozen[node] = node.process_mode
		var body := node as CollisionObject3D
		if body != null:
			_kept_modes[body] = body.disable_mode
			body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
		node.process_mode = Node.PROCESS_MODE_DISABLED
	for node in tree.root.find_children("*", "Breakables", true, false):
		if node.is_physics_processing():
			node.set_physics_process(false)
			_paused_breakables.append(node)


func _release() -> void:
	for body in _crowd:
		if is_instance_valid(body):
			body.queue_free()
	_crowd.clear()
	for node: Node in _frozen:
		if is_instance_valid(node):
			node.process_mode = _frozen[node]
	_frozen.clear()
	for body: CollisionObject3D in _kept_modes:
		if is_instance_valid(body):
			body.disable_mode = _kept_modes[body]
	_kept_modes.clear()
	for node in _paused_breakables:
		if is_instance_valid(node):
			node.set_physics_process(true)
	_paused_breakables.clear()
	Tuning.remove_modifiers(SOURCE)
