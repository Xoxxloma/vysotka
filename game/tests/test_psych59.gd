## Rules §8яц.4 (task 59.5, the author 15 Dec: «первая карта перепрошивает»): with no
## source of psychosis in the drum (no overclocked augmentation), the first card of
## the Psych style taken overclocks the augmentation under the hammer - the action of
## «Перепрошивка»; the card works at once. With a source there already - nothing of
## the kind; a card of another style - nothing; the second Psych card - nothing more.
## Through the real scene: the director's choice (take_upgrade) and its gift (grant_upgrade).
extends TestCase

const SOURCE := &"test_psych59"
const MAIN_SCENE := preload("res://main.tscn")

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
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
	super()


## The real scene in tier 1's first room, the drum's loop.
func _start(seed: int) -> DrumController:
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, float(DrumPresets.LOOP))
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	return _scene.get(&"drum")


## Card `id` taken out of a choice of the room.
func _take(id: StringName) -> bool:
	_director.state = RunDirector.State.CHOOSE
	_director.set(&"_upgrade_offer", [id] as Array[StringName])
	return _director.take_upgrade(id)


func _overclocked(drum: Drum) -> Array[int]:
	var out: Array[int] = []
	for chamber in drum.chamber_count():
		if drum.is_overclocked_chamber(chamber):
			out.append(chamber)
	return out


## The chamber under the hammer, or the first loaded one on its way (overload's rule;
## task 64.5, §8яу.4а: a firing one, a passive one passed over).
func _due(drum: Drum) -> int:
	for step in drum.chamber_count():
		var chamber := (drum.hammer + step) % drum.chamber_count()
		if drum.module_at(chamber) != ModuleDb.NONE and not drum.is_passive_chamber(chamber):
			return chamber
	return -1


func test_the_first_psych_card_overclocks_with_no_source() -> bool:
	var controller := await _start(5901)
	var drum := controller.drum
	check(_overclocked(drum).is_empty(), "control: no source of psychosis in the drum at the start: %s" % [_overclocked(drum)])
	check(_due(drum) >= 0, "control: an augmentation in the drum")
	# A card of another style first: nothing.
	check(_take(&"karepin"), "control: «Карепин» taken")
	check(_overclocked(drum).is_empty(), "§8яц.4 a card of another style overclocks nothing")
	var due := _due(drum)
	check(_take(&"n7"), "control: «Препарат Н-7» taken")
	check_eq(_overclocked(drum), [due] as Array[int], "§8яц.4 the first Psych card overclocks the one under the hammer")
	drum.hammer = (due + 1) % drum.chamber_count()
	check(_take(&"nobrakes"), "control: «Без тормозов» taken")
	check_eq(_overclocked(drum).size(), 1, "§8яц.4 the second Psych card: nothing more")
	return true


func test_with_a_source_the_first_card_overclocks_nothing() -> bool:
	var controller := await _start(5902)
	var drum := controller.drum
	var due := _due(drum)
	check(drum.overclock(drum.module_at(due)), "control: a source of psychosis in the drum")
	drum.hammer = (due + 1) % drum.chamber_count()
	check(_take(&"n7"), "control: «Препарат Н-7» taken")
	check_eq(_overclocked(drum), [due] as Array[int], "§8яц.4 a source there: the first Psych card overclocks nothing")
	return true


func test_a_gift_of_the_first_psych_card_overclocks_too() -> bool:
	var controller := await _start(5903)
	var drum := controller.drum
	var due := _due(drum)
	_director.grant_upgrade(&"nobrakes")
	check_eq(_overclocked(drum), [due] as Array[int], "§8яц.4 the first Psych card given («Фора») works the same")
	return true
