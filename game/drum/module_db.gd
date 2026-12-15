## The table of drum modules and the loot rule. Adding a module is adding a row
## to ROWS (and its effect to ModuleEffects).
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
## Rules §8щ (task 21, idea 11): the bosses' trophies - a category of their own
## (their frame a gear in cold white, §8щ.4: old power, torn out of the house).
const TROPHY := &"trophy"
## Cold white, a little blue: the trophies' rim on the circle and their gear.
const TROPHY_COLOR := Color(0.82, 0.9, 1.0)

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

## The colour of a category: the rim and the letters of its chamber on the
## widget (the chamber itself is the hero's teal), the block of a module on the
## floor, its name on the install screen. Neutral colours only (art bible,
## section 2): no red, teal or violet, and no gold, which is ours (the allies').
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
		"strong": false, "handmade": false,
		"text": "Ранит и отбрасывает всех вокруг героя.",
	},
	{
		"id": &"ram", "title": "Таран", "category": IMPACT,
		"strong": false, "handmade": true,
		"text": "Рывок по прицелу, герой неуязвим в полёте; ранит и разбрасывает всех на пути.",
	},
	{
		"id": &"uppercut", "title": "Апперкот", "category": IMPACT,
		"strong": true, "handmade": false,
		"text": "Подбрасывает врагов в дуге перед героем: они не действуют.",
	},
	{
		"id": &"chain", "title": "Разрядник", "category": ELEMENTAL,
		"strong": false, "handmade": false,
		"text": "Бьёт ближайшего врага и перескакивает на следующего ближайшего.",
	},
	{
		"id": &"arson", "title": "Керогаз", "category": ELEMENTAL,
		"strong": false, "handmade": true,
		"text": "Огненная зона перед героем; героя не жжёт.",
	},
	{
		"id": &"stim", "title": "Стимулятор", "category": BODY,
		"strong": false, "handmade": false,
		"text": "Мгновенно лечит.",
	},
	{
		"id": &"casing", "title": "Панцирь", "category": BODY,
		"strong": false, "handmade": false,
		"text": "Поглощает следующие удары целиком.",
	},
	{
		"id": &"heartburst", "title": "Синтез Корчатова", "short": "Синтез", "category": MAD,
		"strong": true, "handmade": true,
		"text": "Огромный взрыв вокруг героя; добавляет психоз.",
	},
	{
		"id": &"rage", "title": "Ярость", "category": MAD,
		"strong": true, "handmade": false,
		"text": "Удвоенный урон кулаков на несколько секунд; добавляет психоз.",
	},
	{
		"id": &"rewind", "title": "Перемотка", "category": RARE,
		"strong": true, "handmade": false,
		"text": "Возвращает героя туда, где он был несколько секунд назад, со здоровьем того момента.",
	},
]

## Modules only the drum presets load (rules §3а): not in the pool of the old
## drum (ids(), the loot), but known to get_def() and has().
const PRESET_ROWS: Array[Dictionary] = [
	{
		"id": &"lunge", "title": "Стриж", "category": IMPACT,
		"strong": false, "handmade": false,
		"text": "Герой летит к стрелку или хилеру сквозь толпу, неуязвим в полёте, бьёт по прибытии.",
	},
	{
		"id": &"stun", "title": "Помеха", "category": ELEMENTAL,
		"strong": true, "handmade": false,
		"text": "Конус по прицелу: все в нём оглушены, начатые атаки сорваны.",
	},
	# Rules §8яо.1 (task 34.1): the hero's grey projection at the aim (Decoy).
	{
		"id": &"decoy", "title": "Манекен", "category": BODY,
		"strong": false, "handmade": false,
		"text": "Серая проекция героя в точке прицела: 4 с враги в 8 м бьют её, а не героя.",
	},
	# Rules §8яо.2 (task 34.2): the world 95 % slower 3 s, the hero as ever (drum/slowtime.gd, WorldTime).
	{
		"id": &"slowtime", "title": "Четвёртое измерение", "short": "Измерение", "category": RARE,
		"strong": true, "handmade": false,
		"text": "3 с всё вокруг медленнее на 95 %: враги, снаряды, лучи, опасности. Герой — как был; босс — 1.5 с.",
	},
	# Rules §8яу.32 (task 50): the long-range two (drum/reach_casts.gd), amber - the
	# technics' (reach_fx.gd); the author's names (task 50, «Имена»).
	{
		"id": &"rail", "title": "Гиперболоид", "short": "Гиперболоид", "category": IMPACT,
		"strong": false, "handmade": false,
		"text": "Луч по прицелу на 18 м сквозь всех и сквозь стены: 40 каждому на линии.",
	},
	{
		"id": &"harpoon", "title": "Гарпун", "short": "Гарпун", "category": IMPACT,
		"strong": false, "handmade": false,
		"text": "Крюк по прицелу до 14 м: первого врага на линии — 30 и к герою, оглушён 1,5 с; у героя — 15 и отброс всем в 2 м.",
	},
	# Rules §8яу.19 (task 50): the fourth style's chamber, bought from the engineer; its
	# discharge the cursed shot's was (ModuleEffects.discharge_screen).
	{
		"id": &"white_noise", "title": "Белый шум", "short": "Шум", "category": MAD,
		"strong": false, "handmade": false,
		"text": "Разряд помех по каждому врагу на экране: 15; перепрошит всегда: +10 психоза.",
	},
]

## The passive augments (rules §8б.11, the catalog): each takes a chamber, its
## effect on while it is there (Augments), a shot from it a misfire. In the
## psychosis base as an ordinary module (§8б.6). Not in the loot pool (ids()).
const PASSIVE_ROWS: Array[Dictionary] = [
	{"id": &"kinetic", "title": "Кинетик", "short": "Кинетик",
		"text": "Рывок оставляет ударную волну в точке старта."},
	{"id": &"nozzle", "title": "Сопло Кораблева", "short": "Сопло",
		"text": "После рывка 2 с скорость бега и атаки +30 %."},
	{"id": &"chapaev", "title": "Чапаев", "short": "Чапаев",
		"text": "Отброшенный враг сбивает тех, в кого врезался."},
	{"id": &"utilizer", "title": "Утилизатор", "short": "Утилизатор",
		"text": "Убийство отбрасыванием в опасность лечит на 5."},
	{"id": &"neverov_break", "title": "Эффект Неверова", "short": "Неверов",
		"text": "После перепрошитого выстрела следующие 3 удара — двойной урон, не чаще раза в 15 с."},
	{"id": &"counter", "title": "Встречный", "short": "Встречный",
		"text": "Рывок сквозь атаку врага в последний момент оглушает его."},
	{"id": &"screen", "title": "Заслон", "short": "Заслон",
		"text": "Первый удар по герою в каждой комнате не проходит."},
	{"id": &"five_year", "title": "Пятилетка", "short": "Пятилетка",
		"text": "Каждый выстрел активного модуля — +10 % урона кулаками на 4 с, до 3 раз."},
	# Rules §8яо.3 (task 34.3): Augments._on_hero_hit.
	{"id": &"thorns", "title": "Колючка", "short": "Колючка",
		"text": "Кто бьёт героя вблизи, получает 20 % этого урона обратно."},
	# Rules §8яс.11 (task 44.5, step 2: the shooter's, StyleCards' shooter.gd): offered
	# at upgrade/styles_step 2 only (passive_ids); no icon of their own till the
	# author's art (the dial's letters), as the new cards' posters.
	{"id": &"doubler", "title": "Дублёр", "short": "Дублёр", "step": 2,
		"text": "Каждый четвёртый сработавший модуль повторяется вполсилы через 0,5 с."},
	{"id": &"ricochet", "title": "Рикошет", "short": "Рикошет", "step": 2,
		"text": "Модуль, убивший врага, повторяется вполсилы на ближайшего врага в 5 м — один раз, повтор не повторяется."},
	# Rules §8яу.19 (task 50): the fourth style's two (Augments), step 2 as its cards.
	{"id": &"vent", "title": "Инжектор", "short": "Инжектор", "step": 2,
		"text": "Укол ампулы без уязвимости; кобальт от ампулы +3 (обычно +5)."},
	{"id": &"whisper", "title": "Обратная связь", "short": "Связь", "step": 2,
		"text": "Фантом, убитый героем, — +3 психоза."},
]

## Rules §8щ (task 21, idea 11) with §8яф (task 55; §8яф.12-17, task 56: the five
## but «Код вахты» by its rule - the critic's lines of §8яф.14, «Термоконтур»'s with
## the author's crit chance and his puddle's division; §8яф.18: a fourth trophy a
## boss, «Рассинхрон» and «Горячий цех», both the fourth style's branch): the
## bosses' trophies (docs/catalog.md, its lines word for word) - all passive
## (is_passive), each in its boss's slot of the drum outside the chambers
## (Drum.take_trophy), at work while it is there (Trophies); none fires, none
## misfires. Never in an elite's offer or the loot; a boss's four after its fall
## (trophies_of_tier: all four shown, the author's word), one taken.
## "boss": whose - TROPHY_BOSSES by the tier.
const TROPHY_ROWS: Array[Dictionary] = [
	{"id": &"thermo_loop", "title": "Термоконтур", "short": "Термоконтур", "boss": &"trio",
		"text": "Крит кулаком плещет кипятком врагу под ноги: лужа за 3 с жжёт на 30 % урона этого удара, поровну на всех в ней. Шанс крита кулаком +5 %."},
	{"id": &"ram_drive", "title": "Таран-привод", "short": "Таран-привод", "boss": &"trio",
		"text": "Каждый сильный удар идёт широким махом: кого без маха не достал бы, тем 50 % урона и полный отброс. Пол под махом 5 с мокрый: отброс по нему в полтора раза дальше."},
	{"id": &"watch_code", "title": "Код вахты", "short": "Вахта", "boss": &"trio",
		"text": "Каждый выстрел барабана зовёт ещё одного жильца: каждый 5 с дерётся за героя."},
	{"id": &"desync", "title": "Рассинхрон", "short": "Рассинхрон", "boss": &"trio",
		"text": "Перепрошитый выстрел сбивает задетых врагов с такта: 6 с они получают на 25 % больше урона."},
	{"id": &"coupling", "title": "Сцепка", "short": "Сцепка", "boss": &"brigade",
		"text": "Рывок сквозь врага сцепляет его на 4 с. 25 % урона по одному сцепленному поровну делится между остальными."},
	{"id": &"counter_plan", "title": "Встречный план", "short": "План", "boss": &"brigade",
		"text": "Каждый враг, убитый выстрелом барабана, — 10 % плана. Выстрел при плане от 100 % списывает 100 %: он без перезарядки и с двойным уроном. Перевыполнение копится."},
	{"id": &"smoke_break", "title": "Перекур", "short": "Перекур", "boss": &"brigade",
		"text": "Если в 4 с после удара по герою ближе 4 м не осталось врагов, 25 % урона этого удара возвращается. После боя не лечит."},
	{"id": &"hot_shop", "title": "Горячий цех", "short": "Цех", "boss": &"brigade",
		"text": "Убитый героем фантом швыряет раскалённую заготовку в ближайшего врага: 70 урона и отброс всем в 2 м."},
]
## The boss of a tier whose trophies its fall gives (§8щ.1); its tier less one is
## its slot of the drum (§8яф.2: tiers 3 and 4 have no boss yet - their slots closed).
const TROPHY_BOSSES: Dictionary[int, StringName] = {1: &"trio", 2: &"brigade"}

## The active augments (rules §8б.8): the modules a choice of an augment offers.
const AUGMENT_ACTIVES: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst", &"decoy", &"slowtime", &"rail", &"harpoon", &"white_noise"]

## The line of an active augment's card (the catalog's effect, rules §8б
## preamble and §8б.21; QA's Q-22): not the module's text of §4, which the
## install screen of the old drum keeps.
const AUGMENT_LINES: Dictionary[StringName, String] = {
	&"wave": "Волна вокруг героя, отбрасывает толпу.",
	&"lunge": "Бросок к цели с ударом — против стрелков и хилеров.",
	&"stun": "Оглушение конусом: глушит импланты врагов, сбивает замах громилы.",
	&"heartburst": "Ядро в точку прицела: 1.5 с стягивает врагов, потом взрыв; перепрошит всегда: +10 психоза.",
	&"chain": "Молния по цепочке до 5 врагов, оглушает.",
	&"arson": "Канистра в точку прицела: лужа огня на 4 с, враги догорают.",
	&"casing": "Поглощает следующие удары по герою.",
	&"decoy": "Серая проекция героя в точку прицела: 4 с враги в 8 м бьют её, а не его.",
	&"slowtime": "3 с всё вокруг медленнее на 95 %, герой — как был; босс — 1.5 с.",
	&"rail": "Луч по прицелу на 18 м сквозь всех и сквозь стены: 40 каждому на линии.",
	&"harpoon": "Крюк по прицелу до 14 м: первого врага на линии — 30 и к герою, оглушён 1,5 с; у героя — 15 и отброс всем в 2 м.",
	&"white_noise": "Разряд помех по каждому врагу на экране: 15; перепрошит всегда: +10 психоза.",
}

## Rules §8яу.3 (task 50): overclocked always - their +10 psychosis a shot is
## the overclock; their numbers their own (no ×1.5), never drawn overclocked.
const ALWAYS_OVERCLOCKED: Array[StringName] = [&"heartburst", &"white_noise"]

## Task 51.8 (the author: «при нажатии первый раз появляется вектор и при нажатии второй раз по
## текущему вектору стреляет перк»): the chambers with a direction - the first press of the strong
## strike opens their aim (Strike, `strike/aim_directed`), the shot's own shape on the floor
## (drum/aim_shape.gd); the second strikes and fires. Those with none fire at once.
const DIRECTED: Array[StringName] = [&"rail", &"harpoon", &"lunge", &"stun"]

## The order in which the starting drum is filled (section 3.1).
const STARTER_ORDER: Array[StringName] = [&"wave", &"chain", &"stim", &"casing", &"ram"]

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
		if int(row.get("step", 1)) <= Styles.step():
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


## The trophies of `boss` (&"trio", &"brigade"), in the catalog's order.
static func trophy_ids(boss: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for row in TROPHY_ROWS:
		if row["boss"] == boss:
			out.append(row["id"])
	return out


## The trophies the boss of tier `level` gives (none for a tier without them).
static func trophies_of_tier(level: int) -> Array[StringName]:
	return trophy_ids(TROPHY_BOSSES.get(level, &""))


## Rules §8яф.2-3 (task 55): the slot of the drum trophy `id` stands in - its
## boss's, tier 1's the first (0); -1 for no trophy.
static func trophy_slot(id: StringName) -> int:
	for row in TROPHY_ROWS:
		if row["id"] == id:
			var tier: Variant = TROPHY_BOSSES.find_key(row["boss"])
			return int(tier) - 1 if tier != null else -1
	return -1


## The boss whose trophy slot `slot` takes; &"" while the game has no boss of
## that tier yet (the slot is closed).
static func slot_boss(slot: int) -> StringName:
	return TROPHY_BOSSES.get(slot + 1, &"")


## The active augments' ids (rules §8б.8).
static func augment_actives() -> Array[StringName]:
	return AUGMENT_ACTIVES.duplicate()


## The line of an augment's card (§8б.21): the catalog's effect - an active
## one's from AUGMENT_LINES, a passive one's its text (the catalog's already).
static func augment_line(id: StringName) -> String:
	if AUGMENT_LINES.has(id):
		return AUGMENT_LINES[id]
	var def := get_def(id)
	return def.text if def != null else ""


## Rules §8яу.3: true for a module overclocked always (ALWAYS_OVERCLOCKED).
static func always_overclocked(id: StringName) -> bool:
	return ALWAYS_OVERCLOCKED.has(id)


static func starter_order() -> Array[StringName]:
	return STARTER_ORDER.duplicate()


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
