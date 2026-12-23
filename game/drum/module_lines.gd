## An augment's card line at its level: ModuleDb's words with that level's numbers from the knobs
## (ModuleLevels: the key's own at 1, `_l2`/`_l3` above). The same words at every level, so a rise
## reads as a change (ui/card_level.gd rise_line). No class_name: preload it (augment_line, card_level).
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")
const WHEEL := preload("res://drum/drum_wheel.gd")

## A number's kind: metres or seconds (a decimal comma), a whole number, a share as
## per cent, an active module's damage (× its level's factor, whole), a damage a
## second (`key` ÷ its second key, × the factor).
enum Kind { DECIMAL, WHOLE, PERCENT, DAMAGE, PER_SECOND }

## id -> [its numbers' words, [[key, Kind(, key2)], ...]].
const NUMBERS: Dictionary[StringName, Array] = {
	&"wave": ["Радиус %s м, урон %s.", [[&"module/wave/radius", Kind.DECIMAL], [&"module/wave/damage", Kind.DAMAGE]]],
	&"lunge": ["Полоса — %s урона, взрыв — %s в %s м.", [[&"module/lunge/lane_damage", Kind.DAMAGE], [&"module/lunge/splash_damage", Kind.DAMAGE], [&"module/lunge/splash_radius", Kind.DECIMAL]]],
	&"stun": ["Конус %s°, %s м, оглушение %s с, урон %s.", [[&"module/stun/cone_deg", Kind.WHOLE], [&"module/stun/range", Kind.DECIMAL], [&"module/stun/seconds", Kind.DECIMAL], [&"module/stun/damage", Kind.DAMAGE]]],
	&"heartburst": ["Взрыв %s м, урон %s.", [[&"mod/synth_radius", Kind.DECIMAL], [&"mod/synth_damage", Kind.DAMAGE]]],
	&"chain": ["До %s врагов, урон %s каждому.", [[&"module/chain/targets", Kind.WHOLE], [&"module/chain/damage", Kind.DAMAGE]]],
	&"arson": ["Лужа горит %s с, %s урона в секунду.", [[&"module/arson/sec", Kind.DECIMAL], [&"module/arson/tick_damage", Kind.PER_SECOND, &"module/arson/tick_sec"]]],
	&"casing": ["Ударов: %s.", [[&"module/casing/hits", Kind.WHOLE]]],
	&"decoy": ["Стоит %s с.", [[&"decoy/sec", Kind.DECIMAL]]],
	&"slowtime": ["%s с, медленнее на %s.", [[&"slowtime/sec", Kind.DECIMAL], [&"slowtime/slow", Kind.PERCENT]]],
	&"rail": ["Урон %s каждому, ширина %s м.", [[&"module/rail/damage", Kind.DAMAGE], [&"module/rail/width", Kind.DECIMAL]]],
	&"harpoon": ["Первому %s, всем рядом %s.", [[&"module/harpoon/damage", Kind.DAMAGE], [&"module/harpoon/splash", Kind.DAMAGE]]],
	&"white_noise": ["Урон %s каждому.", [[&"mod/white_noise_damage", Kind.DAMAGE]]],
	&"kinetic": ["Волна %s м, урон %s.", [[&"aug/kinetic/radius", Kind.DECIMAL], [&"aug/kinetic/damage", Kind.WHOLE]]],
	&"nozzle": ["%s с, +%s.", [[&"aug/nozzle/sec", Kind.DECIMAL], [&"aug/nozzle/boost", Kind.PERCENT]]],
	&"chapaev": ["Урон %s, отброс %s м/с.", [[&"aug/chapaev/damage", Kind.WHOLE], [&"aug/chapaev/push", Kind.WHOLE]]],
	&"utilizer": ["Лечит %s.", [[&"aug/utilizer/heal", Kind.WHOLE]]],
	&"neverov_break": ["Ударов: %s, раз в %s с.", [[&"aug/neverov_break/blows", Kind.WHOLE], [&"aug/neverov_break/cooldown", Kind.DECIMAL]]],
	&"counter": ["Оглушение %s с, впритирку — до %s м.", [[&"aug/counter/stun", Kind.DECIMAL], [&"aug/counter/pass", Kind.DECIMAL]]],
	&"screen": ["Ударов: %s.", [[&"aug/screen/hits", Kind.WHOLE]]],
	&"five_year": ["−%s с за удар, до %s с за действие.", [[&"aug/five_year/cut", Kind.DECIMAL], [&"aug/five_year/most", Kind.DECIMAL]]],
	&"thorns": ["Назад %s, отброс %s м/с.", [[&"thorns/share", Kind.PERCENT], [&"thorns/push", Kind.WHOLE]]],
	&"doubler": ["Каждый %s-й выстрел, %s силы.", [[&"doubler/every", Kind.WHOLE], [&"doubler/scale", Kind.PERCENT]]],
	&"ricochet": ["%s силы, до %s м.", [[&"ricochet/scale", Kind.PERCENT], [&"ricochet/radius", Kind.DECIMAL]]],
	&"vent": ["Кобальт от ампулы +%s.", [[&"aug/vent/floor", Kind.WHOLE]]],
	&"whisper": ["+%s психоза.", [[&"aug/whisper/psychosis", Kind.WHOLE]]],
}
## A level's new thing: id -> [[from level, its words, [[key, Kind], ...]], ...].
const EXTRAS: Dictionary[StringName, Array] = {
	&"wave": [[3, "Попадание оглушает на %s с.", [[&"module/wave/stun", Kind.DECIMAL]]]],
	&"lunge": [[3, "Попадание оглушает на %s с.", [[&"module/lunge/stun", Kind.DECIMAL]]]],
	&"arson": [[3, "Лужа шире: %s м.", [[&"mod/canister_radius", Kind.DECIMAL]]]],
	&"casing": [[3, "Поглощённый удар отбрасывает ударившего на %s м/с.", [[&"module/casing/push", Kind.WHOLE]]]],
	&"decoy": [[3, "Уходя, бьёт %s в %s м.", [[&"decoy/burst", Kind.WHOLE], [&"decoy/burst_radius", Kind.DECIMAL]]]],
	&"harpoon": [[3, "Тянет двух первых.", []]],
	&"utilizer": [[3, "И +%s лома.", [[&"aug/utilizer/scrap", Kind.WHOLE]]]],
	&"counter": [[3, "Оглушены и все в %s м от него.", [[&"aug/counter/radius", Kind.DECIMAL]]]],
	&"screen": [[2, "Ударивший отброшен на %s м/с.", [[&"aug/screen/push", Kind.WHOLE]]]],
	&"vent": [[3, "Укол лечит %s.", [[&"aug/vent/heal", Kind.WHOLE]]]],
	&"whisper": [[3, "Фантом лопается: %s урона.", [[&"aug/whisper/burst", Kind.WHOLE]]]],
}
## The words of a module in the wheel's mode (`drum/wheel` 1) in place of ModuleDb's.
const WHEEL_WORDS: Dictionary[StringName, String] = {
	&"screen": "Щелчок вертушки ставит заслон: он гасит удар по герою.",
}


## The line of an augment's card (§8б.21): ModuleDb's words of `id` (augment_words), in the wheel's mode its
## words, with `level`'s numbers (1-3; 0 the words alone); a boss's trophy's words as they are.
static func augment_line(id: StringName, level: int = 0) -> String:
	var words := ModuleDb.augment_words(id)
	if ModuleDb.is_trophy(id) or words.is_empty():
		return words
	return line(id, words, level)


## An augmentation's card (RunOverlay's choice) with its level - ui/card_level.gd's
## keys: the one it brings («ур. N+1» for one `drum` holds), the one held, the ceiling,
## the top, its line at the level it brings and, a rise, at the held one (augment_line
## by level: «было → станет»); none for a boss's trophy.
static func card_level(card: Dictionary, drum: Drum, id: StringName) -> void:
	if ModuleDb.is_trophy(id) or drum == null:
		return
	var level := LEVELS.offered_level(drum, id)
	var held := drum.level_of(id)
	card["level"] = level
	card["level_from"] = held
	card["level_cap"] = LEVELS.cap(id)
	card["level_top"] = LEVELS.TOP
	card["line"] = augment_line(id, level)
	if held >= 1 and held < level:
		card["line_from"] = augment_line(id, held)


## `words` (ModuleDb's line of `id`) in the wheel's mode, and with `level`'s numbers
## (`level` 0: the words alone).
static func line(id: StringName, words: String, level: int) -> String:
	var out: String = WHEEL_WORDS.get(id, words) if WHEEL.is_on() else words
	if level <= 0 or not NUMBERS.has(id):
		return out
	var row: Array = NUMBERS[id]
	out += " " + _say(id, row[0], row[1], level)
	for extra: Array in EXTRAS.get(id, []):
		if level >= int(extra[0]):
			out += " " + _say(id, extra[1], extra[2], level)
	return out


static func _say(id: StringName, words: String, numbers: Array, level: int) -> String:
	if numbers.is_empty():
		return words
	var values := []
	for spec: Array in numbers:
		values.append(_number(id, spec, level))
	return words % values


static func _number(id: StringName, spec: Array, level: int) -> String:
	var value := value_at(spec[0], level)
	match int(spec[1]):
		Kind.WHOLE:
			return str(roundi(value))
		Kind.PERCENT:
			return "%d%%" % roundi(value * 100.0)
		Kind.DAMAGE:
			return str(roundi(value * damage_factor(id, level)))
		Kind.PER_SECOND:
			return str(roundi(value / maxf(value_at(spec[2], level), 0.01) * damage_factor(id, level)))
	# Hundredths kept: a level's 1.25 s must not read 1.3 (Strings.decimal writes «1,25»).
	return Strings.decimal(snappedf(value, 0.01))


## Knob `key` at `level`: its own number (no modifier) at 1, its `_l2`/`_l3` above.
static func value_at(key: StringName, level: int) -> float:
	return LEVELS.value_at(key, level, Tuning.base(key, LEVELS.default_of(key)))


## An active module's damage factor at `level` (ModuleLevels.damage's); a passive one's 1.
static func damage_factor(id: StringName, level: int) -> float:
	if ModuleDb.is_passive(id):
		return 1.0
	match level:
		2:
			return maxf(LEVELS.tuned(&"module/level_damage_l2"), 0.0)
		3:
			return maxf(LEVELS.tuned(&"module/level_damage_l3"), 0.0)
	return 1.0
