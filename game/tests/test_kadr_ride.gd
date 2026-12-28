## Rules §8яэ.4: the Kadrovik's ride between his desks - after the pad's window and «Раздел закрыт» he goes to another desk
## with no glass; the whole way red before he goes, bounces off the walls from «Взыскания» on; it strikes once and is left
## on foot; the last blow and a section's threshold on the way.
extends TestCase

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
const SOURCE := &"test_kadr_ride"
## Where no way between the desks goes: the hall's near corner.
const ASIDE := Vector3(-9.0, 0.0, 7.6)
const FRAME := 1.0 / 60.0
## From the last blow to the trophy (rules §8яэ.4): he sits by then.
const CLEAR_BEAT := 0.8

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


## Him in his own hall at desk `index`, the draws of `draws`, no attack of his own yet.
func _begin(index: int = 0, draws: int = 5, hero_at: Vector3 = ASIDE) -> void:
	if _room != null:
		_room.close()
		_room.hero.free()
		_room.arena.free()
	_knob(&"kadr/intro_sec", 0.05)
	_knob(&"kadr/first_desk", float(index))
	_room = FIGHT.new(self, hero_at, Vector2.ZERO, RoomTemplates.make(OfficeRooms.BOSS_HALL_ID, false, null, 7504))
	_kadr = _room.enemy(SCENE, Vector3.ZERO) as Kadrovik
	_kadr.seed_with(draws)
	await _until(func() -> bool: return not _kadr.waves.is_empty(), 1.0)


## His wave dropped, its attacks off the floor, the pad's window at its end: he sets off.
func _set_off() -> bool:
	_drop_wave()
	_kadr.open_window(Kadrovik.PAD, FRAME)
	return await _until(func() -> bool: return _kadr.window == Kadrovik.RIDE, 0.5)


func _drop_wave() -> void:
	_kadr.moves.cancel()
	_kadr.queue.clear()
	for group: StringName in [STAMP.GROUP, SHEET.SHEET_GROUP, RESOLUTION.GROUP, CIRCULAR.GROUP, FallingChunk.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.free()


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return condition.call()


func _seated() -> bool:
	return await _until(func() -> bool: return _kadr.window != Kadrovik.RIDE, 6.0)


func _blow(amount: float) -> float:
	var before := _kadr.health.hp
	_kadr.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, _room.hero, Vector3.ZERO, 0.0))
	return before - _kadr.health.hp


func _to_seat(place: Object) -> float:
	var at: Vector3 = place.get(&"at")
	return Flat.distance(_kadr.global_position, at)


## Off the pad to another desk every time, no glass till he sits there, his blows whole on the way; behind the glass
## none; then the next wave.
func test_a_window_a_ride_to_another_desk_a_wave() -> bool:
	await _begin()
	for i in 6:
		var from := _kadr.desks.now
		var waves := _kadr.waves.size()
		check(await _set_off(), "ride %d: after the pad he sets off" % i)
		var whole := true
		while _kadr.window == Kadrovik.RIDE:
			whole = whole and not _kadr.glass_up and is_equal_approx(_blow(1.0), 1.0)
			await physics_frames(1)
		check(whole, "ride %d: no glass on the way, each blow whole" % i)
		check(_kadr.desks.now != from, "ride %d: to another desk: %d after %d" % [i, _kadr.desks.now, from])
		check_near(_to_seat(_kadr.desks.his()), 0.0, "ride %d: he sits at it" % i, 0.05)
		check(_kadr.facing.dot(_kadr.desks.his().facing) > 0.99, "ride %d: facing the hall" % i)
		check(_kadr.glass_up and is_zero_approx(_blow(1.0)), "ride %d: the glass up, a blow refused" % i)
		check_eq(_kadr.waves.size(), waves + 1, "ride %d: the next wave" % i)
	return true


## The way of a section: its bounces, each by the law of reflection, inside the hall and over none of his desks; the
## whole of it red from the start.
func test_the_ways_bounces_by_the_section() -> bool:
	for section in 4:
		var most := roundi(Kadrovik.tuned(StringName("kadr/ride_bounces_%d" % (section + 1))))
		await _begin(section % 3, 40 + section)
		for i in 5:
			_kadr.section = section
			check(await _set_off(), "control: section %d, ride %d" % [section, i])
			var way := _kadr.ride.way
			var label := "section %d, %s" % [section, way]
			check_eq(way.size() - 2, most, "%s: its bounces" % label)
			_check_way(way, label)
			var lit := _kadr.find_children("RideMark*", "", false, false).filter(func(mark: Node) -> bool: return (mark as Telegraph).visible)
			check_eq(lit.size(), way.size() - 1, "%s: every leg red" % label)
			await _seated()
	return true


func _check_way(way: PackedVector3Array, label: String) -> void:
	var half := Kadrovik.tuned(&"kadr/ride_width") * 0.5
	for point in way:
		check(_kadr.hall().grow(-half).has_point(Vector2(point.x, point.z)), "%s: in the hall" % label)
	for i in way.size() - 1:
		check(not _kadr.desks.crosses(way[i], way[i + 1], half - 0.01), "%s: over no desk" % label)
	for i in range(1, way.size() - 1):
		var going := (way[i] - way[i - 1]).normalized()
		var out := (way[i + 1] - way[i]).normalized()
		var across := absf(going.x + out.x) < 0.02 and absf(going.z - out.z) < 0.02
		var along := absf(going.z + out.z) < 0.02 and absf(going.x - out.x) < 0.02
		check(across or along, "%s: the angle out the angle in: %s, %s" % [label, going, out])


## Any spot of the red is left on foot before he comes there: free floor off it no farther than the hero runs in the
## warning and his way to the spot, less a quarter of a second to see it.
func test_the_red_is_left_on_foot() -> bool:
	var half := Kadrovik.tuned(&"kadr/ride_width") * 0.5
	for section: int in [0, 2, 3]:
		await _begin(section % 3, 60 + section)
		for i in 6:
			_kadr.section = section
			await _set_off()
			var way := _kadr.ride.way
			check_eq(_caught(way, half), 0, "section %d, %s: spots with no way out" % [section, way])
			await _seated()
	return true


func _caught(way: PackedVector3Array, half: float) -> int:
	var layout := _kadr.nav.layout()
	var caught := 0
	for x in range(-23, 24):
		for z in range(-17, 18):
			var spot := Vector3(x * 0.5, 0.0, z * 0.5)
			if _off_way(spot, way) > half or not layout.is_free(Vector2(spot.x, spot.z), Hero.BODY_RADIUS):
				continue
			var reach := (Kadrovik.tuned(&"kadr/ride_warn") + _comes(spot, way, half) - 0.25) * Tuning.f(&"player/speed", 7.0)
			caught += int(not _has_way_out(spot, way, half, reach))
	return caught


## Free floor off the red on a straight line from `spot`, `reach` metres at most.
func _has_way_out(spot: Vector3, way: PackedVector3Array, half: float, reach: float) -> bool:
	var layout := _kadr.nav.layout()
	for step in 24:
		var along := Vector3.RIGHT.rotated(Vector3.UP, TAU * step / 24.0)
		var far := 0.5
		while far <= reach and layout.is_free(Vector2(spot.x + along.x * far, spot.z + along.z * far), Hero.BODY_RADIUS):
			if _off_way(spot + along * far, way) > half + Hero.BODY_RADIUS:
				return true
			far += 0.25
	return false


## The seconds he goes his way before he strikes at `spot`.
static func _comes(spot: Vector3, way: PackedVector3Array, half: float) -> float:
	var gone := 0.0
	for i in way.size() - 1:
		var near := Geometry3D.get_closest_point_to_segment(spot, way[i], way[i + 1])
		if Flat.distance(spot, near) <= half + Hero.BODY_RADIUS:
			return maxf(gone + Flat.distance(way[i], near) - half - Hero.BODY_RADIUS, 0.0) / Kadrovik.tuned(&"kadr/ride_speed")
		gone += Flat.distance(way[i], way[i + 1])
	return 0.0


static func _off_way(spot: Vector3, way: PackedVector3Array) -> float:
	var near := INF
	for i in way.size() - 1:
		near = minf(near, Flat.distance(spot, Geometry3D.get_closest_point_to_segment(spot, way[i], way[i + 1])))
	return near


## Standing on the way he is struck once, where two legs cross too; off it - never.
func test_it_strikes_once() -> bool:
	await _begin(1)
	for on_way: bool in [true, false]:
		_kadr.section = 2
		check(await _set_off(), "control: he sets off")
		var way := _kadr.ride.way
		_room.hero.teleport(way[0].lerp(way[1], 0.6) if on_way else _off_spot(way))
		var hits: Array[float] = []
		var hp := _room.hero.health.hp
		while _kadr.window == Kadrovik.RIDE:
			await physics_frames(1)
			if _room.hero.health.hp < hp:
				hits.append(hp - _room.hero.health.hp)
				hp = _room.hero.health.hp
				# Back under him, where he may meet him again.
				_room.hero.teleport(way[-1])
		check_eq(hits.size(), 1 if on_way else 0, "%s: blows %s" % ["on the way" if on_way else "off it", hits])
	return true


func _off_spot(way: PackedVector3Array) -> Vector3:
	var half := Kadrovik.tuned(&"kadr/ride_width") * 0.5 + Hero.BODY_RADIUS + 0.2
	for x in range(-8, 9):
		var spot := Vector3(x, 0.0, 2.0)
		if _off_way(spot, way) > half and _off_way(spot, PackedVector3Array([way[-1], _kadr.global_position])) > half:
			return spot
	return ASIDE


## The hero in his seat as he comes: moved out before the desk, he walks on; the desk is his, not the hero's.
func test_the_hero_in_his_seat_is_moved_out() -> bool:
	for index in 3:
		await _begin(index)
		check(await _set_off(), "control: from desk %d" % index)
		var hero := _room.hero
		while _kadr.window == Kadrovik.RIDE:
			for place in _kadr.desks.places:
				if Flat.distance(place.at, _kadr.ride.way[-1]) < 4.5 and Flat.distance(_kadr.global_position, place.at) > 2.5:
					hero.teleport(place.at)
			await physics_frames(1)
		await physics_frames(5)
		_drop_wave()
		var off := Flat.of(hero.global_position - _kadr.global_position)
		check(off.length() >= _kadr.body_radius + Hero.BODY_RADIUS - 0.05, "from desk %d: he is off him: %s" % [index, off])
		var before := hero.global_position
		for i in 20:
			hero.move_and_collide(_kadr.facing * 0.1)
		check(Flat.distance(before, hero.global_position) > 1.5, "from desk %d: and walks off: %s" % [index, hero.global_position])
	return true


## A section's threshold taken on the way: he comes to his desk, then «Раздел закрыт» with no glass between, a ride, the new
## section's wave; the page's blows and its ride's take no other section.
func test_a_section_closed_on_the_way() -> bool:
	await _begin()
	await _set_off()
	_blow(100000.0)
	check_near(_kadr.health.hp, _kadr.health.max_hp * Kadrovik.tuned(&"kadr/section_2"), "no lower than the threshold", 1.0)
	check_eq(_kadr.window, Kadrovik.RIDE, "he rides on")
	var glass := false
	while _kadr.window != Kadrovik.PAGE:
		glass = glass or _kadr.glass_up
		await physics_frames(1)
	check(not glass, "no glass before «Раздел закрыт»")
	check_eq(_kadr.section, 1, "the next section")
	check_near(_to_seat(_kadr.desks.his()), 0.0, "at his desk", 0.05)
	check(await _until(func() -> bool: return _kadr.window == Kadrovik.RIDE, Kadrovik.tuned(&"kadr/page_sec") + 0.5), "after it he rides")
	_blow(100000.0)
	await _seated()
	await physics_frames(3)
	check_eq(_kadr.section, 1, "one section a window")
	check(_kadr.glass_up, "at the desk the glass, the section's wave")
	return true


## His last blow on the way: the red and the blow gone, he ends at a desk, his trophy before it, on the hall's floor.
func test_the_last_blow_on_the_way() -> bool:
	for late: bool in [false, true]:
		await _begin(0, 9)
		_kadr.section = 3
		await _set_off()
		if late:
			await seconds(Kadrovik.tuned(&"kadr/ride_warn") + 0.3)
		var way := _kadr.ride.way
		_blow(100000.0)
		check(_kadr.is_fallen(), "control: dead")
		var trophy := _kadr.trophy_spot(Callable())
		_room.hero.teleport(way[1].lerp(way[2], 0.5))
		var hp := _room.hero.health.hp
		await physics_frames(2)
		var lit := _kadr.find_children("RideMark*", "", false, false).filter(func(mark: Node) -> bool: return (mark as Telegraph).visible)
		check_eq(lit.size(), 0, "no red left")
		await seconds(CLEAR_BEAT)
		check_near(Flat.distance(trophy, _kadr.desk_front()), 0.0, "his trophy before that desk, asked on the way", 0.05)
		check_near(_to_seat(_kadr.desks.his()), 0.0, "he ends at a desk", 0.05)
		check_near(_room.hero.health.hp, hp, "it hurts nobody", 0.01)
		check(_kadr.nav.layout().is_free(Vector2(_kadr.desk_front().x, _kadr.desk_front().z), Hero.BODY_RADIUS), "free floor before it")
		check(not _room.arena.layout.blocks.is_empty(), "his desks stand")
	return true


## The same seed - the same fight: its slots, its windows, its desks, its ways.
func test_the_same_seed_the_same_fight() -> bool:
	_knob(&"kadr/wave_most", 2.0)
	_knob(&"kadr/pad_sec", 0.2)
	var fights: Array[String] = []
	for draws: int in [77, 77, 78]:
		await _begin(0, draws)
		var told: Array[String] = []
		while _kadr.windows.size() < 7:
			var count := _kadr.windows.size()
			await _until(func() -> bool: return _kadr.windows.size() > count, 10.0)
			told.append("%s %s %s" % [_kadr.windows[-1]["kind"], _kadr.desks.now, _kadr.ride.way])
		fights.append("%s %s" % [_kadr.waves, told])
	check_eq(fights[1], fights[0], "one seed")
	check(fights[2] != fights[0], "control: another seed - another fight")
	return true
