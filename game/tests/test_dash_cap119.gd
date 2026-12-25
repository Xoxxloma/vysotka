## Rules §8б.15: the hero has three dash charges at most, whatever gives them, and a card that gives only a charge too many
## is not offered.
extends TestCase

const SOURCE := &"test_dash_cap119"
const SHOP := &"test_dash_cap119_shop"
const HERO := preload("res://player/player.tscn")


## §8яь.5: every level and the crossings open.
func pinned() -> Dictionary:
	return {&"meta/unlock_stage": 4.0}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(SHOP)
	Upgrades.clear()
	super()


## «Синапс» 2, «Вездеход» and the shop's charge together: five on the knob, three dashes.
func test_three_dashes_at_most() -> bool:
	var hero: Player = HERO.instantiate()
	tree.root.add_child(hero)
	await physics_frames(2)
	check_eq(hero.get_max_dash_charges(), 1, "control: one of his own")
	Upgrades.apply({&"synapse": 1})
	await physics_frames(2)
	check_eq(hero.get_max_dash_charges(), 2, "«Синапс» 1: two")
	Upgrades.apply({&"synapse": 2, &"armored": 1})
	Tuning.add_modifier(SHOP, Hero.DASH_CHARGES, Tuning.Op.ADD, 1.0)
	await physics_frames(2)
	check_near(Tuning.f(Hero.DASH_CHARGES, 1.0), 5.0, "control: five on the knob")
	check_eq(hero.get_max_dash_charges(), 3, "three at most")
	check_eq(hero.get_dash_charges(), 3, "three ready")
	hero.queue_free()
	return true


## With three dashes neither «Синапс» nor «Вездеход» is offered for the charge alone; «Синапс» 3 is, it shortens the
## recharge.
func test_a_charge_too_many_is_not_offered() -> bool:
	Tuning.add_modifier(SOURCE, CardMarks.STEP_KEY, Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, Styles.KEY, Tuning.Op.SET, 1.0)
	var run := RunState.new()
	for id: StringName in [&"karepin", &"hydraulics", &"reflex", &"tupolin"]:
		run.upgrades[id] = 1
		Styles.take(run, id)
	check(Upgrades.candidates({}).has(&"synapse"), "control: one dash - «Синапс» comes")
	check(Styles.open_crossings(run).has(&"armored"), "control: one dash - «Вездеход» is open")
	Tuning.add_modifier(SHOP, Hero.DASH_CHARGES, Tuning.Op.ADD, 2.0)
	check(not Upgrades.candidates({}).has(&"synapse"), "three dashes: no new «Синапс»")
	check(not Upgrades.candidates({&"synapse": 1}).has(&"synapse"), "nor its level 2")
	check(Upgrades.candidates({&"synapse": 2}).has(&"synapse"), "its level 3 shortens the recharge: it comes")
	check(not Styles.open_crossings(run).has(&"armored"), "nor «Вездеход»")
	check(Styles.open_crossings(run).has(&"dash_ram"), "control: the other crossing of the pair is open")
	return true
