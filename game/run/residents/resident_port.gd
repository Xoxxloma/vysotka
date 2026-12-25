## What a resident's deal reaches of the run (ResidentDeal.port, docs/engineering.md §14 П1): the room's things as they
## are now and the run's calls, filled by the run's events service (run/director/events.gd) and its assembly; a deal
## names no director and no service. No class_name: preload("res://run/residents/resident_port.gd").
extends RefCounted

## The run and its things, as the deal's room stands.
var run: RunState
var plan: TierPlan
var arena: Arena
var hero: Hero
var health: Health
var waves: WaveDirector
## The run's drum; null - a run with no drum.
var drum: DrumController
var enemy_scenes: Dictionary[StringName, PackedScene] = {}
## Rules §8л.10, §8л.12: the active augmentations the run may draw, the teacher's perks in its pool of upgrades.
var pool: Array[StringName] = []
var perks: Array[StringName] = []

## The run's answers to the calls below (each the call of the same name).
var on_quiet_room: Callable
var on_open_doors: Callable
var on_start_fight: Callable
var on_after_talk: Callable
var on_told: Callable
var on_show_card: Callable
var on_board_line: Callable
var on_board_leak: Callable
var on_add_scrap: Callable
var on_heal: Callable
var on_refill_armor: Callable
var on_add_psychosis: Callable
var on_drop_reality_note: Callable
var on_grant_upgrade: Callable
var on_swap_choices: Callable
var on_open_swap: Callable
var on_set_free_reorder: Callable
var on_next_upgrade_draw: Callable
var on_next_augment_draw: Callable
var on_roll_levels: Callable
var on_open_upgrade_choice: Callable
var on_open_augment_choice: Callable
var on_overclock_chance: Callable
var on_apply_rewards: Callable
var on_choose: Callable
var on_lay_upgrade: Callable
var on_say_after_room: Callable


## The resident's room with no fight in it (his deals may start one).
func quiet_room() -> bool:
	return on_quiet_room.call()


## The room's doors open, each with where it leads.
func open_doors() -> void:
	on_open_doors.call()


## A fight of the deal's own in his room: its doors shut, he says nothing, `wave` on its way; won - the deal's
## fight_won().
func start_fight(wave: WaveDef) -> void:
	on_start_fight.call(wave)


## `then` once his line after the deal is said (at the frame's end with nobody saying it).
func after_talk(then: Callable) -> void:
	on_after_talk.call(then)


## A deal done past the choice (a won fight's): the run's event_done.
func told(deal: EventDeal) -> void:
	on_told.call(deal)


## §8ш.3: the card of upgrade `id` the deal gave, shown till closed.
func show_card(id: StringName) -> void:
	on_show_card.call(id)


## The room's boards say `text` first (§8ш.7); a leak on them now (§8ч).
func board_line(text: String) -> void:
	on_board_line.call(text)


func board_leak(text: String) -> void:
	on_board_leak.call(text)


## Scrap to the run and to the meta (reward/scavenger's share added).
func add_scrap(amount: int) -> void:
	on_add_scrap.call(amount)


## The hero healed by `amount`: the health he gained.
func heal(amount: float) -> float:
	return on_heal.call(amount)


## Rules §8м.2: «Броня» full.
func refill_armor() -> void:
	on_refill_armor.call()


## The loop's psychosis up by `amount`.
func add_psychosis(amount: float) -> void:
	on_add_psychosis.call(amount)


## §8ч.6: a note from reality at the hero, at once.
func drop_reality_note() -> void:
	on_drop_reality_note.call()


## Upgrade `id` given with no choice (a level up of a held one).
func grant_upgrade(id: StringName) -> void:
	on_grant_upgrade.call(id)


## One of `cards` (CardOffer's form, an id each) to be chosen under `title` ("": his name), the game standing still:
## `then` with its id. It is not to be left (Esc does nothing); withdrawn with the room or the run it says nothing.
## `then` may ask for one more choice: what the deal changes, it changes after its last.
func choose(cards: Array[Dictionary], then: Callable, title: String = "") -> void:
	on_choose.call(cards, then, title)


## One upgrade more on the floor with the rewards of the fighting room being cleared (ResidentDeal.fight_cleared).
func lay_upgrade() -> void:
	on_lay_upgrade.call()


## `text` as a caption once the cleared room has said its own (a fight's scrap, «ЯРУС ПРОЙДЕН» of a boss's): the last
## one asked for replaces the others on the screen.
func say_after_room(text: String) -> void:
	on_say_after_room.call(text)


## The tier's fighting rooms after this one, as the plan has them now.
func fights_ahead() -> Array[Dictionary]:
	return plan.rooms.slice(run.room).filter(func(room: Dictionary) -> bool: return Tiers.FIGHTING.has(room["type"]))


## What «Перемена» may give up: the upgrades taken; the swap of one open in this room.
func swap_choices() -> Array[StringName]:
	return on_swap_choices.call()


func open_swap() -> void:
	on_open_swap.call()


## §8ш.3: a free reorder of the drum's chambers (`on`), its circle offered; gone with his room (not `on`).
func set_free_reorder(on: bool) -> void:
	on_set_free_reorder.call(on)


## The generator of the room's next draw of upgrades / of augmentations (each draw its own).
func upgrade_rng() -> RandomNumberGenerator:
	var number: int = on_next_upgrade_draw.call()
	return run.rng(RunState.STREAM_UPGRADE + 50 + number)


func augment_rng() -> RandomNumberGenerator:
	var number: int = on_next_augment_draw.call()
	return run.rng(RunState.STREAM_AUGMENT + 50 + number)


## Rules §8б.13: the choice of upgrades `ids` opened with their levels rolled; nothing with none.
func offer_upgrades(ids: Array[StringName]) -> void:
	if ids.is_empty():
		return
	on_roll_levels.call(ids)
	on_open_upgrade_choice.call(ids)


## Rules §8б.7: the choice of augmentations `ids` opened (`hot` overclocked, `swap` into a chamber holding one, nothing
## for the old one); nothing with none.
func offer_augments(ids: Array[StringName], hot: Array[StringName], swap: bool) -> void:
	if not ids.is_empty() and drum != null:
		on_open_augment_choice.call(ids, hot, swap)


## Rules §8яу.5: the chance a card of an augmentations' choice comes overclocked.
func overclock_chance() -> float:
	return on_overclock_chance.call()


## The run's lasting rewards on the knobs again.
func apply_rewards() -> void:
	on_apply_rewards.call()
