## Task 5 §3 (rules §2а), the things that break, slice (б): what else breaks
## them. An enemy thrown into a cover breaks it and its flight ends there, 1.5
## times the throw's damage and 0.5 s more on the ground; a small thing on the
## way breaks and the flight goes on. An enemy knocked into a cover breaks it
## instead of the wall's blow (§2.15 is a bearing thing's only). The brute's
## charge breaks through covers, small things and hazards unstunned, its path
## and its piston's strip a full zone with a white front to their timer (Q-18),
## a hazard on its path lit with a ring. A hazard takes 3 heavy blows and goes
## off with its own blow. A module of the drum breaks the small things.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_break_blows"
const TABLE := Rect2(-1.0, 3.6, 2.0, 0.8)
const STOOL := Rect2(3.0, 3.8, 0.5, 0.5)
const COLUMN := Rect2(-4.5, 3.6, 1.0, 0.8)

var _arena: Arena
var _broken: Array = []


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in Breakables.TUNING:
		Tuning.set_value(key, Breakables.TUNING[key])
	if Events.thing_broken.is_connected(_on_broken):
		Events.thing_broken.disconnect(_on_broken)


func _begin(barrels: PackedVector2Array = PackedVector2Array(), pipes: PackedVector2Array = PackedVector2Array(), panels: PackedVector2Array = PackedVector2Array()) -> void:
	for key: StringName in Breakables.TUNING:
		Tuning.set_value(key, Breakables.TUNING[key])
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	Tuning.add_modifier(SOURCE, &"brute/hp", Tuning.Op.SET, 5000.0)
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	var layout := RoomLayout.new()
	layout.id = &"break_blows_room"
	layout.size = Vector2(24.0, 22.0)
	layout.player_spawn = Vector2(0.0, 9.0)
	layout.obstacles = [TABLE, STOOL, COLUMN] as Array[Rect2]
	layout.obstacle_breaks = [RoomLayout.BREAK_COVER, RoomLayout.BREAK_SMALL, RoomLayout.BREAK_BEARING] as Array[StringName]
	layout.barrels = barrels
	layout.pipes = pipes
	layout.panels = panels
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_broken.clear()
	Events.thing_broken.connect(_on_broken)


func _on_broken(thing: Node3D, break_class: StringName, cause: StringName) -> void:
	_broken.append([thing, break_class, cause])


func _thing(index: int) -> Breakable:
	for thing in Breakables.of(_arena):
		if thing.index == index:
			return thing
	return null


func _creep(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, _arena.nav)
	creep.position = at
	add_node(creep)
	return creep


func _ready_creep(at: Vector3) -> Enemy:
	var creep := _creep(at)
	for i in 120:
		await physics_frames(1)
		if creep.is_active():
			break
	creep.stun(30.0)
	return creep


func test_thrown_through_a_table_its_flight_ends_there_with_the_bonus() -> bool:
	_begin()
	await physics_frames(2)
	var creep: Enemy = await _ready_creep(Vector3(0.0, 0.0, 6.6))
	var hp := creep.health.hp
	creep.throw_along(Vector3.FORWARD)
	for i in 60:
		await physics_frames(1)
		if not creep.is_thrown():
			break
	check(_thing(0).is_broken(), "§2а.3 the table breaks")
	check(not _broken.is_empty() and _broken[0][2] == Breakable.CAUSE_THROW, "by the throw")
	check_near(hp - creep.health.hp, 25.0 * 1.5, "§2а.3 the throw's damage 1.5 times", 0.01)
	check(creep.global_position.z > TABLE.position.y - 0.2, "§2а.3 its flight ends at the table: z %.2f" % creep.global_position.z)
	await seconds(1.2)
	check(creep.is_stunned(), "§2а.3 down 1 + 0.5 s: still at 1.2 s")
	await seconds(0.45)
	check(not creep.is_stunned(), "up after 1.5 s")
	return true


func test_thrown_into_a_column_it_is_the_throw_as_it_was() -> bool:
	_begin()
	await physics_frames(2)
	var creep: Enemy = await _ready_creep(Vector3(COLUMN.get_center().x, 0.0, 6.6))
	var hp := creep.health.hp
	creep.throw_along(Vector3.FORWARD)
	for i in 60:
		await physics_frames(1)
		if not creep.is_thrown():
			break
	check_near(hp - creep.health.hp, 25.0, "a bearing thing: the throw's 25", 0.01)
	check(_broken.is_empty(), "nothing breaks")
	return true


func test_a_small_thing_on_the_way_breaks_and_the_flight_goes_on() -> bool:
	_begin()
	await physics_frames(2)
	var creep: Enemy = await _ready_creep(Vector3(STOOL.get_center().x, 0.0, 6.6))
	creep.throw_along(Vector3.FORWARD)
	for i in 60:
		await physics_frames(1)
		if not creep.is_thrown():
			break
	check(_thing(1).is_broken(), "§2а.3 the stool breaks")
	check(creep.global_position.z < STOOL.position.y - 0.3, "§2а.3 and the flight goes on past it: z %.2f" % creep.global_position.z)
	return true


func test_knocked_into_a_cover_it_breaks_instead_of_the_wall_s_blow() -> bool:
	_begin()
	await physics_frames(2)
	var creep: Enemy = await _ready_creep(Vector3(0.0, 0.0, 5.3))
	var hp := creep.health.hp
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, null, Vector3.FORWARD, 14.0))
	await seconds(0.4)
	check(_thing(0).is_broken(), "§2а.6 knocked into the table: it breaks")
	check(not _broken.is_empty() and _broken[0][2] == Breakable.CAUSE_KNOCK, "by the knock")
	check_near(hp - creep.health.hp, 1.0, "§2а.6 no wall's blow: the blow alone", 0.01)
	var other: Enemy = await _ready_creep(Vector3(COLUMN.get_center().x, 0.0, 5.3))
	var other_hp := other.health.hp
	other.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, null, Vector3.FORWARD, 14.0))
	await seconds(0.4)
	var into_column := other_hp - other.health.hp
	check(into_column >= 1.0 + 30.0 - 0.01 and into_column <= 1.0 + 45.0 + 0.01, "control: into the column, the wall's blow §2.15 (§8яш.1: 30-45 by the speed): %.1f" % into_column)
	return true


func test_the_brute_charges_through_a_table_and_a_barrel_unstunned() -> bool:
	_begin(PackedVector2Array([Vector2(0.3, 1.0)]))
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	# Task 60.1: within brute/charge_max 11 m of it.
	player.teleport(Vector3(0.0, 0.0, -2.0))
	await physics_frames(3)
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(player, _arena.nav)
	brute.position = Vector3(0.0, 0.0, 8.5)
	add_node(brute)
	var windup := false
	for i in 900:
		await physics_frames(1)
		if brute.state == Brute.State.CHARGE_WINDUP:
			windup = true
			break
	check(windup, "control: the brute winds up its charge through the table")
	if not windup:
		return true
	check(brute.global_position.z > TABLE.end.y + 3.0 and absf(brute.global_position.x) < 1.0, "§2а.4 straight at the hero across the table: the table is no wall to its line, from %s" % brute.global_position)
	var outline := brute.charge_outline()
	check(outline[0].distance_to(outline[3]) > 8.5 - TABLE.end.y + 1.0, "§2а.4 its path runs on past the table")
	var barrel: EnvTarget = null
	for target in EnvTargets.targets(_arena):
		if target.kind == EnvTarget.KIND_BARREL:
			barrel = target
	check(barrel != null and brute.hazards_on_path().has(barrel), "§2а.8 the barrel on its path")
	await physics_frames(2)
	# Q-18 and §2а.8: a full zone, the white front of its timer, the ring round the barrel.
	var colours := _colours(brute.telegraph)
	check(colours.any(func(c: Color) -> bool: return c.r > 0.95 and c.g > 0.95 and c.b > 0.95), "Q-18 the white front of its timer")
	check(colours.any(func(c: Color) -> bool: return absf(c.a - Telegraph.fill_alpha()) < 0.006 and c.g < 0.5), "Q-18 the path a full zone: its fill 0.3")
	check(_ring_at(brute.telegraph, barrel.global_position, Brute.HAZARD_RING - Telegraph.HAZARD_RING_WIDTH * 0.5), "§2а.8 a ring round the barrel")
	var stunned_at_table := false
	var through := false
	for i in 240:
		await physics_frames(1)
		if brute.global_position.z < TABLE.position.y - 0.5 and not through:
			through = true
			stunned_at_table = brute.is_stunned()
		if brute.state != Brute.State.CHARGE and through:
			break
	check(_thing(0).is_broken(), "§2а.4 the table broken through")
	check(through and not stunned_at_table, "§2а.4 and on past it, unstunned")
	check(barrel != null and not barrel.is_breakable(), "§2а its charge set the barrel off")
	var causes := _broken.map(func(entry: Array) -> StringName: return entry[2])
	check(causes.has(Breakable.CAUSE_CHARGE), "by the charge: %s" % [causes])
	return true


func _colours(mark: Telegraph) -> Array[Color]:
	var out: Array[Color] = []
	for surface in mark.mesh.get_surface_count():
		var colours: PackedColorArray = mark.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
		out.append_array(Array(colours))
	return out


## True when the telegraph draws a strong red ring through `radius` round `centre`.
func _ring_at(mark: Telegraph, centre: Vector3, radius: float) -> bool:
	var probe := Vector2(centre.x, centre.z) + Vector2(radius, 0.0).rotated(TAU / Telegraph.CIRCLE_SEGMENTS * 0.5)
	for surface in mark.mesh.get_surface_count():
		var arrays := mark.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in range(0, points.size() - 2, 3):
			if colours[i].a < Telegraph.ALPHA_STRONG - 0.01:
				continue
			if Geometry2D.point_is_inside_triangle(probe, Vector2(points[i].x, points[i].z), Vector2(points[i + 1].x, points[i + 1].z), Vector2(points[i + 2].x, points[i + 2].z)):
				return true
	return false


func test_the_piston_s_strip_is_a_full_zone_with_its_timer() -> bool:
	var mark := Telegraph.new()
	add_node(mark)
	mark.show_path(Vector3.ZERO, Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, -1.5), 1.2)
	var colours := _colours(mark)
	check(colours.any(func(c: Color) -> bool: return absf(c.a - Telegraph.ALPHA_STRONG) < 0.006 and c.g < 0.5), "Q-18 its outline at full strength")
	check(colours.any(func(c: Color) -> bool: return c.r > 0.95 and c.g > 0.95 and c.b > 0.95), "Q-18 the white front of its timer")
	return true


func test_a_hazard_takes_three_heavy_blows_and_goes_off() -> bool:
	_begin(PackedVector2Array([Vector2(6.0, -2.0)]), PackedVector2Array([Vector2(12.0, -5.0)]), PackedVector2Array([Vector2(-12.0, -5.0)]))
	await physics_frames(3)
	var by_kind := {}
	for target in EnvTargets.targets(_arena):
		by_kind[target.kind] = target
	var barrel: EnvTarget = by_kind.get(EnvTarget.KIND_BARREL)
	var pipe: EnvTarget = by_kind.get(EnvTarget.KIND_PIPE)
	var panel: EnvTarget = by_kind.get(EnvTarget.KIND_PANEL)
	check(barrel != null and pipe != null and panel != null, "control: a barrel, a pipe, a panel")
	if barrel == null or pipe == null or panel == null:
		return true
	check_eq(barrel.hits_left(), 3, "§2а a hazard takes 3 heavy blows, as a cover")
	var near_panel := _creep(panel.global_position + panel.global_basis.z * 1.5)
	for i in 120:
		await physics_frames(1)
		if near_panel.is_active():
			break
	check(not near_panel.is_stunned(), "control: the creep by the panel is up")
	pipe.set_jet_clock(3.0)
	for target: EnvTarget in [barrel, pipe, panel]:
		var origin := target.global_position + target.global_basis.z * 1.0 + Vector3.UP
		if target == barrel:
			origin = target.global_position + Vector3(0.0, 1.0, 1.0)
		var aim := Enemy.flat(target.global_position - origin).normalized()
		Breakables.strike_arc(_arena, origin, aim, 1.5, deg_to_rad(60.0), false)
		check(not target.strike(false), "%s: a light blow" % target.kind)
		check_eq(target.hits_left(), 3, "%s: a light blow does not count" % target.kind)
		Breakables.strike_arc(_arena, origin, aim, 1.5, deg_to_rad(60.0), true)
		Breakables.strike_arc(_arena, origin, aim, 1.5, deg_to_rad(60.0), true)
		check_eq(target.hits_left(), 1, "%s: two heavy ones, one left" % target.kind)
		Breakables.strike_arc(_arena, origin, aim, 1.5, deg_to_rad(60.0), true)
	await physics_frames(2)
	check(not barrel.is_breakable(), "§2а the barrel blew up (§2.18)")
	check(pipe.is_jetting(), "§2а the pipe jets now (§2.17)")
	check(not panel.is_ready() and near_panel.is_stunned(), "§2а the panel discharged: spent, the creep by it stunned (§2.16)")
	var hazards := _broken.filter(func(entry: Array) -> bool: return entry[1] == &"hazard")
	check_eq(hazards.size(), 3, "Events.thing_broken for each, a hazard")
	return true


func test_a_module_of_the_drum_breaks_the_small_things_by_the_hero() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(Vector3(STOOL.get_center().x, 0.0, STOOL.end.y + 1.5))
	await physics_frames(70)
	var controller := DrumController.new()
	add_node(controller)
	var effects := ModuleEffects.new()
	add_node(effects)
	effects.setup(controller, player)
	check(not _thing(1).is_broken(), "control: whole before the module")
	effects.cast(&"wave")
	check(_thing(1).is_broken(), "§2а a module breaks the stool 1.5 m off")
	check(not _thing(0).is_broken(), "never a cover")
	check(not _broken.is_empty() and _broken[0][2] == Breakable.CAUSE_MODULE, "by the module")
	return true


## Rules §2а.10: a hazard gone off strikes everyone in its reach, whoever broke it
## too - the brute that charged into a panel takes its shock.
func test_the_brute_that_breaks_a_panel_takes_its_shock() -> bool:
	_begin(PackedVector2Array(), PackedVector2Array(), PackedVector2Array([Vector2(-12.0, -5.0)]))
	await physics_frames(3)
	var panel: EnvTarget = null
	for target in EnvTargets.targets(_arena):
		if target.kind == EnvTarget.KIND_PANEL:
			panel = target
	check(panel != null, "control: a panel")
	if panel == null:
		return true
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(null, _arena.nav)
	brute.position = panel.global_position + panel.global_basis.z * 1.2
	add_node(brute)
	for i in 120:
		await physics_frames(1)
		if brute.is_active():
			break
	check(not brute.is_stunned(), "control: the brute is up")
	Breakables.charge_through(brute, brute.global_position, brute.body_radius + Brute.CHARGE_REACH)
	check(not panel.is_ready(), "its charge set the panel off")
	check(brute.is_stunned(), "§2а.10 and the panel's shock stuns the brute that broke it")
	return true
