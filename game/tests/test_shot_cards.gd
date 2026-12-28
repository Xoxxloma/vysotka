extends TestCase
## Rules §8яяд.3: what the shooter's cards and «Искра» count by - «Рикошет» a share of the chamber's own blow whatever it
## killed with, «Дублёр»'s repeat at one the shot never touched, «Дальнобой»'s slow by a shot's first touch, «Искра» once
## a shot's crit. The game's drum and numbers.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const Wounds := preload("res://drum/wounds.gd")
const WoundsLook := preload("res://drum/wounds_look.gd")
const SOURCE := &"test_shot_cards"
const POOL := Vector3(0.0, 0.0, -5.0)
## The canister's flight and a margin.
const LANDED := 0.7

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


## The drum holds `chamber` and `passives`; the hero holds `card` at its first level.
func _stage(chamber: StringName, card: StringName, passives: Array[StringName] = []) -> void:
	_rig = Rig.new(self, chamber, passives)
	_rig.run.upgrades = {card: 1}
	Upgrades.apply(_rig.run.upgrades)
	await physics_frames(2)


func _sure_crits() -> void:
	Tuning.add_modifier(SOURCE, &"shot_crit/chance", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"crit/chance_max", Tuning.Op.SET, 1.0)


## What «Рикошет» takes of `whole`, a blow of the chamber.
func _share(whole: float) -> float:
	return whole * ShooterEffects.tuned(&"ricochet/scale")


func test_the_ricochet_is_a_share_of_the_chamber_s_blow_not_of_what_killed() -> bool:
	await _stage(&"arson", ShooterEffects.RICOCHET)
	var next := _rig.dummy(POOL + Vector3(4.0, 0.0, 0.0))
	var aimed := _rig.dummy(POOL)
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	var whole := _rig.blows(aimed, &"arson")[0]
	aimed.health.restore_to(0.0, 1.0)
	await _rig.wait(1.0)
	check(not is_instance_valid(aimed) or aimed.health.is_dead(), "control: a tick of the pool killed him")
	var bounced := _rig.blows(next, ShooterEffects.RICOCHET_TAG)
	check_eq(bounced.size(), 1, "the fire's kill rings off once")
	if not bounced.is_empty():
		check_near(bounced[0], _share(whole), "a share of the canister's whole blow, not of the tick that killed", 0.01)
	return true


func test_the_ricochet_grows_with_the_chamber_s_level() -> bool:
	await _stage(&"wave", ShooterEffects.RICOCHET)
	_rig.rig.drum.drum.raise_level(&"wave", 3)
	Events.drum_changed.emit()
	var stands := _rig.dummy(Vector3(0.0, 0.0, 3.0))
	var dies := _rig.dummy(Vector3(0.0, 0.0, -3.5), 1.0)
	var next := _rig.dummy(Vector3(0.0, 0.0, -8.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	await _rig.wait(0.2)
	var whole := _rig.blows(stands, &"wave")[0]
	check(not is_instance_valid(dies) or dies.health.is_dead(), "control: the wave killed one")
	check_near(_rig.blows(next, ShooterEffects.RICOCHET_TAG)[0], _share(whole), "a share of the third level's blow", 0.01)
	return true


## A wound of the chamber's passive kills too; the fists' kill rings off nothing.
func test_a_wound_s_kill_rings_off_a_fist_s_does_not() -> bool:
	await _stage(&"wave", ShooterEffects.RICOCHET)
	var bled := _rig.dummy(Vector3(0.0, 0.0, -9.0), 1.0)
	var next := _rig.dummy(Vector3(2.0, 0.0, -9.0))
	await physics_frames(2)
	var shots: Array[Shot] = []
	_rig.rig.effects.shot_cast.connect(func(shot: Shot) -> void: shots.append(shot))
	_rig.fire(&"wave")
	Wounds.lay(bled, ModuleDb.own_passives(&"wave")[0], shots[0], 10.0, 2.0, WoundsLook.Kind.TORN)
	await _rig.wait(1.0)
	check(not is_instance_valid(bled) or bled.health.is_dead(), "control: the wound killed him")
	check_eq(_rig.blows(next, ShooterEffects.RICOCHET_TAG).size(), 1, "his neighbour is struck")
	_rig.hits.clear()
	var punched := _rig.dummy(Vector3(0.0, 0.0, -1.2), 1.0)
	var by_him := _rig.dummy(Vector3(2.0, 0.0, -1.2))
	await physics_frames(2)
	await _rig.punch()
	await _rig.wait(0.2)
	check(not is_instance_valid(punched) or punched.health.is_dead(), "control: the fist killed one")
	check(_rig.blows(by_him, ShooterEffects.RICOCHET_TAG).is_empty(), "nothing rings off a fist")
	return true


## «Сцепка» shares a fist's blow, «Лишние руки» answer it: a trophy's kill is not the chamber's.
func test_nothing_rings_off_a_trophy_s_kill() -> bool:
	await _stage(&"wave", ShooterEffects.RICOCHET)
	var next := _rig.dummy(Vector3(2.0, 0.0, -9.0))
	for trophy in ModuleDb.all_trophies():
		_rig.hits.clear()
		var dies := _rig.dummy(Vector3(0.0, 0.0, -9.0), 1.0)
		await physics_frames(2)
		dies.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_DRUM, _rig.hero, Vector3.ZERO, 0.0, trophy))
		await physics_frames(2)
		check(not is_instance_valid(dies) or dies.health.is_dead(), "control: dead of «%s»" % trophy)
		check(_rig.blows(next, ShooterEffects.RICOCHET_TAG).is_empty(), "«%s»" % trophy)
	return true


## How many times the beam itself struck `enemy` (its burn's bites are at second hand).
func _beams(enemy: Actor) -> int:
	return _rig.hits.filter(func(row: Array) -> bool: return row[0] == enemy and not (row[1] as HitInfo).second_hand).size()


func _spend_to_the_doubler() -> void:
	for index in roundi(ShooterEffects.tuned(&"doubler/every")) - 1:
		_rig.rig.drum.module_cast.emit(&"rail")


func test_the_repeat_flies_at_one_the_shot_never_touched() -> bool:
	await _stage(&"rail", ShooterEffects.DOUBLER)
	_spend_to_the_doubler()
	await _rig.wait(ShooterEffects.tuned(&"doubler/delay") + 0.3)
	var ahead := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	var far := _rig.dummy(Vector3(-7.0, 0.0, 0.0))
	var near := _rig.dummy(Vector3(5.0, 0.0, 0.0))
	await physics_frames(2)
	_rig.hits.clear()
	_rig.rig.drum.module_cast.emit(&"rail")
	await physics_frames(2)
	check_eq(_beams(ahead), 1, "control: the shot went through the one he aimed at")
	await _rig.wait(ShooterEffects.tuned(&"doubler/delay") + 0.3)
	check_eq(_beams(ahead), 1, "the repeat is not for him")
	check_eq(_beams(near), 1, "it is for the nearest untouched")
	check_eq(_beams(far), 0, "not for the farther one")
	return true


## «Отдача» gives the wall: an enemy the hero never struck, a short way from one, meets it by him at level 1.
func test_the_recoil_s_wall_is_the_hero_s() -> bool:
	const GAP := 0.3
	await _stage(&"rail", &"recoil")
	var near := _rig.dummy(Vector3(0.0, 0.0, 1.0))
	_rig.wall(Vector3(0.0, 1.0, 1.0 + near.body_radius + GAP + 0.5), Vector3(6.0, 2.0, 1.0))
	await physics_frames(2)
	var walled: Array[HitInfo] = []
	var heard := func(enemy: Actor, hit: HitInfo) -> void:
		if enemy == near:
			walled.append(hit)
	Events.wall_slammed.connect(heard)
	check(_rig.rig.drum.fire(), "control: a shot")
	await _rig.wait(0.5)
	Events.wall_slammed.disconnect(heard)
	check_eq(walled.size(), 1, "into the wall, once")
	check(not walled.is_empty() and walled[0].source == _rig.hero, "and it is the hero's")
	check(not near.is_knocked(), "§8яа.8а a push of no strike")
	return true


func test_a_repeat_with_nobody_new_goes_where_he_aims() -> bool:
	await _stage(&"rail", ShooterEffects.DOUBLER)
	_spend_to_the_doubler()
	await _rig.wait(ShooterEffects.tuned(&"doubler/delay") + 0.3)
	var ahead := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	_rig.hits.clear()
	_rig.rig.drum.module_cast.emit(&"rail")
	await _rig.wait(ShooterEffects.tuned(&"doubler/delay") + 0.3)
	check_eq(_beams(ahead), 2, "one enemy alone takes both")
	return true


## The card's number is of the overclocked shot (§8яяг.27): so is the repeat, on every chamber, and it costs nothing.
func test_the_repeat_of_an_overclocked_shot_is_overclocked() -> bool:
	for chamber in ModuleDb.start_chambers():
		if ModuleDb.get_def(chamber).flight:
			continue  # «Дублёр» never comes to it.
		await _stage(chamber, ShooterEffects.DOUBLER)
		var drum := _rig.rig.drum
		check(drum.drum.overclock(chamber), "control: «%s» overclocked" % chamber)
		Events.drum_changed.emit()
		var shots: Array[Shot] = []
		_rig.rig.effects.shot_cast.connect(func(shot: Shot) -> void: shots.append(shot))
		check(drum.fire(), "control: «%s» fires" % chamber)
		var psychosis := drum.psychosis_total()
		drum.drum.setup_augments([chamber] as Array[StringName])
		var share := ShooterEffects.tuned(&"doubler/scale")
		_rig.rig.effects.repeat(shots[0], share)
		check(shots[0].overclocked and shots[1].overclocked, "«%s»: overclocked both times" % chamber)
		check_near(shots[1].scale, shots[0].scale * share, "«%s»: its share of that shot" % chamber, 0.001)
		check_near(drum.psychosis_total(), psychosis, "«%s»: no psychosis for the repeat" % chamber, 0.001)
		_rig.close()
		_rig = null
	return true


## The pool burns on, its slow is over in time.
func test_the_long_range_slow_is_of_the_first_touch() -> bool:
	await _stage(&"arson", &"long_range")
	var aimed := _rig.dummy(POOL)
	await physics_frames(2)
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	check(aimed.is_slowed(), "the canister's touch slows him")
	await _rig.wait(ShooterEffects.tuned(&"long_range/slow_sec") + 0.1)
	var burnt := _rig.blows(aimed, &"arson").size()
	check(not aimed.is_slowed(), "its time is up, the fire's ticks begin it no more")
	await _rig.wait(0.6)
	check(_rig.blows(aimed, &"arson").size() > burnt, "control: the pool burns him still")
	_rig.fire(&"arson")
	await _rig.wait(LANDED)
	check(aimed.is_slowed(), "the next shot slows anew")
	return true


func test_the_spark_of_a_shot_s_crit_once_a_shot() -> bool:
	await _stage(&"wave", &"spark")
	for x: float in [-2.0, 0.0, 2.0]:
		_rig.dummy(Vector3(x, 0.0, -2.5))
	await physics_frames(2)
	var drum := _rig.rig.drum
	drum.start_cooldown(8.0)
	Tuning.add_modifier(SOURCE, &"shot_crit/chance", Tuning.Op.SET, 0.0)
	var before := drum.cooldown_left()
	_rig.fire(&"wave")
	check_near(drum.cooldown_left(), before, "control: a plain shot cuts nothing", 0.001)
	_sure_crits()
	_rig.fire(&"wave")
	check_near(before - drum.cooldown_left(), Tuning.f(&"style/spark", 0.0), "three struck by a crit, one cut", 0.001)
	return true


## The psych's cards but «Перепрошивка», its crossings and «Шесть палочек» live by an overclocked shot or its psychosis;
## «Рассинхрон» is given without one, its boss falls first.
func test_what_lives_by_the_overclock_waits_for_it() -> bool:
	Tuning.add_modifier(SOURCE, &"meta/unlock_stage", Tuning.Op.SET, 4.0)
	var run := RunState.new()
	run.level = 3
	run.chamber = &"wave"
	run.cards_taken = [&"caliber", &"recoil", &"nobrakes", &"sweep"] as Array[StringName]
	var waiting: Array[StringName] = [
		&"on_demand", &"comedown", &"nobrakes", &"n7", &"sweep", &"numb", &"overheat", &"tremor", &"mania", &"straitjacket",
	]
	for id in waiting:
		check(StyleCards.held_back(run).has(id), "§8яяд.3 «%s» waits" % StyleCards.title(id))
	check(not Styles.open_crossings(run).has(&"overheat"), "a crossing due waits too")
	run.overclocked = true
	for id in waiting:
		check(not StyleCards.held_back(run).has(id), "overclocked: «%s» may come" % StyleCards.title(id))
	check(Styles.open_crossings(run).has(&"overheat"), "and the crossing that is due")
	check(ModuleDb.trophies_of_tier(1, false).has(&"desync") and ModuleDb.trophies_of_tier(1, true).has(&"desync"), "«Рассинхрон»")
	check(not ModuleDb.trophies_of_tier(4, false).has(&"six_batons") and ModuleDb.trophies_of_tier(4, true).has(&"six_batons"), "«Шесть палочек»")
	return true
