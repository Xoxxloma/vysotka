## The orchestra's music as a table (docs/tasks/122_orchestra_fight.md): its groups, whose each attack is, the phrases
## they play step by step and the order the phrases come in. What an attack does is conductor_attacks.gd's. An attack's
## id is its blow's tag.
## No class_name: preload("res://enemies/conductor_phrases.gd").
extends RefCounted

const CHORD := &"conductor_chord"
const SCALE := &"conductor_scale"
const ROLL := &"conductor_roll"
const SCATTER := &"conductor_scatter"
const QUARTERS := &"conductor_quarters"
const LINES := &"conductor_lines"
const SLIDE := &"conductor_slide"
const FAN := &"conductor_fan"
const BLAST := &"conductor_blast"
## His own, with his batons.
const THREE := &"conductor_three"
const SWEEP := &"conductor_sweep"
const TAP := &"conductor_tap"
const STAND := &"conductor_stand"
## A group's answer to the hero who beats it: its own at the time (its step's HOW).
const VOLLEY := &"conductor_volley"

## The groups, each led by a pair of his arms from the top down.
const STRINGS := &"strings"
const BRASS := &"brass"
const DRUMS := &"drums"
const GROUPS: Array[StringName] = [STRINGS, BRASS, DRUMS]
## Whose an attack is; not here - his own.
const GROUP_OF: Dictionary[StringName, StringName] = {
	CHORD: DRUMS, SCALE: DRUMS, ROLL: DRUMS, SCATTER: DRUMS, QUARTERS: DRUMS, LINES: STRINGS, SLIDE: STRINGS, FAN: BRASS,
	BLAST: BRASS,
}
## The beats from an attack's first red to its first blow: a bar at the least, or a man sees it, his dash gone, and has
## no way out.
const WARN: Dictionary[StringName, int] = {
	CHORD: 3, SCALE: 3, ROLL: 3, SCATTER: 3, QUARTERS: 5, LINES: 3, SLIDE: 3, FAN: 3, BLAST: 3, THREE: 3, SWEEP: 3, TAP: 3,
	STAND: 3, VOLLEY: 3,
}
## A volley waits for the last of these to land: their only way out may be in its circle.
const ALONE: Array[StringName] = [QUARTERS, BLAST]

## A step: the attack, where it goes. HERO - the part the hero stands in, OTHER - the part the last one left.
enum Step { ATTACK, HOW }

const HERO := &"hero"
const OTHER := &"other"

const PIANO_PHRASE := &"keyboard"
const TIMPANI_PHRASE := &"timpani"
const STRINGS_PHRASE := &"strings"
const BRASS_PHRASE := &"brass"
## The second stage's, two at once.
const ROLLS_PHRASE := &"rolls"
const FANS_PHRASE := &"fans"
const QUARTERS_PHRASE := &"quarters"
const SCATTERS_PHRASE := &"scatters"
const HIS_PHRASE := &"his"
## Again and again over a turn of the groups: over the last group's, for a broken voice of two.
const SWEEPS := &"sweeps"
const STAND_IN := &"stand_in"
const SOLO := &"solo"
## The parts coming in: a group's simplest attack twice.
const PIANO_IN := &"piano_in"
const STRINGS_IN := &"strings_in"
const BRASS_IN := &"brass_in"
const PHRASES: Dictionary[StringName, Array] = {
	PIANO_PHRASE: [[CHORD, HERO], [CHORD, HERO], [CHORD, HERO], [CHORD, HERO], [SCALE, HERO]],
	TIMPANI_PHRASE: [[ROLL, HERO], [ROLL, HERO], [ROLL, HERO], [SCATTER, HERO], [QUARTERS, HERO], [QUARTERS, HERO]],
	STRINGS_PHRASE: [[LINES, HERO], [LINES, OTHER], [LINES, OTHER], [LINES, OTHER], [SLIDE, HERO]],
	BRASS_PHRASE: [[FAN, HERO], [FAN, OTHER], [FAN, OTHER], [FAN, OTHER], [BLAST, HERO], [BLAST, HERO]],
	ROLLS_PHRASE: [[ROLL, HERO], [ROLL, HERO], [ROLL, HERO], [ROLL, HERO]],
	FANS_PHRASE: [[FAN, HERO], [FAN, OTHER], [FAN, OTHER], [FAN, OTHER], [FAN, OTHER], [FAN, OTHER]],
	QUARTERS_PHRASE: [[QUARTERS, HERO], [QUARTERS, HERO], [QUARTERS, HERO]],
	SCATTERS_PHRASE: [[SCATTER, HERO], [SCATTER, HERO]],
	HIS_PHRASE: [[THREE, HERO], [SWEEP, HERO]],
	SWEEPS: [[SWEEP, HERO]],
	STAND_IN: [[TAP, HERO], [SWEEP, HERO], [TAP, HERO]],
	SOLO: [[SWEEP, HERO], [TAP, HERO], [THREE, HERO]],
	PIANO_IN: [[CHORD, HERO], [CHORD, HERO]],
	STRINGS_IN: [[LINES, HERO], [LINES, OTHER]],
	BRASS_IN: [[FAN, HERO], [FAN, OTHER]],
}
## The turns the groups go round in, by stage: a turn is a voice or two at once, a voice - a group and its phrase.
enum Voice { GROUP, PHRASE }
## Before the first of them the parts come in one by one, last he himself (&""): an attack a bar, nothing over it.
const OPENING: Array[Array] = [[DRUMS, PIANO_IN], [STRINGS, STRINGS_IN], [BRASS, BRASS_IN], [&"", SWEEPS]]
const TURNS: Array[Array] = [
	[
		[[DRUMS, PIANO_PHRASE]], [[STRINGS, STRINGS_PHRASE]], [[BRASS, BRASS_PHRASE]],
		[[DRUMS, TIMPANI_PHRASE]], [[STRINGS, STRINGS_PHRASE]], [[BRASS, BRASS_PHRASE]],
	],
	[
		[[DRUMS, PIANO_PHRASE], [DRUMS, SCATTERS_PHRASE]],
		[[STRINGS, STRINGS_PHRASE], [BRASS, FANS_PHRASE]],
		[[DRUMS, QUARTERS_PHRASE], [DRUMS, ROLLS_PHRASE]],
	],
]


static func turns(stage: int) -> Array:
	return TURNS[clampi(stage, 1, TURNS.size()) - 1]


## The turn of `stage` after its `last` one (-1 - none yet) with a voice of a `live` group; -1 - none left.
static func next_turn(stage: int, last: int, live: Array[StringName]) -> int:
	var all := turns(stage)
	for step in all.size():
		var turn := (last + 1 + step) % all.size()
		var voices: Array = all[turn]
		if voices.any(func(voice: Array) -> bool: return live.has(voice[Voice.GROUP])):
			return turn
	return -1


## The first turn of `stage` with `attack` in the phrase of a `live` group; -1 - none.
static func turn_with(stage: int, attack: StringName, live: Array[StringName]) -> int:
	var all := turns(stage)
	for turn in all.size():
		var voices: Array = all[turn]
		for voice: Array in voices:
			var steps: Array = PHRASES[voice[Voice.PHRASE]]
			if live.has(voice[Voice.GROUP]) and steps.any(func(step: Array) -> bool: return step[Step.ATTACK] == attack):
				return turn
	return -1
