## The run's context (RunContext, plan §2.4): what a director's parts share - its neighbours and its parts, typed.
## Empty till the director fills it; a part that keeps it does not keep it past its own life.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")


func test_a_new_context_is_empty() -> bool:
	var ctx := RunContext.new()
	for name: String in ["arena", "hero", "waves", "drum", "rooms", "bosses", "f1", "doors", "rewards", "purchases",
			"decrees", "talks", "events", "fight", "endings"]:
		check(ctx.get(name) == null, "%s: none before the director gives it" % name)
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


## A part (a Node) holding the context while the context holds the part: freeing the part lets the context go -
## no cycle of references.
func test_a_part_holding_it_lets_it_go() -> bool:
	var director := RunDirector.new()
	var part := RunContext.DecreesPart.new(director)
	var ctx := RunContext.new()
	ctx.decrees = part
	part.set_meta(&"ctx", ctx)
	var gone: WeakRef = weakref(ctx)
	ctx = null
	check(gone.get_ref() != null, "held by its part")
	part.free()
	director.free()
	check(gone.get_ref() == null, "freed with the part")
	return true
