## What the residents' events reach of the run (docs/engineering.md §14 П1): the live run, the scene's things, the
## director's answers and the neighbours' asks - the room's info, a heal, the hero's health, armour and psychosis, a
## note from reality, the draws and choices of upgrades and augmentations, the pools fixed at the shelter's door, the
## swap and the reorder of a deal. The director fills it as it makes the service (the scene's things asked as they
## are: they come with setup); the service names no director and no neighbour.
## No class_name: preload("res://run/director/events_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")

## The live run (its state and RunState).
var live: LIVE
## The answers to the calls below (each the call of the same name).
var on_arena: Callable
var on_hero: Callable
var on_drum: Callable
var on_plan: Callable
var on_waves: Callable
var on_enemy_scene: Callable
var on_to_state: Callable
var on_room_type: Callable
var on_open_doors: Callable
var on_take_next_event: Callable
var on_told_room: Callable
var on_add_scrap: Callable
var on_heal_told: Callable
var on_player_health: Callable
var on_refill_armor: Callable
var on_update_drum: Callable
var on_add_psychosis_flat: Callable
var on_drop_reality_note: Callable
var on_grant_upgrade: Callable
var on_swap_choices: Callable
var on_next_upgrade_draw: Callable
var on_next_augment_draw: Callable
var on_roll_levels: Callable
var on_open_upgrade_choice: Callable
var on_open_augment_choice: Callable
var on_overclock_chance: Callable
var on_apply_reward_modifiers: Callable
var on_run_perks: Callable
var on_run_pool: Callable
var on_open_moonshine_swap: Callable
var on_set_free_reorder: Callable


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


func waves() -> WaveDirector:
	return on_waves.call()


## The run's scene of the enemy `role`; null with none.
func enemy_scene(role: StringName) -> PackedScene:
	return on_enemy_scene.call(role)


## The run's state now (the director's set_state: the hero's control, the drum's fight flag, state_changed).
func to_state(state: LIVE.State) -> void:
	on_to_state.call(state)


## The type of the room in progress (TierPlan.*); empty with no run.
func room_type() -> StringName:
	return on_room_type.call()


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


## Scrap to the run and to the meta (reward/scavenger's share added).
func add_scrap(amount: int) -> void:
	on_add_scrap.call(amount)


## The hero healed by `amount`, the health he gained.
func heal_told(amount: float) -> float:
	return on_heal_told.call(amount)


## The hero's health; null with none.
func player_health() -> Health:
	return on_player_health.call()


## Rules §8м.2: «Броня» full.
func refill_armor() -> void:
	on_refill_armor.call()


## The drum told of the fight now.
func update_drum() -> void:
	on_update_drum.call()


## The loop's psychosis up by `amount`.
func add_psychosis_flat(amount: float) -> void:
	on_add_psychosis_flat.call(amount)


## §8ч.6: a note from reality at the hero, at once.
func drop_reality_note() -> void:
	on_drop_reality_note.call()


## Upgrade `id` given with no choice (a level up of a held one).
func grant_upgrade(id: StringName) -> void:
	on_grant_upgrade.call(id)


## What «Перемена» may give up: the upgrades taken.
func swap_choices() -> Array[StringName]:
	return on_swap_choices.call()


## The number of the room's next draw of upgrades, counted.
func next_upgrade_draw() -> int:
	return on_next_upgrade_draw.call()


## The number of the next draw of augmentations, counted.
func next_augment_draw() -> int:
	return on_next_augment_draw.call()


## The cards' levels of a choice of `ids` (a risk's step, «Допуск»).
func roll_levels(ids: Array[StringName]) -> void:
	on_roll_levels.call(ids)


## Rules §8б.13: the choice of upgrades `ids` opened, the game standing still (no card opened it).
func open_upgrade_choice(ids: Array[StringName]) -> void:
	on_open_upgrade_choice.call(ids)


## Rules §8б.7: the choice of augmentations `ids` opened (`hot` overclocked, `swap` the storekeeper's exchange).
func open_augment_choice(ids: Array[StringName], hot: Array[StringName], swap: bool) -> void:
	on_open_augment_choice.call(ids, hot, swap)


## Rules §8яу.5: the chance a card of an augmentations' choice in the room now comes overclocked.
func overclock_chance() -> float:
	return on_overclock_chance.call()


## The run's lasting rewards on the knobs again.
func apply_reward_modifiers() -> void:
	on_apply_reward_modifiers.call()


## Rules §8л.12: the teacher's perks in the run's pool of upgrades.
func run_perks() -> Array[StringName]:
	return on_run_perks.call()


## Rules §8л.10: the active augmentations the run may draw.
func run_pool() -> Array[StringName]:
	return on_run_pool.call()


## The moonshiner's swap open in this room.
func open_moonshine_swap() -> void:
	on_open_moonshine_swap.call()


## §8ш.3: the off-shift's reorder open in his room, free (`on`); his room left, gone with it (not `on`).
func set_free_reorder(on: bool) -> void:
	on_set_free_reorder.call(on)
