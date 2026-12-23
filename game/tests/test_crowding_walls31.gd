## A shock-worker coming in at «Уплотнение»'s small shop's vent must not end inside the far wall.
## The mechanism (tier 2's eight seeds, the decree in every room): one coming in by
## a way held up in its mouth, the next by that way stepped out on top of it and
## pushed it back into the wall; there it stayed - the wall's guard
## (Enemy._out_of_walls) never moves one not yet seen on free floor. Now the next
## at a way waits for its spot (WaveDirector, waves/way_mouth.gd); as it comes in
## the walls win; one come in by a way has stood on the floor.
## And the crowding's small rooms, both tiers, plain and mirrored: no enemy's
## middle within 0.2 m of a wall twice running (the bot's ENEMYCHECK).
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const AUDIT := preload("res://tests/qa/qa_room_audit.gd")
const SOURCE := &"test_crowding_walls31"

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


## The bot's mechanism (tier 2's eight seeds with the decree in every room): one
## held up in a way's mouth (a body before it), the next by that way stepped out
## on top of it ENTRY_STAGGER later and pushed it back into the wall. Through a
## WaveDirector: a creep standing a metre before a vent's spot, three sent by that
## vent, the stander gone at 2 s. Each steps out with no body on its spot (WayMouth:
## the next waits), no one's middle within 0.2 m of the wall two looks running
## (the bot's ENEMYCHECK), all three in by 6 s.
func test_the_next_by_a_way_waits_for_its_mouth() -> bool:
	var layout := RoomLayout.new()
	layout.id = &"mouth_room"
	layout.size = Vector2(16.0, 12.0)
	layout.player_spawn = Vector2(0.0, 4.0)
	layout.entry_points = PackedVector2Array([Vector2(0.0, -6.0)])
	layout.entry_kinds = [RoomLayout.ENTRY_VENT] as Array[StringName]
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, 4.5)
	add_node(player)
	await physics_frames(2)
	player.health.invulnerable = true
	var ways: Array[Dictionary] = arena.entry_points()
	check_eq(ways.size(), 1, "control: one way")
	var north := -layout.size.y * 0.5
	var spot: Vector3 = ways[0]["at"]
	var stander := _enemy(arena, CREEP_SCENE, spot + (ways[0]["inward"] as Vector3) * 1.0)
	var waves := WaveDirector.new()
	add_node(waves)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# One empty wave: the room fights (none at all is cleared at once); kept fighting.
	waves.start([WaveDef.new()] as Array[WaveDef], arena, player, rng)
	waves.clear_gate = func() -> bool: return false
	var on_top: Array[String] = []
	var on_spawning := func(enemy: Node3D, _seconds: float) -> void:
		for other: Node in arena.get_tree().get_nodes_in_group(Groups.ENEMIES):
			if other != enemy and other is Enemy and not (other as Enemy).health.is_dead():
				var apart := Flat.distance((other as Enemy).global_position, enemy.global_position)
				if apart < (other as Enemy).body_radius:
					on_top.append("%.2f m from %s" % [apart, other.name])
	Events.enemy_spawning.connect(on_spawning)
	waves.send_in([CREEP_SCENE, CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], [] as Array[StringName], true)
	var once := {}
	var inside: Array[String] = []
	for look in 12:
		await seconds(0.5)
		if look == 3 and is_instance_valid(stander):
			stander.queue_free()
		for node: Node in arena.get_tree().get_nodes_in_group(Groups.ENEMIES):
			var enemy := node as Enemy
			if enemy == null or enemy.health.is_dead():
				continue
			var off := enemy.global_position.z - north
			if off >= 0.2:
				once.erase(enemy)
			elif once.has(enemy):
				inside.append("%s %.2f m off the wall at %.1f s" % [enemy.name, off, (look + 1) * 0.5])
				once.erase(enemy)
			else:
				once[enemy] = true
	Events.enemy_spawning.disconnect(on_spawning)
	var came := waves.get_enemies().filter(func(e: Node) -> bool: return is_instance_valid(e) and not (e as Enemy).is_entering())
	check_eq(came.size(), 3, "control: all three in")
	check(on_top.is_empty(), "31.12e each stepped out on a free spot: %s" % ", ".join(on_top))
	check(inside.is_empty(), "31.12e no one in the wall two looks running: %s" % ", ".join(inside))
	waves.stop()
	return true


func _enemy(arena: Arena, scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, arena.nav)
	enemy.position = at
	add_node(enemy)
	return enemy


func test_the_crush_in_the_small_rooms_leaves_no_one_in_a_wall() -> bool:
	_knob(&"decree/force", float(Decree.ORDER.find(Decree.CROWDING) + 1))
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"player/max_hp", 100000.0)
	var seen := {}
	var inside: Array[String] = []
	var rooms := 0
	var crushed := [0]
	for tier: int in [1, 2]:
		for path: StringName in [RoomTemplates.PATH_FLATS, RoomTemplates.PATH_STAIRS]:
			for seed: int in range(1, 7):
				var wanted := RoomTemplates.SmallRooms.places(path, tier)
				if wanted.all(func(id: StringName) -> bool: return seen.has("%s plain" % id) and seen.has("%s mirrored" % id)):
					break
				await _run(tier, seed)
				for room in _director.plan().size():
					if not Decree.fits(_director.plan().type_of(room + 1)) or room + 1 < 2:
						continue
					_director.run.path = path
					_director.run.room = room + 1
					_director.start_room()
					await physics_frames(3)
					var decree := _director.decree()
					if decree == null or decree.id != Decree.CROWDING:
						continue
					var info := _director.room_info()
					var name := "%s %s" % [info.template, "mirrored" if info.mirrored else "plain"]
					if seen.has(name):
						continue
					seen[name] = true
					rooms += 1
					await _watch(name, inside, crushed)
					break
				_close()
	check(rooms >= 6, "control: the small rooms watched: %d" % rooms)
	check(int(crushed[0]) >= rooms - 1, "control: the tenants came in (the crush) in %d of %d" % [crushed[0], rooms])
	check(inside.is_empty(), "31.12e no enemy in a wall twice running: %s" % ", ".join(inside.slice(0, 10)))
	return true


func _run(tier: int, seed: int) -> void:
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)


## The hero by the far wall, untouchable; every half second each enemy's middle
## against the walls (as the bot: twice running), and each one in for two seconds
## killed - the waves go on, the second one and the crush come (up to 60 s).
func _watch(name: String, inside: Array[String], crushed: Array) -> void:
	var arena := _scene.get(&"arena") as Arena
	var player := _scene.get(&"player") as Player
	var waves := _director.ctx.waves as WaveDirector
	var decree := _director.decree()
	player.health.invulnerable = true
	player.teleport(arena.to_global(Vector3(-2.0, 0.0, -arena.layout.size.y * 0.5 + 1.6)))
	var once := {}
	var in_for := {}
	for look in 120:
		await seconds(0.5)
		if _director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			if not is_instance_valid(enemy) or not (enemy is Enemy):
				continue
			if (enemy as CollisionObject3D).collision_layer == 0:
				continue
			var at := (enemy as Node3D).global_position
			var by: String = AUDIT.body_at(arena, at, 0.2, 1)
			var id := enemy.get_instance_id()
			if by.is_empty():
				once.erase(id)
			elif once.has(id):
				inside.append("%s: %s at %s by %s" % [name, enemy.get(&"role"), at.snappedf(0.1), by])
				once.erase(id)
			else:
				once[id] = true
			if (enemy as Enemy).is_entering():
				continue
			in_for[id] = int(in_for.get(id, 0)) + 1
			if int(in_for[id]) > 4 and not once.has(id):
				(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
	if decree != null and decree.get(&"sent") != null and int(decree.get(&"sent")) > 0:
		crushed[0] += 1
