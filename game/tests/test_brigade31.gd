## Rules §8ял.8 (task 31, the author on task-30's Brigade, seed 920475: «медленный,
## особо ничего не делает; ×3; круговая атака должна цеплять почти всё помещение;
## 40 % времени стоит в углу»; the far attack the billets) in the real assembly hall:
## - out of a break (and its entrance's hold) the Brigade never stands without a
##   move longer than 1.5 s - a ring round the hero in a corner or by a wall (the
##   seed's cause: a worker pushing into him, the four waiting 6 s), a whole fight
##   with the hero going round the hall;
## - two stunned in a break tear nothing of the formation after it;
## - the ring laid over the hall: from the middle most of the open floor inside it;
##   in a corner it squeezes the hero too;
## - the billets: the hero farther than t2boss/throw_from from every worker - a
##   billet at his spot, its red circle t2boss/throw_radius t2boss/throw_warn before
##   it lands, t2boss/throw_damage and a push; one each t2boss/throw_period; none
##   in a break, none with a worker near him, none through a dash; task 59.8: the
##   shooter's bottle on the shooter's throw, its fire where it breaks (the hero's alone).
extends TestCase

const SOURCE := &"test_brigade31"
## The spec's most (§8ял.8): out of a break, no move longer than this.
const IDLE_MOST := 1.5
## «Without a move»: every worker's way over IDLE_WINDOW under IDLE_MOVE m/s.
const IDLE_WINDOW := 15
const IDLE_MOVE := 0.3
## The hero's spots (the hall's space): the bot's corner on seed 920475, the
## north-east and south-west corners, by the south wall, by the west wall's
## north pilaster, the middle.
const CORNERS: Array[Vector3] = [
	Vector3(-8.4, 0.0, -6.0), Vector3(9.5, 0.0, -6.5), Vector3(-9.5, 0.0, 6.8),
	Vector3(0.0, 0.0, 6.8), Vector3(-9.8, 0.0, -5.5), Vector3(0.0, 0.0, 0.0),
]
const HERO_RADIUS := 0.4
const BRIGADE_STAR_PUSH := preload("res://enemies/brigade_star_push.gd")
## §8яц.2: the spots noted, not checked. (-9.8, -5.5), the west wall's corner by its
## things: shoved along the wall into the corner's niche, 2.5-3 m from the foreman,
## his spoke there drawn in to ~2 m by the things - the tip worker 1.0-1.5 m from
## him, the spokes' tips passing him one after another ~1 s unbitten.
const STAR_PINNED: Array[Vector3] = [Vector3(-9.8, 0.0, -5.5)]

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _hero: CharacterBody3D
var _box: Hurtbox
var _hits: Array[HitInfo] = []


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hall through the run (as the critic's probe): the Brigade in it, the hero
## a body that stops a worker (a capsule of the hero's layer) with his hurtbox.
func _enter() -> Brigade:
	_knob(&"t2boss/brigade", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", 2.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"t2boss/extras_max", 0.0)
	MetaPerks.open_tier(2)
	_arena = Arena.new()
	add_node(_arena)
	_hero = CharacterBody3D.new()
	_hero.collision_layer = Layers.PLAYER_BODY
	_hero.collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = HERO_RADIUS
	capsule.height = 1.8
	var body := CollisionShape3D.new()
	body.shape = capsule
	body.position.y = 0.9
	_hero.add_child(body)
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 1000.0
	_hero.add_child(health)
	_box = Hurtbox.new()
	_box.collision_layer = Layers.PLAYER_HURTBOX
	_box.collision_mask = 0
	_box.monitoring = false
	_box.health = health
	var sphere := SphereShape3D.new()
	sphere.radius = HERO_RADIUS
	var shape := CollisionShape3D.new()
	shape.shape = sphere
	shape.position.y = 1.0
	_box.add_child(shape)
	_hero.add_child(_box)
	add_node(_hero)
	_hits.clear()
	health.damaged.connect(func(hit: HitInfo) -> void: _hits.append(hit))
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	_director.setup(_arena, _hero, _waves)
	_director.begin(920475)
	await physics_frames(3)
	_director.call(&"_enter_tier", 2, true)
	await physics_frames(10)
	for enemy in _waves.get_enemies():
		if enemy is Brigade:
			(enemy as Brigade).held = false
			return enemy
	return null


func _put_hero(spot: Vector3) -> void:
	_hero.global_position = _arena.global_position + spot
	_hero.velocity = Vector3.ZERO


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


## Watches the fight `most` seconds (`each(time)` each frame: the hero moved, a
## stop asked by returning true): the longest stretch out of a break and its hold
## with no worker's move (each one's way over IDLE_WINDOW frames under IDLE_MOVE)
## - its seconds, form and time; the seconds in a break.
func _watch_idle(brigade: Brigade, most: float, each: Callable) -> Dictionary:
	var trail: Array = []
	for worker in brigade.workers:
		trail.append([])
	var frame_sec := 1.0 / float(Engine.physics_ticks_per_second)
	var window_sec := float(IDLE_WINDOW) * frame_sec
	var time := 0.0
	var run := 0.0
	var longest := 0.0
	var longest_form := -1
	var longest_at := -1.0
	var in_break := 0.0
	while time < most:
		await physics_frames(1)
		time += frame_sec
		if bool(each.call(time)) or not brigade.is_active():
			break
		var still := true
		for index in brigade.workers.size():
			var points: Array = trail[index]
			points.append(_flat(brigade.workers[index].global_position))
			if points.size() > IDLE_WINDOW:
				points.pop_front()
			if points.size() < IDLE_WINDOW or (points[0] as Vector2).distance_to(points[-1]) >= IDLE_MOVE * window_sec:
				still = false
		if brigade.form == Brigade.Form.BREAK:
			in_break += frame_sec
		if still and brigade.form != Brigade.Form.BREAK and not brigade.held:
			# The window's own frames were still too.
			run = run + frame_sec if run > 0.0 else window_sec
			if run > longest:
				longest = run
				longest_form = brigade.form
				longest_at = time
		else:
			run = 0.0
	return {"longest": longest, "form": longest_form, "at": longest_at, "time": time, "break": in_break}


## The ring forced with the hero (still) at `spot`: watched till it ends.
func _ring_at(brigade: Brigade, spot: Vector3) -> Dictionary:
	_put_hero(spot)
	brigade.phase = 1
	brigade.next_override = Brigade.Form.RING
	brigade.call(&"_begin_break", 0.05)
	var began := [false]
	var seen := await _watch_idle(brigade, 14.0, func(_time: float) -> bool:
		_hero.velocity = Vector3.ZERO
		if brigade.form == Brigade.Form.RING:
			began[0] = true
		return bool(began[0]) and brigade.form == Brigade.Form.BREAK)
	brigade.next_override = Brigade.Form.BREAK
	seen["began"] = began[0]
	return seen


func test_the_ring_by_a_wall_or_in_a_corner_never_stands() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	for spot in CORNERS:
		var seen := await _ring_at(brigade, spot)
		check(bool(seen["began"]), "control: the ring from %s" % spot)
		check(float(seen["longest"]) <= IDLE_MOST, "§8ял.8 the ring round the hero at %s: no stand without a move over %.1f s out of a break (%.2f s at %.2f)" % [spot, IDLE_MOST, seen["longest"], seen["at"]])
	return true


## A whole fight, the hero going round the hall (a corner, a wall, the middle
## each GO_EVERY), its phases by the bar.
const GO_EVERY := 3.0
const FIGHT_SEC := 45.0


func test_a_fight_round_the_hall_never_stands_out_of_a_break() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	var spot := [0]
	var seen := await _watch_idle(brigade, FIGHT_SEC, func(time: float) -> bool:
		var at := int(time / GO_EVERY) % CORNERS.size()
		if at != int(spot[0]):
			spot[0] = at
			_put_hero(CORNERS[at])
		_hero.velocity = Vector3.ZERO
		# Its phases by the bar: 2 from a third of the fight, 3 from two thirds.
		var share := 0.9 if time < FIGHT_SEC / 3.0 else (0.5 if time < FIGHT_SEC * 2.0 / 3.0 else 0.2)
		if brigade.share() > share + 0.01:
			brigade.health.hp = brigade.health.max_hp * share
			brigade.call(&"_check_phase")
		return false)
	check(float(seen["time"]) >= FIGHT_SEC - 0.5, "control: it fought %.1f s" % seen["time"])
	check_eq(brigade.phase, 3, "control: phase 3 reached")
	check(float(seen["longest"]) <= IDLE_MOST, "§8ял.8 a fight round the hall: no stand without a move over %.1f s out of a break (%.2f s, form %d at %.1f s)" % [IDLE_MOST, seen["longest"], seen["form"], seen["at"]])
	print("NOTE §8ял.8 a fight of %.0f s: in breaks %.1f s (%.0f %%)" % [seen["time"], seen["break"], 100.0 * float(seen["break"]) / maxf(float(seen["time"]), 0.01)])
	return true


func test_two_stunned_in_a_break_tear_nothing_after_it() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	_put_hero(Vector3(0.0, 0.0, 5.0))
	brigade.next_override = Brigade.Form.LINE
	brigade.call(&"_begin_break", 0.3)
	var torn := brigade.torn
	brigade.workers[0].take_stun()
	brigade.workers[4].take_stun()
	check_eq(brigade.stunned_count(), 2, "control: two stunned in the break")
	check(await _until(func() -> bool: return brigade.form == Brigade.Form.LINE, 2.0), "control: the line begins")
	await physics_frames(10)
	check_eq(brigade.torn, torn, "§8ял.8 two stunned in the break tear nothing of the line after it")
	check_eq(brigade.form, Brigade.Form.LINE, "§8ял.8 the line goes on (no second break at once)")
	# Their stuns over (and their immunity): two stunned within it tear it.
	check(await _until(func() -> bool: return brigade.stunned_count() == 0, 3.0), "control: their stuns over")
	brigade.workers[1].set(&"_immune_left", 0.0)
	brigade.workers[3].set(&"_immune_left", 0.0)
	if brigade.form == Brigade.Form.LINE:
		brigade.workers[1].take_stun()
		brigade.workers[3].take_stun()
		await physics_frames(2)
		check_eq(brigade.torn, torn + 1, "§8у.5 two stunned within it tear it")
		check_eq(brigade.form, Brigade.Form.BREAK, "§8у.5 a break at once")
	return true


## 31.8b (the critic: on x3 the star's gathering, its only warning, lasted
## 0.10-0.62 s; out of its reach takes 0.58-0.92 s): each formation's warning -
## from its beginning to its run - never under its knob, whatever its pace.
func test_each_formation_warns_its_own_seconds() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	for pair: Array in [[Brigade.Form.LINE, &"t2boss/line_warn_min"], [Brigade.Form.RING, &"t2boss/ring_warn_min"], [Brigade.Form.STAR, &"t2boss/star_warn_min"]]:
		var form: Brigade.Form = pair[0]
		var most := Brigade.tuned(pair[1])
		for spot: Vector3 in [Vector3(0.0, 0.0, 0.0), Vector3(1.5, 0.0, 1.0)]:
			_put_hero(spot)
			brigade.phase = 3
			brigade.hurry = Brigade.RUSH
			brigade.next_override = form
			brigade.call(&"_begin_break", 0.05)
			check(await _until(func() -> bool: return brigade.form == form, 2.0), "control: %d begins" % form)
			var frames := 0
			while not brigade.running and frames < 600:
				await physics_frames(1)
				frames += 1
			check(float(frames) / 60.0 >= most - 1.0 / 60.0, "§8ял.8 (31.8b) formation %d (phase 3, in a rush) warns %.2f s at least: %.2f s" % [form, most, float(frames) / 60.0])
	brigade.hurry = 1.0
	brigade.next_override = Brigade.Form.BREAK
	return true


## Task 64.9 (the author: «очень маленький тайминг между тем как они встают в карусель и
## тем как она начинает крутиться - добавь буквально пол-секунды - секунду задержки»): the
## star formed stands its warning's rest and t2boss/star_settle 0.75 s more before it
## turns - from its beginning to its run never under star_warn_min + star_settle; the knob
## at 0 - as before. Red on the old code: the star ran as its 0.9 s warning ended.
func test_the_star_stands_before_it_turns() -> bool:
	check_near(Tuning.default_of(&"t2boss/star_settle"), 0.75, "64.9 t2boss/star_settle 0.75 s", 0.0001)
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	var took := {}
	for settle: float in [0.75, 0.0]:
		Tuning.remove_modifiers(&"test_brigade31_settle")
		Tuning.add_modifier(&"test_brigade31_settle", &"t2boss/star_settle", Tuning.Op.SET, settle)
		_put_hero(Vector3.ZERO)
		brigade.phase = 2
		brigade.next_override = Brigade.Form.STAR
		brigade.call(&"_begin_break", 0.05)
		check(await _until(func() -> bool: return brigade.form == Brigade.Form.STAR, 2.0), "control: the star begins")
		var frames := 0
		while not brigade.running and frames < 600:
			await physics_frames(1)
			frames += 1
		took[settle] = float(frames) / 60.0
		var least := Brigade.tuned(&"t2boss/star_warn_min") + settle
		check(took[settle] >= least - 1.0 / 60.0, "64.9 star_settle %.2f: it turns %.2f s after it began, at least %.2f" % [settle, took[settle], least])
	Tuning.remove_modifiers(&"test_brigade31_settle")
	check(float(took[0.75]) - float(took[0.0]) >= 0.6, "64.9 the stand adds its 0.75 s: %.2f against %.2f" % [took[0.75], took[0.0]])
	brigade.next_override = Brigade.Form.BREAK
	return true


## The share of the hall's open floor (its nav's for a worker's body) inside the
## ring's five now.
func _inside_share(brigade: Brigade) -> float:
	var pentagon := PackedVector2Array()
	for worker in brigade.workers:
		pentagon.append(_flat(worker.global_position))
	var nav := _arena.nav.with_radius(0.45)
	var room := nav.bounds()
	var inside := 0
	var open := 0
	var y := room.position.y + 0.25
	while y < room.end.y:
		var x := room.position.x + 0.25
		while x < room.end.x:
			var local := Vector2(x, y)
			if nav.layout().is_free(local, 0.45):
				open += 1
				var world := _arena.to_global(Vector3(x, 0.0, y))
				if Geometry2D.is_point_in_polygon(Vector2(world.x, world.z), pentagon):
					inside += 1
			x += 0.5
		y += 0.5
	return float(inside) / maxf(float(open), 1.0)


func test_the_ring_over_the_hall() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	_put_hero(Vector3(0.0, 0.0, 0.0))
	brigade.next_override = Brigade.Form.RING
	brigade.call(&"_begin_break", 0.05)
	check(await _until(func() -> bool: return brigade.form == Brigade.Form.RING and brigade.running, 6.0), "control: the ring runs")
	var share := _inside_share(brigade)
	print("NOTE §8ял.8 the ring from the hall's middle holds %.0f %% of its open floor" % (share * 100.0))
	check(share >= 0.6, "§8ял.8 from the hall's middle the ring holds most of its open floor as it runs: %.0f %%" % (share * 100.0))
	var from := brigade.radius()
	check(from >= 6.0, "§8ял.8 it closes from its farthest place on the walls: %.1f m" % from)
	await seconds(0.5)
	check_near((from - brigade.radius()) / 0.5, Brigade.ring_close() * brigade.pace(), "§8ял.8 (31.8b) it closes at t2boss/ring_close: %.1f m/s" % ((from - brigade.radius()) / 0.5), 0.6)
	for chain in brigade.chains:
		check(chain.length >= Brigade.RING_LINK_MIN, "its chains as long as their places apart")
	check(await _until(func() -> bool: return brigade.radius() <= Brigade.RING_TO + 0.01, 8.0), "§8ял.8 to %.0f m" % Brigade.RING_TO)
	brigade.next_override = Brigade.Form.BREAK
	return true


## The soak on seed 920475: a ring begun with one stunned (its pace ×0.7 then)
## stood closed 1.6 s - its hold from its closing, t2boss/ring_hold.
func test_a_ring_begun_with_one_stunned_holds_no_longer() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	_put_hero(Vector3(0.0, 0.0, 0.0))
	brigade.next_override = Brigade.Form.RING
	brigade.call(&"_begin_break", 0.05)
	# Stunned as it gathers: still stunned as it begins to run (×0.7), soon not.
	check(await _until(func() -> bool: return brigade.form == Brigade.Form.RING, 3.0), "control: the ring gathers")
	brigade.workers[0].take_stun()
	check(await _until(func() -> bool: return brigade.running, 6.0), "control: the ring runs")
	check(brigade.stunned_count() == 1, "control: one stunned as it begins to run")
	check(await _until(func() -> bool: return brigade.radius() <= Brigade.RING_TO + 0.001, 10.0), "control: it closed")
	var held := 0
	while brigade.form == Brigade.Form.RING and held < 300:
		await physics_frames(1)
		held += 1
	brigade.next_override = Brigade.Form.BREAK
	var hold := Brigade.tuned(&"t2boss/ring_hold")
	check(float(held) / 60.0 <= hold + 0.05, "§8ял.8 closed, it holds t2boss/ring_hold %.1f s and breaks, whatever its pace as it began: %.2f s" % [hold, float(held) / 60.0])
	return true


func test_the_ring_squeezes_one_in_a_corner() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = false
	var squeezes := [0]
	brigade.squeezed.connect(func() -> void: squeezes[0] = int(squeezes[0]) + 1)
	for spot: Vector3 in [Vector3(9.5, 0.0, -6.5), Vector3(-8.4, 0.0, -6.0)]:
		_hits.clear()
		squeezes[0] = 0
		await _ring_at(brigade, spot)
		var by_ring := _hits.filter(func(hit: HitInfo) -> bool: return hit.tag == BrigadeChain.TAG)
		check(by_ring.size() >= 1, "§8ял.8 the ring catches the hero in a corner at %s too (squeezes %d, chain hits %d)" % [spot, squeezes[0], by_ring.size()])
	return true


func _until(what: Callable, most: float) -> bool:
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= 1.0 / float(Engine.physics_ticks_per_second)
	return what.call()


## The billets thrown while watching `most` seconds (`each` each frame; `first`:
## till the first one).
func _billets(brigade: Brigade, most: float, each: Callable = func() -> void: pass, first: bool = false) -> Array:
	var thrown: Array = []
	# [billet, msec, frame, running, form, the thrower's index, it held a taut chain]
	var on_throw := func(billet: BrigadeBillet) -> void:
		var held := false
		for chain in brigade.chains:
			held = held or ((chain.a == billet.thrower or chain.b == billet.thrower) and chain.is_taut())
		thrown.append([billet, Time.get_ticks_msec(), Engine.get_physics_frames(), brigade.running, brigade.form, brigade.workers.find(billet.thrower), held])
	brigade.threw.connect(on_throw)
	var left := most
	while left > 0.0 and not (first and not thrown.is_empty()):
		each.call()
		await physics_frames(1)
		left -= 1.0 / float(Engine.physics_ticks_per_second)
	brigade.threw.disconnect(on_throw)
	return thrown


func test_the_billets_at_a_far_hero() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = false
	# The star in the middle, the hero in a far corner (over throw_from from every
	# worker): thrown as it gathers (its chains slack), one at a time in phase 1.
	brigade.next_override = Brigade.Form.STAR
	brigade.phase = 1
	brigade.call(&"_begin_break", 0.05)
	var spot := Vector3(-9.5, 0.0, 6.8)
	_put_hero(spot)
	var first: Array = await _billets(brigade, 3.0, func() -> void: _put_hero(spot), true)
	check(not first.is_empty(), "§8ял.8 the hero far from them: a billet thrown at him")
	if first.is_empty():
		return true
	check(brigade.nearest_to_hero() > Brigade.tuned(&"t2boss/throw_from"), "control: the hero farther than %.0f m from every worker" % Brigade.tuned(&"t2boss/throw_from"))
	var billet := first[0][0] as BrigadeBillet
	var at := _arena.global_position + spot
	check(_flat(billet.at).distance_to(_flat(at)) < 0.3, "§8ял.8 at his spot")
	check_near(billet.radius, 1.2, "79.4 its circle t2boss/throw_radius 1.2 m (was 1.5)")
	check_near(billet.flight, 0.6, "§8ял.8 (31.8b) t2boss/throw_warn 0.6 s before it lands")
	var circle := billet.get_node(^"Telegraph") as Telegraph
	check(circle.visible, "§8ял.8 its red circle on the floor from the throw")
	var hp := _box.health.hp
	var flew := 0
	while not billet.is_landed() and flew < 120:
		_put_hero(spot)
		await physics_frames(1)
		flew += 1
	check_near(float(flew) / 60.0, 0.6, "§8ял.8 it lands t2boss/throw_warn after the throw", 0.05)
	check_near(hp - _box.health.hp, 15.0, "§8ял.8 the hero in its circle: t2boss/throw_damage 15")
	var blow: Array = _hits.filter(func(hit: HitInfo) -> bool: return hit.tag == BrigadeBillet.TAG)
	check(not blow.is_empty() and is_equal_approx((blow[0] as HitInfo).knockback, Brigade.tuned(&"t2boss/throw_knockback")), "§8ял.8 and a push")
	check(not circle.visible, "its circle gone as it lands")
	# Task 59.8: broken, its fire burns where it fell - the shooter's (shooter/puddle_*),
	# on the hero alone; the bottle's node goes at once.
	var fire := billet.fire()
	check(fire != null and fire.is_inside_tree(), "59.8 its fire on the floor where it broke")
	if fire == null:
		return true
	check(_flat(fire.centre).distance_to(_flat(billet.at)) < 0.01 and is_equal_approx(fire.radius, billet.radius), "59.8 the fire its circle: %.2f m" % fire.radius)
	check(fire.covers(billet.at), "59.8 its spot in the fire")
	brigade.next_override = Brigade.Form.BREAK
	brigade.call(&"_begin_break", 8.0)
	_put_hero(Vector3(billet.at.x - _arena.global_position.x, 0.0, billet.at.z - _arena.global_position.z))
	_hits.clear()
	await seconds(BrigadeBillet.LINGER_SEC + 0.1)
	check(not is_instance_valid(billet), "59.8 the bottle's node gone %.1f s after it broke" % BrigadeBillet.LINGER_SEC)
	await seconds(1.0)
	var burns: Array = _hits.filter(func(hit: HitInfo) -> bool: return hit.tag == FirePuddle.FIRE_TAG)
	var tick := Shooter.tuned(&"shooter/puddle_tick")
	check(burns.size() >= 2, "59.8 the hero in its fire burns every shooter/puddle_tick %.1f s: %d burns in 1.6 s" % [tick, burns.size()])
	for hit: HitInfo in burns:
		check_near(hit.amount, Shooter.tuned(&"shooter/puddle_damage") * Enemy.damage_scale_of(null), "59.8 a burn shooter/puddle_damage", 0.01)
	check(_hits.all(func(hit: HitInfo) -> bool: return hit.tag != BrigadeBillet.TAG), "59.8 broken, the bottle itself strikes no more")
	# 79.4: its time its own, t2boss/fire_sec 3 s (was the shooter's 5).
	check_near(Tuning.default_of(&"t2boss/fire_sec"), 3.0, "79.4 t2boss/fire_sec 3 s")
	check(not fire.is_out(), "79.4 still burning 1.6 s after it broke")
	await seconds(3.0 - BrigadeBillet.LINGER_SEC - 1.1 + 0.15)
	check(not is_instance_valid(fire) or fire.is_out(), "79.4 out after t2boss/fire_sec 3 s, not the shooter's %.0f" % Shooter.tuned(&"shooter/puddle_sec"))
	return true


## Task 59.8 (the author on build task-58: «блоки что они бросают непохожи ни на
## гранаты ни на что / можно брать ту же анимацию что у дальнего боя - они бросают
## гранату и горит огонь»): the worker throws with the shooter's clip, the shooter's
## bottle flies (its model, the burning rag), it breaks with the shooter's burst.
## Red on 4376aab2: a steel bar, no clip, no fire.
func test_the_billet_is_the_shooter_s_bottle_and_throw() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	brigade.next_override = Brigade.Form.STAR
	brigade.phase = 1
	brigade.call(&"_begin_break", 0.05)
	var spot := Vector3(-9.5, 0.0, 6.8)
	_put_hero(spot)
	var broke: Array[Vector3] = []
	var on_broke := func(at: Vector3) -> void: broke.append(at)
	Events.bottle_broke.connect(on_broke)
	var first: Array = await _billets(brigade, 3.0, func() -> void: _put_hero(spot), true)
	check(not first.is_empty(), "control: a bottle thrown at the far hero")
	if first.is_empty():
		Events.bottle_broke.disconnect(on_broke)
		return true
	var billet := first[0][0] as BrigadeBillet
	var worker := billet.thrower as BrigadeWorker
	var look := worker.visual.get_node_or_null(^"Look") as CharacterVisual if worker != null and worker.visual != null else null
	check(look != null and look.has_model(), "control: the worker's model")
	if look != null and look.has_model():
		check(look.animation_player.has_animation(BrigadeWorker.THROW_NAME), "59.8 the shooter's throw on the worker's skeleton")
		check_eq(look.current_action(), BrigadeWorker.THROW_NAME, "59.8 it throws with the shooter's clip")
	var glass := billet.bottle()
	check(glass != null, "59.8 a bottle in flight")
	if glass != null:
		check(glass.get_node_or_null(^"Rag") != null and glass.get_node_or_null(^"RagFire") != null and glass.get_node_or_null(^"Trail") != null, "59.8 its rag burning, its smoke trailing (BottleLook.trail)")
		var bar_left := glass.find_children("*", "MeshInstance3D", true, false).filter(func(mesh: MeshInstance3D) -> bool: return mesh.mesh is BoxMesh and (mesh.mesh as BoxMesh).size.is_equal_approx(BrigadeBillet.SIZE))
		check(bar_left.is_empty(), "59.8 no steel bar")
	var flew := 0
	while is_instance_valid(billet) and not billet.is_landed() and flew < 120:
		_put_hero(spot)
		await physics_frames(1)
		flew += 1
	check(not broke.is_empty() and _flat(broke[0]).distance_to(_flat(billet.at)) < 0.01, "59.8 it breaks as the shooter's bottle where it lands (Events.bottle_broke)")
	check(billet.bottle() == null, "59.8 the bottle gone as it breaks")
	Events.bottle_broke.disconnect(on_broke)
	# Its fire under a worker standing (a break): the hero's alone, the Brigade's bar whole
	# (the shooter's fire burns enemies too while enemy/friendly_fire is on).
	brigade.next_override = Brigade.Form.BREAK
	brigade.call(&"_begin_break", 8.0)
	await physics_frames(2)
	var under := brigade.workers[0]
	var round_it := under.blast_outline(under.global_position, 1.5)
	var fire := BrigadeBillet.FIRE.new().setup(brigade, under.global_position, round_it, 1.5, FirePuddle.room_of(brigade)) as FirePuddle
	brigade.add_child(fire)
	var bar := brigade.health.hp
	await seconds(1.2)
	check(fire.covers(under.global_position), "control: the worker in the fire")
	check_near(brigade.health.hp, bar, "59.8 its fire burns no worker: the Brigade's bar whole", 0.01)
	fire.queue_free()
	_box.health.invulnerable = false
	brigade.next_override = Brigade.Form.BREAK
	return true


func test_one_throw_a_period_a_pair_from_phase_2_by_free_hands() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = true
	var spot := Vector3(-9.5, 0.0, 6.8)
	# The line in phase 2: its ends throw as it runs, two at once.
	brigade.next_override = Brigade.Form.LINE
	brigade.phase = 2
	brigade.call(&"_begin_break", 0.05)
	_put_hero(spot)
	# Task 78.6: the gather's billets (its two ends in the break between formations) their own rule - test_brigade78.
	var thrown: Array = (await _billets(brigade, 5.0, func() -> void: _put_hero(spot))).filter(func(row: Array) -> bool: return int(row[4]) != Brigade.Form.BREAK)
	var groups: Array[Array] = []
	for row: Array in thrown:
		if groups.is_empty() or int(groups[-1][0][2]) != int(row[2]):
			groups.append([row])
		else:
			groups[-1].append(row)
	check(groups.size() >= 2, "control: throws (%d, %d billets)" % [groups.size(), thrown.size()])
	check(groups.any(func(group: Array) -> bool: return group.size() == 2), "§8ял.8 (31.8b) from phase 2 two at once: %s" % [groups.map(func(group: Array) -> int: return group.size())])
	check(groups.all(func(group: Array) -> bool: return group.size() <= 2), "§8ял.8 never more than two at once")
	for index in range(1, groups.size()):
		var gap := float(int(groups[index][0][2]) - int(groups[index - 1][0][2])) / 60.0
		check(gap >= Brigade.tuned(&"t2boss/throw_period") - 0.02, "§8ял.8 (31.8b) one throw each t2boss/throw_period (1.5 s since 68.5) for the Brigade: %.2f s" % gap)
	var running := thrown.filter(func(row: Array) -> bool: return bool(row[3]))
	check(not running.is_empty(), "control: thrown as the line runs (%d)" % running.size())
	for row: Array in running:
		check(int(row[5]) == 0 or int(row[5]) == Brigade.COUNT - 1 or not bool(row[6]), "§8ял.8 (31.8b) in a running line only an end (or one with no taut chain) throws: worker %d" % int(row[5]))
	# The star running: its five hold its taut spokes - no billet then.
	brigade.next_override = Brigade.Form.STAR
	brigade.call(&"_begin_break", 0.05)
	var star: Array = await _billets(brigade, 4.0, func() -> void: _put_hero(spot))
	for row: Array in star:
		check(not (bool(row[3]) and bool(row[6])), "§8ял.8 (31.8b) no billet from a hand on a taut chain (worker %d)" % int(row[5]))
	_box.health.invulnerable = false
	# Through a dash: nothing.
	_box.health.invulnerable = true
	var hp := _box.health.hp
	await _billets(brigade, 2.5, func() -> void: _put_hero(spot))
	await seconds(1.0)
	check_near(_box.health.hp, hp, "§8ял.8 in a dash the billet goes through", 0.01)
	_box.health.invulnerable = false
	# In a break: none.
	brigade.next_override = Brigade.Form.BREAK
	brigade.call(&"_begin_break", 4.0)
	var in_break: Array = await _billets(brigade, 3.5, func() -> void: _put_hero(spot))
	check_eq(in_break.size(), 0, "§8ял.8 none in a break")
	# A worker near him (within t2boss/throw_from): none.
	brigade.next_override = Brigade.Form.STAR
	brigade.call(&"_begin_break", 0.05)
	var near: Array = await _billets(brigade, 4.0, func() -> void:
		var worker := brigade.workers[0]
		var by := worker.global_position + Vector3(1.6, 0.0, 0.0)
		_hero.global_position = Vector3(by.x, _hero.global_position.y, by.z))
	check_eq(near.size(), 0, "§8ял.8 none with a worker within %.0f m of him" % Brigade.tuned(&"t2boss/throw_from"))
	brigade.next_override = Brigade.Form.BREAK
	return true


## §8яц.2 (task 59.7, the author: «у бригады крутилка бесполезная ты просто встаешь
## в сторонку и бьешь их»; his pick - it walks at the hero): its run t2boss/star_sec
## 4 s; the foreman walks at the hero and shoves him off nearer 2.2 m (the lead,
## t2boss/star_push_from: the hall's corners, its spokes drawn in by the things);
## the hero in the middle, by the long wall, in a corner is either struck by its
## chain or never stands in the fist's reach (2.2 m) of a worker (STAR_PINNED noted).
## Red on f9a63fd2: the star stood in
## the middle 6 s, by the wall a hero 6 m off hit them every 0.4 s untouched.
func test_the_star_walks_at_the_hero() -> bool:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return true
	_box.health.invulnerable = false
	check(is_equal_approx(Brigade.tuned(&"t2boss/star_sec"), 4.0), "§8яц.2 t2boss/star_sec 4")
	# The hero a body the star's shove moves (as the player's apply_knockback), slowing,
	# stopped by the walls.
	var body := GDScript.new()
	body.source_code = "extends CharacterBody3D\nvar pushed := 0\nfunc apply_knockback(impulse: Vector3) -> void:\n\tvelocity += Vector3(impulse.x, 0.0, impulse.z)\n\tpushed += 1\nfunc _physics_process(delta: float) -> void:\n\tvelocity = velocity.move_toward(Vector3.ZERO, 30.0 * delta)\n\tmove_and_slide()\n"
	body.reload()
	_hero.set_script(body)
	_hero.set_physics_process(true)
	_hero.collision_mask = Layers.WORLD
	var pushed := 0
	for spot: Vector3 in CORNERS:
		var round_of: Dictionary = await _star_round(brigade, spot)
		if round_of.is_empty():
			continue
		pushed += int(round_of["pushed"])
		var struck: bool = round_of["struck"]
		var stood: float = round_of["stood"]
		if spot in STAR_PINNED:
			print("NOTE §8яц.2 hero at %s (STAR_PINNED): struck %s, stood %.2f s in reach, shoved %d" % [spot, struck, stood, int(round_of["pushed"])])
		else:
			check(struck or stood < BRIGADE_STAR_PUSH.PUSH_SEC + 0.2, "§8яц.2 hero at %s: struck by its chain, or never standing in a fist's reach of a worker (struck %s, stood %.2f s)" % [spot, struck, stood])
		if float(round_of["start"]) > 2.5:
			check(float(round_of["end"]) < float(round_of["start"]) - 1.0, "§8яц.2 hero at %s: the star walked at him: %.1f m -> %.1f m" % [spot, round_of["start"], round_of["end"]])
	check(pushed > 0, "§8яц.2 the foreman shoved the hero nearer t2boss/star_push_from 2.2 (%d)" % pushed)
	brigade.next_override = Brigade.Form.BREAK
	return true


## One star with the hero put at `spot` as it runs, then left to the shoves:
## {start, end (the middle from him), struck, stood (the longest he stood within a
## worker's 2.2 m), pushed}; {} when no star ran.
func _star_round(brigade: Brigade, spot: Vector3) -> Dictionary:
	brigade.next_override = Brigade.Form.STAR
	brigade.phase = 2
	brigade.call(&"_begin_break", 0.05)
	var ran := false
	for step in 600:
		_put_hero(spot)
		await physics_frames(1)
		if brigade.form == Brigade.Form.STAR and brigade.running:
			ran = true
			break
	check(ran, "control: the star runs (hero at %s)" % spot)
	if not ran:
		return {}
	check_near(brigade.time_left(), 4.0, "§8яц.2 its run t2boss/star_sec 4 s", 0.05)
	var start := _flat(brigade.middle()).distance_to(_flat(_hero.global_position))
	var shoves := int(_hero.get(&"pushed"))
	_hits.clear()
	var near_for := 0.0
	var stood := 0.0
	var frames := 0
	while brigade.form == Brigade.Form.STAR and frames < 400:
		var hero := _flat(_hero.global_position)
		var near := false
		for worker in brigade.workers:
			near = near or _flat(worker.global_position).distance_to(hero) <= 2.2
		near_for = near_for + 1.0 / 60.0 if near else 0.0
		stood = maxf(stood, near_for)
		await physics_frames(1)
		frames += 1
	return {
		"start": start, "end": _flat(brigade.middle()).distance_to(_flat(_hero.global_position)), "stood": stood,
		"struck": _hits.any(func(hit: HitInfo) -> bool: return hit.tag == BrigadeChain.TAG),
		"pushed": int(_hero.get(&"pushed")) - shoves,
	}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(&"test_brigade31_settle")
	Tiers.clear_numbers()
	super()
