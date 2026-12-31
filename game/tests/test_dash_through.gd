## Rules §8г.9-11: the dash goes through enemies, walls stop it; ended inside an enemy he stands
## on the nearest free point (ahead first); the dash strike lunges toward the aim; §8г.10's
## autotest finds no stuck in a crowd.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
## The length of a dash (rules §1.2): 3.5 m.
const LENGTH := 3.5
const START := Vector3(0.0, 0.0, 4.0)


func cleanup() -> void:
	Tuning.remove_modifiers(DashCheck.SOURCE)
	super.cleanup()


func _arena(obstacles: Array[Rect2] = []) -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"dash_room"
	layout.size = Vector2(24.0, 16.0)
	layout.player_spawn = Vector2(0.0, 4.0)
	layout.obstacles = obstacles
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _player(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(at)
	return player


## A real enemy that stands: its own body on its own layer, nothing of its mind.
## Disabled, a body leaves the physics unless it is told to keep it.
func _enemy(scene: PackedScene, at: Vector3) -> Node3D:
	var enemy := scene.instantiate() as CollisionObject3D
	enemy.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	add_node(enemy)
	enemy.global_position = at
	return enemy


## Dashes along `direction` and waits for its end: where the dash left him,
## before any step of the walk. False when it did not start.
func _dash(player: Player, direction: Vector3) -> bool:
	await physics_frames(2)
	if not player.dash_toward(direction):
		return false
	for i in 60:
		await physics_frames(1)
		if not player.is_dashing():
			return true
	return false


func test_the_dash_is_three_and_a_half_metres_in_a_fifth_of_a_second() -> bool:
	check_near(Player.TUNING_DEFAULTS[&"player/dash_duration"], 0.2, "§8г.13 player/dash_duration 0.2 (was 0.16)")
	check_near(Player.TUNING_DEFAULTS[&"player/dash_speed"], 17.5, "§8г.13 player/dash_speed 17.5 (was 22)")
	check_near(Player.TUNING_DEFAULTS[&"player/dash_speed"] * Player.TUNING_DEFAULTS[&"player/dash_duration"], LENGTH, "§1.2 the same 3.5 m")
	return true


## Rules §8г.14: the end of a dash is told once (the click of his appearance).
func test_the_end_of_a_dash_is_told_once() -> bool:
	_arena()
	var player := _player(START)
	var ended: Array[int] = [0]
	var count := func() -> void: ended[0] += 1
	Events.player_dash_ended.connect(count)
	check(await _dash(player, Vector3.FORWARD), "the dash ran")
	await physics_frames(3)
	Events.player_dash_ended.disconnect(count)
	check_eq(ended[0], 1, "§8г.14 once, at its end")
	return true


func test_the_dash_goes_through_a_creep_and_a_brute() -> bool:
	_arena()
	for scene: PackedScene in [CREEP_SCENE, BRUTE_SCENE]:
		var player := _player(START)
		var enemy := _enemy(scene, START + Vector3(0.0, 0.0, -1.8))
		check(await _dash(player, Vector3.FORWARD), "the dash ran")
		check_near(player.global_position.z, START.z - LENGTH, "§8г.9 through the %s, the whole length" % enemy.name, 0.05)
		check_near(player.global_position.x, 0.0, "straight on", 0.02)
		check(not player.body_blocked_at(player.global_position), "and out of it")
		player.queue_free()
		enemy.queue_free()
		await physics_frames(2)
	return true


## Live creeps in the way are not shoved out of his body and do not ride the dash with him.
func test_live_creeps_in_the_way_stay_where_they_stand() -> bool:
	_arena()
	Tuning.add_modifier(&"test", &"creep/speed", Tuning.Op.SET, 0.0)
	var player := _player(START)
	var creeps: Array[Node3D] = []
	# Apart enough not to part by themselves; the last one where the dash ends.
	for z: float in [3.0, 2.0, START.z - LENGTH]:
		var creep := CREEP_SCENE.instantiate() as Node3D
		add_node(creep)
		creep.global_position = Vector3(0.0, 0.0, z)
		creeps.append(creep)
	await physics_frames(20)
	var before: Array[Vector3] = []
	for creep in creeps:
		before.append(creep.global_position)
	check(await _dash(player, Vector3.FORWARD), "the dash ran")
	var at := player.global_position
	var last := creeps[creeps.size() - 1].global_position
	await physics_frames(2)
	for i in creeps.size():
		var moved := Flat.distance(creeps[i].global_position, before[i])
		check(moved < 0.15, "§8г.9 creep %d not shoved by the dash: %.2f m" % [i + 1, moved])
	check(not player.body_blocked_at(at), "out of the last one: %s" % at.snappedf(0.01))
	check(at.z < last.z - 0.7 and at.z > last.z - 1.0, "§8г.9 just past it, ahead: z %.2f, the creep at %.2f" % [at.z, last.z])
	Tuning.remove_modifiers(&"test")
	return true


## Runs a callable each physics tick after the nodes added before it.
class AfterProbe:
	extends Node

	var on_tick: Callable

	func _physics_process(_delta: float) -> void:
		on_tick.call()


## A creep runs into him in the tick the dash ends, after his own step, while his body is off
## its sight. The tick it comes back he steps out again, his body off a tick more: the creep
## is not shoved, he is out of it.
func test_a_creep_got_into_him_as_the_dash_ends() -> bool:
	_arena()
	Tuning.add_modifier(&"test", &"creep/speed", Tuning.Op.SET, 0.0)
	var player := _player(START)
	var creep := CREEP_SCENE.instantiate() as Node3D
	add_node(creep)
	creep.global_position = Vector3(4.0, 0.0, -4.0)
	var put: Array[Vector3] = [Vector3.INF]
	var was: Array[bool] = [false]
	var probe := AfterProbe.new()
	probe.on_tick = func() -> void:
		if was[0] and not player.is_dashing() and not put[0].is_finite():
			creep.global_position = player.global_position + Vector3(0.15, 0.0, 0.0)
			put[0] = creep.global_position
		was[0] = player.is_dashing()
	add_node(probe)
	await physics_frames(10)
	check(player.dash_toward(Vector3.FORWARD), "the dash")
	for i in 30:
		await physics_frames(1)
	check(put[0].is_finite(), "control: the creep came into him as the dash ended")
	check(not player.body_blocked_at(player.global_position), "§8г.9 out of the creep: %s" % player.global_position.snappedf(0.01))
	check(Flat.distance(creep.global_position, put[0]) < 0.15, "§8г.9 the creep not shoved: %.2f m" % Flat.distance(creep.global_position, put[0]))
	check(player.collision_layer & Layers.PLAYER_BODY != 0, "his body back in the enemies' sight")
	Tuning.remove_modifiers(&"test")
	return true


func test_a_dash_ended_inside_a_creep_steps_out_ahead() -> bool:
	_arena()
	var player := _player(START)
	var end := START + Vector3(0.0, 0.0, -LENGTH)
	var creep := _enemy(CREEP_SCENE, end)
	check(await _dash(player, Vector3.FORWARD), "the dash ran")
	var at := player.global_position
	check(not player.body_blocked_at(at), "§8г.9 not inside the creep: %s" % at.snappedf(0.01))
	check(at.z < creep.global_position.z - 0.7, "§8г.9 ahead along the dash, past the creep: z %.2f" % at.z)
	check(at.z > creep.global_position.z - 1.0, "the nearest free point, not further: z %.2f" % at.z)
	check_near(at.x, 0.0, "on the dash's line", 0.02)
	return true


## Ahead of him a wall right behind the creep: the nearest free point round him.
func test_with_nothing_free_ahead_he_stands_on_the_nearest_free_point() -> bool:
	_arena([Rect2(-4.0, -3.0, 8.0, 2.75)] as Array[Rect2])
	var player := _player(START)
	var end := START + Vector3(0.0, 0.0, -LENGTH)
	var creep := _enemy(CREEP_SCENE, end)
	check(await _dash(player, Vector3.FORWARD), "the dash ran")
	var at := player.global_position
	check(not player.body_blocked_at(at), "§8г.9 not inside the creep or the wall: %s" % at.snappedf(0.01))
	var off := Flat.distance(at, creep.global_position)
	check(off > 0.7 and off < 1.0, "§8г.9 the nearest free point round him: %.2f m off" % off)
	check(at.z > -0.25 + 0.35, "this side of the wall, not through it: z %.2f" % at.z)
	return true


## A thin wall right past the creep, free floor behind it: the free point is
## this side of the wall, never through it.
func test_the_step_out_never_goes_through_a_wall() -> bool:
	var arena := _arena([Rect2(-4.0, -0.7, 8.0, 0.2)] as Array[Rect2])
	# §8ял.4 (в): the dash passes all but walls and columns, so a wall of the room's kind.
	arena.layout.obstacle_kinds = [PlaceRooms.WALL] as Array[StringName]
	var player := _player(START)
	var end := START + Vector3(0.0, 0.0, -LENGTH)
	var creep := _enemy(CREEP_SCENE, end)
	check(await _dash(player, Vector3.FORWARD), "the dash ran")
	var at := player.global_position
	check(not player.body_blocked_at(at), "§8г.9 out of the creep: %s" % at.snappedf(0.01))
	check(at.z > -0.5, "§8г.9 this side of the wall, not past it: z %.2f" % at.z)
	check(Flat.distance(at, creep.global_position) < 1.0, "the nearest free point round him")
	return true


## Red while a point behind the room's outer wall passed for a free one: pressed into the wall, he was put out of the room.
func test_the_step_out_of_an_outer_wall_is_into_the_room() -> bool:
	var arena := _arena()
	var player := _player(START)
	var half := arena.layout.size * 0.5
	for wall: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		for along: Vector3 in [wall, -wall, Vector3.ZERO]:
			await physics_frames(1)
			player.global_position = Vector3(wall.x * (half.x + 0.2), 0.0, wall.z * (half.y + 0.2))
			check(player.body_blocked_at(player.global_position), "control: in the wall %s" % wall)
			player.step_out(along)
			var at := player.global_position
			check(absf(at.x) < half.x and absf(at.z) < half.y and not player.body_blocked_at(at), "§8г.9 out of the wall %s along %s into the room: %s" % [wall, along, at.snappedf(0.01)])
	return true


func test_walls_and_props_still_stop_the_dash() -> bool:
	_arena([Rect2(-4.0, -1.0, 8.0, 1.0)] as Array[Rect2])
	var player := _player(START)
	check(await _dash(player, Vector3.FORWARD), "the dash ran")
	check(player.global_position.z > 0.3, "§8г.9 a prop stops the dash: z %.2f" % player.global_position.z)
	check(not player.body_blocked_at(player.global_position), "and he is not in it")
	return true


## §8г.11: through the creep, then the lunge turns back on it - toward the aim.
func test_the_strike_out_of_a_dash_lunges_toward_the_aim() -> bool:
	_arena()
	var player := _player(START)
	await physics_frames(2)
	player.set_aim_override(Vector3.RIGHT)
	var fists := player.weapon_mount.get_node(^"Fists") as Fists
	check(player.dash_toward(Vector3.FORWARD), "the dash ran")
	await physics_frames(2)
	fists.press()
	var ended_z := INF
	for i in 60:
		await physics_frames(1)
		if not player.is_dashing():
			ended_z = player.global_position.z
			break
	for i in 30:
		await physics_frames(1)
		if not player.is_lunging() and not fists.is_dash_striking():
			break
	check_near(ended_z, START.z - LENGTH, "the dash went its length")
	var lunge := fists.tune(&"player/dash_strike_lunge")
	check_near(player.global_position.x, lunge, "§8г.11 the lunge went toward the aim, %.1f m" % lunge, 0.1)
	check_near(player.global_position.z, ended_z, "not along the dash", 0.1)
	return true


## §8г.10: a hundred random dashes in a crowd and among props, no stuck; after
## it nothing of the check is left.
func test_a_hundred_dashes_in_a_crowd_never_stick() -> bool:
	var props: Array[Rect2] = [
		# A corner between two props, two props with a slot between, one by itself.
		Rect2(-4.5, -4.5, 2.5, 0.8), Rect2(-4.5, -3.7, 0.8, 2.0),
		Rect2(2.5, -1.0, 1.2, 1.2), Rect2(2.5, 0.6, 1.2, 1.2),
		Rect2(-1.0, 3.5, 2.0, 1.0),
	]
	var arena := _arena(props)
	var home := Vector3(0.0, 0.0, -0.5)
	var player := _player(home)
	await physics_frames(2)
	var report: Dictionary = await DashCheck.new().run(player, DashCheck.COUNT, 7)
	check_eq(int(report["dashes"]), DashCheck.COUNT, "§8г.10 a hundred dashes")
	check(int(report["crowd"]) >= DashCheck.CROWD - 2, "§8г.10 in a crowd: %d bodies round him" % int(report["crowd"]))
	check_eq(int(report["skipped"]), 0, "every one started")
	check_eq(int(report["stuck"]), 0, "§8г.10 not one stuck: %s" % report["text"])
	await physics_frames(2)
	var left := arena.find_children("DashCheckCrowd*", "", true, false)
	check_eq(left.size(), 0, "the crowd is gone")
	check(not Tuning.has_modifiers(&"player/dash_cooldown"), "the dash recharges as before")
	check(Flat.distance(player.global_position, home) < 0.01, "he is back where he stood")
	return true


## The F1 button's call: the report in the panel's note.
func test_the_panel_runs_the_check() -> bool:
	_arena()
	var player := _player(Vector3.ZERO)
	var hud := DebugHud.new()
	add_node(hud)
	await physics_frames(2)
	var report: Dictionary = await hud.run_dash_check(5)
	check_eq(int(report.get("dashes", 0)), 5, "§8г.10 the panel ran it")
	check(hud.note_text().begins_with("Автотест рывка: 5 рывков, застреваний 0"), "the report in the note: %s" % hud.note_text())
	check(not hud.is_dash_check_running(), "and it is over")
	check(player.is_inside_tree(), "the hero is still here")
	return true


## The autotest sees a stuck hero: inside a body. Checked at once where he is
## put: a tick of the physics would push him out of it.
func test_the_check_tells_a_stuck_hero() -> bool:
	_arena([Rect2(-1.0, -1.0, 2.0, 2.0)] as Array[Rect2])
	var creep := _enemy(CREEP_SCENE, Vector3(5.0, 0.0, -5.0))
	var player := _player(Vector3(5.0, 0.0, 5.0))
	await physics_frames(2)
	var check_run := DashCheck.new()
	check_eq(check_run._stuck(player), "", "control: free on the open floor")
	player.global_position = Vector3(0.0, 0.0, 0.0)
	var in_prop := check_run._stuck(player)
	check(not in_prop.is_empty(), "§8г.10 inside a prop: stuck (%s)" % in_prop)
	player.global_position = creep.global_position
	var in_creep := check_run._stuck(player)
	check(in_creep.contains(creep.name), "§8г.10 inside a creep: stuck, named (%s)" % in_creep)
	return true
