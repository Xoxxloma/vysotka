## What the shelter's talks and the story's notes reach of the run (docs/engineering.md §14 П1): the live run, the
## scene's things (asked as they are: setup() and bind_drum() lay them after the director is made), the director's
## answers and the neighbours' calls - the shelter's purchases, the room's info, the doors' way out, the resident. The
## director fills it as it makes the service; the service names no director and no neighbour.
## No class_name: preload("res://run/director/talks_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")

## The live run (its state and RunState); the director itself, so the warm-up's nodes stand under it.
var live: LIVE
## The label of a door to the next room (a strings key) and how far off a machine a thing lies - the director's.
var next_label: StringName
var machine_clear: float
## The calls below, each the call of the same name: the scene's things,
var on_arena: Callable
var on_hero: Callable
var on_waves: Callable
var on_drum: Callable
var on_plan: Callable
## the director's answers,
var on_to_state: Callable
var on_tuned: Callable
var on_story_on: Callable
var on_three_in_shelter: Callable
var on_in_basement: Callable
var on_on_stairs: Callable
var on_has_drum: Callable
var on_price: Callable
var on_climb_left: Callable
var on_buy_module: Callable
var on_buy_hp: Callable
var on_resident: Callable
## the neighbours' calls (a door's `entered` connects to on_door_entered itself).
var on_covering: Callable
var on_climb_spent: Callable
var on_can_buy: Callable
var on_set_info: Callable
var on_warm_scenes: Callable
var on_update_drum: Callable
var on_exit_doors: Callable
var on_door_entered: Callable


## The room of the run.
func arena() -> Arena:
	return on_arena.call()


## The hero.
func hero() -> Hero:
	return on_hero.call()


func waves() -> WaveDirector:
	return on_waves.call()


## The run's drum; null with none.
func drum() -> DrumController:
	return on_drum.call()


## Rules §8а: the plan of the tier under way; null with no run.
func plan() -> TierPlan:
	return on_plan.call()


## The run's state set (the director's set_state).
func to_state(state: LIVE.State) -> void:
	on_to_state.call(state)


## The director's knob `key` (its TUNING's default).
func tuned(key: StringName) -> float:
	return on_tuned.call(key)


## Rules §8н.9: the story of a new game on.
func story_on() -> bool:
	return on_story_on.call()


## Rules §8н.9: the three in the shelter.
func three_in_shelter() -> bool:
	return on_three_in_shelter.call()


func in_basement() -> bool:
	return on_in_basement.call()


## Rules §8с.2: the run on a tier's stairs.
func on_stairs() -> bool:
	return on_on_stairs.call()


func has_drum() -> bool:
	return on_has_drum.call()


## Rules §8в.16в: the purchase's price of knob `key`.
func price(key: StringName) -> int:
	return on_price.call(key)


## The purchases before the climb still to make.
func climb_left() -> int:
	return on_climb_left.call()


## Rules §8и.5: the engineer's module bought.
func buy_module() -> void:
	on_buy_module.call()


## Rules §8и.5: the doctor's health bought.
func buy_hp() -> void:
	on_buy_hp.call()


## The room's resident (null with none).
func resident() -> Resident:
	return on_resident.call()


## The door's dark covers the start now.
func covering() -> bool:
	return on_covering.call()


## The purchase of knob `key` made before this climb.
func climb_spent(key: StringName) -> bool:
	return on_climb_spent.call(key)


## The purchase of knob `key` can be made now.
func can_buy(key: StringName) -> bool:
	return on_can_buy.call(key)


## The room's info as the director keeps it.
func set_info(info: RoomInfo) -> void:
	on_set_info.call(info)


## The kinds of the run's enemies to warm.
func warm_scenes() -> Array[PackedScene]:
	return on_warm_scenes.call()


func update_drum() -> void:
	on_update_drum.call()


## The doors the hero may leave the room by.
func exit_doors() -> Array[Door]:
	return on_exit_doors.call()


## Through a door of `kind` (the doors' way on).
func door_entered(kind: StringName) -> void:
	on_door_entered.call(kind)
