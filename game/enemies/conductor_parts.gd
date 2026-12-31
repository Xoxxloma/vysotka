## What the orchestra plays and when (docs/tasks/122_orchestra_fight.md): a turn of the groups (conductor_phrases.gd),
## then the Conductor's own phrase, then the next turn. The second stage's turns are of two voices at once; for a broken
## one he strikes himself. The more groups are broken, the hotter the stage: whole, it strikes on a bar's first beat,
## from one on - on any beat, a step right after a step, with the last group he strikes over its phrase, alone he plays
## on and on. A step the hero would not get out of now waits for the next beat it may begin at (conductor_dodge.gd).
## No class_name: preload("res://enemies/conductor_parts.gd").
extends RefCounted

## The attack the house remembered has begun.
signal recalled

const PHRASES := preload("res://enemies/conductor_phrases.gd")
const ATTACKS := preload("res://enemies/conductor_attacks.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const TUNING: Dictionary[StringName, float] = {
	## With a group broken the short attacks come every so many beats: fewer than a bar's - all go on any beat.
	&"conductor/hot_beats": 2.0,
	## His sweep over the last group's phrase: one in so many bars.
	&"conductor/over_bars": 3.0,
}
const HOTTEST := 2


## Steps played one after another, of one group or (&"") his own.
class Voice:
	var group: StringName = &""
	var steps: Array = []
	## The beat the next step may begin at; so many beats at the least from one to the next.
	var next: int = 0
	var every: int = 0
	## His own over a turn: round and round as long as it goes.
	var endless: bool = false

	func _init(p_group: StringName, phrase: StringName, p_next: int) -> void:
		group = p_group
		steps = PHRASES.PHRASES[phrase].duplicate()
		next = p_next


## The attack the house remembered (rules §8ц.2): past the opening the first turn that has it goes first, his own - the
## first step of his phrase; told as it begins, once. &"" none.
var remembered: StringName = &""

## The stage on, from 1: it begins no cooler than it is late.
var _stage: int = 1

var _body: Enemy
var _attacks: ATTACKS
var _clock: CLOCK
var _voices: Array[Voice] = []
## The turn that was last; true - it is on, his phrase comes after it.
var _turn: int = -1
var _groups_play: bool = false
## The parts of the opening begun; past them all - it is over.
var _came_in: int = 0


func _init(body: Enemy, attacks: ATTACKS, clock: CLOCK) -> void:
	_body = body
	_attacks = attacks
	_clock = clock


## The parts still come in one by one: the stage is cold, nobody answers the hero (conductor.gd).
func is_opening() -> bool:
	return _came_in <= PHRASES.OPENING.size()


## Every phrase is over: his window.
func stop() -> void:
	_voices.clear()
	_groups_play = false


## The stage `next`: from its first turn.
func begin_stage(next: int) -> void:
	stop()
	_came_in = PHRASES.OPENING.size() + 1
	_stage = next
	_turn = -1


## `group` is broken: its voice is silent, he strikes for it; its turn over with it, he comes in.
func group_out(group: StringName) -> void:
	if not _groups_play or not _voices.any(func(voice: Voice) -> bool: return voice.group == group):
		_strike_over()
		return
	_voices = _voices.filter(func(voice: Voice) -> bool: return voice.group != group)
	if _is_over():
		_voices.clear()
		_attacks.rule([])
	else:
		_strike_over()


## How hot the stage is, 0..HOTTEST: its broken groups, a later stage never cold.
func _heat() -> int:
	if is_opening():
		return 0
	return clampi(_attacks.sections.size() - _attacks.live().size(), mini(_stage - 1, HOTTEST), HOTTEST)


## A beat is struck: the steps it is time for begin.
func beat() -> void:
	if _is_over():
		_next_phrase()
	for voice in _voices:
		_play(voice)


func _is_over() -> bool:
	return _voices.all(func(voice: Voice) -> bool: return voice.endless or (voice.steps.is_empty() and _clock.count >= voice.next))


func _play(voice: Voice) -> void:
	if voice.steps.is_empty() or _clock.count < voice.next:
		return
	var step: Array = voice.steps[0]
	var attack: StringName = step[PHRASES.Step.ATTACK]
	var every := roundi(_body.tune(&"conductor/hot_beats")) if _heat() > 0 else CLOCK.BEATS
	if every >= CLOCK.BEATS and posmod(_clock.count + PHRASES.WARN[attack], CLOCK.BEATS) != 0:
		return
	var how: StringName = step[PHRASES.Step.HOW]
	var beats := _attacks.begin(attack, how)
	if beats == 0:
		return
	if attack == remembered and not is_opening():
		remembered = &""
		recalled.emit()
	voice.steps.remove_at(0)
	if voice.endless:
		voice.steps.append(step)
	voice.next = _clock.count + maxi(beats, voice.every)


## The groups' turn, then his own phrase, then the next turn; nobody left - he plays alone.
func _next_phrase() -> void:
	var live := _attacks.live()
	_voices.clear()
	if _comes_in(live):
		return
	_groups_play = not _groups_play and not live.is_empty()
	if _groups_play:
		var owed := PHRASES.turn_with(_stage, remembered, live)
		_turn = owed if owed >= 0 else PHRASES.next_turn(_stage, _turn, live)
		for voice: Array in PHRASES.turns(_stage)[_turn]:
			var group: StringName = voice[PHRASES.Voice.GROUP]
			var phrase: StringName = voice[PHRASES.Voice.PHRASE]
			if live.has(group):
				_voices.append(Voice.new(group, phrase, _clock.count))
		_attacks.looks_to = Vector3.BACK
	else:
		_voices.append(_his(PHRASES.SOLO if live.is_empty() else PHRASES.HIS_PHRASE))
	var attacks: Array[StringName] = []
	for voice in _voices:
		for step: Array in voice.steps:
			attacks.append(step[PHRASES.Step.ATTACK])
	_attacks.rule(attacks)
	_strike_over()


## The next part of the opening of a `live` group, or his own at its end; false - it is over, or nobody is left.
func _comes_in(live: Array[StringName]) -> bool:
	while is_opening():
		_came_in += 1
		if live.is_empty() or not is_opening():
			_came_in = PHRASES.OPENING.size() + 1
			return false
		var part: Array = PHRASES.OPENING[_came_in - 1]
		var group: StringName = part[PHRASES.Voice.GROUP]
		if group != &"" and not live.has(group):
			continue
		_groups_play = group != &""
		var phrase: StringName = part[PHRASES.Voice.PHRASE]
		var voice := Voice.new(group, phrase, _clock.count)
		if group == &"":
			# His sweep back is the opening's too: the first turn waits for its blow.
			voice.every = PHRASES.WARN[PHRASES.SWEEP] * 2
		_voices.append(voice)
		_attacks.looks_to = Vector3.BACK
		_attacks.rule(voice.steps.map(func(step: Array) -> StringName: return step[PHRASES.Step.ATTACK]))
		return true
	return false


## His own phrase, the attack the house remembered first in it.
func _his(phrase: StringName) -> Voice:
	var his := Voice.new(&"", phrase, _clock.count)
	for step: Array in his.steps:
		if step[PHRASES.Step.ATTACK] == remembered:
			his.steps.erase(step)
			his.steps.push_front(step)
			break
	return his


## He strikes over the turn that is on: for its broken voice, or his sweep now and then over the last group's.
func _strike_over() -> void:
	if is_opening() or not _groups_play or _voices.size() != 1:
		return
	var turn: Array = PHRASES.turns(_stage)[_turn]
	var for_broken := turn.size() > 1
	if not for_broken and _heat() < HOTTEST:
		return
	var his := Voice.new(&"", PHRASES.STAND_IN if for_broken else PHRASES.SWEEPS, _clock.count)
	his.every = 0 if for_broken else roundi(_body.tune(&"conductor/over_bars")) * CLOCK.BEATS
	his.endless = true
	_voices.append(his)
