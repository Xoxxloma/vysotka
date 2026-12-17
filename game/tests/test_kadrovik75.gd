## Task 75.4 (docs/tasks/75_playtest_task74.md, the author 17.12: «мы обсуждали что он
## будет стоять у стены а он в центре»; «нужно добавить ему рандома / сейчас атаки почти
## всегда зациклены по очереди»; «он может запускать бумажные волны волной по 3-4 штуки /
## запустить бумажную волну и продолжать штампами спамить»; «не совсем понимаю когда
## дамажит волна бумаг»; design.md §8яэ.4): the Kadrovik by his hall's far wall, the
## gaps of his rings on the hall's side; his chains out of a bag by the run's seed, never
## one twice running; a series of 3-4 rings, a ring under his stamps; the ring hurts where
## it is drawn - its sheets over its band, no hole in it.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
const MOVES := preload("res://enemies/kadr_moves.gd")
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
	check_near(Enemy.flat_distance(kadr.global_position, seat), 0.0, "at his desk", 0.05)
	check(kadr.facing.dot(Vector3.BACK) > 0.99, "facing the hall: %s" % kadr.facing)
	check(kadr.desk_front().z > kadr.global_position.z + 1.0, "his desk's front in the hall")
	return true


## His rings' gaps on the hall's side - none into his wall (task 75.4: by the wall a ring is an arc).
func test_ring_gaps_face_the_hall() -> bool:
	var kadr := _still()
	await physics_frames(2)
	var front := atan2(kadr.facing.z, kadr.facing.x)
	var most := deg_to_rad(MOVES.FRONT_ARC) * 0.5 + 0.001
	for i in 40:
		var gaps: Array[Vector2] = kadr.moves.call(&"ring_gaps")
		check_eq(gaps.size(), roundi(Tuning.f(&"kadr/ring_gaps", 0.0)), "kadr/ring_gaps gaps")
		for gap in gaps:
			check(absf(angle_difference(gap.x, front)) <= most, "a gap on the hall's side: %.0f deg off" % rad_to_deg(angle_difference(gap.x, front)))
	return true


# --- random order ---------------------------------------------------------------------------

func _draws(kadr: Kadrovik, count: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in count:
		kadr.chain = kadr.draw_chain()
		out.append(kadr.chain)
	return out


## A section's chains out of its bag: each of them once in its first draws, in an order of
## the run's seed (another seed - another order, the same seed - the same); never one twice running.
func test_chains_come_out_of_a_bag() -> bool:
	var kadr := _still()
	await physics_frames(2)
	var section: Array = Kadrovik.SECTION_CHAINS[0]
	var orders: Array = []
	for value in 8:
		kadr.chain = &""
		kadr.seed_with(7500 + value)
		var draws := _draws(kadr, 40)
		var first := draws.slice(0, section.size())
		var sorted_first := first.duplicate()
		sorted_first.sort()
		var sorted_section := section.duplicate()
		sorted_section.sort()
		check_eq(sorted_first, sorted_section, "seed %d: each chain of «Анкета» once first: %s" % [value, first])
		for i in range(1, draws.size()):
			check(draws[i] != draws[i - 1], "seed %d: never twice running (%s at %d)" % [value, draws[i], i])
		orders.append(first)
	var distinct: Array = []
	for order in orders:
		if not distinct.has(order):
			distinct.append(order)
	check(distinct.size() >= 4, "no turn: %d orders of 8 seeds" % distinct.size())
	kadr.chain = &""
	kadr.seed_with(7500)
	check_eq(_draws(kadr, 5), orders[0], "the same seed, the same order")
	return true


## kadr/combo_weight: the combos that many times in a bag, still never twice running.
func test_the_combos_weight() -> bool:
	_knob(&"kadr/combo_weight", 3.0)
	var kadr := _still()
	await physics_frames(2)
	kadr.section = 2
	kadr.seed_with(75)
	var section: Array = Kadrovik.SECTION_CHAINS[2]
	var size := 0
	for id: StringName in section:
		size += 3 if id in Kadrovik.COMBOS else 1
	var draws := _draws(kadr, size * 3)
	var bag := draws.slice(0, size)
	for id: StringName in section:
		check_eq(bag.count(id), 3 if id in Kadrovik.COMBOS else 1, "%s in the bag" % id)
	for i in range(1, draws.size()):
		check(draws[i] != draws[i - 1], "never twice running (%s at %d)" % [draws[i], i])
	return true


## Every section has its combos: a series of rings and a ring under stamps (from «Анкета»).
func test_every_section_has_its_combos() -> bool:
	for index in Kadrovik.SECTION_CHAINS.size():
		var section: Array = Kadrovik.SECTION_CHAINS[index]
		var burst := section.any(func(id: StringName) -> bool: return (Kadrovik.CHAINS[id] as Array).any(func(step: StringName) -> bool: return String(step).contains("circular_burst")))
		var under := section.any(func(id: StringName) -> bool: return (Kadrovik.CHAINS[id] as Array).any(func(step: StringName) -> bool: return String(step).contains("circular") and String(step).contains("+stamp")))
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
		check(count >= 3 and count <= 4, "3-4 rings: %d" % count)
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
		check(gaps_of.values().all(func(n: int) -> bool: return n == roundi(Tuning.f(&"kadr/ring_gaps", 0.0))), "each with its gaps: %s" % [gaps_of.values()])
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

## The ring's sheets on its band, close (no hole the hero's body goes through), none in its
## gaps; it strikes the hero standing as the band reaches his body.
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
	check(spots.size() >= 20, "sheets on it: %d" % spots.size())
	var holes := 0
	for spot in spots:
		var off := Vector2(spot.x, spot.z)
		check(absf(off.length() - now) < 0.01, "a sheet on the band: %.2f of %.2f" % [off.length(), now])
		check(not bool(ring.call(&"in_gap", off.angle())), "no sheet in a gap")
		var nearest := INF
		for other in spots:
			if other != spot:
				nearest = minf(nearest, other.distance_to(spot))
		holes += 1 if nearest > HERO_WIDTH else 0
	check_eq(holes, 0, "no hole in it a body goes through")
	# The hero standing (out of its gaps): struck as the band reaches him.
	_free_all()
	kadr.section = 0
	var hp := _player.health.hp
	var at := Vector2(_player.global_position.x, _player.global_position.z).length()
	kadr.moves.call(&"run", &"circular")
	ring = _rings()[0] as Node3D
	check(await _until(func() -> bool: return _player.health.hp < hp, 3.0), "struck")
	var reach := float(ring.call(&"reach"))
	var most := Tuning.f(&"kadr/ring_width", 0.0) * 0.5 + HERO_WIDTH * 0.5 + kadr.fast(&"kadr/ring_speed") * FRAME * 2.0
	check(absf(reach - at) <= most, "struck as the band met his body: the band at %.2f, he at %.2f" % [reach, at])
	return true
