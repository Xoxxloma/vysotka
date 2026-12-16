## The upgrades of a run (rules §8б.13-16, task 8): numbers for the whole run, a
## choice of three after every second cleared fighting room. Each is laid as
## modifiers of the knobs (Tuning.add_modifier, source SOURCE), all of them anew
## from what the run has taken (apply); the run director does the rest - the
## serum's heal, the recuperator, the nanorem (its heal under a threshold, rules
## §8ж.5). §8яу.18 (task 50): «Без тормозов» and «Препарат Н-7» the fourth style's -
## their rates a unit of psychosis over the floor (PsychEffects lays them live).
## Names and lines: docs/catalog.md («Улучшения»); numbers: knobs upgrade/*.
##
## The caps (§8б.15): the fists' damage from upgrades not over TierRewards.punch_cap();
## from a shot to the drum ready not under TierRewards.drum_floor(), whatever
## cuts it (§8ян.7: both grow with upgrade/power). «Без тормозов» and «Рефлекс
## Палова» are outside the cap of damage.
## «Разгон» (§8яс, task 44.5, both steps: the lead) speeds the third punch's
## recovery, no longer the strong strike's windup: offered with the grab too.
##
## Task 33.8 (the author on build task-31d: «кажется, что нужно в любом случае
## увеличивать силу перков… но насколько и как, пока понять не могу»; rules §8ян.7:
## a knob for F1): upgrade/power on each upgrade's gain (powered(), the kinds in
## POWERED) - its effect, its card's line and the caps' checks; the knobs
## upgrade/* stay the gains at power 1 (the catalog's).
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
## Rules §8яу.25-30 (task 50): the cards' rarity (run/rarity.gd) - its factor on a
## card's own knobs in powered(), the taken copies' (apply's `rarities`) or the
## offered card's (line(), card() while a choice is open: offer_rarity()).
const RARITY := preload("res://run/rarity.gd")
## In the order of the catalog.
const ALL: Array[StringName] = [
	SERUM, KAREPIN, SERVO, SYNAPSE, REFLEX, THRUST, TUPOLIN, WINDUP, HYDRAULICS,
	TSIATIM, RECUPERATOR, DAMPER, NANOREM, N7, NOBRAKES, CHRONOTRAIL, HARD_LANDING,
]
## Not offered while the grab is on (no strong strike) - none since §8яс (task 44.5:
## «Разгон» the third punch's recovery now, on both steps - the lead).
const NOT_OFFERED: Array[StringName] = []
## How many times a run may take each (the column «Раз»); 0: no limit.
const TIMES: Dictionary[StringName, int] = {
	SERUM: 2, KAREPIN: 2, SERVO: 1, SYNAPSE: 2, REFLEX: 2, THRUST: 2, TUPOLIN: 1, WINDUP: 2,
	HYDRAULICS: 1, TSIATIM: 2, RECUPERATOR: 1, DAMPER: 2, NANOREM: 2, N7: 2, NOBRAKES: 2,
	CHRONOTRAIL: 1, HARD_LANDING: 1,
}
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
const TUNING: Dictionary[StringName, float] = {
	## §8б.13: an upgrade after every this many cleared fighting rooms.
	&"reward/upgrade_every": 2.0,
	## Task 33.8 (rules §8ян.7): each upgrade's gain × this (powered()); 1 - the catalog's numbers.
	&"upgrade/power": 1.5,
	&"upgrade/serum_hp": 25.0,
	## Added to fists/damage_scale.
	&"upgrade/karepin": 0.15,
	## fists/range set to this, m.
	&"upgrade/servo_range": 2.8,
	&"upgrade/synapse": 1.0,
	## fists/interval and fists/finisher_recovery divided by this.
	&"upgrade/reflex": 1.2,
	## Task 51 (the author on build task-50: «перк на +34% скорости бега слишком жёсткий»): 1.15 before.
	&"upgrade/thrust": 1.1,
	&"upgrade/tupolin": 1.5,
	## Rules §8яс (task 44.5, the catalog on both steps): «Туполинский разгон» hits all
	## on its way for this share of a fist's blow (dev2's effect). Task 65.10 (the author:
	## «облегчить туполинский разгон»): 35 % at upgrade/power 1.5 (60 % before: 0.4).
	&"upgrade/tupolin_hit": 0.35 / 1.5,
	## Rules §8яс (task 44.5, the catalog on both steps): «Разгон» - the recovery after
	## the third blow of a series times this (−55 % in the game: 0.45 -> 0.20 s; dev1's effect).
	&"upgrade/windup_recovery": 1.0 - 0.55 / 1.5,
	## player/knockback_scale times this.
	&"upgrade/hydraulics": 1.4,
	## Task 44.5 (the critic's v3 fix: the loop's 4.5 s): −20 % in the game.
	&"upgrade/tsiatim": 0.867,
	## Seconds more off the drum's recharge for a swing that touched anyone
	## (the fists' charge strengthened, rules §8в.5; the loop's is game-developer2's).
	&"upgrade/recuperator": 0.3,
	&"upgrade/damper": 0.85,
	## Rules §8ж.5 (task 14): «Нанорем» gives back this much health a second ...
	&"upgrade/nanorem_rate": 1.0,
	## ... while the health is under this share of the most, up to it (taken
	## twice: the second share) ...
	&"upgrade/nanorem_below": 0.3,
	&"upgrade/nanorem_below_2": 0.5,
	## ... and not for this long after a hit ...
	&"upgrade/nanorem_pause": 3.0,
	## ... and no more than this a room (task 44, §8ян.7: the author's 30, not grown
	## by upgrade/power - not in POWERED).
	&"upgrade/nanorem_room_cap": 30.0,
	## §8яу.18 (task 50): the fists' damage a unit of psychosis over the floor (+3 % for 4 in the game) ...
	&"upgrade/nobrakes_per": 0.005,
	## ... and their speed (+1 % a unit in the game).
	&"upgrade/n7_per": 0.00667,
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
## whole ones only (+1 dash charge stays +1 till power 2); UP a factor's part over 1
## × power (×1.2 → ×1.3); DOWN a factor's part under 1 × power (×0.8 → ×0.7), never
## under DOWN_LEAST; RANGE the reach over the fists' base (2.2 → 2.8 m: → 3.1). The
## rest (the thresholds and the pause of «Нанорем», the price of «Без тормозов») as
## they are.
const POWER := &"upgrade/power"
enum Gain { ADD, COUNT, WHOLE, UP, DOWN, RANGE }
const POWERED: Dictionary[StringName, Gain] = {
	&"upgrade/serum_hp": Gain.COUNT, &"upgrade/karepin": Gain.ADD, &"upgrade/servo_range": Gain.RANGE,
	&"upgrade/synapse": Gain.WHOLE, &"upgrade/reflex": Gain.UP, &"upgrade/thrust": Gain.UP,
	&"upgrade/tupolin": Gain.UP, &"upgrade/hydraulics": Gain.UP,
	&"upgrade/tupolin_hit": Gain.ADD, &"upgrade/windup_recovery": Gain.DOWN,
	&"upgrade/tsiatim": Gain.DOWN, &"upgrade/recuperator": Gain.ADD, &"upgrade/damper": Gain.DOWN,
	&"upgrade/nanorem_rate": Gain.ADD, &"upgrade/n7_per": Gain.ADD, &"upgrade/nobrakes_per": Gain.ADD,
}
const DOWN_LEAST := 0.05
## Rarity: the taken copies' levels (id -> Array of ints) apply() was given; the open
## choice's levels (id -> int); the card a line is written for and its level.
static var _taken_levels: Dictionary = {}
static var _offered: Dictionary = {}
static var _line_id: StringName = &""
static var _line_level: int = -1
## A knob's card (its id: «upgrade/<id>…»), found once.
static var _owners: Dictionary = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key] if TUNING.has(key) else StyleCards.default_of(key))


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	for key in StyleCards.knobs():
		tuned(key)
	RARITY.register()


## Task 33.8: upgrade/power now, never under 0.
static func power() -> float:
	return maxf(tuned(POWER), 0.0)


## Task 33.8: `key`'s number with upgrade/power on its gain (POWERED); a knob not
## there as it is tuned.
static func powered(key: StringName) -> float:
	var value := tuned(key)
	var by := power() * rarity_factor(owner_of(key))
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


## §8яу.25: the card whose own knob `key` is (upgrade/<id> or upgrade/<id>_…), &"" none.
static func owner_of(key: StringName) -> StringName:
	if _owners.has(key):
		return _owners[key]
	var rest := String(key).trim_prefix("upgrade/")
	var found := &""
	for id: StringName in ALL + StyleCards.all_ids():
		if (rest == String(id) or rest.begins_with(String(id) + "_")) and String(id).length() > String(found).length():
			found = id
	_owners[key] = found
	return found


## §8яу.25: the rarity's factor on card `id`'s gain now - the line's level while one
## is written, else the taken copies' mean (1 with none).
static func rarity_factor(id: StringName) -> float:
	if id == &"":
		return 1.0
	if id == _line_id and _line_level >= 0:
		return RARITY.factor(id, _line_level)
	var levels: Array = _taken_levels.get(id, [])
	if levels.is_empty():
		return 1.0
	var total := 0.0
	for level: int in levels:
		total += RARITY.factor(id, level)
	return total / levels.size()


## §8яу.25 (game-developer-3's contract): the level of a taken card `id` - its best copy's.
static func rarity_of(id: StringName) -> int:
	var best := RARITY.COMMON
	for level: int in _taken_levels.get(id, []):
		best = maxi(best, level)
	return best


## The open choice's levels (id -> 0, 1, 2; the director's as it offers); {} none open.
static func offer_rarity(levels: Dictionary) -> void:
	_offered = levels.duplicate()


static func offered_level(id: StringName) -> int:
	return int(_offered.get(id, RARITY.COMMON))


## The line of `id` on its card at rarity `level` (-1: as it is taken).
static func line(id: StringName, level: int = -1) -> String:
	var before := [_line_id, _line_level]
	_line_id = id
	_line_level = level
	var text := _line(id)
	_line_id = before[0]
	_line_level = before[1]
	return text


## The line of `id` on its card, with the numbers of the knobs (the catalog's at
## their defaults and upgrade/power 1; task 33.8: by the power).
static func _line(id: StringName) -> String:
	match id:
		SERUM:
			# §8яд (task 25, section 6): one rule - +25 to the maximum, those 25 full at once.
			return "+%d к здоровью и к максимуму" % roundi(powered(&"upgrade/serum_hp"))
		KAREPIN:
			return "урон удара +%d%%" % _percent(powered(&"upgrade/karepin"))
		SERVO:
			return "дальность удара %s м вместо %s" % [_metres(powered(&"upgrade/servo_range")), _metres(Tuning.base(&"fists/range", Fists.TUNING[&"fists/range"]))]
		SYNAPSE:
			return "+%d заряд рывка" % roundi(powered(&"upgrade/synapse"))
		REFLEX:
			return "скорость атаки +%d%%" % _percent(powered(&"upgrade/reflex") - 1.0)
		THRUST:
			return "скорость бега +%d%%" % _percent(powered(&"upgrade/thrust") - 1.0)
		TUPOLIN:
			var longer := powered(&"upgrade/tupolin") - 1.0
			var dash := "рывок на половину длиннее" if is_equal_approx(longer, 0.5) else "рывок на %d%% длиннее" % _percent(longer)
			return "%s и бьёт всех на пути: %d%% удара кулаком" % [dash, _percent(powered(&"upgrade/tupolin_hit"))]
		WINDUP:
			return "восстановление после третьего удара серии −%d%%" % _percent(1.0 - powered(&"upgrade/windup_recovery"))
		HYDRAULICS:
			# The catalog's «вдвое» of ×1.4: under the enemy's friction the way goes as its square.
			var farther := pow(powered(&"upgrade/hydraulics"), 2.0)
			return "отброшенный враг летит вдвое дальше" if absf(farther - 2.0) < 0.05 else "отброшенный враг летит в %s раза дальше" % _metres(snappedf(farther, 0.1))
		TSIATIM:
			return "перезарядка барабана −%d%%" % _percent(1.0 - powered(&"upgrade/tsiatim"))
		RECUPERATOR:
			return "усиливает зарядку кулаками: ещё −%s с за взмах с попаданием" % _metres(powered(&"upgrade/recuperator"))
		DAMPER:
			return "входящий урон −%d%%" % _percent(1.0 - powered(&"upgrade/damper"))
		NANOREM:
			return "восстанавливает %s здоровья в секунду, пока здоровье ниже %d%%; после удара — пауза %s с; второй раз поднимает порог до %d%%; не больше %d здоровья за комнату" % [
				_metres(powered(&"upgrade/nanorem_rate")), roundi(tuned(&"upgrade/nanorem_below") * 100.0),
				_metres(tuned(&"upgrade/nanorem_pause")), roundi(tuned(&"upgrade/nanorem_below_2") * 100.0),
				roundi(tuned(&"upgrade/nanorem_room_cap")),
			]
		N7:
			return "скорость атаки +%s" % PSYCH_CARDS.per_units(powered(&"upgrade/n7_per"), 1)
		NOBRAKES:
			return "урон кулака +%s" % PSYCH_CARDS.per_units(powered(&"upgrade/nobrakes_per"), 4)
		CHRONOTRAIL:
			return "за рывком на %s с — полоса искажённого времени: %d урона в секунду тем, кто в ней" % [_metres(DashUps.tuned(&"chronotrail/sec")), roundi(DashUps.trail_dps())]
		HARD_LANDING:
			var share := DashUps.landing_share()
			var part := "половина" if is_equal_approx(share, 0.5) else ("треть" if absf(share - 1.0 / 3.0) < 0.005 else "%d%%" % _percent(share))
			return "в конце рывка удар по площади %s м: %s удара кулаком и отброс" % [_metres(DashUps.tuned(&"hard_landing/radius")), part]
	return StyleCards.line(id)


## The card of `id` for CardChoiceScreen; a perk of the teacher (rules §8л.12)
## is marked "teacher": true.
## §8яу.25: its `rarity` (0 common, 1 «отлаженная», 2 «эталонная»; -1 a card with
## none - a teacher's perk, a rung, a crossing, §8яу.26's: game-developer-3's stamps)
## - the open choice's level while one is open and holds it, else the taken one's -
## and its word.
static func card(id: StringName) -> Dictionary:
	if TeacherTasks.is_perk(id):
		return {"id": id, "kind": CardFrame.UPGRADE, "title": TeacherTasks.perk_title(id), "line": TeacherTasks.perk_line(id), "teacher": true, "rarity": -1, "rarity_word": ""}
	var level := offered_level(id) if _offered.has(id) else rarity_of(id)
	return {"id": id, "kind": CardFrame.UPGRADE, "title": title_of(id), "line": line(id, level), "rarity": level if RARITY.has_rarity(id) else -1, "rarity_word": RARITY.word(level)}


## The title of `id`, an upgrade's or a teacher's perk's.
static func title_of(id: StringName) -> String:
	if TeacherTasks.is_perk(id):
		return TeacherTasks.perk_title(id)
	return TITLES[id] if TITLES.has(id) else StyleCards.title(id)


## §8яс.10: how many times a run may take `id` (0 no limit): the old cards' TIMES
## (one on both steps), step 2's their rows'.
static func times_of(id: StringName) -> int:
	return TIMES[id] if TIMES.has(id) else StyleCards.times(id)


## The upgrades a choice may hold at this step: ALL; at step 2 StyleCards' too.
static func pool() -> Array[StringName]:
	var out: Array[StringName] = ALL.duplicate()
	if Styles.step() >= 2:
		out.append_array(StyleCards.offered_ids())
	return out


## What a choice may offer now (§8б.14): every upgrade but those
## taken as many times as they may be and those at a cap. `taken`: id -> times.
## `teacher_perks`: the teacher's perks of the run's pool (rules §8л.12: fixed at
## the shelter's door), each once a run.
static func candidates(taken: Dictionary, teacher_perks: Array[StringName] = []) -> Array[StringName]:
	var out: Array[StringName] = []
	for perk in teacher_perks:
		if int(taken.get(perk, 0)) <= 0 and not out.has(perk):
			out.append(perk)
	for id in pool():
		if NOT_OFFERED.has(id) and not Strike.is_on():
			continue
		var times: int = taken.get(id, 0)
		if times_of(id) > 0 and times >= times_of(id):
			continue
		if id == KAREPIN and powered(&"upgrade/karepin") * float(times) >= TierRewards.punch_cap() - EPS:
			continue
		if id == TSIATIM and drum_factor(times) * drum_base() <= TierRewards.drum_floor() + EPS:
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
## Step 2: `slots` the leading style's places («Заявка» 2); `due` a crossing on a
## place of its own instead of a random card (once: Styles.draw_upgrades).
## §8яс.25 (task 65.4): no card beside one that covers it (covers()) - each card
## drawn takes those out of the bag, another comes in their stead; the due crossing
## goes first, so what it covers never comes. With no such pair roll for roll as before.
static func draw(taken: Dictionary, rng: RandomNumberGenerator, teacher_perks: Array[StringName] = [], exclude: Array[StringName] = [], leading: StringName = &"", slots: int = 1, due: StringName = &"") -> Array[StringName]:
	var bag := candidates(taken, teacher_perks)
	for id in exclude:
		bag.erase(id)
	var known := {}
	var crossing := due != &"" and bag.has(due)
	if crossing:
		bag.erase(due)
		_part(bag, due, known)
	var placed: Array[StringName] = []
	for slot in slots:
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
## all of it, no weaker (_no_weaker), as one copy of each at its common level
## (effects()): «Вездеход» (+1 dash charge, +25 health) covers «Синапс» (+1 dash charge).
static func covers(a: StringName, b: StringName) -> bool:
	return a != b and _covers(effects(a), effects(b))


## What card `id` alone gives: the modifiers apply() lays for one copy of it at its
## common level - key -> {Tuning.Op: value} (ADD summed, MUL multiplied, SET the
## last); {} for a card that lays none (a teacher's perk, «Заявка», «Модернизация»).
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
	var before := [_taken_levels, _line_id, _line_level]
	_taken_levels = {}
	_line_id = id
	_line_level = RARITY.COMMON
	_lay({id: 1}, add)
	_taken_levels = before[0]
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


## Lays the modifiers of `taken` (id -> times) on the knobs, the ones before gone;
## §8яу.25 `rarities` (id -> each copy's level; RunState.rarities) on their gains.
static func apply(taken: Dictionary, rarities: Dictionary = {}) -> void:
	clear()
	_taken_levels = rarities.duplicate(true)
	_lay(taken, func(key: StringName, op: Tuning.Op, value: float) -> void: Tuning.add_modifier(SOURCE, key, op, value))


## The modifiers of `taken` (id -> times), each through `add` (key, op, value):
## apply()'s on the knobs, effects()' counted.
static func _lay(taken: Dictionary, add: Callable) -> void:
	var times := func(id: StringName) -> int: return int(taken.get(id, 0))
	if times.call(SERUM) > 0:
		add.call(&"player/max_hp", Tuning.Op.ADD, powered(&"upgrade/serum_hp") * times.call(SERUM))
	if times.call(KAREPIN) > 0:
		add.call(&"fists/damage_scale", Tuning.Op.ADD, punch(times.call(KAREPIN)))
	if times.call(SERVO) > 0:
		add.call(&"fists/range", Tuning.Op.SET, powered(&"upgrade/servo_range"))
	if times.call(SYNAPSE) > 0:
		add.call(&"player/dash_charges", Tuning.Op.ADD, powered(&"upgrade/synapse") * times.call(SYNAPSE))
	if times.call(REFLEX) > 0:
		var tempo := pow(maxf(powered(&"upgrade/reflex"), EPS), times.call(REFLEX))
		add.call(&"fists/interval", Tuning.Op.MUL, 1.0 / tempo)
		add.call(&"fists/finisher_recovery", Tuning.Op.MUL, 1.0 / tempo)
	if times.call(THRUST) > 0:
		add.call(&"player/speed", Tuning.Op.MUL, pow(powered(&"upgrade/thrust"), times.call(THRUST)))
	if times.call(TUPOLIN) > 0:
		add.call(&"player/dash_speed", Tuning.Op.MUL, pow(powered(&"upgrade/tupolin"), times.call(TUPOLIN)))
		# §8яс.11 (both steps): and it strikes those on its way (dash_upgrades.gd).
		add.call(&"tupolin/hit", Tuning.Op.SET, powered(&"upgrade/tupolin_hit"))
	if times.call(WINDUP) > 0:
		# §8яс (task 44.5, both steps): the third punch's recovery (Fists.MIN_RECOVERY its floor).
		add.call(&"fists/finisher_recovery", Tuning.Op.MUL, pow(powered(&"upgrade/windup_recovery"), times.call(WINDUP)))
	if times.call(HYDRAULICS) > 0:
		add.call(KNOCKBACK_KEY, Tuning.Op.MUL, pow(powered(&"upgrade/hydraulics"), times.call(HYDRAULICS)))
	if times.call(TSIATIM) > 0:
		add.call(DRUM_KEY, Tuning.Op.MUL, drum_factor(times.call(TSIATIM)))
	if times.call(DAMPER) > 0:
		add.call(&"player/damage_taken_scale", Tuning.Op.MUL, pow(powered(&"upgrade/damper"), times.call(DAMPER)))
	# §8яу.18: the fourth style's two - rates a unit over the floor (PsychEffects).
	if times.call(NOBRAKES) > 0:
		add.call(&"psy/fists_per", Tuning.Op.ADD, powered(&"upgrade/nobrakes_per") * times.call(NOBRAKES))
	if times.call(N7) > 0:
		add.call(&"psy/tempo_per", Tuning.Op.ADD, powered(&"upgrade/n7_per") * times.call(N7))
	# §8яо.4-5 (task 34): the dash's two act by their switches (dash_upgrades.gd).
	if times.call(CHRONOTRAIL) > 0:
		add.call(&"chronotrail/on", Tuning.Op.SET, 1.0)
	if times.call(HARD_LANDING) > 0:
		add.call(&"hard_landing/on", Tuning.Op.SET, 1.0)
	# §8яс.11: step 2's cards and rungs by their tables.
	StyleCards.apply(taken, add)


## Takes the run's upgrades off the knobs (a new run).
static func clear() -> void:
	Tuning.remove_modifiers(SOURCE)
	_taken_levels = {}
	_offered = {}


## The fists' damage from `times` «Карепин», a share: never past the cap (§8б.15,
## §8ян.7: TierRewards.punch_cap()).
static func punch(times: int) -> float:
	return minf(powered(&"upgrade/karepin") * float(times), TierRewards.punch_cap())


## The factor of the drum's recharge from `times` «Циатим-46»: never so far that
## the recharge comes under the floor (§8б.15, §8ян.7: TierRewards.drum_floor()).
static func drum_factor(times: int) -> float:
	var factor := pow(powered(&"upgrade/tsiatim"), times)
	var base := drum_base()
	if base <= 0.0:
		return factor
	return clampf(maxf(factor, TierRewards.drum_floor() / base), 0.0, 1.0)


## The drum's recharge before the upgrades, s (task 33.8: the loop's
## drum/cooldown_scale on top, outside the cap - as the fists' charge).
static func drum_base() -> float:
	return Tuning.base(DRUM_KEY, DrumController.TUNING[DRUM_KEY])


## «Нанорем» taken `times` (rules §8ж.5): the share of the most health it gives
## back up to - upgrade/nanorem_below, the second time upgrade/nanorem_below_2;
## 0 not taken.
static func nanorem_threshold(times: int) -> float:
	if times <= 0:
		return 0.0
	return tuned(&"upgrade/nanorem_below_2") if times >= 2 else tuned(&"upgrade/nanorem_below")


## «Нанорем»'s tick on `health` (rules §8ж.5; RunDirector's past its pause after a
## hit): upgrade/nanorem_rate a second while under its threshold, up to it; task 44
## (§8ян.7) - upgrade/nanorem_room_cap a room at most, counted from the room's first
## tick (run.nanorem_room, its room run.nanorem_room_at: a new level or room anew).
static func nanorem_heal(run: RunState, health: Health, delta: float) -> void:
	var threshold := nanorem_threshold(int(run.upgrades.get(NANOREM, 0)))
	if threshold <= 0.0 or health == null or health.is_dead():
		return
	var here := Vector2i(run.level, run.room)
	if run.nanorem_room_at != here:
		run.nanorem_room_at = here
		run.nanorem_room = 0.0
	var cap := health.max_hp * threshold
	var left := tuned(&"upgrade/nanorem_room_cap") - run.nanorem_room
	if health.hp >= cap or left <= 0.0:
		return
	var before := health.hp
	health.heal(minf(minf(powered(&"upgrade/nanorem_rate") * delta, cap - health.hp), left))
	run.nanorem_room += health.hp - before
	run.nanorem_healed += health.hp - before


## The fists from the upgrades of `taken` (§8б.24, at the door of the boss):
## the damage factor, the tempo factor, and their product.
static func fists_factors(taken: Dictionary) -> Dictionary:
	var damage := 1.0 + punch(int(taken.get(KAREPIN, 0)))
	var tempo := pow(maxf(powered(&"upgrade/reflex"), EPS), int(taken.get(REFLEX, 0)))
	return {"damage": damage, "tempo": tempo, "product": damage * tempo}


## The upgrades taken, in the catalog's order: «Карепин» ×2 · «Синапс».
static func list_text(taken: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in ALL + StyleCards.all_ids():
		var times: int = taken.get(id, 0)
		if times <= 0:
			continue
		parts.append("«%s»%s" % [title_of(id), " ×%d" % times if times > 1 else ""])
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
