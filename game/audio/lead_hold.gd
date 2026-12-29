## A fight's hold on its track as it sounds now (core/music_lead.gd): its loudness and its pace go to what the fight asks,
## its stumble - a trip in the pace and in the loudness, whole again at the end of it. The one owner of a track's pitch:
## MusicDirector puts what it says on the player and tells it back to the fight.
## No class_name: preload("res://audio/lead_hold.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## Its loudness goes so many dB a second, its pace so much a second.
	&"music/lead_db": 12.0,
	&"music/lead_pace": 0.15,
	## A slow on its fight takes it down, and lets it go, by so much of its pace a second.
	&"music/lead_drag": 1.0,
	## A stumble: so long (s); at its deepest this share of the pace, so much quieter (dB).
	&"music/stumble_sec": 0.4,
	&"music/stumble_pace": 0.4,
	&"music/stumble_db": -8.0,
}
## The deepest of a stumble comes at this share of it.
const DEEPEST := 0.3
## No pace is less: the track goes on.
const LEAST := 0.1

## How much louder the track is now (dB), how quick.
var gain_db: float = 0.0
var pace: float = 1.0

var _to_db: float = 0.0
var _to_pace: float = 1.0
var _to_drag: float = 1.0
## The seconds since the last stumble began.
var _tripped: float = INF


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func stumble() -> void:
	_tripped = 0.0


## `real` seconds on, `lead` the fight's; none - as the track is.
func step(real: float, lead: MusicLead) -> void:
	_to_db = move_toward(_to_db, lead.gain_db if lead != null else 0.0, tuned(&"music/lead_db") * real)
	_to_pace = move_toward(_to_pace, lead.pace if lead != null else 1.0, tuned(&"music/lead_pace") * real)
	_to_drag = move_toward(_to_drag, lead.drag if lead != null else 1.0, tuned(&"music/lead_drag") * real)
	_tripped += real
	var trip := _trip(_tripped / maxf(tuned(&"music/stumble_sec"), 0.01))
	gain_db = _to_db + tuned(&"music/stumble_db") * trip
	pace = maxf(_to_pace * _to_drag * lerpf(1.0, tuned(&"music/stumble_pace"), trip), LEAST)


## How deep in a stumble at `share` of it, 0..1.
func _trip(share: float) -> float:
	if share >= 1.0:
		return 0.0
	return smoothstep(0.0, DEEPEST, share) * (1.0 - smoothstep(DEEPEST, 1.0, share))
