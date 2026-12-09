## Task 31.13 (rules §8ям.8): «Очередь». The circle on the open floor (1.5 m,
## clear of every obstacle and pit, 5 m from the hero's way in, reachable); its
## progress runs with the hero in it and no enemy, stands with an enemy in it,
## melts 0.5 s a second out of it; two enemies at most go for the circle, the
## rest on the hero (31.13c); the room's table, each wave only with the
## circle clear of enemies, none come round (31.13d/e) unless decree/queue_loop
## says so; all down, the rest x3; the boards' lines by its state; at 100 % «СЛЕДУЮЩИЙ»,
## the enemies left are gone with no kill and the room clears; the record keeps
## the time to it and the seconds the enemies held the circle. Its waves
## `decree/queue_density` 1.5 times as large as the same room's (31.13g).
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


## The real scene in `tier`'s first fighting room after room 1, the queue forced.
func _queue_room(seed: int = 31300, tier: int = 1) -> Decree:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	_knob(&"run/tiers", float(tier))
	if tier >= 2:
		_knob(&"run/start_tier", 2.0)
		MetaStore.reach_tier(2)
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


## The waves of the queue's room of `seed` on `tier` (lists of {role, elite}),
## `decree/queue_density` pinned to `density` when not negative; a scene of its
## own, gone after (the same draws each time).
func _queue_waves(seed: int, tier: int, density: float) -> Array:
	if density >= 0.0:
		_knob(&"decree/queue_density", density)
	var decree := await _queue_room(seed, tier)
	check(decree != null and decree.id == Decree.QUEUE, "control: tier %d the queue" % tier)
	var rows: Array = (_director.get(&"_room_waves") as Array).duplicate(true)
	_scene.get_parent().remove_child(_scene)
	_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	await physics_frames(2)
	return rows


## The roles of `rows` and how many of each.
func _roles(rows: Array) -> Dictionary:
	var out := {}
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			out[String(enemy["role"])] = int(out.get(String(enemy["role"]), 0)) + 1
	return out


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
	# 31.13c: off the hero only the takers, the rest on him as always.
	var takers: Array[Enemy] = decree.call(&"takers")
	for enemy in _waves().get_enemies():
		var e := enemy as Enemy
		if e != null and not QUEUE.LEFT_ALONE.has(e.role) and e.target != player:
			check(takers.has(e), "31.13c %s off the hero: one of the takers" % e.name)
	return true


## 31.13c (6b9dc46): at most decree/queue_takers 2 go for the circle - the third
## is not picked and is on the hero; one of the two killed, its place to the
## nearest to the circle.
func test_the_third_taker_is_not_picked() -> bool:
	_knob(&"decree/queue_sec", 600.0)
	var decree := await _queue_room(31302)
	if decree == null:
		check(false, "control: the queue")
		return true
	check_near(float(decree.call(&"knob", &"decree/queue_takers")), 2.0, "31.13c decree/queue_takers 2")
	var centre: Vector3 = decree.get(&"centre")
	var player := _player()
	var bounds := (_scene.get(&"arena") as Arena).layout.bounds().grow(-1.0)
	var far := Vector3(bounds.position.x if centre.x > bounds.get_center().x else bounds.end.x, 0.0, bounds.position.y if centre.z > bounds.get_center().y else bounds.end.y)
	player.set(&"control_enabled", false)
	var near: float = decree.call(&"knob", &"decree/queue_near")
	# Three melee ones or more far from the hero and walking.
	var candidates: Array[Enemy] = []
	for i in 30:
		player.teleport(far)
		await seconds(0.2)
		candidates.clear()
		for node in _waves().get_enemies():
			var e := node as Enemy
			if e != null and not QUEUE.RANGED.has(e.role) and not QUEUE.LEFT_ALONE.has(e.role) and not e.is_entering() \
					and Enemy.flat_distance(e.global_position, far) > near + 0.5:
				candidates.append(e)
		if candidates.size() >= 3:
			break
	if candidates.size() < 3:
		check(false, "control: three melee ones far from the hero (%d)" % candidates.size())
		return true
	await physics_frames(2)
	player.teleport(far)
	var takers: Array[Enemy] = decree.call(&"takers")
	check_eq(takers.size(), 2, "31.13c two take the circle")
	var on_hero := 0
	for e in candidates:
		if is_instance_valid(e) and not takers.has(e):
			on_hero += 1
			check(e.target == player, "31.13c the third (%s) is not picked: on the hero" % e.name)
		elif is_instance_valid(e):
			check(e.target == null, "31.13c a taker (%s) off the hero" % e.name)
	check(on_hero >= 1, "control: one not picked (%d)" % on_hero)
	# One of the two killed: its place to the nearest to the circle of the rest.
	var gone: Enemy = takers[0]
	var gone_id := gone.get_instance_id()
	var hit := HitInfo.new()
	hit.amount = 100000.0
	hit.true_damage = true
	gone.health.apply_hit(hit)
	await physics_frames(1)
	var nearest: Enemy = null
	var nearest_d := INF
	for node in _waves().get_enemies():
		var e := node as Enemy
		if e == null or e.get_instance_id() == gone_id or e == takers[1] or QUEUE.RANGED.has(e.role) or QUEUE.LEFT_ALONE.has(e.role) \
				or e.is_entering() or e.health == null or e.health.is_dead() or Enemy.flat_distance(e.global_position, player.global_position) <= near:
			continue
		var d := Vector2(e.global_position.x - centre.x, e.global_position.z - centre.z).length()
		if d < nearest_d:
			nearest = e
			nearest_d = d
	await physics_frames(1)
	var now: Array[Enemy] = decree.call(&"takers")
	check(not now.any(func(e: Enemy) -> bool: return e.get_instance_id() == gone_id), "31.13c the killed one is no taker")
	check(now.has(takers[1]), "31.13c the other keeps its place")
	if nearest != null:
		# The nearest a tick before, within a step of it (two all but as near).
		var taken: Enemy = null
		for e in now:
			if e != takers[1]:
				taken = e
		check(taken != null, "31.13c the killed one's place taken")
		if taken != null:
			var taken_d := Vector2(taken.global_position.x - centre.x, taken.global_position.z - centre.z).length()
			check(taken == nearest or taken_d <= nearest_d + 0.3, "31.13c its place to the nearest to the circle: %s at %.1f m, the nearest %s at %.1f m" % [taken.name, taken_d, nearest.name, nearest_d])
	check(now.size() <= 2, "31.13c still two at most (%d)" % now.size())
	return true


func test_the_waves_come_round_while_the_queue_waits() -> bool:
	_knob(&"decree/queue_sec", 600.0)
	_knob(&"tier/wave_timeout", 1.0)
	# 31.13e: by the knob only (the author's text, question 47).
	_knob(&"decree/queue_loop", 1.0)
	var decree := await _queue_room(31303)
	if decree == null:
		check(false, "control: the queue")
		return true
	check(bool(decree.call(&"loops")), "31.13e decree/queue_loop 1: the waves come round")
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
	# The table's own waves (31.13g's x1.5 has its test): at 1.5 the first wave is
	# not all in by 1.5 s, and its late ones keep 0.6 of it from going down.
	_knob(&"decree/queue_density", 1.0)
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
	check((decree.call(&"takers") as Array).is_empty(), "§8ям.8 held, nobody takes the circle")
	player.release_seized(far)
	await physics_frames(10)
	check(not (decree.call(&"takers") as Array).is_empty(), "control: let go and far, the circle taken again")
	return true


## 31.13d (rules 0cb86d2; dev3's measure on edaa6b4): on tier 2 the Queue loops
## no waves - after the room's table none come; all down, the rest of the
## progress runs decree/queue_finish_rate 3 times as fast in the clear circle,
## «СЛЕДУЮЩИЙ» comes and the room clears.
func test_tier_two_loops_no_waves_and_finishes_fast() -> bool:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	_knob(&"decree/queue_sec", 600.0)
	_knob(&"run/tiers", 2.0)
	_knob(&"run/start_tier", 2.0)
	MetaStore.reach_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 31306)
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
	var decree := _director.decree()
	if decree == null or decree.id != Decree.QUEUE or not Vector3(decree.get(&"centre")).is_finite():
		check(false, "control: the queue on tier 2 (%s)" % [decree.id if decree != null else &"none"])
		return true
	check_eq(_director.tier_number(), 2, "control: tier 2")
	check_near(float(decree.call(&"knob", &"decree/queue_finish_rate")), 3.0, "31.13d decree/queue_finish_rate 3")
	var waves := _waves()
	var table := waves.wave_count
	var centre: Vector3 = decree.get(&"centre")
	var player := _player()
	player.set(&"control_enabled", false)
	var bounds := (_scene.get(&"arena") as Arena).layout.bounds().grow(-1.0)
	var far := Vector3(bounds.position.x if centre.x > bounds.get_center().x else bounds.end.x, 0.0, bounds.position.y if centre.z > bounds.get_center().y else bounds.end.y)
	# Every one killed as it comes, the hero out of the circle: the table runs out.
	var until := 90.0
	while until > 0.0 and not bool(decree.call(&"all_down")):
		player.teleport(far)
		for node in waves.get_enemies():
			var e := node as Enemy
			if e != null and e.health != null and not e.health.is_dead():
				var hit := HitInfo.new()
				hit.amount = 100000.0
				hit.true_damage = true
				e.health.apply_hit(hit)
		await seconds(0.25)
		until -= 0.25
	check(bool(decree.call(&"all_down")), "control: the table's waves all down (wave %d of %d)" % [waves.wave_index + 1, waves.wave_count])
	await seconds(2.0)
	check_eq(waves.wave_count, table, "31.13d tier 2: after the table no wave comes round")
	check_eq(waves.alive_count(), 0, "31.13d tier 2: nobody comes")
	check(_director.state == RunDirector.State.FIGHT, "control: the room held by the queue")
	# The hero in the clear circle: 3 s of the queue a second.
	player.teleport(centre)
	await physics_frames(2)
	var from := float(decree.get(&"progress"))
	await seconds(1.0)
	player.teleport(centre)
	check_near(float(decree.get(&"progress")) - from, 3.0, "31.13d all down: the queue x3 in the clear circle", 0.2)
	# The rest of it: «СЛЕДУЮЩИЙ» and the room clears.
	_knob(&"decree/queue_sec", float(decree.get(&"progress")) + 1.5)
	var clear_until := 6.0
	while _director.state == RunDirector.State.FIGHT and clear_until > 0.0:
		player.teleport(centre)
		await seconds(0.25)
		clear_until -= 0.25
	check(bool(decree.get(&"done")) or _director.decree() == null, "31.13d the queue came")
	check(_director.state != RunDirector.State.FIGHT, "31.13d the room cleared")
	return true


## 31.13e (rules 4370a45; the critic on 39da06b: tier 1's Queue 110 s, 12
## waves): decree/queue_loop 0 by default - on tier 1 too no wave comes round;
## every one killed as it comes, the table runs out and all are down.
func test_tier_one_no_wave_comes_round_by_default() -> bool:
	_knob(&"decree/queue_sec", 600.0)
	var decree := await _queue_room(31302)
	if decree == null:
		check(false, "control: the queue")
		return true
	check_near(float(decree.call(&"knob", &"decree/queue_loop")), 0.0, "31.13e decree/queue_loop 0")
	check(not bool(decree.call(&"loops")), "31.13e tier 1: no wave comes round")
	var waves := _waves()
	var table := waves.wave_count
	var until := 60.0
	while until > 0.0 and not bool(decree.call(&"all_down")):
		for node in waves.get_enemies():
			var e := node as Enemy
			if e != null and e.health != null and not e.health.is_dead():
				var hit := HitInfo.new()
				hit.amount = 100000.0
				hit.true_damage = true
				e.health.apply_hit(hit)
		await seconds(0.25)
		until -= 0.25
	check(bool(decree.call(&"all_down")), "31.13e tier 1: the table's waves all down (wave %d of %d)" % [waves.wave_index + 1, waves.wave_count])
	await seconds(2.0)
	check_eq(waves.wave_count, table, "31.13e tier 1: after the table no wave comes round")
	check_eq(waves.alive_count(), 0, "31.13e tier 1: nobody comes")
	return true


## 31.13g (the author on the report: «в очереди спавнить врагов надо сильнее,
## кажется»): every wave of the Queue's room `decree/queue_density` 1.5 times
## as large as the same room's at 1 (the same seed: the same place, the same
## draws), on both tiers; no role of the room's mix lost.
func test_the_queue_s_waves_are_half_as_large_again() -> bool:
	check_near(float(QUEUE.KNOBS[&"decree/queue_density"]), 1.5, "§8ям.8 (31.13g) decree/queue_density 1.5 by default")
	for tier in [1, 2]:
		var plain: Array = await _queue_waves(31370 + tier, tier, 1.0)
		var dense: Array = await _queue_waves(31370 + tier, tier, -1.0)
		check(not plain.is_empty() and dense.size() == plain.size(), "control: tier %d the same room's waves: %d, %d" % [tier, plain.size(), dense.size()])
		var before := 0
		var after := 0
		for index in mini(plain.size(), dense.size()):
			var a := (plain[index] as Array).size()
			var b := (dense[index] as Array).size()
			before += a
			after += b
			check(absi(b - roundi(a * 1.5)) <= 1, "§8ям.8 (31.13g) tier %d wave %d: %d enemies against %d" % [tier, index + 1, b, a])
		check(absf(float(after) / float(maxi(before, 1)) - 1.5) <= 0.08, "§8ям.8 (31.13g) tier %d: %d enemies against %d in the same room" % [tier, after, before])
		var roles_before := _roles(plain)
		var roles_after := _roles(dense)
		for role: String in roles_before:
			check(roles_after.has(role), "tier %d: the room's %s still there (%s against %s)" % [tier, role, roles_after, roles_before])
	return true
