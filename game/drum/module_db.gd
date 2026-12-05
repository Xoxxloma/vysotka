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

const CATEGORIES: Array[StringName] = [IMPACT, ELEMENTAL, BODY, MAD, RARE]
const CATEGORY_TITLES: Dictionary[StringName, String] = {
	IMPACT: "ударный",
	ELEMENTAL: "стихийный",
	BODY: "телесный",
	MAD: "безумный",
	RARE: "редкий",
	PASSIVE: "пассивная",
}

## The colour of a category: the rim and the letters of its chamber on the
## widget (the chamber itself is the hero's teal), the block of a module on the
## floor, its name on the install screen. Neutral colours only (art bible,
## section 2): no red, teal or violet, and no gold, which belongs to elites.
const CATEGORY_COLORS: Dictionary[StringName, Color] = {
	IMPACT: Palette.ORANGE,
	ELEMENTAL: Palette.YELLOW,
	BODY: Palette.GREEN,
	MAD: Palette.WHITE,
	RARE: Palette.GREY,
	PASSIVE: Palette.GREY,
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
	{"id": &"neverov_break", "title": "Срыв Неверова", "short": "Срыв",
		"text": "После выстрела из проклятой каморы следующие 3 удара — двойной урон."},
	{"id": &"counter", "title": "Встречный", "short": "Встречный",
		"text": "Рывок сквозь атаку врага в последний момент оглушает его."},
	{"id": &"screen", "title": "Заслон", "short": "Заслон",
		"text": "Первый удар по герою в каждой комнате не проходит."},
	{"id": &"five_year", "title": "Пятилетка", "short": "Пятилетка",
		"text": "Каждый выстрел активного модуля — +10 % урона кулаками на 4 с, до 3 раз."},
]

## The active augments (rules §8б.8): the modules a choice of an augment offers.
const AUGMENT_ACTIVES: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst"]

## The line of an active augment's card (the catalog's effect, rules §8б
## preamble and §8б.21; QA's Q-22): not the module's text of §4, which the
## install screen of the old drum keeps.
const AUGMENT_LINES: Dictionary[StringName, String] = {
	&"wave": "Волна вокруг героя, отбрасывает толпу.",
	&"lunge": "Бросок к цели с ударом — против стрелков и хилеров.",
	&"stun": "Оглушение конусом: глушит импланты врагов, сбивает замах громилы.",
	&"heartburst": "Огромный взрыв вокруг героя, +10 психоза.",
	&"chain": "Молния по цепочке до 5 врагов, оглушает.",
	&"arson": "Полоса огня перед героем, враги догорают.",
	&"casing": "Поглощает следующие удары по герою.",
}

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
	for row in ROWS + PRESET_ROWS + PASSIVE_ROWS:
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
	return null


## The passive augments' ids, in the catalog's order.
static func passive_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in PASSIVE_ROWS:
		out.append(row["id"])
	return out


## True for a passive augment's id.
static func is_passive(id: StringName) -> bool:
	return passive_ids().has(id)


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
