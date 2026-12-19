## The lasting purchases of the shelter (rules §8л, task 17, D-054): steps bought
## for scrap from the three - the doctor's health and psychosis, the engineer's
## strength, speed and drum, the teacher's notebook and route - kept in the
## meta file (MetaStore) and laid on the knobs as the hero's base, before the
## run's upgrades (§8л.1): modifiers of SOURCE, one a purchase, its steps summed
## (§8л.1а). They are laid as the hero leaves the shelter by its door (begin_run:
## the run starts in the shelter and what is bought there acts in it), and the
## run's pools are fixed there. Prices and effects are knobs `meta/<id>/*` (F1
## «Мета», §8л.8); `meta/perks` 0 is the world before §8л (the one-run
## purchases, the full pool, no effects, tasks or teacher's perks; old tests
## only); `meta/enabled` 0 a run as if nothing were bought.
## The screens of the three (game-developer2's) read rows(who) and call buy(id),
## reset(); Events.meta_changed after every change.
## Rules §8м (task 18, D-055) add seven rows on the same scale - the engineer's
## «Броня», «Сервопривод», «Пневмоудар», «Перестановка», «Серия», «Шлейф», the
## doctor's «Подпитка» - and `meta/price_scale` over every price.
## §8л-data §8л-effects §8л-pool §8м-data §8м-effects
class_name MetaPerks
extends RefCounted

## The modifiers of the purchases are this source's.
const SOURCE := &"meta"
const DOCTOR := BasementAlly.DOCTOR
const ENGINEER := BasementAlly.ENGINEER
const TEACHER := BasementAlly.TEACHER

## The states of a row (rules §8л.5): «купить», «мало лома», «всё куплено», a lock
## (its tier in the row), «следующие страницы — скоро» (the notebook's pages 3-5).
const BUY := &"buy"
const SHORT := &"short"
const DONE := &"done"
const LOCKED := &"locked"
const SOON := &"soon"
## The kind of a purchase (the task's column «Тип»).
const POWER := &"power"
const OPTION := &"option"

## The line of the talk (§8л.5): «E — улучшения», the teacher's «E — тетрадь».
const TALK_LINE: Dictionary[StringName, String] = {
	DOCTOR: "улучшения",
	ENGINEER: "улучшения",
	TEACHER: "тетрадь",
}

## The rows of each (§8м.1): by when they are sold - at once, tier 2, tiers
## 3-4 - and within that in the order of the task's tables.
const ROWS: Dictionary[StringName, Array] = {
	DOCTOR: [&"health", &"rest", &"guard", &"stabilizer", &"purge", &"threshold", &"profit", &"feed", &"second_wind", &"revive_hp"],
	ENGINEER: [&"fists", &"aim", &"calibration", &"drive", &"cock", &"mod_arson", &"mod_decoy", &"mod_chain", &"reorder", &"long_dash", &"armor", &"servo", &"pneumo", &"mod_white_noise", &"booster", &"clock", &"mod_casing", &"ratchet", &"dash_charge", &"series", &"sight_bar", &"trail", &"unfold", &"start_pick", &"second_module"],
	TEACHER: [&"notebook", &"scouting", &"reroll", &"head_start", &"blat", &"tier_map", &"choice_four"],
}
## id -> [title, kind, tier it opens on, steps sold now, steps in all, made in
## this pass]. The notebook sells 2 pages of 5 (§8л: pages 3-5 later); the rows
## of tiers 3 and 4 stand locked, not made (§8л.3, §8л.14).
const DEFS: Dictionary[StringName, Array] = {
	&"health": ["Здоровье", POWER, 1, 5, 5, true],
	&"rest": ["Отдых", POWER, 1, 3, 3, true],
	&"guard": ["Защита", POWER, 1, 3, 3, true],
	# Rules §8яа.7 (task 22): two steps - the ampoule's floor +5 -> +4 -> +3.
	&"stabilizer": ["Стабилизатор", POWER, 1, 2, 2, true],
	&"purge": ["Сброс", POWER, 2, 1, 1, true],
	&"threshold": ["Порог", POWER, 2, 2, 2, true],
	&"profit": ["Навар", OPTION, 2, 2, 2, true],
	# Task 80 (§8л, «Возрождение»): the extra lives a run, the health they stand up
	# with - two rows; the tier they open on a knob each (meta/<id>/tier, opens_on;
	# the knob's default rules, the tier here only mirrors it - task 80.2: lives at 2).
	&"second_wind": ["Вторая попытка", POWER, 2, 3, 3, true],
	&"revive_hp": ["Живучесть", POWER, 3, 3, 3, true],
	&"feed": ["Подпитка", POWER, 2, 2, 2, true],
	&"fists": ["Кулаки", POWER, 1, 3, 3, true],
	&"drive": ["Привод", POWER, 1, 3, 3, true],
	&"cock": ["Взвод", POWER, 1, 3, 3, true],
	&"mod_arson": ["Модуль «Керогаз»", OPTION, 1, 1, 1, true],
	&"long_dash": ["Длинный рывок", POWER, 1, 2, 2, true],
	&"mod_casing": ["Модуль «Панцирь»", OPTION, 2, 1, 1, true],
	# Rules §8яу.16 (task 50): one step - a misfire through Q half a charge.
	&"ratchet": ["Храповик", POWER, 2, 1, 1, true],
	# Rules §8л.15 (task 44.6): at once, 150 (it was tier 2, 410).
	&"mod_chain": ["Модуль «Разрядник»", OPTION, 1, 1, 1, true],
	# §8л.15: «Манекен» out of the start's pool, sold at once.
	&"mod_decoy": ["Модуль «Манекен»", OPTION, 1, 1, 1, true],
	# Rules §8яу.21 (task 50): the fourth style's - its chamber, its damage, its tempo,
	# its reach (tier 2); the author's names (task 50, «Имена»).
	&"mod_white_noise": ["Модуль «Белый шум»", OPTION, 1, 1, 1, true],
	&"booster": ["Усилитель", POWER, 1, 3, 3, true],
	&"clock": ["Тактовая частота", POWER, 1, 3, 3, true],
	&"unfold": ["Развёртка", POWER, 2, 1, 1, true],
	# §8л.15: the agile's damage, the shooter's damage and reach (the critic's catalog patch).
	&"aim": ["Прицел", POWER, 1, 3, 3, true],
	&"calibration": ["Калибровка", POWER, 1, 3, 3, true],
	&"sight_bar": ["Прицельная планка", POWER, 2, 1, 1, true],
	&"dash_charge": ["Второй заряд рывка", POWER, 2, 1, 1, true],
	# Rules §8у.13 (task 21): made with the Brigade's victory's tier 3.
	&"start_pick": ["Стартовый выбор", OPTION, 3, 1, 1, true],
	&"second_module": ["Второй модуль на старте", POWER, 4, 1, 1, false],
	&"armor": ["Броня", POWER, 1, 4, 4, true],
	&"servo": ["Сервопривод", POWER, 1, 3, 3, true],
	&"pneumo": ["Пневмоудар", POWER, 1, 2, 2, true],
	&"reorder": ["Перестановка", OPTION, 1, 1, 1, true],
	&"series": ["Серия", POWER, 2, 1, 1, true],
	&"trail": ["Шлейф", POWER, 2, 1, 1, true],
	&"notebook": ["Тетрадь", OPTION, 1, 2, 5, true],
	&"scouting": ["Разведка путей", OPTION, 1, 1, 1, true],
	&"reroll": ["Переброс", POWER, 2, 2, 2, true],
	&"head_start": ["Фора", POWER, 2, 2, 2, true],
	# Rules §8яу.28 (task 50; the author's name for «Блат»); task 67: a card of a choice
	# a level higher by level/blat_step a step (run/card_levels.gd; the rarity gone).
	&"blat": ["Допуск", POWER, 2, 2, 2, true],
	&"tier_map": ["Карта яруса", OPTION, 3, 1, 1, false],
	# Rules §8у.13 (task 21): made with the Brigade's victory's tier 3.
	&"choice_four": ["Выбор из четырёх", POWER, 3, 1, 1, true],
}
## The prices of the steps (the task's; each a knob meta/<id>/price_<n>).
const PRICES: Dictionary[StringName, Array] = {
	&"health": [40, 55, 90, 150, 240],
	&"rest": [60, 130, 280],
	&"guard": [80, 120, 260],
	&"stabilizer": [70, 100],
	&"purge": [270],
	&"threshold": [170, 410],
	&"profit": [200, 510],
	&"second_wind": [410, 1020, 2040],
	&"revive_hp": [300, 600, 1200],
	&"feed": [150, 230],
	&"fists": [50, 80, 180],
	&"drive": [50, 75, 160],
	&"cock": [85, 135, 300],
	&"mod_arson": [150],
	&"long_dash": [65, 105],
	&"mod_casing": [200],
	&"ratchet": [180],
	&"mod_chain": [150],
	&"mod_decoy": [150],
	&"mod_white_noise": [150],
	&"booster": [50, 80, 180],
	&"clock": [65, 95, 215],
	&"unfold": [165],
	&"aim": [55, 85, 195],
	&"calibration": [75, 125, 285],
	&"sight_bar": [320],
	&"dash_charge": [610],
	&"start_pick": [820],
	&"second_module": [2040],
	&"armor": [100, 140, 270, 540],
	&"servo": [65, 95, 215],
	&"pneumo": [115, 170],
	&"reorder": [140],
	&"series": [270],
	&"trail": [310],
	&"notebook": [40, 60, 130, 290, 640],
	&"scouting": [170],
	&"reroll": [270, 680],
	&"head_start": [480, 1140],
	&"blat": [90, 190],
	&"tier_map": [540],
	&"choice_four": [1020],
}
## The effects (F1 «Мета»); per step where the steps differ (§8л: _1, _2, _3).
const TUNING: Dictionary[StringName, float] = {
	&"meta/perks": 1.0,
	&"meta/enabled": 1.0,
	&"meta/health/hp": 10.0,
	&"meta/rest/heal": 10.0,
	&"meta/guard/cut_1": 0.08,
	&"meta/guard/cut_2": 0.04,
	&"meta/guard/cut_3": 0.04,
	&"meta/stabilizer/cut": 0.12,
	&"meta/purge/share": 2.0 / 3.0,
	&"meta/threshold/shift": 5.0,
	# Rules §8яу.10 (task 50): «Навар» on the scrap's 40+ and 70+ multipliers a step
	# (1.25 and 1.5 -> ×1.4 and ×1.8, then ×1.5 and ×2).
	&"meta/profit/add40_1": 0.15,
	&"meta/profit/add40_2": 0.1,
	&"meta/profit/add70_1": 0.3,
	&"meta/profit/add70_2": 0.2,
	&"meta/fists/damage_1": 0.10,
	&"meta/fists/damage_2": 0.05,
	&"meta/fists/damage_3": 0.05,
	&"meta/drive/speed_1": 0.06,
	&"meta/drive/speed_2": 0.03,
	&"meta/drive/speed_3": 0.03,
	&"meta/cock/cut_1": 0.6,
	&"meta/cock/cut_2": 0.3,
	&"meta/cock/cut_3": 0.3,
	&"meta/long_dash/length": 0.15,
	&"meta/dash_charge/charges": 1.0,
	# §8м: «Броня» the bar's points a step (§8яц.5, task 59.6, the author: 8, then +4:
	# 20 on four; §8л.15's 15/5/5/5 before).
	&"meta/armor/points_1": 8.0,
	&"meta/armor/points_2": 4.0,
	&"meta/armor/points_3": 4.0,
	&"meta/armor/points_4": 4.0,
	# §8л.15 (task 44.6): «Прицел» the fists' crit chance a step (crit/chance, with
	# «Глазомер»'s), «Калибровка» the modules' damage (module/damage_scale, with
	# «Калибр»'s), «Прицельная планка» their reach and width (module/reach_scale,
	# with «Дальнобой»'s) - shares, added; upgrade/power never grows them.
	&"meta/aim/chance_1": 0.10,
	&"meta/aim/chance_2": 0.05,
	&"meta/aim/chance_3": 0.05,
	&"meta/calibration/damage_1": 0.10,
	&"meta/calibration/damage_2": 0.05,
	&"meta/calibration/damage_3": 0.05,
	&"meta/sight_bar/reach": 0.10,
	# «Сервопривод» the fists' speed a step (their interval and the finisher's
	# recovery ÷ 1 + it, as «Рефлекс Палова»).
	&"meta/servo/speed": 0.06,
	# «Пневмоудар» (task 65, the author: «переделывай»; §8ящ) the strong strike's (the
	# loop's solo blow) pause off, s, and its damage on (a share of it), a step.
	&"meta/pneumo/pause": 0.15,
	&"meta/pneumo/damage": 0.1,
	# «Серия» the third punch's arc, degrees.
	&"meta/series/arc": 180.0,
	# §8яу.21 (task 50): «Усилитель» the fists' damage a step for every meta/booster/units
	# of psychosis over the floor; «Тактовая частота» their speed a step for every
	# meta/clock/units; «Развёртка» the third blow's arc from psychosis meta/unfold/from
	# (PsychEffects lays them live).
	&"meta/booster/damage_1": 0.01,
	&"meta/booster/damage_2": 0.005,
	&"meta/booster/damage_3": 0.005,
	&"meta/booster/units": 3.0,
	&"meta/clock/speed": 0.01,
	&"meta/clock/units": 5.0,
	&"meta/unfold/from": 40.0,
	&"meta/unfold/arc": 180.0,
	# «Шлейф» (game-developer2's): the slow's seconds and scale, the seconds after
	# it an enemy takes no new strip (f8c3991), the strip's life, s, and width, m.
	&"meta/trail/sec": 1.5,
	&"meta/trail/slow": 0.5,
	&"meta/trail/immune": 2.0,
	&"meta/trail/life": 1.0,
	&"meta/trail/width": 1.2,
	# «Подпитка» every this many enemies down a run, the health a step.
	&"meta/feed/kills": 15.0,
	&"meta/feed/heal": 3.0,
	# Task 80: «Вторая попытка» the extra lives a step; «Живучесть» the share of the
	# most health a revive stands up with, by its step (the step's own, not added;
	# without it revive/hp_share); the tier each opens on (§8л.3). Task 80.2 (the
	# critic's .logs/critic/t80/lives.md): the lives at tier 2 - after the first win
	# over the Trio, where the health runs short; «Живучесть» at 3, 40 / 50 / 60 %.
	&"meta/second_wind/lives": 1.0,
	&"meta/second_wind/tier": 2.0,
	&"meta/revive_hp/share_1": 0.40,
	&"meta/revive_hp/share_2": 0.50,
	&"meta/revive_hp/share_3": 0.60,
	&"meta/revive_hp/tier": 3.0,
	# §8м.6: every step's price × this, rounded.
	&"meta/price_scale": 1.0,
	# Rules §8яс.24а (task 82): 15 - a general run takes the purchases «15 забегов»
	# (run/meta_presets.gd RUNS_15) at the shelter's door, not the save's; 0 off.
	&"meta/start_preset": 0.0,
}
## The active augmentations in the choice from the start of the game (§8л.10;
## «Четвёртое измерение» since §8яо: from tier 1; §8л.15: «Манекен» bought now); the
## others come in as the engineer sells them.
## §8яу.32 (task 50): «Гиперболоид» and «Гарпун» from tier 1 too.
const POOL_START: Array[StringName] = [&"wave", &"lunge", &"stun", &"heartburst", &"slowtime", &"rail", &"harpoon"]
const POOL_BOUGHT: Dictionary[StringName, StringName] = {
	&"mod_arson": &"arson",
	&"mod_casing": &"casing",
	&"mod_chain": &"chain",
	&"mod_decoy": &"decoy",
	&"mod_white_noise": &"white_noise",
}
## The engineer's reset leaves these (§8л.6, the critic's review: the notebook's
## pages stay open - else a page bought, its tasks done, a reset gave the
## scrap back and the perks stayed).
const KEPT_BY_RESET: Array[StringName] = [&"notebook"]
## The keys the purchases touch.
const MAX_HP := &"player/max_hp"
const REST_HEAL := &"tier/rest_heal"
const TAKEN := &"player/damage_taken_scale"
## The old rules (psychosis/floor_mode 0): «Стабилизатор» cuts an overclocked shot's psychosis.
const OVERCLOCK_SHOT := &"psychosis/overclock_shot"
const REST_SHARE := &"psychosis/rest_share"
## Rules §8яа.7 (task 22): the doctor's «Стабилизатор» and «Сброс» with the floor.
const AMPOULE_FLOOR := &"psychosis/ampoule_floor"
const AMPOULES := &"psychosis/ampoules"
const GLITCH_MID := &"psychosis/glitch_mid"
const GLITCH_HIGH := &"psychosis/glitch_high"
const SCRAP_40 := &"scrap/psychosis_40"
const SCRAP_70 := &"scrap/psychosis_70"
const FISTS := &"fists/damage_scale"
const SPEED := &"player/speed"
const DRUM := &"drum/cooldown"
const DASH_SPEED := &"player/dash_speed"
## Rules §8яу.16: «Храповик» on (DrumController: a misfire through Q drum/q_misfire_cost of a charge).
const RATCHET := &"drum/ratchet"
const DASH_CHARGES := &"player/dash_charges"
## Rules §8м (task 18).
const ARMOR := &"player/max_armor"
## Rules §8л.15 (task 44.6): the knobs of the cards they add to (dev2's crit.gd,
## dev3's modules) - shares over 0 and over 1.
const CRIT := &"crit/chance"
const MODULE_DAMAGE := &"module/damage_scale"
const MODULE_REACH := &"module/reach_scale"
const INTERVAL := &"fists/interval"
const RECOVERY := &"fists/finisher_recovery"
const SOLO_PAUSE := &"strike/solo_cooldown"
const SOLO_DAMAGE := &"strike/solo_damage"
const FINISHER_ARC := &"fists/finisher_arc_deg"
## Rules §8яс.24а (task 82): the preset a general run starts on (run/meta_presets.gd).
const START_PRESET := &"meta/start_preset"
## Task 80: the health a revive stands up with without «Живучесть» (25 %; the other
## revive/* knobs are the revive's, player/player_revive.gd).
const REVIVE_SHARE := &"revive/hp_share"
const REVIVE_SHARE_DEFAULT := 0.25
## «Взвод» leaves the drum this much of its recharge at the least, s.
const DRUM_LEFT := 0.5
## The thresholds of psychosis the scale shows by default (Psychosis.DEFAULTS).
const MID_DEFAULT := 40.0
const HIGH_DEFAULT := 70.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Every knob of §8л in F1 from the first frame: the prices and the effects.
static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	revive_share(0)
	for id: StringName in PRICES:
		for step in PRICES[id].size():
			price_of(id, step + 1)


## True with `meta/perks` 1: the purchases of §8л are sold (else the one-run ones).
static func is_on() -> bool:
	return tuned(&"meta/perks") >= 0.5


## True when what is bought acts in a run: §8л on and `meta/enabled` 1.
static func acts() -> bool:
	return is_on() and tuned(&"meta/enabled") >= 0.5


## The steps of `id` that act in a run now (0 with the purchases off).
static func steps_acting(id: StringName) -> int:
	return MetaStore.steps(id) if acts() else 0


static func steps(id: StringName) -> int:
	return MetaStore.steps(id)


static func scrap() -> int:
	return MetaStore.scrap()


## What the engineer's reset gives back now (§8л.6): the scrap paid for every
## step but the notebook's.
static func spent() -> int:
	return MetaStore.spent_but(KEPT_BY_RESET)


static func tier_reached() -> int:
	return MetaStore.tier_reached()


static func title(id: StringName) -> String:
	return DEFS[id][0] if DEFS.has(id) else String(id)


## The price of step `step` (1..) of `id`: its knob meta/<id>/price_<step> ×
## `meta/price_scale` (§8м.6), rounded. The reset gives back what was paid.
static func price_of(id: StringName, step: int) -> int:
	var prices: Array = PRICES.get(id, [])
	if step < 1 or step > prices.size():
		return 0
	var price := Tuning.f(StringName("meta/%s/price_%d" % [id, step]), float(prices[step - 1]))
	return maxi(roundi(price * maxf(tuned(&"meta/price_scale"), 0.0)), 0)


## The tier `id` opens on (§8л.3): its knob meta/<id>/tier where it has one (task 80), else DEFS'.
static func opens_on(id: StringName) -> int:
	var key := StringName("meta/%s/tier" % id)
	return roundi(tuned(key)) if TUNING.has(key) else int(DEFS[id][2])


## The state of `id` for the screen now (§8л.5): BUY, SHORT, DONE, LOCKED, SOON.
static func state(id: StringName) -> StringName:
	var def: Array = DEFS[id]
	var bought := MetaStore.steps(id)
	if not def[5] or opens_on(id) > MetaStore.tier_reached():
		return LOCKED
	if bought >= int(def[3]):
		return SOON if bought < int(def[4]) else DONE
	return SHORT if MetaStore.scrap() < price_of(id, bought + 1) else BUY


## The rows of `who` (DOCTOR, ENGINEER, TEACHER) in the order of the tables:
## {id, title, line, bought, steps, price, state, tier, kind}. `line` the effect
## of the next step (of the last when all are bought), `steps` all there are
## (the notebook's 5), `price` the next step's (0 when there is none), `tier`
## the tier a locked one opens on (0 else).
static func rows(who: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: StringName in ROWS.get(who, []):
		var def: Array = DEFS[id]
		var bought := MetaStore.steps(id)
		var now := state(id)
		var next := mini(bought + 1, int(def[4]))
		out.append({
			"id": id,
			"title": def[0],
			"line": line(id, next),
			"bought": bought,
			"steps": int(def[4]),
			"price": price_of(id, bought + 1) if now != DONE and now != SOON else 0,
			"state": now,
			"tier": opens_on(id) if now == LOCKED else 0,
			"kind": def[1],
		})
	return out


## Buys the next step of `id` (rules §8л.5: one at a time, in order): the scrap
## paid, the step kept, Events.meta_bought and meta_changed. It acts from the
## shelter's door on (begin_run). False when it cannot be bought now (state not BUY).
static func buy(id: StringName) -> bool:
	if not is_on() or not DEFS.has(id) or state(id) != BUY:
		return false
	var before := MetaStore.scrap()
	var step := MetaStore.steps(id) + 1
	var price := price_of(id, step)
	MetaStore.buy_step(id, price)
	Events.meta_bought.emit(id, step, price, before)
	Events.meta_changed.emit()
	return true


## The engineer's reset (§8л.6): every step of the three but the notebook's
## gone, the scrap paid for them back (whatever the prices are now); the tasks
## done and their perks stay. The scrap given back.
static func reset() -> int:
	if not is_on():
		return 0
	var before := MetaStore.scrap()
	var back := MetaStore.refund_all(KEPT_BY_RESET)
	Events.meta_reset.emit(back, before)
	Events.meta_changed.emit()
	return back


## F1 «открыть ярус N» (§8л.8); the first win over the boss opens tier 2 (§8л.3).
static func open_tier(tier: int) -> void:
	MetaStore.reach_tier(tier)
	Events.meta_changed.emit()


## F1 «сбросить мету» (§8л.8): the purchases, the tasks and the tier wiped; the
## scrap kept (the scrap paid is not given back).
static func wipe() -> void:
	MetaStore.wipe_progress()
	Events.meta_changed.emit()


## F1 «лом +N».
static func add_scrap(amount: int) -> int:
	var now := MetaStore.add_scrap(amount)
	Events.meta_changed.emit()
	return now


## F1 «лом → 0» (§8л.8, with «сбросить мету» the curve from nothing).
static func zero_scrap() -> void:
	MetaStore.add_scrap(-MetaStore.scrap())
	Events.meta_changed.emit()


## The line of step `step` (1..) of `id`: what that step gives.
static func line(id: StringName, step: int) -> String:
	var at := clampi(step, 1, maxi(int(DEFS[id][4]) if DEFS.has(id) else 1, 1))
	match id:
		&"health":
			return "+%d к максимуму здоровья" % roundi(tuned(&"meta/health/hp"))
		&"rest":
			# Task 79.8: the rest and the stairs heal only by it - its step's whole sum, no «ещё».
			return "отдых и лестница лечат %d" % roundi(tuned(&"meta/rest/heal") * at)
		&"guard":
			return "входящий урон −%d %%" % roundi(tuned(StringName("meta/guard/cut_%d" % at)) * 100.0)
		&"stabilizer":
			if PsychosisLoop.tuned(&"psychosis/floor_mode") >= 0.5:
				var full := roundi(PsychosisLoop.TUNING[&"psychosis/ampoule_floor"])
				return "от ампулы кобальт +%d вместо +%d" % [full - at, full]
			return "психоз перепрошитого выстрела −%d %%" % roundi(tuned(&"meta/stabilizer/cut") * 100.0)
		&"purge":
			if PsychosisLoop.tuned(&"psychosis/floor_mode") >= 0.5:
				return "+%d ампула на забег" % 1
			return "отдых снимает %s психоза, а не половину" % ("две трети" if is_equal_approx(tuned(&"meta/purge/share"), 2.0 / 3.0) else "%d %%" % roundi(tuned(&"meta/purge/share") * 100.0))
		&"threshold":
			return _threshold_line(at)
		&"profit":
			var forty: float = PsychosisLoop.TUNING[SCRAP_40] + _steps_sum("meta/profit/add40_%d", at)
			var seventy: float = PsychosisLoop.TUNING[SCRAP_70] + _steps_sum("meta/profit/add70_%d", at)
			return "лом за психоз ×%s и ×%s" % [_decimal(forty), _decimal(seventy)]
		&"feed":
			return "каждый %d-й враг за забег — +%d здоровья" % [roundi(tuned(&"meta/feed/kills")), roundi(tuned(&"meta/feed/heal"))]
		&"fists":
			return "урон кулаков +%d %%" % roundi(tuned(StringName("meta/fists/damage_%d" % at)) * 100.0)
		&"drive":
			return "скорость бега +%d %%" % roundi(tuned(StringName("meta/drive/speed_%d" % at)) * 100.0)
		&"cock":
			return "перезарядка барабана −%s с" % _decimal(tuned(StringName("meta/cock/cut_%d" % at)))
		&"mod_arson", &"mod_casing", &"mod_chain", &"mod_decoy", &"mod_white_noise":
			return "модуль в выборе аугментаций"
		&"aim":
			return "шанс крита кулаком +%d %%" % roundi(tuned(StringName("meta/aim/chance_%d" % at)) * 100.0)
		&"calibration":
			return "урон модулей барабана +%d %%" % roundi(tuned(StringName("meta/calibration/damage_%d" % at)) * 100.0)
		&"sight_bar":
			return "дальность и ширина модулей +%d %%" % roundi(tuned(&"meta/sight_bar/reach") * 100.0)
		&"long_dash":
			return "рывок длиннее на %d %%" % roundi(tuned(&"meta/long_dash/length") * 100.0)
		&"ratchet":
			var cost := Tuning.f(&"drum/q_misfire_cost", DrumController.TUNING[&"drum/q_misfire_cost"])
			return "осечка через Q стоит %s заряда" % ("половину" if is_equal_approx(cost, 0.5) else "%d %%" % roundi(cost * 100.0))
		&"dash_charge":
			return "+%d заряд рывка" % roundi(tuned(&"meta/dash_charge/charges"))
		&"start_pick":
			return "перед забегом выбрать стартовый модуль из открытых"
		&"second_module":
			return "забег начинается со вторым случайным модулем"
		&"armor":
			return "броня +%d: серая полоска над здоровьем, полная на отдыхе" % roundi(tuned(StringName("meta/armor/points_%d" % at)))
		&"servo":
			return "скорость атаки +%d %%" % roundi(tuned(&"meta/servo/speed") * 100.0)
		&"pneumo":
			return "сильный удар: пауза −%s с, урон +%d %%" % [_decimal(tuned(&"meta/pneumo/pause")), roundi(tuned(&"meta/pneumo/damage") * 100.0)]
		&"reorder":
			return "на отдыхе переставить каморы барабана"
		&"series":
			return "третий удар серии — дугой %d°" % roundi(tuned(&"meta/series/arc"))
		&"trail":
			return "рывок оставляет шлейф: враги в нём замедлены на %s с" % _decimal(tuned(&"meta/trail/sec"))
		&"notebook":
			return "страница заданий %d — три задания" % at
		&"scouting":
			return "на развилке видны комнаты пути"
		&"reroll":
			return "переброс выбора улучшения — %s за забег" % ("раз" if at == 1 else "два раза")
		&"head_start":
			return "забег начинается %s" % ("со случайным улучшением" if at == 1 else "с двумя случайными улучшениями")
		&"tier_map":
			return "в начале яруса видна вся его схема"
		&"choice_four":
			return "выбор улучшения из 4, а не из 3"
	return _psych_line(id, at)


## «+1 жизнь», «+2 жизни», «+5 жизней».
static func _lives_word(count: int) -> String:
	var tail := count % 100
	var word := "жизней"
	if tail < 11 or tail > 14:
		word = "жизнь" if count % 10 == 1 else ("жизни" if count % 10 >= 2 and count % 10 <= 4 else "жизней")
	return "+%d %s" % [count, word]


## «Порог»'s line of step `at`: with the ladder (§8яу.36) its four steps, all
## moved; `psychosis/ladder` 0 - the two levels of §8в.12.
static func _threshold_line(at: int) -> String:
	var each := roundi(tuned(&"meta/threshold/shift"))
	var shift := tuned(&"meta/threshold/shift") * at
	if PsychosisLoop.LADDER.on():
		var marks := PackedStringArray()
		for key: StringName in PsychosisLoop.LADDER.STEP_KEYS:
			marks.append(str(roundi(PsychosisLoop.LADDER.tuned(key) + shift)))
		return "пороги психоза +%d: ступени с %s и %s" % [each, ", ".join(marks.slice(0, 3)), marks[3]]
	return "пороги психоза +%d: фантомы и глюки с %d и %d" % [each, roundi(MID_DEFAULT + shift), roundi(HIGH_DEFAULT + shift)]


## Task 62.3 (the lead on the shop's frames): «3 единицы», «5 единиц» - the cards' words with no
## «каждые» (a line at 18 px in the shop's column).
static func _units(units: int) -> String:
	return Upgrades.PSYCH_CARDS.units_word(units).trim_prefix("каждые ").trim_prefix("каждую ")


## §8яу.21 (task 50): the fourth style's three, by the psychosis over the floor; «Допуск»;
## task 80's two («Вторая попытка», «Живучесть»).
static func _psych_line(id: StringName, at: int) -> String:
	match id:
		&"second_wind":
			return "%s за забег: при 0 здоровья встать с %d %%" % [_lives_word(roundi(tuned(&"meta/second_wind/lives") * at)), roundi(revive_share(steps(&"revive_hp")) * 100.0)]
		&"revive_hp":
			# One line of the shop's column (test_perk_shop): what it gives and that it needs the other.
			return "только со «Второй попыткой»: встать с %d %%" % roundi(revive_share(at) * 100.0)
		&"booster":
			return "урон кулаков +%s %% за %s психоза выше кобальта" % [_decimal(tuned(StringName("meta/booster/damage_%d" % at)) * 100.0), _units(roundi(tuned(&"meta/booster/units")))]
		&"clock":
			return "скорость атаки +%s %% за %s психоза выше кобальта" % [_decimal(tuned(&"meta/clock/speed") * 100.0), _units(roundi(tuned(&"meta/clock/units")))]
		&"unfold":
			return "на психозе %d и выше третий удар серии — дугой %d°" % [roundi(tuned(&"meta/unfold/from")), roundi(tuned(&"meta/unfold/arc"))]
		&"blat":
			return "карта в выборе на уровень выше: %s+%d %%" % ["ещё " if at > 1 else "", roundi(Upgrades.LEVELS.tuned(&"level/blat_step") * 100.0)]
	return ""


# --- the effects (§8л.1, 1а) ----------------------------------------------------------

## Lays what is bought on the knobs as the hero's base (source SOURCE), the
## modifiers before gone: as the hero leaves the shelter (RunDirector.lay_meta),
## at the start of a run without it. Nothing with the purchases off
## (`meta/perks` 0, `meta/enabled` 0).
static func apply() -> void:
	clear()
	if not acts():
		return
	var add := func(key: StringName, op: Tuning.Op, value: float) -> void: Tuning.add_modifier(SOURCE, key, op, value)
	var health := MetaStore.steps(&"health")
	if health > 0:
		add.call(MAX_HP, Tuning.Op.ADD, tuned(&"meta/health/hp") * health)
	var rest := MetaStore.steps(&"rest")
	if rest > 0:
		add.call(REST_HEAL, Tuning.Op.ADD, tuned(&"meta/rest/heal") * rest)
	var guard := _summed(&"guard", &"meta/guard/cut_%d")
	if guard > 0.0:
		add.call(TAKEN, Tuning.Op.MUL, maxf(1.0 - guard, 0.0))
	var stabilizer := mini(MetaStore.steps(&"stabilizer"), 2)
	var floored := PsychosisLoop.tuned(&"psychosis/floor_mode") >= 0.5
	if stabilizer > 0:
		if floored:
			# Rules §8яа.7 (task 22): the ampoule lifts the floor one less a step.
			add.call(AMPOULE_FLOOR, Tuning.Op.ADD, -float(stabilizer))
		else:
			# 9730ca5 (the cursed shot's before §8яу.1): a share of an overclocked shot's psychosis.
			add.call(OVERCLOCK_SHOT, Tuning.Op.MUL, maxf(1.0 - tuned(&"meta/stabilizer/cut") * stabilizer, 0.0))
	if MetaStore.steps(&"purge") > 0:
		if floored:
			# §8яа.7: one more ampoule a run.
			add.call(AMPOULES, Tuning.Op.ADD, 1.0)
		else:
			add.call(REST_SHARE, Tuning.Op.SET, clampf(tuned(&"meta/purge/share"), 0.0, 1.0))
	var shift := threshold_shift()
	if shift != 0.0:
		# One level of psychosis for the player (ac608fd, 9730ca5): the phantoms,
		# the screen's glitches, the scale, its colour and the scrap's multipliers.
		add.call(GLITCH_MID, Tuning.Op.ADD, shift)
		add.call(GLITCH_HIGH, Tuning.Op.ADD, shift)
	var profit := MetaStore.steps(&"profit")
	if profit > 0:
		add.call(SCRAP_40, Tuning.Op.ADD, _summed(&"profit", "meta/profit/add40_%d"))
		add.call(SCRAP_70, Tuning.Op.ADD, _summed(&"profit", "meta/profit/add70_%d"))
	var fists := _summed(&"fists", &"meta/fists/damage_%d")
	if fists > 0.0:
		# Outside the cap of «Карепин» (§8л.1): added to the scale, as the upgrade is.
		add.call(FISTS, Tuning.Op.ADD, fists)
	var drive := _summed(&"drive", &"meta/drive/speed_%d")
	if drive > 0.0:
		add.call(SPEED, Tuning.Op.MUL, 1.0 + drive)
	var cock := drum_cut()
	if cock > 0.0:
		add.call(DRUM, Tuning.Op.ADD, -cock)
	var dash := MetaStore.steps(&"long_dash")
	if dash > 0:
		add.call(DASH_SPEED, Tuning.Op.MUL, 1.0 + tuned(&"meta/long_dash/length") * dash)
	if MetaStore.steps(&"ratchet") > 0:
		add.call(RATCHET, Tuning.Op.SET, 1.0)
	var charges := MetaStore.steps(&"dash_charge")
	if charges > 0:
		add.call(DASH_CHARGES, Tuning.Op.ADD, tuned(&"meta/dash_charge/charges") * charges)
	# §8м-effects (task 18).
	var armor := _summed(&"armor", &"meta/armor/points_%d")
	if armor > 0.0:
		add.call(ARMOR, Tuning.Op.ADD, armor)
	var tempo := servo_tempo()
	if tempo > 1.0:
		# The knobs of «Рефлекс Палова» (§8б), multiplied with it; the clips of the
		# blows follow fists/interval (HeroLook.attack_speed, §8г.16).
		add.call(INTERVAL, Tuning.Op.MUL, 1.0 / tempo)
		add.call(RECOVERY, Tuning.Op.MUL, 1.0 / tempo)
	var pneumo := MetaStore.steps(&"pneumo")
	if pneumo > 0:
		# Task 65 (§8ящ): the loop's strong strike, the solo blow - its pause
		# 1 -> 0.85 -> 0.7 s, its damage +10 % a step; the push as it was. The
		# strike outside the loop (the old presets) as it was.
		add.call(SOLO_PAUSE, Tuning.Op.ADD, -tuned(&"meta/pneumo/pause") * pneumo)
		add.call(SOLO_DAMAGE, Tuning.Op.MUL, 1.0 + tuned(&"meta/pneumo/damage") * pneumo)
	if MetaStore.steps(&"series") > 0:
		# The third punch of a series only (f8c3991); the strike out of a dash keeps fists/arc_deg.
		add.call(FINISHER_ARC, Tuning.Op.SET, tuned(&"meta/series/arc"))
	_apply_styles(add)


## §8л.15 (task 44.6): «Прицел», «Калибровка», «Прицельная планка» added to the
## cards' knobs (`add`: apply's), as «Кулаки» to «Карепин»'s.
static func _apply_styles(add: Callable) -> void:
	var aim := _summed(&"aim", &"meta/aim/chance_%d")
	if aim > 0.0:
		add.call(CRIT, Tuning.Op.ADD, aim)
	var calibration := _summed(&"calibration", &"meta/calibration/damage_%d")
	if calibration > 0.0:
		add.call(MODULE_DAMAGE, Tuning.Op.ADD, calibration)
	if steps_acting(&"sight_bar") > 0:
		add.call(MODULE_REACH, Tuning.Op.ADD, tuned(&"meta/sight_bar/reach"))
	# §8яу.21: the fourth style's, rates a unit over the floor for PsychEffects.
	var booster := _summed(&"booster", &"meta/booster/damage_%d")
	if booster > 0.0:
		add.call(&"psy/shop_fists_per", Tuning.Op.ADD, booster / maxf(tuned(&"meta/booster/units"), 1.0))
	if steps_acting(&"clock") > 0:
		add.call(&"psy/shop_tempo_per", Tuning.Op.ADD, steps_acting(&"clock") * tuned(&"meta/clock/speed") / maxf(tuned(&"meta/clock/units"), 1.0))
	if steps_acting(&"unfold") > 0:
		add.call(&"psy/unfold", Tuning.Op.SET, 1.0)


## Takes the purchases off the knobs.
static func clear() -> void:
	Tuning.remove_modifiers(SOURCE)


## The sum of the steps of `id` bought (the knobs `pattern` % step), acting now.
## The knobs `pattern` of steps 1..`at` added (a step's line, §8яу.10).
static func _steps_sum(pattern: String, at: int) -> float:
	var total := 0.0
	for step in range(1, at + 1):
		total += tuned(StringName(pattern % step))
	return total


static func _summed(id: StringName, pattern: String) -> float:
	var total := 0.0
	for step in range(1, steps_acting(id) + 1):
		total += tuned(StringName(pattern % step))
	return total


## «Взвод» (§8л.1): seconds off the drum's base recharge, outside the floor of
## «Циатим-46» as «Кулаки» are outside the cap of «Карепин» (9730ca5): that floor
## stays 2/3 of the base, the base with «Взвод» (Upgrades.drum_factor). Never so
## far that the recharge is gone.
static func drum_cut() -> float:
	var cut := _summed(&"cock", &"meta/cock/cut_%d")
	if cut <= 0.0:
		return 0.0
	var base := Tuning.base(DRUM, DrumController.TUNING[DRUM])
	return clampf(cut, 0.0, maxf(base - DRUM_LEFT, 0.0))


## «Порог» (§8л): how far the thresholds of psychosis are moved now.
static func threshold_shift() -> float:
	return tuned(&"meta/threshold/shift") * steps_acting(&"threshold")


## «Сервопривод» (§8м): the fists' tempo now - 1 + `meta/servo/speed` a step
## (the steps add: 1.18 on three, 7d3e70d).
static func servo_tempo() -> float:
	return 1.0 + maxf(tuned(&"meta/servo/speed"), 0.0) * steps_acting(&"servo")


## The fists from what is bought (§8м.8, the record at the boss's door): the
## damage factor 1 + «Кулаки», the tempo «Сервопривод», their product.
static func fists_factors() -> Dictionary:
	var damage := 1.0 + _summed(&"fists", &"meta/fists/damage_%d")
	var tempo := servo_tempo()
	return {"damage": damage, "tempo": tempo, "product": damage * tempo}


## Task 80: the extra lives a run starts with - «Вторая попытка»'s (0 none bought, the meta off).
static func lives() -> int:
	return maxi(roundi(tuned(&"meta/second_wind/lives") * steps_acting(&"second_wind")), 0)


## Task 80: the share of the most health a revive stands up with at «Живучесть»'s
## step `step` (0: none - revive/hp_share, 25 %).
static func revive_share(step: int) -> float:
	if step <= 0:
		return clampf(Tuning.f(REVIVE_SHARE, REVIVE_SHARE_DEFAULT), 0.0, 1.0)
	return clampf(tuned(StringName("meta/revive_hp/share_%d" % mini(step, 3))), 0.0, 1.0)


## The share a revive now stands up with: «Живучесть»'s acting steps.
static func revive_share_now() -> float:
	return revive_share(steps_acting(&"revive_hp"))


## «Подпитка» (§8м.5, §8м-feed): every this many enemies down a run heal; 0 not bought.
static func feed_every() -> int:
	if steps_acting(&"feed") <= 0:
		return 0
	return maxi(roundi(tuned(&"meta/feed/kills")), 1)


## «Подпитка»: the health every feed_every()-th enemy gives (+3 a step).
static func feed_heal() -> float:
	return maxf(tuned(&"meta/feed/heal"), 0.0) * steps_acting(&"feed")


## The active augmentations a choice may offer now (§8л.10): the six of the
## start and those the engineer sold; all nine with §8л off (`meta/perks` 0).
## `meta/enabled` 0: the six.
static func augment_pool() -> Array[StringName]:
	if not is_on():
		return ModuleDb.augment_actives()
	var out: Array[StringName] = []
	for id in ModuleDb.augment_actives():
		if POOL_START.has(id):
			out.append(id)
			continue
		for perk: StringName in POOL_BOUGHT:
			if POOL_BOUGHT[perk] == id and steps_acting(perk) > 0:
				out.append(id)
	return out


## What a run starts with, for the playtest's record (§8л.9): id -> steps.
static func bought_now() -> Dictionary[StringName, int]:
	return MetaStore.all_steps()


## 0.6 -> "0,6"; 2.0 -> "2" (the catalog writes a decimal comma).
static func _decimal(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	var text := ("%.2f" % value).rstrip("0")
	return text.replace(".", ",")
