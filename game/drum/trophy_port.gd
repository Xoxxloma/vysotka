## What a trophy's effect (TrophyEffect) works with: the hero, his strong strike, where its looks go, the enemies there
## are, the room its things lie in, whether his drum holds it. Built once by the hero's trophies for all of them.
class_name TrophyPort
extends RefCounted

var hero: Hero
var strike: Strike
## The node a look that goes with the hero stands under (his drum's effects).
var stage: Node
var _held: Callable
var _room: Callable


func _init(p_hero: Hero, p_strike: Strike, p_stage: Node) -> void:
	hero = p_hero
	strike = p_strike
	stage = p_stage


## `held_of` (id) -> bool: the drum holds trophy `id`; `room_of` () -> Node: the room's node now.
func serve(held_of: Callable, room_of: Callable) -> void:
	_held = held_of
	_room = room_of


func held(id: StringName) -> bool:
	return _held.call(id)


## Where what lies in the room goes: gone with the room (Trophies._room).
func room() -> Node:
	return _room.call()


## The enemies it may strike now (alive, past their spawn).
func targets() -> Array[Actor]:
	return Shot.live_targets(stage.get_tree())


## The hero is there and alive.
func is_live() -> bool:
	return is_instance_valid(hero) and hero.is_inside_tree() and is_instance_valid(stage) and stage.is_inside_tree() \
			and hero.health != null and not hero.health.is_dead()


## The hero's own blow on an enemy, whatever it was dealt with.
func by_hero(hit: HitInfo) -> bool:
	return hit != null and is_instance_valid(hero) and hit.source == hero
