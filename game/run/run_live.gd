## The live run as the run's parts see it (engineering §1.1, §1.2): its state, its RunState and the signals they
## listen to. RunDirector extends it; a decree, the house's voice and the teacher's tasks keep this, not the director.
## No class_name: preload("res://run/run_live.gd").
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
