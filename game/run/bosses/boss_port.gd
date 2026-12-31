## What a boss's room reaches of the run (BossRoom.port, docs/engineering.md §14 П11): the room's things and the
## run's calls, filled by the director's bosses part as the room begins; a room names no director.
## No class_name: preload("res://run/bosses/boss_port.gd").
extends RefCounted

const STAGE_CUE := preload("res://core/stage_cue.gd")

var run: RunState
var arena: Arena
var waves: WaveDirector
var hero: Node3D
## The run's count of the house (§8ц; null with none).
var house: HouseMemory
## The roles' scenes the run fights with (RunDirector.setup's, a room's own warmed in).
var enemy_scenes: Dictionary[StringName, PackedScene] = {}

## The run's answers to the calls below, set by the director (each the call of the same name).
var on_warm: Callable
var on_tuned: Callable
var on_entrance: Callable
var on_seed_bodies: Callable
var on_watch_scrap: Callable
var on_pay_scrap: Callable
var on_floor_spot: Callable
var on_house_answer: Callable
var on_greeting: Callable
var on_extras: Callable
var on_raise_floor: Callable
var on_update_drum: Callable
var on_fighting: Callable
var on_clear: Callable
var on_core_down: Callable


## `role`'s scene, loaded from `path` once (RunContext.warm_scene); null none.
func warm(role: StringName, path: String) -> PackedScene:
	return on_warm.call(role, path)


## A knob of the run's.
func tuned(key: StringName) -> float:
	return on_tuned.call(key)


## An entrance called for on the stage (§8о.4, §8у.7, §8ф.5); nobody took it - it passed.
func entrance(cue: STAGE_CUE) -> void:
	on_entrance.call(cue)


## The room's bodies that take a seed seeded by the run's own stream (§7а: the same seed, the same fight).
func seed_bodies() -> void:
	on_seed_bodies.call()


## §8б.17: `boss`'s phases paid in scrap as they come; a payment now at `at` (&"fall").
func watch_scrap(boss: Actor) -> void:
	on_watch_scrap.call(boss)


func pay_scrap(at: StringName) -> void:
	on_pay_scrap.call(at)


## The free floor nearest `at` (the world) a find may lie on.
func floor_spot(at: Vector3) -> Vector3:
	return on_floor_spot.call(at)


## §8ц.2: the `key` of the run's answer of the house of `kind` (a boss's id: its answer's flag, "head", "form");
## "" none.
func house_answer(kind: StringName, key: String) -> String:
	return on_house_answer.call(kind, key)


## §8ц.9: the key of the boss's line about its last fight with the hero or its note, for a boss that greets him with no entrance
## (an entrance's call carries it: StageCue.line); &"" - its usual greeting.
func greeting() -> StringName:
	return on_greeting.call()


## §8у.14: the room's enemies besides its boss's body - alive or still to come in.
func extras() -> int:
	return on_extras.call()


## §8яа.5: the psychosis floor raised to `psychosis` (the roof's: the stage past the last tier); no drum, nothing.
func raise_floor(psychosis: float) -> void:
	on_raise_floor.call(psychosis)


## The drum told the room's state changed.
func update_drum() -> void:
	on_update_drum.call()


## The run fights in a boss's room now.
func fighting() -> bool:
	return on_fighting.call()


## The room's fight over: the room cleared, no win yet (its boss's fall ends it later: core_down).
func clear() -> void:
	on_clear.call()


## §8ф.4, §8х.10: the room's last boss down - its pass counted, the run told (the roof's two places `light`, `hatch`),
## the run won after roof/fall_sec unless held.
func core_down(light: Vector3, hatch: Vector3) -> void:
	on_core_down.call(light, hatch)
