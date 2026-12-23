## The run's scene (RunContext): the director's neighbours, the enemies' scenes, the tier's plan and the house's count,
## typed. Empty till the director fills it; the run's services read it as it is when asked and it holds none of them,
## so a director gone takes it and its services with it.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")


func test_a_new_context_is_empty() -> bool:
	var ctx := RunContext.new()
	for name: String in ["arena", "hero", "waves", "drum", "house", "plan"]:
		check(ctx.get(name) == null, "%s: none before the director gives it" % name)
	check(ctx.enemy_scenes.is_empty(), "no enemies' scenes before setup")
	return true


## What it is given it gives back as it was, by type.
func test_it_holds_its_neighbours() -> bool:
	var ctx := RunContext.new()
	var arena := add_node(Arena.new()) as Arena
	var hero := add_node(HeroStub.new()) as Hero
	var waves := add_node(WaveDirector.new()) as WaveDirector
	ctx.arena = arena
	ctx.hero = hero
	ctx.waves = waves
	check(ctx.arena == arena and ctx.hero == hero and ctx.waves == waves, "the room, the hero, the waves as given")
	check(ctx.drum == null, "no drum: a run without one")
	return true


## The services see the scene as it is when they ask: a room given after the director was made is theirs; a room gone
## is none to them (null, not a freed object).
func test_the_services_see_the_scene_as_it_is() -> bool:
	var director := RunDirector.new()
	var arena := Arena.new()
	director.ctx.arena = arena
	check(director.services.scene.arena() == arena, "the room setup gave, after the services were made")
	arena.free()
	check(director.services.scene.arena() == null, "a room gone: none")
	director.free()
	return true


## A director gone lets its scene and its services go: the services' scene reads the context and the context holds no
## service - no cycle of references.
func test_a_freed_director_lets_its_scene_and_services_go() -> bool:
	var director := RunDirector.new()
	var scene_gone: WeakRef = weakref(director.ctx)
	var services_gone: WeakRef = weakref(director.services)
	director.free()
	check(scene_gone.get_ref() == null, "the scene freed with the director")
	check(services_gone.get_ref() == null, "the services freed with the director")
	return true


## A director gone takes its subscriptions to Events with it: nothing of it is left on the bus. A lambda with no
## `self` in it is never taken off (the core's card was one: one more on roof_core_fell with every director).
func test_a_freed_director_leaves_nothing_on_events() -> bool:
	var before := _events_connections()
	var director := RunDirector.new()
	add_node(director)
	await frames()
	director.free()
	check_eq(_events_connections(), before, "the connections to Events as before the director")
	return true


func _events_connections() -> int:
	var count := 0
	for info: Dictionary in Events.get_signal_list():
		var signal_name: StringName = info["name"]
		count += Events.get_signal_connection_list(signal_name).size()
	return count
