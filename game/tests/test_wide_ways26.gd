## Rules §8яи (the author's plan 26, the lead; QA's seeds 5, 9, 102, 137: a brute
## or a loader stood where its way in's line met a pillar or a tank, the next one
## in pressing it in): a body as wide as EntryPoints.WIDE_FROM comes only by a way
## in whose line is clear for the widest body; the narrow ones by any; with no
## clear way in the room, the wide ones by the one clear the farthest.
extends TestCase

const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const DT := 1.0 / 60.0

var _arena: Arena
var _target: Node3D
var _director: WaveDirector


func _setup(pillars: Array[Rect2]) -> void:
	var layout := RoomLayout.new()
	layout.id = &"wide_ways26"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	layout.obstacles = pillars
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [EntryPoint.KIND_DOOR, EntryPoint.KIND_DOOR] as Array[StringName]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_target = Node3D.new()
	var health := Health.new()
	health.name = "Health"
	_target.add_child(health)
	add_node(_target)
	_target.global_position = Vector3(0.0, 0.0, 6.0)
	_director = WaveDirector.new()
	add_node(_director)


func _ways() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all: Array[Dictionary] = _arena.entry_points()
	for index in all.size():
		var way := all[index].duplicate()
		way["index"] = index
		out.append(way)
	return out


func test_wide_bodies_by_the_clear_way_only() -> bool:
	# The east way's line meets a pillar 2.5 m in; the west way's is clear.
	_setup([Rect2(9.0, -0.5, 1.0, 1.0)] as Array[Rect2])
	await physics_frames(2)
	_director._arena = _arena
	check(_director._is_wide(BRUTE_SCENE), "control: a brute is wide")
	check(not _director._is_wide(CREEP_SCENE), "control: a creep is not")
	var ways := _ways()
	check_eq(ways.size(), 2, "control: two ways in")
	var wide := _director._wide_ways(ways)
	check_eq(wide.size(), 1, "one clear way in for the wide")
	if wide.size() == 1:
		check((wide[0]["at"] as Vector3).x < 0.0, "the west one: %s" % wide[0]["at"])
	# A wave from the world of three brutes: all by the west way.
	var wave := WaveDef.new().add(BRUTE_SCENE, 3)
	wave.from_world = true
	var waves: Array[WaveDef] = [wave]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_director.start(waves, _arena, _target, rng)
	var seen := {}
	for i in roundi(6.0 / DT):
		_director.advance(DT)
		for enemy in _director.get_enemies():
			if not seen.has(enemy):
				seen[enemy] = (enemy as Node3D).global_position
	check_eq(seen.size(), 3, "control: the three came in")
	for enemy: Node3D in seen:
		check((seen[enemy] as Vector3).x < 0.0, "a brute came by the west way: %s" % seen[enemy])
	_director.stop()
	return true


func test_with_no_clear_way_the_farthest_clear() -> bool:
	# Both lines meet a pillar: the west one 3.0 m in, the east one 2.0 m in.
	_setup([Rect2(-9.5, -0.5, 1.0, 1.0), Rect2(9.0, -0.5, 1.0, 1.0)] as Array[Rect2])
	await physics_frames(2)
	_director._arena = _arena
	var wide := _director._wide_ways(_ways())
	check_eq(wide.size(), 1, "the best there is: one")
	if wide.size() == 1:
		check((wide[0]["at"] as Vector3).x < 0.0, "the west one, clear the farther: %s" % wide[0]["at"])
	return true


## §8яи (461a3de): each by its own body as it comes - an elite brute (0.9 m)
## by the way clear for it, with none clear by the one clear the farthest, while
## a brute (0.78 m) takes the way clear for its own.
func test_an_elite_by_its_own_body() -> bool:
	# The west line passes a pillar 0.82 m aside (3-4 m in): clear for a brute,
	# not for an elite; the east line meets a pillar 2.5 m in.
	_setup([Rect2(-9.0, 0.82, 1.0, 1.0), Rect2(9.0, -0.5, 1.0, 1.0)] as Array[Rect2])
	await physics_frames(2)
	_director._arena = _arena
	var brute := _director._body_width(BRUTE_SCENE)
	var elite := _director._body_width(BRUTE_SCENE, true)
	check(brute < 0.82 and elite > 0.82, "control: a brute %.3f, an elite %.3f, the gap 0.82" % [brute, elite])
	var for_brute := _director._wide_ways(_ways(), brute)
	check_eq(for_brute.size(), 1, "one way clear for a brute")
	if for_brute.size() == 1:
		check((for_brute[0]["at"] as Vector3).x < 0.0, "the west one for a brute")
	var for_elite := _director._wide_ways(_ways(), elite)
	check_eq(for_elite.size(), 1, "the best there is for an elite: one")
	if for_elite.size() == 1:
		check((for_elite[0]["at"] as Vector3).x < 0.0, "the west one, clear the farther for it: %s" % for_elite[0]["at"])
	check(_director._way_reach(_ways()[0], elite) < EntryPoints.line_end(), "control: no way clear all along for an elite")
	return true


## A way whose line is clear all along but whose walk ends in a pocket that
## body's nav cannot leave (the courtyard's north vent for a brute) is no way
## for it: the wide go by another.
func test_a_clear_line_into_a_pocket_is_no_way() -> bool:
	# The west way's line runs 4 m into a pocket closed but for 0.5 m gaps.
	_setup([Rect2(-12.0, -2.5, 4.5, 1.0), Rect2(-12.0, 1.5, 4.5, 1.0), Rect2(-7.0, -2.5, 1.0, 5.0)] as Array[Rect2])
	await physics_frames(2)
	_director._arena = _arena
	var brute := _director._body_width(BRUTE_SCENE)
	var at := Vector2(-12.0, 0.0)
	check(EntryPoints.walk_clear(_arena.layout, at, Vector2.RIGHT, brute), "control: the west line clear all along for a brute")
	var wide := _director._wide_ways(_ways(), brute)
	check_eq(wide.size(), 1, "one way for a brute")
	if wide.size() == 1:
		check((wide[0]["at"] as Vector3).x > 0.0, "the east one, not into the pocket: %s" % wide[0]["at"])
	return true


## The lead after QA's ways and walls run (the T corridors' side doors: brutes by
## the way that does not hold while the room's other held): the one clear way
## too near the hero (wave/entry_min_distance) - a brute comes by it all the
## same, not by the blocked one far off.
func test_wide_bodies_by_the_clear_way_even_near_the_hero() -> bool:
	_setup([Rect2(9.0, -0.5, 1.0, 1.0)] as Array[Rect2])
	await physics_frames(2)
	_target.global_position = Vector3(-9.0, 0.0, 0.0)
	_director._arena = _arena
	_director._target = _target
	check_eq(_director._ways_in().size(), 1, "control: the west way too near the hero, the east one alone open")
	var wave := WaveDef.new().add(BRUTE_SCENE, 2).add(CREEP_SCENE, 2)
	wave.from_world = true
	var waves: Array[WaveDef] = [wave]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_director.start(waves, _arena, _target, rng)
	var seen := {}
	for i in roundi(8.0 / DT):
		_director.advance(DT)
		for enemy in _director.get_enemies():
			if not seen.has(enemy):
				seen[enemy] = (enemy as Node3D).global_position
	var brutes := 0
	for enemy: Node3D in seen:
		if enemy is Brute:
			brutes += 1
			check((seen[enemy] as Vector3).x < 0.0, "§8яи a brute by the clear west way, near the hero as it is: %s" % seen[enemy])
		else:
			check((seen[enemy] as Vector3).x > 0.0, "a creep by the open east way (the distance rule for the narrow): %s" % seen[enemy])
	check_eq(brutes, 2, "control: the two brutes came in")
	_director.stop()
	return true


## Every fight place of tiers 1-2.
func _places() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(RoomTemplates.IDS)
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not out.has(id):
				out.append(id)
	return out


## The lead after QA's ways and walls run on a6af39f (wide ones by ways QA's
## audit does not hold): no way the director lets a brute (EntryPoints.WIDE_BODY)
## by where QA's audit (way_problems) finds a problem for it - in every fight
## place, each side. Save the audit's reading of its nav's nearest open cell
## (OPEN_CELL_REACH, addf803: «no open cell within 0.5 m» - the kitchen's west
## door, the cable tunnel's east vent): the line clear for the body all along, its
## nav grown square at the corner; 0 put-backs there in the run - the lead's and
## QA's call, the director's find_path starts from the nearest open cell.
func test_the_director_holds_no_way_qa_s_audit_does_not() -> bool:
	var audit := load("res://tests/qa/qa_room_audit.gd") as GDScript
	var full := EntryPoints.line_end() - 0.001
	var ways_seen := 0
	var stricter := PackedStringArray()
	for id in _places():
		for mirrored: bool in [false, true]:
			var arena := Arena.new()
			arena.layout = RoomTemplates.make(id, mirrored)
			add_node(arena)
			await physics_frames(2)
			var director := WaveDirector.new()
			director._arena = arena
			var all: Array[Dictionary] = arena.entry_points()
			for index in all.size():
				var way := all[index].duplicate()
				way["index"] = index
				var held := director._way_reach(way, EntryPoints.WIDE_BODY) >= full
				var problems: Array = (audit.call(&"way_problems", arena, all[index], EntryPoints.WIDE_BODY) as Array).filter(func(p: Dictionary) -> bool: return not String(p["by"]).contains("no open cell"))
				var name := "%s%s %s_%s" % [id, "_mirrored" if mirrored else "", way.get("kind", ""), way.get("wall", "")]
				ways_seen += 1
				if held:
					check(problems.is_empty(), "§8яи %s: the director holds it, QA's audit: %s" % [name, problems.map(func(p: Dictionary) -> String: return String(p["what"]))])
				elif problems.is_empty():
					stricter.append(name)
			director.free()
			arena.queue_free()
			await frames(1)
	check(ways_seen > 100, "control: the ways looked at: %d" % ways_seen)
	if not stricter.is_empty():
		print("  the director stricter than the audit (no wide one there; QA's audit holds): %s" % ", ".join(stricter))
	return true
