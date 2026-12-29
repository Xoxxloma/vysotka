extends TestCase
## «Керогаз»'s own passives (rules §8яяг), each alone on the game's defaults: the wide pool, the one that creeps after the
## hero, the blast as it goes out, the burning fists, the mire, the second canister; all six at once take nothing from
## each other; the numbers of levels 1 and 3, on a boss too. The numbers: rules §8яяг.25.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const ARSON := preload("res://drum/effects/arson.gd")
const LINES := preload("res://drum/module_lines.gd")
const CREEP := preload("res://drum/pool_creep.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
## The widest bodies of the rooms and the first boss.
const WIDE: Array[PackedScene] = [preload("res://enemies/brute.tscn"), preload("res://enemies/boss.tscn"), preload("res://enemies/piano.tscn")]
const ALL: Array[StringName] = [&"arson_wide", &"arson_follow", &"arson_blast", &"arson_fists", &"arson_slow", &"arson_two"]
## The canister's flight and a margin.
const LANDED := 0.6
## Where the hero at the origin throws it: his aim point with no mouse.
const AIM := Vector3(0.0, 0.0, -5.0)
const POOL_SEC := 4.0
## The pool's radius, the third level's.
const POOL := 1.6
const POOL_THIRD := 1.79
## The canister's hit, a tick of the pool, the burning on a second, a fist, the strong strike.
const HIT := 25.0
const TICK := 4.0
const AFTER := 8.0
const FIST := 10.0
const STRIKE := 30.0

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


## The drum anew with `passives` at `level`, the fires and the bodies of before gone, the hero at the origin.
func _level(passives: Array[StringName], level: int) -> void:
	_rig.rig.effects.reset_history()
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()
	_rig.hold(&"arson", [])
	_rig.hold(&"arson", passives, level)
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hits.clear()
	await physics_frames(2)


## Seconds till every pool is out.
func _pools_last() -> float:
	var steps := 0
	while not _pools().is_empty():
		await physics_frames(1)
		steps += 1
	return steps / float(Engine.physics_ticks_per_second)


## Rules §8яяг.25 and the ladder of the chambers: 4 / 4.5 / 5 s, level 3 its pool 1.79 m.
func test_the_chamber_s_own_levels() -> bool:
	await _stage([])
	for level: int in [1, 2, 3]:
		while _rig.rig.drum.drum.raise_level(&"arson", level):
			pass
		Events.drum_changed.emit()
		var shot := _rig.rig.effects.shot_of(&"arson")
		check_near(ARSON.radius_of(shot), POOL_THIRD if level == 3 else POOL, "level %d: metres" % level)
		check_near(shot.tune(&"module/arson/sec", 4.0), 3.5 + 0.5 * level, "level %d: seconds" % level)
	return true


func test_the_numbers_of_the_levels() -> bool:
	await _stage([])
	for level: int in [1, 3]:
		var third := level == 3
		await _level([&"arson_follow"], level)
		_rig.fire(&"arson")
		await _rig.wait(LANDED)
		check_near(await _pools_last() + LANDED - 0.5, POOL_SEC + (1.5 if third else 0.5), "«Хвост» %d: longer" % level, 0.15)
		await _level([&"arson_blast"], level)
		var aimed := await _burn()
		await _rig.wait(POOL_SEC)
		check_near(_rig.blows(aimed, &"arson_blast")[0], 36.0 if third else 22.0, "«Хлопок» %d" % level)
		await _level([&"arson_two"], level)
		aimed = await _burn()
		check_near(_rig.blows(aimed, &"arson")[0], HIT * (1.6 if third else 1.2), "«Спарка» %d: the canister's hit" % level, 0.01)
		await _level([&"arson_slow"], level)
		var foe := _foe(AIM)
		var elite := _foe(AIM + Vector3(1.2, 0.0, 0.0))
		elite.is_elite = true
		await physics_frames(2)
		_rig.fire(&"arson")
		await _rig.wait(LANDED)
		check_near(WorldTime.of(foe), 0.5 if third else 0.6, "«Гудрон» %d: the pace" % level)
		check(not elite.is_slowed(), "«Гудрон» %d: an elite is not slowed" % level)
		_rig.hits.clear()
		await _rig.wait(0.3)
		var hot := 1.35 if third else 1.15
		check_near(_rig.blows(elite, &"arson")[0], TICK * hot, "«Гудрон» %d: and burns the more" % level, 0.01)
		elite.global_position = Vector3(20.0, 0.0, 0.0)
		_rig.hits.clear()
		await _rig.wait(0.7)
		check_near(_rig.blows(elite, &"arson")[0], AFTER * 0.5 * hot, "«Гудрон» %d: the burning on too" % level, 0.01)
		await _level([&"arson_fists"], level)
		foe = await _hero_in_fire()
		_rig.hits.clear()
		await _rig.punch()
		check_near(_rig.blows(foe, &"")[0], FIST + (6.0 if third else 4.0), "«Запал» %d: one blow with the fist's" % level, 0.01)
		await _rig.wait(1.0)
		_rig.hits.clear()
		(_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike()
		await _rig.wait(1.0)
		check_near(_rig.blows(foe, HitInfo.TAG_STRIKE)[0], STRIKE + (20.0 if third else 12.0), "«Запал» %d: with the strong strike's" % level, 0.01)
	return true


func test_the_pool_is_wider() -> bool:
	await _stage([])
	var aimed := await _burn()
	var aside := _rig.dummy(aimed.position + Vector3(1.9, 0.0, 0.0))
	await _rig.wait(0.5)
	check_near(Rig.lost(aside), 0.0, "control: 1.9 m from its middle the plain pool does not burn")
	_rig.hold(&"arson", [&"arson_wide"])
	_rig.fire(&"arson")
	await _rig.wait(LANDED + 0.5)
	check(Rig.lost(aside) > 0.0, "the wide one does")
	return true


## Rules §8яяг: 35 / 45 / 55 % wider - 2.16, 2.32, 2.48 m; its card says the metres.
func test_the_wide_pool_by_its_levels() -> bool:
	await _stage([])
	for level: int in [1, 2, 3]:
		_rig.hold(&"arson", [&"arson_wide"], level)
		var radius: float = POOL * [1.35, 1.45, 1.55][level - 1]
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
	check(far <= POOL, "the hero 6 m off, 2 s later he stands in it: %.2f m" % far)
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
	var rim := _rig.dummy(aimed.position + Vector3(2.2, 0.0, 0.0))
	var far := _rig.dummy(aimed.position + Vector3(-2.6, 0.0, 0.0))
	await _rig.wait(POOL_SEC - LANDED - 0.2)
	check_near(Rig.lost(rim), 0.0, "control: past the pool's rim nothing while it burns")
	await _rig.wait(1.0)
	check_near(Rig.lost(rim), 22.0, "22 as it goes out")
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
	check_near(_rig.blows(foe, &"")[0], FIST, "control: no fire on the fists before it")
	check(not ARSON.burns(foe, &"arson"), "nor on him")
	foe = await _hero_in_fire()
	# Out of the fire, both of them.
	_rig.hero.global_position = Vector3(12.0, 0.0, 0.0)
	foe.free()
	foe = _rig.dummy(Vector3(12.0, 0.0, -1.4))
	await physics_frames(2)
	await _rig.punch()
	check_eq(_rig.blows(foe, &""), [FIST + 4.0] as Array[float], "one blow, 4 more in it")
	check(ARSON.burns(foe, &"arson"), "and he burns")
	await _rig.wait(3.1)
	_rig.hits.clear()
	await _rig.punch()
	check_near(_rig.blows(foe, &"")[0], FIST, "3 s after the fire no more")
	return true


## «Запал» asks him into the pool: a canister in the middle of the enemy, the hero by its side, body to body, is in the
## fire - the widest a fight has too.
func test_by_a_wide_enemy_he_stands_in_the_pool() -> bool:
	await _stage([])
	for body: PackedScene in WIDE:
		await _level([&"arson_fists"], 1)
		var wide := body.instantiate() as Enemy
		var by := AIM + Vector3(0.0, 0.0, wide.body_radius + Hero.BODY_RADIUS)
		wide.free()
		_rig.fire(&"arson")
		await _rig.wait(LANDED)
		_rig.hero.global_position = by
		var foe := _rig.dummy(AIM)
		await physics_frames(3)
		_rig.hits.clear()
		await _rig.punch()
		check_eq(_rig.blows(foe, &""), [FIST + 4.0] as Array[float], "%s: %.2f m from its middle his fists burn" % [body.resource_path.get_file(), by.distance_to(AIM)])
	return true


func test_the_fists_fire_is_left_in_its_room() -> bool:
	await _stage([&"arson_fists"])
	var foe := await _hero_in_fire()
	_rig.rig.effects.reset_history()  # The fire itself goes out with its room (main.gd).
	Events.tier_room_started.emit(RoomInfo.new())
	await physics_frames(2)
	_rig.hits.clear()
	await _rig.punch()
	check_near(_rig.blows(foe, &"")[0], FIST, "in the next room no fire of the last one's pool")
	return true


func test_the_mire_holds_them() -> bool:
	await _stage([&"arson_slow"])
	var foe := _foe(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	foe.global_position = _pools()[0].global_position
	await physics_frames(3)
	check(foe.is_slowed(), "in it he is slowed")
	check_near(WorldTime.of(foe), 0.6, "40 % slower")
	foe.global_position = _pools()[0].global_position + Vector3(3.5, 0.0, 0.0)
	await _rig.wait(0.2)
	check(not foe.is_slowed(), "out of it at once he is himself")
	return true


## Rules «Общие механики» 2: two slows on him - the stronger of those still alive, each for its own seconds: the mire's
## ends as he leaves the pool, though «Дальнобой»'s weaker slow of the pool's burns runs on.
func test_the_mire_ends_out_of_the_pool_with_another_slow_on() -> bool:
	await _stage([&"arson_slow"])
	Upgrades.apply({&"long_range": 1})
	var foe := _foe(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	foe.global_position = _pools()[0].global_position
	await _rig.wait(1.0)
	check(foe.health.hp < foe.health.max_hp, "control: the pool burnt him")
	check_near(WorldTime.of(foe), 0.6, "in the pool the mire's, the stronger, not the two together")
	foe.global_position = _pools()[0].global_position + Vector3(3.5, 0.0, 0.0)
	await _rig.wait(0.3)
	var card := 1.0 - Tuning.f(&"long_range/slow", 0.0)
	check(card > 0.6 and card < 1.0, "control: the card's slow is the weaker: %.2f" % card)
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


## Rules §8яяг.25: «Спарка» - the fire of both its pools and the burning on after them are 0 / 8 / 15 % stronger; «Гудрон»'s
## 15 / 25 / 35 % add to it, whichever was taken first.
func test_two_canisters_fire_is_hotter_by_its_levels() -> bool:
	await _stage([])
	for level: int in [1, 2, 3]:
		var more := 1.0 + Rig.at_level(level, 0.0, 0.08, 0.15)
		var both := more + Rig.at_level(level, 0.15, 0.25, 0.35)
		await _check_the_fire([&"arson_two"], level, more)
		await _check_the_fire([&"arson_slow", &"arson_two"], level, both)
		await _check_the_fire([&"arson_two", &"arson_slow"], level, both)
	return true


## With `passives` at `level` both pools burn, and burn on, × `hot`.
func _check_the_fire(passives: Array[StringName], level: int, hot: float) -> void:
	await _level(passives, level)
	var foes: Array[Dummy] = [_rig.dummy(AIM), _rig.dummy(AIM + Vector3(0.0, 0.0, -4.0))]
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	_rig.hits.clear()
	await _rig.wait(0.6)
	for foe in foes:
		check_near(_rig.blows(foe, &"arson")[0], TICK * hot, "%s %d: the pool at %s" % [passives, level, foe.position], 0.01)
		foe.global_position = Vector3(20.0, 0.0, foe.position.z)
	_rig.hits.clear()
	await _rig.wait(0.7)
	for foe in foes:
		check_near(_rig.blows(foe, &"arson")[0], AFTER * 0.5 * hot, "%s %d: the burning on after it" % [passives, level], 0.01)


## Its card says nothing of the fire at level 1, where it is no stronger.
func test_the_two_canisters_card() -> bool:
	for level: int in [1, 2, 3]:
		var line := LINES.augment_line(&"arson_two", level)
		check(line.contains("%d%%" % Rig.at_level(level, 20.0, 40.0, 60.0)), "level %d: the canisters' hit: %s" % [level, line])
		check_eq(line.contains("Огонь сильнее"), level > 1, "level %d: the fire from level 2 on: %s" % [level, line])
		if level > 1:
			check(line.contains(" 8%" if level == 2 else " 15%"), "level %d: its share: %s" % [level, line])
	return true


## Each canister its own hit, a body one a shot: alone where the two pools meet it is hit once, another by it takes the
## other canister's.
func test_two_canisters_hit_a_body_once() -> bool:
	await _stage([&"arson_wide", &"arson_two"])
	# The wide pools meet 7.16 m off, edge to edge.
	var foe := _rig.dummy(Vector3(0.0, 0.0, -7.16))
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	check_eq(_canister_hits(foe), 1, "§8яяг in both pools, one hit of the two canisters: %s" % [_rig.blows(foe, &"arson")])
	_rig.rig.effects.reset_history()
	_rig.hits.clear()
	var other := _rig.dummy(Vector3(1.0, 0.0, -6.5))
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
	return _rig.blows(enemy, &"arson").filter(func(amount: float) -> bool: return is_equal_approx(amount, HIT * 1.2)).size()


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
		check(absf(way.x) > 3.0 and absf(way.z) < 0.5, "7 m to the wall: the second beside the first: %s" % way)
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
		check_near(pools[0].global_position.distance_to(pools[1].global_position), POOL * 1.35 * 2.0, "their wide rims together", 0.4)
	check(near.is_slowed(), "their mire holds")
	await _rig.wait(1.4)
	var crept := _pools().filter(func(pool: Node3D) -> bool: return Vector2(pool.global_position.x, pool.global_position.z).length() < 2.8)
	check_eq(crept.size(), 1, "one crept to the hero, the other stays")
	var foe := _rig.dummy(Vector3(0.0, 0.0, -1.4))
	await physics_frames(2)
	await _rig.punch()
	check_eq(_rig.blows(foe, &""), [FIST + 4.0] as Array[float], "his fists burn")
	await _rig.wait(3.0)
	check_eq(_rig.blows(past, &"arson_blast").size(), 1, "the one that stayed goes out with its blast")
	check_eq(_rig.blows(foe, &"arson_blast").size(), 1, "and the one that crept")
	return true


## Rules §8яяг.18: the shares of its fire and of its canister add up with what else makes the shot harder, 200 % at the most.
func test_the_fire_s_shares_add_up_with_the_shot_s() -> bool:
	await _stage([])
	_rig.hold(&"arson", [&"arson_slow", &"arson_two"], 3)
	for row: Array in [[1.0, 2.5, 2.6], [2.5, 3.0, 3.0]]:
		var harder: float = row[0]
		var foe := _rig.dummy(AIM)
		await physics_frames(2)
		var raise := func(shot: Shot) -> void: shot.might.raise(harder)
		_rig.rig.effects.shot_begun.connect(raise)
		_rig.fire(&"arson")
		_rig.rig.effects.shot_begun.disconnect(raise)
		await _rig.wait(LANDED)
		var blows := _rig.blows(foe, &"arson")
		check_near(blows[0], 25.0 * (row[2] as float), "the canister, the shot %.1f harder" % harder, 0.01)
		check_near(blows[1], 4.0 * (row[1] as float), "the fire, the shot %.1f harder" % harder, 0.01)
		foe.free()
		_rig.rig.effects.reset_history()
	return true
