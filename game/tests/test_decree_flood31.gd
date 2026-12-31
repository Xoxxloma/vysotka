## Rules §8ям.9 «Затопление»: water over the floor but 3-5 dry islands; in it the run of the hero and the
## enemies ×`decree/flood_slow`, his dashes back at `decree/flood_water_recharge` of their pace (an island fills
## none at once); «Разрядник» hits every enemy in the water; waves come by the islands; the record keeps it.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const FLOOD := preload("res://run/decrees/flood.gd")
## The room audit: a body at a point by the arena's own physics.
const AUDIT := preload("res://tests/qa/qa_room_audit.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const SOURCE := &"test_decree_flood31"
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


## The real scene, tier 2's first fighting room after its first, the flood forced.
func _flood_room(seed: int = 31400) -> FLOOD:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	_knob(&"run/tiers", 2.0)
	_knob(&"run/start_tier", 2.0)
	MetaStore.reach_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var room := 0
	for index in range(1, _director.plan().size()):
		if room == 0 and Decree.fits(_director.plan().type_of(index + 1)):
			room = index + 1
	_knob(&"decree/force", float(Decree.in_order().find(&"flood") + 1))
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)
	return _director.decree() as FLOOD


func _waves() -> WaveDirector:
	return _director.ctx.waves as WaveDirector


func _player() -> Player:
	return _scene.get(&"player") as Player


## A point of the room's open floor in the water, his body free there.
func _wet_point(decree: FLOOD, player: Player) -> Vector3:
	var bounds := (_scene.get(&"arena") as Arena).layout.bounds().grow(-1.5)
	for i in 200:
		var at := Vector3(lerpf(bounds.position.x, bounds.end.x, fposmod(i * 0.37, 1.0)), 0.0, lerpf(bounds.position.y, bounds.end.y, fposmod(i * 0.61, 1.0)))
		if decree.in_water(at) and not player.body_blocked_at(at):
			return at
	return Vector3.INF


## His charges all spent, the next one not begun.
func _spend(player: Player) -> void:
	player.set(&"_dash_charges", 0)
	player.set(&"_dash_recharge", 0.0)


func test_the_islands_in_every_room() -> bool:
	var rooms := 0
	var laid := 0
	for path: StringName in Tiers.PATHS:
		for template in TierPlan.pool(path, 2):
			for mirrored: bool in [false, true]:
				var layout := RoomTemplates.make(template, mirrored, AssemblyPicks.new(), hash([template, mirrored]))
				Workshops.lay(layout, 1, hash([template, &"machines"]))
				var arena := Arena.new()
				arena.layout = layout
				add_node(arena)
				await physics_frames(1)
				var decree: FLOOD = FLOOD.new()
				decree.arena = arena
				decree.rng.seed = hash([template, mirrored])
				var islands: Array[Rect2] = decree.lay_islands()
				rooms += 1
				if islands.size() >= 3:
					laid += 1
				check(islands.size() <= 5, "§8ям.9 %s: 3-5 islands (%d)" % [layout.id, islands.size()])
				for i in islands.size():
					var rect := islands[i]
					check(is_equal_approx(rect.size.x, 2.5) and is_equal_approx(rect.size.y, 2.5), "%s: an island ~2.5 m" % layout.id)
					check(layout.bounds().encloses(rect), "%s: inside the room" % layout.id)
					for other in layout.obstacles:
						check(not rect.intersects(other), "%s: island %d clear of things" % [layout.id, i])
					check(not arena.over_pit(Vector3(rect.get_center().x, 0.0, rect.get_center().y), 0.5), "%s: not over a pit" % layout.id)
					for j in range(i + 1, islands.size()):
						check(rect.get_center().distance_to(islands[j].get_center()) >= 3.99, "%s: islands apart" % layout.id)
				decree.free()
				arena.queue_free()
				await physics_frames(1)
	check(laid * 10 >= rooms * 9, "control: 3+ islands in nearly every room of tier 2: %d of %d" % [laid, rooms])
	return true


## Every spawn point by an island in every room of tier 2, plain and mirrored, on three
## draws each, stands clear of every body by a loader's 0.65 m (the arena's own
## physics), not over a pit.
func test_the_spawn_points_by_the_islands_stand_free() -> bool:
	var rooms := 0
	var spots := 0
	for path: StringName in Tiers.PATHS:
		for template in TierPlan.pool(path, 2):
			for mirrored: bool in [false, true]:
				for draw in 3:
					var layout := RoomTemplates.make(template, mirrored, AssemblyPicks.new(), hash([template, mirrored, draw]))
					Workshops.lay(layout, 1, hash([template, &"machines", draw]))
					var arena := Arena.new()
					arena.layout = layout
					add_node(arena)
					await physics_frames(2)
					var decree: FLOOD = FLOOD.new()
					decree.arena = arena
					decree.rng.seed = hash([template, mirrored, draw])
					decree.islands = decree.lay_islands()
					rooms += 1
					for at: Vector3 in decree.spawn_spots():
						spots += 1
						var by: String = AUDIT.body_at(arena, at, 0.65)
						check(by.is_empty(), "§8ям.9 (31.14c) %s%s draw %d: a spawn point by an island at (%.1f, %.1f) inside %s" % [layout.id, " mirrored" if mirrored else "", draw, at.x, at.z, by])
						check(not arena.over_pit(at, 0.6), "%s: a spawn point not over a pit" % layout.id)
					decree.free()
					arena.queue_free()
					await physics_frames(1)
	check(spots >= rooms * 4, "control: the islands' spawn points left - %d in %d rooms" % [spots, rooms])
	return true


func test_the_water_slows_the_run() -> bool:
	var decree := await _flood_room()
	check(decree != null and decree.id == &"flood", "control: the flood")
	if decree == null:
		return true
	var islands: Array[Rect2] = decree.islands
	check(islands.size() >= 3, "§8ям.9 its islands: %d" % islands.size())
	check(is_instance_valid((_scene.get(&"arena") as Node).find_child("Water", true, false)), "the water's plane")
	var player := _player()
	var base := Tuning.base(&"player/speed", 7.0)
	# In the water.
	var wet := _wet_point(decree, player)
	player.teleport(wet)
	await physics_frames(3)
	check_near(Tuning.f(&"player/speed", 0.0), base * 0.8, "§8ям.9 in the water: his run ×0.8")
	var dry := Vector3(islands[0].get_center().x, 0.0, islands[0].get_center().y)
	player.teleport(dry)
	await physics_frames(3)
	check_near(Tuning.f(&"player/speed", 0.0), base, "on an island: as always")
	for node in _waves().get_enemies():
		var enemy := node as Enemy
		if enemy != null:
			var expected := 0.8 if decree.in_water(enemy.global_position) else 1.0
			check_near(enemy.floor_pace, expected, "§8ям.9 %s's walk in the same water" % enemy.name)
	await physics_frames(30)
	check(float(decree.counters.get("island_share", -1.0)) > 0.0, "the record: his share of time on the islands")
	# Its end: all as it was.
	Tuning.remove_modifiers(SOURCE)
	_director.run.room += 1
	_director.start_room()
	await physics_frames(3)
	check_near(Tuning.f(&"player/speed", 0.0), base, "ended: his run as always")
	return true


## Rules §8ям.9: in the water a charge comes back at ×0.25 of its pace; the room over, at the usual pace
## again. An island fills none at once (test_flood51).
func test_the_water_recharges_at_a_quarter() -> bool:
	_knob(&"player/dash_charges", 2.0)
	var decree := await _flood_room()
	check(decree != null and decree.id == &"flood", "control: the flood")
	if decree == null:
		return true
	check_near(float(FLOOD.KNOBS[&"decree/flood_water_recharge"]), 0.25, "§8ям.9 (45) the water's pace ×0.25 by default")
	# The enemies stood still: none pushes him onto an island while he waits.
	_waves().process_mode = Node.PROCESS_MODE_DISABLED
	for node in _waves().get_enemies():
		(node as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var player := _player()
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	var cooldown := Tuning.f(&"player/dash_cooldown", 0.6)
	var wet := _wet_point(decree, player)
	check(wet.is_finite(), "control: a point in the water")
	player.teleport(wet)
	await physics_frames(2)
	check_eq(player.get_max_dash_charges(), 2, "control: two charges")
	_spend(player)
	await physics_frames(roundi(1.0 / tick))
	var share := player.dash_recharge_share()
	check_near(share, 0.25 / cooldown, "§8ям.9 (45) in the water a charge comes back at ×0.25: %.3f of it in 1 s (%.3f at the usual pace)" % [share, 1.0 / cooldown], 0.03)
	check_eq(player.get_dash_charges(), 0, "none back in 1 s")
	await physics_frames(roundi((cooldown / 0.25 - 1.0) / tick) + 3)
	check(decree.in_water(player.global_position), "control: in the water all along")
	check_eq(player.get_dash_charges(), 1, "§8ям.9 (45) one back in the water after %.1f s (×4 of %.1f s)" % [cooldown / 0.25, cooldown])
	# The room over: the usual pace (the flood no longer forced).
	_waves().process_mode = Node.PROCESS_MODE_INHERIT
	Tuning.remove_modifiers(SOURCE)
	_director.run.room += 1
	_director.start_room()
	await physics_frames(3)
	check(_director.decree() == null or _director.decree().id != &"flood", "control: no flood in the next room")
	_spend(player)
	await physics_frames(roundi(cooldown / tick) + 3)
	check_eq(player.get_dash_charges(), 1, "ended: a charge back after %.1f s as always" % cooldown)
	return true


## §8ям.9 (§8ям «Потоп»: «урон звена цепи»): «Разрядник» strikes every enemy in the water by a
## link of its chain - its module's number with all its factors: its level's ×module/level_damage_l3 at level 3.
## Its bolt itself reaches nobody here (module/chain/first_range 0): what they lose is the water's; how far from the
## hero it does is the next test's (module/chain/limit).
func test_the_arrester_hits_the_water() -> bool:
	var decree := await _flood_room(31401)
	if decree == null:
		check(false, "control: the flood")
		return true
	_knob(&"module/chain/first_range", 0.0)
	_knob(&"module/chain/limit", 1000.0)
	await seconds(1.5)
	var wet: Array[Enemy] = []
	var dry: Array[Enemy] = []
	for node in _waves().get_enemies():
		var enemy := node as Enemy
		if enemy == null or enemy.health == null:
			continue
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		# Never killed by the casts here: each loss whole.
		enemy.health.max_hp = 100000.0
		enemy.health.hp = 100000.0
		if decree.in_water(enemy.global_position):
			wet.append(enemy)
		else:
			dry.append(enemy)
	# One of them on an island for the check.
	var islands: Array[Rect2] = decree.islands
	if dry.is_empty() and wet.size() >= 2:
		var moved: Enemy = wet.pop_back()
		moved.global_position = Vector3(islands[0].get_center().x, 0.0, islands[0].get_center().y)
		dry.append(moved)
	check(not wet.is_empty(), "control: enemies in the water")
	var effects := _scene.get(&"effects") as ModuleEffects
	var drum := _scene.get(&"drum") as DrumController
	LoopDrum.lay(drum, [&"chain"])
	var link := Tuning.f(&"module/chain/damage", ModuleDb.PRESET_TUNING[&"module/chain/damage"]) * PlayerDamage.scale() * ShooterEffects.damage_scale(&"chain")
	var all: Array[Enemy] = []
	all.append_array(wet)
	all.append_array(dry)
	var losses := _cast_chain(effects, all)
	for enemy in wet:
		check_near(float(losses[enemy]), link, "§8ям «Потоп» level 1: %s in the water takes a link of the chain" % enemy.name, 0.01)
	for enemy in dry:
		check_near(float(losses[enemy]), 0.0, "§8ям.9 %s on an island: not by the water" % enemy.name)
	check(float(decree.counters.get("chain_hits", 0.0)) >= wet.size(), "the record: its hits")
	while drum.drum.level_of(&"chain") < 3:
		check(drum.drum.raise_level(&"chain", 3), "control: «Разрядник» a level up")
	losses = _cast_chain(effects, wet)
	var top: float = ModuleEffects.LEVELS.tuned(&"module/level_damage_l3")
	for enemy in wet:
		check_near(float(losses[enemy]), link * top, "§8яу.56 level 3: %s takes the link ×%.2f" % [enemy.name, top], 0.01)
	return true


## The water carries the current no farther from the hero than the chain itself goes: 10 m (module/chain/limit).
func test_the_water_carries_the_current_near_the_hero() -> bool:
	var decree := await _flood_room(31401)
	if decree == null:
		check(false, "control: the flood")
		return true
	_knob(&"module/chain/first_range", 0.0)
	await seconds(1.5)
	var hero := _player().global_position
	var two: Array[Enemy] = []
	for node in _waves().get_enemies():
		var enemy := node as Enemy
		if enemy != null and enemy.health != null and two.size() < 2:
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
			enemy.health.max_hp = 100000.0
			enemy.health.hp = 100000.0
			two.append(enemy)
	check_eq(two.size(), 2, "control: two enemies")
	if two.size() < 2:
		return true
	two[0].global_position = _wet_at(decree, hero, 7.5, 9.5)
	two[1].global_position = _wet_at(decree, hero, 10.5, 40.0)
	check(two[0].global_position.is_finite() and two[1].global_position.is_finite(), "control: water near and far")
	LoopDrum.lay(_scene.get(&"drum") as DrumController, [&"chain"])
	var losses := _cast_chain(_scene.get(&"effects") as ModuleEffects, two)
	check(float(losses[two[0]]) > 0.0, "in the water within 10 m: struck")
	check_near(float(losses[two[1]]), 0.0, "in the water past 10 m: not")
	return true


## A point of the water from `least` to `most` m of `hero`, in the room; INF - none.
func _wet_at(decree: FLOOD, hero: Vector3, least: float, most: float) -> Vector3:
	var bounds := (_scene.get(&"arena") as Arena).layout.bounds().grow(-1.0)
	for x in range(ceili(bounds.position.x), floori(bounds.end.x)):
		for z in range(ceili(bounds.position.y), floori(bounds.end.y)):
			var at := Vector3(x, 0.0, z)
			var far := Vector2(at.x - hero.x, at.z - hero.z).length()
			if far >= least and far <= most and decree.in_water(at):
				return at
	return Vector3.INF


## «Разрядник» cast by the hero's effects as the drum casts it: what each of `enemies` lost.
func _cast_chain(effects: ModuleEffects, enemies: Array[Enemy]) -> Dictionary:
	var before := {}
	for enemy in enemies:
		before[enemy] = enemy.health.hp
	effects.cast(&"chain")
	var losses := {}
	for enemy in enemies:
		losses[enemy] = float(before[enemy]) - enemy.health.hp
	return losses


func test_part_of_the_waves_come_by_the_islands() -> bool:
	var decree := await _flood_room(31402)
	if decree == null:
		check(false, "control: the flood")
		return true
	var waves := _waves()
	check(not waves.spawn_points.is_empty(), "§8ям.9 the islands' spawn points")
	var islands: Array[Rect2] = decree.islands
	for point in waves.spawn_points:
		var near := INF
		for rect in islands:
			near = minf(near, rect.get_center().distance_to(Vector2(point.x, point.z)))
		check(near <= 2.6, "a spawn point by an island: %.2f m" % near)
	var by_islands := 0
	for index in range(1, waves.wave_count):
		if not waves.wave_def(index).from_world:
			by_islands += 1
	check(waves.wave_count <= 1 or by_islands <= waves.wave_count - 1, "control: the waves after the first")
	return true
