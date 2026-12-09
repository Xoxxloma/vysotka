## Task 33.3 (the author on build task-31d: «босс ультра круто! Может давать после
## 2–3 комбинаций секунду-полторы пространство для атаки, а так ничего не менять»):
## the Brigade's long break. After every LONG_AFTER_FROM..LONG_AFTER_TO formations
## (drawn anew after each long one; a torn formation counts too) its break is
## t2boss/long_break 1.5 s in every phase, never shorter than the phase's own. A
## break as any other - the chain slack, ×1.25 taken, no billets, its Stakhanovites
## by t2boss/extras_every; the breaks between the others as they were. The Brigade
## asks after() at each formation's end; the draw is its own from the fight's seed
## (reseed()), the fight's other draws as they were.
extends RefCounted

const KEY := &"t2boss/long_break"
const DEFAULT := 1.5
const LONG_AFTER_FROM := 2
const LONG_AFTER_TO := 3

## The long breaks so far.
var count: int = 0
## The formations since the last long break, how many make the next (0: not drawn yet).
var _since: int = 0
var _after: int = 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	# Its knob known (F1, a test's read) from the Brigade's coming in.
	seconds()


## A long break's seconds: the knob's, never shorter than `short` (the phase's own).
static func seconds(short: float = 0.0) -> float:
	return maxf(Tuning.f(KEY, DEFAULT), short)


## Its draw from the fight's seed (the Brigade's seed_rng).
func reseed(value: int) -> void:
	_rng.seed = hash([value, KEY])


## A formation ended: its break's seconds - the long one after every
## LONG_AFTER_FROM..LONG_AFTER_TO of them, else `short` (the phase's own).
func after(short: float) -> float:
	if _after <= 0:
		_after = _rng.randi_range(LONG_AFTER_FROM, LONG_AFTER_TO)
	_since += 1
	if _since < _after:
		return short
	_since = 0
	_after = _rng.randi_range(LONG_AFTER_FROM, LONG_AFTER_TO)
	count += 1
	return seconds(short)
