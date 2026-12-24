## What the tiers' bosses and the roof reach of the run (docs/engineering.md §14 П1): the live run, its scene, the
## director's answers and the neighbours' calls - the boss's scrap paid, the trophy laid and taken, the doors told of
## it, the drum's state. The run's assembly (services.gd) fills it as it makes the service; the service names no
## director and no neighbour. The boss's room's own port (BossRoom.BossPort) the service fills from this one.
## No class_name: preload("res://run/director/bosses_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

## The live run (its state, RunState, its knobs) and its scene (the room, the hero, the waves, the drum, the plan, the
## house, the enemies' scenes; the boss's room's port takes some whole).
var live: LIVE
var scene: SCENE
## The calls below, each the call of the same name: the director's answers,
var on_on_roof: Callable
var on_is_last_boss: Callable
var on_open_doors: Callable
var on_upgrade_spot: Callable
var on_augment_pickups: Callable
## the neighbours' calls (a pickup's `taken` connects to on_pickup_taken itself).
var on_tier_scrap: Callable
var on_give_scrap: Callable
var on_pickup_taken: Callable
var on_add_pickup: Callable
var on_trophy_dropped: Callable
var on_update_drum: Callable


## The run's state set (the director's set_state).
func to_state(state: LIVE.State) -> void:
	live.set_state(state)


## The type of the room in progress (TierPlan.*).
func room_type() -> StringName:
	return live.room_type()


## Rules §8ф: the run on the roof.
func on_roof() -> bool:
	return on_on_roof.call()


## Rules §8с.1: the boss of the room the run's last.
func is_last_boss() -> bool:
	return on_is_last_boss.call()


func has_drum() -> bool:
	return live.has_drum()


## Rules §8а: the rooms' rewards on.
func rewards_on() -> bool:
	return live.rewards_on()


## The room's doors open (the way on).
func open_doors() -> void:
	on_open_doors.call()


## The free floor (the room's local plane) nearest `aim` a find may lie on, hiding none of `signs` (the doors').
func upgrade_spot(aim: Vector2, signs: Array[Rect2]) -> Vector2:
	return on_upgrade_spot.call(aim, signs)


## The augmentations' cases lying in the room.
func augment_pickups() -> Array[AugmentPickup]:
	return on_augment_pickups.call()


## `value` of scrap at the tier's rate.
func tier_scrap(value: float) -> float:
	return on_tier_scrap.call(value)


## The scrap `amount` given (§8б.17: «ЛОМ +N»).
func give_scrap(amount: int) -> void:
	on_give_scrap.call(amount)


## A case laid in the room, kept with the room's finds.
func add_pickup(pickup: AugmentPickup) -> void:
	on_add_pickup.call(pickup)


## The boss's trophy due (the doors' word on it).
func trophy_dropped() -> void:
	on_trophy_dropped.call()


func update_drum() -> void:
	on_update_drum.call()
