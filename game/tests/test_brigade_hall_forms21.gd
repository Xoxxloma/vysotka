## Rules §8у.14 (task 21, idea 5; the critic's play review): the Brigade's
## formations in the real assembly hall (its walls, pilasters, machine rows,
## benches, cabinets) - each from the hall's middle, two corners, by a wall and
## by a pilaster: while it runs every worker is within 1 m of its place in 90 %
## of the frames or more, and no chain stretches past 1.2 of its length; the
## line never mirrors on its turn (no worker crosses it).
extends TestCase

const SOURCE := &"test_brigade_hall_forms21"
## The hero's spots in the hall (its own space): the middle, the north-east and
## the south-west corners, by the south wall, by the west wall's north pilaster.
const SPOTS: Array[Vector3] = [
	Vector3(0.0, 0.0, 0.0), Vector3(9.5, 0.0, -6.5), Vector3(-9.5, 0.0, 6.8),
	Vector3(0.0, 0.0, 6.8), Vector3(-9.8, 0.0, -5.5),
]
const NEAR := 1.0
const NEAR_SHARE := 0.9
const STRETCH_MOST := 1.2
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _hero: CharacterBody3D


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _enter() -> Brigade:
	_knob(&"t2boss/brigade", 1.0)
	_knob(&"run/tiers", 2.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	# Its formations alone: nobody let in at the breaks.
	_knob(&"t2boss/extras_max", 0.0)
	MetaPerks.open_tier(2)
	_arena = Arena.new()
	add_node(_arena)
	_hero = HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	_hero.add_child(health)
	add_node(_hero)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	_director.setup(_arena, _hero, _waves)
	_director.begin(4141)
	await physics_frames(3)
	_director.ctx.rooms.enter_tier(2, true)
	await physics_frames(10)
	# A stand-in hero that never stops a worker.
	_hero.collision_layer = 0
	_hero.collision_mask = 0
	for enemy in _waves.get_enemies():
		if enemy is Brigade:
			return enemy
	return null


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


## Runs `form` with the hero at `spot` (the hall's space) for `most` seconds at
## most: per worker its share of frames within NEAR of its place, the chains'
## most stretch, the line's order across kept.
func _watch(brigade: Brigade, form: Brigade.Form, spot: Vector3, most: float) -> Dictionary:
	_hero.global_position = _arena.global_position + spot
	brigade.next_override = form
	brigade.phase = 2 if form == Brigade.Form.STAR else 1
	brigade.call(&"_begin_break", 0.05)
	var near: Array[int] = [0, 0, 0, 0, 0]
	var frames := 0
	var stretch := 0.0
	var crossed := 0
	var started := false
	var left := most
	while left > 0.0:
		await physics_frames(1)
		left -= 1.0 / 60.0
		if started and brigade.form != form:
			break
		if not brigade.running:
			continue
		started = true
		frames += 1
		for index in brigade.workers.size():
			var worker := brigade.workers[index]
			if _flat(worker.global_position).distance_to(_flat(worker.goal)) <= NEAR:
				near[index] += 1
		for chain in brigade.chains:
			stretch = maxf(stretch, chain.span() / maxf(chain.length, 0.01))
		if form == Brigade.Form.LINE:
			# Their order across the line as it was laid: never mirrored.
			var across: Vector3 = brigade.get(&"_line_across")
			for index in brigade.workers.size() - 1:
				var here := brigade.workers[index].global_position.dot(across)
				var next := brigade.workers[index + 1].global_position.dot(across)
				crossed += 1 if here > next + 0.5 else 0
	brigade.next_override = Brigade.Form.BREAK
	var shares: Array[float] = []
	for count in near:
		shares.append(float(count) / maxf(float(frames), 1.0))
	return {"frames": frames, "shares": shares, "stretch": stretch, "crossed": crossed}


func _check_form(form: Brigade.Form, label: String, most: float) -> void:
	var brigade := await _enter()
	check(brigade != null, "control: the Brigade in the hall")
	if brigade == null:
		return
	for spot in SPOTS:
		var seen := await _watch(brigade, form, spot, most)
		var where := "%s from %s" % [label, spot]
		# (31.8b: the ring at 7 m/s from a corner closes in under a second.)
		check(int(seen["frames"]) > 20, "control: %s ran (%d frames)" % [where, seen["frames"]])
		var shares: Array[float] = seen["shares"]
		check(shares.all(func(share: float) -> bool: return share >= NEAR_SHARE), "§8у.14 %s: each within 1 m of its place in 90 %%+ of the frames: %s" % [where, shares.map(func(s: float) -> String: return "%.2f" % s)])
		check(float(seen["stretch"]) <= STRETCH_MOST, "§8у.14 %s: no chain past 1.2 of its length (%.2f)" % [where, seen["stretch"]])
		if form == Brigade.Form.LINE:
			check_eq(int(seen["crossed"]), 0, "§8у.14 %s: its places never mirror on the turn" % where)


func test_the_line_in_the_hall() -> bool:
	await _check_form(Brigade.Form.LINE, "the line", 20.0)
	return true


func test_the_ring_in_the_hall() -> bool:
	await _check_form(Brigade.Form.RING, "the ring", 10.0)
	return true


func test_the_star_in_the_hall() -> bool:
	await _check_form(Brigade.Form.STAR, "the star", 12.0)
	return true


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


## §8у.15 (task 68.5): the pendulum and the scissors in the hall too.
func test_the_pendulum_in_the_hall() -> bool:
	await _check_form(Brigade.Form.PENDULUM, "the pendulum", 12.0)
	return true


func test_the_scissors_in_the_hall() -> bool:
	await _check_form(Brigade.Form.SCISSORS, "the scissors", 8.0)
	return true
