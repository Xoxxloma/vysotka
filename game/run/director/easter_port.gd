## What the easter rooms reach of the run (docs/engineering.md §14 П1): the live run, its scene and the director's
## answers - the room's build steps, the door's dark, the hero's health, the exit room's rewards. The director fills it
## as it makes the service; the service and its rooms' scripts name no director and no neighbour.
## No class_name: preload("res://run/director/easter_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

## The live run (its state, RunState, room_started, state_changed).
var live: LIVE
var scene: SCENE
## The director's answers to the calls below (each the call of the same name).
var on_to_state: Callable
var on_room_info: Callable
var on_set_info: Callable
var on_last_tier: Callable
var on_player_health: Callable
var on_update_drum: Callable
var on_through_dark: Callable
var on_announce_intruder: Callable
var on_open_next: Callable
var on_drop_allies: Callable
var on_drop_pickups: Callable
var on_drop_rewards: Callable
var on_drop_upgrades: Callable
var on_drop_augments: Callable
var on_drop_waves: Callable
var on_end_decree: Callable
var on_reseed_loot: Callable
var on_tier_scrap: Callable
var on_make_upgrade_pickup: Callable
var on_add_upgrade_pickup: Callable
var on_upgrade_pickups: Callable
var on_upgrade_pickup_taken: Callable
var on_add_reward: Callable
var on_rewards: Callable
var on_give: Callable
## The doors' own: a door of an easter's room entered (its `entered` connected to it).
var on_door_entered: Callable


## The run's state now (the director's set_state: the hero's control, the drum's flag, state_changed).
func to_state(state: LIVE.State) -> void:
	on_to_state.call(state)


## The room in progress as room_started told it (a copy); null before the first.
func room_info() -> RoomInfo:
	return on_room_info.call()


## A room the rooms' service does not start: `info` its whole info.
func set_info(info: RoomInfo) -> void:
	on_set_info.call(info)


## Rules §8с.1: the level whose boss ends the run.
func last_tier() -> int:
	return on_last_tier.call()


## The hero's health (null with none).
func player_health() -> Health:
	return on_player_health.call()


## The drum works while there is somebody to use it on.
func update_drum() -> void:
	on_update_drum.call()


## Rules §8ю.4: `then` called in a door's dark.
func through_dark(then: Callable) -> void:
	on_through_dark.call(then)


## Rules §8е.2: the room's boards say the hero came in.
func announce_intruder() -> void:
	on_announce_intruder.call()


## `door` open on to the next room (its label and sign the next room's).
func open_next(door: Door) -> void:
	on_open_next.call(door)


## What the room left had: the three of the shelter, the finds, the rewards, the upgrades, the augmentations, the
## tier's waves, the room's decree.
func drop_allies() -> void:
	on_drop_allies.call()


func drop_pickups() -> void:
	on_drop_pickups.call()


func drop_rewards() -> void:
	on_drop_rewards.call()


func drop_upgrades() -> void:
	on_drop_upgrades.call()


func drop_augments() -> void:
	on_drop_augments.call()


func drop_waves() -> void:
	on_drop_waves.call()


func end_decree() -> void:
	on_end_decree.call()


## The finds' draws of the room by its seed.
func reseed_loot() -> void:
	on_reseed_loot.call()


## Scrap `value` as the tier pays it.
func tier_scrap(value: float) -> float:
	return on_tier_scrap.call(value)


## The exit room's card: a pickup of an upgrade made, laid, its choice when taken.
func make_upgrade_pickup() -> UpgradePickup:
	return on_make_upgrade_pickup.call()


func add_upgrade_pickup(pickup: UpgradePickup) -> void:
	on_add_upgrade_pickup.call(pickup)


func upgrade_pickups() -> Array[UpgradePickup]:
	return on_upgrade_pickups.call()


func upgrade_pickup_taken(pickup: UpgradePickup) -> void:
	on_upgrade_pickup_taken.call(pickup)


## The exit room's scrap and wish: a reward laid, the ones lying, `kind` given by `amount`.
func add_reward(pickup: RewardPickup) -> void:
	on_add_reward.call(pickup)


func rewards() -> Array[RewardPickup]:
	return on_rewards.call()


func give(kind: StringName, amount: float) -> void:
	on_give.call(kind, amount)
