## Rules §8яэ.4: the Kadrovik's three desks - he sits at any of them, in his hall as the game builds it; a desk stops
## the hero on foot and lets his dash through; every attack comes out of the desk he sits at into the hall, and is left on
## foot no worse than from the desk by the far wall.
extends TestCase

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
const SOURCE := &"test_kadr_desks"
const HERO_AT := Vector3(0.0, 0.0, 2.0)
const DESKS := 3
## The institution's rule of gaps: flush, or a narrow way at least.
const FLUSH := 0.1
const NARROW := 1.8

var _room: FIGHT
var _kadr: Kadrovik


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	if _room != null:
		_room.close()
		_room = null
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## Him at desk `index` of his own hall, no chain of his own (his intro long), the hero at `hero_at`.
func _at_desk(index: int, hero_at: Vector3 = HERO_AT) -> void:
	_leave()
	_knob(&"kadr/intro_sec", 1000.0)
	_knob(&"kadr/first_desk", float(index))
	_room = FIGHT.new(self, hero_at, Vector2.ZERO, RoomTemplates.make(OfficeRooms.BOSS_HALL_ID, false, null, 7504))
	_kadr = _room.enemy(SCENE, Vector3.ZERO) as Kadrovik
	await physics_frames(3)


func _leave() -> void:
	if _room == null:
		return
	_room.close()
	_room.hero.free()
	_room.arena.free()
	_room = null


func _attacks(group: StringName) -> Array[Node]:
	return tree.get_nodes_in_group(group).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())


func _clear() -> void:
	_kadr.moves.cancel()
	for group: StringName in [STAMP.GROUP, SHEET.SHEET_GROUP, RESOLUTION.GROUP, CIRCULAR.GROUP, FallingChunk.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.free()


func _in_hall(at: Vector3) -> bool:
	return _kadr.hall().has_point(Vector2(at.x, at.z))


## His seat, his desk and the room's things: he looks into the hall, nothing of the room is on him or on his desk, no gap by
## a desk the hero could be caught in, the ways in clear.
func test_he_sits_at_each_of_his_desks() -> bool:
	var layout := RoomTemplates.make(OfficeRooms.BOSS_HALL_ID, false, null, 7504)
	for index in DESKS:
		await _at_desk(index)
		var seat: Vector2 = OfficeRooms.BOSS_DESKS[index][0]
		var here := Vector2(_kadr.global_position.x, _kadr.global_position.z)
		check_near(here.distance_to(seat), 0.0, "desk %d: he is at it" % index, 0.01)
		var ahead := _kadr.global_position + _kadr.facing * 12.0
		check(_in_hall(ahead), "desk %d: he faces the hall: %s" % [index, _kadr.facing])
		check(_kadr.nav == null or _kadr.nav.layout().is_free(Vector2(_kadr.desk_front().x, _kadr.desk_front().z), Player.BODY_RADIUS),
			"desk %d: free floor before it" % index)
		var solids := _kadr.desks.his().solids
		for rect: Rect2 in layout.obstacles:
			var gap := INF
			for solid: Rect2 in solids:
				gap = minf(gap, _gap(solid, rect))
				check(not solid.grow(-0.01).intersects(rect), "desk %d: nothing of the room in it: %s" % [index, rect])
			check(gap <= FLUSH or gap >= NARROW or index == 0, "desk %d: %.2f m to %s - no trap" % [index, gap, rect])
		for solid: Rect2 in solids:
			for way: Vector2 in layout.entry_points:
				check(not solid.grow(Player.BODY_RADIUS * 2.0).has_point(way), "desk %d: the way in at %s is clear" % [index, way])
	return true


static func _gap(a: Rect2, b: Rect2) -> float:
	return Vector2(maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0),
		maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)).length()


## An empty desk: on foot the hero stops at it, a dash takes him through; the clerks' ways go round it.
func test_an_empty_desk_stops_a_walk_and_lets_a_dash_through() -> bool:
	await _at_desk(1)
	var start := Vector3(2.6, 0.0, -7.6)
	var hero := _room.hero
	hero.teleport(start)
	await physics_frames(2)
	for i in 60:
		hero.move_and_collide(Vector3(-0.1, 0.0, 0.0))
	check(hero.global_position.x > 1.7, "on foot he stops at it: x %.2f" % hero.global_position.x)
	hero.teleport(start)
	await physics_frames(2)
	hero.control_enabled = true
	hero.dash_toward(Vector3.LEFT)
	await physics_frames(30)
	check(hero.global_position.x < -1.6, "his dash goes through it: x %.2f" % hero.global_position.x)
	var nav := _room.arena.nav
	check(not nav.is_walkable_line(Vector3(3.0, 0.0, -7.6), Vector3(-3.0, 0.0, -7.6)), "a clerk's way goes round it")
	return true


## Each of his attacks alone, from each desk: it begins and lands in the hall, on the side he faces.
func test_every_attack_goes_into_the_hall_from_every_desk() -> bool:
	for index in DESKS:
		await _at_desk(index)
		var label := "desk %d" % index
		var way := _kadr.facing
		var seat := _kadr.global_position
		_kadr.section = 2
		for step: StringName in [&"stamp", &"stamp_run", &"visa", &"visa_across"]:
			_clear()
			_kadr.moves.run(step)
			await seconds(1.2)
			var stamps := _attacks(STAMP.GROUP)
			check(not stamps.is_empty(), "control: %s, %s laid its plates" % [label, step])
			for stamp: Node in stamps:
				check(_in_hall((stamp as Node3D).global_position), "%s, %s: a plate in the hall" % [label, step])
		for step: StringName in [&"sheets", &"sheets_cross"]:
			_clear()
			_kadr.moves.run(step)
			var hp := _room.hero.health.hp
			await seconds(Kadrovik.tuned(&"kadr/sheet_warn") + 0.1)
			var sheets := _attacks(SHEET.SHEET_GROUP)
			check(not sheets.is_empty(), "control: %s, %s flung" % [label, step])
			for sheet: Node in sheets:
				check((sheet as Rivet).direction.dot(way) > 0.0, "%s, %s: a sheet flies into the hall" % [label, step])
			await seconds(2.0)
			check(_room.hero.health.hp < hp, "%s, %s: it reaches the hero standing in the hall's middle" % [label, step])
		for step: StringName in [&"archive_back", &"archive_ring"]:
			_clear()
			_kadr.moves.run(step)
			var piles := _attacks(FallingChunk.GROUP)
			check(not piles.is_empty(), "control: %s, %s laid" % [label, step])
			for pile: Node in piles:
				var at := (pile as Node3D).global_position
				check(_in_hall(at) and not _kadr.desks.covers(at, 0.0), "%s, %s: a pile on the hall's floor" % [label, step])
		_clear()
		_kadr.moves.run(&"sign")
		await seconds(Kadrovik.tuned(&"kadr/sign_windup") + Kadrovik.tuned(&"kadr/sign_sec"))
		check(Flat.distance(_room.hero.global_position, _kadr.desk_front()) < 1.0, "%s: «Подпишите здесь» draws him to it" % label)
		check((_room.hero.global_position - seat).dot(way) > 0.0, "%s: before it, on the hall's side" % label)
	return true


## «Резолюция»: from his side of the hall along the way he faces, wherever the hero is; crossed - the other across it.
func test_the_line_goes_from_his_side() -> bool:
	for index in DESKS:
		for hero_at: Vector3 in [HERO_AT, Vector3(5.0, 0.0, -4.0), Vector3(-5.0, 0.0, 6.0)]:
			await _at_desk(index, hero_at)
			var along_z := absf(_kadr.facing.z) > 0.5
			_kadr.moves.run(&"resolution")
			var line := _attacks(RESOLUTION.GROUP)[0] as RESOLUTION
			var way := Vector3(0.0, 0.0, line.sign_way) if line.along_z else Vector3(line.sign_way, 0.0, 0.0)
			check(way.dot(_kadr.facing) > 0.9, "desk %d, the hero at %s: the line goes the way he faces" % [index, hero_at])
			var behind := (line.front - (_kadr.global_position.z if along_z else _kadr.global_position.x)) * line.sign_way
			check(behind < 0.0, "desk %d: it starts at his wall" % index)
			_clear()
			_kadr.moves.run(&"resolution_cross")
			var axes := _attacks(RESOLUTION.GROUP).map(func(node: Node) -> bool: return (node as RESOLUTION).along_z)
			check(axes.size() == 2 and axes.has(true) and axes.has(false), "desk %d: crossed - one along each axis" % index)
	return true


## A ring left on foot: of the floor's spots and the draws of its gaps - the share from which a gap's nearest free
## floor is reached at a run before the band comes. From a side desk no smaller than from the one by the far wall.
func test_a_ring_is_left_on_foot_no_worse_than_from_the_far_wall() -> bool:
	for section: int in [0, 2]:
		var shares: Array[float] = []
		for index in DESKS:
			await _at_desk(index)
			_kadr.section = section
			_kadr.seed_with(123)
			shares.append(_left_on_foot())
		for index in range(1, DESKS):
			check(shares[index] >= shares[0] - 0.01, "section %d, desk %d: %.3f of the floor, from the far wall %.3f" % [section, index, shares[index], shares[0]])
		check(shares[0] > 0.5, "control: section %d, the far wall's %.3f" % [section, shares[0]])
	return true


func _left_on_foot() -> float:
	var seat := Vector2(_kadr.global_position.x, _kadr.global_position.z)
	var starts := _kadr.body_radius + 0.6
	var out := 0
	var all := 0
	for draw in 200:
		var gaps: Array[Vector2] = _kadr.moves.ring_gaps()
		for x in range(-11, 12):
			for z in range(-8, 9):
				var spot := Vector2(x, z)
				if spot.distance_to(seat) < starts or not _kadr.nav.layout().is_free(spot, Player.BODY_RADIUS):
					continue
				all += 1
				out += int(gaps.any(func(gap: Vector2) -> bool: return _reaches(seat, spot, gap, starts)))
	return float(out) / float(all)


## He runs round his seat from `spot` into `gap` before a ring begun at `starts` metres reaches him.
func _reaches(seat: Vector2, spot: Vector2, gap: Vector2, starts: float) -> bool:
	var off := spot - seat
	var far := off.length()
	var time := _kadr.quick(&"kadr/ring_warn") + (far - starts - Player.BODY_RADIUS) / _kadr.fast(&"kadr/ring_speed") - 0.25
	var turn := angle_difference(off.angle(), gap.x)
	var need := maxf(absf(turn) - gap.y + Player.BODY_RADIUS / far, 0.0)
	var to := seat + off.rotated(signf(turn) * need)
	return need * far <= maxf(time, 0.0) * Tuning.f(&"player/speed", 7.0) and _kadr.nav.layout().is_free(to, Player.BODY_RADIUS)
