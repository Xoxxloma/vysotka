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


## The lead (QA's trace of seed 6): no pit - a drop, the shaft, a hatch - stands
## off a wall by a gap a body is pressed into (a body 0.8 m wide: from WEDGE.x a
## body gets in, under WEDGE.y it does not fit - the stairwell's 0.5 m held the
## shock-worker). Every form of both tiers, the boss's arena, both ways round.
## The gaps to the room's things (their assemblies by the run's picks) and the
## soak bot's 0.8-1.6 m (R-55) are printed - the generator's (A4).
const WEDGE := Vector2(0.3, 0.8)
const BOT_GAP := 1.6


func test_no_pit_leaves_a_pocket_by_a_wall() -> bool:
	var ids: Array[StringName] = []
	ids.append_array(RoomTemplates.IDS)
	ids.append(RoomTemplates.TIER_BOSS)
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not ids.has(id):
				ids.append(id)
	var pockets: Array[String] = []
	var told: Array[String] = []
	var checked := 0
	for id in ids:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var pits: Array[Rect2] = []
			pits.append_array(layout.drops)
			pits.append_array(layout.hatches)
			if layout.has_shaft():
				pits.append(layout.shaft)
			var name := "%s%s" % [id, " (mirrored)" if mirrored else ""]
			for pit in pits:
				checked += 1
				var room := layout.bounds()
				for gap: float in [pit.position.x - room.position.x, room.end.x - pit.end.x, pit.position.y - room.position.y, room.end.y - pit.end.y]:
					if gap > WEDGE.x and gap < WEDGE.y:
						pockets.append("%s: pit %s %.2f m off a wall" % [name, pit, gap])
					elif gap >= WEDGE.y and gap < BOT_GAP:
						told.append("%s: pit %s %.2f m off a wall" % [name, pit, gap])
				for index in layout.obstacles.size():
					var thing := layout.obstacles[index]
					var dx := maxf(thing.position.x - pit.end.x, pit.position.x - thing.end.x)
					var dz := maxf(thing.position.y - pit.end.y, pit.position.y - thing.end.y)
					var gap := dx if dz < 0.0 else (dz if dx < 0.0 else -1.0)
					if gap > WEDGE.x and gap < BOT_GAP:
						told.append("%s: pit %s %.2f m off %s %s" % [name, pit, gap, layout.obstacle_kind(index), thing])
	check(checked > 10, "control: pits looked at: %d" % checked)
	check(pockets.is_empty(), "no pit leaves a pocket by a wall: %d
%s" % [pockets.size(), "
".join(pockets)])
	print("    pits off a wall or a thing by %.1f-%.1f m (the generator's, R-55): %d" % [WEDGE.x, BOT_GAP, told.size()])
	for line in told:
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
