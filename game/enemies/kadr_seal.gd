## The Kadrovik's «Опечатать» (§8яэ.4): for `kadr/seal_sec` the hero's F is silent (DrumController.fire denies it).
## A flag of the fight held by the Kadrovik who sealed: it runs out with his ticks and goes with him (clear).
## The drum answers it (DrumLive.is_sealed); the drum widget wears its stamp while it holds.
class_name KadrSeal
extends RefCounted

## Seconds left of the seal; who set it (its instance id: no holder, no seal).
static var left: float = 0.0
static var holder: int = 0


## True while F is silent.
static func sealed() -> bool:
	if left <= 0.0 or holder == 0:
		return false
	if not is_instance_id_valid(holder):
		clear()
		return false
	return true


## The seal set by `by` for `seconds` (a second seal keeps the longer).
static func seal(by: Object, seconds: float) -> void:
	if by == null or seconds <= 0.0:
		return
	holder = by.get_instance_id()
	left = maxf(left, seconds)


## The holder's step: the seal runs out.
static func tick(by: Object, delta: float) -> void:
	if by == null or by.get_instance_id() != holder:
		return
	left = maxf(left - delta, 0.0)
	if left <= 0.0:
		clear()


static func clear() -> void:
	left = 0.0
	holder = 0

