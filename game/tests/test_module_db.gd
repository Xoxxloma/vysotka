extends TestCase
## The module table and the loot rule against docs/features/drum-brawl/design.md,
## sections 3.1, 4 and 8.10.

## Section 4, typed from the rules: id -> [name, category, strong, handmade];
## the names of the catalog (rules §8б.23) where it has the module.
const RULES: Dictionary[StringName, Array] = {
	&"wave": ["Импульс Гарина", "ударный", false, false],
	&"ram": ["Таран", "ударный", false, true],
	&"uppercut": ["Апперкот", "ударный", true, false],
	&"chain": ["Разрядник", "стихийный", false, false],
	&"arson": ["Керогаз", "стихийный", false, true],
	&"stim": ["Стимулятор", "телесный", false, false],
	&"casing": ["Панцирь", "телесный", false, false],
	&"heartburst": ["Синтез Корчатова", "безумный", true, true],
	&"rage": ["Ярость", "безумный", true, false],
	&"rewind": ["Перемотка", "редкий", true, false],
}
const STARTERS: Array[StringName] = [&"wave", &"chain", &"stim"]
## Drops per check. The 12 % band below is about five standard deviations for
## the widest choice (eight modules) and more for the narrower ones.
const DRAWS := 12000


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## How often each module came out of DRAWS drops.
func _drops(role: StringName, installed: Array[StringName], seed_value: int) -> Dictionary:
	var rng := _rng(seed_value)
	var counts: Dictionary[StringName, int] = {}
	for i in DRAWS:
		var id := ModuleDb.loot_for(role, installed, rng)
		counts[id] = counts.get(id, 0) + 1
	return counts


func _check_even(counts: Dictionary, expected: Array[StringName], label: String) -> void:
	check_eq(counts.size(), expected.size(), "%s: how many different modules drop" % label)
	var share := float(DRAWS) / expected.size()
	for id in expected:
		var count: int = counts.get(id, 0)
		check(absf(count - share) < share * 0.12, "%s: `%s` dropped %d of %d, expected about %d"
			% [label, id, count, DRAWS, roundi(share)])


func test_ten_modules_as_in_the_rules() -> bool:
	var ids := ModuleDb.ids()
	check_eq(ids.size(), 10, "ten modules")
	for id: StringName in RULES:
		check(ids.has(id), "module `%s` is in the table" % id)
		var def := ModuleDb.get_def(id)
		check(def != null, "get_def(`%s`)" % id)
		if def == null:
			continue
		var rule: Array = RULES[id]
		check_eq(def.id, id, "`%s` id" % id)
		check_eq(def.title, rule[0], "`%s` name" % id)
		check_eq(ModuleDb.category_title(def.category), rule[1], "`%s` category" % id)
		check_eq(def.strong, rule[2], "`%s` strong" % id)
		check_eq(def.handmade, rule[3], "`%s` handmade" % id)
	return true


func test_every_module_has_one_line_of_text() -> bool:
	for id in ModuleDb.ids():
		var def := ModuleDb.get_def(id)
		check(not def.text.strip_edges().is_empty(), "`%s` has an effect text" % id)
		check(not def.text.contains("\n"), "`%s` text is one line" % id)
		check(not def.title.is_empty(), "`%s` has a name" % id)
		check(ModuleDb.CATEGORIES.has(def.category), "`%s` category is a known one" % id)
	return true


func test_unknown_module() -> bool:
	check(ModuleDb.get_def(&"no_such_module") == null, "no def for an unknown id")
	check(not ModuleDb.has(&"no_such_module"), "has() is false for an unknown id")
	check(not ModuleDb.has(ModuleDb.NONE), "the empty id is not a module")
	check(ModuleDb.has(&"wave"), "has() is true for a module")
	return true


func test_starter_order() -> bool:
	var expected: Array[StringName] = [&"wave", &"chain", &"stim", &"casing", &"ram"]
	check_eq(ModuleDb.starter_order(), expected, "the order the starting drum is filled in")
	for id in ModuleDb.starter_order():
		check(ModuleDb.has(id), "starter `%s` is a module" % id)
	return true


func test_loot_follows_the_role() -> bool:
	_check_even(_drops(&"brute", STARTERS, 11), [&"ram", &"uppercut"], "brute")
	_check_even(_drops(&"support", STARTERS, 12), [&"casing", &"rewind"], "support")
	_check_even(_drops(&"creep", STARTERS, 13), [&"arson", &"heartburst", &"rage"], "creep")
	return true


func test_loot_never_repeats_an_installed_module() -> bool:
	var with_ram: Array[StringName] = [&"wave", &"chain", &"stim", &"ram"]
	_check_even(_drops(&"brute", with_ram, 21), [&"uppercut"], "brute, ram installed")
	var with_rage: Array[StringName] = [&"wave", &"rage", &"stim"]
	_check_even(_drops(&"creep", with_rage, 22), [&"arson", &"heartburst"], "creep, rage installed")
	var with_rewind: Array[StringName] = [&"rewind"]
	_check_even(_drops(&"support", with_rewind, 23), [&"casing"], "support, rewind installed")
	return true


func test_loot_falls_back_to_any_missing_module() -> bool:
	# The whole brute list is installed: anything the drum lacks, equally likely.
	var brute_full: Array[StringName] = [&"wave", &"chain", &"stim", &"ram", &"uppercut"]
	_check_even(_drops(&"brute", brute_full, 31),
		[&"arson", &"casing", &"heartburst", &"rage", &"rewind"], "brute, list installed")
	var creep_full: Array[StringName] = [&"arson", &"heartburst", &"rage", &"wave", &"chain", &"stim"]
	_check_even(_drops(&"creep", creep_full, 32),
		[&"ram", &"uppercut", &"casing", &"rewind"], "creep, list installed")
	var support_full: Array[StringName] = [&"casing", &"rewind"]
	_check_even(_drops(&"support", support_full, 33), [
		&"wave", &"ram", &"uppercut", &"chain", &"arson", &"stim", &"heartburst", &"rage",
	], "support, list installed")
	return true


func test_nothing_drops_when_every_module_is_installed() -> bool:
	var rng := _rng(41)
	for role: StringName in [&"creep", &"brute", &"support"]:
		check_eq(ModuleDb.loot_for(role, ModuleDb.ids(), rng), ModuleDb.NONE,
			"%s: all ten installed, nothing drops" % role)
	check_eq(ModuleDb.NONE, &"", "the empty id means no module")
	return true


func test_loot_repeats_with_the_seed() -> bool:
	var first: Array[StringName] = []
	var second: Array[StringName] = []
	var rng := _rng(51)
	for i in 40:
		first.append(ModuleDb.loot_for(&"creep", STARTERS, rng))
	rng = _rng(51)
	for i in 40:
		second.append(ModuleDb.loot_for(&"creep", STARTERS, rng))
	check_eq(first, second, "the same seed gives the same drops")
	return true


## Rules §8б.23 and the catalog: the seven active augments and the eight
## passive ones by their names; a short name for the drum widget (§8б.20).
func test_the_augments_by_the_catalog() -> bool:
	var actives: Dictionary[StringName, Array] = {
		&"wave": ["Импульс Гарина", "Импульс"], &"lunge": ["Стриж", "Стриж"],
		&"stun": ["Помеха", "Помеха"], &"heartburst": ["Синтез Корчатова", "Синтез"],
		&"chain": ["Разрядник", "Разрядник"], &"arson": ["Керогаз", "Керогаз"],
		&"casing": ["Панцирь", "Панцирь"], &"decoy": ["Манекен", "Манекен"], &"slowtime": ["Четвёртое измерение", "Измерение"],
		&"rail": ["Гиперболоид", "Гиперболоид"], &"harpoon": ["Гарпун", "Гарпун"], &"white_noise": ["Белый шум", "Шум"],
	}
	check_eq(ModuleDb.augment_actives().size(), 12, "§8б.8 seven active augments, §8яо.1-2 «Манекен» and «Четвёртое измерение», §8яу.32 «Гиперболоид» and «Гарпун», §8яу.19 «Белый шум»")
	for id: StringName in actives:
		var def := ModuleDb.get_def(id)
		check(ModuleDb.augment_actives().has(id), "`%s` is an active augment" % id)
		check(def != null and not def.passive, "`%s` active" % id)
		if def != null:
			check_eq(def.title, actives[id][0], "§8б.23 `%s` by the catalog" % id)
			check_eq(def.short, actives[id][1], "§8б.20 `%s` short" % id)
	var passives: Dictionary[StringName, String] = {
		&"kinetic": "Кинетик", &"nozzle": "Сопло Кораблева", &"chapaev": "Чапаев",
		&"utilizer": "Утилизатор", &"neverov_break": "Эффект Неверова", &"counter": "Встречный",
		&"screen": "Заслон", &"five_year": "Пятилетка", &"thorns": "Колючка",
	}
	var expected: Array[StringName] = []
	for id: StringName in passives:
		expected.append(id)
	check_eq(ModuleDb.passive_ids(), expected, "§8б.11 the eight passive ones, §8яо.3 «Колючка» the ninth")
	for id: StringName in passives:
		var def := ModuleDb.get_def(id)
		check(def != null and def.passive and ModuleDb.is_passive(id), "`%s` passive" % id)
		check(ModuleDb.has(id), "`%s` known to the drum" % id)
		check(not ModuleDb.ids().has(id), "`%s` not in the loot pool" % id)
		if def != null:
			check_eq(def.title, passives[id], "§8б.11 `%s` by the catalog" % id)
			check(not def.short.is_empty() and not def.text.is_empty(), "`%s` short name and text" % id)
			check(not def.handmade and not def.strong, "§8б.6 `%s` an ordinary module in the base" % id)
	for id: StringName in [&"ram", &"uppercut", &"stim", &"rage", &"rewind"]:
		check_eq(ModuleDb.get_def(id).short, ModuleDb.get_def(id).title, "`%s` has no short name of its own" % id)
	# QA's Q-22: a card's line is the catalog's effect, typed from it (task 23
	# §8яб: «Синтез» and «Керогаз» are throws now).
	var lines: Dictionary[StringName, String] = {
		&"wave": "волна вокруг героя отбрасывает толпу", &"lunge": "герой пролетает 9 м по прицелу. Полоса за ним и место посадки взрываются",
		&"stun": "конус по прицелу: все в нём оглушены, их замахи сорваны",
		&"heartburst": "ядро в точке прицела 1,5 с стягивает врагов и взрывается. Всегда перепрошит: +10 психоза за выстрел", &"chain": "молния прыгает с врага на врага и оглушает каждого",
		&"arson": "канистра в точку прицела: лужа огня, враги в ней догорают", &"casing": "несколько следующих ударов по герою не проходят",
	}
	for id: StringName in lines:
		var line := ModuleDb.augment_line(id)
		check_eq(line.left(1).to_lower() + line.substr(1).trim_suffix("."), lines[id], "§8б.21 (Q-22) `%s`: the catalog's line" % id)
	check_eq(ModuleDb.augment_line(&"kinetic"), ModuleDb.get_def(&"kinetic").text, "a passive one: its own (the catalog's) text")
	return true
