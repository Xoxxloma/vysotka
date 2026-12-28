## Rules §8яу.2-6: a module fires plain or overclocked (a card's work, Drum.overclock); its numbers in one place (TUNING).
## «Синтез Корчатова» (its ModuleDb row's always_overclocked) is overclocked always, its numbers its own; §8яу.4а: a passive one
## never. The overclocked shot's psychosis is psychosis/overclock_shot. No class_name: preload it.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## An overclocked module's damage (ModuleEffects' scale of the cast).
	&"overclock/damage": 1.5,
	## Its area, reach and width; its targets to the nearest whole, at least one more (targets()).
	&"overclock/area": 1.25,
	## A chamber with no damage («Панцирь», «Манекен», «Четвёртое измерение»): its time or charges (half up).
	&"overclock/duration": 1.5,
}
## The source of the time knobs' modifiers through an overclocked cast (longer()).
const SOURCE := &"overclock_cast"


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Every key read once: F1 lists them before the first use.
static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The scale `key` (overclock/damage, area, duration, passive) of overclocked
## `id`: 1 for one overclocked always (its numbers its own).
static func scale(key: StringName, id: StringName) -> float:
	return 1.0 if ModuleDb.always_overclocked(id) else maxf(tuned(key), 0.0)


## §8яу.3: `count` targets of overclocked `id` - ×overclock/area to the nearest
## whole, at least one more («Разрядник» 5 -> 6).
static func targets(count: int, id: StringName) -> int:
	if ModuleDb.always_overclocked(id):
		return count
	return maxi(roundi(count * scale(&"overclock/area", id)), count + 1)


## §8яу.3: `count` charges of overclocked `id` ×overclock/duration, half up
## («Панцирь» 3 -> 5).
static func charges(count: int, id: StringName) -> int:
	return floori(count * scale(&"overclock/duration", id) + 0.5)


## §8яу.3: `action` done with the time knobs `keys` ×overclock/duration when
## `on` (an overclocked «Манекен», «Четвёртое измерение»: read as they begin).
static func longer(on: bool, keys: Array[StringName], action: Callable) -> void:
	if on:
		for key in keys:
			Tuning.add_modifier(SOURCE, key, Tuning.Op.MUL, maxf(tuned(&"overclock/duration"), 0.0))
	action.call()
	Tuning.remove_modifiers(SOURCE)
