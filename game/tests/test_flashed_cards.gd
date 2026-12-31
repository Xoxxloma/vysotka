## Flashed cards of the drum: the drum counts the flashed takings of each augment it holds, a shot of the chamber costs
## psychosis for all of them (`psychosis/flash_shot` each, whatever the recharge), a misfire, the fists and a repeat
## nothing; an augment gone takes its price with it; a flashed one is no stronger than a clean one.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const SOURCE := &"test_flashed_cards"
const OWN := &"rail"

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _passives() -> Array[StringName]:
	return ModuleDb.own_passives(OWN)


## The game's drum of OWN with `count` of its passives, in a fight.
func _stage(count: int) -> Drum:
	_rig = Rig.new(self, OWN, _passives().slice(0, count))
	return _rig.rig.drum.drum


## The price of one flashed taking a shot.
func _one() -> float:
	return PsychosisLoop.tuned(&"psychosis/flash_shot")


## The psychosis a press of F added, the drum charged for it.
func _press() -> float:
	var drum := _rig.rig.drum
	drum.start_cooldown(0.0)
	var before := drum.psychosis_total()
	check(drum.fire(), "control: the drum acted")
	return drum.psychosis_total() - before


func test_the_takings_add_up() -> bool:
	var drum := _stage(3)
	var ids := _passives()
	check_eq([drum.flashed_total(), drum.own_flashed()], [0, 0], "a new drum is clean")
	check(drum.flash(OWN) and drum.flash(ids[0]) and drum.flash(ids[0]), "the chamber once, a passive taken and raised flashed")
	check_eq([drum.own_flashed(), drum.flashed_of(ids[0]), drum.flashed_of(ids[1])], [1, 2, 0], "each its own count")
	check_eq(drum.flashed_total(), 3, "all of the drum")
	check_eq(drum.slots().map(func(slot: Drum.Slot) -> int: return slot.flashed), [2, 0, 0, 0, 0, 0], "a place says its augment's")
	check(drum.swap_chambers(0, 4), "control: the places traded")
	check_eq([drum.flashed_of(ids[0]), drum.slots()[4].flashed, drum.slots()[0].flashed], [2, 2, 0], "the count goes with the augment")
	check(not drum.flash(ids[3]) and not drum.flash(ModuleDb.NONE), "none for one the drum lacks")
	var trophy := ModuleDb.all_trophies()[0]
	check(drum.take_trophy(trophy) >= 0 and not drum.flash(trophy), "none for a trophy")
	check_eq(drum.flashed_total(), 3, "the total as it was")
	return true


func test_an_augment_gone_takes_its_price() -> bool:
	var drum := _stage(Drum.CHAMBERS)
	var controller := _rig.rig.drum
	var ids := _passives()
	for id in drum.module_ids():
		drum.flash(id)
	check_eq(drum.flashed_total(), Drum.CHAMBERS + 1, "control: every one flashed")
	check_eq(controller.install(0, ids[Drum.CHAMBERS]), ids[0], "control: one replaced")
	check_eq([drum.flashed_total(), drum.flashed_of(ids[Drum.CHAMBERS])], [Drum.CHAMBERS, 0], "the new one is clean")
	controller.exchange(1, ids[0])
	check_eq([drum.flashed_total(), drum.flashed_of(ids[0])], [Drum.CHAMBERS - 1, 0], "exchanged for one that was flashed before: clean")
	controller.exchange(2, Drum.EMPTY)
	check_eq(drum.flashed_total(), Drum.CHAMBERS - 2, "given away")
	check_near(controller.flash_price(), _one() * (Drum.CHAMBERS - 2), "the price is of those left")
	check(drum.choose_own(&"wave") and drum.own_flashed() == 0, "another chamber before the run: clean")
	check(drum.choose_own(OWN) and drum.own_flashed() == 0, "the first one back: clean")
	drum.flash(OWN)
	controller.setup(RandomNumberGenerator.new())
	check_eq(drum.flashed_total(), 0, "a new run: clean")
	return true


func test_a_shot_pays_for_every_taking() -> bool:
	var drum := _stage(2)
	var controller := _rig.rig.drum
	check(_one() > 0.0, "control: a taking has a price")
	check_near(_press(), 0.0, "a clean drum's shot costs nothing")
	drum.flash(_passives()[0])
	check_near(_press(), _one(), "a flashed passive costs at the chamber's shot")
	drum.flash(OWN)
	drum.flash(OWN)
	check_near(controller.flash_price(), _one() * 3.0, "the screen is told the price of the next shot")
	check_near(_press(), _one() * 3.0, "the shot takes it")
	Tuning.add_modifier(SOURCE, DrumController.CARDS_SHARE, Tuning.Op.MUL, 0.5)
	check_near(_press(), _one() * 3.0, "a quicker recharge leaves it whole")
	Tuning.add_modifier(SOURCE, &"drum/enabled", Tuning.Op.SET, 0.0)
	check_near(controller.flash_price(), 0.0, "no drum, no price")
	return true


func test_a_misfire_and_the_fists_cost_nothing() -> bool:
	var drum := _stage(1)
	var controller := _rig.rig.drum
	drum.flash(OWN)
	controller.start_cooldown(5.0)
	check(controller.charge_by_fists(1) > 0.0, "control: the fists charge the drum")
	check_near(controller.psychosis_total(), 0.0, "the fists")
	check(not controller.fire(), "control: no shot uncharged")
	check_near(controller.psychosis_total(), 0.0, "a press uncharged")
	_rig.hold(ModuleDb.NONE, _passives().slice(0, 1))
	check(drum.flash(_passives()[0]), "control: a flashed passive alone in the drum")
	var ended: Array[StringName] = []
	var hear := func(result: ShotResult) -> void: ended.append(result.outcome)
	Events.drum_fired.connect(hear)
	check_near(_press(), 0.0, "a misfire")
	Events.drum_fired.disconnect(hear)
	check_eq(ended, [Drum.OUT_MISFIRE] as Array[StringName], "control: it misfired")
	return true


## «Дублёр»: the shot pays, its repeat does not.
func test_a_repeat_is_free() -> bool:
	var drum := _stage(0)
	_rig.run.upgrades = {ShooterEffects.DOUBLER: 1}
	Upgrades.apply(_rig.run.upgrades)
	drum.flash(OWN)
	_rig.dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	var casts: Array[StringName] = []
	_rig.rig.effects.shot_cast.connect(func(shot: Shot) -> void: casts.append(shot.id))
	var shots := roundi(ShooterEffects.tuned(&"doubler/every"))
	for i in shots:
		_press()
	await _rig.wait(ShooterEffects.tuned(&"doubler/delay") + 0.3)
	check_eq(casts.size(), shots + 1, "control: one repeated")
	check_near(_rig.rig.drum.psychosis_total(), _one() * shots, "the shots alone paid")
	return true


func test_a_flashed_chamber_hits_as_a_clean_one() -> bool:
	var drum := _stage(0)
	var ahead := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	_press()
	await _rig.wait(0.5)
	var clean := _rig.blows(ahead, OWN)
	check(not clean.is_empty(), "control: the clean shot hit")
	_rig.hits.clear()
	check(drum.flash(OWN) and not drum.is_overclocked(OWN), "flashed is not overclocked")
	_press()
	await _rig.wait(0.5)
	check_eq(_rig.blows(ahead, OWN), clean, "the same blows")
	return true
