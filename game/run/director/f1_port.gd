## What F1's starts of a run reach of the run (docs/engineering.md §14 П1): the live run, the scene's things (asked as
## they are: setup() lays them after the director is made), the director's answers and the neighbours' commands of a
## start - the room's info, the tier entered, the loot reseeded, the drum's state. The director fills it as it makes
## the service; the service names no director and no neighbour.
## No class_name: preload("res://run/director/f1_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")

## The live run (its state and RunState).
var live: LIVE
## The calls below, each the call of the same name: the scene's things,
var on_arena: Callable
var on_hero: Callable
var on_waves: Callable
var on_house: Callable
var on_plan: Callable
var on_set_plan: Callable
var on_scene: Callable
var on_warm: Callable
## the director's answers,
var on_to_state: Callable
var on_room_info: Callable
var on_lay_meta: Callable
var on_enter_room: Callable
## the neighbours' commands.
var on_refill_armor: Callable
var on_player_health: Callable
var on_update_drum: Callable
var on_set_info: Callable
var on_enter_tier: Callable
var on_boss_room: Callable
var on_reseed_loot: Callable
var on_apply_reward_modifiers: Callable
var on_draw_tier_paths: Callable


## The room of the run.
func arena() -> Arena:
	return on_arena.call()


## The hero.
func hero() -> Hero:
	return on_hero.call()


func waves() -> WaveDirector:
	return on_waves.call()


## Rules §8ц: the house's memory; null with none.
func house() -> HouseMemory:
	return on_house.call()


## Rules §8а: the plan of the tier under way; null with no run.
func plan() -> TierPlan:
	return on_plan.call()


## The tier's plan laid anew (the neighbours' tour's).
func set_plan(tier_plan: TierPlan) -> void:
	on_set_plan.call(tier_plan)


## `role`'s scene of the run; null with none.
func scene(role: StringName) -> PackedScene:
	return on_scene.call(role)


## `role`'s scene of the run, loaded from `path` the first time asked; null with no such file.
func warm(role: StringName, path: String) -> PackedScene:
	return on_warm.call(role, path)


## The run's state set (the director's set_state).
func to_state(state: LIVE.State) -> void:
	on_to_state.call(state)


## The room in progress as room_started tells it (a copy).
func room_info() -> RoomInfo:
	return on_room_info.call()


## Rules §8л.1: the purchases laid on the knobs.
func lay_meta() -> void:
	on_lay_meta.call()


## The run's room in progress entered (`fight`: its waves at once).
func enter_room(fight: bool) -> void:
	on_enter_room.call(fight)


func refill_armor() -> void:
	on_refill_armor.call()


## The hero's health; null with none.
func player_health() -> Health:
	return on_player_health.call()


func update_drum() -> void:
	on_update_drum.call()


## The room's info as the director keeps it.
func set_info(info: RoomInfo) -> void:
	on_set_info.call(info)


## Rules §8с.1: `tier`'s stairs (with `at_boss` its boss's room).
func enter_tier(tier: int, at_boss: bool) -> void:
	on_enter_tier.call(tier, at_boss)


## The boss's room of the tier's plan.
func boss_room() -> int:
	return on_boss_room.call()


func reseed_loot() -> void:
	on_reseed_loot.call()


func apply_reward_modifiers() -> void:
	on_apply_reward_modifiers.call()


## `tier`'s paths drawn.
func draw_tier_paths(tier: int) -> void:
	on_draw_tier_paths.call(tier)
