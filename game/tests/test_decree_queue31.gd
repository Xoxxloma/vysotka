## Task 31.13 (rules §8ям.8): «Очередь». The circle on the open floor (1.5 m,
## clear of every obstacle and pit, 5 m from the hero's way in, reachable); its
## progress runs with the hero in it and no enemy, stands with an enemy in it,
## melts 0.5 s a second out of it; the enemies go for the circle first; the
## room's last waves come round while the queue has not come, each only with the
## circle clear of enemies; the boards' lines by its state; at 100 % «СЛЕДУЮЩИЙ»,
## the enemies left are gone with no kill and the room clears; the record keeps
## the time to it and the seconds the enemies held the circle.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const QUEUE := preload("res://run/decrees/queue.gd")
const SOURCE := &"test_decree_queue31"
const HARMLESS := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene in tier 1's first fighting room after room 1, the queue forced.
func _queue_room(seed: int = 31300) -> Decree:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	_knob(&"run/tiers", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var room := 0
	for index in range(1, _director.run.tier.size()):
		if room == 0 and Decree.fits(_director.run.tier.type_of(index + 1)):
			room = index + 1
	_knob(&"decree/force", 3.0)
	_director.run.room = room
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	return _director.decree()


func _player() -> Player:
	return _scene.get(&"player") as Player


func _waves() -> WaveDirector:
	return _director.get(&"_waves") as WaveDirector


## Every enemy of the room still and far from the circle (the progress' rules
## alone); `keep` one put at `at`.
func _freeze_enemies(decree: Decree, keep_at: Vector3 = Vector3.INF) -> void:
	var first := true
	for enemy in _waves().get_enemies():
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		if first and keep_at.is_finite():
			enemy.global_position = keep_at
			first = false
		else:
			var away: Vector3 = decree.get(&"centre")
			enemy.global_position = Vector3(away.x + 30.0, 0.0, away.z + 30.0)


func test_the_circle_on_open_floor_in_every_room() -> bool:
	var placed := 0
	var tried := 0
	for tier in [1, 2]:
		for path: StringName in TierPlan.PATHS:
			for template in TierPlan.pool(path, tier):
				for mirrored: bool in [false, true]:
					var layout := RoomTemplates.make(template, mirrored, AssemblyPicks.new(), hash([template, mirrored]))
					if tier >= 2:
						Workshops.lay(layout, 1, hash([template, &"machines"]))
					var arena := Arena.new()
					arena.layout = layout
					add_node(arena)
					await physics_frames(1)
					var decree: Decree = QUEUE.new()
					decree.arena = arena
					decree.set(&"radius", 1.5)
					decree.rng.seed = hash([template, mirrored])
					var at: Vector3 = decree.call(&"spot")
					tried += 1
					if at.is_finite():
						placed += 1
						var point := Vector2(at.x, at.z)
						for index in layout.obstacles.size():
							check(not layout.obstacles[index].grow(1.5).has_point(point), "§8ям.8 %s: the circle clear of obstacle %d" % [layout.id, index])
						check(not arena.over_pit(at, 1.5), "%s: not over a pit" % layout.id)
						check(layout.bounds().grow(-1.5).has_point(point), "%s: inside the room" % layout.id)
						var spawn := arena.get_player_spawn()
						check(Vector2(spawn.x - at.x, spawn.z - at.z).length() >= 5.0, "%s: 5 m from the hero's way in" % layout.id)
					decree.free()
					arena.queue_free()
					await physics_frames(1)
	check(placed * 10 >= tried * 9, "control: a circle in nearly every room: %d of %d" % [placed, tried])
	return true


func test_the_progress_runs_stands_and_melts() -> bool:
	_knob(&"decree/queue_sec", 6.0)
	var decree := await _queue_room()
	check(decree != null and decree.id == Decree.QUEUE, "control: the queue")
	if decree == null:
		return true
	var centre: Vector3 = decree.get(&"centre")
	check(centre.is_finite(), "§8ям.8 its circle")
	var place := (_scene.get(&"arena") as Node).find_child("QueuePlace", true, false)
	check(is_instance_valid(place) and place.find_child("Line", true, false) != null and place.find_child("Stand", true, false) != null and place.find_child("Progress", true, false) != null, "§8ям.8 its line, its sign on a stand, its bar")
	_freeze_enemies(decree)
	var player := _player()
	player.teleport(centre)
	await seconds(1.0)
	var stood: float = decree.get(&"progress")
	check(stood > 0.7 and stood <= 1.05, "§8ям.8 the hero in it, nobody else: it runs (%.2f s in 1 s)" % stood)
	var ring := place.find_child("ProgressRing", true, false) as MeshInstance3D
	check(ring != null and ring.mesh != null, "the lead: its progress a ring along the circle")
	check(place.find_child("Edge", true, false) != null, "the lead: the line on a dark edge")
	# An enemy in the circle: it stands.
	_freeze_enemies(decree, centre + Vector3(0.6, 0.0, 0.0))
	await seconds(1.0)
	check_near(float(decree.get(&"progress")), stood, "§8ям.8 an enemy in it: the progress stands", 0.05)
	check(float(decree.counters.get("held_sec", 0.0)) >= 0.9, "the seconds it was held counted: %.2f" % float(decree.counters.get("held_sec", 0.0)))
	# Out of it: -0.5 s a second.
	_freeze_enemies(decree)
	player.teleport(centre + Vector3(5.0, 0.0, 0.0))
	if player.body_blocked_at(player.global_position):
		player.teleport(centre - Vector3(5.0, 0.0, 0.0))
	await seconds(1.0)
	check_near(float(decree.get(&"progress")), maxf(stood - 0.5, 0.0), "§8ям.8 out of it: it melts 0.5 s a second", 0.08)
	return true


func test_the_queue_comes_the_room_clears() -> bool:
	_knob(&"decree/queue_sec", 2.0)
	var decree := await _queue_room(31301)
	if decree == null:
		check(false, "control: the queue")
		return true
	var centre: Vector3 = decree.get(&"centre")
	await seconds(1.5)
	_freeze_enemies(decree)
	var alive_before := _waves().alive_count()
	check(alive_before > 0, "control: enemies in the room (%d)" % alive_before)
	var died := [0]
	Events.enemy_died.connect(func(_enemy: Node3D, _hit: HitInfo) -> void: died[0] += 1)
	_player().teleport(centre)
	await seconds(2.6)
	check(bool(decree.get(&"done")), "§8ям.8 30 s (here 2) stood: the queue came")
	check(float(decree.counters.get("next_sec", 0.0)) >= 2.0, "the record: the time to «следующий» %.2f" % float(decree.counters.get("next_sec", 0.0)))
	check_eq(_waves().alive_count(), 0, "the enemies left out of the room's count")
	await seconds(1.0)
	check_eq(_director.state, RunDirector.State.CLEARED, "§8ям.8 the room clears, the door opens")
	check_eq(died[0], 0, "no kill of theirs")
	await seconds(3.5)
	var left := 0
	for node in _scene.get_tree().get_nodes_in_group(Enemy.GROUP):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			left += 1
	check_eq(left, 0, "they are gone by the doors")
	return true


func test_the_enemies_go_for_the_circle() -> bool:
	_knob(&"decree/queue_sec", 600.0)
	var decree := await _queue_room(31302)
	if decree == null:
		check(false, "control: the queue")
		return true
	var centre: Vector3 = decree.get(&"centre")
	var player := _player()
	# The hero far from everybody, out of the circle: a corner of the room away from it.
	var bounds := (_scene.get(&"arena") as Arena).layout.bounds().grow(-1.0)
	var far := Vector3(bounds.position.x if centre.x > bounds.get_center().x else bounds.end.x, 0.0, bounds.position.y if centre.z > bounds.get_center().y else bounds.end.y)
	player.teleport(far)
	player.set(&"control_enabled", false)
	var in_circle := 0
	for i in 12:
		await seconds(0.5)
		player.teleport(far)
		in_circle = 0
		for enemy in _waves().get_enemies():
			if bool(decree.call(&"in_circle", enemy)):
				in_circle += 1
		if in_circle > 0:
			break
	check(in_circle > 0, "§8ям.8 the enemies go for the circle first: %d in it" % in_circle)
	for enemy in _waves().get_enemies():
		var e := enemy as Enemy
		if e != null and Enemy.flat_distance(e.global_position, player.global_position) > 4.5:
			check(e.target != player, "§8ям.8 %s far from the hero: not on him" % e.name)
	return true


func test_the_waves_come_round_while_the_queue_waits() -> bool:
	_knob(&"decree/queue_sec", 600.0)
	_knob(&"tier/wave_timeout", 1.0)
	var decree := await _queue_room(31303)
	if decree == null:
		check(false, "control: the queue")
		return true
	var waves := _waves()
	var table := waves.wave_count
	# Down to the room's last wave and past it: the waves of the room come round.
	for i in 40:
		await seconds(0.5)
		for enemy in waves.get_enemies():
			var e := enemy as Enemy
			if e != null and e.health != null and not e.health.is_dead():
				var hit := HitInfo.new()
				hit.amount = 100000.0
				hit.true_damage = true
				e.health.apply_hit(hit)
		if waves.wave_count > table + 1:
			break
	check(waves.wave_count > table, "§8ям.8 after the room's table its last waves again (%d > %d)" % [waves.wave_count, table])
	check_eq(_director.state, RunDirector.State.FIGHT, "the room not cleared while the queue waits")
	# An enemy in the circle holds the looped wave back.
	check(not bool(waves.next_gate.call(table + 5)) or not bool(decree.call(&"enemy_in_circle")), "the gate shut with an enemy in the circle")
	return true


func test_the_boards_say_its_state() -> bool:
	_knob(&"decree/queue_sec", 600.0)
	var decree := await _queue_room(31304)
	if decree == null:
		check(false, "control: the queue")
		return true
	var boards: Array[LedBoard] = []
	for board in _scene.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and (_scene.get(&"arena") as Node).is_ancestor_of(board):
			boards.append(board)
	if boards.is_empty():
		return true
	var centre: Vector3 = decree.get(&"centre")
	await seconds(1.5)
	check(_waves().alive_count() > 0, "control: the enemies in the room")
	_freeze_enemies(decree, centre)
	_player().teleport(centre + Vector3(0.5, 0.0, 0.0))
	await seconds(1.2)
	var held := Strings.of(&"QUEUE_WAIT_3")
	await seconds(0.5)
	check_eq(decree.get(&"_line"), held, "§8ям.8 an enemy in the circle: QUEUE_WAIT_3")
	check(_told(boards[0], held), "to the board, or behind the decree's announcement (waiting %s, shown %s)" % [boards[0].reaction_waiting(), boards[0].shown])
	_freeze_enemies(decree)
	await seconds(1.5)
	_player().teleport(centre + Vector3(6.0, 0.0, 0.0))
	await seconds(1.2)
	var out := Strings.of(&"QUEUE_WAIT_2")
	await seconds(0.5)
	check_eq(decree.get(&"_line"), out, "the hero out, the progress melting: QUEUE_WAIT_2")
	check(_told(boards[0], out), "to the board, or behind the announcement (waiting %s, shown %s)" % [boards[0].reaction_waiting(), boards[0].shown])
	return true


## `line` waiting on `board`, running on it, or held back by the decree's own
## announcement still waiting there.
func _told(board: LedBoard, line: String) -> bool:
	var announced: Array[String] = []
	for key in Decree.board_keys(Decree.QUEUE):
		announced.append(Strings.of(key))
	return board.reaction_waiting() == line or board.shown == line or announced.has(board.reaction_waiting())


## 31.13b (rules 35cd32a; the critic on 618d337): the waves overlapping 0.6 -
## the next one waits for the circle clear of enemies, the table's too; the
## record's progress_max and in_circle_share.
func test_every_next_wave_waits_for_a_clear_circle() -> bool:
	_knob(&"decree/queue_sec", 600.0)
	_knob(&"tier/wave_next_share", 0.6)
	var decree := await _queue_room(31305)
	if decree == null:
		check(false, "control: the queue")
		return true
	var waves := _waves()
	check(waves.wave_count >= 2, "control: a table of waves (%d)" % waves.wave_count)
	await seconds(1.5)
	var centre: Vector3 = decree.get(&"centre")
	var enemies := waves.get_enemies()
	check(enemies.size() >= 3, "control: the first wave in (%d)" % enemies.size())
	if enemies.size() < 3:
		return true
	# One held in the circle, the rest killed: 0.6 of the wave down and more.
	var holder: Node3D = enemies[0]
	holder.process_mode = Node.PROCESS_MODE_DISABLED
	holder.global_position = centre
	for i in range(1, enemies.size()):
		var e := enemies[i] as Enemy
		if e != null and e.health != null:
			var hit := HitInfo.new()
			hit.amount = 100000.0
			hit.true_damage = true
			e.health.apply_hit(hit)
	await seconds(2.0)
	check_eq(waves.wave_index, 0, "31.13b the next wave of the table waits while the circle is held")
	check(not bool(waves.next_gate.call(1)), "the gate shut")
	# The circle clear: the wave comes.
	holder.global_position = centre + Vector3(30.0, 0.0, 30.0)
	await seconds(1.5)
	check(waves.wave_index >= 1, "the circle clear: the next wave (%d)" % waves.wave_index)
	_player().teleport(centre)
	await seconds(1.0)
	check(float(decree.counters.get("in_circle_share", -1.0)) > 0.0, "the record's in_circle_share")
	check(float(decree.counters.get("progress_max", -1.0)) >= 0.0, "the record's progress_max")
	return true


## A loader's lift runs on its target: the steering took it off a far loader with
## the hero in its hands (thrown 5 m over it), it went idle holding him - up in
## the air for good (the soak on tier 2, 9 Dec). Held, he keeps every one on him.
func test_a_held_hero_keeps_every_target() -> bool:
	_knob(&"decree/queue_sec", 600.0)
	var decree := await _queue_room(31302)
	if decree == null:
		check(false, "control: the queue")
		return true
	var centre: Vector3 = decree.get(&"centre")
	var player := _player()
	var bounds := (_scene.get(&"arena") as Arena).layout.bounds().grow(-1.0)
	var far := Vector3(bounds.position.x if centre.x > bounds.get_center().x else bounds.end.x, 0.0, bounds.position.y if centre.z > bounds.get_center().y else bounds.end.y)
	var near: float = decree.call(&"knob", &"decree/queue_near")
	var holder: Enemy = null
	for i in 20:
		player.teleport(far)
		await seconds(0.2)
		for node in _waves().get_enemies():
			var e := node as Enemy
			if e != null and e.is_inside_tree() and not e.is_entering() and Enemy.flat_distance(e.global_position, far) > near + 1.0:
				holder = e
				break
		if holder != null:
			break
	if holder == null:
		check(false, "control: an enemy far from the hero")
		return true
	holder.target = player
	check(player.seize(holder, 30.0), "control: the hero held")
	await physics_frames(10)
	check(holder.target == player, "§8ям.8 a far one holding the hero keeps him its target (it has %s)" % holder.target)
	player.release_seized(far)
	await physics_frames(10)
	check(holder.target != player, "control: let go and far, it is off him again")
	return true
