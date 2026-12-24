## A boss's fight leading its own music (§13.11): how dull and how loud its track is now, a jump to a place in it, its
## sudden end. The boss's room holds one (BossRoom.music) and hands it to the music with the room (RoomInfo.lead);
## MusicDirector reads it while that room's fight goes, so whatever ends the fight lets the music go.
class_name MusicLead
extends RefCounted

## The track is to go on from its second `at`.
signal sought(at: float)
## The track breaks off at once: silence till the room's end.
signal cut

## A cut this high takes nothing away.
const OPEN_HZ := 20000.0

## Everything above it (Hz) taken from the track, and how much louder it is (dB).
var hz: float = OPEN_HZ
var gain_db: float = 0.0


func seek(at: float) -> void:
	sought.emit(at)


func stop() -> void:
	cut.emit()
