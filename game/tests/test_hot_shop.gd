## Rules §8яф.18, «Горячий цех» on the game's defaults: every fifth enemy the hero kills, whatever he killed him with,
## throws a billet at the nearest one; its blow is the psychosis of that moment, no scale of his blows on it. A phantom
## is no enemy, the billet's own kills are not counted, a count with nothing to throw is kept. Its slot fills with the
## kills and is full when the next one throws. On a boss alone: test_trophies_on_trio.gd.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const TROPHY_SLOTS := preload("res://ui/trophy_slots.gd")
const HOT_SHOP := &"hot_shop"
const PSYCHOSIS := 50.0
## Where the killed ones stand, and one of 8 m round it.
const FELL := Vector3(10.0, 0.0, 0.0)
const NEAR := Vector3(10.0, 0.0, -5.0)
## The billet's flight and a margin.
const LANDED := 0.7

var _rig: Rig
var _worked: int = 0


func cleanup() -> void:
	_rig.close()
	_rig = null
	Upgrades.clear()
	Events.trophy_worked.disconnect(_on_worked)
	for node in tree.get_nodes_in_group(HotBillet.GROUP):
		node.queue_free()
	super()


func _on_worked(id: StringName, what: StringName, _amount: float) -> void:
	if id == HOT_SHOP and what == Trophies.PROC:
		_worked += 1


func _stage(psychosis: float) -> void:
	_rig = Rig.new(self, &"wave", [])
	_worked = 0
	Events.trophy_worked.connect(_on_worked)
	check(_rig.rig.drum.take_trophy(HOT_SHOP) >= 0, "control: in its slot")
	_feel(psychosis)


func _feel(psychosis: float) -> void:
	check_near(_rig.rig.drum.set_psychosis_total(psychosis), psychosis, "control: the psychosis")


static func _every() -> int:
	return roundi(Knob.default_of(&"trophy/hot_shop/every"))


## The kills that make the next one throw.
static func _full() -> int:
	return _every() - 1


## One standing still at `at`; `phantom` - a phantom.
func _foe(at: Vector3, hp: float = 5000.0, phantom: bool = false) -> Enemy:
	var enemy := (Phantom.scene(false) if phantom else CREEP_SCENE).instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	enemy.set_physics_process(false)
	return enemy


## `enemy` dead by `hit`; the hero's punch when none is given.
func _kill(enemy: Enemy, hit: HitInfo = null) -> void:
	enemy.hurtbox.take_hit(hit if hit != null else _blow(HitInfo.KIND_MELEE))
	check(enemy.health.is_dead(), "control: dead")


func _blow(kind: StringName, tag: StringName = &"") -> HitInfo:
	return PlayerDamage.hit(100000.0, kind, _rig.hero, Vector3.RIGHT, 0.0, tag)


func _kill_new(times: int) -> void:
	for index in times:
		var one := _foe(FELL, 20.0)
		await physics_frames(2)
		_kill(one)


func _slot() -> Dictionary:
	return _rig.rig.drum.trophy_slot(ModuleDb.trophy_slot(HOT_SHOP))


## The kills the trophy's slot shows, and of how many.
func _count() -> Array:
	var slot := _slot()
	return [slot["count"], slot["count_most"]]


func _billets() -> Array[HotBillet]:
	var out: Array[HotBillet] = []
	for node in tree.get_nodes_in_group(HotBillet.GROUP):
		if not node.is_queued_for_deletion():
			out.append(node as HotBillet)
	return out


func test_the_fifth_kill_throws_whatever_he_kills_with() -> bool:
	_stage(PSYCHOSIS)
	var target := _foe(NEAR)
	var farther := _foe(FELL + Vector3(0.0, 0.0, 7.0))
	var wound := _blow(HitInfo.KIND_DRUM, &"lunge_bleed")
	wound.wound_of = &"lunge"
	var ways: Array[HitInfo] = [_blow(HitInfo.KIND_MELEE), _blow(HitInfo.KIND_DRUM, &"wave"), wound,
		_blow(HitInfo.KIND_MELEE, Enemy.WALL_TAG), _blow(HitInfo.KIND_DRUM, &"rubber_stamp")]
	check_eq(ways.size(), _every(), "control: every fifth, a way each")
	for index in ways.size():
		check_eq(_count(), [index, _full()], "the slot shows the kills so far")
		check_near(TROPHY_SLOTS.fill_of(_slot()), index / float(_full()), "and is as full: whole before the fifth", 0.01)
		check(_billets().is_empty(), "%d kills: none yet" % index)
		var one := _foe(FELL, 20.0)
		await physics_frames(2)
		_kill(one, ways[index])
	check_eq(_billets().size(), 1, "the fifth: one billet")
	check_eq(_count(), [0, _full()], "and the count from the start")
	check(_billets()[0].at.is_equal_approx(NEAR), "at the nearest one: %s" % _billets()[0].at)
	await seconds(LANDED)
	check_eq(_rig.blows(target, HOT_SHOP), [PSYCHOSIS] as Array[float], "its blow is the psychosis")
	check(_rig.blows(farther, HOT_SHOP).is_empty(), "one farther off: nothing")
	check_eq(_worked, 1, "the record's word of it")
	return true


func test_all_beside_the_target_take_it_and_are_thrown_back() -> bool:
	_stage(PSYCHOSIS)
	var target := _foe(NEAR)
	var beside := _foe(NEAR + Vector3(1.2, 0.0, 0.0))
	await _kill_new(_full())
	_rig.hero.global_position = NEAR + Vector3(-1.0, 0.0, 0.0)
	var hp := _rig.hero.health.hp
	await _kill_new(1)
	await seconds(LANDED)
	for one: Enemy in [target, beside]:
		check_eq(_rig.blows(one, HOT_SHOP), [PSYCHOSIS] as Array[float], "each of them, once")
	check(beside.knockback_velocity().x > 3.0, "away from where it fell: %s" % beside.knockback_velocity())
	check_near(_rig.hero.health.hp, hp, "never the hero beside them")
	return true


func test_no_scale_of_his_blows_on_it() -> bool:
	_stage(PSYCHOSIS)
	Upgrades.apply({&"karepin": 3})
	Tuning.add_modifier(Upgrades.SOURCE, PlayerDamage.SCALE_KEY, Tuning.Op.MUL, 2.0)
	check(Trophies.fist_scale() > 1.0 and PlayerDamage.scale() > 1.0, "control: his blows are stronger")
	var target := _foe(NEAR)
	await _kill_new(_every())
	await seconds(LANDED)
	check_eq(_rig.blows(target, HOT_SHOP), [PSYCHOSIS] as Array[float], "the psychosis as it is")
	return true


func test_with_no_psychosis_nothing_flies_and_the_count_is_kept() -> bool:
	_stage(0.0)
	var target := _foe(NEAR)
	await _kill_new(_every() + 2)
	check(_billets().is_empty(), "no psychosis: no billet")
	check_eq(_count(), [_full(), _full()], "the count full")
	_feel(1.0)
	await _kill_new(1)
	check_eq(_billets().size(), 1, "no threshold: the next kill throws")
	check_eq(_count(), [0, _full()], "the count spent")
	await seconds(LANDED)
	check_eq(_rig.blows(target, HOT_SHOP), [1.0] as Array[float], "a blow of the psychosis there is")
	return true


func test_with_nobody_in_reach_the_count_is_kept() -> bool:
	_stage(PSYCHOSIS)
	_foe(FELL + Vector3(Knob.default_of(&"trophy/hot_shop/reach") + 1.0, 0.0, 0.0))
	await _kill_new(_every())
	check(_billets().is_empty(), "nobody near: no billet")
	_foe(NEAR)
	await _kill_new(1)
	check_eq(_billets().size(), 1, "the next kill with one near throws")
	return true


func test_the_billet_s_own_kills_are_not_counted() -> bool:
	_stage(PSYCHOSIS)
	var crowd: Array[Enemy] = []
	for index in _every():
		crowd.append(_foe(NEAR + Vector3.RIGHT.rotated(Vector3.UP, TAU * index / _every()), 20.0))
	_foe(NEAR + Vector3(0.0, 0.0, -4.0))
	await _kill_new(_every())
	await seconds(LANDED)
	check(crowd.all(func(one: Variant) -> bool: return not is_instance_valid(one) or (one as Enemy).health.is_dead()), "control: the billet killed five")
	check_eq(_worked, 1, "no billet of its kills")
	check_eq(_count(), [0, _full()], "nor a count")
	return true


func test_a_phantom_is_no_enemy() -> bool:
	_stage(PSYCHOSIS)
	_foe(FELL + Vector3(0.0, 0.0, -3.0), 5000.0, true)
	for index in _every():
		var one := _foe(FELL, 20.0, true)
		await physics_frames(2)
		_kill(one)
	check_eq(_count(), [0, _full()], "phantoms killed are not counted")
	await _kill_new(_every())
	check(_billets().is_empty(), "nor is one a target")
	return true


func test_another_s_kills_and_an_empty_slot() -> bool:
	_stage(PSYCHOSIS)
	var other := _foe(NEAR)
	var one := _foe(FELL, 20.0)
	await physics_frames(2)
	_kill(one, HitInfo.make(1000.0, HitInfo.KIND_AREA, other, Vector3.RIGHT, 0.0, &"barrel"))
	check_eq(_count(), [0, _full()], "not the hero's kill")
	await _kill_new(_full())
	Events.door_taken.emit(&"stairs")
	check_eq(_count(), [_full(), _full()], "the count goes through a door with him")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_rig.rig.drum.setup(rng)
	_feel(PSYCHOSIS)
	await _kill_new(_every())
	check(_billets().is_empty(), "a new run, no trophy: nothing flies")
	check(_rig.rig.drum.take_trophy(HOT_SHOP) >= 0, "control: taken again")
	check_eq(_count(), [0, _full()], "nothing kept of the last run")
	return true


## The card of the choice says the blow a billet has at this moment; at no psychosis it has none.
func test_its_card_says_the_blow_now() -> bool:
	_rig = Rig.new(self, &"wave", [])
	Events.trophy_worked.connect(_on_worked)
	for psychosis: float in [0.0, 37.0]:
		_feel(psychosis)
		var card: Dictionary = REWARD_CARDS.augments(_rig.run, _rig.rig.drum.drum, [HOT_SHOP] as Array[StringName], &"", false).cards[0]
		check_eq(card.get("now_then", ""), "Заготовка сейчас: 37 урона" if psychosis > 0.0 else "", "at %d" % roundi(psychosis))
	return true
