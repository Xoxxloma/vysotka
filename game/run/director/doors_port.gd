## What the forks and doors reach of the run (docs/engineering.md §14 П1): the live run, its scene and the director's
## answers - the knobs, the room's type, what the shelter's door asks, the next room's step, what a room left takes with
## it. The run's assembly (services.gd) fills it as it makes the service; the service names no director and no
## neighbour.
## No class_name: preload("res://run/director/doors_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

## The live run (its state and RunState); the door's dark is its child.
var live: LIVE
var scene: SCENE
## The director's answers to the calls below (each the call of the same name).
var on_reward_waits: Callable
var on_open_way_up: Callable
var on_start_pick_due: Callable
var on_hall_due: Callable
var on_lay_meta: Callable
var on_house_path_due: Callable
var on_close_favourite: Callable
var on_drop_allies: Callable
var on_cover_waits_warm: Callable
var on_drop_pickups: Callable
var on_drop_rewards: Callable
var on_drop_upgrades: Callable
## The next room's steps, called through the door's dark: the room after a door (`fight`), a tier's stairs (`tier`).
var on_enter_room: Callable
var on_enter_tier: Callable


## The director's own knob (its TUNING) now.
func tuned(key: StringName) -> float:
	return live.tuned(key)


## Rules §8б: the rewards of the tier hold for this run.
func rewards_on() -> bool:
	return live.rewards_on()


## The type of the room in progress (TierPlan.*); empty with no run.
func room_type() -> StringName:
	return live.room_type()


## Rules §8б.13а: a reward of the room the hero has not answered yet: lying where he can walk to it, or a boss's
## trophy on its way. `by_body` - his body sweeps the way too, past what the room's floor has no word of (dear: for
## the moment he comes to a door, never for a tick).
func reward_waits(by_body: bool = false) -> bool:
	return on_reward_waits.call(by_body)


## Rules §8с.2: the stairs' way up, shut - E at it.
func open_way_up() -> void:
	on_open_way_up.call()


## Rules §8у.13: the starting chamber to be chosen at the shelter's door.
func start_pick_due() -> bool:
	return on_start_pick_due.call()


## Rules §8н.7: this run goes through the hall.
func hall_due() -> bool:
	return on_hall_due.call()


## Rules §8л.1: what was bought in the shelter laid at its door.
func lay_meta() -> void:
	on_lay_meta.call()


## §8ц.8: the house's favourite path to leave out of the fork (&"" none).
func house_path_due() -> StringName:
	return on_house_path_due.call()


## §8ц.7: the tier's favourite path shut at its door, at the first fork it is offered at.
func close_favourite(doors: Array[Door], kinds: Array[StringName]) -> void:
	on_close_favourite.call(doors, kinds)


## The three of the shelter stay behind.
func drop_allies() -> void:
	on_drop_allies.call()


## The dark still waits for a warm-up: the shelter's under a run's covered start, a tier's on its stairs.
func cover_waits_warm() -> bool:
	return on_cover_waits_warm.call()


## What the room left had lying goes with it: the finds, the rewards, the upgrades.
func drop_pickups() -> void:
	on_drop_pickups.call()


func drop_rewards() -> void:
	on_drop_rewards.call()


func drop_upgrades() -> void:
	on_drop_upgrades.call()
