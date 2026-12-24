## The live run as the run's parts see it (engineering §1.1, §1.2): its state, its RunState, the signals they
## listen to, what the run's log reads of it and the answers the run's services share (their ports read them here).
## RunDirector extends it; a decree, the house's voice, the teacher's tasks, the log and the services keep this, not
## the director. A stand-in director (a test's) extends it too: what it does not answer, the defaults here say - no
## room, no summary, no roof, no Host. No class_name:
## preload("res://run/run_live.gd").
extends Node

## The run's state changed (set_state).
signal state_changed(state: State)
## The heir emits the signals below (RunDirector).
## A room begins: its place, kind, layout and marks (RoomInfo, a copy of its own).
@warning_ignore("unused_signal")
signal room_started(info: RoomInfo)
## Rules §8б.9: the choice answered - `id` into `chamber` (0..6) in place of
## `replaced` (ModuleDb.NONE for an empty one); `id` empty and `chamber` -1
## for «В ЛОМ».
@warning_ignore("unused_signal")
signal augment_taken(id: StringName, offered: Array[StringName], chamber: int, replaced: StringName)
## The run asks the player (docs/engineering.md §14 П11): the interface shows it on the screen of its kind (ui/screens.gd)
## or it passes by at once.
@warning_ignore("unused_signal")
signal offer_due(offer: Offer)

## Rules §8яю.2: a tier's alarm changed in the save - by a win over its boss, by a death (AlarmChange).
@warning_ignore("unused_signal")
signal alarm_changed(change: AlarmChange)

## CHOOSE (§8б.13): a screen of cards, the game standing still.
## BASEMENT (rules §8з): the run's start in the basement, its door to the tier's first room, the three's screens of the
## lasting purchases (§8л.5).
## HALL (rules §8н.7): the hall between the shelter and room 1, a new game's first run - no fight, the way on opens
## when its board's line has passed.
## LESSON (rules §8яяв): a room of the class before the hall - the hero acts as in a fight, no wave, no tier.
enum State { IDLE, FIGHT, CLEARED, INSTALL, DEAD, VICTORY, CHOOSE, BASEMENT, HALL, LESSON }

const STATE_DEF := preload("res://run/state_def.gd")
## What each state lets the hero and the drum do; one not here lets nothing (its screen has the game).
static var states_table: Dictionary[int, STATE_DEF] = {
	State.FIGHT: STATE_DEF.new(true, false, STATE_DEF.DrumWork.ON),
	State.CLEARED: STATE_DEF.new(true),
	State.BASEMENT: STATE_DEF.new(true, true),
	State.HALL: STATE_DEF.new(true, true),
	State.LESSON: STATE_DEF.new(true, false, STATE_DEF.DrumWork.WITH_FOES),
}

var state: State = State.IDLE
var run: RunState


## What state `of_state` lets the hero and the drum do.
static func state_def(of_state: int) -> STATE_DEF:
	return states_table.get(of_state, STATE_DEF.new())


# --- what the run's services ask of the live run (their ports read these); the heir answers -----------------------

## The run's state set: the heir's step of it (the hero's control and calm by it); here the state and state_changed.
func set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	state_changed.emit(state)


## The heir's own knob `key` now (its TUNING's default); none here - 0.
func tuned(_key: StringName) -> float:
	return 0.0


## The type of the room in progress (TierPlan.*, Tiers.STAIRWAY); empty with no run.
func room_type() -> StringName:
	return &""


## Rules §8б: the rewards of a tier hold for this run.
func rewards_on() -> bool:
	return false


## Rules §8с.1: the tier the run is on; 0 with no run.
func tier_number() -> int:
	return 0


## Rules §8с.1: the level whose boss ends the run.
func last_tier() -> int:
	return 0


## The run has a drum and it is on.
func has_drum() -> bool:
	return false


## Rules §8з: the run is in its basement (its screens over it too).
func in_basement() -> bool:
	return false


## Rules §8л.10: the active augmentations this run may draw, fixed at the shelter's door (the heir's
## purchases); empty - none fixed, all of them (the finds' cards, FindLook).
func run_augment_pool() -> Array[StringName]:
	return []


## §8яю.2: tier `tier`'s alarm this run is on - fixed at the shelter's door, before it the save's; none with no run.
func tier_alarm(tier: int) -> TierAlarm:
	if run != null and run.alarms.has(tier):
		return run.alarms[tier]
	var out := TierAlarm.new()
	out.tier = tier
	return out


# --- what the run's log reads (RunLog); the heir answers --------------------------------------------------------

## The room in progress as room_started told it (a copy); null before the first.
func room_info() -> RoomInfo:
	return null


## What the end screens show (the run's numbers); null - none.
func summary() -> RunSummary:
	return null


## The elites still ahead on the tier (§8ш.3).
func elites_ahead() -> int:
	return 0


## Rules §8ц.5: the house's answers to the run (kind:what).
func house_answers() -> Array[String]:
	return []


## §8ям: the decree of the room in progress, &"" none.
func decree_id() -> StringName:
	return &""


## §8ям.5: where decree_counters() reads the room's decree's counters (the heir sets it, as RunDirector.stats_source
## is set); none - empty.
var decree_counters_source: Callable = Callable()


## §8ям.5: what the record keeps of the room's decree (Decree.counters: name -> number, the live one, kept past its
## end); empty - none. The run's log writes it.
func decree_counters() -> Dictionary:
	return decree_counters_source.call() if decree_counters_source.is_valid() else {}


## §8ф, §8х: how the roof ended; "" when it did not.
func roof_end() -> StringName:
	return &""


## The roof's core (a HouseCore), null off the roof.
func house_core() -> Actor:
	return null


## §8яе: the Host's arena now, and the Host (a Host; null outside it or before he stands).
func in_host_arena() -> bool:
	return false


func host() -> Actor:
	return null


## §8л.13, §8м.3: what a rest room has open now - «Перемена» (&"swap"), «Перестановка» (&"reorder"), both or none.
func rest_open() -> Array[StringName]:
	return []


## E in a rest room: what is open there offered (offer_due); true - a screen took it.
func ask_rest() -> bool:
	return false


## The upgrades the run has taken (id -> level).
func taken_upgrades() -> Dictionary[StringName, int]:
	return {}


## Rules §8яу.5-6: the augmentations on offer drawn overclocked.
func offered_overclocked() -> Array[StringName]:
	return []
