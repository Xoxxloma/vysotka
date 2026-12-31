## Rules §8яф.22: «Взыскание» - every fourth shot of the drum does twice the damage to all it strikes, over the shot's own
## limit, the fire and the wound it leaves with it. A misfire is no shot; «Дублёр»'s repeat is a part of the shot it
## repeats. Its slot fills with the shots and is full when the next one is the stronger. The real drum, F pressed.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const TROPHY_SLOTS := preload("res://ui/trophy_slots.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const SOURCE := &"test_trophy_penalty"
const WAVE := &"wave"
const ARSON := &"arson"
const TOUGH := 100000.0
## Two in the wave's reach on two sides, and where the canister lands.
const NEAR_HIM := Vector3(0.0, 0.0, -2.0)
const BESIDE := Vector3(2.0, 0.0, 0.0)
const POOL := Vector3(0.0, 0.0, -5.0)
## A shot landed; its pool and what burns on after it over.
const LANDED := 0.4
const BURNT_OUT := 8.5
## A chamber -> the passive its shot wounds with.
const WOUNDING: Dictionary[StringName, StringName] = {&"lunge": &"lunge_bleed", &"harpoon": &"harpoon_barbs"}

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Tuning.remove_modifiers(SOURCE)
	for number in tree.get_nodes_in_group(Crit.NUMBER_GROUP):
		number.queue_free()
	super()


## `chamber` with `passives`, «Взыскание» in its slot, no crit but the test's own.
func _stage(chamber: StringName, passives: Array[StringName] = []) -> void:
	_rig = Rig.new(self, chamber, passives)
	_knob(&"shot_crit/chance", 0.0)
	check(_rig.rig.drum.take_trophy(Trophies.PENALTY) >= 0, "control: in its slot")
	await physics_frames(2)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## F with the drum ready, `foes` in their places as it goes and as it comes again; the next one may go.
func _fire(foes: Dictionary[Dummy, Vector3]) -> void:
	_place(foes)
	await physics_frames(2)
	_rig.rig.drum.cut_cooldown(_rig.rig.drum.cooldown_left())
	check(_rig.rig.drum.fire(), "control: F")
	await seconds(LANDED)
	_place(foes)
	await seconds(Knob.default_of(&"drum/shot_gap") - LANDED + 0.1)


static func _place(foes: Dictionary[Dummy, Vector3]) -> void:
	for foe in foes:
		foe.global_position = foes[foe]


## `times` shots told as fired that strike nobody.
func _told(times: int, outcome: StringName = Drum.OUT_MODULE) -> void:
	for shot in times:
		var result := ShotResult.new()
		result.outcome = outcome
		result.module = ARSON
		Events.drum_fired.emit(result)


## What `foe` took of `tag`, each blow by the first one's size.
func _parts(foe: Actor, tag: StringName) -> Array[float]:
	var out: Array[float] = []
	var blows := _rig.blows(foe, tag)
	for blow in blows:
		out.append(snappedf(blow / blows[0], 0.01))
	return out


func _slot() -> Dictionary:
	return _rig.rig.drum.trophy_slot(ModuleDb.trophy_slot(Trophies.PENALTY))


func _counted() -> int:
	var count: int = _slot()["count"]
	return count


func test_every_fourth_shot_is_twice_as_hard_on_all() -> bool:
	await _stage(WAVE)
	var foes: Dictionary[Dummy, Vector3] = {_rig.dummy(NEAR_HIM, TOUGH): NEAR_HIM, _rig.dummy(BESIDE, TOUGH): BESIDE}
	for shot in 9:
		await _fire(foes)
	for foe in foes:
		check_eq(_parts(foe, WAVE), [1.0, 1.0, 1.0, 2.0, 1.0, 1.0, 1.0, 2.0, 1.0] as Array[float], "the fourth and the eighth")
	return true


func test_a_misfire_and_the_fists_do_not_count() -> bool:
	await _stage(WAVE)
	var foe := _rig.dummy(NEAR_HIM, TOUGH)
	_told(3, Drum.OUT_MISFIRE)
	foe.hurtbox.take_hit(PlayerDamage.hit(20.0, HitInfo.KIND_MELEE, _rig.hero, Rig.AHEAD, 0.0))
	for shot in 4:
		await _fire({foe: NEAR_HIM})
	check_eq(_parts(foe, WAVE), [1.0, 1.0, 1.0, 2.0] as Array[float], "four shots of the drum, whatever misfired")
	return true


## §8яяд.3: every fourth shot comes again at half: the same one is the stronger, and its repeat with it.
func test_the_doubler_s_repeat_is_a_part_of_its_shot() -> bool:
	await _stage(WAVE)
	_rig.run.upgrades = {ShooterEffects.DOUBLER: 1}
	var foe := _rig.dummy(NEAR_HIM, TOUGH)
	for shot in 8:
		await _fire({foe: NEAR_HIM})
	check_eq(_parts(foe, WAVE), [1.0, 1.0, 1.0, 2.0, 1.0, 1.0, 1.0, 1.0, 2.0, 1.0] as Array[float], "half of the twice as hard, and no shot of the count")
	return true


func test_it_lies_over_the_shot_s_limit_and_its_crit_over_it() -> bool:
	await _stage(WAVE)
	var foe := _rig.dummy(NEAR_HIM, TOUGH)
	await _fire({foe: NEAR_HIM})
	for shot in 3:
		_rig.rig.effects.next_scale = 100.0
		await _fire({foe: NEAR_HIM})
	var most := Knob.default_of(&"module/damage_max")
	check_eq(_parts(foe, WAVE), [1.0, most, most, most * 2.0] as Array[float], "the limit, and twice the limit")
	_told(3)
	_rig.hits.clear()
	Tuning.remove_modifiers(SOURCE)
	_knob(&"shot_crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)
	await _fire({foe: NEAR_HIM})
	var hit: HitInfo = _rig.hits[0][1]
	check_near(hit.shot_crit, ShotCrit.tuned(&"shot_crit/mult"), "control: a crit")
	check_near(hit.amount, Knob.default_of(&"module/wave/damage") * 2.0 * hit.shot_crit, "twice, and its crit", 0.01)
	return true


func test_the_fire_it_leaves_is_twice_as_hot() -> bool:
	await _stage(ARSON)
	var foe := _rig.dummy(POOL, TOUGH)
	await _fire({foe: POOL})
	await seconds(BURNT_OUT)
	var plain := _rig.blows(foe, ARSON)
	check(plain.size() > 3, "control: it burns: %s" % [plain])
	_told(2)
	_rig.hits.clear()
	await _fire({foe: POOL})
	# A shot after it is laid takes nothing from what burns.
	_told(1)
	await seconds(BURNT_OUT)
	var hot := _rig.blows(foe, ARSON)
	check_near(_sum(hot), _sum(plain) * 2.0, "the canister, the pool, what burns on", Knob.default_of(&"module/arson/tick_damage") * 2.0)
	check_near(_least(hot), _least(plain) * 2.0, "each tick", 0.01)
	return true


func test_the_wound_the_flight_leaves_is_twice_as_deep() -> bool:
	return await _wounds_twice(&"lunge")


func test_the_wound_the_hook_leaves_is_twice_as_deep() -> bool:
	return await _wounds_twice(&"harpoon")


## The first bite of the fourth shot's wound against the first shot's.
func _wounds_twice(chamber: StringName) -> bool:
	var passive := WOUNDING[chamber]
	var at := Vector3(0.0, 0.0, -4.0)
	await _stage(chamber, [passive])
	var bites: Array[float] = []
	for before: int in [0, 2]:
		_told(before)
		_rig.hero.teleport(Vector3.ZERO)
		var foe := _rig.dummy(at, TOUGH)
		await _fire({foe: at})
		await seconds(1.0)
		var wounds := WOUNDS.on(foe)
		check(wounds != null and wounds.left(passive) > 0.0, "control: `%s` bleeds" % passive)
		bites.append(_rig.blows(foe, passive)[0])
		foe.free()
	check_near(bites[1], bites[0] * 2.0, "the fourth's bite", 0.01)
	return true


func test_its_slot_fills_with_the_shots() -> bool:
	await _stage(WAVE)
	for shot in 9:
		var held := shot % 4
		check_eq(_counted(), held, "shot %d: so many counted" % shot)
		check_near(TROPHY_SLOTS.fill_of(_slot()), held / 3.0, "and its slot as full: whole before the fourth", 0.01)
		_told(1)
	Events.door_taken.emit(&"stairs")
	check_eq(_counted(), 1, "it goes with him to the next room")
	_rig.rig.drum.setup(RandomNumberGenerator.new())
	check(_rig.rig.drum.take_trophy(Trophies.PENALTY) >= 0, "control: a new run, it is taken again")
	check_eq(_counted(), 0, "a new run counts anew")
	return true


static func _sum(amounts: Array[float]) -> float:
	return amounts.reduce(func(all: float, one: float) -> float: return all + one, 0.0)


static func _least(amounts: Array[float]) -> float:
	return amounts.reduce(func(least: float, one: float) -> float: return minf(least, one), INF)
