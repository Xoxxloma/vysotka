## What the run's rooms reach of the run (docs/engineering.md §14 П1): the live run, its scene and the director's
## answers - the run's state, its knobs, the room's type, the decree's steps, the doors', the hero's health and armour,
## what a room left takes with it, a boss's room. The director fills it as it makes the service; the service names no
## director and no neighbour. No class_name: preload("res://run/director/rooms_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

## The live run (its state and RunState); the warm-ups are laid under it.
var live: LIVE
var scene: SCENE
## The director's answers to the calls below (each the call of the same name).
var on_to_state: Callable
var on_tuned: Callable
var on_room_type: Callable
var on_rewards_on: Callable
var on_last_tier: Callable
var on_house_guard: Callable
var on_open_doors: Callable
var on_decree: Callable
var on_end_decree: Callable
var on_decree_for: Callable
var on_make_decree: Callable
var on_begin_decree: Callable
var on_announce_intruder: Callable
var on_draw_tier_paths: Callable
var on_clear_forks: Callable
var on_player_health: Callable
var on_refill_armor: Callable
var on_update_drum: Callable
var on_drop_rewards: Callable
var on_drop_upgrades: Callable
var on_drop_augments: Callable
var on_drop_resident: Callable
var on_drop_pickups: Callable
var on_new_room: Callable
var on_reseed_loot: Callable
var on_apply_reward_modifiers: Callable
var on_open_boss_room: Callable
var on_event_room: Callable
var on_event_id: Callable


## The run's state now (the director's set_state: the hero's control, the drum's flag, state_changed).
func to_state(state: LIVE.State) -> void:
	on_to_state.call(state)


## The director's own knob (its TUNING) now.
func tuned(key: StringName) -> float:
	return on_tuned.call(key)


## The type of the room in progress (TierPlan.*); empty with no run.
func room_type() -> StringName:
	return on_room_type.call()


## Rules §8б: the rewards of the tier hold for this run.
func rewards_on() -> bool:
	return on_rewards_on.call()


## Rules §8с.1: the level whose boss ends the run.
func last_tier() -> int:
	return on_last_tier.call()


## §8ц.3: the house's guard of the run (a role, &"" none).
func house_guard() -> StringName:
	return on_house_guard.call()


## The cleared room's doors open, each with where it leads.
func open_doors() -> void:
	on_open_doors.call()


## Rules §8ям: the decree of the room (null none); the room before's ended; `id`'s made for the room (`slot` of `type`
## names it), begun once the room is built.
func decree() -> Decree:
	return on_decree.call()


func end_decree() -> void:
	on_end_decree.call()


func decree_for(slot: Dictionary, type: StringName) -> StringName:
	return on_decree_for.call(slot, type)


func make_decree(id: StringName) -> void:
	on_make_decree.call(id)


func begin_decree() -> void:
	on_begin_decree.call()


## Rules §8е.2: the room's boards say the hero came in.
func announce_intruder() -> void:
	on_announce_intruder.call()


## Rules §8яв.2г: tier `tier`'s first path drawn; the fork's edits none.
func draw_tier_paths(tier: int) -> void:
	on_draw_tier_paths.call(tier)


func clear_forks() -> void:
	on_clear_forks.call()


## The hero's health (null with none); his armour full (§8м.2).
func player_health() -> Health:
	return on_player_health.call()


func refill_armor() -> void:
	on_refill_armor.call()


## The drum works while there is somebody to use it on.
func update_drum() -> void:
	on_update_drum.call()


## What the room before left lying goes with it: the rewards, the upgrades, the augmentations, the resident, the finds;
## the rewards' count of a room anew.
func drop_rewards() -> void:
	on_drop_rewards.call()


func drop_upgrades() -> void:
	on_drop_upgrades.call()


func drop_augments() -> void:
	on_drop_augments.call()


func drop_resident() -> void:
	on_drop_resident.call()


func drop_pickups() -> void:
	on_drop_pickups.call()


func new_room() -> void:
	on_new_room.call()


## The finds' draws of the room by its seed.
func reseed_loot() -> void:
	on_reseed_loot.call()


## §8ш.3: the lasting rewards' knobs laid again (the off-shift's fists gone).
func apply_reward_modifiers() -> void:
	on_apply_reward_modifiers.call()


## Rules §8о, §8у: the boss's room of the room starting (`boss`), its own script; null - no boss's room.
func open_boss_room(boss: bool) -> BossRoom:
	return on_open_boss_room.call(boss)


## §8яп.2: the event room's own small place; §8ш.7: the event of the room (&"" none).
func event_room() -> StringName:
	return on_event_room.call()


func event_id() -> StringName:
	return on_event_id.call()
