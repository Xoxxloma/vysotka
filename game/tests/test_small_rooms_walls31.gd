## Task 31.12c (the critic's T0 on 0e899af: seed 6, room 2.8 t2_small_shop
## mirrored, the hero at (11.4, -3.7) - beyond the east wall of a room 20 wide -
## 300 s, fourteen enemies inside out of his reach). In each of «Уплотнение»'s
## small rooms, both tiers, plain and mirrored, built by the director as a run
## builds them (their props, kits and assemblies too): a dash at each wall every
## metre along it and at each way in, at `player/dash_through` as the game has
## it - he stays inside the room and stands free.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_small_rooms_walls31"
## The dash's start this far in from the wall it runs at; the spots along it.
const FROM_WALL := 1.4
const STEP := 1.0

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func test_a_dash_at_every_wall_and_way_of_the_small_rooms_stays_inside() -> bool:
	_knob(&"decree/force", float(Decree.ORDER.find(Decree.CROWDING) + 1))
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"player/dash_cooldown", 0.0)
	_knob(&"player/max_hp", 100000.0)
	var seen := {}
	var out: Array[String] = []
	var dashes := [0]
	for tier: int in [1, 2]:
		for path: StringName in [RoomTemplates.PATH_FLATS, RoomTemplates.PATH_STAIRS]:
			for seed: int in range(1, 9):
				var wanted := RoomTemplates.SmallRooms.places(path, tier)
				if wanted.all(func(id: StringName) -> bool: return seen.has("%s plain" % id) and seen.has("%s mirrored" % id)):
					break
				await _run(tier, seed)
				for room in _director.run.tier.size():
					if not Decree.fits(_director.run.tier.type_of(room + 1)) or room + 1 < 2:
						continue
					_director.run.path = path
					_director.run.room = room + 1
					_director.call(&"_start_tier_room")
					await physics_frames(3)
					var decree := _director.decree()
					if decree == null or decree.id != Decree.CROWDING:
						continue
					var info := _director.room_info()
					var name := "%s %s" % [info.get("template", &"?"), "mirrored" if info.get("mirrored", false) else "plain"]
					if seen.has(name):
						continue
					seen[name] = true
					await _dash_at_the_walls(name, out, dashes)
					break
				_close()
	for tier: int in [1, 2]:
		for path: StringName in [RoomTemplates.PATH_FLATS, RoomTemplates.PATH_STAIRS]:
			for id: StringName in RoomTemplates.SmallRooms.places(path, tier):
				for side: String in ["plain", "mirrored"]:
					check(seen.has("%s %s" % [id, side]), "control: %s %s walked" % [id, side])
	check(int(dashes[0]) > 200, "control: the dashes run: %d" % dashes[0])
	check(out.is_empty(), "31.12c every dash at a wall or a way kept him inside, free: %s" % ", ".join(out.slice(0, 12)))
	return true


## The real scene on `tier`, by `seed`.
func _run(tier: int, seed: int) -> void:
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")


## The room's enemies gone; from each free spot FROM_WALL off a wall (every
## STEP along it) and off each way in, a dash straight at it: where he ends.
func _dash_at_the_walls(name: String, out: Array[String], dashes: Array) -> void:
	var waves := _director.get(&"_waves") as WaveDirector
	waves.stop()
	var arena := _scene.get(&"arena") as Arena
	var player := _scene.get(&"player") as Player
	var half := arena.layout.size * 0.5
	var starts: Array = []
	for wall: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var along := Vector2(absf(wall.y), absf(wall.x))
		var length := half.x if along.x > 0.5 else half.y
		var t := -length + 0.8
		while t <= length - 0.8:
			var at := Vector2(wall.x * (half.x - FROM_WALL), wall.y * (half.y - FROM_WALL)) + along * t
			starts.append([at, wall])
			t += STEP
	for index in arena.layout.entry_points.size():
		var way: Vector2 = arena.layout.entry_points[index]
		var inward := arena.layout.inward_normal(way)
		starts.append([way + inward * FROM_WALL, -inward])
	for start: Array in starts:
		var at: Vector2 = start[0]
		var wall: Vector2 = start[1]
		var spot := arena.to_global(Vector3(at.x, 0.0, at.y))
		if player.body_blocked_at(spot) or arena.over_pit(spot):
			continue
		player.teleport(spot)
		await physics_frames(2)
		if not player.dash_toward(arena.global_basis * Vector3(wall.x, 0.0, wall.y)):
			continue
		dashes[0] += 1
		for i in 60:
			await physics_frames(1)
			if not player.is_dashing():
				break
		await physics_frames(3)
		var local := arena.to_local(player.global_position)
		if absf(local.x) >= half.x or absf(local.z) >= half.y or player.body_blocked_at(player.global_position):
			out.append("%s from %s at %s: %s" % [name, at.snappedf(0.1), wall, Vector2(local.x, local.z).snappedf(0.01)])
