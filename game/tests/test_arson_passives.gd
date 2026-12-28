extends TestCase
## «Керогаз»'s own passives (rules §8яяг), each alone on the game's defaults: the wide pool, the one that creeps after the
## hero, the blast as it goes out, the burning fists, the mire, the second canister; all six at once take nothing from
## each other. The numbers: docs/tasks/125_one_chamber.md, «Керогаз».

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const ARSON := preload("res://drum/effects/arson.gd")
const LINES := preload("res://drum/module_lines.gd")
const CREEP := preload("res://drum/pool_creep.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const ALL: Array[StringName] = [&"arson_wide", &"arson_follow", &"arson_blast", &"arson_fists", &"arson_slow", &"arson_two"]
## The canister's flight and a margin.
const LANDED := 0.6
## Where the hero at the origin throws it: his aim point with no mouse.
const AIM := Vector3(0.0, 0.0, -5.0)
const POOL_SEC := 4.0

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	super.cleanup()


func _stage(passives: Array[StringName]) -> void:
	_rig = Rig.new(self, &"arson", passives)
	await physics_frames(2)


## A pool laid at the aim (AIM) with an enemy in it.
func _burn() -> Dummy:
	var aimed := _rig.dummy(AIM)
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	return aimed


## The hero in the pool, an enemy within his fists' reach.
func _hero_in_fire() -> Dummy:
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	_rig.hero.global_position = AIM + Vector3(0.0, 0.0, 1.5)
	var foe := _rig.dummy(AIM)
	await physics_frames(3)
	return foe


## A creep at `at` that no fire kills, after nobody.
func _foe(at: Vector3) -> Enemy:
	var foe := CREEP_SCENE.instantiate() as Enemy
	foe.setup(null, null)
	foe.position = at
	add_node(foe)
	foe.health.max_hp = Rig.TOUGH
	foe.health.reset()
	return foe


## The pools burning now.
func _pools() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in _rig.rig.effects.find_children("*", "Node3D", true, false):
		if node.has_node(^"Floor") and not node.is_queued_for_deletion():
			out.append(node as Node3D)
	return out


func test_the_pool_is_wider() -> bool:
	await _stage([])
	var aimed := await _burn()
	var aside := _rig.dummy(aimed.position + Vector3(2.6, 0.0, 0.0))
	await _rig.wait(0.5)
	check_near(Rig.lost(aside), 0.0, "control: 2.6 m from its middle the plain pool does not burn")
	_rig.hold(&"arson", [&"arson_wide"])
	_rig.fire(&"arson")
	await _rig.wait(LANDED + 0.5)
	check(Rig.lost(aside) > 0.0, "the wide one does")
	return true


## Rules §8яяг: 35 / 45 / 55 % wider - 2.7, 2.9, 3.1 m; its card says the metres.
func test_the_wide_pool_by_its_levels() -> bool:
	await _stage([])
	for level: int in [1, 2, 3]:
		_rig.hold(&"arson", [&"arson_wide"], level)
		var radius: float = 2.0 * [1.35, 1.45, 1.55][level - 1]
		check_near(ARSON.radius_of(_rig.rig.effects.shot_of(&"arson")), radius, "level %d: %.1f m" % [level, radius])
		check(LINES.augment_line(&"arson_wide", level).contains(Strings.decimal(radius)), "its card says it")
	return true


func test_the_pool_creeps_after_the_hero() -> bool:
	await _stage([&"arson_follow"])
	await _burn()
	var pool := _pools()[0]
	check_near(pool.global_position.distance_to(AIM), 0.0, "control: it lands at the aim", 0.6)
	_rig.hero.global_position = pool.global_position + Vector3(6.0, 0.0, 0.0)
	await _rig.wait(2.0)
	var far := pool.global_position.distance_to(_rig.hero.global_position)
	check(far <= 2.0, "the hero 6 m off, 2 s later he stands in it: %.2f m" % far)
	check_near(_rig.hero.health.hp, _rig.hero.health.max_hp, "and it does not burn him")
	return true


func test_the_pool_creeps_round_what_stands_in_its_way() -> bool:
	var layout := _room(Vector2(16.0, 16.0))
	layout.obstacles.append(Rect2(-2.0, -1.0, 4.0, 2.0))
	var nav := RoomNav.new(layout)
	var creep := CREEP.new()
	var at := Vector3(0.0, 0.0, -4.0)
	var goal := Vector3(0.0, 0.0, 4.0)
	var inside := 0
	for tick in 240:
		at = creep.step(at, goal, nav, 4.0, 1.0 / 60.0)
		inside += 0 if layout.is_free(Vector2(at.x, at.z), 0.05) else 1
	check_eq(inside, 0, "never over a thing in its way")
	check_near(at.distance_to(goal), 0.0, "and it comes to him", 0.1)
	return true


func test_the_pool_goes_out_with_a_blast() -> bool:
	await _stage([&"arson_blast"])
	var aimed := await _burn()
	var rim := _rig.dummy(aimed.position + Vector3(2.6, 0.0, 0.0))
	var far := _rig.dummy(aimed.position + Vector3(-3.2, 0.0, 0.0))
	await _rig.wait(POOL_SEC - LANDED - 0.2)
	check_near(Rig.lost(rim), 0.0, "control: past the pool's rim nothing while it burns")
	await _rig.wait(1.0)
	check_near(Rig.lost(rim), 25.0, "25 as it goes out")
	check_near(Rig.lost(far), 0.0, "past 0.8 m from the rim nothing")
	check_eq(_rig.blows(aimed, &"arson_blast").size(), 1, "one in it: one blast")
	return true


func test_a_new_room_puts_it_out_with_no_blast() -> bool:
	await _stage([&"arson_blast"])
	var aimed := await _burn()
	_rig.rig.effects.reset_history()
	await _rig.wait(POOL_SEC + 0.5)
	check(_rig.blows(aimed, &"arson_blast").is_empty(), "no blast of a pool a new room put out")
	return true


func test_the_fists_burn_out_of_the_fire() -> bool:
	await _stage([&"arson_fists"])
	var foe := _rig.dummy(Vector3(0.0, 0.0, -1.4))
	await physics_frames(2)
	await _rig.punch()
	check(_rig.blows(foe, &"arson_fists").is_empty(), "control: no fire on the fists before it")
	foe = await _hero_in_fire()
	# Out of the fire, both of them.
	_rig.hero.global_position = Vector3(12.0, 0.0, 0.0)
	foe.global_position = Vector3(12.0, 0.0, -1.4)
	await physics_frames(2)
	await _rig.punch()
	var burns := _rig.blows(foe, &"arson_fists")
	check(burns.size() == 1 and is_equal_approx(burns[0], 5.0), "the blow's fire: 5 once, got %s" % [burns])
	await _rig.wait(3.0)
	await _rig.punch()
	check_eq(_rig.blows(foe, &"arson_fists").size(), 1, "3 s after the fire no more")
	return true


func test_the_fists_fire_is_left_in_its_room() -> bool:
	await _stage([&"arson_fists"])
	var foe := await _hero_in_fire()
	await _rig.punch()
	check_eq(_rig.blows(foe, &"arson_fists").size(), 1, "control: the fists burn")
	_rig.rig.effects.reset_history()  # The fire itself goes out with its room (main.gd).
	Events.tier_room_started.emit(RoomInfo.new())
	await _rig.wait(0.4)
	await _rig.punch()
	check_eq(_rig.blows(foe, &"arson_fists").size(), 1, "in the next room no fire of the last one's pool")
	return true


func test_the_strong_strike_burns_for_more() -> bool:
	await _stage([&"arson_fists"])
	var foe := await _hero_in_fire()
	Events.enemy_hit.emit(foe, HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.FORWARD, 0.0, HitInfo.TAG_STRIKE))
	var burns := _rig.blows(foe, &"arson_fists")
	check(burns.size() == 1 and is_equal_approx(burns[0], 15.0), "the strong strike's fire: 15, got %s" % [burns])
	return true


func test_the_mire_halves_their_pace() -> bool:
	await _stage([&"arson_slow"])
	var foe := _foe(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	foe.global_position = _pools()[0].global_position
	await physics_frames(3)
	check(foe.is_slowed(), "in it he is slowed")
	check_near(WorldTime.of(foe), 0.5, "to half his pace")
	foe.global_position = _pools()[0].global_position + Vector3(3.5, 0.0, 0.0)
	await _rig.wait(0.2)
	check(not foe.is_slowed(), "out of it at once he is himself")
	return true


## Rules «Общие механики» 2: two slows on him - the stronger of those still alive, each for its own seconds: the mire's
## half ends as he leaves the pool, though «Дальнобой»'s weaker slow of the pool's burns runs on.
func test_the_mire_s_half_ends_out_of_the_pool_with_another_slow_on() -> bool:
	await _stage([&"arson_slow"])
	Upgrades.apply({&"long_range": 1})
	var foe := _foe(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	foe.global_position = _pools()[0].global_position
	await _rig.wait(1.0)
	check(foe.health.hp < foe.health.max_hp, "control: the pool burnt him")
	check_near(WorldTime.of(foe), 0.5, "in the pool the mire's half, the stronger, not the two together")
	foe.global_position = _pools()[0].global_position + Vector3(3.5, 0.0, 0.0)
	await _rig.wait(0.3)
	var card := 1.0 - Tuning.f(&"long_range/slow", 0.0)
	check(card > 0.5 and card < 1.0, "control: the card's slow is the weaker: %.2f" % card)
	check_near(WorldTime.of(foe), card, "out of it «Дальнобой»'s own share")
	await _rig.wait(POOL_SEC + 3.0)
	check(not foe.is_slowed(), "and then he is himself")
	check_near(WorldTime.of(foe), 1.0, "at his whole pace")
	return true


func test_two_canisters_burn_two_places() -> bool:
	await _stage([&"arson_two"])
	var near := _rig.dummy(Vector3(0.0, 0.0, -5.0))
	var past := _rig.dummy(Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED + 0.6)
	check_eq(_pools().size(), 2, "two pools")
	check(Rig.lost(near) > 0.0 and Rig.lost(past) > 0.0, "both 4 m apart burn: %.0f, %.0f" % [Rig.lost(near), Rig.lost(past)])
	return true


## Each canister its own hit, a body one a shot: alone where the two pools meet it is hit once, another by it takes the
## other canister's.
func test_two_canisters_hit_a_body_once() -> bool:
	await _stage([&"arson_wide", &"arson_two"])
	var foe := _rig.dummy(Vector3(0.0, 0.0, -7.0))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	check_eq(_canister_hits(foe), 1, "§8яяг in both pools, one hit of the two canisters: %s" % [_rig.blows(foe, &"arson")])
	_rig.rig.effects.reset_history()
	_rig.hits.clear()
	var other := _rig.dummy(Vector3(1.0, 0.0, -7.0))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	check(_canister_hits(foe) == 1 and _canister_hits(other) == 1, "two in both pools: one each")
	_rig.hits.clear()
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	check_eq(_canister_hits(foe), 1, "the next shot hits it again")
	return true


## The canisters' own hits on `enemy`, the fire's ticks apart.
func _canister_hits(enemy: Dummy) -> int:
	return _rig.blows(enemy, &"arson").filter(func(amount: float) -> bool: return is_equal_approx(amount, 25.0)).size()


func test_the_second_canister_falls_beside_at_a_wall() -> bool:
	var arena := Arena.new()
	arena.layout = _room(Vector2(14.0, 14.0))
	add_node(arena)
	await _stage([&"arson_two"])
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	var pools := _pools()
	check_eq(pools.size(), 2, "two pools")
	if pools.size() == 2:
		var way := pools[0].global_position - pools[1].global_position
		check(absf(way.x) > 3.5 and absf(way.z) < 0.5, "7 m to the wall: the second beside the first: %s" % way)
	return true


## A bare room of `size`.
func _room(size: Vector2) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = &"arson_passives"
	layout.size = size
	return layout


func test_all_six_together() -> bool:
	await _stage(ALL)
	var near := _rig.dummy(Vector3(0.0, 0.0, -5.0))
	var past := _rig.dummy(Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	var pools := _pools()
	check_eq(pools.size(), 2, "two pools")
	if pools.size() == 2:
		check_near(pools[0].global_position.distance_to(pools[1].global_position), 4.0, "4 m apart", 0.4)
	check(near.is_slowed(), "their mire holds")
	await _rig.wait(1.4)
	var crept := _pools().filter(func(pool: Node3D) -> bool: return Vector2(pool.global_position.x, pool.global_position.z).length() < 2.8)
	check_eq(crept.size(), 1, "one crept to the hero, the other stays")
	var foe := _rig.dummy(Vector3(0.0, 0.0, -1.4))
	await physics_frames(2)
	await _rig.punch()
	check_eq(_rig.blows(foe, &"arson_fists").size(), 1, "his fists burn")
	await _rig.wait(3.0)
	check_eq(_rig.blows(past, &"arson_blast").size(), 1, "the one that stayed goes out with its blast")
	check_eq(_rig.blows(foe, &"arson_blast").size(), 1, "and the one that crept")
	return true
