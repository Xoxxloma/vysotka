## The wheel's probe (task 66.10а, the author 16.12: «камора сама перещёлкивается,
## и мы можем на спецудар бить текущей»; «кулдаун спецудара !== кулдаун барабана»;
## rules design.md «Пробник вертушки», beside §8яу). Under `drum/wheel` 1 in the
## loop the drum clicks on by itself every N s, N drawn anew each time in
## `drum/wheel_min`..`drum/wheel_max`; F fires the chamber under the hammer as long
## as it stands, the hammer never moves on after a shot (DrumController.loop_shot);
## F's recharge is the shot's own. The wheel stops only on the firing chambers - the
## passive and the empty ones it passes; one firing chamber is always the current;
## none - F as before the wheel. Q nothing; `drum/wheel_q_click` 1: Q clicks now
## (DrumController.wheel_q), F's recharge its price. `drum/wheel` 0 - no draw of the
## drum's generator, nothing changes.
## Task 70.3 (the author 17.12: «не более 3-х срабатываний за раз»; «нельзя иметь менее
## 2-х, а лучше 3-х активных камор»): F's `drum/wheel_shots_per_stand` 3rd shot of a
## stand clicks the drum on at once (DrumController.loop_shot: an ordinary click, its
## sound and turn); with fewer than `drum/wheel_min_active` 3 firing chambers the wheel
## stops on every chamber, the empty and the passive ones too (stops()) - such a stand
## is empty: F there a dry click, a misfire with no psychosis, so a lone module is the
## current only its share of the circle.
## The time stands as the drum's does (DrumController.advance: no live enemies, a
## fixer's field, a breakdown's silence). The model only: the controller says it
## (DrumController.wheel_clicked), the widget and the arm turn, the record counts.
## No class_name: preload("res://drum/drum_wheel.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## 1 - the wheel (the loop only); 0 - the drum as it was.
	&"drum/wheel": 0.0,
	## The wheel's click comes every N s, N drawn anew in [min, max].
	&"drum/wheel_min": 12.0,
	&"drum/wheel_max": 18.0,
	## 1 - Q clicks the wheel now, F's recharge its price (the author's hypothesis); 0 - Q nothing.
	&"drum/wheel_q_click": 0.0,
	## Task 67 («Больше хрома» with «Пулемётная лента» under the wheel, the lead): the wait
	## on an overclocked chamber × this (the card: 2 - it stands there twice as long).
	&"drum/wheel_overclock_hold": 1.0,
	## Task 70.3: F's shots of one stand, at most - the last of them clicks the drum on
	## at once (0: no limit).
	&"drum/wheel_shots_per_stand": 3.0,
	## Task 70.3: fewer firing chambers than this - the wheel stops on every chamber, the
	## empty and the passive ones are empty stands (0 or 1: only on the firing ones).
	&"drum/wheel_min_active": 3.0,
}

## The seconds till the next click and the length of that wait (0: none drawn yet).
var left: float = 0.0
var total: float = 0.0
## The chamber under the hammer has stood this long (the fight's seconds) and F
## fired it this many times.
var stood: float = 0.0
var shots: int = 0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Every key read once: F1 lists them before the first use.
static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


static func is_on() -> bool:
	return tuned(&"drum/wheel") >= 0.5


static func q_clicks() -> bool:
	return tuned(&"drum/wheel_q_click") >= 0.5


## A chamber the wheel stops on: a module that fires (not a passive one, not empty).
static func fires(drum: Drum, chamber: int) -> bool:
	var id := drum.module_at(chamber)
	return id != ModuleDb.NONE and not ModuleDb.is_passive(id)


## The firing chambers of `drum`, in order.
static func firing(drum: Drum) -> Array[int]:
	var out: Array[int] = []
	for chamber in drum.chamber_count():
		if fires(drum, chamber):
			out.append(chamber)
	return out


## The first firing chamber after `chamber` round the circle; `chamber` itself when
## it is the only one, -1 when none fires.
static func next_firing(drum: Drum, chamber: int) -> int:
	var count := drum.chamber_count()
	for step in range(1, count + 1):
		var next := posmod(chamber + step, count)
		if fires(drum, next):
			return next
	return -1


## Task 70.3: the wheel stops on every chamber of `drum` - it has a firing one, but
## fewer than `drum/wheel_min_active`.
static func stops_all(drum: Drum) -> bool:
	var count := firing(drum).size()
	return count > 0 and count < roundi(tuned(&"drum/wheel_min_active"))


## A chamber the wheel stops on: a firing one; every one while stops_all().
static func stops(drum: Drum, chamber: int) -> bool:
	return fires(drum, chamber) or (stops_all(drum) and chamber >= 0 and chamber < drum.chamber_count())


## The first chamber after `chamber` the wheel stops on; `chamber` itself when it is
## the only one, -1 when none.
static func next_stop(drum: Drum, chamber: int) -> int:
	var all := stops_all(drum)
	var count := drum.chamber_count()
	for step in range(1, count + 1):
		var next := posmod(chamber + step, count)
		if all or fires(drum, next):
			return next
	return -1


## Task 70.3: F's shots of a stand at most (`drum/wheel_shots_per_stand`; 0 - none).
static func shots_per_stand() -> int:
	return maxi(roundi(tuned(&"drum/wheel_shots_per_stand")), 0)


## A new run: no wait drawn, nothing stood.
func reset() -> void:
	left = 0.0
	total = 0.0
	stood = 0.0
	shots = 0


## A new wait, N in [min, max] (the larger first if the two are crossed); on an
## overclocked chamber of `drum` × `drum/wheel_overclock_hold`.
func draw_wait(rng: RandomNumberGenerator, drum: Drum = null) -> void:
	var low := maxf(tuned(&"drum/wheel_min"), 0.1)
	var high := maxf(tuned(&"drum/wheel_max"), low)
	total = rng.randf_range(low, high) if rng != null else low
	if drum != null and drum.is_overclocked_chamber(drum.hammer):
		total *= maxf(tuned(&"drum/wheel_overclock_hold"), 0.1)
	left = total


## The hammer off a chamber the wheel never stops on (a passive or an empty one,
## after a reorder or an install) onto the next firing one, free. The chamber it
## left; -1 when it stayed (on a stop, or none fires).
func settle(drum: Drum) -> int:
	if stops(drum, drum.hammer):
		return -1
	var next := next_firing(drum, drum.hammer)
	if next < 0:
		return -1
	var from := drum.hammer
	drum.hammer = next
	return from


## `delta` s of the fight: the wait runs down; at its end the click. The click's
## record (click()); {} none.
func advance(drum: Drum, rng: RandomNumberGenerator, delta: float) -> Dictionary:
	if total <= 0.0:
		draw_wait(rng, drum)
	stood += delta
	left -= delta
	if left > 0.0:
		return {}
	return click(drum, rng, false)


## The hammer onto the next chamber it stops on (task 70.3: every one while
## stops_all()), a new wait drawn: {from, to, module (the one that stood), stood, shots, q}.
func click(drum: Drum, rng: RandomNumberGenerator, by_q: bool) -> Dictionary:
	var from := drum.hammer
	var to := next_stop(drum, from)
	var out := {"from": from, "to": to if to >= 0 else from, "module": drum.module_at(from), "stood": stood, "shots": shots, "q": by_q}
	if to >= 0:
		drum.hammer = to
	stood = 0.0
	shots = 0
	draw_wait(rng, drum)
	return out


## Task 70.3: F has fired the stand's last shot (shots_per_stand(); never with 0).
func spent() -> bool:
	var most := shots_per_stand()
	return most > 0 and shots >= most


## The share of the wait still left: 1 right after a click, 0 at the next.
func share_left() -> float:
	return clampf(left / total, 0.0, 1.0) if total > 0.0 else 1.0
