## One blow never skips a boss's phase: it takes his health to the next mark of his bar and no further, what it had over
## that is lost (§7а.5 the Trio, §8у.6 the Brigade). The next blow goes on from there: a mark holds nobody.
## No class_name: preload("res://enemies/phase_marks.gd").
extends RefCounted

## So much past the mark the health stops (hp): the mark counts as crossed.
const PAST := 0.01


## What a blow of `amount` takes of `hp` with `marks` (hp) on the way.
static func stop(amount: float, hp: float, marks: Array[float]) -> float:
	for mark in marks:
		if hp > mark:
			amount = minf(amount, hp - mark + PAST)
	return amount
