## The author's plan 26, A3's night bot (seed 6, room 2.8 of tier 2: a
## shock-worker pressed into the west wall, the run stuck): no body of an enemy
## stays in a wall - its middle in one, or its body pressed in deeper than
## Enemy.WALL_PRESS, it is put back on its nav's nearest open point; a step off a
## stacked body (_unstack) never takes it into a wall; a shock-worker's growth
## is its look's, never its body's.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SHOCK_SCENE := preload("res://enemies/shock.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")
const SOURCE := &"test_walls26"
## The room 24 x 18: its west wall's face at x = -12.
const WEST := -12.0

var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _room() -> void:
	var layout := RoomLayout.new()
	layout.id = &"walls26_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 4.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	# Standing: no walk of their own, no target.
	Tuning.add_modifier(SOURCE, &"creep/speed", Tuning.Op.SET, 0.0)


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, _arena.nav)
	enemy.position = at
	add_node(enemy)
	return enemy


func _physics(frames: int) -> void:
	await physics_frames(frames)


## How far its middle stands in from the west wall's face.
func _in_from_wall(enemy: Enemy) -> float:
	return enemy.global_position.x - WEST


func test_a_middle_in_the_wall_is_put_back() -> bool:
	_room()
	await _physics(2)
	var lines: Array[Dictionary] = []
	var on_line := func(_enemy: Node3D, info: Dictionary) -> void: lines.append(info)
	Events.enemy_unstuck.connect(on_line)
	# On free floor first, then into the wall (as a push would).
	var enemy := _enemy(CREEP_SCENE, Vector3(WEST + 2.0, 0.0, 0.0))
	await _physics(14)
	enemy.global_position = Vector3(WEST - 0.6, 0.0, 0.0)
	await _physics(30)
	Events.enemy_unstuck.disconnect(on_line)
	check(_in_from_wall(enemy) >= enemy.body_radius - Enemy.WALL_PRESS, "out of the wall: its middle %.2f m in from the face" % _in_from_wall(enemy))
	check(enemy.wall_rescues >= 1, "put back by the guard (%d)" % enemy.wall_rescues)
	check(not lines.is_empty(), "the put-back told (Events.enemy_unstuck: the run's log)")
	if not lines.is_empty():
		var info: Dictionary = lines[0]
		for key: String in ["who", "from", "to", "why", "depth", "push_max", "thrown", "held", "stunned", "entering", "press_max", "went"]:
			check(info.has(key), "its line says %s: %s" % [key, info])
		check(str(info.get("who", "")).begins_with("Creep"), "who: %s" % info.get("who"))
		check(float(info.get("depth", 0.0)) > 0.3, "how deep: %s" % info.get("depth"))
	return true


func test_a_body_pressed_into_the_wall_is_put_back() -> bool:
	_room()
	await _physics(2)
	# As the night bot found it: its middle 0.2 m from the face, a 0.4 m body - 0.2 m in.
	var enemy := _enemy(CREEP_SCENE, Vector3(WEST + 2.0, 0.0, 0.0))
	await _physics(14)
	enemy.global_position = Vector3(WEST + 0.2, 0.0, 0.0)
	await _physics(40)
	check(_in_from_wall(enemy) >= enemy.body_radius - Enemy.WALL_PRESS, "its body out of the wall: %.2f m in from the face" % _in_from_wall(enemy))
	return true


func test_at_a_wall_under_a_pushing_neighbour() -> bool:
	_room()
	await _physics(2)
	# Two on one spot at the wall (the step off each other, _unstack) and pressing each other.
	var near := Vector3(WEST + 0.42, 0.0, 0.0)
	var one := _enemy(CREEP_SCENE, near)
	var two := _enemy(CREEP_SCENE, near)
	var three := _enemy(CREEP_SCENE, near + Vector3(0.3, 0.0, 0.0))
	# Pressed into the wall at most a guard's two looks (Enemy.WALL_CHECK_FRAMES each) running.
	var longest := 0
	var running := {}
	for frame in 120:
		await _physics(1)
		for enemy: Enemy in [one, two, three]:
			var pressed := _in_from_wall(enemy) < enemy.body_radius - Enemy.WALL_PRESS - 0.02
			running[enemy] = int(running.get(enemy, 0)) + 1 if pressed else 0
			longest = maxi(longest, int(running[enemy]))
	check(longest <= Enemy.WALL_CHECK_FRAMES * 2 + 2, "none left pressed into the wall: %d frames at most" % longest)
	for enemy: Enemy in [one, two, three]:
		check(_in_from_wall(enemy) >= enemy.body_radius - Enemy.WALL_PRESS, "%s out of it at the end: %.2f" % [enemy.name, _in_from_wall(enemy)])
	return true


func test_a_shock_worker_grown_at_the_wall() -> bool:
	_room()
	await _physics(2)
	var shock := _enemy(SHOCK_SCENE, Vector3(WEST + 0.42, 0.0, 0.0)) as Shock
	var shape: CapsuleShape3D = null
	for child in shock.get_children():
		if child is CollisionShape3D and (child as CollisionShape3D).shape is CapsuleShape3D:
			shape = (child as CollisionShape3D).shape
	var radius := shape.radius if shape != null else -1.0
	shock.lived = 1000.0
	await _physics(30)
	check(shock.growth_share() >= 0.999, "control: grown to its cap")
	check(shape != null and is_equal_approx(shape.radius, radius), "its body's shape not grown: %.2f" % radius)
	check(_in_from_wall(shock) >= shock.body_radius - Enemy.WALL_PRESS, "not into the wall: %.2f m in" % _in_from_wall(shock))
	return true


## The lead (QA's trace of seed 6, R-55): no pit - a drop, the shaft, a hatch -
## leaves a pocket: a wall or a thing of the room across from its edge stands
## against it (under WEDGE.x: no body gets in) or a way off it (BOT_GAP and
## more); corner to corner, or with a mass between them, is no pocket. Every form of both tiers, the boss's
## arena, both ways round, on SEEDS of the assemblies.
const WEDGE := Vector2(0.3, 0.8)
const BOT_GAP := 1.6
const SEEDS: Array[int] = [0, 1, 2, 3, 4]


func test_no_pit_leaves_a_pocket() -> bool:
	var ids: Array[StringName] = []
	ids.append_array(RoomTemplates.IDS)
	ids.append(RoomTemplates.TIER_BOSS)
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not ids.has(id):
				ids.append(id)
	var pockets: Array[String] = []
	var checked := 0
	for id in ids:
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, null, seed)
				var pits: Array[Rect2] = []
				pits.append_array(layout.drops)
				pits.append_array(layout.hatches)
				if layout.has_shaft():
					pits.append(layout.shaft)
				var name := "%s%s seed %d" % [id, " (mirrored)" if mirrored else "", seed]
				var near: Array[Rect2] = Assemblies.walls_of(layout)
				near.append_array(layout.obstacles)
				near.append_array(layout.blocks)
				for pit in pits:
					checked += 1
					for solid in near:
						var gap := Assemblies.facing_gap(pit, solid)
						if gap >= WEDGE.x and gap < BOT_GAP and not Assemblies.shielded(pit, solid, near) and pockets.size() < 200:
							var index := layout.obstacles.find(solid)
							var what := String(layout.obstacle_kind(index)) if index >= 0 else "a wall"
							pockets.append("%s: pit %s %.2f m off %s %s" % [name, pit, gap, what, solid])
	check(checked > 50, "control: pits looked at: %d" % checked)
	check(pockets.is_empty(), "no pit leaves a pocket: %d
%s" % [pockets.size(), "
".join(pockets)])
	for line in pockets:
		print("      " + line)
	return true


## The critic on 0890207: one the game sets in a thing of its own (the Host on
## his stage, an obstacle of the studio's) is never put back - its place.
func test_one_set_in_a_thing_by_the_game_keeps_its_place() -> bool:
	var layout := RoomLayout.new()
	layout.id = &"walls26_stage"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 4.0)
	layout.obstacles = [Rect2(-2.0, -8.0, 4.0, 3.0)] as Array[Rect2]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	Tuning.add_modifier(SOURCE, &"creep/speed", Tuning.Op.SET, 0.0)
	await _physics(2)
	var on_stage := Vector3(0.0, 0.0, -6.5)
	var enemy := _enemy(CREEP_SCENE, on_stage)
	await _physics(40)
	# (Its body may be moved by the physics; the guard never takes it.)
	check_eq(enemy.wall_rescues, 0, "the guard never put it back")
	return true


## The lead: a fused grown into a machine (its body into the machine's side from
## its first frame, §8т.2) is never put back either - it never stood free.
func test_a_fused_grown_into_its_machine_keeps_its_place() -> bool:
	var layout := RoomLayout.new()
	layout.id = &"walls26_machine"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 4.0)
	# The machine; the fused's middle 0.3 m off its side - its 0.4 m body in it.
	layout.obstacles = [Rect2(-2.0, -8.0, 4.0, 2.0)] as Array[Rect2]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	await _physics(2)
	var fused := _enemy(FUSED_SCENE, Vector3(0.0, 0.0, -5.7))
	await _physics(40)
	check_eq(fused.wall_rescues, 0, "the guard never put it back")
	return true


## QA's seed 6 (a loader pressed 7 cm into the wall as it came in): a way's spot
## is EntryPoint.DEPTH off the wall - a body wider than that starts its own
## radius in, never pressed into the wall it comes through.
func test_a_wide_body_comes_in_clear_of_the_wall() -> bool:
	_room()
	await _physics(2)
	var loader := LOADER_SCENE.instantiate() as Enemy
	loader.setup(null, _arena.nav)
	loader.position = Vector3(WEST + EntryPoint.DEPTH, 0.0, 0.0)
	add_node(loader)
	await _physics(1)
	check(loader.body_radius > EntryPoint.DEPTH, "control: a loader wider than the way's depth: %.2f" % loader.body_radius)
	loader.enter_from({"at": Vector3(WEST + EntryPoint.DEPTH, 0.0, 0.0), "inward": Vector3.RIGHT}, 1.0)
	check(_in_from_wall(loader) >= loader.body_radius + Enemy.ENTRY_CLEAR - 0.01, "it starts clear of the wall: %.2f m in" % _in_from_wall(loader))
	await _physics(70)
	check_eq(loader.wall_rescues, 0, "never put back")
	return true


## The night bot's seed 48 (SCRIPT ERROR: argument 3 previously freed in
## _slam_into_wall): who pushed it is gone before it meets the wall - the slam
## counts all the same (its damage, its stun, Events.wall_slammed), of no one.
func test_a_slam_whose_pusher_is_gone() -> bool:
	for kind: StringName in [HitInfo.KIND_MELEE, HitInfo.KIND_AREA]:
		_room()
		await _physics(2)
		var slams: Array[HitInfo] = []
		var on_slam := func(_enemy: Node3D, hit: HitInfo) -> void: slams.append(hit)
		Events.wall_slammed.connect(on_slam)
		var enemy := _enemy(CREEP_SCENE, Vector3(WEST + 2.0, 0.0, 0.0))
		await _physics(3)
		var pusher := Node3D.new()
		add_node(pusher)
		var speed := enemy.tune(&"enemy/wall_slam_speed") * 3.0
		enemy.hurtbox.take_hit(HitInfo.make(0.1, kind, pusher, Vector3.LEFT, speed))
		pusher.free()
		await _physics(40)
		Events.wall_slammed.disconnect(on_slam)
		check_eq(slams.size(), 1, "%s: the slam counted" % kind)
		if not slams.is_empty():
			check(slams[0].source == null, "%s: of no one" % kind)
		# §8яш.1: the wall's 30+ kills a creep of 30 - it may be gone already.
		if is_instance_valid(enemy):
			enemy.queue_free()
		_arena.queue_free()
		await _physics(2)
	return true


## QA's seed 46 (room 2.7): a fused put back off its machine (why pressed, its
## body against the machine after looks that found it free). Grown into its
## machine it never moves (§8т.2): free first and then pressed, it keeps its place.
func test_a_fused_pressed_after_standing_free_keeps_its_place() -> bool:
	_room()
	await _physics(2)
	var fused := _enemy(FUSED_SCENE, Vector3(WEST + 2.0, 0.0, 0.0))
	await _physics(14)
	var pressed := Vector3(WEST + 0.2, 0.0, 0.0)
	fused.global_position = pressed
	await _physics(40)
	check_eq(fused.wall_rescues, 0, "the guard never put it back")
	check(Enemy.flat_distance(fused.global_position, pressed) < 0.3, "at its place still: %s" % fused.global_position)
	return true


## QA's trace of seed 204 (room 2.8, a horde): the fused moved 1.17 m in a run, its
## speed nil - its own move_and_slide pushing it out of a loader and a body pressed
## into it. Rooted (Enemy.rooted) it takes no step: those go out of it, it stays.
func test_a_body_pressed_into_a_fused_moves_not_it() -> bool:
	_room()
	await _physics(2)
	var spot := Vector3(0.0, 0.0, -2.0)
	var fused := _enemy(FUSED_SCENE, spot)
	await _physics(3)
	check(fused.rooted, "control: the fused is rooted")
	var creep := _enemy(CREEP_SCENE, spot + Vector3(0.3, 0.0, 0.0))
	var loader := _enemy(LOADER_SCENE, spot + Vector3(-0.2, 0.0, 0.4))
	await _physics(40)
	check(Enemy.flat_distance(fused.global_position, spot) < 0.01, "the fused at its spot: %.3f m off" % Enemy.flat_distance(fused.global_position, spot))
	check(Enemy.flat_distance(creep.global_position, spot) > fused.body_radius + creep.body_radius - 0.1, "the creep out of it: %.2f m apart" % Enemy.flat_distance(creep.global_position, spot))
	check(Enemy.flat_distance(loader.global_position, spot) > fused.body_radius + loader.body_radius - 0.1, "the loader out of it: %.2f m apart" % Enemy.flat_distance(loader.global_position, spot))
	return true


## The lead (QA's doubled seeds: loaders pressed 7-11 cm put 0.5-0.6 m off, a
## nav cell's step): a body pressed 0.1 m in goes out the least way - no more
## than 0.15 m - and clear of the wall.
func test_a_body_pressed_in_a_little_goes_out_a_little() -> bool:
	_room()
	await _physics(2)
	var enemy := _enemy(CREEP_SCENE, Vector3(WEST + 2.0, 0.0, 0.0))
	await _physics(14)
	var pressed := Vector3(WEST + enemy.body_radius - 0.1, 0.0, 0.0)
	enemy.global_position = pressed
	# Its two looks at once, no physics frame between (none of its own push out).
	var rescued := false
	for look in 2:
		enemy._wall_check = Enemy.WALL_CHECK_FRAMES
		rescued = enemy._out_of_walls() or rescued
	check(rescued, "put out by the guard")
	var moved := Enemy.flat_distance(enemy.global_position, pressed)
	check(moved <= 0.15, "the least way: %.3f m" % moved)
	check(_in_from_wall(enemy) >= enemy.body_radius - 0.005, "clear of the wall: %.3f m in" % _in_from_wall(enemy))
	return true


## QA's seed 102 (the roof's 3.1): put out 0.1 m, the loader stood back on its
## spot and was pressed again, 10 times in 3 s. Pressed again on the same spot
## within a second: put back by the nav's cell - off its spot, once.
func test_pressed_again_on_the_spot_goes_further() -> bool:
	_room()
	await _physics(2)
	var enemy := _enemy(CREEP_SCENE, Vector3(WEST + 2.0, 0.0, 0.0))
	await _physics(14)
	var pressed := Vector3(WEST + enemy.body_radius - 0.1, 0.0, 0.0)
	var moves: Array[float] = []
	for time in 2:
		enemy.global_position = pressed
		for look in 2:
			enemy._wall_check = Enemy.WALL_CHECK_FRAMES
			enemy._out_of_walls()
		moves.append(Enemy.flat_distance(enemy.global_position, pressed))
		await _physics(5)
	check(moves[0] <= 0.15, "the first time the least way: %.3f m" % moves[0])
	check(moves[1] >= RoomNav.CELL * 0.5, "back on its spot, the nav's cell: %.3f m" % moves[1])
	check(_in_from_wall(enemy) >= enemy.body_radius - Enemy.WALL_PRESS, "clear of the wall: %.3f m in" % _in_from_wall(enemy))
	return true


## The lead (QA's seeds 197, 204, 102: bodies pressed into a machine or a wall by
## a neighbour in them and a push): the walls win - a body at the wall with
## another pressed into it does not go into the wall deeper than WALL_PRESS,
## the frames before the guard's two looks.
func test_a_neighbour_pressed_in_does_not_put_it_into_the_wall() -> bool:
	_room()
	await _physics(2)
	var at_wall := _enemy(CREEP_SCENE, Vector3(WEST + 2.0, 0.0, 0.0))
	await _physics(3)
	at_wall.global_position = Vector3(WEST + at_wall.body_radius + 0.01, 0.0, 0.0)
	var neighbour := _enemy(CREEP_SCENE, at_wall.global_position + Vector3(0.3, 0.0, 0.0))
	var deepest := 0.0
	for frame in 10:
		await _physics(1)
		deepest = maxf(deepest, at_wall.body_radius - _in_from_wall(at_wall))
	check(deepest <= Enemy.WALL_PRESS, "no deeper than %.2f into the wall: %.3f m" % [Enemy.WALL_PRESS, deepest])
	check(Enemy.flat_distance(neighbour.global_position, at_wall.global_position) > 0.5, "control: they part (%.2f m)" % Enemy.flat_distance(neighbour.global_position, at_wall.global_position))
	return true
