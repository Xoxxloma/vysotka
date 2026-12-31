## A tier's alarm changed (rules §8яю.2; RunLive.alarm_changed): the tier, its level before and now, why. The run
## that changed it goes on as it began; the next one takes the new level.
class_name AlarmChange
extends RefCounted

## Its level rose by the wins over its boss; fell by the deaths in a row; the first win over its boss, the level
## the same (a first win that raises the level at once is a RISE).
enum Cause { RISE, FALL, FIRST_WIN }

var tier: int
var was: int
var now: int
var cause: Cause


static func of(p_tier: int, p_was: int, p_now: int, p_cause: Cause) -> AlarmChange:
	var out := AlarmChange.new()
	out.tier = p_tier
	out.was = p_was
	out.now = p_now
	out.cause = p_cause
	return out
