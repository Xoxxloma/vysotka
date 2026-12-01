extends TestCase
## Attack tokens (rules 7.3, task 2 step 4): no more than three creeps attack the
## hero at once; the rest circle 3-4 m away, work round to his back and feint;
## the brute takes none.

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const SOURCE := &"test_attack_tokens"


func cleanup() -> void:
	Tuning.remove_modifiers(SLAM_SOURCE)
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super.cleanup()


## The hero who never dies, aiming along `aim`.
func _hero(aim: Vector3 = Vector3.FORWARD) -> Player:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_aim_override(aim)
	player.control_enabled = false
	return player


func _enemy(scene: PackedScene, at: Vector3, target: Node3D) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _ring(count: int, radius: float, target: Node3D) -> Array[Creep]:
	var out: Array[Creep] = []
	for i in count:
		var angle := TAU * float(i) / float(count)
		out.append(_enemy(CREEP_SCENE, Vector3(cos(angle), 0.0, sin(angle)) * radius, target) as Creep)
	return out


func test_numbers_come_from_the_rules() -> bool:
	var hero := _hero()
	_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -8.0), hero)
	await physics_frames(1)
	var expected: Dictionary[StringName, float] = {
		&"ai/melee_tokens": 3.0, &"ai/shot_tokens": 2.0, &"ai/leap_tokens": 1.0, &"ai/circle_min": 3.0, &"ai/circle_max": 4.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	return true


func test_the_tokens_themselves() -> bool:
	var hero := _hero()
	var creeps := _ring(4, 10.0, null)
	await physics_frames(1)
	for i in 3:
		check(AttackTokens.take(hero, AttackTokens.MELEE, creeps[i]), "token %d taken" % (i + 1))
	check(not AttackTokens.take(hero, AttackTokens.MELEE, creeps[3]), "no fourth")
	check(AttackTokens.take(hero, AttackTokens.MELEE, creeps[0]), "a holder asking again keeps its own")
	check_eq(AttackTokens.taken(hero, AttackTokens.MELEE), 3, "three taken")
	check(AttackTokens.available(hero, AttackTokens.SHOT), "the shot tokens are apart")
	AttackTokens.release(creeps[1])
	check(AttackTokens.take(hero, AttackTokens.MELEE, creeps[3]), "one given back: the fourth gets it")
	creeps[2].stun(1.0)
	check_eq(AttackTokens.taken(hero, AttackTokens.MELEE), 2, "a stunned holder holds nothing")
	creeps[0].health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	check_eq(AttackTokens.taken(hero, AttackTokens.MELEE), 1, "nor does a dead one")
	return true


func test_no_more_than_three_attack_at_once() -> bool:
	var hero := _hero()
	var creeps := _ring(6, 2.5, hero)
	var most := 0
	var circled := 0
	for i in 300:
		await physics_frames(1)
		var attacking := 0
		for creep in creeps:
			if creep.state == Creep.State.WINDUP or creep.state == Creep.State.LUNGE:
				attacking += 1
			if creep.is_waiting_for_token():
				circled += 1
		most = maxi(most, attacking)
		check(attacking <= 3, "frame %d: %d creeps attack at once" % [i, attacking])
		if attacking > 3:
			break
	check_eq(most, 3, "three do attack at once")
	check(circled > 0, "the others wait for a token")
	return true


func test_without_a_token_it_circles_to_the_back_and_feints_harmlessly() -> bool:
	# What a test before may have left in the statics: the tokens held, the search's tick.
	AttackTokens.clear()
	Enemy._search_tick = -1
	Tuning.add_modifier(SOURCE, &"ai/melee_tokens", Tuning.Op.SET, 0.0)
	var hero := _hero(Vector3.FORWARD)
	var creeps := _ring(3, 6.0, hero)
	creeps[0].position = Vector3(0.0, 0.0, -6.0)
	var feints := 0
	var hp := hero.health.hp
	for i in 360:
		await physics_frames(1)
		for creep in creeps:
			if creep.state == Creep.State.FEINT:
				feints += 1
			check(creep.state != Creep.State.WINDUP, "no token, no attack")
	check_near(hero.health.hp, hp, "the feints do no damage")
	check(feints > 0, "the creeps feint")
	# Measured while circling only (a feint's hop takes a creep a metre nearer for
	# a moment, and the next may follow at once): 2 s of the CIRCLE state.
	var distances: Array[float] = []
	var fronts: Array[float] = []
	for i in 120:
		await physics_frames(1)
		for creep in creeps:
			if creep.state != Creep.State.CIRCLE:
				continue
			var offset := Enemy.flat(creep.global_position - hero.global_position)
			distances.append(offset.length())
			fronts.append(offset.normalized().dot(Vector3.FORWARD))
	distances.sort()
	fronts.sort()
	check(not distances.is_empty(), "control: the creeps circle")
	if not distances.is_empty():
		# The lead's measure (O-1, as QA's 69c69b9): the median 2.8 m or more, and
		# 80 % of the circling within 2.5-4.5 m (the ring's 3-4 m and a step about it).
		var median := distances[distances.size() / 2]
		check(median >= 2.8 and median <= 4.0, "§7.3 it circles 3-4 m away: the median %.2f m" % median)
		var within := distances.filter(func(d: float) -> bool: return d >= 2.5 and d <= 4.5).size()
		check(float(within) >= 0.8 * distances.size(), "80 %% of the circling within 2.5-4.5 m: %d of %d" % [within, distances.size()])
		check(fronts[fronts.size() / 2] < 0.0, "behind the hero who looks along -Z, mostly: %.2f" % fronts[fronts.size() / 2])
	for creep in creeps:
		check(creep.is_waiting_for_token(), "waiting for a token")
	return true


func test_a_token_freed_sends_a_circling_creep_in() -> bool:
	Tuning.add_modifier(SOURCE, &"ai/melee_tokens", Tuning.Op.SET, 0.0)
	var hero := _hero()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -2.5), hero) as Creep
	for i in 30:
		await physics_frames(1)
	check(creep.is_waiting_for_token(), "control: no token, it circles")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	var attacked := false
	for i in 240:
		await physics_frames(1)
		attacked = attacked or creep.state == Creep.State.WINDUP
	check(attacked, "a token to be had: it comes in and attacks")
	return true


func test_a_cut_attack_gives_its_token_back() -> bool:
	var hero := _hero()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.8), hero) as Creep
	for i in 60:
		await physics_frames(1)
		if creep.state == Creep.State.WINDUP:
			break
	check(AttackTokens.holds(hero, AttackTokens.MELEE, creep), "winding up, it holds a token")
	creep.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check(not AttackTokens.holds(hero, AttackTokens.MELEE, creep), "cut, it holds none")
	check_eq(AttackTokens.taken(hero, AttackTokens.MELEE), 0, "and the token is free")
	return true


func test_the_brute_takes_no_token() -> bool:
	_slam_close()
	Tuning.add_modifier(SOURCE, &"ai/melee_tokens", Tuning.Op.SET, 0.0)
	var hero := _hero()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -2.5), hero) as Brute
	var slammed := false
	for i in 90:
		await physics_frames(1)
		slammed = slammed or brute.state == Brute.State.TELEGRAPH
	check(slammed, "with no tokens at all the brute still winds up its circle")
	return true


func test_one_burst_at_a_time() -> bool:
	# The limit itself, at one (the rules' default is two since the author's demo).
	Tuning.add_modifier(SOURCE, &"ai/shot_tokens", Tuning.Op.SET, 1.0)
	var hero := _hero()
	var shooters: Array[Shooter] = [
		_enemy(SHOOTER_SCENE, Vector3(-8.0, 0.0, 0.0), hero) as Shooter,
		_enemy(SHOOTER_SCENE, Vector3(8.0, 0.0, 0.0), hero) as Shooter,
	]
	var fired: Dictionary[int, bool] = {}
	for i in 480:
		await physics_frames(1)
		var aiming := 0
		for shooter in shooters:
			if shooter.state == Shooter.State.AIM or shooter.state == Shooter.State.BURST:
				aiming += 1
				fired[shooter.get_instance_id()] = true
		check(aiming <= 1, "frame %d: %d shooters aim or fire at once" % [i, aiming])
		if aiming > 1:
			break
	check_eq(fired.size(), 2, "both fire, one after the other")
	return true


func test_the_token_goes_back_after_the_attack() -> bool:
	Tuning.add_modifier(SOURCE, &"ai/melee_tokens", Tuning.Op.SET, 1.0)
	var hero := _hero()
	var first := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.8), hero) as Creep
	var second := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 3.0), hero) as Creep
	var attacked: Dictionary[int, bool] = {}
	for i in 360:
		await physics_frames(1)
		for creep in [first, second]:
			if creep.state == Creep.State.WINDUP:
				attacked[creep.get_instance_id()] = true
	check_eq(attacked.size(), 2, "one token, two creeps: each gets its turn")
	return true


## The author's demo (30 Nov): without a token a creep works round to the hero's
## back; with the hero by a wall that was a spot behind the wall or off the floor.
## Round a hero in a corner, every circling creep stands on the walkable floor and
## the game's camera sees it over the walls.
func test_round_a_hero_in_a_corner_the_circling_stay_on_the_floor_and_in_sight() -> bool:
	Tuning.add_modifier(SOURCE, &"ai/melee_tokens", Tuning.Op.SET, 0.0)
	var arena := Arena.new()
	add_node(arena)
	var room := arena.nav.bounds()
	var hero := _hero(Vector3.FORWARD)
	# In the corner nearest the camera, looking away from it: "his back" is the walls.
	hero.global_position = Vector3(room.position.x + 1.2, 0.0, room.end.y - 1.2)
	var camera := Camera3D.new()
	add_node(camera)
	var pitch := deg_to_rad(55.0)
	camera.global_position = hero.global_position + Vector3(0.0, sin(pitch), cos(pitch)) * 24.0
	camera.rotation = Vector3(-pitch, 0.0, 0.0)
	camera.current = true
	var creeps: Array[Creep] = []
	for i in 7:
		var angle := -PI * 0.5 + PI * 0.5 * float(i) / 6.0
		var creep := CREEP_SCENE.instantiate() as Creep
		creep.setup(hero, arena.nav)
		creep.position = hero.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 3.5
		add_node(creep)
		creeps.append(creep)
	await seconds(5.0)
	var thin := arena.nav.with_radius(0.05)
	var space := camera.get_world_3d().direct_space_state
	var seen := 0
	for creep in creeps:
		var at := creep.global_position
		check(room.has_point(Vector2(at.x, at.z)), "inside the room: %s" % at)
		check(thin.is_walkable_line(at, at), "on the floor, in nothing solid: %s" % at)
		var sight := PhysicsRayQueryParameters3D.create(camera.global_position, at + Vector3(0.0, Creep.SEEN_HEIGHT, 0.0), Layers.WORLD)
		if space.intersect_ray(sight).is_empty():
			seen += 1
	check(seen >= 5, "the camera sees most of them round his back by the wall: %d of 7" % seen)
	# Where it heads, whatever angle round him it wants: walkable floor the camera
	# sees (pressed by the others a creep may stand a little off it for a moment).
	var probe := creeps[0]
	for step in 24:
		var angle := TAU * float(step) / 24.0
		var spot: Vector3 = probe.call(&"_ring_spot", hero.global_position, 3.5, angle)
		check(probe.nav.is_walkable_line(spot, spot), "angle %.2f: the spot is walkable floor: %s" % [angle, spot])
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, spot + Vector3(0.0, Creep.SEEN_HEIGHT, 0.0), Layers.WORLD)
		check(space.intersect_ray(query).is_empty(), "angle %.2f: the camera sees it: %s" % [angle, spot])
	return true


## The brute's slam round itself is off since task 4 (`brute/slam_close` 0):
## the tests of it switch it on for themselves.
const SLAM_SOURCE := &"legacy_slam"


func _slam_close() -> void:
	Tuning.add_modifier(SLAM_SOURCE, &"brute/slam_close", Tuning.Op.SET, 1.0)
