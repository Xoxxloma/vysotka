## Task 33.11b (the lead after dev1's bot on build task-33, 0c305169, seed 691527,
## 1.10 capital_flat_mirrored, «Капремонт» on a horde: a fall mid-fight took the
## north way's line from the wide ones, a brute was sent by it - «2 of 3 ways hold»):
## - the director reckons its ways anew after a fall (WaveDirector._way_reach by the
##   floor's state): a wide one is never sent by a way whose line a fall has cut
##   while another of the room's holds (§8яи);
## - «Капремонт» never cracks a line of sections onto the line of a way in use now
##   (lit, or one walking in by it); unlit, it may.
## Both tiers, «Капремонт» forced, the rooms of a few seeds.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const BRUTE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_capital_ways33"
const SEEDS: Array[int] = [691527, 31, 7, 5]

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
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


## The real scene on `tier` at `seed_value`, «Капремонт» forced; its first fighting room's decree.
func _capital(tier: int, seed_value: int) -> Decree:
	_knob(&"decree/force", 1.0)
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"player/max_hp", 100000.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed_value)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	for index in _director.run.tier.size():
		if Decree.fits(_director.run.tier.type_of(index + 1)):
			_director.run.room = index + 1
			_director.call(&"_start_tier_room")
			await physics_frames(3)
			var decree := _director.decree()
			return decree if decree != null and decree.id == Decree.CAPITAL else null
	return null


## The line of way `entry` as the director reckons it: [its start, inward] (room space).
static func _line(arena: Arena, entry: EntryPoint) -> Array:
	var way := entry.as_entry()
	var floor_at := arena.to_local(way["at"] as Vector3)
	var inward3: Vector3 = way["inward"]
	var inward := Vector2(inward3.x, inward3.z).normalized()
	return [Vector2(floor_at.x, floor_at.z) - inward * EntryPoint.DEPTH, inward]


## Its line's reach for a body of `radius`, with `down` fallen too.
static func _reach(layout: RoomLayout, line: Array, radius: float, down: Array[Rect2] = []) -> float:
	layout.drops.append_array(down)
	var reach := EntryPoints.clear_reach(layout, line[0], line[1], radius)
	for rect in down:
		layout.drops.erase(rect)
	return reach


## A way that holds for the brute now and a section that may fall cutting its line,
## another way holding still: [the way's index, the section's index]; [] none.
func _find(decree: Decree) -> Array[int]:
	var arena := decree.arena
	var layout := decree.layout
	var full := EntryPoints.line_end() - 0.001
	var entries := EntryPoints.of(arena)
	var sections: Array = decree.get(&"sections")
	var can_fall: Array = decree.get(&"can_fall")
	var fallen: Array = decree.get(&"fallen")
	for w in entries.size():
		var line := _line(arena, entries[w])
		if _reach(layout, line, EntryPoints.WIDE_BODY) < full:
			continue
		for k in sections.size():
			if not can_fall[k] or fallen[k]:
				continue
			var down: Array[Rect2] = [sections[k]]
			if _reach(layout, line, EntryPoints.WIDE_BODY, down) >= full:
				continue
			for other in entries.size():
				if other != w and _reach(layout, _line(arena, entries[other]), EntryPoints.WIDE_BODY, down) >= full:
					return [w, k]
	return []


func test_after_a_fall_no_wide_one_by_a_way_it_cut() -> bool:
	var rooms := 0
	for tier in [1, 2]:
		for seed_value in SEEDS:
			var decree := await _capital(tier, seed_value)
			var found := _find(decree) if decree != null else [] as Array[int]
			if found.is_empty():
				_close()
				continue
			var waves: WaveDirector = decree.waves
			var place := String(decree.layout.id)
			# A wave of brutes before the fall (as in a fight): the ways reckoned for them now.
			var brutes: Array[PackedScene] = [BRUTE, BRUTE, BRUTE, BRUTE]
			var plain: Array[bool] = [false, false, false, false]
			waves.call(&"_send_through_ways_in", brutes, plain, plain, waves.wave_index)
			var cut: Array[int] = [found[1]]
			decree.call(&"_fall_group", cut)
			var before: int = (waves.get(&"_pending") as Array).size()
			waves.call(&"_send_through_ways_in", brutes, plain, plain, waves.wave_index)
			var sent: Array = (waves.get(&"_pending") as Array).slice(before)
			check(sent.size() == 4, "control: %s - four brutes sent by ways" % place)
			for pending: Dictionary in sent:
				check(int(pending["way"]["index"]) != found[0], "33.11b %s: no brute by way %d, its line cut by the fall (another holds)" % [place, found[0]])
			rooms += 1
			_close()
			break
	check(rooms >= 2, "control: a room on each tier with a way a fall can cut: %d" % rooms)
	return true


func test_no_crack_on_the_line_of_a_way_in_use() -> bool:
	var rooms := 0
	for tier in [1, 2]:
		for seed_value in SEEDS:
			var decree := await _capital(tier, seed_value)
			var found := _find(decree) if decree != null else [] as Array[int]
			if found.is_empty():
				_close()
				continue
			var place := String(decree.layout.id)
			var entry: EntryPoint = EntryPoints.of(decree.arena)[found[0]]
			var line := _line(decree.arena, entry)
			# The decree's own widest body (its waves'): what it keeps a way's line for.
			var radius: float = (decree.call(&"_floor_walkers") as Array).back()
			var clear := _reach(decree.layout, line, radius)
			# Every line of sections that cuts it: not while it is lit, as ever unlit.
			var cutting: Array = []
			for group: Array in decree.call(&"_group_lines"):
				var down: Array[Rect2] = []
				for k: int in group:
					down.append((decree.get(&"sections") as Array)[k])
				if _reach(decree.layout, line, radius, down) < clear - 0.001:
					cutting.append(group)
			check(not cutting.is_empty(), "control: %s - lines of sections cut way %d" % [place, found[0]])
			entry.announce(30.0)
			# Its own falls, quick, the way lit all along: no crack cuts its line.
			_knob(&"decree/capital_period", 1.0)
			_knob(&"decree/capital_gap", 0.5)
			_knob(&"decree/capital_warn", 0.4)
			for frame in 600:
				await physics_frames(1)
				entry.announce(30.0)
				var cracked: Array = decree.get(&"cracked")
				if cracked.is_empty():
					continue
				var down: Array[Rect2] = []
				for k: int in cracked:
					down.append((decree.get(&"sections") as Array)[k])
				var now := _reach(decree.layout, line, radius)
				check(_reach(decree.layout, line, radius, down) >= now - 0.001, "33.11b %s: a crack on way %d's line while it is lit: %s" % [place, found[0], cracked])
			check(decree.has_method(&"_keeps_ways"), "33.11b the decree keeps the ways in use")
			if not decree.has_method(&"_keeps_ways"):
				_close()
				return true
			for group: Array in cutting:
				check(not bool(decree.call(&"_keeps_ways", group as Array[int])), "33.11b %s: lit, way %d keeps its line from %s" % [place, found[0], group])
			entry.set(&"_lit_left", 0.0)
			var free := cutting.filter(func(group: Array) -> bool: return bool(decree.call(&"_keeps_group_joined", group as Array[int])))
			if not free.is_empty():
				check(bool(decree.call(&"_keeps_ways", free[0] as Array[int])) or _in_use_by_walker(decree, entry), "33.11b %s: unlit, the line may fall" % place)
			rooms += 1
			_close()
			break
	check(rooms >= 2, "control: a room on each tier with a way a fall can cut: %d" % rooms)
	return true


## One of the room's enemies still walking in by `entry` (in use as well).
static func _in_use_by_walker(decree: Decree, entry: EntryPoint) -> bool:
	return bool(decree.call(&"_in_use", entry))
