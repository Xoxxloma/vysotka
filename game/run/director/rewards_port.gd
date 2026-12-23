## What a room's rewards reach of the run (docs/engineering.md §14 П1): the live run, the scene's things, the
## director's answers and the neighbours' asks - the scrap banked, a heal, the hero's health, the pools fixed at the
## shelter's door, the drop's point, the chambers an exchange takes. The director fills it as it makes the service
## (the scene's things asked as they are: they come with setup); the service names no director and no neighbour.
## No class_name: preload("res://run/director/rewards_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const TEACHER := preload("res://run/teacher_run.gd")

## The live run (its state, RunState, the decree's id).
var live: LIVE
## Rules §8с.12: a thing lies this far off a belt or a press's plate at least, m (the director's).
var machine_clear: float = 0.0
## §8яяа.2: the room type of an easter's way out - its choice a level higher, as the stairs'.
var easter_exit: StringName = &""
## The answers to the calls below (each the call of the same name).
var on_arena: Callable
var on_hero: Callable
var on_drum: Callable
var on_plan: Callable
var on_to_state: Callable
var on_room_type: Callable
var on_has_drum: Callable
var on_teacher: Callable
var on_add_scrap: Callable
var on_heal: Callable
var on_player_health: Callable
var on_run_perks: Callable
var on_run_pool: Callable
var on_rerolls_used: Callable
var on_drop_point: Callable
var on_chambers_held: Callable


## The room of the run (rebuilt in place room by room).
func arena() -> Arena:
	return on_arena.call()


func hero() -> Hero:
	return on_hero.call()


## The run's drum; null - a run with no drum.
func drum() -> DrumController:
	return on_drum.call()


## Rules §8а: the plan of the tier under way; null with none.
func plan() -> TierPlan:
	return on_plan.call()


## The run's state now (the director's set_state: the hero's control, the drum's fight flag, state_changed).
func to_state(state: LIVE.State) -> void:
	on_to_state.call(state)


## The type of the room in progress (TierPlan.*); empty with no run.
func room_type() -> StringName:
	return on_room_type.call()


## The run has a drum and `drum/enabled` is on.
func has_drum() -> bool:
	return on_has_drum.call()


## Rules §8л.12-13: the teacher's notebook of the run; null before setup.
func teacher() -> TEACHER:
	return on_teacher.call()


## Scrap to the run and to the meta (reward/scavenger's share added).
func add_scrap(amount: int) -> void:
	on_add_scrap.call(amount)


## The hero healed by `amount` (the room's heal, its words).
func heal(amount: float) -> void:
	on_heal.call(amount)


## The hero's health; null with none.
func player_health() -> Health:
	return on_player_health.call()


## Rules §8л.12: the teacher's perks in the run's pool of upgrades (fixed at the shelter's door).
func run_perks() -> Array[StringName]:
	return on_run_perks.call()


## Rules §8л.10: the active augmentations the run may draw (fixed at the shelter's door).
func run_pool() -> Array[StringName]:
	return on_run_pool.call()


## «Переброс» (§8л): the rerolls spent this run.
func rerolls_used() -> int:
	return on_rerolls_used.call()


## Where the container of an enemy that died at `at` by `hit` lies (§8б.7).
func drop_point(at: Vector3, hit: HitInfo) -> Vector3:
	return on_drop_point.call(at, hit)


## §8ш.3: the drum's chambers holding an augmentation (the storekeeper's exchange takes one).
func chambers_held() -> Array[int]:
	return on_chambers_held.call()
