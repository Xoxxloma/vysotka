## Task 77.7 (the author on build task-76b: «пневмопочта удачная идея сделать уровень
## широким коридором - кажется такое нужно унести и на уровни ниже (в том плане что у
## нас там сейчас есть Г образный коридор и по моему еще один вид) вот еще такой туда же
## добавить»): the wide straight corridor on tiers 1 and 2 - by the L and the T
## corridors in their paths' pools (tier 1 the stairs', tier 2 «Склад»), as often as
## either (tier/wide_corridor_weight 1; 0 never while another is free); the hero in at
## one end, the doors out together at the other, the ways in along both walls; every enemy's
## spawn and way in reaches him, every door is reached; in the real scene the waves
## come, reach the hero in the middle and the room clears, nobody stuck.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const PASSPORTS := preload("res://tests/test_room_passports.gd")
const SOURCE := &"test_wide_corridors77"
const WEIGHT := &"tier/wide_corridor_weight"
## [tier, the place, its path, the L and T corridors beside it].
const PLACES: Array = [
	[1, &"wide_corridor", Tiers.STAIRS, [&"corridor_l", &"corridor_t"]],
	[2, &"t2_cable_corridor", Tiers.FLATS, [&"t2_corridor_l", &"t2_corridor_t"]],
]
const SEEDS: Array[int] = [0, 1, 2]
## The share of the picks against the L corridor's (both 1 of the pool's places).
const PICKS := 3000
const SHARE_TOLERANCE := 0.3
## A corridor: this long at least, and wide (the tunnel the author liked is 9 m).
const LONG := 30.0
const WIDE := 9.0
const HARMLESS := {&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"decree/force": 0.0}
## The hero stands in the corridor's middle; an enemy within KILL_NEAR is dropped
## at once, one within FIGHT_NEAR (a shooter keeps 7-11 m) after FIGHT_SEC there;
## one never within FIGHT_NEAR REACH_SEC after it came is stuck.
const HERO_AT := Vector3(0.0, 0.0, -0.5)
const KILL_NEAR := 4.0
const FIGHT_NEAR := 12.0
const FIGHT_SEC := 3.0
const REACH_SEC := 15.0

var _scene: Node
var _director: RunDirector
var _unstuck := 0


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
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func test_the_wide_corridor_stands_by_the_l_and_the_t() -> bool:
	for place: Array in PLACES:
		var pool := TierPlan.pool(place[2], place[0])
		check(pool.has(place[1]), "tier %d: the wide corridor in the pool of %s: %s" % [place[0], place[2], pool])
		for other: StringName in place[3]:
			check(pool.has(other), "tier %d: beside %s" % [place[0], other])
		check(RoomForms.is_fight_id(place[1]), "%s: a fighting place" % place[1])
	for other_path: StringName in [Tiers.VENT]:
		for tier in [1, 2]:
			check(not TierPlan.pool(other_path, tier).any(func(id: StringName) -> bool: return PlaceKit.form_of(id) in RoomTemplates.WideCorridors.IDS), "tier %d: not in the vents (R-57)" % tier)
	return true


## How many of PICKS first picks on `path` of `tier` were each template.
func _picks(path: StringName, tier: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var counts := {}
	for i in PICKS:
		var pick := TierPlan.pick_room(path, {}, rng, tier)
		counts[pick["template"]] = int(counts.get(pick["template"], 0)) + 1
	return counts


func test_as_often_as_the_l_corridor_and_its_knob() -> bool:
	RoomTemplates.WideCorridors.tuned(WEIGHT)
	check_eq(Tuning.default_of(WEIGHT), 1.0, "the weight's default: as any other place")
	for place: Array in PLACES:
		var counts := _picks(place[2], place[0])
		var wide := int(counts.get(place[1], 0))
		var l_corridor := int(counts.get(place[3][0], 0))
		print("      tier %d picks: %s" % [place[0], counts])
		check(l_corridor > 0 and absf(float(wide) / float(l_corridor) - 1.0) < SHARE_TOLERANCE, "tier %d: the wide corridor as often as the L: %d vs %d" % [place[0], wide, l_corridor])
	_knob(WEIGHT, 0.0)
	for place: Array in PLACES:
		check_eq(int(_picks(place[2], place[0]).get(place[1], 0)), 0, "tier %d: weight 0 - never while another is free" % place[0])
		var used := {}
		for template in TierPlan.pool(place[2], place[0]):
			if template != place[1]:
				used[TierPlan.room_key(template, false)] = true
				used[TierPlan.room_key(template, true)] = true
		var rng := RandomNumberGenerator.new()
		check_eq(TierPlan.pick_room(place[2], used, rng, place[0])["template"], place[1], "tier %d: weight 0 - still the path's last free place" % place[0])
	_knob(WEIGHT, 3.0)
	for place: Array in PLACES:
		var counts := _picks(place[2], place[0])
		check(int(counts.get(place[1], 0)) > 2 * int(counts.get(place[3][0], 0)), "tier %d: weight 3 - about thrice the L: %s" % [place[0], counts])
	return true


## True when the nav of `layout` goes from `from` to the hero's way in.
static func _reaches(nav: RoomNav, layout: RoomLayout, from: Vector2) -> bool:
	var cell := nav.nearest_open_cell(nav.to_cell(from))
	if cell.x < 0:
		return false
	var start := nav.cell_centre(cell)
	return not nav.find_path(Vector3(start.x, 0.0, start.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)).is_empty()


func test_in_at_one_end_out_at_the_other_the_ways_along_it() -> bool:
	for place: Array in PLACES:
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(place[1], mirrored, AssemblyPicks.new(), seed)
				var label := "%s%s seed %d" % [place[1], " (mirrored)" if mirrored else "", seed]
				var half := layout.size * 0.5
				check(layout.size.x >= LONG and layout.size.y >= WIDE, "%s: long and wide: %s" % [label, layout.size])
				# The hero in at one end, the doors out at the other.
				var end := signf(layout.player_spawn.x)
				check(absf(layout.player_spawn.x) > half.x - 2.5, "%s: the hero in at an end: %s" % [label, layout.player_spawn])
				check(layout.doors.size() == 3, "%s: three doors out: %s" % [label, layout.doors])
				for door in layout.doors:
					check(signf(door.x) == -end and absf(door.x) > half.x * 0.4, "%s: the door %s at the other end: %s" % [label, door, layout.player_spawn])
				check(layout.has_shaft(), "%s: the lift shaft" % label)
				var hazards := layout.panels.size() + layout.pipes.size() + layout.hatches.size() + layout.barrels.size()
				check(hazards >= 2 and hazards <= 4, "%s: §2.16 2-4 hazards: %d" % [label, hazards])
				check(layout.entry_points.size() >= 4, "%s: ways in: %d" % [label, layout.entry_points.size()])
				var north := 0
				var south := 0
				for point in layout.entry_points:
					north += 1 if point.y < 0.0 else 0
					south += 1 if point.y > 0.0 else 0
				check(north > 0 and south > 0, "%s: ways in along both walls: %s" % [label, layout.entry_points])
				var nav := RoomNav.new(layout)
				for spawn in layout.enemy_spawns:
					check(layout.is_free(spawn, 0.7), "%s: the spawn %s free" % [label, spawn])
					check(_reaches(nav, layout, spawn), "%s: the spawn %s reaches the hero" % [label, spawn])
				for index in layout.entry_points.size():
					var at := layout.entry_points[index]
					check(_reaches(nav, layout, EntryPoints.walk_end(at, layout.inward_normal(at))), "%s: the way in %s reaches the hero" % [label, at])
				for door in layout.doors:
					check(_reaches(nav, layout, door + layout.inward_normal(door) * PlaceRooms.DOOR_FRONT), "%s: the door %s reached" % [label, door])
				for line in Columns.check(layout):
					check(false, "%s: §5 the columns' rule: %s" % [label, line])
			if place[0] == 1:
				var passport := PlaceRooms.passport(place[1])
				check(not passport.is_empty(), "%s: its passport" % place[1])
				var found := PASSPORTS.strangers(RoomTemplates.make(place[1], mirrored, AssemblyPicks.new(), 1), passport)
				check(found.is_empty(), "%s: §8г.21 nothing of another place: %s" % [place[1], ", ".join(found)])
	return true


## The real scene on `tier`, every place of the tier had but `template` (plain): its
## first fighting room is it.
func _into(tier: int, template: StringName, path: StringName) -> bool:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	_knob(&"run/tiers", float(maxi(tier, 2)))
	_knob(&"run/start_tier", float(tier))
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7700 + tier)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	_director.run.path = path
	for any_path: StringName in Tiers.PATHS:
		for other in TierPlan.pool(any_path, tier):
			for flip: bool in [false, true]:
				if not (other == template and not flip):
					_director.run.tier_used[TierPlan.room_key(other, flip)] = true
	# (The run's first room may have been it.)
	_director.run.tier_used.erase(TierPlan.room_key(template, false))
	var room := 0
	for index in range(2, _director.plan().size() + 1):
		if room == 0 and _director.plan().type_of(index) == Tiers.FIGHT:
			room = index
	check(room > 0, "control: tier %d has a fight room" % tier)
	_director.run.room = room
	# A plain fight room: a decree brings a room of its own (§8ям.6-7, «Капремонт», «Уплотнение»).
	_director.plan().rooms[room - 1]["decree"] = &""
	_director.start_room()
	await physics_frames(3)
	var id := String(_director.ctx.arena.layout.id)
	check_eq(id, String(template), "control: tier %d's room" % tier)
	return id == String(template)


func _on_unstuck(_info: Variant = null, _a: Variant = null, _b: Variant = null) -> void:
	_unstuck += 1


func test_in_the_real_scene_the_waves_reach_the_hero_and_it_clears() -> bool:
	for place: Array in PLACES:
		var label := "tier %d %s" % [place[0], place[1]]
		if not await _into(place[0], place[1], place[2]):
			_drop_scene()
			continue
		var layout: RoomLayout = _director.ctx.arena.layout
		check_eq(layout.doors.size(), 3, "%s: three doors out" % label)
		var hero: Node3D = _director.ctx.hero
		(hero.get_node(^"Health") as Health).invulnerable = true
		_unstuck = 0
		Events.enemy_unstuck.connect(_on_unstuck)
		var waves: WaveDirector = _director.ctx.waves
		var came := {}
		var near := {}
		var stuck: Array[String] = []
		var clock := 0.0
		var step := 0.25
		while clock < 240.0 and (waves.is_running() or clock < 2.0):
			hero.call(&"teleport", _director.ctx.arena.to_global(HERO_AT))
			await seconds(step)
			clock += step
			for enemy: Node3D in waves.get_enemies():
				var key := enemy.get_instance_id()
				if not came.has(key):
					came[key] = clock
				var distance := Flat.distance(enemy.global_position, hero.global_position)
				if distance < FIGHT_NEAR and not near.has(key):
					near[key] = clock
				var drop := distance < KILL_NEAR or (near.has(key) and clock - float(near[key]) >= FIGHT_SEC)
				if not near.has(key) and clock - float(came[key]) > REACH_SEC:
					var at := _director.ctx.arena.to_local(enemy.global_position)
					stuck.append("(%.1f, %.1f)" % [at.x, at.z])
					drop = true
				if drop:
					var hit := HitInfo.new()
					hit.amount = 100000.0
					hit.true_damage = true
					(enemy.get_node(^"Health") as Health).apply_hit(hit)
		Events.enemy_unstuck.disconnect(_on_unstuck)
		print("      %s: %d enemies, %.0f s, put back %d" % [label, came.size(), clock, _unstuck])
		check(came.size() >= 10, "control %s: the waves came: %d" % [label, came.size()])
		check(not waves.is_running(), "%s: the room cleared (%.0f s)" % [label, clock])
		check(stuck.is_empty(), "%s: every enemy came to the hero within %.0f s; stuck at %s" % [label, REACH_SEC, ", ".join(stuck)])
		check_eq(_unstuck, 0, "%s: nobody put back out of a wall" % label)
		_drop_scene()
	return true
