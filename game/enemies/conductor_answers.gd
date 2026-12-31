## What the orchestra answers a hero who keeps to one place with (docs/tasks/122_orchestra_fight.md), over whatever is
## played: a group he has beaten for a while - with its volley, whoever stands by the podium - the Conductor's rap on
## his music stand.
## No class_name: preload("res://enemies/conductor_answers.gd").
extends RefCounted

const PHRASES := preload("res://enemies/conductor_phrases.gd")
const ATTACKS := preload("res://enemies/conductor_attacks.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const TUNING: Dictionary[StringName, float] = {
	## The hero beats one group so long (s), no pause longer than the next one: its volley; so many bars from its blow to
	## the red of its next one.
	&"conductor/volley_after": 2.0,
	&"conductor/volley_pause": 1.0,
	&"conductor/volley_rest_bars": 2.0,
	## So long the hero stands by the podium before the Conductor raps (s).
	&"conductor/stand_sec": 2.0,
}

var _attacks: ATTACKS
var _clock: CLOCK
var _body: Enemy
var _time: float = 0.0
## Each group's beating: since when, the last blow, the beat its next volley may come at.
var _since: Dictionary[StringName, float] = {}
var _last: Dictionary[StringName, float] = {}
var _rested: Dictionary[StringName, int] = {}
var _near: float = 0.0


func _init(body: Enemy, attacks: ATTACKS, clock: CLOCK) -> void:
	_body = body
	_attacks = attacks
	_clock = clock


## Nobody is beaten, nobody stands by him.
func forget() -> void:
	_since.clear()
	_last.clear()
	_near = 0.0


## The hero has struck `group`.
func struck(group: StringName) -> void:
	if _time - _last.get(group, -INF) > _body.tune(&"conductor/volley_pause"):
		_since[group] = _time
	_last[group] = _time


## One tick of the play; `by_him`: the hero stands by the podium.
func tick(delta: float, by_him: bool) -> void:
	_time += delta
	_near = _near + delta if by_him else 0.0


## A beat is struck: the answers that are due.
func beat() -> void:
	if _clock.is_downbeat() and _near >= _body.tune(&"conductor/stand_sec"):
		if _attacks.begin(PHRASES.STAND, PHRASES.HERO) > 0:
			_near = 0.0
	for group in _attacks.live():
		if _is_beaten(group) and _clock.count >= _rested.get(group, 0):
			var beats := _attacks.begin(PHRASES.VOLLEY, group)
			if beats > 0:
				_rested[group] = _clock.count + beats + roundi(_body.tune(&"conductor/volley_rest_bars")) * CLOCK.BEATS


func _is_beaten(group: StringName) -> bool:
	if not _last.has(group) or _time - _last[group] > _body.tune(&"conductor/volley_pause"):
		return false
	return _time - _since[group] >= _body.tune(&"conductor/volley_after")
