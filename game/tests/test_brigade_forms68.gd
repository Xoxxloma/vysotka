## Rules §8у.15: the Brigade's «Маятник» (the chain swings from the foreman at the long wall, biting from his own hands out; behind a thing, a dash safe)
## and «Ножницы» (two pairs shut crosswise over the hero, the left triangles safe, a new turn each time), both from phase 2;
## billets one throw each t2boss/throw_period.
extends TestCase

const SOURCE := &"test_brigade_forms68"
const PENDULUM := preload("res://enemies/brigade_pendulum.gd")
const SCISSORS := preload("res://enemies/brigade_scissors.gd")
## §8у.15: a throw of a formation no oftener than this (s).
const THROW_EACH := 2.4

var _hero: Node3D


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A Brigade in a bare 22 x 16 round the origin (or `nav`'s room), after `at_hero`; no
## billets unless `billets`.
func _brigade(at_hero: Vector3, nav: RoomNav = null, billets: bool = false) -> Brigade:
	if not billets:
		_knob(&"t2boss/throw_from", 1000.0)
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = at_hero
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	if nav != null:
		brigade.setup(_hero, nav)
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
	box.position = Vector3(at.x, 1.0, at.z)
	add_node(box)
	return box


func _until(what: Callable, most: float = 12.0) -> bool:
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= 1.0 / float(Engine.physics_ticks_per_second)
	return what.call()


## `brigade` into `form` now (its break cut).
func _start(brigade: Brigade, form: Brigade.Form) -> void:
	brigade.next_override = form
	brigade.end_break()
	await physics_frames(2)


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


# --- the pendulum ----------------------------------------------------------------

func test_the_pendulum_at_the_wall_swings_150_three_passes() -> bool:
	var brigade := _brigade(Vector3(2.0, 0.0, -3.0))
	await _start(brigade, Brigade.Form.PENDULUM)
	check_eq(brigade.form, Brigade.Form.PENDULUM, "control: the pendulum")
	var shape: Node3D = brigade.shapes[Brigade.Form.PENDULUM]
	var pivot: Vector3 = shape.get(&"pivot")
	check(absf(pivot.x) < 0.01 and pivot.z < -6.5, "§8у.15 the foreman at the middle of the long wall nearer the hero (north): %s" % pivot)
	check_eq(brigade.chains.size(), 4, "§8у.15 his piece to the first and three between the four")
	check(brigade.chains[0].a == brigade.foreman(), "the first piece the foreman's")
	var telegraph := shape.get_node(^"Telegraph") as MeshInstance3D
	await physics_frames(1)
	check(telegraph.visible and telegraph.mesh != null, "§8у.15 its telegraph while it gathers")
	check_near(PENDULUM.reach_of(PENDULUM.ROD.size() - 1), 11.5, "§8у.15 its tip 2.5 + 3 × 3 m off him")
	check(await _until(func() -> bool: return brigade.running), "gathered, it swings")
	await physics_frames(1)
	check(not telegraph.visible, "the telegraph gone as it swings")
	var least := INF
	var most := -INF
	var started := Engine.get_physics_frames()
	var moving := false
	var biting_hub := true
	# The run's first tick sets the chains moving, before it the last one's state.
	await physics_frames(1)
	var tip_most := 0.0
	while brigade.form == Brigade.Form.PENDULUM and Engine.get_physics_frames() - started < 600:
		var places: Array[Vector3] = brigade.form_places()
		tip_most = maxf(tip_most, _flat(places[PENDULUM.ROD[3]]).distance_to(_flat(pivot)))
		var swing := float(shape.get(&"swing"))
		least = minf(least, swing)
		most = maxf(most, swing)
		moving = moving or brigade.chains[2].is_biting()
		biting_hub = biting_hub and brigade.chains[0].is_biting()
		await physics_frames(1)
	var took := float(Engine.get_physics_frames() - started) / float(Engine.physics_ticks_per_second)
	check_near(tip_most, 11.5, "§8у.15 its tip's place 11.5 m off him (in the open middle)", 0.05)
	check_near(rad_to_deg(most - least), 150.0, "§8у.15 its sweep 150°: %.1f°" % rad_to_deg(most - least), 3.0)
	check_eq(int(shape.get(&"passes")), 3, "§8у.15 three passes, then a break")
	check_near(took, 3.0 * 1.6, "§8у.15 a pass 1.6 s: %.2f s" % took, 0.5)
	check(moving, "§8у.2 its rod taut and moving: it bites")
	check(biting_hub, "§8у.15 the foreman's own piece taut too: biting the whole swing")
	check_eq(brigade.form, Brigade.Form.BREAK, "a break after it")
	return true


## The health a hero box at `spot` lost over a pendulum run (him `dashing`: i-frames); the
## pendulum after a hero at `hero` (its pivot by him), in `nav`'s room.
func _pendulum_hits(hero: Vector3, spot: Vector3, nav: RoomNav = null, dashing: bool = false) -> float:
	var brigade := _brigade(hero, nav)
	var box := _hero_box(spot)
	box.health.invulnerable = dashing
	await _start(brigade, Brigade.Form.PENDULUM)
	check(await _until(func() -> bool: return brigade.running), "control: it swings")
	check(await _until(func() -> bool: return brigade.form == Brigade.Form.BREAK, 10.0), "control: its passes done")
	var lost := box.health.max_hp - box.health.hp
	brigade.queue_free()
	box.queue_free()
	await physics_frames(2)
	return lost


func test_the_pendulum_strikes_on_its_way_and_by_the_foreman_spares_a_dash() -> bool:
	var hero := Vector3(1.0, 0.0, -2.0)
	# Its pivot (0, -7.15): 5 m into the hall on its sweep.
	var on_way := await _pendulum_hits(hero, Vector3(0.0, 0.0, -2.0))
	check(on_way >= Brigade.tuned(&"t2boss/chain_damage") - 0.01, "§8у.15 on its way the taut moving chain strikes: %.0f" % on_way)
	check_near(fmod(on_way, Brigade.tuned(&"t2boss/chain_damage")), 0.0, "§8у.2 by the chain's damage", 0.01)
	var by_him := await _pendulum_hits(Vector3(1.5, 0.0, -6.5), Vector3(1.5, 0.0, -6.5))
	check(by_him >= Brigade.tuned(&"t2boss/chain_damage") * 3.0 - 0.01, "§8у.15 standing by the foreman (1.6 m off him): a strike a pass: %.0f" % by_him)
	var dashed := await _pendulum_hits(hero, Vector3(0.0, 0.0, -2.0), null, true)
	check_near(dashed, 0.0, "§8у.2 in a dash through the chain: nothing")
	var past := await _pendulum_hits(hero, Vector3(0.0, 0.0, 6.0))
	check_near(past, 0.0, "§8у.15 past its tip (13 m off him): safe")
	return true


## From `inside` the red `edge` along `out`, the hero's middle where his body just touches it.
static func _touching(edge: PackedVector2Array, inside: Vector2, out: Vector2) -> Vector2:
	var at := inside
	while true:
		at += out * 0.01
		if Geometry2D.is_point_in_polygon(at, edge):
			continue
		var nearest := INF
		for index in edge.size() - 1:
			nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, edge[index], edge[index + 1])))
		if nearest >= Hero.BODY_RADIUS:
			break
	return at


## §8у.15: the red edge on the floor is where the blow comes - a hero whose body is a little in
## it is hit, a little out of it not: off the sweep's two ends and past its tip. Its chain alone bites further.
func test_the_pendulum_strikes_to_its_red_edge() -> bool:
	var hero := Vector3(1.0, 0.0, -2.0)
	var brigade := _brigade(hero)
	await _start(brigade, Brigade.Form.PENDULUM)
	var shape: PENDULUM = brigade.shapes[Brigade.Form.PENDULUM]
	var edge := PackedVector2Array()
	for point in shape.edge():
		edge.append(_flat(point))
	var pivot := _flat(shape.pivot)
	check(brigade.chains.all(func(chain: BrigadeChain) -> bool: return chain.reach > BrigadeChain.REACH), "its chain bites further than another's")
	brigade.begin_break(0.0)
	await _start(brigade, Brigade.Form.LINE)
	check_eq(brigade.form, Brigade.Form.LINE, "control: the line")
	check(brigade.chains.all(func(chain: BrigadeChain) -> bool: return is_equal_approx(chain.reach, BrigadeChain.REACH)), "the line's as far as ever")
	brigade.queue_free()
	await physics_frames(2)
	for row: Array in [["one end", 75.0, 4.0, 90.0], ["the other end", -75.0, 4.0, -90.0], ["the tip", 0.0, 11.0, 0.0]]:
		var turn: float = row[1]
		var far: float = row[2]
		var out: float = row[3]
		var into := Vector2.DOWN.rotated(deg_to_rad(turn))
		var limit := _touching(edge, pivot + into * far, into.rotated(deg_to_rad(out)))
		for step: float in [-0.1, 0.1]:
			var at := limit + into.rotated(deg_to_rad(out)) * step
			var lost := await _pendulum_hits(hero, Vector3(at.x, 0.0, at.y))
			check((lost > 0.0) == (step < 0.0), "§8у.15 %s, %.1f m past the touch of the red edge: lost %.0f" % [row[0], step, lost])
	return true


## A 22 x 16 room with one pillar at `block` (none: empty).
static func _room(block: Rect2) -> RoomNav:
	var layout := RoomLayout.new()
	layout.size = Vector2(22.0, 16.0)
	if block.size != Vector2.ZERO:
		layout.obstacles.assign([block])
		layout.obstacle_kinds.assign([PlaceKit.PILLAR])
	return RoomNav.new(layout)


func test_the_pendulum_spares_a_hero_behind_a_thing() -> bool:
	var hero := Vector3(1.0, 0.0, -2.0)
	# From the pivot (0, -7.15) a pillar 4 m out on the way to (5.5, -1.4); the hero 8 m out behind it.
	var behind := Vector3(5.5, 0.0, -1.4)
	var pillar := Rect2(2.4, -4.6, 1.2, 1.2)
	var open := await _pendulum_hits(hero, behind, _room(Rect2()))
	check(open > 0.0, "control: no pillar - the chain strikes him there: %.0f" % open)
	var hidden := await _pendulum_hits(hero, behind, _room(pillar))
	check_near(hidden, 0.0, "§8у.15 behind a thing (the rod drawn in to it): safe")
	return true


# --- the scissors ----------------------------------------------------------------

## The angle between the two blades (0..90°) of `places`.
static func _between(places: Array[Vector3]) -> float:
	var middle := _flat(places[Brigade.FOREMAN_AT])
	var one := (_flat(places[0]) - middle).angle()
	var two := (_flat(places[3]) - middle).angle()
	var apart := absf(wrapf(two - one, -PI, PI))
	return rad_to_deg(minf(apart, PI - apart))


func test_the_scissors_cross_over_the_hero_and_shut_90_to_10() -> bool:
	var brigade := _brigade(Vector3(1.0, 0.0, 0.5))
	await _start(brigade, Brigade.Form.SCISSORS)
	check_eq(brigade.form, Brigade.Form.SCISSORS, "control: the scissors")
	var shape: Node3D = brigade.shapes[Brigade.Form.SCISSORS]
	check_eq(brigade.chains.size(), 4, "§8у.15 four pieces")
	for chain in brigade.chains:
		check(chain.a == brigade.foreman() and is_equal_approx(chain.length, 6.0), "§8у.15 from the foreman, 6 m")
	var places: Array[Vector3] = brigade.form_places()
	check(_flat(places[Brigade.FOREMAN_AT]).distance_to(Vector2(1.0, 0.5)) < 0.01, "§8у.15 the foreman in the cross's middle over the hero")
	check_near(_between(places), 90.0, "§8у.15 crosswise: 90° apart", 0.5)
	var telegraph := shape.get_node(^"Telegraph") as MeshInstance3D
	await physics_frames(1)
	check(telegraph.visible and telegraph.mesh != null, "§8у.15 its telegraph (where the blades go) while it gathers")
	check(await _until(func() -> bool: return brigade.running), "gathered, it shuts")
	var started := Engine.get_physics_frames()
	var last: Array[Vector3] = []
	var biting := false
	while brigade.form == Brigade.Form.SCISSORS and Engine.get_physics_frames() - started < 300:
		last = brigade.form_places()
		biting = biting or brigade.chains.any(func(c: BrigadeChain) -> bool: return c.is_biting())
		await physics_frames(1)
	var took := float(Engine.get_physics_frames() - started) / float(Engine.physics_ticks_per_second)
	check_near(_between(last), 10.0, "§8у.15 shut to 10°", 1.0)
	check_near(took, 0.7 + SCISSORS.HOLD, "§8у.15 shut in 0.7 s: %.2f s" % took, 0.3)
	check(biting, "§8у.2 its blades taut and moving bite")
	# A new turn each time.
	var turns: Array[float] = []
	for i in 6:
		brigade.begin_form(Brigade.Form.SCISSORS)
		turns.append(float(shape.get(&"turn")))
	for i in range(1, turns.size()):
		var apart := absf(wrapf(turns[i] - turns[i - 1], -PI * 0.5, PI * 0.5))
		check(apart >= deg_to_rad(25.0) - 0.001, "§8у.15 each time at a new turn to the hall: %.0f° off the last" % rad_to_deg(apart))
	return true


## The health a hero box lost to one shutting of the scissors, put at `angle` (degrees
## from blade 0's opening turn) and `off` metres from the cross's middle as it gathers.
func _scissors_hits(angle: float, off: float) -> float:
	var brigade := _brigade(Vector3(1.0, 0.0, 0.5))
	await _start(brigade, Brigade.Form.SCISSORS)
	var shape: Node3D = brigade.shapes[Brigade.Form.SCISSORS]
	var middle: Vector3 = shape.get(&"middle")
	var at := middle + Vector3(cos(float(shape.get(&"turn")) + deg_to_rad(angle)), 0.0, sin(float(shape.get(&"turn")) + deg_to_rad(angle))) * off
	var box := _hero_box(at)
	check(await _until(func() -> bool: return brigade.running), "control: it shuts")
	check(await _until(func() -> bool: return brigade.form == Brigade.Form.BREAK, 5.0), "control: shut, a break")
	var lost := box.health.max_hp - box.health.hp
	brigade.queue_free()
	box.queue_free()
	await physics_frames(2)
	return lost


func test_the_scissors_strike_the_shut_quarters_and_spare_the_triangles() -> bool:
	var damage := Brigade.tuned(&"t2boss/chain_damage")
	check_near(await _scissors_hits(20.0, 3.0), damage, "§8у.15 in a quarter the blades shut over: one strike")
	check_near(await _scissors_hits(200.0, 4.0), damage, "§8у.15 and in the one across it")
	check_near(await _scissors_hits(135.0, 3.0), 0.0, "§8у.15 in a triangle the blades leave: safe")
	check_near(await _scissors_hits(315.0, 1.5), 0.0, "§8у.15 and in the other, by the foreman")
	return true


# --- the phases ------------------------------------------------------------------

func test_phase_2_on_the_pendulum_and_the_scissors() -> bool:
	var brigade := _brigade(Vector3(6.0, 0.0, 2.0))
	await physics_frames(2)
	var got: Array[int] = []
	for i in 4:
		got.append(int(brigade.next_form()))
	check(not got.has(Brigade.Form.PENDULUM) and not got.has(Brigade.Form.SCISSORS), "§8у.15 phase 1 without them: %s" % [got])
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.38, HitInfo.KIND_MELEE))
	check_eq(brigade.phase, 2, "control: phase 2")
	got.clear()
	for i in 5:
		got.append(int(brigade.next_form()))
	check_eq(got, [Brigade.Form.PENDULUM, Brigade.Form.LINE, Brigade.Form.SCISSORS, Brigade.Form.RING, Brigade.Form.STAR], "§8у.15 phase 2: pendulum, line, scissors, ring, star")
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.38, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, &"other"))
	check_eq(brigade.phase, 3, "control: phase 3")
	var seen := {}
	for i in 60:
		var next := int(brigade.next_form())
		seen[next] = true
		brigade.set(&"_last", next)
	check(seen.has(Brigade.Form.PENDULUM) and seen.has(Brigade.Form.SCISSORS) and seen.size() == 5, "§8у.15 phase 3: all five at random: %s" % [seen.keys()])
	return true


func test_a_phase_2_run_goes_through_both() -> bool:
	_knob(&"t2boss/extras_max", 0.0)
	var brigade := _brigade(Vector3(3.0, 0.0, -2.0))
	await physics_frames(2)
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.38, HitInfo.KIND_MELEE))
	var ran: Array[int] = []
	brigade.formation_run.connect(func(which: Brigade.Form) -> void: ran.append(which))
	var said: Array[int] = []
	brigade.formation_started.connect(func(which: Brigade.Form) -> void: said.append(which))
	check(await _until(func() -> bool: return ran.has(Brigade.Form.PENDULUM) and ran.has(Brigade.Form.SCISSORS), 30.0), "§8у.15 phase 2's run: both ran (%s)" % [ran])
	check(said.size() >= 3 and said[0] == Brigade.Form.PENDULUM, "§8у.15 phase 2 opens with the pendulum: %s" % [said])
	return true


# --- the billets -----------------------------------------------------------------

func test_the_billets_one_throw_each_2_4_s() -> bool:
	# The line runs on and on, the hero far off it: its ends throw.
	_knob(&"t2boss/line_passes", 100.0)
	var brigade := _brigade(Vector3(0.0, 0.0, 30.0), null, true)
	await physics_frames(2)
	var times: Array[int] = []
	brigade.threw.connect(func(_billet: BrigadeBillet) -> void: times.append(Engine.get_physics_frames()))
	await _start(brigade, Brigade.Form.LINE)
	check(await _until(func() -> bool: return brigade.running), "control: the line runs")
	times.clear()
	await seconds(12.2)
	check(times.size() >= 4 and times.size() <= 6, "§8у.15 in 12 s about 5 throws: %d" % times.size())
	for index in range(1, times.size()):
		var gap := float(times[index] - times[index - 1]) / float(Engine.physics_ticks_per_second)
		check(gap >= THROW_EACH - 0.02, "§8у.15 one each 2.4 s: %.2f s" % gap)
	return true
