## What the residents' events reach of the run (docs/engineering.md §14 П1): the live run, the scene's things, the
## director's answers and the neighbours' asks - the room's info, its doors, the event set for it -, and the port of the
## residents' deals (ResidentPort), its things filled anew for every deal. The run's assembly (services.gd) fills it as
## it makes the service (the scene's things asked as they are: they come with setup); the service names no director and
## no neighbour. No class_name: preload("res://run/director/events_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")
const DEALS := preload("res://run/residents/resident_port.gd")

## The live run (its state and RunState).
var live: LIVE
## The run's scene (its things asked as they are when asked).
var scene: SCENE
## What a resident's deal reaches of the run: its calls filled by the assembly and the service, its things by deals_now().
var deals := DEALS.new()
## The answers to the calls below (each the call of the same name).
var on_open_doors: Callable
var on_take_next_event: Callable
var on_told_room: Callable
var on_player_health: Callable
var on_update_drum: Callable
var on_run_perks: Callable
var on_run_pool: Callable


## The deals' port with the run's things as they are now.
func deals_now() -> DEALS:
	deals.run = live.run
	deals.plan = plan()
	deals.arena = arena()
	deals.hero = hero()
	deals.health = on_player_health.call()
	deals.waves = waves()
	deals.drum = scene.drum()
	deals.enemy_scenes = scene.enemy_scenes
	deals.perks = on_run_perks.call()
	deals.pool = on_run_pool.call()
	return deals


## The room of the run (rebuilt in place room by room).
func arena() -> Arena:
	return scene.arena()


func hero() -> Hero:
	return scene.hero()


## Rules §8а: the plan of the tier under way; null with none.
func plan() -> TierPlan:
	return scene.plan()


func waves() -> WaveDirector:
	return scene.waves()


## The run's state now (the director's set_state: the hero's control, the drum's fight flag, state_changed).
func to_state(state: LIVE.State) -> void:
	live.set_state(state)


## The type of the room in progress (TierPlan.*); empty with no run.
func room_type() -> StringName:
	return live.room_type()


## The cleared room's doors open, each with where it leads.
func open_doors() -> void:
	on_open_doors.call()


## §8ш: the event the next event room has (tests, F1), taken - &"" when none was set (drawn then).
func take_next_event() -> StringName:
	return on_take_next_event.call()


## The room in progress as it was told (its own RoomInfo: the event writes its event and board's line in); null
## before the first.
func told_room() -> RoomInfo:
	return on_told_room.call()


## The drum told of the fight now.
func update_drum() -> void:
	on_update_drum.call()
