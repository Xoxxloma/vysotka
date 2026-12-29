## A boss's fight leading its own music (§13.11): how loud and how quick its track is now, a stumble of it, a jump to a
## place in it, its sudden end; and where the track is now. The boss's room holds one (BossRoom.music) and hands it to
## the music with the room (RoomInfo.lead); MusicDirector reads it while that room's fight goes, so whatever ends the
## fight lets the music go.
class_name MusicLead
extends RefCounted

## The track is to go on from its second `at`.
signal sought(at: float)
## The track trips over itself and goes on.
signal stumbled
## The track breaks off at once: silence till the room's end.
signal cut

## How much louder the track is (dB), how many times quicker - its pitch goes with it.
var gain_db: float = 0.0
var pace: float = 1.0
## The share of its pace the track is slowed to with its fight (1 - not).
var drag: float = 1.0

## Told by the music every frame of the fight: what strikes and what is seen may keep the track's time.
## Where the track is now (s); below 0 - it does not sound.
var place: float = -1.0
## How quick it is now: on its way to `pace`, in a stumble.
var pace_heard: float = 1.0
## So much of it (s) has gone by while a blow held the world (the hit-stop).
var held: float = 0.0


## The track's seconds in a second of the fight: as it sounds, as it is asked while it does not.
func pace_now() -> float:
	return pace_heard if place >= 0.0 else pace * drag


func seek(at: float) -> void:
	sought.emit(at)


func stumble() -> void:
	stumbled.emit()


func stop() -> void:
	cut.emit()
