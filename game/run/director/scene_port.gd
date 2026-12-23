## The run's scene as the run's services see it (docs/engineering.md §14 П1): the room, the hero, the waves, the drum,
## the tier's plan, the house's count and the enemies' scenes. The run's assembly (services.gd) fills it as it makes the
## services; each answer reads the scene as it is when asked (setup() and bind_drum() come later). The services name no
## director. No class_name: preload("res://run/director/scene_port.gd").
extends RefCounted

## The director's answers to the calls below (each the call of the same name).
var on_arena: Callable
var on_hero: Callable
var on_waves: Callable
var on_drum: Callable
var on_plan: Callable
var on_set_plan: Callable
var on_house: Callable
var on_enemy_scenes: Callable
var on_warm: Callable
## The run's enemies' scenes by role (the registry's, setup's own over them), as setup() left them.
var enemy_scenes: Dictionary[StringName, PackedScene]:
	get:
		return on_enemy_scenes.call()
## The tier boss's role among them (her room's build, never warmed with the rest).
var boss_role: StringName


## The room of the run (the director's setup()); it is rebuilt in place room by room.
func arena() -> Arena:
	return on_arena.call()


## The hero: the game's Player, a test's HeroStub.
func hero() -> Hero:
	return on_hero.call()


func waves() -> WaveDirector:
	return on_waves.call()


## The run's drum; null - a run with no drum, everything about it left out.
func drum() -> DrumController:
	return on_drum.call()


## Rules §8а: the plan of the tier under way; null with no run.
func plan() -> TierPlan:
	return on_plan.call()


## Rules §8с.1: a tier's plan laid as the run goes on to it.
func set_plan(plan_now: TierPlan) -> void:
	on_set_plan.call(plan_now)


## Rules §8ц: the house's memory of the runs; null with none.
func house() -> HouseMemory:
	return on_house.call()


## `role`'s scene of the run, loaded from `path` the first time asked (a boss's room, the Host's studio); null with
## no such file.
func warm(role: StringName, path: String) -> PackedScene:
	return on_warm.call(role, path)
