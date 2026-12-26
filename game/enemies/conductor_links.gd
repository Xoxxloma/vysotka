## The Conductor's fight as a table (docs/tasks/121_conductor_rework.md): his attacks and the orchestra's, whose each
## is, and the links they come in, step by step. conductor_score.gd plays a link; what an attack does is
## conductor_orchestra.gd's (the orchestra's) and conductor_duel.gd's (his own). An attack's id is its blow's tag.
## No class_name: preload("res://enemies/conductor_links.gd").
extends RefCounted

const LEGATO := &"conductor_legato"
const GLISSANDO := &"conductor_glissando"
const TUSH := &"conductor_tush"
const FANFARE := &"conductor_fanfare"
const TIMPANI := &"conductor_timpani"
const CYMBALS := &"conductor_cymbals"
const PRIMA := &"conductor_prima"
const CHANDELIER := &"conductor_chandelier"
const UPBEAT := &"conductor_upbeat"
const SWEEP := &"conductor_sweep"
const LUNGE := &"conductor_lunge"
const CADENCE := &"conductor_cadence"
const FORTE := &"conductor_forte"

## The orchestra's groups, each led by a pair of his arms from the top down.
const STRINGS := &"strings"
const BRASS := &"brass"
const DRUMS := &"drums"
const GROUPS: Array[StringName] = [STRINGS, BRASS, DRUMS]
## Whose an attack is; not here - his own, or the stage's.
const GROUP_OF: Dictionary[StringName, StringName] = {
	LEGATO: STRINGS, GLISSANDO: STRINGS, TUSH: BRASS, FANFARE: BRASS, TIMPANI: DRUMS, CYMBALS: DRUMS,
}
const HIS: Array[StringName] = [UPBEAT, SWEEP, LUNGE, CADENCE, FORTE]

## A step of a link: the attack, how it goes, when it begins.
enum Step { ATTACK, HOW, WHEN }

## How: over the hero's half or the other one; the fan's odd or even lanes first; at the half the wave leaves free;
## along the stage or across it; the cadence round, round and back, in two wedges facing.
const HERO := &"hero"
const OTHER := &"other"
const ODD := &"odd"
const EVEN := &"even"
const FREE := &"free"
const LANE := &"lane"
const ALONG := &"along"
const ACROSS := &"across"
const ROUND := &"round"
const BACK := &"back"
const TWO := &"two"
const ANY := &""

## When: all before it over and the gap gone; his own blow over and the gap gone; with the red of the step before it;
## as the glissando has passed the hero. Any other word is a knob: so long after the red of the step before it.
const WHOLE := &""
const HIS_OVER := &"his_over"
const AT_ONCE := &"at_once"
const PASSED := &"passed"

const LINKS: Dictionary[StringName, Array] = {
	&"o1": [[LEGATO, HERO, WHOLE], [LEGATO, OTHER, &"conductor/legato_next"], [GLISSANDO, ANY, WHOLE]],
	&"o2": [[TUSH, ODD, WHOLE], [FANFARE, ANY, WHOLE], [TUSH, EVEN, WHOLE]],
	&"o3": [[TIMPANI, ANY, WHOLE], [CYMBALS, ANY, WHOLE], [TIMPANI, ANY, WHOLE]],
	&"o4": [[GLISSANDO, ANY, WHOLE], [TIMPANI, ANY, PASSED], [LEGATO, HERO, WHOLE]],
	&"o5": [[LEGATO, HERO, WHOLE], [FANFARE, FREE, &"conductor/fanfare_in_wave"], [LEGATO, OTHER, &"conductor/legato_in_fanfare"]],
	&"o6": [[CYMBALS, LANE, WHOLE], [TUSH, ODD, WHOLE]],
	&"o7": [[PRIMA, ALONG, WHOLE], [TIMPANI, ANY, WHOLE], [PRIMA, ACROSS, WHOLE]],
	&"d1": [[UPBEAT, ANY, WHOLE], [SWEEP, ANY, WHOLE], [LUNGE, ANY, WHOLE], [FORTE, ANY, WHOLE]],
	&"d2": [[LUNGE, ANY, WHOLE], [CADENCE, ROUND, WHOLE], [FORTE, ANY, WHOLE]],
	&"d3": [
		[UPBEAT, ANY, WHOLE], [SWEEP, ANY, WHOLE], [SWEEP, ANY, WHOLE], [LUNGE, ANY, WHOLE], [LEGATO, HERO, AT_ONCE],
		[LUNGE, ANY, HIS_OVER], [FANFARE, ANY, WHOLE], [FORTE, ANY, WHOLE],
	],
	&"d4": [
		[LUNGE, ANY, WHOLE], [LEGATO, HERO, AT_ONCE], [LUNGE, ANY, HIS_OVER], [CADENCE, BACK, WHOLE],
		[TIMPANI, ANY, AT_ONCE], [FANFARE, ANY, WHOLE], [FORTE, ANY, WHOLE],
	],
	&"c1": [
		[UPBEAT, ANY, WHOLE], [CADENCE, TWO, WHOLE], [TIMPANI, ANY, AT_ONCE], [LUNGE, ANY, HIS_OVER],
		[LUNGE, ANY, HIS_OVER], [LUNGE, ANY, HIS_OVER],
	],
	&"c2": [
		[LEGATO, HERO, WHOLE], [LUNGE, FREE, &"conductor/lunge_in_wave"], [SWEEP, ANY, HIS_OVER], [SWEEP, ANY, HIS_OVER],
		[FORTE, ANY, WHOLE],
	],
	&"chandelier": [[CHANDELIER, ANY, WHOLE]],
	&"c3": [
		[FANFARE, ANY, WHOLE], [UPBEAT, ANY, WHOLE], [CYMBALS, ANY, WHOLE], [LUNGE, ANY, WHOLE], [LUNGE, ANY, HIS_OVER],
		[FORTE, ANY, WHOLE],
	],
}
## The links of a phrase and of the duel's series, by the stage; the first phrase of all keeps the order here. The
## last stage has neither: its links go round in one order.
const PHRASE: Dictionary[int, Array] = {1: [&"o1", &"o2", &"o3"], 2: [&"o4", &"o5", &"o6", &"o7"]}
const SERIES: Dictionary[int, Array] = {1: [&"d1", &"d2"], 2: [&"d3", &"d4"]}
const SOLO: Array[StringName] = [&"c1", &"c2", &"chandelier", &"c3"]


## The groups that have a step in link `id`.
static func groups_in(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for step: Array in LINKS[id]:
		var group: StringName = GROUP_OF.get(step[Step.ATTACK], &"")
		if group != &"" and not out.has(group):
			out.append(group)
	return out


## The link of `ids` that has `attack`; &"" none.
static func link_with(ids: Array, attack: StringName) -> StringName:
	for id: StringName in ids:
		for step: Array in LINKS[id]:
			if step[Step.ATTACK] == attack:
				return id
	return &""


## What the look calls an attack: its word alone.
static func look_word(attack: StringName) -> StringName:
	return StringName(String(attack).trim_prefix("conductor_"))
