## Task 70.1 (the author, the playtest of task-67, run 592620 room 11 - corridor_t
## mirrored under «Тяжёлое решение»: «если уровень с тяжёлыми врагами выпадает на
## коридор, они кучкуются в левом верхнем углу»). Rules §8яи: the wide ones (the
## brute, the loader, their elite) come only by the ways in whose line is clear for
## their body. corridor_t had one such way of four - its east door by the stairwell
## (the mirrored room's upper left): all the room's heavies stepped out of it into
## that corner, wave after wave. Now every fighting place but the net of ducts
## holds the wide by two ways in at least, corridor_t by three; in the T corridor
## the heavy horde comes by more than one of them and every heavy reaches the hero.
## Red on 3908d2a6: corridor_t's ways at place_rooms.gd (-15, -7.5) and (9, -11).
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const BRUTE := preload("res://enemies/brute.tscn")
const LOADER := preload("res://enemies/loader.tscn")
const SOURCE := &"test_corridor_heavies70"
const SEEDS: Array[int] = [0, 1, 2]
## §8яи: the forms with no way clear for the wide (the net of ducts, 4 m ducts).
const NO_CLEAR_WAY: Array[StringName] = [&"vent_ducts", &"t2_vent_ducts"]
## The task's place: three of its four ways hold the wide (its inner door in the
## 4 m stem never does - the line of 4 m meets the stem's far wall).
const T_CORRIDORS: Array[StringName] = [&"corridor_t", &"t2_corridor_t"]
const HARMLESS := {
	&"brute/damage": 0.0, &"player/max_hp": 100000.0, &"env/count_max": 0.0,
	&"wave/spawn_telegraph": 0.0,
}
## A heavy that came this near the hero has reached him (a brute's blow's reach and more).
const REACHED := 3.0
## ...within this long of stepping out of its way (the far way 16 m off, a jam on the way).
const REACH_SEC := 14.0
## How long a heavy that reached the hero fights him, then the test drops it.
const FIGHT_SEC := 1.5
## Where the hero stands: the crossing's middle, both ways of it open.
const HERO_AT := Vector3(0.0, 0.0, -6.5)

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_drop_scene()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _drop_scene() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The ways in of `layout` that hold a body of `radius` (§8яи: its line clear to the
## line's end, and from the walk's end that body's nav goes on to the hero's way in).
static func _wide_ways(layout: RoomLayout, radius: float) -> int:
	var nav := RoomNav.new(layout, radius + Enemy.NAV_MARGIN)
	var count := 0
	for index in layout.entry_points.size():
		var at := layout.entry_points[index]
		var inward := layout.inward_normal(at)
		if EntryPoints.clear_reach(layout, at, inward, radius) < EntryPoints.line_end() - 0.001:
			continue
		var end := EntryPoints.walk_end(at, inward)
		var cell := nav._nearest_open_cell(nav._to_cell(end))
		if cell.x < 0:
			continue
		var from := nav._cell_centre(cell)
		if not nav.find_path(Vector3(from.x, 0.0, from.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)).is_empty():
			count += 1
	return count


func test_every_fighting_place_holds_the_wide_by_two_ways() -> bool:
	var director := WaveDirector.new()
	var radii: Array[float] = [
		director._body_width(BRUTE), director._body_width(BRUTE, true),
		director._body_width(LOADER), director._body_width(LOADER, true),
	]
	director.free()
	check(radii[1] > EntryPoints.WIDE_BODY, "control: an elite brute wider than the generator's body (%.3f)" % radii[1])
	var ids: Array[StringName] = []
	ids.append_array(RoomTemplates.FIGHT_IDS)
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not ids.has(id):
				ids.append(id)
	for id in T_CORRIDORS:
		check(ids.has(id), "control: %s a fighting place" % id)
	var rooms := 0
	var thin: Array[String] = []
	for id in ids:
		if NO_CLEAR_WAY.has(id):
			continue
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), seed)
				rooms += 1
				var least := 1000
				for radius in radii:
					least = mini(least, _wide_ways(layout, radius))
				var want := 3 if T_CORRIDORS.has(id) else 2
				if least < want:
					thin.append("%s%s seed %d: %d of %d ways hold the widest heavy (want %d)" % [id, " (mirrored)" if mirrored else "", seed, least, layout.entry_points.size(), want])
	check(rooms > 100, "control: rooms looked at: %d" % rooms)
	check(thin.is_empty(), "§8яи (70.1): the heavies come by two ways in at least, the T corridor by three:\n%s" % "\n".join(thin))
	return true


## The real scene, its horde room in corridor_t (`mirrored`) under «Тяжёлое решение».
func _heavy_corridor(mirrored: bool) -> bool:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 592620)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	_director.run.path = TierPlan.STAIRS
	# Every place of the tier had but the one: the director picks it.
	for path: StringName in TierPlan.PATHS:
		for template in TierPlan.pool(path, 1):
			for flip: bool in [false, true]:
				if not (template == &"corridor_t" and flip == mirrored):
					_director.run.tier_used[TierPlan.room_key(template, flip)] = true
	# (77.7: the run's first room may have been it - the seed's draw over the pool.)
	_director.run.tier_used.erase(TierPlan.room_key(&"corridor_t", mirrored))
	var room := 0
	for index in range(1, _director.run.tier.size() + 1):
		if _director.run.tier.type_of(index) == TierPlan.HORDE:
			room = index
	check(room > 0, "control: the tier has a horde room")
	_knob(&"decree/force", float(Decree.ORDER.find(Decree.HEAVY) + 1))
	_director.run.room = room
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	var layout: RoomLayout = _director._arena.layout
	var want := "corridor_t_mirrored" if mirrored else "corridor_t"
	check(String(layout.id) == want, "control: %s: %s" % [want, layout.id])
	check(_director.decree() != null and _director.decree().id == Decree.HEAVY, "control: «Тяжёлое решение»")
	return String(layout.id) == want


## The way in nearest to `at` (the room's local floor point), by index.
func _way_of(at: Vector3) -> int:
	var best := -1
	var best_distance := INF
	for index in _director._arena.layout.entry_points.size():
		var distance := Vector2(at.x, at.z).distance_to(_director._arena.layout.entry_points[index])
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


func test_heavies_in_the_t_corridor_come_by_more_ways_and_reach_the_hero() -> bool:
	for mirrored: bool in [true, false]:
		var label := "corridor_t%s" % (" (mirrored)" if mirrored else "")
		if not await _heavy_corridor(mirrored):
			_drop_scene()
			continue
		var hero: Node3D = _director._player
		(hero.get_node(^"Health") as Health).invulnerable = true
		var waves: WaveDirector = _director._waves
		var ways := {}
		var came := {}
		var reached := {}
		var late := 0
		var clock := 0.0
		var step := 0.25
		while clock < 150.0 and (waves.is_running() or clock < 2.0):
			hero.call(&"teleport", _director._arena.to_global(HERO_AT))
			await seconds(step)
			clock += step
			for enemy: Node3D in waves.get_enemies():
				var key := enemy.get_instance_id()
				if not came.has(key):
					came[key] = clock
					var way := _way_of(_director._arena.to_local(enemy.global_position))
					ways[way] = int(ways.get(way, 0)) + 1
				if not reached.has(key) and Enemy.flat_distance(enemy.global_position, hero.global_position) < REACHED:
					reached[key] = clock
				if reached.has(key) and clock - float(reached[key]) >= FIGHT_SEC:
					var hit := HitInfo.new()
					hit.amount = 100000.0
					hit.true_damage = true
					(enemy.get_node(^"Health") as Health).apply_hit(hit)
				elif not reached.has(key) and clock - float(came[key]) > REACH_SEC:
					late += 1
					reached[key] = INF
					var at := _director._arena.to_local(enemy.global_position)
					print("      %s: a heavy still at (%.1f, %.1f) %.0f s after it came" % [label, at.x, at.z, REACH_SEC])
		print("      %s: heavies %d by the ways %s, %.0f s" % [label, came.size(), ways, clock])
		check(came.size() >= 8, "control %s: the horde's heavies came: %d" % [label, came.size()])
		check(not waves.is_running(), "%s: the room cleared (%.0f s)" % [label, clock])
		check(ways.size() >= 2, "§8яи (70.1) %s: the heavies come by more than one way in: %s" % [label, ways])
		var most := 0
		for index: int in ways:
			most = maxi(most, ways[index])
		check(most * 4 <= came.size() * 3, "§8яи (70.1) %s: no way brings three quarters of them: %s" % [label, ways])
		check(late == 0, "%s: every heavy reaches the hero within %.0f s: %d did not" % [label, REACH_SEC, late])
		_drop_scene()
		Tuning.remove_modifiers(SOURCE)
		Tiers.clear_numbers()
		await physics_frames(2)
	return true
