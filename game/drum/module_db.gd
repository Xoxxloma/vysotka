## The table of drum modules and the loot rule. Adding a module is adding a row
## to ROWS or PRESET_ROWS - its effect's script by path ("effect", drum/effects/), a preset's numbers to PRESET_TUNING.
## Rules: docs/features/drum-brawl/design.md, sections 3.1, 4 and 8.10.
class_name ModuleDb
extends RefCounted

## No module: an empty chamber, nothing dropped.
const NONE := &""

const IMPACT := &"impact"
const ELEMENTAL := &"elemental"
const BODY := &"body"
const MAD := &"mad"
const RARE := &"rare"

## The category of the passive augments (rules §8б.11): not one of the
## module categories of the loot (CATEGORIES).
const PASSIVE := &"passive"
## Rules §8щ: the bosses' trophies - a category of their own (their frame a gear in cold white, §8щ.4: old
## power, torn out of the house).
const TROPHY := &"trophy"
## Cold white, a little blue: the trophies' rim on the circle and their gear.
const TROPHY_COLOR := Color(0.82, 0.9, 1.0)
## The styles' step (§8яс.11: step 2's rows) - the cards' model under the drum.
const MARKS := preload("res://run/card_marks.gd")

const CATEGORIES: Array[StringName] = [IMPACT, ELEMENTAL, BODY, MAD, RARE]
const CATEGORY_TITLES: Dictionary[StringName, String] = {
	IMPACT: "ударный",
	ELEMENTAL: "стихийный",
	BODY: "телесный",
	MAD: "безумный",
	RARE: "редкий",
	PASSIVE: "пассивная",
	TROPHY: "трофей",
}

## The colour of a category: the rim and the letters of its chamber on the widget (the chamber itself is the
## hero's teal), the block of a module on the floor, its name on the install screen. Neutral colours only (art
## bible, section 2): no red or teal, and no gold, which is the allies'.
const CATEGORY_COLORS: Dictionary[StringName, Color] = {
	IMPACT: Palette.ORANGE,
	ELEMENTAL: Palette.YELLOW,
	BODY: Palette.GREEN,
	MAD: Palette.WHITE,
	RARE: Palette.GREY,
	PASSIVE: Palette.GREY,
	TROPHY: TROPHY_COLOR,
}

## Names: the catalog (docs/catalog.md, rules §8б.23) for the seven modules it
## has; the rest (ram, uppercut, stim, rage, rewind) only in the old drum.
const ROWS: Array[Dictionary] = [
	{
		"id": &"wave", "title": "Импульс Гарина", "short": "Импульс", "category": IMPACT,
		"strong": false, "handmade": false, "effect": "res://drum/effects/wave.gd",
		"text": "Ранит и отбрасывает всех вокруг героя.",
	},
	{
		"id": &"ram", "title": "Таран", "category": IMPACT,
		"strong": false, "handmade": true, "effect": "res://drum/effects/ram.gd",
		"text": "Рывок по прицелу, герой неуязвим в полёте; ранит и разбрасывает всех на пути.",
	},
	{
		"id": &"uppercut", "title": "Апперкот", "category": IMPACT,
		"strong": true, "handmade": false, "effect": "res://drum/effects/uppercut.gd",
		"text": "Подбрасывает врагов в дуге перед героем: они не действуют.",
	},
	{
		"id": &"chain", "title": "Разрядник", "category": ELEMENTAL,
		"strong": false, "handmade": false, "guard": ModuleDef.GUARD_STOP, "guard_stun": true,
		"effect": "res://drum/effects/chain.gd",
		"text": "Бьёт ближайшего врага и перескакивает на следующего ближайшего.",
	},
	{
		"id": &"arson", "title": "Керогаз", "category": ELEMENTAL,
		"strong": false, "handmade": true, "guard": ModuleDef.GUARD_STOP, "effect": "res://drum/effects/arson.gd",
		"text": "Огненная зона перед героем; героя не жжёт.",
	},
	{
		"id": &"stim", "title": "Стимулятор", "category": BODY,
		"strong": false, "handmade": false, "effect": "res://drum/effects/stim.gd",
		"text": "Мгновенно лечит.",
	},
	{
		"id": &"casing", "title": "Панцирь", "category": BODY,
		"strong": false, "handmade": false, "effect": "res://drum/effects/casing.gd",
		"text": "Поглощает следующие удары целиком.",
	},
	{
		"id": &"heartburst", "title": "Синтез Корчатова", "short": "Синтез", "category": MAD,
		"strong": true, "handmade": true, "guard": ModuleDef.GUARD_HALF, "effect": "res://drum/effects/heartburst.gd",
		"text": "Огромный взрыв вокруг героя; добавляет психоз.",
	},
	{
		"id": &"rage", "title": "Ярость", "category": MAD,
		"strong": true, "handmade": false, "effect": "res://drum/effects/rage.gd",
		"text": "Удвоенный урон кулаков на несколько секунд; добавляет психоз.",
	},
	{
		"id": &"rewind", "title": "Перемотка", "category": RARE,
		"strong": true, "handmade": false, "effect": "res://drum/effects/rewind.gd",
		"text": "Возвращает героя туда, где он был несколько секунд назад, со здоровьем того момента.",
	},
]

## Modules only the drum presets load (rules §3а): not in the pool of the old
## drum (ids(), the loot), but known to get_def() and has().
const PRESET_ROWS: Array[Dictionary] = [
	{
		"id": &"lunge", "title": "Стриж", "category": IMPACT,
		"strong": false, "handmade": false, "guard": ModuleDef.GUARD_HALF_STILL, "effect": "res://drum/effects/lunge.gd",
		"text": "Герой пролетает 9 м по прицелу, неуязвим; полоса за ним взрывается — 30 каждому, в конце взрыв 30 в 2,5 м.",
	},
	{
		"id": &"stun", "title": "Помеха", "category": ELEMENTAL,
		"strong": true, "handmade": false, "effect": "res://drum/effects/stun.gd", "guard_stun": true,
		"text": "Конус по прицелу: все в нём оглушены, начатые атаки сорваны.",
	},
	# Rules §8яо.1: the hero's grey projection at the aim (Decoy).
	{
		"id": &"decoy", "title": "Манекен", "category": BODY,
		"strong": false, "handmade": false, "effect": "res://drum/effects/decoy.gd",
		"text": "Серая проекция героя в точке прицела: 4 с враги в 8 м бьют её, а не героя.",
	},
	# Rules §8яо.2: the world slower, the hero as ever (drum/slowtime.gd, WorldTime).
	{
		"id": &"slowtime", "title": "Четвёртое измерение", "short": "Измерение", "category": RARE,
		"strong": true, "handmade": false, "effect": "res://drum/effects/slowtime.gd",
		"text": "1 с всё вокруг медленнее на 80 %: враги, снаряды, лучи, опасности. Герой — как был; с боссом — вдвое короче.",
	},
	# Rules §8яу.32: the long-range two (drum/effects/), amber - the technics' (reach_fx.gd).
	{
		"id": &"rail", "title": "Гиперболоид", "short": "Гиперболоид", "category": IMPACT,
		"strong": false, "handmade": false, "effect": "res://drum/effects/rail.gd", "reach_look": true,
		"text": "Луч по прицелу на 18 м сквозь всех и сквозь стены: 40 каждому на линии.",
	},
	{
		"id": &"harpoon", "title": "Гарпун", "short": "Гарпун", "category": IMPACT,
		"strong": false, "handmade": false, "effect": "res://drum/effects/harpoon.gd", "reach_look": true,
		"text": "Крюк по прицелу до 14 м: первого врага на линии — 30 и к герою, оглушён 1,5 с; у героя — 15 и отброс всем в 2 м.",
	},
	# Rules §8яу.19: the fourth style's chamber, bought from the engineer (a screen's discharge, Shot.discharge).
	{
		"id": &"white_noise", "title": "Белый шум", "short": "Шум", "category": MAD,
		"strong": false, "handmade": false, "effect": "res://drum/effects/white_noise.gd",
		"text": "Разряд помех по каждому врагу на экране: 15; перепрошит всегда: +10 психоза.",
	},
]

## The numbers of the modules of the drum presets (rules §3а), Tuning's defaults: the hero's chambers
## (ModuleEffects) and a copy's (CopyCasts, §8яе.3) read them by this one table.
const PRESET_TUNING: Dictionary[StringName, float] = {
	&"module/wave/radius": 5.0,
	&"module/wave/damage": 25.0,
	&"module/wave/knockback": 14.0,
	## The brute is thrown this fast whatever its weight.
	&"module/wave/brute_knockback": 7.0,
	## «Стриж» flies this far along the aim (short of a wall or a pit), this fast, untouchable.
	&"module/lunge/lane": 9.0,
	&"module/lunge/speed": 32.0,
	## The lane he has passed, this wide, blows up behind him: this much to each in it,
	## once, thrown aside off its axis this fast.
	&"module/lunge/width": 2.0,
	&"module/lunge/lane_damage": 30.0,
	&"module/lunge/lane_knockback": 10.0,
	## Where he lands, a blast this wide: this much to each in it, thrown away.
	&"module/lunge/splash_radius": 2.5,
	&"module/lunge/splash_damage": 30.0,
	&"module/lunge/splash_knockback": 10.0,
	&"module/stun/cone_deg": 90.0,
	&"module/stun/range": 7.0,
	&"module/stun/seconds": 2.0,
	&"module/stun/damage": 10.0,
	## Step 3 and on (rules §3а): the chain, the arson, the casing, stronger than §4.
	&"module/chain/targets": 5.0,
	&"module/chain/damage": 25.0,
	&"module/chain/first_range": 8.0,
	&"module/chain/jump_range": 6.0,
	&"module/chain/stun": 1.0,
	&"module/arson/length": 6.0,
	&"module/arson/width": 3.0,
	&"module/arson/sec": 4.0,
	&"module/arson/tick_damage": 4.0,
	&"module/arson/tick_sec": 0.25,
	## One who left the fire burns on this much a second, this long.
	&"module/arson/afterburn_dps": 8.0,
	&"module/arson/afterburn_sec": 3.0,
	## Blows the casing takes whole (levels 2-3 in module_levels.gd).
	&"module/casing/hits": 2.0,
}

## The passive augments (rules §8б.11, the catalog): each takes a chamber, its
## effect on while it is there (Augments), a shot from it a misfire. In the
## psychosis base as an ordinary module (§8б.6). Not in the loot pool (ids()).
const PASSIVE_ROWS: Array[Dictionary] = [
	{"id": &"kinetic", "title": "Кинетик", "short": "Кинетик",
		"text": "Рывок оставляет ударную волну в точке старта."},
	{"id": &"nozzle", "title": "Сопло Кораблева", "short": "Сопло",
		"text": "После рывка герой ненадолго бегает и бьёт быстрее."},
	{"id": &"chapaev", "title": "Чапаев", "short": "Чапаев",
		"text": "Отброшенный враг сбивает тех, в кого врезался."},
	{"id": &"utilizer", "title": "Утилизатор", "short": "Утилизатор",
		"text": "Враг, отброшенный в опасность и погибший там, лечит героя."},
	{"id": &"neverov_break", "title": "Эффект Неверова", "short": "Неверов",
		"text": "После перепрошитого выстрела несколько следующих ударов — двойной урон. Потом перерыв."},
	{"id": &"counter", "title": "Встречный", "short": "Встречный",
		"text": "Рывок впритирку мимо врага в замахе оглушает его."},
	{"id": &"screen", "title": "Заслон", "short": "Заслон",
		"text": "Выстрел каморой под курком ставит заслон: он гасит удар по герою."},
	{"id": &"five_year", "title": "Пятилетка", "short": "Пятилетка",
		"text": "Удар врага о стену или о другого врага снимает время с перезарядки барабана."},
	# Rules §8яо.3: Augments._on_hero_hit.
	{"id": &"thorns", "title": "Колючка", "short": "Колючка",
		"text": "Кто бьёт героя вблизи, получает часть урона обратно и отлетает."},
	# Rules §8яс.11 (step 2: the shooter's, StyleCards' shooter.gd): offered at upgrade/styles_step 2 only
	# (passive_ids); no icon of their own yet (the dial's letters), as the new cards' posters.
	{"id": &"doubler", "title": "Дублёр", "short": "Дублёр", "step": 2,
		"text": "Время от времени выстрел повторяется сам через 0,5 с, слабее."},
	{"id": &"ricochet", "title": "Рикошет", "short": "Рикошет", "step": 2,
		"text": "Выстрел, убивший врага, перескакивает на ближайшего соседа, слабее. Один раз."},
	# Rules §8яу.19: the fourth style's two (Augments), step 2 as its cards.
	{"id": &"vent", "title": "Инжектор", "short": "Инжектор", "step": 2,
		"text": "После укола ампулы герой не открыт, кобальт растёт меньше обычного."},
	{"id": &"whisper", "title": "Обратная связь", "short": "Связь", "step": 2,
		"text": "Каждый фантом, убитый героем, поднимает психоз."},
]

## Rules §8щ, §8яф (§8яф.12-17, §8яф.14; §8яф.18: a fourth trophy a boss): the bosses' trophies (docs/catalog.md, its lines word for word) -
## all passive (is_passive), each in its boss's slot of the drum outside the chambers (Drum.take_trophy), at
## work while it is there (Trophies); none fires, none misfires. Never in an elite's offer or the loot; a
## boss's four after its fall (trophies_of_tier: all four shown), one taken.
## "boss": whose - its id (BossDef.id; a tier's boss: TierDef.tier_boss).
const TROPHY_ROWS: Array[Dictionary] = [
	{"id": &"thermo_loop", "title": "Термоконтур", "short": "Термоконтур", "boss": &"trio",
		"text": "Шанс крита +5%. Крит оставляет кипяток: 3 с лужа жжёт на 30% урона удара, поровну на всех в ней."},
	{"id": &"ram_drive", "title": "Таран-привод", "short": "Таран-привод", "boss": &"trio",
		"text": "Сильный удар бьёт шире, до 4 м: дальним — 50% урона, полный отброс. 5 с пол скользкий: отброс в 1,5 раза дальше."},
	{"id": &"watch_code", "title": "Код вахты", "short": "Вахта", "boss": &"trio",
		"text": "Каждый выстрел барабана зовёт жильца: 5 с он дерётся за героя."},
	{"id": &"desync", "title": "Рассинхрон", "short": "Рассинхрон", "boss": &"trio",
		"text": "Перепрошитый выстрел сбивает задетых врагов с такта: 6 с они получают на 25% больше урона."},
	{"id": &"coupling", "title": "Сцепка", "short": "Сцепка", "boss": &"brigade",
		"text": "Рывок сквозь врагов сцепляет их на 4 с: 25% урона по одному делится поровну на остальных."},
	{"id": &"counter_plan", "title": "Встречный план", "short": "План", "boss": &"brigade",
		"text": "Убийство выстрелом — +10% плана. На 100% выстрел бьёт вдвое, без перезарядки, и тратит 100%. Излишек копится."},
	{"id": &"smoke_break", "title": "Перекур", "short": "Перекур", "boss": &"brigade",
		"text": "После удара по герою: если за 4 с в 4 м вокруг не останется врагов, вернётся 25% урона. Только в бою."},
	{"id": &"hot_shop", "title": "Горячий цех", "short": "Цех", "boss": &"brigade",
		"text": "Убитый героем фантом швыряет раскалённую заготовку в ближайшего врага: 70 урона и отброс всем в 2 м."},
	# §8яф.22: the Kadrovik's trophies, a style's branch each.
	{"id": &"flourish", "title": "Росчерк", "short": "Росчерк", "boss": &"kadrovik",
		"text": "Ушёл рывком от удара — ударившему ответный росчерк: 60 урона и оглушение на 0,5 с."},
	{"id": &"rubber_stamp", "title": "Штемпель", "short": "Штемпель", "boss": &"kadrovik",
		"text": "Враг, впечатанный в стену или в другого врага, получает сверху печать: 40% урона удара всем на плите и оглушение на 0,5 с."},
	{"id": &"penalty", "title": "Взыскание", "short": "Взыскание", "boss": &"kadrovik",
		"text": "Каждое третье попадание выстрела по одному врагу бьёт вдвое."},
	{"id": &"personal_file", "title": "Личное дело", "short": "Дело", "boss": &"kadrovik",
		"text": "Каждые 10 психоза в бою — лист в дело. Срыв или укол ампулы бросает все листы во врагов: 80 урона каждый."},
]

## The active augments (rules §8б.8): the modules a choice of an augment offers.
const AUGMENT_ACTIVES: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst", &"decoy", &"slowtime", &"rail", &"harpoon", &"white_noise"]

## The line of an active augment's card (the catalog's effect, rules §8б preamble and §8б.21): not the
## module's text of §4, which the install screen of the old drum keeps.
const AUGMENT_LINES: Dictionary[StringName, String] = {
	&"wave": "Волна вокруг героя отбрасывает толпу.",
	&"lunge": "Герой пролетает 9 м по прицелу. Полоса за ним и место посадки взрываются.",
	&"stun": "Конус по прицелу: все в нём оглушены, их замахи сорваны.",
	&"heartburst": "Ядро в точке прицела 1,5 с стягивает врагов и взрывается. Всегда перепрошит: +10 психоза за выстрел.",
	&"chain": "Молния прыгает с врага на врага и оглушает каждого.",
	&"arson": "Канистра в точку прицела: лужа огня, враги в ней догорают.",
	&"casing": "Несколько следующих ударов по герою не проходят.",
	&"decoy": "Серая копия героя в точке прицела: враги в 8 м бьют её, пока она стоит.",
	&"slowtime": "Всё вокруг ненадолго почти замирает, герой — нет. С боссом в комнате — вдвое короче.",
	&"rail": "Луч по прицелу на 18 м бьёт всех на линии, сквозь стены.",
	&"harpoon": "Крюк по прицелу до 14 м тянет врага к герою и оглушает. Всех рядом с ним бьёт и отбрасывает.",
	&"white_noise": "Бьёт каждого врага на экране. Всегда перепрошит: +10 психоза за выстрел.",
}

## Rules §8яу.3: overclocked always - their +10 psychosis a shot is the overclock; their numbers their own
## (no ×1.5), never drawn overclocked.
const ALWAYS_OVERCLOCKED: Array[StringName] = [&"heartburst", &"white_noise"]

## The chambers with a direction. §8ящ: F fires them at the cursor at once, as Q does (§8яу.13).
const DIRECTED: Array[StringName] = [&"rail", &"harpoon", &"lunge", &"stun"]

## What an elite of each role drops (section 8.10).
const LOOT_BY_ROLE: Dictionary[StringName, Array] = {
	&"brute": [&"ram", &"uppercut"],
	&"support": [&"casing", &"rewind"],
	&"creep": [&"arson", &"heartburst", &"rage"],
}


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in ROWS:
		out.append(row["id"])
	return out


## Every module that fires (ROWS, then PRESET_ROWS): the ones with an effect.
static func module_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in ROWS + PRESET_ROWS:
		out.append(row["id"])
	return out


static func has(id: StringName) -> bool:
	for row in ROWS + PRESET_ROWS + PASSIVE_ROWS + TROPHY_ROWS:
		if row["id"] == id:
			return true
	return false


## Null when there is no module with this id.
static func get_def(id: StringName) -> ModuleDef:
	for row in ROWS + PRESET_ROWS:
		if row["id"] == id:
			return _from_row(row)
	for row in PASSIVE_ROWS:
		if row["id"] == id:
			return _from_passive_row(row)
	for row in TROPHY_ROWS:
		if row["id"] == id:
			return _from_trophy_row(row)
	return null


## The passive augments' ids, in the catalog's order. Rules §8яс.11: a row of step 2
## (its "step" 2: the shooter's «Дублёр», «Рикошет») only at upgrade/styles_step 2.
static func passive_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in PASSIVE_ROWS:
		if int(row.get("step", 1)) <= MARKS.step():
			out.append(row["id"])
	return out


## True for a passive augment's id - and a boss's trophy's (§8яф.4: all six passive).
static func is_passive(id: StringName) -> bool:
	return passive_ids().has(id) or is_trophy(id)


## Rules §8щ: true for a boss's trophy.
static func is_trophy(id: StringName) -> bool:
	for row in TROPHY_ROWS:
		if row["id"] == id:
			return true
	return false


## The trophies of `boss` (&"trio", &"brigade", &"kadrovik"), in the catalog's order.
static func trophy_ids(boss: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for row in TROPHY_ROWS:
		if row["boss"] == boss:
			out.append(row["id"])
	return out


## The trophies the boss of tier `level` gives (§8щ.1, TierDef.tier_boss; none for a tier without them).
static func trophies_of_tier(level: int) -> Array[StringName]:
	var boss := TierDef.tier_boss(level)
	return trophy_ids(boss.id) if boss != null else ([] as Array[StringName])


## Rules §8яф.2-3: the slot of the drum trophy `id` stands in - its boss's tier's less one, tier 1's the first (0);
## -1 for no trophy.
static func trophy_slot(id: StringName) -> int:
	for row in TROPHY_ROWS:
		if row["id"] == id:
			for tier: int in TierDef.TABLE:
				var boss := TierDef.tier_boss(tier)
				if boss != null and boss.id == row["boss"]:
					return tier - 1
			return -1
	return -1


## The boss whose trophy slot `slot` takes (tier slot + 1's, TierDef.tier_boss); &"" while the game has no boss of
## that tier with trophies yet (§8яф.2: the slot is closed).
static func slot_boss(slot: int) -> StringName:
	var boss := TierDef.tier_boss(slot + 1)
	return boss.id if boss != null and not trophy_ids(boss.id).is_empty() else &""


## The active augments' ids (rules §8б.8).
static func augment_actives() -> Array[StringName]:
	return AUGMENT_ACTIVES.duplicate()


## The words of an augment's card (§8б.21): the catalog's effect - an active
## one's from AUGMENT_LINES, a passive one's (and a trophy's) its text (the catalog's already). Its card's line
## by level and in the wheel's mode - drum/module_lines.gd augment_line.
static func augment_words(id: StringName) -> String:
	if AUGMENT_LINES.has(id):
		return AUGMENT_LINES[id]
	var def := get_def(id)
	return def.text if def != null else ""


## Rules §8яу.3: true for a module overclocked always (ALWAYS_OVERCLOCKED).
static func always_overclocked(id: StringName) -> bool:
	return ALWAYS_OVERCLOCKED.has(id)


## The category name shown to the player; empty for an unknown category.
static func category_title(category: StringName) -> String:
	return CATEGORY_TITLES.get(category, "")


## The colour of the module's category; white for an unknown module.
static func color_of(id: StringName) -> Color:
	var def := get_def(id)
	if def == null:
		return Color.WHITE
	return CATEGORY_COLORS.get(def.category, Color.WHITE)


## The module an elite of `role` drops, given what is installed: equally likely
## among the role's modules the drum lacks; when the drum has all of them, among
## every module it lacks; NONE when it lacks nothing. The drop chance itself
## (`loot/module_chance`) is rolled by the caller.
static func loot_for(
	role: StringName, installed_ids: Array[StringName], rng: RandomNumberGenerator
) -> StringName:
	if not LOOT_BY_ROLE.has(role):
		push_error("no loot list for role `%s`" % role)
		return NONE
	var candidates: Array[StringName] = []
	for id: StringName in LOOT_BY_ROLE[role]:
		if not installed_ids.has(id):
			candidates.append(id)
	if candidates.is_empty():
		for id in ids():
			if not installed_ids.has(id):
				candidates.append(id)
	if candidates.is_empty():
		return NONE
	return candidates[rng.randi_range(0, candidates.size() - 1)]


static func _from_row(row: Dictionary) -> ModuleDef:
	var def := ModuleDef.new()
	def.id = row["id"]
	def.title = row["title"]
	def.category = row["category"]
	def.strong = row["strong"]
	def.handmade = row["handmade"]
	def.text = row["text"]
	def.passive = false
	def.short = row.get("short", row["title"])
	def.effect = row.get("effect", "")
	def.guard = row.get("guard", &"")
	def.guard_stun = row.get("guard_stun", false)
	def.reach_look = row.get("reach_look", false)
	return def


static func _from_trophy_row(row: Dictionary) -> ModuleDef:
	var def := ModuleDef.new()
	def.id = row["id"]
	def.title = row["title"]
	def.category = TROPHY
	def.strong = false
	def.handmade = false
	def.text = row["text"]
	def.passive = true
	def.short = row.get("short", row["title"])
	return def


static func _from_passive_row(row: Dictionary) -> ModuleDef:
	var def := ModuleDef.new()
	def.id = row["id"]
	def.title = row["title"]
	def.category = PASSIVE
	def.strong = false
	def.handmade = false
	def.text = row["text"]
	def.passive = true
	def.short = row.get("short", row["title"])
	return def
