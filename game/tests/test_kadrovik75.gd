## Task 75.4 (docs/tasks/75_playtest_task74.md, the author 17.12: «мы обсуждали что он
## будет стоять у стены а он в центре»; «нужно добавить ему рандома / сейчас атаки почти
## всегда зациклены по очереди»; «он может запускать бумажные волны волной по 3-4 штуки /
## запустить бумажную волну и продолжать штампами спамить»; «не совсем понимаю когда
## дамажит волна бумаг»; design.md §8яэ.4): the Kadrovik by his hall's far wall, the
## gaps of his rings on the hall's side; his attacks out of a bag by the run's seed, never
## one twice running (task 78.5: the wave's singles and doubles, KadrWave); a series of 3-4
## rings, a ring under his stamps; the ring hurts where it is drawn - its sheets over its
## band, no hole in it.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
const MOVES := preload("res://enemies/kadr_moves.gd")
const KadrWave := preload("res://enemies/kadr_wave.gd")
const SOURCE := &"test_kadrovik75"
const FRAME := 1.0 / 60.0
## The hero's body (player.tscn: radius 0.4).
const HERO_WIDTH := 0.8

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## Him standing, not fighting (his intro long): his steps by hand. `layout` - his own hall's, else a bare 24 x 18.
func _still(hero_at: Vector3 = Vector3(0.0, 0.0, 5.0), layout: RoomLayout = null) -> Kadrovik:
	_knob(&"kadr/intro_sec", 1000.0)
	if layout == null:
		layout = RoomLayout.new()
		layout.id = &"kadr_test"
		layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(hero_at.x, hero_at.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero_at
	add_node(_player)
	_player.control_enabled = false
	var kadr := KADR_SCENE.instantiate() as Kadrovik
	kadr.setup(_player, _arena.nav)
	kadr.position = Vector3.ZERO
	_arena.add_child(kadr)
	return kadr


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return condition.call()


func _rings() -> Array[Node]:
	return tree.get_nodes_in_group(CIRCULAR.GROUP)


func _free_all() -> void:
	for group: StringName in [CIRCULAR.GROUP, STAMP.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.free()


# --- by the wall ---------------------------------------------------------------------------

## His seat in t3_boss_hall: by the far wall (the hero's spawn by the near one), his body
## so close to it no hero goes round behind him, nothing of the room in it; he faces the hall.
func test_he_sits_by_the_far_wall() -> bool:
	var layout := Offices.make(OfficeRooms.BOSS_HALL_ID, false, null, 7504)
	var far := -layout.size.y * 0.5
	var desk := OfficeRooms.BOSS_DESK
	check(desk.y < far + 3.0, "by the far wall: %s (the wall at %.1f)" % [desk, far])
	check(layout.player_spawn.y > 0.0, "the hero comes in by the near wall: %s" % layout.player_spawn)
	var kadr := _still(Vector3(0.0, 0.0, 6.0), layout)
	await physics_frames(3)
	var behind := desk.y - kadr.body_radius - far
	check(behind < HERO_WIDTH, "no way round behind him: %.2f m" % behind)
	for rect in layout.obstacles:
		var nearest := Vector2(clampf(desk.x, rect.position.x, rect.end.x), clampf(desk.y, rect.position.y, rect.end.y))
		check(nearest.distance_to(desk) >= kadr.body_radius, "nothing of the room in his body: %s" % rect)
	var seat := _arena.to_global(Vector3(desk.x, 0.0, desk.y))
	check_near(Flat.distance(kadr.global_position, seat), 0.0, "at his desk", 0.05)
	check(kadr.facing.dot(Vector3.BACK) > 0.99, "facing the hall: %s" % kadr.facing)
	check(kadr.desk_front().z > kadr.global_position.z + 1.0, "his desk's front in the hall")
	return true


## §8яэ.4: he does not move - his own «Архив кольцом» round the hero at his desk (or beside it) lays a
## stack over his body, and the stone sets out whoever stands under it (§8в.16) but him: he stays at
## his desk. (Was red on 548958d5: set out 1.7-3.5 m into the hall.)
func test_his_archive_ring_leaves_him_at_his_desk() -> bool:
	var desk := OfficeRooms.BOSS_DESK
	for hero_at: Vector3 in [Vector3(desk.x, 0.0, desk.y + 1.8), Vector3(desk.x + 1.8, 0.0, desk.y - 0.4)]:
		var layout := Offices.make(OfficeRooms.BOSS_HALL_ID, false, null, 7504)
		var kadr := _still(hero_at, layout)
		await physics_frames(3)
		var seat := kadr.global_position
		kadr.moves.call(&"cancel")
		kadr.moves.call(&"run", &"archive_ring", 15.0)
		var stacks := 0
		var waited := 0.0
		while waited < 1.5:
			_player.global_position = hero_at
			_player.velocity = Vector3.ZERO
			stacks = maxi(stacks, tree.get_nodes_in_group(BossChunk.GROUP).size())
			await physics_frames(1)
			waited += FRAME
		check(stacks > 0, "hero at %s: his ring was laid" % hero_at)
		check_near(Flat.distance(kadr.global_position, seat), 0.0, "hero at %s: he stays at his desk" % hero_at, 0.05)
		for node in tree.get_nodes_in_group(BossChunk.GROUP):
			node.free()
		kadr.free()
		_player.free()
		_arena.free()
	return true


## His rings' gaps on the hall's side - none into his wall (task 75.4: by the wall a ring is an arc).
func test_ring_gaps_face_the_hall() -> bool:
	var kadr := _still()
	await physics_frames(2)
	var front := atan2(kadr.facing.z, kadr.facing.x)
	var most := deg_to_rad(MOVES.FRONT_ARC) * 0.5 + 0.001
	for i in 40:
		kadr.section = i % 4
		var gaps: Array[Vector2] = kadr.moves.call(&"ring_gaps")
		check_eq(gaps.size(), int(kadr.moves.call(&"gap_count")), "section %d: its gaps (85.2)" % kadr.section)
		for gap in gaps:
			check(absf(angle_difference(gap.x, front)) <= most, "a gap on the hall's side: %.0f deg off" % rad_to_deg(angle_difference(gap.x, front)))
	return true


# --- random order ---------------------------------------------------------------------------

func _draws(kadr: Kadrovik, count: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in count:
		out.append(kadr.wave.call(&"draw", &"single"))
	return out


## A section's singles out of their bag (task 78.5: the wave's slots, KadrWave): each of them once in its first
## draws, in an order of the run's seed (another seed - another order, the same seed - the same); never one twice
## running. (The doubles' bag and its weights - test_kadrovik78.)
func test_chains_come_out_of_a_bag() -> bool:
	var kadr := _still()
	await physics_frames(2)
	var section: Array = KadrWave.SINGLES[0]
	var orders: Array = []
	for value in 8:
		kadr.seed_with(7500 + value)
		var draws := _draws(kadr, 40)
		var first := draws.slice(0, section.size())
		var sorted_first := first.duplicate()
		sorted_first.sort()
		var sorted_section := section.duplicate()
		sorted_section.sort()
		check_eq(sorted_first, sorted_section, "seed %d: each single of «Анкета» once first: %s" % [value, first])
		for i in range(1, draws.size()):
			check(draws[i] != draws[i - 1], "seed %d: never twice running (%s at %d)" % [value, draws[i], i])
		orders.append(first)
	var distinct: Array = []
	for order in orders:
		if not distinct.has(order):
			distinct.append(order)
	check(distinct.size() >= 4, "no turn: %d orders of 8 seeds" % distinct.size())
	kadr.seed_with(7500)
	check_eq(_draws(kadr, section.size()), orders[0], "the same seed, the same order")
	return true


## Engineering §6.2 (a fight by its seed): with no seed given (a test, a scene of his own) he still draws by
## a seed of his own - two of him draw the same, whatever their nodes. (Was red on 548958d5: by his
## instance id.)
func test_unseeded_he_draws_the_same() -> bool:
	var orders: Array = []
	for i in 2:
		var kadr := _still()
		await physics_frames(2)
		orders.append(_draws(kadr, 12))
		kadr.free()
		_player.free()
		_arena.free()
	check_eq(orders[1], orders[0], "two of him with no seed: the same draws")
	return true


## Every section has its combos among its doubles: a series of rings and a ring under stamps (from «Анкета»).
func test_every_section_has_its_combos() -> bool:
	for index in KadrWave.DOUBLES.size():
		var section: Array = KadrWave.DOUBLES[index]
		var burst := section.any(func(step: StringName) -> bool: return String(step).contains("circular_burst"))
		var under := section.any(func(step: StringName) -> bool: return String(step).contains("circular") and String(step).contains("+stamp"))
		check(burst, "section %d: a series of rings" % index)
		check(under, "section %d: a ring under stamps" % index)
	return true


# --- at once ---------------------------------------------------------------------------------

## «Циркуляр» in a series: kadr/burst_count rings (late kadr/burst_count_late) kadr/burst_gap
## apart - no shorter than the dash's turn - each with its gaps; near the wave's end fewer, two at least.
func test_a_series_of_rings() -> bool:
	var kadr := _still()
	await physics_frames(2)
	var gap := Tuning.f(&"kadr/burst_gap", 0.0)
	check(gap >= Tuning.f(&"player/dash_duration", 0.0) + Tuning.f(&"player/dash_cooldown", 0.0) - 0.001, "the rings no closer than the dash's turn: %.2f s" % gap)
	var sent: Array = kadr.moves.get(&"circulars")
	for case: Array in [[0, &"kadr/burst_count"], [2, &"kadr/burst_count_late"]]:
		_free_all()
		sent.clear()
		kadr.section = case[0]
		var count := roundi(Tuning.f(case[1], 0.0))
		check(count >= 2 and count <= 4, "2-4 rings (85.2: 2 before «Взыскания»): %d" % count)
		var hold: float = kadr.moves.call(&"run", &"circular_burst")
		check_eq(sent.size(), 1, "section %d: the first ring at once" % case[0])
		# Each ring looked at as it comes (an early one may be gone past the walls by the last).
		var gaps_of: Dictionary = {}
		var waited := 0.0
		while waited < gap * float(count) + 0.2:
			for ring in _rings():
				if not gaps_of.has(ring.get_instance_id()):
					gaps_of[ring.get_instance_id()] = (ring.get(&"gaps") as Array).size()
			await physics_frames(1)
			waited += FRAME
		check_eq(sent.size(), count, "section %d: %d rings" % [case[0], count])
		check_eq(gaps_of.size(), count, "each seen")
		var want := int(kadr.moves.call(&"gap_count"))
		check(gaps_of.values().all(func(n: int) -> bool: return n == want), "each with its gaps: %s" % [gaps_of.values()])
		check(hold >= gap * float(count - 1), "the chain waits for the series: %.2f" % hold)
	_free_all()
	sent.clear()
	kadr.section = 0
	kadr.moves.call(&"run", &"circular_burst", 1.5)
	await _until(func() -> bool: return false, gap * 3.0 + 0.2)
	check_eq(sent.size(), 2, "the wave near its end: two, no more")
	return true


## «a+b» at once: a ring and the run of stamps in the same moment.
func test_a_ring_under_stamps() -> bool:
	var kadr := _still()
	await physics_frames(2)
	_free_all()
	var hold: float = kadr.moves.call(&"run", &"circular+stamp_run")
	check_eq(_rings().size(), 1, "the ring")
	check_eq(tree.get_nodes_in_group(STAMP.GROUP).size(), 1, "and the first stamp at once")
	var ring_hold := Tuning.f(&"kadr/ring_warn", 0.0) + Tuning.f(&"kadr/ring_hold", 0.0)
	check(hold >= ring_hold - 0.001, "the chain waits for the longer: %.2f" % hold)
	return true


# --- what hurts is what is drawn --------------------------------------------------------------

## The ring's sheets on its band, none in its gaps; it strikes the hero standing as the band
## reaches his body. (Task 77.5: the sheets apart, each read, not close - test_paper_ring77.)
func test_the_band_is_what_hurts() -> bool:
	_knob(&"player/max_hp", 1000.0)
	var kadr := _still(Vector3(0.0, 0.0, 6.0))
	await physics_frames(2)
	_free_all()
	kadr.section = 2
	kadr.moves.call(&"run", &"circular")
	var ring := _rings()[0] as Node3D
	check((ring.call(&"sheet_spots") as PackedVector3Array).is_empty(), "no sheets in its red before it goes")
	check(await _until(func() -> bool: return float(ring.call(&"reach")) >= 4.0, 2.0), "it went out")
	var spots: PackedVector3Array = ring.call(&"sheet_spots")
	var now := float(ring.call(&"reach"))
	check(spots.size() >= 8, "sheets on it: %d" % spots.size())
	for spot in spots:
		var off := Vector2(spot.x, spot.z)
		check(absf(off.length() - now) < 0.01, "a sheet on the band: %.2f of %.2f" % [off.length(), now])
		check(not bool(ring.call(&"in_gap", off.angle())), "no sheet in a gap")
	# The hero standing (out of its gaps): struck as the band reaches him (task 85.2: a ring of «Анкета» with none).
	_free_all()
	kadr.section = 0
	_knob(&"kadr/ring_gaps_early", 0.0)
	var hp := _player.health.hp
	var at := Vector2(_player.global_position.x, _player.global_position.z).length()
	kadr.moves.call(&"run", &"circular")
	ring = _rings()[0] as Node3D
	check(await _until(func() -> bool: return _player.health.hp < hp, 3.0), "struck")
	var reach := float(ring.call(&"reach"))
	var most := Tuning.f(&"kadr/ring_width", 0.0) * 0.5 + HERO_WIDTH * 0.5 + kadr.fast(&"kadr/ring_speed") * FRAME * 2.0
	check(absf(reach - at) <= most, "struck as the band met his body: the band at %.2f, he at %.2f" % [reach, at])
	return true
