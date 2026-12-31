## What the purchases reach of the run (docs/engineering.md §14 П1): the live run, the scene's things, the director's
## answers (the rerolls left, the teacher) and the neighbours' asks - the hero's health and armour, the start's pick,
## the room's machines, an upgrade's choice. The run's assembly (services.gd) fills it as it makes
## the service (the scene's things asked as they are: they come with setup); the service names no director and no
## neighbour.
## No class_name: preload("res://run/director/purchases_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")
const TEACHER := preload("res://run/teacher_run.gd")

## The live run (its state and RunState).
var live: LIVE
## The run's scene (its things asked as they are when asked).
var scene: SCENE
## The answers to the calls below (each the call of the same name).
var on_rerolls_left: Callable
var on_is_rest_room: Callable
var on_teacher: Callable
var on_player_health: Callable
var on_refill_armor: Callable
var on_off_machines: Callable
var on_start_pick_open: Callable
var on_take_start_pick: Callable
var on_offered_upgrades: Callable
var on_offer_upgrades: Callable
var on_roll_levels: Callable
var on_open_upgrade_choice: Callable
var on_caption_drum: Callable


## The room of the run (rebuilt in place room by room).
func arena() -> Arena:
	return scene.arena()


func hero() -> Hero:
	return scene.hero()


## The run's drum; null - a run with no drum.
func drum() -> DrumController:
	return scene.drum()


## Rules §8а: the plan of the tier under way; null with none.
func plan() -> TierPlan:
	return scene.plan()


## The run has a drum and `drum/enabled` is on.
func has_drum() -> bool:
	return live.has_drum()


## The rewards of rules §8б hold for this run.
func rewards_on() -> bool:
	return live.rewards_on()


## «Переброс» (§8л): rerolls of the choice of an upgrade left this run.
func rerolls_left() -> int:
	return on_rerolls_left.call()


## The room in progress is a rest (its heal, «Перемена», «Перестановка»).
func is_rest_room() -> bool:
	return on_is_rest_room.call()


## Rules §8л.12-13: the teacher's notebook of the run; null before setup.
func teacher() -> TEACHER:
	return on_teacher.call()


## The hero's health; null with none.
func player_health() -> Health:
	return on_player_health.call()


## Rules §8м.2: «Броня» full.
func refill_armor() -> void:
	on_refill_armor.call()


## Rules §8с.12: `at`, or the nearest point off a belt or a press's plate.
func off_machines(at: Vector3) -> Vector3:
	return on_off_machines.call(at)


## Rules §8у.13: the starting chamber's choice is open.
func start_pick_open() -> bool:
	return on_start_pick_open.call()


## Rules §8у.13: the starting chamber's choice answered with `module_id` (&"" none).
func take_start_pick(module_id: StringName) -> bool:
	return on_take_start_pick.call(module_id)


## The upgrades' choice open now; empty outside it.
func offered_upgrades() -> Array[StringName]:
	return on_offered_upgrades.call()


## The open choice's cards are `ids` now («Перебросить»).
func offer_upgrades(ids: Array[StringName]) -> void:
	on_offer_upgrades.call(ids)


## The cards' levels of a choice of `ids` (a risk's step, «Допуск»).
func roll_levels(ids: Array[StringName]) -> void:
	on_roll_levels.call(ids)


## Rules §8б.13: the choice of upgrades `ids` opened, the game standing still (no card opened it).
func open_upgrade_choice(ids: Array[StringName]) -> void:
	on_open_upgrade_choice.call(ids)


## What card `id` did to the drum's `chamber` (-1: nothing) after the card's caption.
func caption_drum(id: StringName, chamber: int) -> void:
	on_caption_drum.call(id, chamber)
