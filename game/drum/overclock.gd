## Rules §8яу.2-6 (task 50, D-083; the author: «назовем это разгон импланта, и
## все проклятые - разогнанные импланты, они наносят больше урона и в целом
## сильнее но добавляют психоз»): an augment comes plain or overclocked. Its
## numbers, one place:
## - overclock/damage: an overclocked module's damage ×1.5 (ModuleEffects'
##   scale of the cast);
## - overclock/area: its area, reach and width ×1.25 (ModuleEffects' metres),
##   its targets ×1.25 to the nearest whole, at least one more (targets());
## - overclock/duration: a chamber with no damage («Панцирь», «Манекен»,
##   «Четвёртое измерение») - its time or its charges ×1.5 (charges half up);
## - the chance a card of an augment's choice is drawn overclocked: by the tier
##   (aug/overclock_t1, aug/overclock_t2), more in a risky room (aug/overclock_risk:
##   the flats' extra elite, a decree's room); roll().
## «Синтез Корчатова» (ModuleDb.ALWAYS_OVERCLOCKED) is overclocked always: its
## numbers its own, none of these scales, never drawn overclocked. Task 64.5 (§8яу.4а,
## the author): a passive one is never overclocked - only a firing chamber is. The +10
## psychosis of an overclocked shot is psychosis/overclock_shot (PsychosisLoop,
## DrumController). No class_name: preload("res://drum/overclock.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"overclock/damage": 1.5,
	&"overclock/area": 1.25,
	&"overclock/duration": 1.5,
	&"aug/overclock_t1": 0.2,
	&"aug/overclock_t2": 0.35,
	&"aug/overclock_risk": 0.15,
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


## §8яу.5: the chance a card of an augment's choice on tier `tier` comes
## overclocked - its TierDef's overclock_chance (aug/overclock_t1 on tier 1,
## aug/overclock_t2 from tier 2); a `risky` choice (the flats' extra elite, a
## decree's room) aug/overclock_risk more.
static func chance(tier: int, risky: bool) -> float:
	var base := tuned(Tiers.def(tier).overclock_chance)
	return clampf(base + (tuned(&"aug/overclock_risk") if risky else 0.0), 0.0, 1.0)


## §8яу.5: the cards of `ids` drawn overclocked, each with `chance` (one roll a
## card, in order); one overclocked always never (a boss's trophy is no card of
## these: §8яф.2, its slot is no chamber); §8яу.4а (task 64.5) a passive one never -
## its roll made all the same, so a seed draws the same cards.
static func roll(ids: Array[StringName], chance_now: float, rng: RandomNumberGenerator) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ids:
		var roll_now := rng.randf()
		if ModuleDb.always_overclocked(id) or ModuleDb.is_passive(id):
			continue
		if roll_now < chance_now:
			out.append(id)
	return out
