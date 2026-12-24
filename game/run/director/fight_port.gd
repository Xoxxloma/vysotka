## What the fight's bookkeeping reaches of the run (docs/engineering.md §14 П1): the live run, its scene and the
## director's answers. The run's assembly (services.gd) fills it as it makes the service; the service names no director
## and no neighbour.
## No class_name: preload("res://run/director/fight_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

## The live run (its state, RunState, room_started).
var live: LIVE
var scene: SCENE
## The director's answers to the calls below (each the call of the same name).
var on_add_scrap: Callable
var on_heal: Callable
var on_deal_fight: Callable
var on_host: Callable


## Rules §8б: the rewards of the tier hold for this run.
func rewards_on() -> bool:
	return live.rewards_on()


## Scrap to the run and to the meta.
func add_scrap(amount: int) -> void:
	on_add_scrap.call(amount)


## The hero healed by `amount`, the heal told (Events.player_healed).
func heal(amount: float) -> void:
	on_heal.call(amount)


## Rules §8яе: the Host's arena now, and the Host on his stage (null before he stands).
func host_arena() -> bool:
	return live.in_host_arena()


func host() -> Host:
	return on_host.call()


## §8ш.7: a fight of the resident's deal (the foreman's duel) under way: on fists.
func deal_fight() -> bool:
	return on_deal_fight.call()
