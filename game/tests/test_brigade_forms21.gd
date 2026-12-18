## Rules §8у.3, §8у.6, §8у.13 (task 21, idea 5), slice B: the Brigade's
## formations - each gathered (the chain slack) then run (taut and moving): the
## line across the arena's long way at the hero, line_speed 3.5, two passes; the
## ring round the hero, closed; the star at the arena's middle (its telegraph),
## radius 5, 60° a second, the foreman ×1.5; a break between (task 78.6: a gather's, nothing more taken); the
## phases by the bar 66 / 33 %, the order, phase 3 never the same twice and ×1.15;
## phases 2-3 a break lets in two. §8ял.8 (task 31.8b): each move its knob at the
## default t2boss/speed 3 (the line t2boss/line_speed 16 m/s, three passes; the
## star t2boss/star_turn 240° a second), the break (task 78.6) 0.3 / 0.225 / 0.15 s; the ring laid
## from the hero to the walls, closing at t2boss/ring_close 7 m/s to 2 m.
extends TestCase

const SOURCE := &"test_brigade_forms21"

var _hero: Node3D


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _brigade(at_hero: Vector3 = Vector3(6.0, 0.0, 2.0)) -> Brigade:
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = at_hero
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	return brigade


## A hurtbox of the hero's layer at `at` (its own Health of 100).
func _hero_box(at: Vector3) -> Hurtbox:
	var health := Health.new()
	health.max_hp = 100.0
	add_node(health)
	var box := Hurtbox.new()
	box.collision_layer = Layers.PLAYER_HURTBOX
	box.collision_mask = 0
	box.monitoring = false
	box.health = health
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.4
	shape.shape = sphere
	box.add_child(shape)
	box.position = at + Vector3(0.0, 1.0, 0.0)
	add_node(box)
	return box


## A ring round the hero at (1, 0.5) run to its break, the hero's box `moved`
## (at the ring's half way: out of it, or into a dash) - the health it lost.
func _ring_squeeze(moved: Callable) -> float:
	# The squeeze alone: no billet at the hero in its middle (§8ял.8: they fly
	# while the ring comes in from the walls - test_brigade31).
	Tuning.add_modifier(SOURCE, &"t2boss/throw_from", Tuning.Op.SET, 1000.0)
	var brigade := _brigade(Vector3(1.0, 0.0, 0.5))
	var box := _hero_box(_hero.position)
	brigade.next_override = Brigade.Form.RING
	brigade.set(&"_left", 0.0)
	await physics_frames(2)
	var before := box.health.hp
	check(await _until(brigade, func() -> bool: return brigade.running), "control: the ring gathered")
	check(await _until(brigade, func() -> bool: return brigade.radius() < 4.0, 6.0), "control: it closes")
	moved.call(box)
	check(await _until(brigade, func() -> bool: return brigade.form == Brigade.Form.BREAK, 8.0), "control: closed, held, a break")
	brigade.queue_free()
	return before - box.health.hp


func test_the_ring_squeezes_one_left_in_its_middle_once() -> bool:
	var damage := Brigade.tuned(&"t2boss/chain_damage")
	check_near(await _ring_squeeze(func(_box: Hurtbox) -> void: pass), damage, "§8у.14 standing in the middle at its hold: one strike of the chain")
	check_near(await _ring_squeeze(func(box: Hurtbox) -> void: box.position = Vector3(6.0, 1.0, 0.5)), 0.0, "§8у.14 out of it before the hold: nothing")
	check_near(await _ring_squeeze(func(box: Hurtbox) -> void: box.health.invulnerable = true), 0.0, "§8у.14 in a dash at the hold: through it")
	return true


func _until(brigade: Brigade, what: Callable, most: float = 12.0) -> bool:
	var until := Time.get_ticks_msec()
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= 1.0 / float(Engine.physics_ticks_per_second)
	return what.call()


func test_the_phases_by_the_bar_and_their_order() -> bool:
	check_eq([Brigade.phase_of(1.0), Brigade.phase_of(0.67), Brigade.phase_of(0.66), Brigade.phase_of(0.34), Brigade.phase_of(0.33), Brigade.phase_of(0.0)], [1, 1, 2, 2, 3, 3], "§8у.6 the phases by the bar: 66 %, 33 %")
	var brigade := _brigade()
	await physics_frames(2)
	var got: Array[int] = []
	for i in 4:
		got.append(int(brigade.call(&"_next_form")))
	check_eq(got, [Brigade.Form.LINE, Brigade.Form.RING, Brigade.Form.LINE, Brigade.Form.RING], "§8у.6 phase 1: line, ring")
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.38, HitInfo.KIND_MELEE))
	check_eq(brigade.phase, 2, "control: phase 2")
	got.clear()
	for i in 5:
		got.append(int(brigade.call(&"_next_form")))
	# §8у.15 (task 68.5): the pendulum and the scissors from phase 2 too.
	check_eq(got, [Brigade.Form.PENDULUM, Brigade.Form.LINE, Brigade.Form.SCISSORS, Brigade.Form.RING, Brigade.Form.STAR], "§8у.6 phase 2: the star too (§8у.15: the pendulum, the scissors)")
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.38, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, &"other"))
	check_eq(brigade.phase, 3, "control: phase 3")
	var last := -1
	for i in 30:
		var next := int(brigade.call(&"_next_form"))
		check(next != last, "§8у.6 phase 3: never the same twice")
		brigade.set(&"_last", next)
		last = next
	check_near(brigade.pace(), 1.15, "§8у.6 phase 3 ×1.15 (§8ял.8: the moves' knobs at t2boss/speed 3)")
	check_near(Brigade.speed(), 3.0, "§8ял.8 t2boss/speed 3")
	return true


func test_a_break_its_length_by_the_phase_and_x1_25() -> bool:
	var brigade := _brigade()
	await physics_frames(2)
	check_eq(brigade.form, Brigade.Form.BREAK, "it begins in a break")
	check_near(brigade.time_left(), 0.3, "78.6 t2boss/break_sec 0.3 (was 1)", 0.05)
	check_near(brigade.takes(brigade.workers[0]), 1.0, "78.6 nothing more taken in a break (was ×1.25)")
	for chain in brigade.chains:
		check(not chain.is_biting(), "the chain slack in a break")
	brigade.phase = 2
	check_near(brigade.call(&"_break_sec"), 0.225, "§8ял.8 phase 2: its share 0.75")
	brigade.phase = 3
	check_near(brigade.call(&"_break_sec"), 0.15, "§8ял.8 phase 3: its share 0.5")
	return true


func test_the_line_across_the_long_way_at_the_hero_two_passes() -> bool:
	var brigade := _brigade(Vector3(6.0, 0.0, 1.0))
	brigade.next_override = Brigade.Form.LINE
	brigade.set(&"_left", 0.0)
	await physics_frames(2)
	check_eq(brigade.form, Brigade.Form.LINE, "control: the line")
	check_eq(brigade.chains.size(), 4, "§8у.2 the line: neighbours")
	var way: Vector3 = brigade.get(&"_line_way")
	check(way.is_equal_approx(Vector3.RIGHT), "§8у.3 along the arena's long way (x), at the hero: %s" % way)
	check(await _until(brigade, func() -> bool: return brigade.running), "gathered, it runs")
	var from: Vector3 = brigade.get(&"_line_at")
	await seconds(0.5)
	var moved := (brigade.get(&"_line_at") as Vector3).distance_to(from) / 0.5
	check_near(moved, 16.0, "§8ял.8 (31.8b) t2boss/line_speed 16 m/s (its way turned at a wall a pass: %.1f)" % moved, 2.5)
	check(brigade.chains.any(func(c: BrigadeChain) -> bool: return c.moving), "its chain moving")
	check(await _until(brigade, func() -> bool: return brigade.form == Brigade.Form.BREAK, 20.0), "§8ял.8 t2boss/line_passes 3, then a break")
	check_eq(int(brigade.get(&"_passes")), 3, "§8ял.8 three passes")
	return true


func test_the_ring_round_the_hero_from_the_walls_to_2_m() -> bool:
	var brigade := _brigade(Vector3(1.0, 0.0, 0.5))
	brigade.next_override = Brigade.Form.RING
	brigade.set(&"_left", 0.0)
	await physics_frames(2)
	check_eq(brigade.chains.size(), 5, "§8у.2 the ring closed: five pieces")
	var middle: Vector3 = brigade.get(&"_middle")
	check(Vector2(middle.x, middle.z).distance_to(Vector2(1.0, 0.5)) < 0.01, "round the hero")
	# §8ял.8: from its farthest place on the walls (the 22 x 16 arena round it).
	var room := brigade.arena().grow(-(BrigadeWorker.FOREMAN_BODY.y + Brigade.PLACE_ROOM) - 0.3)
	var places: Array[Vector3] = brigade.call(&"_places")
	var on_walls := 0
	for place in places:
		on_walls += 0 if room.has_point(Vector2(place.x, place.z)) else 1
	check_eq(on_walls, 5, "§8ял.8 laid from the hero to the walls: its five on them")
	var from := brigade.radius()
	check(from > 6.0, "§8ял.8 its radius its farthest place: %.1f m" % from)
	check(await _until(brigade, func() -> bool: return brigade.running), "gathered, it closes")
	from = brigade.radius()
	await seconds(0.5)
	check_near((from - brigade.radius()) / 0.5, 7.0, "§8ял.8 (31.8b) closing at t2boss/ring_close 7 m/s: %.1f m in half a second" % (from - brigade.radius()), 0.6)
	check(await _until(brigade, func() -> bool: return brigade.radius() <= 2.001, 8.0), "§8у.3 to 2 m")
	return true


func test_the_star_in_the_middle_radius_5_60_a_second_the_foreman_x1_5() -> bool:
	var brigade := _brigade(Vector3(4.0, 0.0, 3.0))
	brigade.next_override = Brigade.Form.STAR
	brigade.set(&"_left", 0.0)
	await physics_frames(2)
	check_eq(brigade.chains.size(), 4, "§8у.2 the star: four spokes")
	for chain in brigade.chains:
		check(chain.a == brigade.foreman() and is_equal_approx(chain.length, 5.0), "§8у.13 from the foreman, 5 m")
	var telegraph := brigade.get_node_or_null(^"StarTelegraph") as MeshInstance3D
	check(telegraph != null and telegraph.visible, "§8у.13 its telegraph while the foreman walks there")
	var middle: Vector3 = brigade.get(&"_middle")
	check(Vector2(middle.x, middle.z).distance_to(Vector2(brigade.global_position.x, brigade.global_position.z)) < 0.5, "§8у.13 the arena's middle")
	check(await _until(brigade, func() -> bool: return brigade.running), "gathered, it turns")
	check(not telegraph.visible, "the telegraph gone")
	var from := brigade.turn()
	await seconds(1.0)
	check_near(wrapf(brigade.turn() - from, 0.0, TAU), deg_to_rad(240.0), "§8ял.8 (31.8b) t2boss/star_turn 240° a second", 0.1)
	check_near(brigade.takes(brigade.foreman()), 1.5, "§8у.3 the foreman ×1.5 in the star")
	check_near(brigade.takes(brigade.workers[0]), 1.0, "the others ×1")
	return true


func test_phase_2_breaks_let_in_two() -> bool:
	var brigade := _brigade()
	var asked: Array[int] = []
	brigade.call_in = func(count: int) -> void: asked.append(count)
	await physics_frames(2)
	brigade.call(&"_begin_break", 1.0)
	check(asked.is_empty(), "§8у.13 phase 1: nobody")
	brigade.phase = 2
	brigade.call(&"_begin_break", 1.0)
	check(asked.is_empty(), "§8ял.8 (31.8b) phase 2: its first break nobody (t2boss/extras_every 2)")
	brigade.call(&"_begin_break", 1.0)
	check_eq(asked, [2] as Array[int], "§8ял.8 (31.8b) phase 2: every second break lets in two")
	brigade.call(&"_begin_break", 1.0)
	brigade.call(&"_begin_break", 1.0)
	check_eq(asked, [2, 2] as Array[int], "§8ял.8 (31.8b) and the fourth")
	return true
