## The live run as the run's parts see it (engineering §1.1, §1.2): its state, its RunState, the signals they
## listen to and what the run's log reads of it. RunDirector extends it; a decree, the house's voice, the teacher's
## tasks and the log keep this, not the director. A stand-in director (a test's) extends it too: what it does not
## answer, the defaults here say - no room, no summary, no roof, no Host. No class_name:
## preload("res://run/run_live.gd").
extends Node

## The heir emits the signals (RunDirector).
@warning_ignore("unused_signal")
signal state_changed(state: State)
## A room begins. Keys of `info`: level, room (both from 1), rooms (in a level),
## levels, fight (false for a rest), kind (&"fight" / &"rest"), choice (the room
## behind the two doors), layout (the id of its RoomLayout), waves (how many).
@warning_ignore("unused_signal")
signal room_started(info: Dictionary)
## Rules §8б.9: the choice answered - `id` into `chamber` (0..6) in place of
## `replaced` (ModuleDb.NONE for an empty one); `id` empty and `chamber` -1
## for «В ЛОМ».
@warning_ignore("unused_signal")
signal augment_taken(id: StringName, offered: Array[StringName], chamber: int, replaced: StringName)

## PREPARE (§8а.14а): the screen before the climb, before the first room.
## CHOOSE (§8б.13): a screen of cards, the game standing still.
## BASEMENT (rules §8з): the run's start in the basement, its door to the tier's first room, the purchases before
## the climb in a talk to the engineer and the doctor (§8и.5).
## HALL (rules §8н.7): the hall between the shelter and room 1, a new game's first run - no fight, the way on opens
## when its board's line has passed.
enum State { IDLE, FIGHT, CLEARED, INSTALL, DEAD, VICTORY, PREPARE, CHOOSE, BASEMENT, HALL }

var state: State = State.IDLE
var run: RunState


## Rules §8л.10: the active augmentations this run may draw, fixed at the shelter's door (the heir's
## purchases); empty - none fixed, all of them (the finds' cards, FindLook).
func run_augment_pool() -> Array[StringName]:
	return []


# --- what the run's log reads (RunLog); the heir answers --------------------------------------------------------

## The room in progress as room_started told it; empty before the first.
func room_info() -> Dictionary:
	return {}


## What the end screens show (the run's numbers); empty - none.
func summary() -> Dictionary:
	return {}


## The elites still ahead on the tier (§8ш.3).
func elites_ahead() -> int:
	return 0


## Rules §8ц.5: the house's answers to the run (kind:what).
func house_answers() -> Array[String]:
	return []


## §8ям: the decree of the room in progress (a Decree), null for none.
func decree() -> Node:
	return null


## §8ф, §8х: how the roof ended; "" when it did not.
func roof_end() -> StringName:
	return &""


## The roof's core (a HouseCore), null off the roof.
func house_core() -> Node3D:
	return null


## §8яе: the Host's arena now, and the Host (a Host; null outside it or before he stands).
func in_host_arena() -> bool:
	return false


func host() -> Node3D:
	return null


## The upgrades the run has taken (id -> level).
func taken_upgrades() -> Dictionary[StringName, int]:
	return {}


## Rules §8яу.5-6: the augmentations on offer drawn overclocked.
func offered_overclocked() -> Array[StringName]:
	return []
