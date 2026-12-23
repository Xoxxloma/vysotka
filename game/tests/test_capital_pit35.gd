## Task 35.5 (the author on «Капремонт»'s fall: «под ним какая-то непонятная серая
## масса — выглядит нереалистично; ещё и со стенами»): a fallen section a hole in
## the floor down to the storey below, no shaft - two sections fallen side by side
## one hole (their shared side open on both: no edge, no wall, no rebar between
## them); the floor below the room's own floor's picture; a section apart keeps
## its edges; on tier 2 too a fall torn, no clean opening's steel edge (the lead:
## a collapse, not an opening), over the floor's painted lines. The look itself by
## the frames (the lead's, the author's).
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const CAPITAL := preload("res://run/decrees/capital.gd")
const SOURCE := &"test_capital_pit35"
const SEED := 990099
const SEED_TIER_2 := 691527

var _scene: Node


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## «Капремонт» on `tier` (tier 1: room 3 at the author's seed; tier 2: its first
## room it fits, seed 691527's t2_capital_shop), no falls of its own.
func _capital(tier: int = 1) -> Decree:
	for pair in [[&"decree/force", 1.0], [&"run/tiers", float(tier)], [&"run/start_tier", float(tier)], [&"wave/spawn_telegraph", 0.0], [&"decree/capital_first", -1.0], [&"decree/capital_period", 1000.0], [&"decree/capital_start", 0.0]]:
		_knob(pair[0], pair[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", SEED if tier == 1 else SEED_TIER_2)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	await RunSteps.out_of_basement(director)
	director.run.room = 3
	if tier != 1:
		for index in director.plan().size():
			if Decree.fits(director.plan().type_of(index + 1)):
				director.run.room = index + 1
				break
	director.start_room()
	await physics_frames(3)
	return director.decree()


## Sections `a` and `b` of `sections` side by side: the side of `a` toward `b`
## (CapitalPit.SIDES' order: -x, +x, -z, +z), -1 apart.
static func _side_toward(a: Rect2, b: Rect2) -> int:
	if absf(a.position.x - b.end.x) < 0.01 and minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y) > 0.1:
		return 0
	if absf(a.end.x - b.position.x) < 0.01 and minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y) > 0.1:
		return 1
	if absf(a.position.y - b.end.y) < 0.01 and minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x) > 0.1:
		return 2
	if absf(a.end.y - b.position.y) < 0.01 and minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x) > 0.1:
		return 3
	return -1


func _open_sides(decree: Decree, index: int) -> Variant:
	var pit := decree.arena.find_child("CapitalPit%d" % index, true, false)
	if pit == null or pit.get_node_or_null(^"Well") == null:
		return null
	var material := (pit.get_node(^"Well") as MeshInstance3D).material_override as ShaderMaterial
	return material.get_shader_parameter(&"open_sides") if material != null else null


## The rebar rods of pit `index` within `reach` of its side `side`'s edge.
func _rods_at(decree: Decree, index: int, side: int, reach: float) -> int:
	var pit := decree.arena.find_child("CapitalPit%d" % index, true, false) as Node3D
	var rect: Rect2 = decree.sections[index]
	var count := 0
	for child in pit.get_children():
		var rod := child as MeshInstance3D
		if rod == null or not (rod.mesh is CylinderMesh) or rod.is_queued_for_deletion():
			continue
		var at := Vector2(rod.position.x, rod.position.z) + rect.get_center()
		var off: float = [at.x - rect.position.x, rect.end.x - at.x, at.y - rect.position.y, rect.end.y - at.y][side]
		if off < reach:
			count += 1
	return count


func test_neighbours_fallen_one_hole() -> bool:
	var decree := await _capital()
	check(decree != null and decree.id == Decree.CAPITAL, "control: «Капремонт» on tier 1, room 3")
	if decree == null:
		return true
	var sections: Array[Rect2] = decree.sections
	var pair := [-1, -1, -1]
	for a in sections.size():
		for b in sections.size():
			if a != b and decree.can_fall[a] and decree.can_fall[b] and not decree.fallen[a] and not decree.fallen[b]:
				var side := _side_toward(sections[a], sections[b])
				if side >= 0:
					pair = [a, b, side]
					break
		if pair[0] >= 0:
			break
	check(pair[0] >= 0, "control: %s - two sections side by side to fall" % decree.layout.id)
	if pair[0] < 0:
		return true
	var a: int = pair[0]
	var b: int = pair[1]
	var side: int = pair[2]
	var group_a: Array[int] = [a]
	(decree as CAPITAL).fall_group(group_a)
	await physics_frames(2)
	var alone: Variant = _open_sides(decree, a)
	var rods_before := _rods_at(decree, a, side, 0.8)
	var group_b: Array[int] = [b]
	(decree as CAPITAL).fall_group(group_b)
	await physics_frames(2)
	var place := String(decree.layout.id)
	check(alone is Vector4 and (alone as Vector4) == Vector4.ZERO, "35.5 %s: a section fallen alone keeps its four edges (%s)" % [place, str(alone)])
	var open_a: Variant = _open_sides(decree, a)
	var open_b: Variant = _open_sides(decree, b)
	check(open_a is Vector4 and is_equal_approx((open_a as Vector4)[side], 1.0), "35.5 %s: its side toward the neighbour fallen open - no edge, no wall between (%s)" % [place, str(open_a)])
	check(open_b is Vector4 and is_equal_approx((open_b as Vector4)[side ^ 1], 1.0), "35.5 %s: the neighbour's side toward it open too (%s)" % [place, str(open_b)])
	var others := 0.0
	if open_a is Vector4:
		for k in 4:
			if k != side:
				others += (open_a as Vector4)[k]
	check(others == 0.0, "35.5 %s: its other sides kept (no neighbour fallen there)" % place)
	check(_rods_at(decree, a, side, 0.8) == 0, "35.5 %s: no rebar between them (%d by the shared edge before its neighbour fell)" % [place, rods_before])
	# The floor below the room's own floor's picture.
	var pit := decree.arena.find_child("CapitalPit%d" % a, true, false)
	var material := (pit.get_node(^"Well") as MeshInstance3D).material_override as ShaderMaterial
	var floor := RoomLook.floor_material(decree.layout)
	check(floor == null or floor.albedo_texture == null or material.get_shader_parameter(&"below") == floor.albedo_texture, "35.5 %s: the floor below the room's floor's picture" % place)
	return true


func test_a_fall_on_tier_two_torn_over_the_painted_lines() -> bool:
	var decree := await _capital(2)
	check(decree != null and decree.id == Decree.CAPITAL, "control: «Капремонт» on tier 2")
	if decree == null:
		return true
	var place := String(decree.layout.id)
	var index := -1
	for k in decree.sections.size():
		if decree.can_fall[k] and not decree.fallen[k]:
			index = k
			break
	check(index >= 0, "control: %s - a section to fall" % place)
	if index < 0:
		return true
	var edges_before := decree.arena.find_children("PitEdge*", "Node3D", true, false).size()
	var group: Array[int] = [index]
	(decree as CAPITAL).fall_group(group)
	await physics_frames(2)
	var pit := decree.arena.find_child("CapitalPit%d" % index, true, false)
	var well := pit.get_node_or_null(^"Well") as MeshInstance3D if pit != null else null
	var material := well.material_override as ShaderMaterial if well != null else null
	var torn: Variant = material.get_shader_parameter(&"broken") if material != null else null
	check((torn is float or torn is int) and is_equal_approx(float(torn), 1.0), "35.5 %s: a fall on tier 2 torn (%s)" % [place, str(torn)])
	check_eq(decree.arena.find_children("PitEdge*", "Node3D", true, false).size(), edges_before, "35.5 %s: no clean opening's steel edge round a fall" % place)
	# Tier 2's aisle lines lie at 1.2-1.6 cm (PlaceLook._aisle_line): the torn hole over them.
	check(well != null and well.position.y > 0.016, "35.5 %s: the hole over the floor's painted lines (%.3f m)" % [place, well.position.y if well != null else 0.0])
	return true
