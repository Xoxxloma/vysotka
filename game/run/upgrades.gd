## The upgrades of a run (rules §8б.13-16, task 8): numbers for the whole run, a
## choice of three after every second cleared fighting room. Each is laid as
## modifiers of the knobs (Tuning.add_modifier, source SOURCE), all of them anew
## from what the run has taken (apply); the run director does the rest - the
## serum's heal, the recuperator, the nanorem (its heal under a threshold, rules
## §8ж.5). §8яу.18 (task 50): «Без тормозов» and «Препарат Н-7» the fourth style's -
## their rates a unit of psychosis over the floor (PsychEffects lays them live).
## Names and lines: docs/catalog.md («Улучшения»); numbers: knobs upgrade/*.
##
## Task 67 (design «Уровни карт (задание 67)»; run/card_levels.gd): a card has
## levels 1-3 in place of the copies («Раз») and the rarity. The run holds each
## card's level (RunState.upgrades: id -> level); a choice brings a card new at 1 or
## a held one a level up (offer_levels: the director's). A knob's number at a level:
## `<knob>_l2`, `<knob>_l3` when the card has one, else the level under it, the knob
## itself level 1 (leveled()); the card's own knobs `upgrade/<id>…` read at the level
## of the card they are written or laid for (level_now()).
##
## The caps (§8б.15): the fists' damage from upgrades not over TierRewards.punch_cap();
## from a shot to the drum ready not under TierRewards.drum_floor(), whatever
## cuts it (§8ян.7: both grow with upgrade/power; step 2 none). «Без тормозов» and
## «Рефлекс Палова» are outside the cap of damage.
## «Разгон» (§8яс, task 44.5, both steps: the lead) speeds the third punch's
## recovery, no longer the strong strike's windup: offered with the grab too.
##
## Task 33.8 (the author on build task-31d: «кажется, что нужно в любом случае
## увеличивать силу перков… но насколько и как, пока понять не могу»; rules §8ян.7:
## a knob for F1): upgrade/power on each upgrade's gain (powered(), the kinds in
## POWERED) - its effect, its card's line and the caps' checks; the knobs
## upgrade/* stay the gains at power 1 (the catalog's «сила 1»).
class_name Upgrades
extends RefCounted

const SERUM := &"serum"
const KAREPIN := &"karepin"
const SERVO := &"servo"
const SYNAPSE := &"synapse"
const REFLEX := &"reflex"
const THRUST := &"thrust"
const TUPOLIN := &"tupolin"
const WINDUP := &"windup"
const HYDRAULICS := &"hydraulics"
const TSIATIM := &"tsiatim"
const RECUPERATOR := &"recuperator"
const DAMPER := &"damper"
const NANOREM := &"nanorem"
const N7 := &"n7"
const NOBRAKES := &"nobrakes"
## Rules §8яо.4-5 (task 34): the dash's two (dash_upgrades.gd: taken, their switches on).
const CHRONOTRAIL := &"chronotrail"
const HARD_LANDING := &"hard_landing"
const DashUps := preload("res://run/dash_upgrades.gd")
const PSYCH_CARDS := preload("res://run/cards/psych.gd")
## Task 67: the levels, their caps and the stages of the opening (no class_name).
const LEVELS := preload("res://run/card_levels.gd")
const TOP := 3
## In the order of the catalog.
const ALL: Array[StringName] = [
	SERUM, KAREPIN, SERVO, SYNAPSE, REFLEX, THRUST, TUPOLIN, WINDUP, HYDRAULICS,
	TSIATIM, RECUPERATOR, DAMPER, NANOREM, N7, NOBRAKES, CHRONOTRAIL, HARD_LANDING,
]
const TITLES: Dictionary[StringName, String] = {
	SERUM: "Сыворотка Неверова",
	KAREPIN: "Карепин",
	SERVO: "Сервошарнир",
	SYNAPSE: "Синапс",
	REFLEX: "Рефлекс Палова",
	THRUST: "Тяга Кораблева",
	TUPOLIN: "Туполинский разгон",
	WINDUP: "Разгон",
	HYDRAULICS: "Гидравлика",
	TSIATIM: "Циатим-46",
	RECUPERATOR: "Рекуператор",
	DAMPER: "Демпфер",
	NANOREM: "Нанорем",
	N7: "Препарат Н-7",
	NOBRAKES: "Без тормозов",
	CHRONOTRAIL: "Хронослед",
	HARD_LANDING: "Жёсткая посадка",
}
## The knobs at upgrade/power 1 (the game's number at 1.5 ÷ 1.5 by the gain, POWERED);
## task 67: the levels' numbers the critic's table (levels.csv, the game's at 1.5).
const TUNING: Dictionary[StringName, float] = {
	## §8б.13: an upgrade after every this many cleared fighting rooms.
	&"reward/upgrade_every": 2.0,
	## Task 33.8 (rules §8ян.7): each upgrade's gain × this (powered()); 1 - the catalog's numbers.
	&"upgrade/power": 1.5,
	## +38 / +75 / +110 health in the game.
	&"upgrade/serum_hp": 25.0,
	&"upgrade/serum_hp_l2": 50.0,
	&"upgrade/serum_hp_l3": 110.0 / 1.5,
	## Added to fists/damage_scale: +23 / +45 / +68 %.
	&"upgrade/karepin": 0.15,
	&"upgrade/karepin_l2": 0.3,
	&"upgrade/karepin_l3": 0.45,
	## fists/range set to this, m: 2.8 / 3.1 / 3.4 in the game (its 4.0 «эталонный» gone).
	&"upgrade/servo_range": 2.6,
	&"upgrade/servo_range_l2": 2.8,
	&"upgrade/servo_range_l3": 3.0,
	## Dash charges more: +1 / +2 / +2 (whole: not grown by the power) ...
	&"upgrade/synapse": 1.0,
	&"upgrade/synapse_l2": 2.0,
	## ... and at 3 the dash's recharge times this (−25 %).
	&"upgrade/synapse_cooldown": 1.0,
	&"upgrade/synapse_cooldown_l3": 0.75,
	## fists/interval and fists/finisher_recovery divided by this: +30 / +55 / +75 %.
	&"upgrade/reflex": 1.2,
	&"upgrade/reflex_l2": 1.0 + 0.55 / 1.5,
	&"upgrade/reflex_l3": 1.5,
	## Task 51 (the author on build task-50: «перк на +34% скорости бега слишком жёсткий»):
	## +15 / +25 / +30 %.
	&"upgrade/thrust": 1.1,
	&"upgrade/thrust_l2": 1.0 + 0.25 / 1.5,
	&"upgrade/thrust_l3": 1.2,
	## The dash longer: +50 / +75 / +75 %.
	&"upgrade/tupolin": 1.0 + 0.5 / 1.5,
	&"upgrade/tupolin_l2": 1.5,
	## Rules §8яс (task 44.5, the catalog on both steps): «Туполинский разгон» hits all
	## on its way for this share of a fist's blow (dev2's effect). Task 65.10 (the author:
	## «облегчить туполинский разгон»): 35 % at upgrade/power 1.5 (60 % before: 0.4);
	## task 67 (the lead, over the critic's 40 / 60 / 80): 25 / 30 / 35 % by level.
	&"upgrade/tupolin_hit": 0.25 / 1.5,
	&"upgrade/tupolin_hit_l2": 0.3 / 1.5,
	&"upgrade/tupolin_hit_l3": 0.35 / 1.5,
	## Rules §8яс (task 44.5, the catalog on both steps): «Разгон» - the recovery after
	## the third blow of a series times this: −55 / −70 / −80 % in the game.
	&"upgrade/windup_recovery": 1.0 - 0.55 / 1.5,
	&"upgrade/windup_recovery_l2": 1.0 - 0.7 / 1.5,
	&"upgrade/windup_recovery_l3": 1.0 - 0.8 / 1.5,
	## player/knockback_scale times this: ×1.3 / ×1.45 / ×1.6 (its ×1.8 gone).
	&"upgrade/hydraulics": 1.2,
	&"upgrade/hydraulics_l2": 1.3,
	&"upgrade/hydraulics_l3": 1.4,
	## Task 44.5 (the critic's v3 fix: the loop's 4.5 s): −20 / −28 / −36 % in the game.
	&"upgrade/tsiatim": 0.867,
	&"upgrade/tsiatim_l2": 1.0 - 0.28 / 1.5,
	&"upgrade/tsiatim_l3": 1.0 - 0.36 / 1.5,
	## Seconds more off the drum's recharge for a swing that touched anyone
	## (the fists' charge strengthened, rules §8в.5): 0.3 / 0.45 / 0.6 s.
	&"upgrade/recuperator": 0.2,
	&"upgrade/recuperator_l2": 0.3,
	&"upgrade/recuperator_l3": 0.4,
	## −23 / −35 / −42 %.
	&"upgrade/damper": 0.85,
	&"upgrade/damper_l2": 1.0 - 0.35 / 1.5,
	&"upgrade/damper_l3": 1.0 - 0.42 / 1.5,
	## Rules §8ж.5 (task 14): «Нанорем» gives back this much health a second (1.5;
	## 2.5 at 3) ...
	&"upgrade/nanorem_rate": 1.0,
	&"upgrade/nanorem_rate_l3": 2.5 / 1.5,
	## ... while the health is under this share of the most, up to it (50 % from 2) ...
	&"upgrade/nanorem_below": 0.3,
	&"upgrade/nanorem_below_l2": 0.5,
	## ... and not for this long after a hit ...
	&"upgrade/nanorem_pause": 3.0,
	## ... and no more than this a room (task 44, §8ян.7: the author's 30, not grown
	## by upgrade/power - not in POWERED; 45 at 3).
	&"upgrade/nanorem_room_cap": 30.0,
	&"upgrade/nanorem_room_cap_l3": 45.0,
	## §8яу.18 (task 50): the fists' damage a unit of psychosis over the floor (+3 / +6 /
	## +8 % for 4 in the game; psy/fists_max the most) ...
	&"upgrade/nobrakes_per": 0.005,
	&"upgrade/nobrakes_per_l2": 0.01,
	&"upgrade/nobrakes_per_l3": 0.02 / 1.5,
	## «Препарат Н-7» (task 81.3, its fists' speed gone - design «Общие механики»): a blow on
	## a stunned or slowed one more a unit (+2 / +3 / +4 %; its own cap psy/held_max +60 %).
	&"upgrade/n7_per": 0.02 / 1.5,
	&"upgrade/n7_per_l2": 0.03 / 1.5,
	&"upgrade/n7_per_l3": 0.04 / 1.5,
	## «Хронослед» (dash_upgrades.gd): its hurt a second at the default power (10 / 15 /
	## 20), its strip's seconds (3 / 3 / 4), the enemies' slow in it (none / 30 / 50 %).
	&"chronotrail/dps_l2": 15.0,
	&"chronotrail/dps_l3": 20.0,
	&"chronotrail/sec_l3": 4.0,
	&"chronotrail/slow_l2": 0.3,
	&"chronotrail/slow_l3": 0.5,
	## Task 67 (levels.csv, level 3 «снаряды в ней тоже»): the enemies' shots slowed in it.
	&"chronotrail/shots_l3": 1.0,
	## «Жёсткая посадка»: its share of a fist (a third / a half / a half), its radius
	## (2.5 / 2.5 / 3 m), its stun at 3 (the floor cracks: 0.5 s).
	&"hard_landing/share_l2": 0.5,
	&"hard_landing/radius_l3": 3.0,
	&"hard_landing/stun_l3": 0.5,
}
## The modifiers of the run's upgrades are this source's.
const SOURCE := &"upgrades"
## The cards of a choice.
const CHOICE := 3
const DRUM_KEY := &"drum/cooldown"
const KNOCKBACK_KEY := &"player/knockback_scale"
const EPS := 0.0001
## Task 33.8: how upgrade/power takes each knob's gain (at 1.5) - ADD the number ×
## power (+0.15 → +0.225); COUNT the same, rounded (+25 health → +38); WHOLE the same,
## whole ones only; UP a factor's part over 1 × power (×1.2 → ×1.3); DOWN a factor's
## part under 1 × power (×0.8 → ×0.7), never under DOWN_LEAST; RANGE the reach over
## the fists' base (2.2 → 2.6 m: → 2.8). The rest (the thresholds and the pause of
## «Нанорем», the whole charges of «Синапс» - task 67: 2 at level 2 never 3) as they are.
const POWER := &"upgrade/power"
enum Gain { ADD, COUNT, WHOLE, UP, DOWN, RANGE }
const POWERED: Dictionary[StringName, Gain] = {
	&"upgrade/serum_hp": Gain.COUNT, &"upgrade/karepin": Gain.ADD, &"upgrade/servo_range": Gain.RANGE,
	&"upgrade/reflex": Gain.UP, &"upgrade/thrust": Gain.UP,
	&"upgrade/tupolin": Gain.UP, &"upgrade/hydraulics": Gain.UP,
	&"upgrade/tupolin_hit": Gain.ADD, &"upgrade/windup_recovery": Gain.DOWN,
	&"upgrade/tsiatim": Gain.DOWN, &"upgrade/recuperator": Gain.ADD, &"upgrade/damper": Gain.DOWN,
	&"upgrade/nanorem_rate": Gain.ADD, &"upgrade/n7_per": Gain.ADD, &"upgrade/nobrakes_per": Gain.ADD,
}
const DOWN_LEAST := 0.05
## Task 67: the run's cards' levels apply() was given (id -> level); the open choice's
## (id -> the level it brings); the card a line is written for and its level.
static var _held: Dictionary = {}
static var _offered: Dictionary = {}
static var _line_id: StringName = &""
static var _line_level: int = -1
## A knob's card (its id: «upgrade/<id>…»), found once; a knob at a level, found once.
static var _owners: Dictionary = {}
static var _level_keys: Dictionary = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, default_of(key))


## A knob's default: the old cards' (TUNING), the tables', the dash's two's.
static func default_of(key: StringName) -> float:
	if TUNING.has(key):
		return TUNING[key]
	if StyleCards.has_knob(key):
		return StyleCards.default_of(key)
	return float(DashUps.TUNING.get(key, Tuning.default_of(key)))


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	for key in StyleCards.knobs():
		tuned(key)
	LEVELS.register()


## Task 33.8: upgrade/power now, never under 0.
static func power() -> float:
	return maxf(tuned(POWER), 0.0)


## Task 33.8: `key`'s number at its card's level (leveled()) with upgrade/power on its
## gain (POWERED); a knob not there as it is.
static func powered(key: StringName) -> float:
	var value := leveled(key)
	var by := power()
	# §8яс (the lead): step 2's cards grow with the power as the old ones (their gains in their tables).
	var gain: int = POWERED[key] if POWERED.has(key) else StyleCards.gain_of(key)
	if gain < 0:
		return value
	match gain:
		Gain.ADD:
			return value * by
		Gain.COUNT:
			return float(roundi(value * by))
		Gain.WHOLE:
			return float(floori(value * by + EPS))
		Gain.UP:
			return 1.0 + (value - 1.0) * by
		Gain.DOWN:
			return maxf(1.0 - (1.0 - value) * by, DOWN_LEAST)
	var base := Tuning.base(&"fists/range", Fists.TUNING[&"fists/range"])
	return base + (value - base) * by


## powered(`key`) at `level` of its card.
static func powered_at(key: StringName, level: int) -> float:
	return _at(owner_of(key), level, func() -> float: return powered(key))


## Task 67: `key`'s number at the level of card `id` now (&"": the knob's own card,
## owner_of): its `_l3`/`_l2` knob at or under the level, else the knob itself. A
## card's own knob (upgrade/…) as tuned; a system's knob (bolt/stacks, comedown/sec:
## its card lays it - SET - from this) its base, never what the card laid on it.
static func leveled(key: StringName, id: StringName = &"") -> float:
	var card := id if id != &"" else owner_of(key)
	var at := level_key(key, level_now(card)) if card != &"" else key
	if String(at).begins_with("upgrade/"):
		return tuned(at)
	return Tuning.base(at, default_of(at))


## leveled(`key`, `id`) at `level`.
static func leveled_at(key: StringName, level: int, id: StringName = &"") -> float:
	var card := id if id != &"" else owner_of(key)
	return _at(card, level, func() -> float: return leveled(key, card))


## `read` with card `id` at `level` (as a line is written).
static func _at(id: StringName, level: int, read: Callable) -> float:
	var before := [_line_id, _line_level]
	_line_id = id
	_line_level = level
	var value: float = read.call()
	_line_id = before[0]
	_line_level = before[1]
	return value


## The knob of `key` at `level`: its `_l<k>` with the most k ≤ level that is a knob.
static func level_key(key: StringName, level: int) -> StringName:
	if level < 2:
		return key
	var at := "%s|%d" % [key, level]
	if _level_keys.has(at):
		return _level_keys[at]
	var found := key
	for k in range(mini(level, TOP), 1, -1):
		var name := StringName("%s_l%d" % [key, k])
		if TUNING.has(name) or StyleCards.has_knob(name):
			found = name
			break
	_level_keys[at] = found
	return found


## The level card `id` is read at now: the line's while one is written, else the
## level the run holds (1 for one not held).
static func level_now(id: StringName) -> int:
	if id == &"":
		return 1
	if id == _line_id and _line_level >= 1:
		return mini(_line_level, TOP)
	return clampi(int(_held.get(id, 1)), 1, TOP)


## §8яу.25: the card whose own knob `key` is (upgrade/<id> or upgrade/<id>_…), &"" none.
static func owner_of(key: StringName) -> StringName:
	if _owners.has(key):
		return _owners[key]
	var found := &""
	var text := String(key)
	if text.begins_with("upgrade/"):
		var rest := text.trim_prefix("upgrade/")
		for id: StringName in ALL + StyleCards.all_ids():
			if (rest == String(id) or rest.begins_with(String(id) + "_")) and String(id).length() > String(found).length():
				found = id
	_owners[key] = found
	return found


## The level the run holds of card `id` (0 none), as apply() was given.
static func level_of(id: StringName) -> int:
	return int(_held.get(id, 0))


## The open choice's levels (id -> the level each brings; the director's as it
## offers); {} none open.
static func offer_levels(levels: Dictionary) -> void:
	_offered = levels.duplicate()


## The level card `id` comes at in the choice open now (one up of the held one with none given).
static func offered_level(id: StringName) -> int:
	return int(_offered.get(id, LEVELS.offer_level(id, level_of(id))))


## The line of `id` on its card at `level` (-1: as the run holds it).
static func line(id: StringName, level: int = -1) -> String:
	var before := [_line_id, _line_level]
	_line_id = id
	_line_level = level
	var text := _line(id)
	_line_id = before[0]
	_line_level = before[1]
	return text


## The line of `id` on its card, with the numbers of the knobs at its level (the
## catalog's at their defaults and upgrade/power 1; task 33.8: by the power).
static func _line(id: StringName) -> String:
	match id:
		SERUM:
			# §8яд (task 25, section 6): one rule - +25 to the maximum, those 25 full at once.
			return "Максимум здоровья +%d. Столько же лечит сразу." % roundi(powered(&"upgrade/serum_hp"))
		KAREPIN:
			return "Урон кулака и сильного удара +%d%%." % _percent(powered(&"upgrade/karepin"))
		SERVO:
			return "Кулак достаёт на %s м вместо %s." % [_metres(powered(&"upgrade/servo_range")), _metres(Tuning.base(&"fists/range", Fists.TUNING[&"fists/range"]))]
		SYNAPSE:
			var charges := roundi(leveled(&"upgrade/synapse"))
			var cut := 1.0 - leveled(&"upgrade/synapse_cooldown")
			return "+%d %s рывка.%s" % [charges, "заряд" if charges == 1 else "заряда", " Перезарядка рывка −%d%%." % _percent(cut) if cut > EPS else ""]
		REFLEX:
			return "Кулак бьёт на %d%% чаще." % _percent(powered(&"upgrade/reflex") - 1.0)
		THRUST:
			return "Скорость бега +%d%%." % _percent(powered(&"upgrade/thrust") - 1.0)
		TUPOLIN:
			var longer := powered(&"upgrade/tupolin") - 1.0
			return "Рывок на %d%% длиннее и бьёт всех на пути: %d%% урона кулака." % [_percent(longer), _percent(powered(&"upgrade/tupolin_hit"))]
		WINDUP:
			return "Пауза после третьего удара серии короче на %d%%." % _percent(1.0 - powered(&"upgrade/windup_recovery"))
		HYDRAULICS:
			# The catalog's «вдвое» of ×1.4: under the enemy's friction the way goes as its square.
			var farther := pow(powered(&"upgrade/hydraulics"), 2.0)
			return "Отброшенный враг летит вдвое дальше." if absf(farther - 2.0) < 0.05 else "Отброшенный враг летит в %s раза дальше." % _metres(snappedf(farther, 0.1))
		TSIATIM:
			return "Перезарядка барабана −%d%%." % _percent(1.0 - powered(&"upgrade/tsiatim"))
		RECUPERATOR:
			return "Каждый попавший взмах кулака снимает с перезарядки барабана ещё %s с." % _metres(powered(&"upgrade/recuperator"))
		DAMPER:
			return "Входящий урон −%d%%." % _percent(1.0 - powered(&"upgrade/damper"))
		NANOREM:
			return "Ниже %d%% здоровья лечит %s в секунду, до %d за комнату. После удара — пауза %s с." % [
				roundi(leveled(&"upgrade/nanorem_below") * 100.0), _metres(powered(&"upgrade/nanorem_rate")),
				roundi(leveled(&"upgrade/nanorem_room_cap")), _metres(tuned(&"upgrade/nanorem_pause")),
			]
		N7:
			return "Чем выше психоз, тем сильнее удар по оглушённому и замедленному: +%s, до +%d%%." % [PSYCH_CARDS.per_units(powered(&"upgrade/n7_per") * PSYCH_CARDS.ladder(), 1), _percent(PSYCH_CARDS.held_max())]
		NOBRAKES:
			return "Чем выше психоз, тем сильнее кулак: +%s." % PSYCH_CARDS.per_units(powered(&"upgrade/nobrakes_per") * PSYCH_CARDS.ladder(), 4)
		CHRONOTRAIL:
			var slow := leveled(&"chronotrail/slow", CHRONOTRAIL)
			return "Рывок оставляет след на %s с: враги в нём получают %d урона в секунду%s." % [
				_metres(leveled(&"chronotrail/sec", CHRONOTRAIL)), roundi(leveled(&"chronotrail/dps", CHRONOTRAIL) * DashUps.power_share()),
				" и замедлены на %d%%" % _percent(slow) if slow > EPS else ""]
		HARD_LANDING:
			var share := leveled(&"hard_landing/share", HARD_LANDING) * DashUps.power_share()
			var part := "половина" if is_equal_approx(share, 0.5) else ("треть" if absf(share - 1.0 / 3.0) < 0.005 else "%d%%" % _percent(share))
			var stun := leveled(&"hard_landing/stun", HARD_LANDING)
			return "В конце рывка удар вокруг на %s м: %s урона кулака и отброс.%s" % [
				_metres(leveled(&"hard_landing/radius", HARD_LANDING)), part, " Пол трескается: оглушение %s с." % _metres(stun) if stun > EPS else ""]
	return StyleCards.line(id)


## The card of `id` for CardChoiceScreen; a perk of the teacher (rules §8л.12)
## is marked "teacher": true. Task 67 (game-developer-3's contract, ui/card_level.gd):
## a card with levels says "level" (the open choice's level while one is open and
## holds it, else the held one), "level_from" (held before it, 0 new), "level_cap"
## (the run's ceiling), "level_top" and, for a rise, "line_from" (its line at the held
## level); one with none (a perk, a rung, a crossing) "level" -1.
static func card(id: StringName) -> Dictionary:
	if TeacherTasks.is_perk(id):
		return {"id": id, "kind": CardFrame.UPGRADE, "title": TeacherTasks.perk_title(id), "line": TeacherTasks.perk_line(id), "teacher": true, "level": -1}
	if not LEVELS.has_levels(id):
		return {"id": id, "kind": CardFrame.UPGRADE, "title": title_of(id), "line": line(id), "level": -1}
	var held := level_of(id)
	var shown := int(_offered[id]) if _offered.has(id) else maxi(held, 1)
	var from := held if _offered.has(id) else shown
	var out := {
		"id": id, "kind": CardFrame.UPGRADE, "title": title_of(id), "line": line(id, shown),
		"level": shown, "level_from": from, "level_cap": LEVELS.cap(id), "level_top": TOP,
	}
	if from >= 1 and from < shown:
		out["line_from"] = line(id, from)
	return out


## Task 67: card `id` as held at `level` (the pause's «Прокачка», the run's summary -
## a run's taken map, whatever apply() last laid): its level, its line at it; no rise.
static func held_card(id: StringName, level: int) -> Dictionary:
	var out := card(id)
	if int(out.get("level", -1)) >= 1 and level >= 1:
		var at := mini(level, TOP)
		out["level"] = at
		out["level_from"] = at
		out["line"] = line(id, at)
		out.erase("line_from")
	return out


## The title of `id`, an upgrade's or a teacher's perk's.
static func title_of(id: StringName) -> String:
	if TeacherTasks.is_perk(id):
		return TeacherTasks.perk_title(id)
	return TITLES[id] if TITLES.has(id) else StyleCards.title(id)


## The upgrades a choice may hold at this step: ALL; at step 2 StyleCards' too.
static func pool() -> Array[StringName]:
	var out: Array[StringName] = ALL.duplicate()
	if Styles.step() >= 2:
		out.append_array(StyleCards.offered_ids())
	return out


## What a choice may offer now (§8б.14): every upgrade under its level's cap (task
## 67: CardLevels.cap - the stage of the opening; the copies' «Раз» gone) and not at
## a cap of §8б.15. `taken`: id -> level. `teacher_perks`: the teacher's perks of the
## run's pool (rules §8л.12: fixed at the shelter's door), each once a run.
static func candidates(taken: Dictionary, teacher_perks: Array[StringName] = []) -> Array[StringName]:
	var out: Array[StringName] = []
	for perk in teacher_perks:
		if int(taken.get(perk, 0)) <= 0 and not out.has(perk):
			out.append(perk)
	for id in pool():
		var level: int = taken.get(id, 0)
		if level >= LEVELS.cap(id):
			continue
		if id == KAREPIN and level > 0 and punch(level) >= minf(TierRewards.punch_cap(), LEVELS.fists_max()) - EPS:
			continue
		if id == TSIATIM and level > 0 and drum_factor(level) * drum_base() <= TierRewards.drum_floor() + EPS:
			continue
		out.append(id)
	return out


## Rules §8у.13 (task 21): the cards of a choice now - CHOICE, one more with
## the teacher's «Выбор из четырёх» (tier 3) bought.
static func choice_size() -> int:
	return CHOICE + (1 if MetaPerks.steps_acting(&"choice_four") > 0 else 0)


## choice_size() different upgrades of candidates(taken, teacher_perks), drawn by
## `rng`; fewer when fewer are left. Those in `exclude` not drawn (the reroll's
## cards before, §8л). Rules §8яс.4: `leading` (Styles.leading: &"" off or before the
## first card of a style) - one card of it first while the bag holds one, the rest
## as ever, it on a place of its own; &"" draws as before §8яс, roll for roll.
## Step 2: `due` a crossing on a place of its own instead of a random card (once:
## Styles.draw_upgrades). §8яс.25 (task 65.4): no card beside one that covers it
## (covers()) - each card drawn takes those out of the bag, another comes in their
## stead; the due crossing goes first, so what it covers never comes.
static func draw(taken: Dictionary, rng: RandomNumberGenerator, teacher_perks: Array[StringName] = [], exclude: Array[StringName] = [], leading: StringName = &"", due: StringName = &"") -> Array[StringName]:
	var bag := candidates(taken, teacher_perks)
	for id in exclude:
		bag.erase(id)
	var known := {}
	var crossing := due != &"" and bag.has(due)
	if crossing:
		bag.erase(due)
		_part(bag, due, known)
	var placed: Array[StringName] = []
	var lead := Styles.draw_one(bag, leading, rng)
	if lead != &"":
		_part(bag, lead, known)
		placed.append(lead)
	if crossing:
		placed.append(due)
	var out: Array[StringName] = []
	while out.size() < choice_size() - placed.size() and not bag.is_empty():
		var id: StringName = bag.pop_at(rng.randi_range(0, bag.size() - 1))
		_part(bag, id, known)
		out.append(id)
	for id in placed:
		out.insert(rng.randi_range(0, out.size()), id)
	return out


## §8яс.25 (task 65.4): card `a` covers card `b` - `b` gives something, and `a` gives
## all of it, no weaker (_no_weaker), as each at level 1 (effects()): «Вездеход» (+1
## dash charge, +25 health) covers «Синапс» ур. 1 (+1 dash charge).
static func covers(a: StringName, b: StringName) -> bool:
	return a != b and _covers(effects(a), effects(b))


## What card `id` alone gives: the modifiers apply() lays for it at level 1 - key ->
## {Tuning.Op: value} (ADD summed, MUL multiplied, SET the last); {} for a card that
## lays none (a teacher's perk).
static func effects(id: StringName) -> Dictionary:
	var out := {}
	var add := func(key: StringName, op: Tuning.Op, value: float) -> void:
		var ways: Dictionary = out.get_or_add(key, {})
		if not ways.has(op):
			ways[op] = value
		elif op == Tuning.Op.ADD:
			ways[op] += value
		elif op == Tuning.Op.MUL:
			ways[op] *= value
		else:
			ways[op] = value
	var before := [_held, _line_id, _line_level]
	_held = {id: 1}
	_line_id = id
	_line_level = 1
	_lay({id: 1}, add)
	_held = before[0]
	_line_id = before[1]
	_line_level = before[2]
	return out


## `by` gives everything `of` gives (effects()), no weaker; never for an `of` of nothing.
static func _covers(by: Dictionary, of: Dictionary) -> bool:
	if of.is_empty():
		return false
	for key: StringName in of:
		var mine: Dictionary = by.get(key, {})
		for op: int in of[key]:
			if not mine.has(op) or not _no_weaker(op, mine[op], of[key][op]):
				return false
	return true


## A modifier `mine` against `theirs` of the same key and way: an ADD or a MUL (its
## part over or under 1) the same sign and no smaller; a SET the same number.
static func _no_weaker(op: int, mine: float, theirs: float) -> bool:
	if op == Tuning.Op.SET:
		return is_equal_approx(mine, theirs)
	if op == Tuning.Op.MUL:
		mine -= 1.0
		theirs -= 1.0
	return signf(mine) == signf(theirs) and absf(mine) >= absf(theirs) - EPS


## §8яс.25: out of `bag` every card that covers `id` or that `id` covers (`known`:
## the draw's effects() by id, filled as they are asked).
static func _part(bag: Array[StringName], id: StringName, known: Dictionary) -> void:
	var of := func(card: StringName) -> Dictionary:
		if not known.has(card):
			known[card] = effects(card)
		return known[card]
	var mine: Dictionary = of.call(id)
	for other: StringName in bag.duplicate():
		var theirs: Dictionary = of.call(other)
		if _covers(mine, theirs) or _covers(theirs, mine):
			bag.erase(other)


## Lays the modifiers of `taken` (id -> level, RunState.upgrades) on the knobs, the
## ones before gone. Task 79.7: the knobs tell only what changed in all (Tuning's
## hold): the serum's player/max_hp no longer drops and comes back at each card.
static func apply(taken: Dictionary) -> void:
	Tuning.hold_changes()
	clear()
	_held = taken.duplicate()
	_lay(taken, func(key: StringName, op: Tuning.Op, value: float) -> void: Tuning.add_modifier(SOURCE, key, op, value))
	Tuning.release_changes()


## The modifiers of `taken` (id -> level), each through `add` (key, op, value) at its
## card's level (_held): apply()'s on the knobs, effects()' counted.
static func _lay(taken: Dictionary, add: Callable) -> void:
	var has := func(id: StringName) -> bool: return int(taken.get(id, 0)) > 0
	if has.call(SERUM):
		add.call(&"player/max_hp", Tuning.Op.ADD, powered(&"upgrade/serum_hp"))
	if has.call(KAREPIN):
		add.call(&"fists/damage_scale", Tuning.Op.ADD, punch(level_now(KAREPIN)))
	if has.call(SERVO):
		add.call(&"fists/range", Tuning.Op.SET, powered(&"upgrade/servo_range"))
	if has.call(SYNAPSE):
		add.call(&"player/dash_charges", Tuning.Op.ADD, leveled(&"upgrade/synapse"))
		var cooldown := leveled(&"upgrade/synapse_cooldown")
		if not is_equal_approx(cooldown, 1.0):
			add.call(&"player/dash_cooldown", Tuning.Op.MUL, maxf(cooldown, 0.0))
	if has.call(REFLEX):
		var tempo := maxf(powered(&"upgrade/reflex"), EPS)
		add.call(&"fists/interval", Tuning.Op.MUL, 1.0 / tempo)
		add.call(&"fists/finisher_recovery", Tuning.Op.MUL, 1.0 / tempo)
	if has.call(THRUST):
		add.call(&"player/speed", Tuning.Op.MUL, powered(&"upgrade/thrust"))
	if has.call(TUPOLIN):
		add.call(&"player/dash_speed", Tuning.Op.MUL, powered(&"upgrade/tupolin"))
		# §8яс.11 (both steps): and it strikes those on its way (dash_upgrades.gd).
		add.call(&"tupolin/hit", Tuning.Op.SET, powered(&"upgrade/tupolin_hit"))
	if has.call(WINDUP):
		# §8яс (task 44.5, both steps): the third punch's recovery (Fists.MIN_RECOVERY its floor).
		add.call(&"fists/finisher_recovery", Tuning.Op.MUL, powered(&"upgrade/windup_recovery"))
	if has.call(HYDRAULICS):
		add.call(KNOCKBACK_KEY, Tuning.Op.MUL, powered(&"upgrade/hydraulics"))
	if has.call(TSIATIM):
		add.call(DRUM_KEY, Tuning.Op.MUL, drum_factor(level_now(TSIATIM)))
	if has.call(DAMPER):
		add.call(&"player/damage_taken_scale", Tuning.Op.MUL, powered(&"upgrade/damper"))
	# §8яу.18: the fourth style's two - rates a unit over the floor (PsychEffects).
	if has.call(NOBRAKES):
		add.call(&"psy/fists_per", Tuning.Op.ADD, powered(&"upgrade/nobrakes_per"))
	if has.call(N7):
		add.call(&"psy/held_per", Tuning.Op.ADD, powered(&"upgrade/n7_per"))
	# §8яо.4-5 (task 34): the dash's two act by their switches (dash_upgrades.gd), task 67
	# their numbers at the level laid on them.
	if has.call(CHRONOTRAIL):
		add.call(&"chronotrail/on", Tuning.Op.SET, 1.0)
		for key: StringName in [&"chronotrail/dps", &"chronotrail/sec", &"chronotrail/slow", &"chronotrail/shots"]:
			add.call(key, Tuning.Op.SET, leveled(key, CHRONOTRAIL))
	if has.call(HARD_LANDING):
		add.call(&"hard_landing/on", Tuning.Op.SET, 1.0)
		for key: StringName in [&"hard_landing/share", &"hard_landing/radius", &"hard_landing/stun"]:
			add.call(key, Tuning.Op.SET, leveled(key, HARD_LANDING))
	# §8яс.11: step 2's cards and rungs by their tables.
	StyleCards.apply(taken, add)


## Takes the run's upgrades off the knobs (a new run).
static func clear() -> void:
	Tuning.remove_modifiers(SOURCE)
	_held = {}
	_offered = {}


## The fists' damage from «Карепин» at `level` (0 none), a share: never past the cap
## (§8б.15, §8ян.7: TierRewards.punch_cap()), nor past the cards' fists of task 67
## (LEVELS.fists_max: `upgrade/fists_max`).
static func punch(level: int) -> float:
	if level <= 0:
		return 0.0
	return minf(minf(powered_at(&"upgrade/karepin", level), TierRewards.punch_cap()), LEVELS.fists_max())


## The factor of the drum's recharge from «Циатим-46» at `level` (0 none): never so
## far that the recharge comes under the floor (§8б.15, §8ян.7: TierRewards.drum_floor()).
static func drum_factor(level: int) -> float:
	if level <= 0:
		return 1.0
	var factor := powered_at(&"upgrade/tsiatim", level)
	var base := drum_base()
	if base <= 0.0:
		return factor
	return clampf(maxf(factor, TierRewards.drum_floor() / base), 0.0, 1.0)


## The drum's recharge before the upgrades, s (task 33.8: the loop's
## drum/cooldown_scale on top, outside the cap - as the fists' charge).
static func drum_base() -> float:
	return Tuning.base(DRUM_KEY, DrumController.TUNING[DRUM_KEY])


## «Нанорем» at `level` (rules §8ж.5): the share of the most health it gives back up
## to - upgrade/nanorem_below at the level; 0 not taken.
static func nanorem_threshold(level: int) -> float:
	if level <= 0:
		return 0.0
	return leveled_at(&"upgrade/nanorem_below", level)


## «Нанорем»'s tick on `health` (rules §8ж.5; RunDirector's past its pause after a
## hit): upgrade/nanorem_rate a second while under its threshold, up to it; task 44
## (§8ян.7) - upgrade/nanorem_room_cap a room at most, counted from the room's first
## tick (run.nanorem_room, its room run.nanorem_room_at: a new level or room anew).
static func nanorem_heal(run: RunState, health: Health, delta: float) -> void:
	var level := int(run.upgrades.get(NANOREM, 0))
	var threshold := nanorem_threshold(level)
	if threshold <= 0.0 or health == null or health.is_dead():
		return
	var here := Vector2i(run.level, run.room)
	if run.nanorem_room_at != here:
		run.nanorem_room_at = here
		run.nanorem_room = 0.0
	var cap := health.max_hp * threshold
	var left := leveled_at(&"upgrade/nanorem_room_cap", level) - run.nanorem_room
	if health.hp >= cap or left <= 0.0:
		return
	var before := health.hp
	health.heal(minf(minf(powered_at(&"upgrade/nanorem_rate", level) * delta, cap - health.hp), left))
	run.nanorem_room += health.hp - before
	run.nanorem_healed += health.hp - before


## The fists from the upgrades of `taken` (§8б.24, at the door of the boss):
## the damage factor, the tempo factor, and their product.
static func fists_factors(taken: Dictionary) -> Dictionary:
	var damage := 1.0 + punch(int(taken.get(KAREPIN, 0)))
	var reflex := int(taken.get(REFLEX, 0))
	var tempo := maxf(powered_at(&"upgrade/reflex", reflex), EPS) if reflex > 0 else 1.0
	return {"damage": damage, "tempo": tempo, "product": damage * tempo}


## The upgrades taken, in the catalog's order: «Карепин» ур. 2 · «Синапс».
static func list_text(taken: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in ALL + StyleCards.all_ids():
		var level: int = taken.get(id, 0)
		if level <= 0:
			continue
		parts.append("«%s»%s" % [title_of(id), " ур. %d" % level if level > 1 else ""])
	# The teacher's perks after them (rules §8л.12), once each.
	for perk: StringName in TeacherTasks.PERKS:
		if int(taken.get(perk, 0)) > 0:
			parts.append("«%s»" % TeacherTasks.perk_title(perk))
	return " · ".join(parts)


## A share as whole percent: 0.225 -> 23 (snapped first: a float's last bit never
## turns a half down).
static func _percent(share: float) -> int:
	return roundi(snappedf(share * 100.0, 0.001))


## 2.8 -> "2,8"; 3.0 -> "3"; 0.375 -> "0,38" (the catalog writes a decimal comma).
static func _metres(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	var tenths := is_equal_approx(value, snappedf(value, 0.1))
	return ("%.1f" % value if tenths else "%.2f" % snappedf(value, 0.01)).replace(".", ",")
