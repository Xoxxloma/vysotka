## What a state of the live run (RunLive.State) lets the hero and his drum do - a row of RunLive's states' table
## (docs/engineering.md §14 П4): the director and its services read these fields and name no state for it.
## No class_name: preload("res://run/state_def.gd").
extends RefCounted

## The drum of a state: off; on, whoever stands (a fight between its waves); on while somebody stands to hit.
enum DrumWork { OFF, ON, WITH_FOES }

## The hero answers the player.
var acts: bool = false
## No fight here: the hero stands and walks calm.
var calm: bool = false
var drum: DrumWork = DrumWork.OFF


func _init(p_acts: bool = false, p_calm: bool = false, p_drum: DrumWork = DrumWork.OFF) -> void:
	acts = p_acts
	calm = p_calm
	drum = p_drum


## The drum works with `foes` alive in the room.
func drum_works(foes: int) -> bool:
	return drum == DrumWork.ON or drum == DrumWork.WITH_FOES and foes > 0
