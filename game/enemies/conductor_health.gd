## The one health of the orchestra (docs/tasks/122_orchestra_fight.md): a stage's is shared out between the groups and
## the Conductor, what any of them loses the common bar loses. One action of the hero's over several of them takes its
## most whole, of the others' a share (shared_bar.gd). The numbers; who loses what is conductor.gd's.
## No class_name: preload("res://enemies/conductor_health.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## A stage's health, his own share of it (the groups' the rest, evenly), how many stages.
	&"conductor/hp": 4000.0,
	&"conductor/own_share": 0.25,
	&"conductor/stages": 2.0,
	## In his window he loses no more than this share of what he has: then he is up.
	&"conductor/window_share": 0.25,
	## Of one shot, or one tick of its fire, over several bodies the one it hurts most loses the whole, each other this
	## share of its own.
	&"conductor/shared_rest": 0.6,
}
const GROUPS := 3


static func stages() -> int:
	return maxi(roundi(_tuned(&"conductor/stages")), 1)


static func whole() -> float:
	return _tuned(&"conductor/hp") * stages()


static func own() -> float:
	return _tuned(&"conductor/hp") * clampf(_tuned(&"conductor/own_share"), 0.0, 1.0)


## What his window may take of the `left` of his own.
static func window(left: float) -> float:
	return left * clampf(_tuned(&"conductor/window_share"), 0.0, 1.0)


static func shared_rest() -> float:
	return clampf(_tuned(&"conductor/shared_rest"), 0.0, 1.0)


static func group() -> float:
	return (_tuned(&"conductor/hp") - own()) / GROUPS


static func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])
