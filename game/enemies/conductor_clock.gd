## The beats the Conductor's fight goes by (docs/tasks/122_orchestra_fight.md): counted off the place of his waltz that
## is heard (MusicLead.place), by the fight's own time while no track sounds. All its seconds are the waltz's own: the
## track quicker, a beat of the fight is so much shorter (MusicLead.pace_now). A beat of the fight is struck on a beat of
## the waltz of the same place in the bar, and never sooner than a beat of the fight's time after the last one: under a
## slow or a pause the fight waits for the waltz's next such beat, so a warning of so many beats is never shorter than
## they are. The hit-stop of a blow takes nothing from it (MusicLead.held): or each punch of the hero's costs it a bar.
## No class_name: preload("res://enemies/conductor_clock.gd").
extends RefCounted

const FIGURES := preload("res://art/conductor_figures.gd")
const RINGS := preload("res://art/sound_rings.gd")
const BEATS := 3
const BEAT := RINGS.BEAT
## So much sooner a beat may come (s): neither the frames nor the sound's chunks fall on the waltz's beats, and a beat
## refused for that costs the fight a bar.
const SLACK := 0.08

## The waltz the fight hears.
var lead := MusicLead.new()
## Beats struck since the fight began, from 0; a bar's first are those that divide by BEATS. -1 - none yet.
var count: int = -1

## The fight's time in all, since the last beat; how far the beats have run ahead of it (the waltz's seconds).
var _own: float = 0.0
var _since: float = INF
var _ahead: float = 0.0
## The waltz's beat and the waltz's held seconds at the last tick.
var _heard: int = -1
var _held: float = 0.0


## One tick of the fight, `delta` of its own time: true - a beat is struck in it.
func tick(delta: float) -> bool:
	var gone := delta * lead.pace_now() + lead.held - _held
	_held = lead.held
	_own += gone
	_since += gone
	var beat := floori((place() - FIGURES.FIRST_BAR) / BEAT)
	var crossed := beat != _heard
	_heard = beat
	if not crossed or posmod(beat, BEATS) != posmod(count + 1, BEATS):
		return false
	var ahead := maxf(_ahead + BEAT - _since, 0.0)
	if ahead > SLACK:
		return false
	_ahead = ahead
	_since = 0.0
	count += 1
	return true


## Where the waltz is now (s).
func place() -> float:
	return lead.place if lead.place >= 0.0 else FIGURES.FIRST_BAR + _own


func is_downbeat() -> bool:
	return count >= 0 and count % BEATS == 0


## The beats gone, the one under way by its share: it stops short of the next one till that is struck.
func position() -> float:
	return count + minf(_since / BEAT, 0.99)
