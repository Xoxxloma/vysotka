extends TestCase
## Task 105.9 (docs/tasks/84_tier4_palace.md 84.1, task 103; the plan .logs/critic/t105/plan.md
## slice 105.9; the lead: a singer 99 on tier 4): «Колокол» - three singers, one dome. It breathes
## 5 -> 2.5 -> 5 m in 4 s; heals the enemies inside 1.5 %/s at its peak, 8 %/s squeezed, 6 a
## second at most, never a singer; the hero inside is hurt only by «форте» (the band inside the
## edge at the peak) and «пиано» (the small circle squeezed), each warned 0.6 s, once a breath;
## its own never; a singer dead - its peak 5 -> 4 -> 3, the last - the dome torn; the three walk
## in a knot and stand 4.5 m off the hero.

const SINGER := preload("res://enemies/bell_singer.tscn")
const CREEP := preload("res://enemies/creep.tscn")
const SOURCE := &"test_bell105"
## The rule's numbers (84.1, 103б-в; the lead's 99).
const HP_T4 := 99.0
const FORTE_T4 := 30.0
const PIANO_T4 := 37.5
const R_MAX := 5.0
const R_MIN := 2.5
const BREATH := 4.0
const HEAL_PEAK := 0.015
const HEAL_SQUEEZED := 0.08
const HEAL_CAP := 6.0
const WARN := 0.6
const STAND := 4.5
const FORTE := 20.0
const PIANO := 25.0

var _world: Node3D


## Stand-in for the hero: a body with Health and a Hurtbox, never dies.
class HeroStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
		add_to_group(&"player")
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.health = health
		hurtbox.collision_layer = Layers.PLAYER_HURTBOX
		hurtbox.collision_mask = 0
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		hurtbox.add_child(collider)
		add_child(hurtbox)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	BellTrio.clear()
	super.cleanup()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin() -> void:
	BellTrio.clear()
	_world = Node3D.new()
	add_node(_world)


func _hero(at: Vector3) -> HeroStub:
	var hero := HeroStub.new()
	hero.position = at
	_world.add_child(hero)
	return hero


## Three singers back to back round `centre`, facing `hero` (null: nobody); `still` - they never step.
func _trio(centre: Vector3, hero: Node3D = null, still: bool = true) -> Array[BellSinger]:
	if still:
		_knob(&"bell/speed", 0.0)
	var out: Array[BellSinger] = []
	for i in BellTrio.SIZE:
		var angle := TAU * float(i) / float(BellTrio.SIZE)
		var singer := SINGER.instantiate() as BellSinger
		singer.setup(hero, null)
		singer.position = centre + Vector3(cos(angle), 0.0, sin(angle)) * BellTrio.RING_M
		_world.add_child(singer)
		out.append(singer)
	return out


func _creep(at: Vector3) -> Enemy:
	var creep := CREEP.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = at
	_world.add_child(creep)
	return creep


func _wound(enemy: Enemy, share: float) -> void:
	enemy.health.apply_hit(HitInfo.make(enemy.health.max_hp * share, HitInfo.KIND_MELEE))


## The health a second `enemy` gains from the breath's `from` to its `to` (s).
func _rate(trio: BellTrio, enemy: Enemy, from: float, to: float) -> float:
	check(await _until_time(trio, from), "control: the breath at %.2f s" % from)
	var hp := enemy.health.hp
	var start := trio.time
	check(await _until_time(trio, to), "control: the breath at %.2f s" % to)
	var spent := trio.time - start
	if spent <= 0.0:
		spent += trio.knob(&"bell/breath")
	return (enemy.health.hp - hp) / maxf(spent, 0.001)


## Physics frames till the trio's breath reaches `at` (s, 0 its peak) from below.
func _until_time(trio: BellTrio, at: float, most: int = 600) -> bool:
	var was := trio.time
	for i in most:
		await physics_frames(1)
		var now := trio.time
		if (was < at and now >= at) or (now < was and at < now):
			return true
		was = now
	return false


func test_its_numbers_and_tier_four() -> bool:
	_begin()
	var singers := _trio(Vector3.ZERO)
	await physics_frames(2)
	var singer := singers[0]
	check_eq(singer.role, &"bell_singer", "its role")
	check_near(singer.health.max_hp, 55.0, "bell/hp 55 before the tier: 99 / t4/enemy_hp 1.8")
	for key: StringName in [&"bell/hp", &"bell/forte_damage", &"bell/piano_damage", &"bell/heal_cap", &"bell/breath"]:
		check(Tuning.has_key(key), "`%s` registered" % key)
	check(not singer.has_aura(), "not the healer's aura (no rage)")
	singer.make_elite()
	check(not singer.is_elite, "never an elite")
	# Tier 4's ladder on its keys: health ×1.8, blows ×1.5, the heal's cap its own.
	check_near(Tiers.scale_of(&"bell/hp", 4) * Tuning.default_of(&"bell/hp"), HP_T4, "99 on tier 4 (the lead)")
	check_near(Tiers.scale_of(&"bell/forte_damage", 4) * Tuning.default_of(&"bell/forte_damage"), FORTE_T4, "«форте» 30 on tier 4")
	check_near(Tiers.scale_of(&"bell/piano_damage", 4) * Tuning.default_of(&"bell/piano_damage"), PIANO_T4, "«пиано» 38 on tier 4")
	check(not String(&"bell/heal_cap").ends_with("/hp") and not String(&"bell/heal_cap").contains("damage"), "the cap not scaled by a tier")
	# A hit never stops her song; a push hardly moves her.
	singer.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
	await physics_frames(1)
	check(not singer.is_stunned(), "a hit does not stun her")
	check(singer._knockback_scale() <= 0.3, "pushed as little as the brute")
	return true


## 84.1: 5 m -> 2.5 m -> 5 m in 4 s, a cosine.
func test_the_dome_breathes_five_to_two_and_a_half_in_four_seconds() -> bool:
	_begin()
	var singers := _trio(Vector3.ZERO)
	await physics_frames(2)
	var trio := singers[0].trio
	check(singers[1].trio == trio and singers[2].trio == trio, "the three are one")
	check(await _until_time(trio, BREATH * 0.5), "control: squeezed")
	check_near(trio.radius(), R_MIN, "squeezed: 2.5 m", 0.03)
	var least := INF
	var most := 0.0
	var seen_peak := -1.0
	for i in roundi(BREATH * 60.0):
		await physics_frames(1)
		least = minf(least, trio.radius())
		if trio.radius() > most:
			most = trio.radius()
		if seen_peak < 0.0 and trio.time < 0.1:
			seen_peak = trio.radius()
	check_near(most, R_MAX, "its peak 5 m", 0.03)
	check_near(least, R_MIN, "its least 2.5 m", 0.03)
	check_near(seen_peak, R_MAX, "the peak 2 s after the squeeze", 0.05)
	# Its look follows it: the healer's thin red contour at its radius.
	var dome := _world.get_node_or_null(^"BellDome")
	check(dome != null, "its dome on the floor")
	if dome != null:
		var ring := dome.get_node(NodePath(AuraLook.RING_NAME)) as MeshInstance3D
		check_near(AuraLook.radius_of(ring), trio.radius(), "the contour at the dome's radius", 0.001)
	return true


## 103б §2: 1.5 %/s at its peak, 8 %/s squeezed (by the dome's radius), 6 a second at most.
func test_it_heals_the_more_the_smaller_up_to_six_a_second() -> bool:
	_begin()
	var singers := _trio(Vector3.ZERO)
	var creep := _creep(Vector3(1.9, 0.0, 0.0))
	await physics_frames(2)
	var trio := singers[0].trio
	_wound(creep, 0.6)
	var squeezed: float = (await _rate(trio, creep, BREATH * 0.5 - 0.1, BREATH * 0.5 + 0.1)) / creep.health.max_hp
	check_near(squeezed, HEAL_SQUEEZED, "squeezed: 8 %%/s (%.4f)" % squeezed, 0.006)
	check(trio.covered.has(creep), "it covers the one inside")
	var peak: float = (await _rate(trio, creep, BREATH - 0.1, 0.1)) / creep.health.max_hp
	check_near(peak, HEAL_PEAK, "at its peak: 1.5 %%/s (%.4f)" % peak, 0.003)
	# A big one: 8 % of 1000 would be 80 a second - 6 at most.
	_knob(&"creep/hp", 1000.0)
	var big := _creep(Vector3(-1.9, 0.0, 0.0))
	await physics_frames(2)
	_wound(big, 0.5)
	var given: float = await _rate(trio, big, BREATH * 0.5 - 0.5, BREATH * 0.5 + 0.5)
	check_near(given, HEAL_CAP, "a big one: 6 a second at most (%.2f)" % given, 0.2)
	# Outside - none.
	var far := _creep(Vector3(R_MAX + 1.5, 0.0, 0.0))
	await physics_frames(2)
	_wound(far, 0.5)
	var far_before := far.health.hp
	await seconds(BREATH)
	check_near(far.health.hp, far_before, "outside the dome: none", 0.001)
	return true


## 103б §2: the dome never heals the singers, themselves or one another.
func test_it_never_heals_the_singers() -> bool:
	_begin()
	var singers := _trio(Vector3.ZERO)
	await physics_frames(2)
	for singer in singers:
		_wound(singer, 0.5)
	var before: Array[float] = []
	for singer in singers:
		before.append(singer.health.hp)
	await seconds(BREATH + 0.2)
	for i in singers.size():
		check_near(singers[i].health.hp, before[i], "singer %d: not healed" % i, 0.001)
	check(singers[0].trio.fortes >= 1 and singers[0].trio.pianos >= 1, "control: a whole breath sung")
	return true


## The hero's damage over one breath (from a breath's quarter): stood at `distance` off the middle.
func _taken_at(distance: float) -> Dictionary:
	_begin()
	var hero := _hero(Vector3(distance, 0.0, 0.0))
	var singers := _trio(Vector3.ZERO, hero)
	var trio: BellTrio = null
	var hits: Array[float] = []
	# The lambda's locals are copies: its state in an array (the warning's run so far, at a hit).
	var warned := [0.0, 0.0]
	hero.health.damaged.connect(func(hit: HitInfo) -> void:
		hits.append(hit.amount)
		warned[1] = warned[0])
	var dome: Node = null
	for i in roundi((BREATH + 0.2) * 60.0):
		await physics_frames(1)
		trio = singers[0].trio
		dome = _world.get_node_or_null(^"BellDome")
		var telegraph := dome.get_node_or_null(^"Telegraph") as Telegraph if dome != null else null
		warned[0] = warned[0] + 1.0 / 60.0 if telegraph != null and telegraph.visible else 0.0
	return {"hits": hits, "warned": warned[1], "trio": trio}


## 103в: inside, between the band and the small circle, nothing hurts him.
func test_the_hero_inside_is_not_hurt_between_its_blows() -> bool:
	var taken: Dictionary = await _taken_at(3.4)
	check_eq((taken["hits"] as Array).size(), 0, "3.4 m off: no blow in a breath")
	var trio: BellTrio = taken["trio"]
	check(trio.fortes == 1 and trio.pianos == 1, "control: both blows came")
	return true


## 84.1: «форте» - the band inside the edge at the peak, once a breath, 20 (×1.5: 30), warned 0.6 s.
func test_forte_hits_him_on_the_band_at_the_peak() -> bool:
	var taken: Dictionary = await _taken_at(STAND)
	var hits: Array = taken["hits"]
	check_eq(hits.size(), 1, "4.5 m off (where they stand): one blow a breath")
	if hits.size() == 1:
		check_near(float(hits[0]), FORTE, "«форте» 20 before the tier")
	check(float(taken["warned"]) >= WARN - 0.05, "its place red first: %.2f s" % float(taken["warned"]))
	return true


## 84.1: «пиано» - the small circle at their feet squeezed, once a breath, 25 (×1.5: 38), warned 0.6 s.
func test_piano_hits_him_at_their_feet_squeezed() -> bool:
	var taken: Dictionary = await _taken_at(1.7)
	var hits: Array = taken["hits"]
	check_eq(hits.size(), 1, "1.7 m off: one blow a breath (no «форте» there)")
	if hits.size() == 1:
		check_near(float(hits[0]), PIANO, "«пиано» 25 before the tier")
	check(float(taken["warned"]) >= WARN - 0.05, "its place red first: %.2f s" % float(taken["warned"]))
	return true


## 103в: «своих он бить не должен» - an enemy on the band at the peak is healed, never hit.
func test_its_own_are_never_hit() -> bool:
	_begin()
	var singers := _trio(Vector3.ZERO)
	var creep := _creep(Vector3(STAND, 0.0, 0.0))
	var near := _creep(Vector3(0.0, 0.0, 1.9))
	var hit := [0]
	for enemy: Enemy in [creep, near]:
		enemy.health.damaged.connect(func(_h: HitInfo) -> void: hit[0] += 1)
	await seconds(BREATH + 0.3)
	check(singers[0].trio.fortes >= 1 and singers[0].trio.pianos >= 1, "control: both blows came")
	check_eq(hit[0], 0, "no blow on its own, on the band nor at its feet")
	return true


## 84.1: a singer dead - its peak 5 -> 4 -> 3 m; the last - the dome torn.
func test_a_dead_singer_narrows_its_peak() -> bool:
	_begin()
	var singers := _trio(Vector3.ZERO)
	await physics_frames(2)
	var trio := singers[0].trio
	check_near(trio.peak_radius(), R_MAX, "three: 5 m")
	singers[0].health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	check_near(trio.peak_radius(), 4.0, "two: 4 m")
	singers[1].health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	check_near(trio.peak_radius(), 3.0, "one: 3 m")
	check_near(trio.knob(&"bell/r_min"), R_MIN, "its least the same 2.5 m")
	check(trio.radius() <= 3.0 + 0.001, "the dome no bigger than 3 m now")
	check(_world.get_node_or_null(^"BellDome") != null, "control: the dome still sings")
	singers[2].health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	var dome := _world.get_node_or_null(^"BellDome")
	check(dome == null or dome.is_queued_for_deletion(), "the last one dead: the dome gone")
	check(_world.get_node_or_null(NodePath(AuraLook.BURST_NAME)) != null, "torn: the healer's burst")
	return true


## 84.1: the three walk slowly in a knot to the hero and stand 4.5 m off him.
func test_the_three_walk_in_a_knot_and_stand_off_him() -> bool:
	_begin()
	var hero := _hero(Vector3(0.0, 0.0, -14.0))
	var singers := _trio(Vector3.ZERO, hero, false)
	var fastest := 0.0
	for i in 8 * 60:
		await physics_frames(1)
		for singer in singers:
			fastest = maxf(fastest, singer.move_velocity.length())
	var trio := singers[0].trio
	var off := Enemy.flat_distance(trio.centre, hero.global_position)
	check(off >= STAND - 0.3 and off <= STAND + BellTrio.STAND_SLACK + 0.3, "they stand 4.5 m off him: %.2f" % off)
	for singer in singers:
		check(Enemy.flat_distance(singer.global_position, trio.centre) < 1.3, "in a knot: %.2f m from its middle" % Enemy.flat_distance(singer.global_position, trio.centre))
	check(fastest <= 2.5 + 0.05, "slowly: 2.5 m/s at most (%.2f)" % fastest)
	# He comes closer - they stay where they are (they do not run).
	var was := trio.centre
	hero.global_position = Vector3(0.0, 0.0, trio.centre.z - 2.0)
	await seconds(1.0)
	check(Enemy.flat_distance(trio.centre, was) < 0.3, "he came in: they stay")
	return true


## In the palace: she comes as herself (PalaceForce.LIVE, her scene by default), and tier 4's
## ladder makes her 99 (the lead), «форте» 30, «пиано» 37.5; the heal's cap its own 6.
func test_she_comes_in_the_palace_on_tier_four_numbers() -> bool:
	_begin()
	check_eq(BellSinger.ROLE, PalaceForce.BELL, "one role name")
	check(PalaceForce.LIVE.has(PalaceForce.BELL), "she comes as herself, not as the corps")
	check(Tiers.ROLE_SCRIPTS.has("res://enemies/bell_singer.gd"), "a tier's numbers reach her")
	check(RunDirector.DEFAULT_SCENE_PATHS.has(PalaceForce.BELL), "her scene by default")
	Tiers.apply_numbers(4)
	var singers := _trio(Vector3.ZERO)
	await physics_frames(1)
	var singer := singers[0]
	check_near(singer.health.max_hp, HP_T4, "99 on tier 4 (the lead)", 0.01)
	check_near(singer.tune(&"bell/forte_damage"), FORTE_T4, "«форте» 30 on tier 4", 0.01)
	check_near(singer.tune(&"bell/piano_damage"), PIANO_T4, "«пиано» 37.5 on tier 4", 0.01)
	check_near(singer.tune(&"bell/heal_cap"), HEAL_CAP, "the heal's cap not scaled", 0.001)
	return true
