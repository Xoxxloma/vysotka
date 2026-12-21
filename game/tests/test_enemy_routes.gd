## How enemies get about a room: how often they look for a route, and what they
## do about another enemy standing on it.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
## A stander is leaned on by those who pass: it may give this much, not more.
const STANDER_SLACK := 0.6

const SETTLE_FRAMES := 3


## A route grid that remembers on which physics tick every search was made.
class CountingNav:
	extends RoomNav

	var ticks: Array[int] = []

	func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
		ticks.append(Engine.get_physics_frames())
		return super.find_path(from, to)

	## One grid for every body, so every search is counted.
	func with_radius(_radius: float) -> RoomNav:
		return self

	func most_in_one_tick() -> int:
		var by_tick: Dictionary[int, int] = {}
		var most := 0
		for tick in ticks:
			by_tick[tick] = by_tick.get(tick, 0) + 1
			most = maxi(most, by_tick[tick])
		return most


## The brute's «Наскок» (task 60.9) would stop it 3-6 m from its goal: these tests
## are about routes, so its attacks are off while they run.
const SOURCE := &"test_enemy_routes"

## Everything a test spawns lives here.
var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)
	# The brutes here walk their routes: no «Наскок», no slam (task 60.9: its reach 0), no charge (D-040).
	Tuning.add_modifier(SOURCE, &"brute/leap_length", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"brute/attack_range", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _make_nav(size: Vector2, obstacles: Array[Rect2] = []) -> CountingNav:
	var layout := RoomLayout.new()
	layout.size = size
	layout.obstacles = obstacles
	for rect in obstacles:
		_make_wall(Vector3(rect.get_center().x, 1.0, rect.get_center().y), Vector3(rect.size.x, 2.0, rect.size.y))
	return CountingNav.new(layout)


func _make_wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = at
	_world.add_child(wall)


## Something to walk to: no body, no Health, never dies.
func _make_goal(at: Vector3) -> Node3D:
	var goal := Node3D.new()
	goal.position = at
	_world.add_child(goal)
	return goal


func _spawn(scene: PackedScene, at: Vector3, target: Node3D, nav: RoomNav = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, nav)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


## An enemy that stands where it is: it has nobody to go to and does not make room.
func _stander(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := _spawn(scene, at, null)
	enemy.separation_enabled = false
	return enemy


func _stayed(enemy: Enemy, post: Vector3) -> bool:
	return Enemy.flat_distance(enemy.global_position, post) <= STANDER_SLACK


func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()


# --- how often a route is looked for ---------------------------------------------

func test_far_goal_is_searched_for_less_often() -> bool:
	_begin()
	var nav := _make_nav(Vector2(240.0, 20.0))
	var near_goal := _make_goal(Vector3(-100.0, 0.0, 0.0))
	_spawn(BRUTE_SCENE, Vector3(-110.0, 0.0, 0.0), near_goal, nav)
	await physics_frames(60)
	# 10 m away: every REPATH_SEC (0.3 s).
	check(nav.ticks.size() >= 3 and nav.ticks.size() <= 5, "10 m from the goal the route is looked for about every 0.3 s, got %d in 1 s" % nav.ticks.size())

	_begin()
	nav = _make_nav(Vector2(240.0, 20.0))
	var far_goal := _make_goal(Vector3(100.0, 0.0, 0.0))
	var walker := _spawn(BRUTE_SCENE, Vector3(-100.0, 0.0, 0.0), far_goal, nav)
	await physics_frames(60)
	check_eq(nav.ticks.size(), 1, "200 m from the goal one search lasts the whole second")
	check(walker.velocity.length() > 1.0, "control: the enemy is walking")
	await physics_frames(90)
	check_eq(nav.ticks.size(), 2, "and the next one comes after REPATH_SEC_MAX (2 s)")
	check_near(Enemy.REPATH_SEC_MAX, 2.0, "control: the longest interval", 0.001)
	return true


func test_a_crowd_that_appears_at_once_gets_its_routes_over_several_ticks() -> bool:
	_begin()
	var nav := _make_nav(Vector2(240.0, 60.0))
	var goal := _make_goal(Vector3(100.0, 0.0, 0.0))
	var pack: Array[Enemy] = []
	for i in 10:
		pack.append(_spawn(CREEP_SCENE, Vector3(-60.0, 0.0, -18.0 + float(i) * 4.0), goal, nav))
	await physics_frames(14)
	check_eq(nav.ticks.size(), 10, "every one of the ten has its route within 14 ticks")
	check_eq(nav.most_in_one_tick(), 1, "long searches come one a tick")
	var walking := 0
	for creep in pack:
		if creep.velocity.length() > 1.0:
			walking += 1
	check_eq(walking, 10, "and everybody walks")
	return true


func test_short_searches_share_a_tick() -> bool:
	_begin()
	var nav := _make_nav(Vector2(60.0, 60.0))
	var goal := _make_goal(Vector3(0.0, 0.0, 0.0))
	# Six goals 6 m away: 36 m in all, within SEARCH_METRES_PER_TICK.
	for i in 6:
		var angle := TAU * float(i) / 6.0
		_spawn(BRUTE_SCENE, Vector3(cos(angle), 0.0, sin(angle)) * 6.0, goal, nav)
	await physics_frames(SETTLE_FRAMES)
	check_eq(nav.ticks.size(), 6, "six enemies close to their goal all get a route at once")
	check_eq(nav.most_in_one_tick(), 6, "in one tick")
	check(6.0 * 6.0 <= Enemy.SEARCH_METRES_PER_TICK, "control: that is within the budget of a tick")
	return true


func test_moved_goal_keeps_the_route_while_its_last_turn_leads_to_it() -> bool:
	_begin()
	# A wall across the room, open at its south end, and a pocket in the north-east
	# behind a second wall, entered between the two.
	var nav := _make_nav(Vector2(40.0, 20.0), [Rect2(-1.0, -10.0, 2.0, 14.0), Rect2(4.0, -4.0, 16.0, 1.0)])
	var goal := _make_goal(Vector3(10.0, 0.0, 2.0))
	var walker := _spawn(BRUTE_SCENE, Vector3(-10.0, 0.0, -5.0), goal, nav)
	await physics_frames(SETTLE_FRAMES)
	check_eq(nav.ticks.size(), 1, "control: one search to begin with")

	# The goal steps aside, still in the open behind the first wall.
	goal.position = Vector3(12.0, 0.0, 5.0)
	await physics_frames(10)
	check_eq(nav.ticks.size(), 1, "a goal that can be walked to from the last turn costs no search")
	goal.position = Vector3(14.0, 0.0, 3.0)
	await physics_frames(10)
	check_eq(nav.ticks.size(), 1, "nor does the next step of it")

	# The goal goes into the pocket: the last turn of the route does not lead there.
	goal.position = Vector3(12.0, 0.0, -7.0)
	await physics_frames(2)
	check_eq(nav.ticks.size(), 2, "a goal the route no longer leads to is searched for at once")
	check(await _wait_until(func() -> bool: return Enemy.flat_distance(walker.global_position, goal.global_position) < 3.2, 900), "and the enemy gets to it")
	return true


func test_goal_that_comes_into_the_open_is_walked_to_straight() -> bool:
	_begin()
	var nav := _make_nav(Vector2(40.0, 20.0), [Rect2(-1.0, -10.0, 2.0, 14.0)])
	var goal := _make_goal(Vector3(10.0, 0.0, -5.0))
	var walker := _spawn(BRUTE_SCENE, Vector3(-10.0, 0.0, -5.0), goal, nav)
	await physics_frames(SETTLE_FRAMES)
	check(walker.velocity.z > 1.0, "control: the route leads south, round the end of the wall")
	# The goal comes round to the walker's side. The old route would still lead
	# to it, the long way: round the wall and back.
	goal.position = Vector3(-12.0, 0.0, 6.0)
	await physics_frames(3)
	check_eq(nav.ticks.size(), 1, "no search is needed for a goal in plain view")
	var straight := Enemy.flat(goal.global_position - walker.global_position).normalized()
	check(Enemy.flat(walker.velocity).normalized().dot(straight) > 0.99, "the enemy turns straight to it")
	return true


func test_route_end_follows_the_goal() -> bool:
	_begin()
	var nav := _make_nav(Vector2(40.0, 20.0), [Rect2(-1.0, -10.0, 2.0, 14.0)])
	var goal := _make_goal(Vector3(10.0, 0.0, -5.0))
	var walker := _spawn(BRUTE_SCENE, Vector3(-10.0, 0.0, -5.0), goal, nav)
	await physics_frames(SETTLE_FRAMES)
	goal.position = Vector3(16.0, 0.0, 8.0)
	check(await _wait_until(func() -> bool: return Enemy.flat_distance(walker.global_position, goal.global_position) < 3.2, 900), "the enemy arrives where the goal went, not where it was")
	return true


# --- another enemy stands on the route -------------------------------------------

func test_walker_goes_round_a_stander_on_its_way() -> bool:
	for scene: PackedScene in [CREEP_SCENE, BRUTE_SCENE]:
		_begin()
		var goal := _make_goal(Vector3(0.0, 0.0, -12.0))
		var stander := _stander(CREEP_SCENE, Vector3(0.0, 0.0, -2.0))
		var walker := _spawn(scene, Vector3(0.0, 0.0, 6.0), goal)
		var kind := walker.name
		# 18 m at a brute's 2.8 m/s is 6.5 s; a body that pushes against the stander never arrives.
		check(await _wait_until(func() -> bool: return Enemy.flat_distance(walker.global_position, goal.global_position) < 3.2, 540), "%s: the walker gets past the stander to its goal" % kind)
		check(_stayed(stander, Vector3(0.0, 0.0, -2.0)), "%s: the stander was not moved from its post" % kind)
		check(walker.collision_mask & Layers.ENEMY_BODY != 0, "%s: the walker went round, not through" % kind)
	return true


func test_walker_takes_the_other_side_when_a_wall_is_on_one() -> bool:
	# The wall leaves 0.2 m beside the stander: on that side nobody passes. One of
	# the two runs starts on the wrong side and has to change its mind.
	for side: float in [-1.0, 1.0]:
		_begin()
		_make_wall(Vector3(side * 1.1, 1.0, -2.0), Vector3(1.0, 2.0, 8.0))
		var goal := _make_goal(Vector3(0.0, 0.0, -12.0))
		var stander := _stander(CREEP_SCENE, Vector3(0.0, 0.0, -2.0))
		var walker := _spawn(CREEP_SCENE, Vector3(0.0, 0.0, 6.0), goal)
		check(await _wait_until(func() -> bool: return Enemy.flat_distance(walker.global_position, goal.global_position) < 2.2, 480), "wall on side %d: the walker finds the free side" % int(side))
		check(_stayed(stander, Vector3(0.0, 0.0, -2.0)), "wall on side %d: the stander keeps its post" % int(side))
		# The first run's stander stood where the second's stands: one of the two
		# flew up and out of the way (Q-12). Each run in a room of its own.
		_world.queue_free()
		await physics_frames(1)
	return true


func test_walker_squeezes_through_when_there_is_no_way_round() -> bool:
	_begin()
	# A passage 1.6 m wide with a stander in the middle: 0.4 m on each side of it.
	for side: float in [-1.0, 1.0]:
		_make_wall(Vector3(side * 1.3, 1.0, -2.0), Vector3(1.0, 2.0, 8.0))
	var goal := _make_goal(Vector3(0.0, 0.0, -12.0))
	var stander := _stander(CREEP_SCENE, Vector3(0.0, 0.0, -2.0))
	var walker := _spawn(CREEP_SCENE, Vector3(0.0, 0.0, 6.0), goal)
	await physics_frames(100)
	check(walker.global_position.z > -2.0, "control: after 1.7 s the walker is still held up by the stander, at z = %.1f" % walker.global_position.z)
	check(await _wait_until(func() -> bool: return Enemy.flat_distance(walker.global_position, goal.global_position) < 2.2, 480), "then it squeezes through and gets to its goal")
	check(_stayed(stander, Vector3(0.0, 0.0, -2.0)), "the stander was not moved")
	check(walker.collision_mask & Layers.ENEMY_BODY != 0, "past the stander the walker's body is solid for enemies again")
	check(walker.collision_mask & Layers.WORLD != 0, "and it never stopped being stopped by walls")
	check(absf(walker.global_position.x) < 0.9, "control: it stayed between the walls")
	return true


func test_brute_gets_out_of_a_pocket_between_a_pillar_and_a_stander() -> bool:
	_begin()
	# A corner with a pillar: a pillar, a stander 1 m from its corner, and a
	# route whose first turn is the very spot the stander stands on.
	var nav := _make_nav(Vector2(40.0, 40.0), [Rect2(2.0, 4.0, 2.0, 2.0)])
	var goal := _make_goal(Vector3(-10.0, 0.0, -12.0))
	var stander := _stander(CREEP_SCENE, Vector3(5.0, 0.0, 3.0))
	var walker := _spawn(BRUTE_SCENE, Vector3(5.0, 0.0, 5.0), goal, nav)
	# 23 m at 2.8 m/s is 8 s.
	check(await _wait_until(func() -> bool: return Enemy.flat_distance(walker.global_position, goal.global_position) < 3.2, 840), "the brute gets out and to its goal, it is at %s" % walker.global_position)
	check(_stayed(stander, Vector3(5.0, 0.0, 3.0)), "the stander was not moved")
	return true


func test_pack_passes_a_doorway_with_a_stander_beside_it() -> bool:
	_begin()
	# A wall with a doorway 4 m wide, and a stander standing in the opening.
	var nav := _make_nav(Vector2(40.0, 40.0), [Rect2(-20.0, -1.0, 18.0, 2.0), Rect2(2.0, -1.0, 18.0, 2.0)])
	var goal := _make_goal(Vector3(0.0, 0.0, -14.0))
	var stander := _stander(BRUTE_SCENE, Vector3(0.5, 0.0, 0.0))
	var pack: Array[Enemy] = []
	for i in 5:
		pack.append(_spawn(CREEP_SCENE, Vector3(-4.0 + float(i) * 2.0, 0.0, 10.0), goal, nav))
	# 24 m at 5.5 m/s is 4.4 s for one creep on an empty floor.
	var all_through := func() -> bool:
		for creep in pack:
			if creep.global_position.z > -3.0:
				return false
		return true
	check(await _wait_until(all_through, 420), "all five are through the doorway within 7 s")
	check(_stayed(stander, Vector3(0.5, 0.0, 0.0)), "the stander in the doorway was not moved")
	return true
