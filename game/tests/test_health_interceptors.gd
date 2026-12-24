## Health's interceptors (docs/engineering.md §14 П2): the rules from outside on a hit and on a
## death - the inspector's mark, the Night shift's law, an easter's «no death here» - each added and taken off by its
## own system; two at once both work, in whatever order they came and went; one off never takes the other or the
## owner's say with it.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_health_interceptors"

var _asked: Dictionary[StringName, int] = {}
## The health _double_once takes itself off.
var _once_on: Health


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _health(max_hp: float) -> Health:
	var health := Health.new()
	health.max_hp = max_hp
	add_node(health)
	return health


func _double(hit: HitInfo) -> bool:
	_asked[&"double"] = _asked.get(&"double", 0) + 1
	hit.amount *= 2.0
	return true


func _triple(hit: HitInfo) -> bool:
	_asked[&"triple"] = _asked.get(&"triple", 0) + 1
	hit.amount *= 3.0
	return true


func _refuse(_hit: HitInfo) -> bool:
	return false


func _double_once(hit: HitInfo) -> bool:
	hit.amount *= 2.0
	_once_on.remove_hit_interceptor(_double_once)
	return true


## A law of a room: lethal, past the owner's say (the Night shift's kind).
func _lethal_of(health: Health) -> Callable:
	return func(hit: HitInfo) -> bool:
		hit.true_damage = true
		hit.amount = health.hp + health.armor + 1.0
		return true


## A scaling rule that keeps the contract: a true-damage hit left alone (the mark's kind).
func _scale_unless_true(hit: HitInfo) -> bool:
	if not hit.true_damage:
		hit.amount *= 1.25
	return true


func _owner_halves(hit: HitInfo) -> bool:
	_asked[&"owner"] = _asked.get(&"owner", 0) + 1
	hit.amount *= 0.5
	return true


## What a hit of `amount` took off a fresh health of 100 with `rules` added in that order (and the owner's halving).
func _taken(rules: Array[Callable], amount: float = 4.0) -> float:
	var health := _health(100.0)
	health.pre_hit = _owner_halves
	for rule in rules:
		health.add_hit_interceptor(rule)
	health.apply_hit(HitInfo.make(amount, HitInfo.KIND_MELEE))
	return 100.0 - health.hp


func test_two_at_once_both_work_in_either_order() -> bool:
	check_near(_taken([_double, _triple]), 12.0, "x2 x3 and the owner's half: 4 -> 12")
	check_near(_taken([_triple, _double]), 12.0, "the other order the same")
	check_near(_taken([_double, _double]), 4.0, "the same rule twice - once")
	return true


func test_one_off_the_other_stays_whatever_the_order() -> bool:
	var health := _health(1000.0)
	health.pre_hit = _owner_halves
	health.add_hit_interceptor(_double)
	health.add_hit_interceptor(_triple)
	# The first on goes off first: what came later stays (a swap and give-back would have put back the old slot).
	health.remove_hit_interceptor(_double)
	health.apply_hit(HitInfo.make(4.0, HitInfo.KIND_MELEE))
	check_near(1000.0 - health.hp, 6.0, "x3 still on, x2 gone, the owner's half kept")
	health.remove_hit_interceptor(_triple)
	var before := health.hp
	health.apply_hit(HitInfo.make(4.0, HitInfo.KIND_MELEE))
	check_near(before - health.hp, 2.0, "both off: the owner's say alone, nothing hangs on")
	# And the other way round: the last on goes off first.
	health.add_hit_interceptor(_double)
	health.add_hit_interceptor(_triple)
	health.remove_hit_interceptor(_triple)
	before = health.hp
	health.apply_hit(HitInfo.make(4.0, HitInfo.KIND_MELEE))
	check_near(before - health.hp, 4.0, "x2 still on after x3 went")
	health.remove_hit_interceptor(_double)
	before = health.hp
	health.apply_hit(HitInfo.make(4.0, HitInfo.KIND_MELEE))
	check_near(before - health.hp, 2.0, "both off again: as it was")
	return true


## A lethal law and a scaling mark at once: the same death whichever came first; the owner's say (the casing) not
## asked under a law that goes past it; a refusal (a restart) wins either way.
func test_a_lethal_law_and_a_mark_any_order() -> bool:
	for order: int in 2:
		var health := _health(10.0)
		health.set_max_armor(3.0)
		health.refill_armor()
		_asked.clear()
		health.pre_hit = _owner_halves
		var lethal := _lethal_of(health)
		if order == 0:
			health.add_hit_interceptor(lethal)
		health.add_hit_interceptor(_scale_unless_true)
		if order == 1:
			health.add_hit_interceptor(lethal)
		var hit := HitInfo.make(2.0, HitInfo.KIND_MELEE)
		health.apply_hit(hit)
		check(health.is_dead(), "order %d: dead" % order)
		check_near(hit.amount, 14.0, "order %d: the law's amount, the mark's scale never over it" % order)
		check_eq(_asked.get(&"owner", 0), 0, "order %d: the owner's say past" % order)
		var calm := _health(10.0)
		calm.add_hit_interceptor(_refuse if order == 0 else _double)
		calm.add_hit_interceptor(_double if order == 0 else _refuse)
		check(not calm.apply_hit(HitInfo.make(2.0, HitInfo.KIND_MELEE)), "order %d: a refusal absorbs it" % order)
		check_near(calm.hp, 10.0, "order %d: nothing taken" % order)
	return true


func test_not_asked_for_true_damage_nor_in_i_frames() -> bool:
	var health := _health(10.0)
	_asked.clear()
	health.add_hit_interceptor(_double)
	var hit := HitInfo.make(1.0, HitInfo.KIND_AREA)
	hit.true_damage = true
	health.apply_hit(hit)
	check_near(health.hp, 9.0, "true damage whole")
	health.invulnerable = true
	health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check_eq(_asked.get(&"double", 0), 0, "asked for neither")
	return true


## A rule taking itself off as it answers: the rest asked as ever.
func test_a_rule_off_in_its_own_answer() -> bool:
	var health := _health(100.0)
	_once_on = health
	health.add_hit_interceptor(_double_once)
	health.add_hit_interceptor(_triple)
	health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check_near(100.0 - health.hp, 6.0, "both asked the first time")
	health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check_near(100.0 - health.hp, 9.0, "then x3 alone")
	return true


## Deaths: an interceptor keeps him and the owner's say (the extra lives) is not asked; two at once - one off, the
## other still keeps him; both off - the owner's say again.
func test_death_interceptors() -> bool:
	var health := _health(10.0)
	var owner := [0]
	health.before_death = func(_hit: HitInfo) -> bool:
		owner[0] += 1
		return false
	var kept: Dictionary[StringName, int] = {&"a": 0, &"b": 0}
	var keep_a := func(_hit: HitInfo) -> bool:
		kept[&"a"] += 1
		health.hp = 5.0
		return true
	var keep_b := func(_hit: HitInfo) -> bool:
		kept[&"b"] += 1
		health.hp = 5.0
		return true
	health.add_death_interceptor(keep_a)
	health.add_death_interceptor(keep_b)
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE))
	check(not health.is_dead(), "kept by an interceptor")
	check_eq(owner[0], 0, "the owner's say not asked")
	health.remove_death_interceptor(keep_a)
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE))
	check(not health.is_dead() and kept[&"b"] >= 1, "the other still keeps him after the first went off")
	health.remove_death_interceptor(keep_b)
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE))
	check_eq(owner[0], 1, "both off: the owner's say asked")
	check(health.is_dead(), "and it let him die")
	return true


## A blow of 10 from `source` on `hero`; what it took.
func _blow(hero: Player, source: Node) -> float:
	var hp := hero.health.hp
	hero.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, source))
	return hp - hero.health.hp


## On the hero himself: the inspector's mark and another rule at once - the mark off first or last, the other works
## and nothing of the mark hangs on (never a blow harder to the run's end).
func test_the_mark_and_another_rule_on_the_hero() -> bool:
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 1000.0)
	var arena := Arena.new()
	var layout := RoomLayout.new()
	layout.id = &"interceptors_room"
	layout.size = Vector2(20.0, 20.0)
	arena.layout = layout
	add_node(arena)
	var hero := PLAYER_SCENE.instantiate() as Player
	add_node(hero)
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, arena.nav)
	creep.position = Vector3(0.0, 0.0, 3.0)
	add_node(creep)
	await physics_frames(2)
	check_near(_blow(hero, creep), 10.0, "control: 10")
	for mark_first: bool in [true, false]:
		if mark_first:
			Inspector.stamp(hero)
			hero.health.add_hit_interceptor(_double)
		else:
			hero.health.add_hit_interceptor(_double)
			Inspector.stamp(hero)
		await physics_frames(1)
		check_near(_blow(hero, creep), 25.0, "both: x2 and +25 %% (mark first: %s)" % mark_first)
		Inspector.mark_of(hero).take_off()
		await physics_frames(1)
		check_near(_blow(hero, creep), 20.0, "the mark off: x2 stays (mark first: %s)" % mark_first)
		hero.health.remove_hit_interceptor(_double)
		check_near(_blow(hero, creep), 10.0, "both off: as it was (mark first: %s)" % mark_first)
	return true
