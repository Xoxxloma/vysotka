extends TestCase
## Rules §8яяд.5: «Перепрошивка» alone overclocks the chamber, taken by the player's choice; what an overclocked shot
## costs in psychosis goes by the recharge the cards leave - 10 for every chamber with none, no less than 4.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_reflash"
## «Керогаз»'s own recharge is a quarter shorter (drum/setup_cooldown), its price is the others'.
const CHAMBERS: Array[StringName] = [&"arson", &"wave", &"rail"]

var _rig: Rig
var _scene: Node


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super.cleanup()


## The psychosis one shot of `chamber` adds, its recharge let run out before.
func _cost(chamber: StringName) -> float:
	var drum := _rig.rig.drum
	drum.advance(60.0)
	var before := drum.psychosis_total()
	var out := drum.loop_shot()
	check_eq(out["module"], chamber, "control: «%s» fired" % chamber)
	return drum.psychosis_total() - before


func _hold(cards: Dictionary[StringName, int]) -> void:
	_rig.run.upgrades = cards
	Upgrades.apply(cards)


func test_every_chamber_begins_with_ten_and_the_cards_bring_it_down() -> bool:
	for chamber in CHAMBERS:
		_rig = Rig.new(self, chamber, [] as Array[StringName])
		_rig.dummy(Vector3(0.0, 0.0, -3.0))
		await physics_frames(2)
		var drum := _rig.rig.drum
		check(is_zero_approx(_cost(chamber)), "«%s» plain: nothing" % chamber)
		drum.drum.overclock(chamber)
		Events.drum_changed.emit()
		check_near(_cost(chamber), 10.0, "«%s» with no card: 10" % chamber, 0.01)
		_hold({&"belt": 1})
		check_near(_cost(chamber), 10.0 * Upgrades.tuned(&"belt/reload"), "«%s», «Лента»: by the recharge it leaves" % chamber, 0.01)
		_hold({&"belt": 1, &"tsiatim": 1})
		check_near(_cost(chamber), 10.0 * Upgrades.tuned(&"belt/reload") * Upgrades.drum_factor(1), "«%s», with «Циатим» too" % chamber, 0.01)
		_rig.close()
		_rig = null
		Upgrades.clear()
	return true


func test_the_price_is_no_less_than_four() -> bool:
	_rig = Rig.new(self, &"wave", [] as Array[StringName])
	_rig.dummy(Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	_rig.rig.drum.drum.overclock(&"wave")
	Tuning.add_modifier(SOURCE, DrumController.CARDS_SHARE, Tuning.Op.MUL, 0.1)
	check_near(_cost(&"wave"), 4.0, "a recharge ten times shorter: 4", 0.01)
	return true


## The decree «Рулетка» and the shop's «Взвод» are no cards.
func test_what_is_no_card_leaves_the_price() -> bool:
	_rig = Rig.new(self, &"wave", [] as Array[StringName])
	_rig.dummy(Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	_rig.rig.drum.drum.overclock(&"wave")
	Tuning.add_modifier(SOURCE, &"drum/cooldown", Tuning.Op.MUL, 0.5)
	check_near(_cost(&"wave"), 10.0, "the recharge halved by the house: 10 still", 0.01)
	return true


func test_no_other_card_overclocks_the_chamber() -> bool:
	(load("res://main.gd") as GDScript).set(&"pending_seed", 5901)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var controller: DrumController = _scene.get(&"drum")
	for id: StringName in [&"n7", &"nobrakes"]:
		director.state = RunDirector.State.CHOOSE
		director.services.rewards.offer_upgrades([id] as Array[StringName])
		check(director.services.rewards.take_upgrade(id), "control: «%s» taken" % id)
		check(not controller.drum.has_overclocked(), "«%s» overclocks nothing" % id)
	director.state = RunDirector.State.CHOOSE
	director.services.rewards.offer_upgrades([&"overload"] as Array[StringName])
	check(director.services.rewards.take_upgrade(&"overload"), "control: «Перепрошивка» taken")
	check(controller.drum.has_overclocked() and director.run.overclocked, "it does")
	return true
