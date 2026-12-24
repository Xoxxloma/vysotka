## What F1's starts of a run reach of the run (docs/engineering.md §14 П1): the live run, the scene's things (asked as
## they are: setup() lays them after the director is made), the director's answers and the neighbours' commands of a
## start - the room's info, the tier entered, the drum's state. The run's assembly (services.gd)
## fills it as it makes the service; the service names no director and no neighbour.
## No class_name: preload("res://run/director/f1_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

## The live run (its state and RunState).
var live: LIVE
## The run's scene (its things asked as they are when asked).
var scene: SCENE
## The calls below, each the call of the same name: the director's answers,
var on_lay_meta: Callable
var on_enter_room: Callable
## the neighbours' commands.
var on_refill_armor: Callable
var on_player_health: Callable
var on_update_drum: Callable
var on_set_info: Callable
var on_enter_tier: Callable
var on_boss_room: Callable
var on_apply_reward_modifiers: Callable
var on_draw_tier_paths: Callable
var on_end_terms: Callable


## The room of the run.
func arena() -> Arena:
	return scene.arena()


## The hero.
func hero() -> Hero:
	return scene.hero()


func waves() -> WaveDirector:
	return scene.waves()


## Rules §8ц: the house's memory; null with none.
func house() -> HouseMemory:
	return scene.house()


## Rules §8а: the plan of the tier under way; null with no run.
func plan() -> TierPlan:
	return scene.plan()


## The tier's plan laid anew (the neighbours' tour's).
func set_plan(tier_plan: TierPlan) -> void:
	scene.set_plan(tier_plan)


## `role`'s scene of the run; null with none.
func enemy_scene(role: StringName) -> PackedScene:
	return scene.enemy_scenes.get(role)


## `role`'s scene of the run, loaded from `path` the first time asked; null with no such file.
func warm(role: StringName, path: String) -> PackedScene:
	return scene.warm(role, path)


## The run's state set (the director's set_state).
func to_state(state: LIVE.State) -> void:
	live.set_state(state)


## The room in progress as room_started tells it (a copy).
func room_info() -> RoomInfo:
	return live.room_info()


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


func apply_reward_modifiers() -> void:
	on_apply_reward_modifiers.call()


## The residents' deals' terms ended with the tour's tier.
func end_terms(goes_on: bool) -> void:
	on_end_terms.call(goes_on)


## `tier`'s paths drawn.
func draw_tier_paths(tier: int) -> void:
	on_draw_tier_paths.call(tier)
