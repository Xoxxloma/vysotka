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
var on_extras: Callable
var on_roof_waves: Callable
var on_roof_fight: Callable
var on_roof_intro: Callable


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


## §8у.14: the room's enemies besides its boss's body - alive or still to come in.
func extras() -> int:
	return on_extras.call()


## The roof's fight (§8ф), the director's still: its horde's rows; the core and its antennas (`live`: in the room's
## count now, else held for the entrance with `due` the room's waves); its entrance.
func roof_waves(rng: RandomNumberGenerator) -> Array:
	return on_roof_waves.call(rng)


func roof_fight(live: bool, due: Array[WaveDef]) -> void:
	on_roof_fight.call(live, due)


func roof_intro() -> void:
	on_roof_intro.call()
