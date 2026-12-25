## One line out of a set for the show: at random, never the one said last. The chance is the show's own - the run's
## streams (RunState.rng) never hear of it, so a seed gives the same fight whatever was said in it. No class_name:
## preload("res://text/spoken.gd").
extends RefCounted

## The signs a second a line is read at.
const READ_RATE := 20.0


## One of `keys`, never the one it gave last time: the save keeps it over the runs ([talks] <who>/<what>). &"" with
## none.
static func next(keys: Array[StringName], who: StringName, what: String) -> StringName:
	if keys.is_empty():
		return &""
	var at := _other(keys.size(), MetaStore.talk_value(who, what), dice())
	MetaStore.set_talk_value(who, what, at)
	return keys[at - 1]


## One of `keys` but `last` (the only one is said again), drawn by `rng`; &"" with none.
static func other_than(last: StringName, keys: Array[StringName], rng: RandomNumberGenerator) -> StringName:
	return keys[_other(keys.size(), keys.find(last) + 1, rng) - 1] if not keys.is_empty() else &""


## The show's own chance.
static func dice() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng


## How long `text` stays to be read: `least` seconds, a long one longer.
static func seconds(text: String, least: float) -> float:
	return maxf(least, reading(text))


## Seconds `text` is read in at `rate` signs a second of the source's: by the language's own pace.
static func reading(text: String, rate: float = READ_RATE) -> float:
	return float(text.length()) / (rate * Strings.LANGUAGES.pace(Strings.LANGUAGES.now()))


## A number 1..`count` other than `last` (0 none).
static func _other(count: int, last: int, rng: RandomNumberGenerator) -> int:
	if count < 2 or last < 1 or last > count:
		return rng.randi_range(1, count)
	var at := rng.randi_range(1, count - 1)
	return at + 1 if at >= last else at
