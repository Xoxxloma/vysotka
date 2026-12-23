## What the tiers' bosses and the roof reach of the run (docs/engineering.md §14 П1): the live run, the scene's things
## (asked as they are: setup() and bind_drum() lay them after the director is made), the director's answers and the
## neighbours' calls - the boss's scrap paid, the trophy laid and taken, the doors told of it, the drum's state. The
## director fills it as it makes the service; the service names no director and no neighbour. The boss's room's own
## port (BossRoom.BossPort) the service fills from this one.
## No class_name: preload("res://run/director/bosses_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")

## The live run (its state and RunState).
var live: LIVE
## The calls below, each the call of the same name: the scene's things,
var on_arena: Callable
var on_hero: Callable
var on_waves: Callable
var on_drum: Callable
var on_house: Callable
var on_plan: Callable
## the run's enemies' scenes by role (the boss's room's port takes them whole: on_scenes.call()),
var on_scenes: Callable
var on_warm: Callable
## the director's answers,
var on_to_state: Callable
var on_tuned: Callable
var on_room_type: Callable
var on_on_roof: Callable
var on_is_last_boss: Callable
var on_has_drum: Callable
var on_rewards_on: Callable
var on_open_doors: Callable
var on_upgrade_spot: Callable
var on_augment_pickups: Callable
## the neighbours' calls (a pickup's `taken` connects to on_pickup_taken itself).
var on_tier_scrap: Callable
var on_give: Callable
var on_pickup_taken: Callable
var on_add_pickup: Callable
var on_trophy_dropped: Callable
var on_update_drum: Callable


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


## Rules §8ц: the house's memory; null with none.
func house() -> HouseMemory:
	return on_house.call()


## Rules §8а: the plan of the tier under way; null with no run.
func plan() -> TierPlan:
	return on_plan.call()


## `role`'s scene of the run; null with none.
func scene(role: StringName) -> PackedScene:
	var by_role: Dictionary[StringName, PackedScene] = on_scenes.call()
	return by_role.get(role)


## The run's state set (the director's set_state).
func to_state(state: LIVE.State) -> void:
	on_to_state.call(state)


## The director's knob `key` (its TUNING's default).
func tuned(key: StringName) -> float:
	return on_tuned.call(key)


## The type of the room in progress (TierPlan.*).
func room_type() -> StringName:
	return on_room_type.call()


## Rules §8ф: the run on the roof.
func on_roof() -> bool:
	return on_on_roof.call()


## Rules §8с.1: the boss of the room the run's last.
func is_last_boss() -> bool:
	return on_is_last_boss.call()


func has_drum() -> bool:
	return on_has_drum.call()


## Rules §8а: the rooms' rewards on.
func rewards_on() -> bool:
	return on_rewards_on.call()


## The room's doors open (the way on).
func open_doors() -> void:
	on_open_doors.call()


## The free floor (the room's local plane) nearest `aim` a find may lie on.
func upgrade_spot(aim: Vector2) -> Vector2:
	return on_upgrade_spot.call(aim)


## The augmentations' cases lying in the room.
func augment_pickups() -> Array[AugmentPickup]:
	return on_augment_pickups.call()


## `value` of scrap at the tier's rate.
func tier_scrap(value: float) -> float:
	return on_tier_scrap.call(value)


## A reward of `kind` given (TierRewards.*).
func give(kind: StringName, value: float) -> void:
	on_give.call(kind, value)


## A case laid in the room, kept with the room's finds.
func add_pickup(pickup: AugmentPickup) -> void:
	on_add_pickup.call(pickup)


## The boss's trophy due (the doors' word on it).
func trophy_dropped() -> void:
	on_trophy_dropped.call()


func update_drum() -> void:
	on_update_drum.call()
