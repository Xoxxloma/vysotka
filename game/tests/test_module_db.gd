extends TestCase
## The module table against docs/features/drum-brawl/design.md, sections 3.1 and 4.

const LINES := preload("res://drum/module_lines.gd")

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


## §8яс.14: step 1 (`upgrade/styles_step` 1; the game's is 2) - the test of step 1's caps, pool or chambers
## (§8яс.10: step 2 has no caps, its own cards and augments).
func pinned() -> Dictionary:
	return {&"upgrade/styles_step": 1.0}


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


## Rules §8б.23 and the catalog: the active augments and the
## passive ones by their names; a short name for the drum widget (§8б.20).
func test_the_augments_by_the_catalog() -> bool:
	var actives: Dictionary[StringName, Array] = {
		&"wave": ["Импульс Гарина", "Импульс"], &"lunge": ["Стриж", "Стриж"],
		&"stun": ["Помеха", "Помеха"], &"heartburst": ["Синтез Корчатова", "Синтез"],
		&"chain": ["Разрядник", "Разрядник"], &"arson": ["Керогаз", "Керогаз"],
		&"casing": ["Панцирь", "Панцирь"], &"decoy": ["Манекен", "Манекен"], &"slowtime": ["Четвёртое измерение", "Измерение"],
		&"rail": ["Гиперболоид", "Гиперболоид"], &"harpoon": ["Гарпун", "Гарпун"], &"white_noise": ["Белый шум", "Шум"],
	}
	check_eq(ModuleDb.augment_actives().size(), actives.size(), "§8б.8 the catalog's active augments and none more (§8яо.1-2, §8яу.32, §8яу.19 among them)")
	for id: StringName in actives:
		var def := ModuleDb.get_def(id)
		check(ModuleDb.augment_actives().has(id), "`%s` is an active augment" % id)
		check(def != null and not def.passive, "`%s` active" % id)
		if def != null:
			check_eq(def.title, actives[id][0], "§8б.23 `%s` by the catalog" % id)
			check_eq(def.short, actives[id][1], "§8б.20 `%s` short" % id)
	var passives: Dictionary[StringName, String] = {
		&"nozzle": "Сопло Кораблева", &"neverov_break": "Эффект Неверова", &"counter": "Встречный",
		&"screen": "Заслон", &"thorns": "Колючка",
	}
	var expected: Array[StringName] = []
	for id: StringName in passives:
		expected.append(id)
	check_eq(ModuleDb.passive_ids(), expected, "§8б.11 the drum's passive ones, §8яо.3 «Колючка»")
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
	# A card's line is the catalog's effect, typed from it (§8яб: «Синтез» and «Керогаз»
	# are throws).
	var lines: Dictionary[StringName, String] = {
		&"wave": "волна вокруг героя отбрасывает толпу", &"lunge": "герой пролетает 9 м по прицелу. Полоса за ним и место посадки взрываются",
		&"stun": "конус по прицелу: все в нём оглушены, их замахи сорваны",
		&"heartburst": "ядро в точке прицела 1,5 с стягивает врагов и взрывается. Всегда перепрошит: +10 психоза за выстрел", &"chain": "молния прыгает с врага на врага и оглушает каждого",
		&"arson": "канистра в точку прицела: враги горят в луже и после неё", &"casing": "несколько следующих ударов по герою не проходят",
	}
	for id: StringName in lines:
		var line := LINES.augment_line(id)
		check_eq(line.left(1).to_lower() + line.substr(1).trim_suffix("."), lines[id], "§8б.21 (Q-22) `%s`: the catalog's line" % id)
	check_eq(LINES.augment_line(&"nozzle"), ModuleDb.get_def(&"nozzle").text, "a passive one: its own (the catalog's) text")
	return true


## docs/engineering.md §14 П4, П5: every module that fires is one checked row (a ModuleDef) and an effect of its own -
## the script its row names makes a ModuleEffect of that module.
func test_every_module_is_a_checked_row_and_an_effect() -> bool:
	for id in ModuleDb.module_ids():
		var def := ModuleDb.get_def(id)
		check(def != null and not def.effect.is_empty(), "`%s`: a ModuleDef with its effect's script" % id)
		var effect := ModuleEffect.of(id)
		check(effect != null and effect.id == id, "`%s`: its row's script makes its effect" % id)
	for row: Dictionary in ModuleDb.ROWS + ModuleDb.PRESET_ROWS:
		check(ModuleDef.row_errors(row).is_empty(), "`%s` a fired module's row: %s" % [row["id"], ModuleDef.row_errors(row)])
	for row: Dictionary in ModuleDb.PASSIVE_ROWS:
		var wrong := ModuleDef.row_errors(row, ModuleDef.PASSIVE)
		check(wrong.is_empty(), "`%s` a passive one's row: %s" % [row["id"], wrong])
	for row: Dictionary in ModuleDb.TROPHY_ROWS:
		var wrong := ModuleDef.row_errors(row, ModuleDef.TROPHY)
		check(wrong.is_empty(), "`%s` a trophy's row: %s" % [row["id"], wrong])
	return true


## П4: a row missing a key of its kind, or holding one it has not, is no module - the effect's script above all.
func test_a_wrong_row_is_no_module() -> bool:
	var row: Dictionary = (ModuleDb.PRESET_ROWS[0] as Dictionary).duplicate()
	check(ModuleDef.row_errors(row).is_empty(), "control: a preset's row as it is")
	row.erase("effect")
	check_eq(ModuleDef.row_errors(row), PackedStringArray(["missing effect"]), "no effect: no module")
	row["effect"] = "res://drum/effects/stun.gd"
	row["colour"] = Color.RED
	check_eq(ModuleDef.row_errors(row), PackedStringArray(["unknown colour"]), "a key no module has")
	var passive: Dictionary = (ModuleDb.PASSIVE_ROWS[0] as Dictionary).duplicate()
	passive["effect"] = "res://drum/effects/stun.gd"
	check_eq(ModuleDef.row_errors(passive, ModuleDef.PASSIVE), PackedStringArray(["unknown effect"]), "a passive one fires nothing")
	return true


## §8яс, docs/catalog.md «Стили»: each augment's style mark as the catalog lists it (the neutral ones none), a boss's
## trophy none, the teacher's three perks theirs; the modules of the old drum none.
func test_each_augment_has_its_style_of_the_catalog() -> bool:
	var styles: Dictionary[StringName, StringName] = {
		&"wave": &"heavy", &"arson": &"heavy", &"harpoon": &"heavy",
		&"thorns": &"heavy", &"lunge": &"agile", &"decoy": &"agile", &"nozzle": &"agile",
		&"counter": &"agile", &"chain": &"shooter", &"stun": &"shooter", &"rail": &"shooter", &"heartburst": &"psych", &"white_noise": &"psych",
		&"neverov_break": &"psych", &"vent": &"psych", &"whisper": &"psych",
		&"casing": &"", &"slowtime": &"", &"screen": &"",
		&"shpargalka": &"heavy", &"otlichnik": &"shooter", &"konspekt": &"psych",
	}
	for id: StringName in styles:
		check_eq(ModuleDb.style_of(id), styles[id], "the catalog's style of `%s`" % id)
	for id in ModuleDb.augment_actives() + ModuleDb.passive_ids():
		check(styles.has(id), "`%s`: an augment the catalog's «Стили» list" % id)
	for id: StringName in [&"ram", &"uppercut", &"stim", &"rage", &"rewind", &"thermo_loop"]:
		check_eq(ModuleDb.style_of(id), &"", "`%s`: no style's mark" % id)
	for id in ModuleDb.marked_ids():
		check(ModuleDb.style_of(id) != &"", "`%s` marked: its style" % id)
	return true


## §8яяг.5: an own passive's number by level stands beside its number at level 1, and its card's numbers are knobs of its
## own file or of all the passives together, its chamber's metres one it grows.
func test_an_own_passive_keeps_its_levels_in_its_file() -> bool:
	for id: StringName in ModuleDb.own_passives():
		var knobs := PassiveEffect.of(id).tuning
		for key: StringName in knobs:
			var base := StringName(String(key).trim_suffix("_l2").trim_suffix("_l3"))
			check(knobs.has(base), "`%s`: `%s` has its level 1" % [id, key])
		for name: String in ModuleDb.get_def(id).numbers:
			var spec: Array = ModuleDb.get_def(id).numbers[name]
			var is_its: bool = ModuleDb.get_def(id).grows.has(spec[0]) if spec[1] == ModuleDef.METRES else knobs.has(spec[0]) or PassivePort.TUNING.has(spec[0])
			check(is_its, "`%s`: its card's {%s} is a knob of its file" % [id, name])
		for key: StringName in ModuleDb.get_def(id).grows:
			check(LINES.LEVELS.sizes().metres.has(key), "`%s` grows `%s`: one of its chamber's metres" % [id, key])
			check(knobs.has(ModuleDb.get_def(id).grows[key]), "`%s`: its share of `%s` is a knob of its file" % [id, key])
	return true


## §8б: the knobs a module's level moves each have a level's number (`_l2` or `_l3`, drum/module_levels.gd).
func test_every_level_knob_moves() -> bool:
	for id in ModuleDb.module_ids() + ModuleDb.passive_ids():
		for key: StringName in ModuleDb.levels_of(id):
			var moved := LINES.LEVELS.TUNING.has(StringName("%s_l2" % key)) or LINES.LEVELS.TUNING.has(StringName("%s_l3" % key))
			check(moved, "`%s`'s level knob `%s` has a level's number" % [id, key])
	return true
